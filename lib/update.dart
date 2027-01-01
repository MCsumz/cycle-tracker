import 'dart:async';
import 'dart:convert';
import 'dart:io';
import 'dart:isolate';
import 'dart:math';

import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:pointycastle/export.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'log.dart';
import 'sync/crypto.dart' show toHex;
import 'version.dart';

const _repo = 'MCsumz/cycle-tracker';

/// Eine Version zum Herunterladen für Android.
class Release {
  const Release(this.version, this.file, this.size, this.sha256,
      [this.notes = '']);
  final String version;
  final Uri file;
  final int size;
  final String sha256;

  /// Was neu ist, wie es auf GitHub steht.
  final String notes;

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
      final body = json['body'];
      return Release(version, Uri.parse(url), size, hash,
          body is String ? body.substring(0, min(body.length, 10000)) : '');
    }
    return null;
  }

  bool newerThan(String other) => isNewer(version, other);

  static bool isNewer(String version, String other) {
    List<int> parts(String v) => [for (final p in v.split('.')) int.parse(p)];
    final a = parts(version), b = parts(other);
    for (var i = 0; i < 3; i++) {
      if (a[i] != b[i]) return a[i] > b[i];
    }
    return false;
  }

  String encode() => jsonEncode([version, '$file', size, sha256, notes]);

  static Release? decode(String? s) {
    if (s == null) return null;
    try {
      // Bis 0.7.0 ohne den Text.
      final [String v, String f, int size, String h, ...rest] =
          jsonDecode(s) as List;
      return _version.hasMatch(v)
          ? Release(v, Uri.parse(f), size, h,
              rest.isEmpty ? '' : rest.first as String)
          : null;
    } catch (_) {
      return null;
    }
  }
}

/// Die heruntergeladene Datei ist nicht die veröffentlichte.
class DamagedFile implements Exception {}

/// Verbindung zu GitHub. In den Tests ersetzt.
class UpdateClient {
  const UpdateClient({this.url = Uri.https});

  /// Für die Tests.
  final Uri Function(String host, String path) url;
  static const _timeout = Duration(seconds: 15);

  HttpClient _client() => HttpClient()
    ..connectionTimeout = _timeout
    ..userAgent = 'cycle-tracker';

  static final _tagged = RegExp(r'/releases/tag/v(\d+\.\d+\.\d+)$');

  /// Zuletzt gefunden.
  static Release? _known;

  Future<Release?> latest() async {
    final version = await _newest();
    if (_known?.version == version) return _known;
    final text = await _text(
        url('api.github.com', '/repos/$_repo/releases/tags/v$version'));
    return _known = Release.parse(jsonDecode(text));
  }

  /// Die Adresse der neuesten Version leitet auf die mit ihrer Nummer weiter.
  /// Danach darf man beliebig oft fragen, GitHubs API dagegen antwortet einem
  /// ganzen Haushalt nur 60-mal in der Stunde.
  Future<String> _newest() async {
    final client = _client();
    try {
      final request =
          await client.getUrl(url('github.com', '/$_repo/releases/latest'));
      request.followRedirects = false;
      final response = await request.close().timeout(_timeout);
      final to = response.headers.value(HttpHeaders.locationHeader) ?? '';
      return _tagged.firstMatch(to)?[1] ??
          (throw HttpException('${response.statusCode}'));
    } finally {
      client.close(force: true);
    }
  }

  /// Das Änderungsprotokoll, wie es in der neuesten Version steht, auch mit
  /// allem zwischen ihr und der installierten. null ohne Verbindung.
  Future<String?> changelog() async {
    try {
      final version = await _newest();
      return await _text(url(
          'raw.githubusercontent.com', '/$_repo/v$version/CHANGELOG.md'));
    } on Exception {
      return null;
    }
  }

  Future<String> _text(Uri from) async {
    final client = _client();
    try {
      final request = await client.getUrl(from);
      final response = await request.close().timeout(_timeout);
      if (response.statusCode != 200) {
        throw HttpException('${response.statusCode}');
      }
      return await utf8.decodeStream(response).timeout(_timeout);
    } finally {
      client.close(force: true);
    }
  }

