import 'dart:async';
import 'dart:convert';
import 'dart:io';
import 'dart:math' show min;
import 'dart:typed_data';

import 'crypto.dart';

enum SyncError {
  /// Weder zu Hause noch über die Adresse für unterwegs.
  unreachable,
  passphrase,
  unreadable,
  protocol,
  conflict,

  /// Die Adresse für unterwegs antwortet, kennt dieses Handy aber nicht:
  /// falsche Adresse oder andere Passphrase.
  refused,
}

class SyncException implements Exception {
  const SyncException(this.error);
  final SyncError error;
}

/// Wann welches Gerät etwas hochgeladen hat.
typedef Upload = ({DateTime at, String device});

/// [uploads] sind die letzten, neueste zuerst. null = der Server ist zu alt
/// dafür.
typedef ServerState = ({int version, String? lineage, List<Upload>? uploads});

/// Spricht mit server/cycle_tracker_sync.py: eine Verbindung je Anfrage,
/// jede mit einem Nachweis der Passphrase.
///
/// Zu Hause direkt. Anderswo, wenn es eine Adresse [public] gibt, durch einen
/// Tunnel wie den von Cloudflare: dieselben Bytes in einem WebSocket. Die Daten
/// sind auf beiden Wegen verschlüsselt, der Tunnel kann sie nicht lesen.
class SyncClient {
  SyncClient(
    this.host,
    this.port,
    this.keys, {
    this.public,
    DateTime Function() now = DateTime.now,
  }) : _now = now;

  static const defaultPort = 47475;
  static const _magic = [0x43, 0x54, 0x53, 0x59]; // CTSY
  static const _maxFrame = 32 * 1024 * 1024;

  /// War der Server zu Hause nicht zu finden, wird dort so lange nicht gesucht.
  static const awayFor = Duration(seconds: 45);

  /// Kannte die Adresse für unterwegs dieses Handy nicht, bleibt sie so lange
  /// in Ruhe: Der Server zählt falsche Versuche.
  static const refusedFor = Duration(minutes: 15);

  final String host;
  final int port;
  final SyncKeys keys;
  final Uri? public;
  final DateTime Function() _now;
  DateTime? _away;
  DateTime? _refused;

  /// Ob es zuletzt über [public] ging.
  bool get isAway => _away != null;

  /// Gleich wieder zu Hause suchen, etwa wenn die App geöffnet wird.
  void lookForHome() => _away = null;

  /// Beide Wege gleich noch einmal versuchen: Es wartet jemand darauf, und
  /// vielleicht wurde der Tunnel gerade erst eingerichtet.
  void startAfresh() => _away = _refused = null;

  /// "server.local", "10.0.0.20" oder "10.0.0.20:47475".
  static ({String host, int port})? parseAddress(String text) {
    final v =
        text.trim().replaceFirst(RegExp(r'^[a-zA-Z]+://'), '').split('/').first;
    final m = RegExp(r'^([A-Za-z0-9.-]+)(?::(\d{1,5}))?$').firstMatch(v);
    if (m == null) return null;
    final port = m[2] == null ? defaultPort : int.parse(m[2]!);
    if (port < 1 || port > 65535) return null;
    return (host: m[1]!, port: port);
  }

  /// "sync.example.com" oder "https://sync.example.com", nie ohne TLS.
  static Uri? parsePublic(String text) {
    final v = text.trim();
    final uri = Uri.tryParse(v.contains('://') ? v : 'https://$v');
    if (uri == null ||
        uri.scheme != 'https' ||
        !RegExp(r'^[A-Za-z0-9-]+(\.[A-Za-z0-9-]+)+$').hasMatch(uri.host) ||
        uri.userInfo.isNotEmpty ||
        uri.hasQuery ||
        uri.hasFragment) {
      return null;
    }
    return Uri(
      scheme: 'https',
      host: uri.host,
      port: uri.hasPort ? uri.port : null,
    );
  }

