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

    setUp(() async {
      status = 200;
      dir = Directory.systemTemp.createTempSync('update');
      to = File('${dir.path}/a.apk');
      server = await HttpServer.bind('127.0.0.1', 0);
      server.listen((q) {
        if (q.uri.path == '/weiter') {
          q.response.redirect(Uri.parse('/datei'));
          return;
        }
        q.response.statusCode = status;
        q.response.add(data);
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

    test('falsche Prüfsumme, falsche Größe, Fehler, Abbruch: keine Datei',
        () async {
      const c = UpdateClient();
      bool go(double _) => true;
      await expectLater(c.download(at('/datei', sha: 'a' * 64), to, go),
          throwsA(isA<DamagedFile>()));
      await expectLater(c.download(at('/datei', size: 1000), to, go),
          throwsA(isA<DamagedFile>()));
      await expectLater(c.download(at('/datei', size: 400000), to, go),
          throwsA(isA<DamagedFile>()));
      expect(await c.download(at('/datei'), to, (_) => false), isFalse);
      status = 404;
      await expectLater(
          c.download(at('/datei'), to, go), throwsA(isA<HttpException>()));
      expect(dir.listSync(), isEmpty);
    });
  });
}