  /// Lädt nach [to]. Die Datei gibt es danach nur, wenn Größe und Prüfsumme
  /// stimmen. Nach einer Unterbrechung geht es dort weiter, wo es aufgehört
  /// hat. [onProgress] bekommt 0 bis 1 und gibt false zum Anhalten zurück.
  Future<bool> download(
      Release r, File to, bool Function(double) onProgress) async {
    final part = File('${to.path}.part');
    var received = part.existsSync() ? part.lengthSync() : 0;
    if (received > r.size) {
      part.deleteSync();
      received = 0;
    }
    if (received < r.size) {
      final client = _client();
      IOSink? sink;
      try {
        final request = await client.getUrl(r.file);
        if (received > 0) request.headers.set('Range', 'bytes=$received-');
        final response = await request.close().timeout(_timeout);
        final resumed = response.statusCode == 206 &&
            (response.headers.value('content-range') ?? '')
                .startsWith('bytes $received-');
        if (!resumed && response.statusCode != 200) {
          // Passt der Rest nicht, beim nächsten Mal von vorne.
          if (received > 0 && response.statusCode < 500) part.deleteSync();
          throw HttpException('${response.statusCode}');
        }
        if (!resumed) received = 0;
        sink = part.openWrite(mode: resumed ? FileMode.append : FileMode.write);
        await for (final chunk in response.timeout(_timeout)) {
          received += chunk.length;
          if (received > r.size) break;
          sink.add(chunk);
          if (!onProgress(received / r.size)) return false;
        }
      } finally {
        client.close(force: true);
        await sink?.close();
      }
      if (received < r.size) throw const HttpException('unvollständig');
    }
    if (received != r.size || await _hashOf(part.path) != r.sha256) {
      part.deleteSync();
      throw DamagedFile();
    }
    await part.rename(to.path);
    return true;
  }

  /// In einem eigenen Isolate, damit die Anzeige nicht hängt.
  static Future<String> _hashOf(String path) => Isolate.run(() => _hash(path));

  static String _hash(String path) {
    final digest = SHA256Digest();
    final file = File(path).openSync();
    try {
      final buffer = Uint8List(1 << 16);
      for (int n; (n = file.readIntoSync(buffer)) > 0;) {
        digest.update(buffer, 0, n);
      }
    } finally {
      file.closeSync();
    }
    final out = Uint8List(32);
    digest.doFinal(out, 0);
    return toHex(out);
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
    // Schon installiert, vielleicht von Hand. Sonst gälte die nächste Version
    // noch stundenlang als gewünscht und würde nicht angeboten.
    if (_available == null) unawaited(prefs.remove(_wantedKey));
  }

  static const _autoKey = 'update_auto';
  static const _checkedKey = 'update_checked';
  static const _foundKey = 'update_found';
  static const _laterKey = 'update_later';
  static const _laterVersionKey = 'update_later_version';
  static const _wantedKey = 'update_wanted';
  static const _skippedKey = 'update_skipped';

  /// Beim Öffnen der App immer, solange sie offen ist und beim Zurückkommen
  /// höchstens so oft.
  static const every = Duration(minutes: 5);

  /// Nach einem Fehlschlag früher, etwa weil das Handy noch kein Netz hatte.
  static const again = Duration(minutes: 1);
  static const postpone = Duration(days: 3);

  /// So lange gilt ein Tippen auf Aktualisieren, auch wenn die App dazwischen
  /// geschlossen wird.
  static const _wantedFor = Duration(hours: 12);

  /// So oft geht es nach einer Unterbrechung von selbst weiter.
  static const _retries = 5;

  final SharedPreferences prefs;
  final UpdateClient client;
  final UpdatePhone phone;
  final String current;
  final DateTime Function() _now;

  Release? _available;

  /// Zuletzt versucht, seit die App läuft.
  DateTime? _tried;
  bool _reached = false;

  /// Seit dem Start gezeigt und ohne Antwort geschlossen.
  String? _closed;
  bool _cancel = false;
  bool _front = true;

  /// Neuere Version, falls es eine gibt.
  Release? get available => _available;
  bool checking = false;

  /// 0 bis 1 während des Herunterladens.
  double? progress;

  /// Fertig geladen und geprüft, es fehlt nur noch die Installation.
  bool ready = false;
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
      auto &&
      _available != null &&
      !skipped &&
      _available!.version != _closed &&
      !(_available!.version == prefs.getString(_laterVersionKey) &&
          _within(_time(_laterKey), postpone));

  /// Diese Version auslassen. Unter Mehr gibt es sie weiterhin, aber die
  /// geladene Datei braucht nur Platz.
  bool get skipped =>
      _available != null && prefs.getString(_skippedKey) == _available!.version;

  Future<void> skip() async {
    final r = _available;
    if (r == null) return;
    await prefs.setString(_skippedKey, r.version);
    await prefs.remove(_wantedKey);
    notifyListeners();
    await tidy();
  }

  /// Verschiebt nur diese Version, eine neuere wird trotzdem angeboten.
  Future<void> later() async {
    final r = _available;
    if (r == null) return;
    await prefs.remove(_wantedKey);
    await prefs.setString(_laterVersionKey, r.version);
    await prefs.setInt(_laterKey, _now().millisecondsSinceEpoch);
    notifyListeners();
  }

  /// Das Fenster ging ohne Antwort zu: erst beim nächsten Start wieder.
  void closed() => _closed = _available?.version;

