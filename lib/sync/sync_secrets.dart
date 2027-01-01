import 'package:flutter_secure_storage/flutter_secure_storage.dart';

/// Wo die Schlüssel des Abgleichs liegen: im Schlüsselspeicher des Handys, den
/// weder eine Sicherung noch ein anderes Handy zu sehen bekommt. In Tests
/// austauschbar.
class SyncSecrets {
  const SyncSecrets();
  static const _storage = FlutterSecureStorage(
    // Sonst löscht schon ein misslungenes Lesen alles.
    aOptions: AndroidOptions(resetOnError: false),
    iOptions: IOSOptions(
        accessibility: KeychainAccessibility.first_unlock_this_device),
  );
  static const _key = 'sync_keys';

  Future<String?> read() => _storage.read(key: _key);
  Future<void> write(String value) => _storage.write(key: _key, value: value);
  Future<void> delete() => _storage.delete(key: _key);
}
