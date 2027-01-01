import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:flutter/foundation.dart';

import '../doc.dart';
import '../log.dart';
import '../store.dart';
import 'client.dart';
import 'crypto.dart';

/// Hält dieses Handy mit dem Heimserver gleich: kurz nach jeder Änderung,
/// beim Öffnen und alle paar Sekunden, solange die App offen ist. Unterwegs
/// seltener, und nur, wenn es dafür eine Adresse gibt.
class HomeSync extends ChangeNotifier {
  HomeSync(this.store) {
    store.addListener(_onStoreChange);
  }

  static const _pairPrefix = 'CTS1:';
  final Store store;
  SyncError? error;
  DateTime? lastSync;
  Future<bool>? _running;
  Timer? _poll;
  Timer? _debounce;
  bool _foreground = false;
  DateTime? _checked;
  static const _whenAway = Duration(minutes: 1);

  static const _uploadsKey = 'sync_uploads';

  /// Zuletzt bekannte Uploads, auch unterwegs. null = unbekannt.
  List<Upload>? get uploads {
    final raw = store.prefs.getString(_uploadsKey);
    return raw == null ? null : SyncClient.parseUploads(jsonDecode(raw));
  }

  Future<void> _keepUploads(ServerState s) async {
    final u = s.uploads;
    u == null
        ? await store.prefs.remove(_uploadsKey)
        : await store.prefs.setString(
            _uploadsKey,
            jsonEncode([
              for (final x in u) [x.at.toIso8601String(), x.device]
            ]));
  }

  String? get address => store.prefs.getString('sync_address');
  bool get configured => address != null;

  /// Ob es zuletzt über die Adresse für unterwegs ging.
  bool get isAway => _kept?.isAway ?? false;

  /// Etwa "https://sync.example.com", für außerhalb des Heimnetzes.
  String? get publicAddress => store.prefs.getString(_publicKey);
  static const _publicKey = 'sync_public';

  /// Ändert nur den Weg über das Internet, null oder leer für keinen.
  /// Wirft [FormatException], wenn es keine Adresse ist.
  Future<void> setPublicAddress(String? address) async {
    await _savePublic(address);
    error = null;
    _schedule();
    notifyListeners();
  }

  Future<void> _savePublic(String? address) async {
    if (address == null || address.trim().isEmpty) {
      await store.prefs.remove(_publicKey);
    } else {
      final uri = SyncClient.parsePublic(address);
      if (uri == null) throw const FormatException('Keine gültige Adresse');
      await store.prefs.setString(_publicKey, '$uri');
    }
    _kept = null;
  }

  bool get running => _running != null;

  /// Fürs Protokoll, nur wenn sich am Ergebnis etwas ändert.
  void logChanges() {
    String? last;
    addListener(() {
      if (running || !configured) return;
      final now = error?.name ?? 'ok';
      if (now != last) appLog.add('sync: $now');
      last = now;
    });
  }

  // Er merkt sich, ob das Handy gerade unterwegs ist.
  SyncClient? _kept;

  SyncClient? get _client {
    final kept = _kept;
    if (kept != null) return kept;
    final a = address == null ? null : SyncClient.parseAddress(address!);
    final auth = store.prefs.getString('sync_auth');
    final enc = store.prefs.getString('sync_enc');
    if (a == null || auth == null || enc == null) return null;
    final public = publicAddress;
    return _kept = SyncClient(
      a.host,
      a.port,
      SyncKeys(fromHex(auth), fromHex(enc)),
      public: public == null ? null : SyncClient.parsePublic(public),
    );
  }

  /// Wirft [FormatException], wenn [publicAddress] keine Adresse ist.
  Future<void> configure(
    String address,
    String passphrase, {
    String? publicAddress,
  }) async =>
      _save(address, publicAddress, await SyncKeys.derive(passphrase));

  Future<void> _save(String address, String? public, SyncKeys keys) async {
    final p = store.prefs;
    await _savePublic(public);
    await p.remove('sync_seen');
    await p.remove(_uploadsKey);
    await p.setString('sync_auth', toHex(keys.auth));
    await p.setString('sync_enc', toHex(keys.encryption));
    await p.setString('sync_address', address.trim());
    _kept = null;
    error = null;
    lastSync = null;
    _schedule();
    notifyListeners();
  }

  Future<void> disconnect() async {
    for (final k in [
      'sync_address',
      _publicKey,
      'sync_auth',
      'sync_enc',
      'sync_seen',
      _uploadsKey,
    ]) {
      await store.prefs.remove(k);
    }
    _kept = null;
    error = null;
    lastSync = null;
    _schedule();
    notifyListeners();
  }

  /// Inhalt des QR-Codes, der ein zweites Handy verbindet.
  String get pairingCode =>
      _pairPrefix +
      base64Url.encode(
        utf8.encode(
          jsonEncode([
            address,
            store.prefs.getString('sync_auth'),
            store.prefs.getString('sync_enc'),
            if (publicAddress case final public?) public,
          ]),
        ),
      );

  static bool isPairingCode(String s) => s.startsWith(_pairPrefix);

