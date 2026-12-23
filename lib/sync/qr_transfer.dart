import 'dart:convert';
import 'dart:io';
import 'dart:math';

import '../doc.dart';
import 'crypto.dart';

/// Überträgt alle Daten ohne Netzwerk: als eine Folge von QR-Codes, die das
/// andere Handy abfilmt. Die Reihenfolge ist egal, verpasste Codes kommen in
/// der nächsten Runde wieder.
class QrTransfer {
  static const _prefix = 'CTD1';
  static const _chunk = 420;
  static const _maxFrames = 999;

  static List<String> encode(Doc doc) {
    final data = gzip.encode(utf8.encode(doc.encode()));
    final id = sha256Hex(data).substring(0, 16);
    final n = (data.length / _chunk).ceil();
    return [
      for (var i = 0; i < n; i++)
        '$_prefix:$id:$i:$n:${base64Url.encode(data.sublist(i * _chunk, min(data.length, (i + 1) * _chunk)))}',
    ];
  }

  String? _id;
  int total = 0;
  final _parts = <int, List<int>>{};

  int get received => _parts.length;

  /// Nimmt einen gescannten Code auf. Gibt die Daten zurück, sobald alle Teile
  /// da sind. Fremde Codes werden ignoriert. Wirft [FormatException], wenn das
  /// Ergebnis beschädigt ist.
  Doc? add(String code) {
    final p = code.split(':');
    if (p.length != 5 || p[0] != _prefix) return null;
    final i = int.tryParse(p[2]);
    final n = int.tryParse(p[3]);
    if (i == null || n == null || n < 1 || n > _maxFrames || i < 0 || i >= n) {
      return null;
    }
    if (p[1] != _id || n != total) {
      _id = p[1];
      total = n;
      _parts.clear();
    }
    _parts[i] = base64Url.decode(p[4]);
    if (_parts.length < total) return null;
    final data = [for (var k = 0; k < total; k++) ..._parts[k]!];
    _parts.clear();
    if (sha256Hex(data).substring(0, 16) != _id) {
      throw const FormatException('Beschädigte Übertragung');
    }
    return Doc.parse(utf8.decode(gzip.decode(data)));
  }
}
