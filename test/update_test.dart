import 'dart:convert';
import 'dart:io';
import 'dart:math';
import 'dart:typed_data';

import 'package:cycle_tracker/update.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:pointycastle/export.dart';

Map<String, Object?> answer(String v,
        {String? digest, String? url, String? tag}) =>
    {
      'tag_name': tag ?? 'v$v',
      'draft': false,
      'prerelease': false,
      'assets': [
        {
          'name': 'Cycle-Tracker-$v.ipa',
          'size': 5,
          'digest': 'sha256:${'b' * 64}',
          'browser_download_url': 'https://example.com/x.ipa',
        },
        {
          'name': 'Cycle-Tracker-$v.apk',
          'size': 1000,
          'digest': digest ?? 'sha256:${'a' * 64}',
          'browser_download_url': url ??
              'https://github.com/MCsumz/cycle-tracker/releases/download/'
                  'v$v/Cycle-Tracker-$v.apk',
        },
      ],
    };

void main() {
  test('Antwort von GitHub', () {
    final r = Release.parse(answer('0.6.0'))!;
    expect([r.version, r.size, r.sha256], ['0.6.0', 1000, 'a' * 64]);
    expect(Release.decode(r.encode())!.file, r.file);
    for (final bad in [
      null,
      [],
      {'message': 'Not Found'},
      answer('0.6.0', digest: 'md5:1'),
      answer('0.6.0', url: 'https://example.com/Cycle-Tracker-0.6.0.apk'),
      answer('0.6'),
      answer('0.6.0', tag: 'latest'),
      {...answer('0.6.0'), 'prerelease': true},
      {...answer('0.6.0'), 'assets': []},
    ]) {
      expect(Release.parse(bad), isNull, reason: '$bad');
    }
    expect(Release.decode('["x"]'), isNull);
  });

  test('Neuer oder nicht', () {
    bool newer(String a, String b) => Release.parse(answer(a))!.newerThan(b);
    expect(newer('0.10.0', '0.9.9'), isTrue);
    expect(newer('1.0.0', '0.99.99'), isTrue);
    expect(newer('0.6.0', '0.6.0'), isFalse);
    expect(newer('0.5.9', '0.6.0'), isFalse);
  });

  group('Herunterladen', () {
    late HttpServer server;
    late Directory dir;
    late File to;
    final data = List.generate(300000, (i) => Random(i).nextInt(256));
    final hash = SHA256Digest().process(Uint8List.fromList(data));
    var status = 200;
    int? cutAt;
    var ignoreRange = false;
    final ranges = <String?>[];

    setUp(() async {
      status = 200;
      cutAt = null;
      ignoreRange = false;
      ranges.clear();
      dir = Directory.systemTemp.createTempSync('update');
      to = File('${dir.path}/a.apk');
      server = await HttpServer.bind('127.0.0.1', 0);
      server.listen((q) {
        if (q.uri.path == '/weiter') {
          q.response.redirect(Uri.parse('/datei'));
          return;
        }
        final range = q.headers.value('range');
        ranges.add(range);
        q.response.statusCode = status;
        var from = 0;
        if (range != null && !ignoreRange && status == 200) {
          from = int.parse(range.substring(6, range.length - 1));
          q.response
            ..statusCode = 206
            ..headers.set('content-range',
                'bytes $from-${data.length - 1}/${data.length}');
        }
        if (cutAt != null) {
          // Verbindung reißt mitten drin ab.
          final cut = cutAt!;
          cutAt = null;
          q.response.contentLength = data.length - from;
          q.response.add(data.sublist(from, cut));
          // Weniger als angekündigt: Der Server trennt.
          q.response.close().ignore();
          return;
        }
        q.response.add(data.sublist(from));
        q.response.close();
      });
    });
    tearDown(() async {
      await server.close(force: true);
      dir.deleteSync(recursive: true);
    });

    Release at(String path, {int? size, String? sha}) => Release(
        '0.6.0',
        Uri.parse('http://127.0.0.1:${server.port}$path'),
        size ?? data.length,
        sha ??
            [for (final b in hash) b.toRadixString(16).padLeft(2, '0')].join());

    test('richtige Datei, auch über eine Weiterleitung', () async {
      final seen = <double>[];
      expect(
          await const UpdateClient().download(at('/weiter'), to, (p) {
            seen.add(p);
            return true;
          }),
          isTrue);
      expect(to.readAsBytesSync(), data);
      expect(seen.last, 1);
      expect(dir.listSync(), hasLength(1));
    });

    test('falsche Prüfsumme, falsche Größe, Fehler: keine Datei', () async {
      const c = UpdateClient();
      bool go(double _) => true;
      await expectLater(c.download(at('/datei', sha: 'a' * 64), to, go),
          throwsA(isA<DamagedFile>()));
      await expectLater(c.download(at('/datei', size: 1000), to, go),
          throwsA(isA<DamagedFile>()));
      status = 404;
      await expectLater(
          c.download(at('/datei'), to, go), throwsA(isA<HttpException>()));
      expect(dir.listSync(), isEmpty);
    });

    test('nach einem Abriss geht es dort weiter', () async {
      const c = UpdateClient();
      final part = File('${to.path}.part');
      bool go(double _) => true;
      // Angehalten: Der Rest bleibt, die fertige Datei gibt es nicht.
      expect(await c.download(at('/datei'), to, (_) => false), isFalse);
      expect(to.existsSync(), isFalse);
      part.writeAsBytesSync(data.sublist(0, 1000));

      cutAt = 100000;
      await expectLater(
          c.download(at('/weiter'), to, go), throwsA(isA<IOException>()));
      expect(ranges.last, 'bytes=1000-');
      final got = part.lengthSync();
      expect(got, greaterThan(1000));
      expect(part.readAsBytesSync(), data.sublist(0, got));

      final seen = <double>[];
      expect(
          await c.download(at('/weiter'), to, (p) {
            seen.add(p);
            return true;
          }),
          isTrue);
      expect(ranges.last, 'bytes=$got-');
      expect(seen.first, greaterThan(got / data.length));
      expect(to.readAsBytesSync(), data);
      expect(part.existsSync(), isFalse);
    });

    test('Rest falsch oder Server kann nicht fortsetzen', () async {
      const c = UpdateClient();
      final part = File('${to.path}.part');
      bool go(double _) => true;
      part.writeAsBytesSync(List.filled(1000, 0));
      await expectLater(
          c.download(at('/datei'), to, go), throwsA(isA<DamagedFile>()));
      expect(dir.listSync(), isEmpty);

      // Kommt alles von vorne, wird der Rest überschrieben.
      ignoreRange = true;
      part.writeAsBytesSync(List.filled(1000, 0));
      expect(await c.download(at('/datei'), to, go), isTrue);
      expect(to.readAsBytesSync(), data);
      to.deleteSync();

      // Schon alles da, nur noch prüfen.
      ranges.clear();
      part.writeAsBytesSync(data);
      expect(await c.download(at('/datei'), to, go), isTrue);
      expect(ranges, isEmpty);
    });
  });

  test('Die neueste Version, ohne jedes Mal die API zu fragen', () async {
    final asked = <String>[];
    var tag = 'v9.0.0';
    final server = await HttpServer.bind('127.0.0.1', 0);
    addTearDown(() => server.close(force: true));
    server.listen((q) {
      asked.add(q.uri.path);
      const repo = 'MCsumz/cycle-tracker';
      switch (q.uri.path) {
        case '/github.com/$repo/releases/latest':
          q.response
            ..statusCode = 302
            ..headers.set('location',
                'https://github.com/$repo/releases${tag.isEmpty ? '' : '/tag/$tag'}');
        case '/api.github.com/repos/$repo/releases/tags/v9.0.0':
          q.response.write(jsonEncode(answer('9.0.0')));
        case '/raw.githubusercontent.com/$repo/v9.0.0/CHANGELOG.md':
          q.response.write('## 9.0.0 - 2027-01-02');
        default:
          q.response.statusCode = 404;
      }
      q.response.close();
    });
    final client = UpdateClient(
        url: (host, path) =>
            Uri.parse('http://127.0.0.1:${server.port}/$host$path'));
    for (var i = 0; i < 3; i++) {
      expect((await client.latest())!.version, '9.0.0');
    }
    expect(asked.where((p) => p.startsWith('/api')), hasLength(1));
    expect(await client.changelog(), '## 9.0.0 - 2027-01-02');
    tag = '';
    await expectLater(client.latest(), throwsA(isA<HttpException>()));
    expect(await client.changelog(), isNull);
  });
}