  Future<void> checkIfDue() async {
    if (!auto || _within(_tried, _reached ? every : again)) return;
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
    _tried = _now();
    _reached = false;
    error = null;
    notifyListeners();
    try {
      final r = await client.latest();
      _reached = true;
      if (r?.version != _available?.version) ready = false;
      _available = r != null && r.newerThan(current) ? r : null;
      await prefs.setInt(_checkedKey, _now().millisecondsSinceEpoch);
      if (_available == null) {
        await prefs.remove(_foundKey);
      } else {
        await prefs.setString(_foundKey, _available!.encode());
      }
      appLog.add('update: newest is ${r?.version}');
    } catch (e) {
      appLog.error('update check', e);
      error = UpdateError.offline;
    } finally {
      checking = false;
      notifyListeners();
    }
  }

  /// Will man die Installation, und sie ging noch nicht auf?
  bool get wanted => _within(_time(_wantedKey), _wantedFor);

  Future<void> cancel() async {
    _cancel = true;
    appLog.add('update: cancelled');
    await prefs.remove(_wantedKey);
  }

  /// Ist die App offen und entsperrt? Aus dem Hintergrund lässt Android die
  /// Installation nicht aufgehen, und dort bricht auch das Laden oft ab.
  /// Beides wird beim Zurückkommen nachgeholt.
  Future<void> setFront(bool front) async {
    _front = front;
    final r = _available;
    if (front && phone.canInstall && r != null && wanted) await _run(r);
  }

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
    // Doch nicht ausgelassen, sonst räumte [tidy] die Datei gleich weg.
    await prefs.remove(_skippedKey);
    await prefs.setInt(_wantedKey, _now().millisecondsSinceEpoch);
    await _run(r);
  }

  Future<File> _apk(Release r) async =>
      File('${(await phone.folder()).path}/Cycle-Tracker-${r.version}.apk');

  Future<void> _run(Release r) async {
    if (progress != null) return;
    _cancel = false;
    error = null;
    progress = 0;
    notifyListeners();
    try {
      final apk = await _apk(r);
      _tidy(apk.parent, keep: apk.path);
      ready = apk.existsSync();
      if (!ready) {
        final part = File('${apk.path}.part');
        final had = part.existsSync() ? part.lengthSync() : 0;
        appLog
            .add('update: download ${r.version} from ${100 * had ~/ r.size}%');
        ready = await _download(r, apk);
      }
      if (ready) {
        appLog.add('update: ${r.version} ready, '
            '${_front ? 'opening installer' : 'waiting until the app is open'}');
      }
      // Im Hintergrund erst beim Zurückkommen, siehe [setFront].
      if (!ready || _cancel || !_front) return;
      try {
        await phone.install(apk);
      } catch (e) {
        appLog.error('update install', e);
        error = UpdateError.install;
      }
      await prefs.remove(_wantedKey);
    } on DamagedFile {
      appLog.add('update: checksum wrong, deleted');
      error = UpdateError.damaged;
      await prefs.remove(_wantedKey);
    } catch (_) {
      // Bleibt gewünscht: Beim nächsten Öffnen geht es weiter.
      error = UpdateError.offline;
    } finally {
      progress = null;
      notifyListeners();
    }
  }

  /// Lädt und macht nach einer Unterbrechung von selbst weiter.
  Future<bool> _download(Release r, File apk) async {
    var shown = -1;
    var failed = 0;
    while (true) {
      try {
        return await client.download(r, apk, (p) {
          // Nur ganze Prozent, sonst baut die Seite dauernd neu.
          final percent = (p * 100).floor();
          if (percent != shown) {
            shown = percent;
            failed = 0;
            progress = p;
            notifyListeners();
          }
          return !_cancel;
        });
      } on DamagedFile {
        rethrow;
      } catch (e) {
        if (_cancel) return false;
        appLog.error('update download${_front ? '' : ' in background'}', e);
        if (!_front || ++failed > _retries) rethrow;
        await Future<void>.delayed(Duration(seconds: failed));
        if (_cancel) return false;
      }
    }
  }

  /// Beim Start: alte Dateien weg, und schauen, ob schon etwas bereitliegt.
  Future<void> tidy() async {
    if (!phone.canInstall || progress != null) return;
    try {
      final r = _available;
      if (r == null || skipped) {
        final folder = await phone.folder();
        if (progress != null) return;
        _tidy(folder);
        ready = false;
        notifyListeners();
      } else {
        final apk = await _apk(r);
        if (progress != null) return;
        _tidy(apk.parent, keep: apk.path);
        ready = apk.existsSync();
        notifyListeners();
      }
    } catch (_) {}
  }

  void _tidy(Directory folder, {String? keep}) {
    if (!folder.existsSync()) folder.createSync(recursive: true);
    for (final f in folder.listSync()) {
      if (keep == null || (f.path != keep && f.path != '$keep.part')) {
        f.deleteSync(recursive: true);
      }
    }
  }
}