  Future<ServerState> status() =>
      _session('status', const {}, (c, r) async => _state(r));

  Future<({ServerState state, Uint8List? bundle})> pull() =>
      _session('pull', const {}, (c, r) async {
        final state = _state(r);
        return (
          state: state,
          bundle: state.version == 0 ? null : await c.read(),
        );
      });

  /// Speichert nur, wenn der Server noch auf dem Stand [base] ist.
  Future<ServerState> push(Uint8List bundle, ServerState base, String device) =>
      _session(
        'push',
        {
          'baseVersion': base.version,
          'lineage': base.lineage,
          'device': device,
        },
        (c, r) async {
          await c.write(bundle);
          final saved = await c.readJson();
          if (saved['ok'] != true) {
            throw const SyncException(SyncError.protocol);
          }
          return _state(saved);
        },
      );

  static ServerState _state(Map<String, dynamic> j) => (
        version: j['version'] as int,
        lineage: j['lineage'] as String?,
        uploads: parseUploads(j['log']),
      );

  /// Unlesbares wird übersprungen, daran soll kein Abgleich scheitern.
  static List<Upload>? parseUploads(Object? log) => log is! List
      ? null
      : [
          for (final e in log)
            if (e case [final String at, final String device])
              if (DateTime.tryParse(at) case final time?)
                (at: time, device: device)
        ];

  /// Fragt einmal zu Hause und, wenn dort niemand ist, noch einmal über
  /// [public].
  Future<T> _session<T>(
    String op,
    Map<String, Object?> fields,
    Future<T> Function(_Channel, Map<String, dynamic>) body,
  ) async {
    final away = _away;
    final public = this.public;
    if (public == null ||
        away == null ||
        _now().difference(away).abs() > awayFor) {
      try {
        final result = await _over(_home, op, fields, body);
        _away = null;
        return result;
      } on SyncException catch (e) {
        // In einem fremden Netz kann etwas anderes dieselbe Adresse haben.
        if (public == null ||
            e.error != SyncError.unreachable && e.error != SyncError.protocol) {
          rethrow;
        }
        _away = _now();
      }
    }
    final refused = _refused;
    if (refused != null && _now().difference(refused).abs() < refusedFor) {
      throw const SyncException(SyncError.refused);
    }
    try {
      return await _over(() => _tunnel(public), op, fields, body);
    } on SyncException catch (e) {
      if (e.error == SyncError.refused) _refused = _now();
      rethrow;
    }
  }

  Future<_Channel> _home() async => _Channel.socket(
        await Socket.connect(host, port, timeout: const Duration(seconds: 3)),
      );

  Future<_Channel> _tunnel(Uri public) async {
    final http = HttpClient()
      ..connectionTimeout = const Duration(seconds: 8)
      ..userAgent = 'cycle-tracker';
    try {
      final socket = await WebSocket.connect(
        '${public.replace(scheme: 'wss', path: '/${keys.webPath}')}',
        compression: CompressionOptions.compressionOff,
        customClient: http,
      ).timeout(const Duration(seconds: 15));
      return _Channel.web(socket);
    } on WebSocketException catch (e) {
      // 404 sagt auch ein Tunnel, der nirgends hinführt.
      throw SyncException(
        e.httpStatusCode == HttpStatus.notFound
            ? SyncError.refused
            : SyncError.unreachable,
      );
    } finally {
      http.close();
    }
  }

