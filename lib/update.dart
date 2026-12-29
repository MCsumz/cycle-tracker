import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:pointycastle/export.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'sync/crypto.dart' show toHex;
import 'version.dart';

const _repo = 'MCsumz/cycle-tracker';

/// Eine Version zum Herunterladen für Android.
class Release {
  const Release(this.version, this.file, this.size, this.sha256);
  final String version;
  final Uri file;
  final int size;
  final String sha256;

  Uri get page => Uri.parse('https://github.com/$_repo/releases/tag/v$version');

  static final _version = RegExp(r'^\d{1,4}\.\d{1,4}\.\d{1,4}$');
  static final _hash = RegExp(r'^sha256:([0-9a-f]{64})$');

  /// Liest die Antwort von GitHub. Alles Unerwartete zählt als kein Update,
  /// auch eine Datei ohne Prüfsumme oder von einer anderen Adresse.
  static Release? parse(Object? json) {
    if (json is! Map || json['draft'] == true || json['prerelease'] == true) {
      return null;
    }
    final tag = json['tag_name'];
    final assets = json['assets'];
    if (tag is! String || !tag.startsWith('v') || assets is! List) return null;
    final version = tag.substring(1);
    if (!_version.hasMatch(version)) return null;
    final name = 'Cycle-Tracker-$version.apk';
    for (final a in assets) {
      if (a is! Map || a['name'] != name) continue;
      final size = a['size'];
      final digest = a['digest'];
      final hash = digest is String ? _hash.firstMatch(digest)?.group(1) : null;
      final url = 'https://github.com/$_repo/releases/download/$tag/$name';
      if (hash == null || size is! int || size <= 0 || size > 500 << 20) {
        return null;
      }
      if (a['browser_download_url'] != url) return null;
      return Release(version, Uri.parse(url), size, hash);
    }
    return null;
  }

  bool newerThan(String other) {
    List<int> parts(String v) => [for (final p in v.split('.')) int.parse(p)];
    final a = parts(version), b = parts(other);
    for (var i = 0; i < 3; i++) {
      if (a[i] != b[i]) return a[i] > b[i];
    }
    return false;
  }

  String encode() => jsonEncode([version, '$file', size, sha256]);

  static Release? decode(String? s) {
    if (s == null) return null;
    try {
      final [String v, String f, int size, String h] = jsonDecode(s) as List;
      return _version.hasMatch(v) ? Release(v, Uri.parse(f), size, h) : null;
    } catch (_) {
      return null;
    }
  }
}

/// Die heruntergeladene Datei ist nicht die veröffentlichte.
class DamagedFile implements Exception {}

/// Verbindung zu GitHub. In den Tests ersetzt.
class UpdateClient {
  const UpdateClient();
  static const _timeout = Duration(seconds: 15);

  HttpClient _client() => HttpClient()
    ..connectionTimeout = _timeout
    ..userAgent = 'cycle-tracker';

  Future<Release?> latest() async {
    final client = _client();
    try {
      final request = await client.getUrl(
          Uri.parse('https://api.github.com/repos/$_repo/releases/latest'));
      request.headers.set('Accept', 'application/vnd.github+json');
      final response = await request.close().timeout(_timeout);
      if (response.statusCode != 200) {
        throw HttpException('${response.statusCode}');
      }
      final body = await utf8.decodeStream(response).timeout(_timeout);
      return Release.parse(jsonDecode(body));
    } finally {
      client.close(force: true);
    }
  }

  /// Lädt nach [to]. Die Datei gibt es danach nur, wenn Größe und Prüfsumme
  /// stimmen. [onProgress] bekommt 0 bis 1 und gibt false zum Abbrechen
  /// zurück.
  Future<bool> download(
      Release r, File to, bool Function(double) onProgress) async {
    final part = File('${to.path}.part');
    final client = _client();
    IOSink? sink;
    try {
      final request = await client.getUrl(r.file);
      final response = await request.close().timeout(_timeout);
      if (response.statusCode != 200) {
        throw HttpException('${response.statusCode}');
      }
      sink = part.openWrite();
      final hash = SHA256Digest();
      var received = 0;
      await for (final chunk in response.timeout(_timeout)) {
        received += chunk.length;
        if (received > r.size) throw DamagedFile();
        final bytes = chunk is Uint8List ? chunk : Uint8List.fromList(chunk);
        hash.update(bytes, 0, bytes.length);
        sink.add(bytes);
        if (!onProgress(received / r.size)) return false;
      }
      await sink.close();
      sink = null;
      final digest = Uint8List(32);
      hash.doFinal(digest, 0);
      if (received != r.size || toHex(digest) != r.sha256) throw DamagedFile();
      await part.rename(to.path);
      return true;
    } finally {
      client.close(force: true);
      try {
        await sink?.close();
      } catch (_) {}
      if (part.existsSync()) part.deleteSync();
    }
  }
}

/// Zugriff auf das Handy. In den Tests ersetzt.
class UpdatePhone {
  const UpdatePhone();
  static const _channel = MethodChannel('cycle_tracker/update');

  /// Am iPhone darf sich keine App selbst ersetzen.
  bool get canInstall => defaultTargetPlatform == TargetPlatform.android;

  /// Ordner für die heruntergeladene Datei.
  Future<Directory> folder() async =>
      Directory((await _channel.invokeMethod<String>('folder'))!);

  /// Öffnet die Installation von Android, dort muss man noch zustimmen.
  Future<void> install(File apk) =>
      _channel.invokeMethod<void>('install', apk.path);

  /// Im Browser.
  Future<void> open(Uri uri) => _channel.invokeMethod<void>('open', '$uri');
}

