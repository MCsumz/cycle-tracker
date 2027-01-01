import 'dart:convert';
import 'dart:isolate';
import 'dart:math';
import 'dart:typed_data';

import 'package:pointycastle/export.dart';

String toHex(List<int> b) =>
    b.map((x) => x.toRadixString(16).padLeft(2, '0')).join();

Uint8List fromHex(String s) {
  if (s.length.isOdd) throw const FormatException('Hex');
  return Uint8List.fromList([
    for (var i = 0; i < s.length; i += 2)
      int.parse(s.substring(i, i + 2), radix: 16),
  ]);
}

Uint8List _utf8(String s) => Uint8List.fromList(utf8.encode(s));

/// Aus der Passphrase entstehen zwei Schlüssel: [auth] weist das Handy beim
/// Server aus, [encryption] verschlüsselt die Daten. Der Server kennt nur den
/// ersten und kann nichts lesen.
class SyncKeys {
  const SyncKeys(this.auth, this.encryption);

  /// Muss zu server/cycle_tracker_sync.py passen.
  static const iterations = 150000;
  static const authSalt = 'Cycle Tracker home sync auth v1';
  static const encryptionSalt = 'Cycle Tracker home sync key v1';

  final Uint8List auth;
  final Uint8List encryption;

  static Future<SyncKeys> derive(String passphrase) => Isolate.run(
        () => SyncKeys(
          _pbkdf2(passphrase, authSalt),
          _pbkdf2(passphrase, encryptionSalt),
        ),
      );

  static Uint8List _pbkdf2(String passphrase, String salt) =>
      (PBKDF2KeyDerivator(HMac(SHA256Digest(), 64))
            ..init(Pbkdf2Parameters(_utf8(salt), iterations, 32)))
          .process(_utf8(passphrase));

  /// Dort antwortet der Server durch einen Tunnel, überall sonst sagt er 404.
  String get webPath => toHex(
        (HMac(SHA256Digest(), 64)..init(KeyParameter(auth)))
            .process(_utf8('web path')),
      ).substring(0, 32);

  Uint8List proof(Uint8List nonce, String op) =>
      (HMac(SHA256Digest(), 64)..init(KeyParameter(auth))).process(
        Uint8List.fromList([...nonce, ...utf8.encode(op)]),
      );
}

String sha256Hex(List<int> data) =>
    toHex(SHA256Digest().process(Uint8List.fromList(data)));

/// AES-256-GCM, die 12 Zufallsbytes stehen vor dem Geheimtext.
class SyncCipher {
  const SyncCipher(this.key);
  final Uint8List key;
  static final _aad = _utf8('cycle-tracker v1');

  GCMBlockCipher _cipher(bool encrypt, Uint8List nonce) =>
      GCMBlockCipher(AESEngine())
        ..init(encrypt, AEADParameters(KeyParameter(key), 128, nonce, _aad));

  Uint8List seal(Uint8List plain) {
    final rnd = Random.secure();
    final nonce = Uint8List.fromList(
      List.generate(12, (_) => rnd.nextInt(256)),
    );
    return Uint8List.fromList([
      ...nonce,
      ..._cipher(true, nonce).process(plain),
    ]);
  }

  /// Wirft [FormatException], wenn Schlüssel oder Inhalt nicht stimmen.
  Uint8List open(Uint8List sealed) {
    if (sealed.length < 28) throw const FormatException('Zu kurz');
    try {
      return _cipher(
        false,
        Uint8List.sublistView(sealed, 0, 12),
      ).process(Uint8List.sublistView(sealed, 12));
    } catch (_) {
      throw const FormatException('Nicht entschlüsselbar');
    }
  }
}
