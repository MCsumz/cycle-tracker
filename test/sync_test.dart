import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:cycle_tracker/doc.dart';
import 'package:cycle_tracker/models.dart';
import 'package:cycle_tracker/store.dart';
import 'package:cycle_tracker/sync/client.dart';
import 'package:cycle_tracker/sync/crypto.dart';
import 'package:cycle_tracker/sync/home_sync.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

final today = DateTime.utc(2026, 12, 23);
final d1 = addDays(today, -30);

/// Ein Handy mit eigenem Speicher und eigener Uhr.
class Phone {
  late Store store;
  late HomeSync sync;
  int clock = 1000;

  static Future<Phone> create([Map<String, Object> prefs = const {}]) async {
    final p = Phone();
    // Jedes Handy braucht seinen eigenen Speicher.
    // ignore: invalid_use_of_visible_for_testing_member
    SharedPreferences.resetStatic();
    SharedPreferences.setMockInitialValues(prefs);
    p.store = await Store.load(today: today, now: () => p.clock);
    p.sync = HomeSync(p.store);
    return p;
  }
}

class Server {
  Server(this.process, this.port, this.dir);
  final Process process;
  final int port;
  final Directory dir;

  static Future<Server> start(String passphrase) async {
    final dir = await Directory.systemTemp.createTemp('cycle-sync');
    final pass = File('${dir.path}/pass')..writeAsStringSync(passphrase);
    const script = 'server/cycle_tracker_sync.py';
    final init = await Process.run('python3', [
      script, 'init', '--data', '${dir.path}/d', //
      '--passphrase-file', pass.path,
    ]);
    expect(init.exitCode, 0, reason: '${init.stderr}');
    final probe = await ServerSocket.bind('127.0.0.1', 0);
    final port = probe.port;
    await probe.close();
    final p = await Process.start('python3', [
      script, 'serve', '--data', '${dir.path}/d', //
      '--bind', '127.0.0.1', '--port', '$port',
    ]);
    p.stderr.transform(utf8.decoder).listen(stderr.write);
    // Weiter mitlesen, sonst bricht dem Server die Ausgabe weg.
    final ready = Completer<void>();
    p.stdout.transform(utf8.decoder).listen((l) {
      if (l.contains('port') && !ready.isCompleted) ready.complete();
    });
    await ready.future.timeout(const Duration(seconds: 10));
    return Server(p, port, dir);
  }

  String get address => '127.0.0.1:$port';

  Future<void> stop() async {
    process.kill();
    await process.exitCode;
    await dir.delete(recursive: true);
  }
}