  Future<T> _over<T>(
    Future<_Channel> Function() open,
    String op,
    Map<String, Object?> fields,
    Future<T> Function(_Channel, Map<String, dynamic>) body,
  ) async {
    _Channel? c;
    try {
      c = await open();
      final hello = await c.readJson();
      if (hello['service'] != 'cycle-tracker-sync') {
        throw const SyncException(SyncError.protocol);
      }
      await c.writeJson({
        'op': op,
        'proof': toHex(keys.proof(fromHex(hello['nonce'] as String), op)),
        ...fields,
      });
      final r = await c.readJson();
      if (r['ok'] != true) {
        throw SyncException(switch (r['error']) {
          'auth' => SyncError.passphrase,
          'conflict' => SyncError.conflict,
          _ => SyncError.protocol,
        });
      }
      return await body(c, r);
    } on IOException {
      throw const SyncException(SyncError.unreachable);
    } on TimeoutException {
      throw const SyncException(SyncError.unreachable);
    } on FormatException {
      throw const SyncException(SyncError.protocol);
    } on TypeError {
      throw const SyncException(SyncError.protocol);
    } finally {
      c?.close();
    }
  }
}

/// Rahmen in beide Richtungen: "CTSY", 4 Byte Länge, Inhalt.
class _Channel {
  _Channel._(Stream<List<int>> input, this._add, this._end)
      : _input = StreamIterator(input);

  factory _Channel.socket(Socket s) {
    // Schreibfehler meldet schon das Lesen.
    unawaited(s.done.then((_) {}, onError: (_) {}));
    return _Channel._(
      s,
      (piece) {
        s.add(piece);
        return s.flush();
      },
      s.destroy,
    );
  }

  factory _Channel.web(WebSocket s) {
    unawaited(s.done.then((_) {}, onError: (_) {}));
    return _Channel._(
      s.map((m) => m is List<int> ? m : throw const FormatException('Text')),
      (piece) => s.addStream(Stream.value(piece)),
      () => unawaited(s.close().then((_) {}, onError: (_) {})),
    );
  }

  /// Größere nimmt der Server in einem WebSocket nicht.
  static const _piece = 64 * 1024;

  /// Fertig, sobald das Stück unterwegs ist.
  final Future<void> Function(Uint8List piece) _add;
  final void Function() _end;
  final StreamIterator<List<int>> _input;
  Uint8List _rest = Uint8List(0);

  Future<Uint8List> _take(int n) async {
    final out = BytesBuilder(copy: false);
    while (out.length < n) {
      if (_rest.isEmpty) {
        // Der Server schreibt vielleicht noch auf seine Platte.
        if (!await _input.moveNext().timeout(const Duration(seconds: 20))) {
          throw const SocketException('Verbindung beendet');
        }
        final next = _input.current;
        _rest = next is Uint8List ? next : Uint8List.fromList(next);
      }
      final take = min(_rest.length, n - out.length);
      out.add(Uint8List.sublistView(_rest, 0, take));
      _rest = Uint8List.sublistView(_rest, take);
    }
    return out.takeBytes();
  }

  Future<Uint8List> read() async {
    final h = await _take(8);
    for (var i = 0; i < 4; i++) {
      if (h[i] != SyncClient._magic[i]) throw const FormatException('Rahmen');
    }
    final n = ByteData.sublistView(h).getUint32(4);
    if (n > SyncClient._maxFrame) throw const FormatException('Zu groß');
    return _take(n);
  }

  Future<Map<String, dynamic>> readJson() async =>
      jsonDecode(utf8.decode(await read())) as Map<String, dynamic>;

  /// Die Zeitgrenze gilt je Stück, nicht für alles: Über mobile Daten dauert
  /// Großes lange.
  Future<void> write(Uint8List data) async {
    final all = Uint8List(8 + data.length)
      ..setAll(0, SyncClient._magic)
      ..setAll(8, data);
    ByteData.sublistView(all).setUint32(4, data.length);
    try {
      for (var i = 0; i < all.length; i += _piece) {
        await _add(
          Uint8List.sublistView(all, i, min(i + _piece, all.length)),
        ).timeout(const Duration(seconds: 20));
      }
    } on StateError {
      throw const SocketException('Verbindung beendet');
    }
  }

  Future<void> writeJson(Object o) =>
      write(Uint8List.fromList(utf8.encode(jsonEncode(o))));

  void close() {
    unawaited(_input.cancel().then((_) {}, onError: (_) {}));
    _end();
  }
}