enum UpdateError { offline, damaged, install, browser }

/// Sucht nach einer neuen Version und bereitet sie vor. Nichts davon ist
/// Pflicht: Man kann verschieben und das Suchen ganz ausschalten.
/// Am iPhone führt es nur zur Seite auf GitHub, installiert wird von Hand.
class Updater extends ChangeNotifier {
  Updater(this.prefs,
      {this.client = const UpdateClient(),
      this.phone = const UpdatePhone(),
      this.current = appVersion,
      DateTime Function()? now})
      : _now = now ?? DateTime.now {
    final r = Release.decode(prefs.getString(_foundKey));
    if (r != null && r.newerThan(current)) _available = r;
  }

  static const _autoKey = 'update_auto';
  static const _checkedKey = 'update_checked';
  static const _foundKey = 'update_found';
  static const _laterKey = 'update_later';

  static const every = Duration(hours: 24);
  static const postpone = Duration(days: 3);

  /// Nach einem Fehlschlag, zum Beispiel ohne Internet.
  static const _retry = Duration(hours: 1);

  final SharedPreferences prefs;
  final UpdateClient client;
  final UpdatePhone phone;
  final String current;
  final DateTime Function() _now;

  Release? _available;
  DateTime? _failed;
  bool _cancel = false;

  /// Neuere Version, falls es eine gibt.
  Release? get available => _available;
  bool checking = false;

  /// 0 bis 1 während des Herunterladens.
  double? progress;
  UpdateError? error;

  bool get auto => prefs.getBool(_autoKey) ?? true;

  Future<void> setAuto(bool on) async {
    await prefs.setBool(_autoKey, on);
    notifyListeners();
    if (on) await checkIfDue();
  }

  DateTime? _time(String key) {
    final ms = prefs.getInt(key);
    return ms == null ? null : DateTime.fromMillisecondsSinceEpoch(ms);
  }

  /// Zuletzt mit Erfolg gesucht.
  DateTime? get lastCheck => _time(_checkedKey);

  /// Liegt [t] weniger als [d] zurück? Eine verstellte Uhr zählt nicht.
  bool _within(DateTime? t, Duration d) {
    if (t == null) return false;
    final age = _now().difference(t);
    return !age.isNegative && age < d;
  }

  /// Soll jetzt von selbst gefragt werden?
  bool get shouldAsk =>
      auto && _available != null && !_within(_time(_laterKey), postpone);

  Future<void> later() async {
    await prefs.setInt(_laterKey, _now().millisecondsSinceEpoch);
    notifyListeners();
  }

  Future<void> checkIfDue() async {
    if (!auto || _within(lastCheck, every) || _within(_failed, _retry)) return;
    await check();
    // Beim Suchen im Hintergrund stört eine Fehlermeldung nur.
    if (error == UpdateError.offline) {
      error = null;
      notifyListeners();
    }
  }

  Future<void> check() async {
    if (checking || progress != null) return;
    checking = true;
    error = null;
    notifyListeners();
    try {
      final r = await client.latest();
      _available = r != null && r.newerThan(current) ? r : null;
      _failed = null;
      await prefs.setInt(_checkedKey, _now().millisecondsSinceEpoch);
      if (_available == null) {
        await prefs.remove(_foundKey);
      } else {
        await prefs.setString(_foundKey, _available!.encode());
      }
    } catch (_) {
      _failed = _now();
      error = UpdateError.offline;
    } finally {
      checking = false;
      notifyListeners();
    }
  }

  void cancel() => _cancel = true;

  /// Die Seite der neuen Version auf GitHub.
  Future<void> openPage() async {
    final r = _available;
    if (r == null) return;
    error = null;
    try {
      await phone.open(r.page);
    } catch (_) {
      error = UpdateError.browser;
    }
    notifyListeners();
  }

  /// Herunterladen, prüfen und die Installation öffnen.
  Future<void> update() async {
    final r = _available;
    if (r == null || progress != null) return;
    if (!phone.canInstall) return openPage();
    error = null;
    _cancel = false;
    progress = 0;
    notifyListeners();
    try {
      final folder = await phone.folder();
      final apk = File('${folder.path}/Cycle-Tracker-${r.version}.apk');
      await _tidy(folder, keep: apk.path);
      if (!apk.existsSync() || apk.lengthSync() != r.size) {
        var shown = 0;
        final done = await client.download(r, apk, (p) {
          // Nur ganze Prozent, sonst baut die Seite dauernd neu.
          final percent = (p * 100).floor();
          if (percent != shown) {
            shown = percent;
            progress = p;
            notifyListeners();
          }
          return !_cancel;
        });
        if (!done || _cancel) return;
      }
      try {
        await phone.install(apk);
      } catch (_) {
        error = UpdateError.install;
      }
    } on DamagedFile {
      error = UpdateError.damaged;
    } catch (_) {
      error = UpdateError.offline;
    } finally {
      progress = null;
      notifyListeners();
    }
  }

  /// Nach einem Update liegt die alte Datei sonst weiter herum.
  Future<void> tidy() async {
    if (!phone.canInstall || progress != null) return;
    try {
      final r = _available;
      final folder = await phone.folder();
      await _tidy(folder,
          keep: r == null
              ? null
              : '${folder.path}/Cycle-Tracker-${r.version}.apk');
    } catch (_) {}
  }

  Future<void> _tidy(Directory folder, {String? keep}) async {
    if (!folder.existsSync()) folder.createSync(recursive: true);
    for (final f in folder.listSync()) {
      if (f.path != keep) f.deleteSync(recursive: true);
    }
  }
}
