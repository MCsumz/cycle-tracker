import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:flutter/foundation.dart';

import '../doc.dart';
import '../log.dart';
import '../store.dart';
import 'client.dart';
import 'crypto.dart';
import 'sync_secrets.dart';

/// Hält dieses Handy mit dem Heimserver gleich: kurz nach jeder Änderung,
/// beim Öffnen und alle paar Sekunden, solange die App offen ist. Unterwegs
/// seltener, und nur, wenn es dafür eine Adresse gibt.
///
/// Die Schlüssel liegen in [secrets], alles andere in den Einstellungen. Bis
/// 0.9.1 waren auch sie dort und ziehen von selbst um.
class HomeSync extends ChangeNotifier {
  HomeSync(this.store, {this.secrets = const SyncSecrets()}) {
    store.addListener(_onStoreChange);
    ready = _load().whenComplete(() => _loaded = true);
  }

  static const _pairPrefix = 'CTS1:';
  final Store store;
  final SyncSecrets secrets;

  /// Sobald die Schlüssel da sind oder feststeht, dass sie fehlen.
  late final Future<void> ready;
  bool _loaded = false;
  SyncKeys? _keys;

  /// Der Speicher hat keine Schlüssel, man muss also neu verbinden.
  bool _missing = false;

  /// So oft nacheinander war er nicht zu lesen. Das gibt sich meist und darf
  /// nicht aussehen, als wäre das Handy nicht verbunden.
  int _failed = 0;
  static const _mostFailed = 5;
  bool _disposed = false;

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
  bool get configured => address != null && !_missing;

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

  static const _authKey = 'sync_auth';
  static const _encKey = 'sync_enc';

  static SyncKeys? _parse(String? auth, String? enc) {
    if (auth == null || enc == null) return null;
    try {
      final keys = SyncKeys(fromHex(auth), fromHex(enc));
      return keys.auth.length == 32 && keys.encryption.length == 32
          ? keys
          : null;
    } catch (_) {
      return null;
    }
  }

  Future<void> _load() async {
    if (address == null) {
      // Ein iPhone behält sie, auch wenn die App gelöscht wurde.
      _loaded = true;
      unawaited(_forget());
      return;
    }
    final old =
        _parse(store.prefs.getString(_authKey), store.prefs.getString(_encKey));
    if (old != null) {
      _keys = old;
      await _keep(old);
      return;
    }
    await _read();
  }

  Future<void> _read() async {
    SyncKeys? keys;
    var failed = false;
    try {
      final parts = (await secrets.read())?.split(':');
      if (parts?.length == 2) keys = _parse(parts![0], parts[1]);
      if (keys == null) appLog.add('sync: no keys, please connect again');
    } catch (e) {
      failed = true;
      // Ohne den Fehler selbst, niemand weiß, was ein Handy hineinschreibt.
      if (_failed == 0) {
        appLog.add('sync: key store not readable (${e.runtimeType})');
      }
    }
    // Inzwischen neu verbunden oder getrennt.
    if (_disposed || _keys != null || address == null) return;
    _failed = failed ? _failed + 1 : 0;
    // [check] versucht es wieder.
    if (failed && _failed < _mostFailed) return;
    _keys = keys;
    _missing = keys == null;
    _kept = null;
    _schedule();
    notifyListeners();
    if (keys != null && _foreground) unawaited(check());
  }

  Future<void> _forget() async {
    try {
      await secrets.delete();
    } catch (e) {
      appLog.add('sync: key store not writable (${e.runtimeType})');
    }
  }

  Future<void>? _reading;
  Future<void> _readAgain() => _reading ??= ready
      .then((_) => _keys == null && configured ? _read() : null)
      .whenComplete(() => _reading = null);

  /// In den Schlüsselspeicher, und aus den Einstellungen erst, wenn sie dort
  /// sicher sind.
  Future<void> _keep(SyncKeys keys) async {
    final auth = toHex(keys.auth), enc = toHex(keys.encryption);
    final text = '$auth:$enc';
    var safe = false;
    try {
      await secrets.write(text);
      safe = await secrets.read() == text;
    } catch (e) {
      appLog.add('sync: key store not writable (${e.runtimeType})');
    }
    // Inzwischen gelten andere.
    if (!identical(_keys, keys)) return;
    if (safe) {
      await store.prefs.remove(_authKey);
      await store.prefs.remove(_encKey);
    } else {
      // Besser als die Verbindung zu verlieren. Der nächste Start versucht es
      // wieder.
      await store.prefs.setString(_authKey, auth);
      await store.prefs.setString(_encKey, enc);
    }
  }

  // Er merkt sich, ob das Handy gerade unterwegs ist.
  SyncClient? _kept;

  SyncClient? get _client {
    final kept = _kept;
    if (kept != null) return kept;
    final a = address == null ? null : SyncClient.parseAddress(address!);
    final keys = _keys;
    if (a == null || keys == null) return null;
    final public = publicAddress;
    return _kept = SyncClient(
      a.host,
      a.port,
      keys,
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
    if (!_loaded) await ready;
    await _savePublic(public);
    await p.remove('sync_seen');
    await p.remove(_uploadsKey);
    _keys = keys;
    _missing = false;
    await _keep(keys);
    await p.setString('sync_address', address.trim());
    _kept = null;
    error = null;
    lastSync = null;
    _schedule();
    notifyListeners();
  }

  Future<void> disconnect() async {
    if (!_loaded) await ready;
    _keys = null;
    _missing = false;
    for (final k in [
      'sync_address',
      _publicKey,
      _authKey,
      _encKey,
      'sync_seen',
      _uploadsKey,
    ]) {
      await store.prefs.remove(k);
    }
    // Darauf muss niemand warten.
    unawaited(_forget());
    _kept = null;
    error = null;
    lastSync = null;
    _schedule();
    notifyListeners();
  }

  /// Inhalt des QR-Codes, der ein zweites Handy verbindet. Leer, solange die
  /// Schlüssel fehlen, etwa gleich nach dem Start.
  String get pairingCode {
    final keys = _keys;
    if (keys == null) return '';
    return _pairPrefix +
        base64Url.encode(
          utf8.encode(
            jsonEncode([
              address,
              toHex(keys.auth),
              toHex(keys.encryption),
              if (publicAddress case final public?) public,
            ]),
          ),
        );
  }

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
    if (_keys == null && configured) {
      return _readAgain().then((_) => _keys == null ? false : sync());
    }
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
    bool stale() {
      final keys = _keys;
      return keys == null || toHex(keys.encryption) != toHex(enc);
    }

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
    if (_keys == null && configured) return _readAgain();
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
      // Der Schlüsselspeicher war vielleicht gesperrt.
      if (_missing && address != null) {
        _missing = false;
        _failed = 0;
      }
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
    _disposed = true;
    store.removeListener(_onStoreChange);
    _poll?.cancel();
    _debounce?.cancel();
    super.dispose();
  }
}