void main() {
  group('Datenformat', () {
    test('Einträge überstehen Speichern, Kompaktform und Laden', () async {
      final p = await Phone.create();
      const log = DayLog(
          bleeding: Bleeding.heavy,
          pain: 2,
          tempCenti: 3655,
          disturbed: true,
          mucus: Mucus.creamy,
          lh: LhTest.negative,
          ovulationPain: true,
          sex: Sex.protected,
          note: 'Test äöű');
      await p.store.addPeriod(d1);
      await p.store.setPeriodEnd(p.store.data.periods.single, addDays(d1, 4));
      await p.store.setLog(d1, log);
      await p.store.accept();
      final again = await Store.load(today: today);
      expect(again.log(d1).toFields(), log.toFields());
      expect(again.data.periods.single.length, 5);
      expect(again.data.accepted, isTrue);
      final doc = Doc.parse(p.store.doc.encodeCompact());
      expect(doc.encode(), p.store.doc.encode());
    });

    test('Daten aus 0.1.0 werden übernommen', () async {
      final old = jsonEncode({
        'format': 1,
        'accepted': true,
        'specialSituation': true,
        'periods': [
          {'start': '2026-11-01', 'end': '2026-11-05'},
          {'start': '2026-11-29'},
        ],
        'logs': {
          '2026-11-03': {'temp': 3650, 'disturbed': true, 'pain': 1},
        },
      });
      final p = await Phone.create({'data': old});
      expect(p.store.data.periods, hasLength(2));
      expect(p.store.data.periods.first.length, 5);
      expect(p.store.data.accepted, isTrue);
      expect(p.store.data.specialSituation, isTrue);
      expect(p.store.data.strictMode, isFalse);
      final l = p.store.log(DateTime.utc(2026, 11, 3));
      expect((l.tempCenti, l.disturbed, l.pain), (3650, true, 1));
    });

    test('Unsinn wird abgelehnt', () {
      for (final s in [
        '',
        'Hallo',
        '[]',
        '{"format":3}',
        'CTX1:abc',
        '{"format":2,"e":{"p/2026-13-45":[1,""]}}',
        '{"format":2,"e":{"p/2026-12-10":[1,"2026-12-01"]}}',
        '{"format":2,"e":{"l/2026-12-10/temp":[1,"x"]}}',
      ]) {
        expect(() => Doc.parse(s), throwsFormatException, reason: s);
      }
    });
  });

  group('Zusammenführen', () {
    test('Reihenfolge ist egal, Gelöschtes bleibt gelöscht', () async {
      final a = await Phone.create(), b = await Phone.create();
      await a.store.addPeriod(d1);
      await b.store.mergeIn(a.store.doc);
      expect(b.store.data.periods, hasLength(1));
      a.clock = 2000;
      await a.store.removePeriod(a.store.data.periods.single);
      b.clock = 1500;
      await b.store.setLog(today, const DayLog(tempCenti: 3650));
      final ab = Doc.parse(a.store.doc.encode())..merge(b.store.doc);
      final ba = Doc.parse(b.store.doc.encode())..merge(a.store.doc);
      expect(ab.encode(), ba.encode());
      expect(ab.toData().periods, isEmpty);
      expect(ab.toData().logs, hasLength(1));
      expect(ab.merge(ba), isFalse);
    });

    test('verschiedene Felder am selben Tag bleiben beide erhalten', () async {
      final a = await Phone.create(), b = await Phone.create();
      await a.store.setLog(today, const DayLog(tempCenti: 3650));
      // b hat das Blatt schon offen, während die Temperatur eintrifft.
      final opened = b.store.log(today);
      await b.store.mergeIn(a.store.doc);
      await b.store
          .setLog(today, const DayLog(sex: Sex.protected), before: opened);
      expect(b.store.log(today).tempCenti, 3650);
      expect(b.store.log(today).sex, Sex.protected);
    });

    test('Wiederherstellen setzt sich auch am anderen Handy durch', () async {
      final a = await Phone.create(), b = await Phone.create();
      await a.store.addPeriod(d1);
      final backup = Doc.parse(a.store.doc.encode());
      a.clock = 2000;
      await a.store.removePeriod(a.store.data.periods.single);
      await a.store.addPeriod(today);
      await b.store.mergeIn(a.store.doc);
      a.clock = 3000;
      await a.store.restore(backup);
      await b.store.mergeIn(a.store.doc);
      expect(b.store.data.periods.single.start, d1);
    });
  });

  test('Verschlüsselung erkennt falschen Schlüssel und Änderungen', () {
    final c = SyncCipher(fromHex('11' * 32));
    final plain = utf8.encode('Hallo');
    final sealed = c.seal(plain);
    expect(c.open(sealed), plain);
    expect(() => SyncCipher(fromHex('22' * 32)).open(sealed),
        throwsFormatException);
    sealed[15] ^= 1;
    expect(() => c.open(sealed), throwsFormatException);
  });

  test('Uploads: alter Server und Unlesbares', () {
    expect(SyncClient.parseUploads(null), isNull);
    expect(
        SyncClient.parseUploads([
          ['2026-12-25T00:16:56+00:00', 'iPhone'],
          ['kein Datum', 'iPhone'],
          [1, 2],
          'x',
        ]),
        [(at: DateTime.utc(2026, 12, 25, 0, 16, 56), device: 'iPhone')]);
  });

  test('Adressen', () {
    expect(
        SyncClient.parseAddress('10.0.0.20'), (host: '10.0.0.20', port: 47475));
    expect(SyncClient.parseAddress(' http://home.local:99/ '),
        (host: 'home.local', port: 99));
    for (final s in ['', 'a b', 'x:0', 'x:99999', 'x:y']) {
      expect(SyncClient.parseAddress(s), isNull, reason: s);
    }
  });

  group('Mit dem echten Server', () {
    late Server server;
    setUpAll(() async => server = await Server.start('geheim-geheim'));
    tearDownAll(() => server.stop());

    test('zwei Handys werden gleich, in beide Richtungen', () async {
      final a = await Phone.create(), b = await Phone.create();
      await a.store.addPeriod(d1);
      await a.sync.configure(server.address, 'geheim-geheim');
      expect(await a.sync.sync(), isTrue, reason: '${a.sync.error}');

      await b.store.setLog(today, const DayLog(tempCenti: 3661));
      await b.sync.pair(a.sync.pairingCode);
      expect(await b.sync.sync(), isTrue, reason: '${b.sync.error}');
      await a.sync.check();
      expect(a.store.log(today).tempCenti, 3661);
      expect(a.store.doc.encode(), b.store.doc.encode());

      // Gleichzeitige Änderungen, dabei verliert einer das Rennen.
      a.clock = b.clock = 2000;
      await a.store.setLog(d1, const DayLog(pain: 2));
      await b.store.removePeriod(b.store.data.periods.single);
      await Future.wait([a.sync.sync(), b.sync.sync()]);
      await a.sync.check();
      await b.sync.check();
      expect(a.store.doc.encode(), b.store.doc.encode());
      expect(a.store.data.periods, isEmpty);
      expect(a.store.log(d1).pain, 2);

      // Ohne Änderung entsteht keine neue Version.
      final versions = Directory('${server.dir.path}/d/versions');
      final n = versions.listSync().length;
      await a.sync.check();
      await b.sync.sync();
      expect(versions.listSync().length, n);

      // Am Server liegt nur Geheimtext.
      for (final f in versions.listSync().cast<File>()) {
        final raw = latin1.decode(f.readAsBytesSync());
        expect(raw.contains('temp') || raw.contains('2026'), isFalse);
        expect(f.readAsBytesSync().sublist(12, 14), isNot([0x1f, 0x8b]));
      }
    });

    test('die letzten zehn Uploads kommen am anderen Handy an', () async {
      final own = await Server.start('geheim-geheim');
      addTearDown(own.stop);
      final a = await Phone.create(), b = await Phone.create();
      await a.sync.configure(own.address, 'geheim-geheim');
      expect(a.sync.uploads, isNull);
      final before = DateTime.now().subtract(const Duration(seconds: 2));
      for (var i = 1; i <= 12; i++) {
        a.clock = 1000 + i;
        await a.store.setLog(today, DayLog(tempCenti: 3600 + i));
        expect(await a.sync.sync(), isTrue);
        expect(a.sync.uploads, hasLength(i < 10 ? i : 10));
      }
      await b.sync.pair(a.sync.pairingCode);
      expect(await b.sync.sync(), isTrue);
      expect(b.sync.uploads, a.sync.uploads);
      expect(b.sync.uploads!.first.device, 'Android');
      expect(b.sync.uploads!.first.at.isAfter(before), isTrue);

      // Stand eines älteren Servers: Der letzte Upload ist trotzdem da.
      final state = File('${own.dir.path}/d/state.json');
      final j = jsonDecode(state.readAsStringSync()) as Map..remove('log');
      state.writeAsStringSync(jsonEncode(j));
      await a.sync.check();
      expect(a.sync.uploads, hasLength(1));
      a.clock = 2000;
      await a.store.setLog(today, const DayLog(tempCenti: 3650));
      expect(await a.sync.sync(), isTrue);
      expect(a.sync.uploads, hasLength(2));

      await a.sync.disconnect();
      expect(a.sync.uploads, isNull);
    });

    test('falsche Passphrase und nicht erreichbar', () async {
      final p = await Phone.create();
      await p.store.addPeriod(d1);
      await p.sync.configure(server.address, 'falsch-falsch');
      expect(await p.sync.sync(), isFalse);
      expect(p.sync.error, SyncError.passphrase);
      await p.sync.configure('127.0.0.1:1', 'geheim-geheim');
      expect(await p.sync.sync(), isFalse);
      expect(p.sync.error, SyncError.unreachable);
      expect(p.store.data.periods, hasLength(1));
    });
  });
}