  /// Wirft [FormatException] bei einem ungültigen Code.
  Future<void> pair(String code) async {
    final SyncKeys keys;
    final String address;
    final String? public;
    try {
      final j = jsonDecode(
        utf8.decode(
          base64Url.decode(code.substring(_pairPrefix.length)),
        ),
      ) as List;
      address = j[0] as String;
      keys = SyncKeys(fromHex(j[1] as String), fromHex(j[2] as String));
      // Ältere Codes hören hier auf.
      public = j.length > 3 ? j[3] as String? : null;
    } catch (_) {
      throw const FormatException('Kein gültiger Verbindungscode');
    }
    if (SyncClient.parseAddress(address) == null ||
        public != null && SyncClient.parsePublic(public) == null ||
        keys.auth.length != 32 ||
        keys.encryption.length != 32) {
      throw const FormatException('Kein gültiger Verbindungscode');
    }
    await _save(address, public, keys);
  }

  // Stand, der zuletzt auf Handy und Server gleich war.
  String _fingerprint(ServerState s) =>
      '${s.lineage}/${s.version}/${sha256Hex(utf8.encode(store.doc.encode()))}';

  /// Für Knöpfe und Ziehen: wartet nicht ab, weil es vorher nicht ging.
  Future<bool> syncNow() {
    _client?.startAfresh();
    return sync();
  }

  /// true, wenn danach beide Seiten gleich sind.
  Future<bool> sync() {
    final running = _running;
    if (running != null) return running;
    final client = _client;
    if (client == null) return Future.value(false);
    final future = _run(client).whenComplete(() {
      _running = null;
      notifyListeners();
    });
    _running = future;
    notifyListeners();
    return future;
  }

  Future<bool> _run(SyncClient client) async {
    final enc = client.keys.encryption;
    final cipher = SyncCipher(enc);
    // Wurde die Verbindung inzwischen geändert, gehört das Ergebnis nicht mehr
    // hierher.
    bool stale() => store.prefs.getString('sync_enc') != toHex(enc);
    try {
      for (var attempt = 0; attempt < 5; attempt++) {
        final pulled = await client.pull();
        if (stale()) return false;
        String? remote;
        if (pulled.bundle != null) {
          final Doc doc;
          try {
            doc = Doc.parse(
              utf8.decode(gzip.decode(cipher.open(pulled.bundle!))),
            );
          } catch (_) {
            throw const SyncException(SyncError.unreadable);
          }
          remote = doc.encode();
          await store.mergeIn(doc);
        }
        final local = store.doc.encode();
        var state = pulled.state;
        if (remote != local) {
          try {
            state = await client.push(
              cipher.seal(Uint8List.fromList(gzip.encode(utf8.encode(local)))),
              state,
              Platform.isIOS ? 'iPhone' : 'Android',
            );
          } on SyncException catch (e) {
            if (e.error == SyncError.conflict) continue;
            rethrow;
          }
        }
        if (stale()) return false;
        // Während des Sendens geändert: noch eine Runde.
        if (store.doc.encode() != local) continue;
        await store.prefs.setString('sync_seen', _fingerprint(state));
        await _keepUploads(state);
        error = null;
        lastSync = DateTime.now();
        return true;
      }
      throw const SyncException(SyncError.conflict);
    } on SyncException catch (e) {
      if (!stale()) error = e.error;
      return false;
    }
  }

  /// Fragt nur die Versionsnummer ab und gleicht ab, wenn sich etwas getan hat.
  Future<void> check() async {
    final client = _client;
    if (client == null || running) return;
    _checked = DateTime.now();
    try {
      final state = await client.status();
      if (store.prefs.getString('sync_seen') != _fingerprint(state)) {
        await sync();
      } else {
        if (identical(client, _client)) await _keepUploads(state);
        error = null;
        lastSync = DateTime.now();
        notifyListeners();
      }
    } on SyncException catch (e) {
      error = e.error;
      notifyListeners();
    }
  }

  void _onStoreChange() {
    if (!configured || running) return;
    _debounce?.cancel();
    _debounce = Timer(const Duration(seconds: 2), check);
  }

  void setForeground(bool v) {
    _foreground = v;
    if (v) {
      // Vielleicht ist das Handy inzwischen wieder zu Hause.
      _client?.lookForHome();
      unawaited(check());
    } else if (_debounce?.isActive ?? false) {
      // Noch schnell senden, bevor das System die App anhält.
      _debounce!.cancel();
      unawaited(check());
    }
    _schedule();
  }

  void _schedule() {
    _poll?.cancel();
    _debounce?.cancel();
    if (_foreground && configured) {
      _poll = Timer.periodic(const Duration(seconds: 10), (_) {
        // Durch den Tunnel kostet es mobile Daten und Akku.
        final last = _checked;
        if (isAway &&
            last != null &&
            DateTime.now().difference(last).abs() < _whenAway) {
          return;
        }
        check();
      });
    }
  }

  @override
  void dispose() {
    store.removeListener(_onStoreChange);
    _poll?.cancel();
    _debounce?.cancel();
    super.dispose();
  }
}
