import 'dart:async';
import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';

import 'crypto.dart';

enum SyncError { unreachable, passphrase, unreadable, protocol, conflict }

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
class SyncClient {
  const SyncClient(this.host, this.port, this.keys);

  static const defaultPort = 47475;
  static const _magic = [0x43, 0x54, 0x53, 0x59]; // CTSY
  static const _maxFrame = 32 * 1024 * 1024;

  final String host;
  final int port;
  final SyncKeys keys;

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
          c.write(bundle);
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

  Future<T> _session<T>(
    String op,
    Map<String, Object?> fields,
    Future<T> Function(_Channel, Map<String, dynamic>) body,
  ) async {
    _Channel? c;
    try {
      c = _Channel(
        await Socket.connect(host, port, timeout: const Duration(seconds: 3)),
      );
      final hello = await c.readJson();
      if (hello['service'] != 'cycle-tracker-sync') {
        throw const SyncException(SyncError.protocol);
      }
      c.writeJson({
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
    } on SocketException {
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

/// Ein Rahmen: "CTSY", 4 Byte Länge, Inhalt.
class _Channel {
  _Channel(this._socket) : _input = StreamIterator(_socket) {
    // Schreibfehler meldet schon das Lesen.
    unawaited(_socket.done.then((_) {}, onError: (_) {}));
  }
  final Socket _socket;
  final StreamIterator<Uint8List> _input;
  Uint8List _rest = Uint8List(0);

  Future<Uint8List> _take(int n) async {
    final out = BytesBuilder(copy: false);
    while (out.length < n) {
      if (_rest.isEmpty) {
        if (!await _input.moveNext().timeout(const Duration(seconds: 10))) {
          throw const SocketException('Verbindung beendet');
        }
        _rest = _input.current;
      }
      final take =
          _rest.length < n - out.length ? _rest.length : n - out.length;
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

  void write(Uint8List data) {
    final h = ByteData(8);
    for (var i = 0; i < 4; i++) {
      h.setUint8(i, SyncClient._magic[i]);
    }
    h.setUint32(4, data.length);
    _socket
      ..add(h.buffer.asUint8List())
      ..add(data);
  }

  void writeJson(Object o) =>
      write(Uint8List.fromList(utf8.encode(jsonEncode(o))));

  void close() {
    unawaited(_input.cancel());
    _socket.destroy();
  }
}
