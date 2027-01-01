import 'dart:async';
import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';

import 'package:cycle_tracker/doc.dart';
import 'package:cycle_tracker/models.dart';
import 'package:cycle_tracker/store.dart';
import 'package:cycle_tracker/sync/client.dart';
import 'package:cycle_tracker/sync/crypto.dart';
import 'package:cycle_tracker/sync/home_sync.dart';
import 'package:cycle_tracker/sync/sync_secrets.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

final today = DateTime.utc(2026, 12, 23);
final d1 = addDays(today, -30);

/// Ein Schlüsselspeicher, der das Lesen oder Schreiben verweigern kann.
class Secrets implements SyncSecrets {
  Secrets([this.value]);
  String? value;
  bool reads = true, writes = true;
  int deleted = 0;

  @override
  Future<String?> read() async =>
      reads ? value : throw PlatformException(code: 'locked');
  @override
  Future<void> write(String v) async =>
      writes ? value = v : throw PlatformException(code: 'full');
  @override
  Future<void> delete() async {
    deleted++;
    value = null;
  }
}

/// Ein Handy mit eigenem Speicher und eigener Uhr.
class Phone {
  late Secrets secrets;
  late Store store;
  late HomeSync sync;
  int clock = 1000;

  static Future<Phone> create(
      [Map<String, Object> prefs = const {}, Secrets? secrets]) async {
    final p = Phone()..secrets = secrets ?? Secrets();
    // Jedes Handy braucht seinen eigenen Speicher.
    // ignore: invalid_use_of_visible_for_testing_member
    SharedPreferences.resetStatic();
    SharedPreferences.setMockInitialValues(prefs);
    p.store = await Store.load(today: today, now: () => p.clock);
    p.sync = HomeSync(p.store, secrets: p.secrets);
    return p;
  }
}

class Server {
  Server(this.process, this.port, this.web, this.dir);
  final Process process;
  final int port;

  /// Hierher würde ein Tunnel führen.
  final int web;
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
    final probes = [
      for (var i = 0; i < 2; i++) await ServerSocket.bind('127.0.0.1', 0),
    ];
    final [port, web] = [for (final p in probes) p.port];
    for (final p in probes) {
      await p.close();
    }
    final p = await Process.start('python3', [
      script, 'serve', '--data', '${dir.path}/d', //
      '--bind', '127.0.0.1', '--port', '$port', '--web', '$web',
    ]);
    p.stderr.transform(utf8.decoder).listen(stderr.write);
    // Weiter mitlesen, sonst bricht dem Server die Ausgabe weg.
    final ready = Completer<void>();
    p.stdout.transform(utf8.decoder).listen((l) {
      if (l.contains('on port') && !ready.isCompleted) ready.complete();
    });
    await ready.future.timeout(const Duration(seconds: 10));
    return Server(p, port, web, dir);
  }

  String get address => '127.0.0.1:$port';

  Future<void> stop() async {
    process.kill();
    await process.exitCode;
    await dir.delete(recursive: true);
  }
}

/// Reicht alles weiter und merkt sich, was er sieht.
class Tunnel {
  Tunnel(this._server);
  final ServerSocket _server;
  final seen = BytesBuilder();
  int connections = 0;

  static Future<Tunnel> start(int to) async {
    final tunnel = Tunnel(await ServerSocket.bind('127.0.0.1', 0));
    tunnel._server.listen((phone) async {
      tunnel.connections++;
      final server = await Socket.connect('127.0.0.1', to);
      void pass(Socket from, Socket on) => from.listen(
            (data) {
              tunnel.seen.add(data);
              on.add(data);
            },
            onDone: on.destroy,
            onError: (_) => on.destroy(),
          );
      pass(phone, server);
      pass(server, phone);
    });
    return tunnel;
  }

  Future<void> stop() => _server.close();
}

/// Jede öffentliche Adresse führt zum Tunnel, hier ohne das TLS eines echten.
class ToTunnel extends HttpOverrides {
  ToTunnel(this.tunnel);
  final Tunnel tunnel;

  @override
  HttpClient createHttpClient(SecurityContext? context) =>
      super.createHttpClient(context)
        ..connectionFactory = (uri, _, __) =>
            Socket.startConnect('127.0.0.1', tunnel._server.port);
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

  test('Adresse für unterwegs: nur echte und nie ohne TLS', () {
    expect('${SyncClient.parsePublic(' sync.example.com ')}',
        'https://sync.example.com');
    expect('${SyncClient.parsePublic('https://a.example.com/')}',
        'https://a.example.com');
    for (final s in [
      'http://a.example.com',
      'server',
      '',
      'https://u:p@a.b',
      'a b.c',
    ]) {
      expect(SyncClient.parsePublic(s), isNull, reason: s);
    }
  });

  group('Unterwegs durch einen Tunnel', () {
    const public = 'https://sync.example.com';
    const nowhere = '127.0.0.1:1';
    const pass = 'geheim-geheim';
    late Server server;
    late Tunnel tunnel;
    setUp(() async {
      server = await Server.start(pass);
      tunnel = await Tunnel.start(server.web);
    });
    tearDown(() async {
      await tunnel.stop();
      await server.stop();
    });
    Future<void> away(Future<void> Function() body) =>
        HttpOverrides.runWithHttpOverrides(body, ToTunnel(tunnel));

    test('gleicht ab, und der Tunnel sieht nur Geheimtext', () async {
      await away(() async {
        final a = await Phone.create(), b = await Phone.create();
        await a.store.addPeriod(d1);
        // Größer als ein Stück, auch gepackt.
        final much = String.fromCharCodes([
          for (var i = 0, x = 7; i < 300000; i++)
            33 + (x = (x * 48271) % 0x7fffffff) % 90,
        ]);
        await a.store.setLog(today, DayLog(tempCenti: 3661, note: much));
        await a.sync.configure(nowhere, pass, publicAddress: public);
        expect(await a.sync.sync(), isTrue, reason: '${a.sync.error}');
        expect(a.sync.isAway, isTrue);

        // Der Code nimmt beide Wege mit.
        await b.sync.pair(a.sync.pairingCode);
        expect(b.sync.publicAddress, public);
        expect(await b.sync.sync(), isTrue, reason: '${b.sync.error}');
        expect(b.store.log(today).note, much);
        expect(b.store.doc.encode(), a.store.doc.encode());

        final seen = latin1.decode(tunnel.seen.takeBytes());
        expect(seen.length, greaterThan(200000));
        for (final s in [
          pass,
          '2026-12-23',
          'temp',
          ...a.secrets.value!.split(':'),
        ]) {
          expect(seen, isNot(contains(s)));
        }

        // Zu Hause wieder direkt.
        final before = tunnel.connections;
        await a.sync.configure(server.address, pass, publicAddress: public);
        expect(await a.sync.sync(), isTrue);
        expect(a.sync.isAway, isFalse);
        expect(tunnel.connections, before);
      });
    });

    test('ohne Adresse bleibt alles zu Hause', () async {
      await away(() async {
        final p = await Phone.create();
        await p.sync.configure(nowhere, pass);
        expect(await p.sync.syncNow(), isFalse);
        expect(p.sync.error, SyncError.unreachable);
        expect(p.sync.isAway, isFalse);
        expect(tunnel.connections, 0);
        await p.sync.setPublicAddress(public);
        expect(await p.sync.syncNow(), isTrue);
        await p.sync.disconnect();
        expect(p.sync.publicAddress, isNull);
      });
    });

    test('andere Passphrase: abgewiesen und nicht ständig neu versucht',
        () async {
      await away(() async {
        final p = await Phone.create();
        await p.store.addPeriod(d1);
        await p.sync.configure(nowhere, 'falsch-falsch', publicAddress: public);
        expect(await p.sync.sync(), isFalse);
        expect(p.sync.error, SyncError.refused);
        final before = tunnel.connections;
        expect(await p.sync.sync(), isFalse);
        expect(p.sync.error, SyncError.refused);
        expect(tunnel.connections, before);
        // Außer jemand will es jetzt.
        expect(await p.sync.syncNow(), isFalse);
        expect(tunnel.connections, before + 1);
        expect(p.store.data.periods, hasLength(1));
      });
    });

    test('vier Handys gleichzeitig, zwei davon unterwegs', () async {
      await away(() async {
        final phones = <Phone>[];
        for (var i = 0; i < 4; i++) {
          final p = await Phone.create();
          phones.add(p);
          await p.sync.configure(i.isEven ? server.address : nowhere, pass,
              publicAddress: public);
          await p.store.setLog(addDays(d1, i), DayLog(tempCenti: 3640 + i));
        }
        // Wer zu langsam war, führt zusammen und versucht es noch einmal.
        for (var round = 0; round < 3; round++) {
          await Future.wait([for (final p in phones) p.sync.sync()]);
        }
        expect({for (final p in phones) p.store.doc.encode()}, hasLength(1));
        for (var i = 0; i < 4; i++) {
          expect(phones.first.store.log(addDays(d1, i)).tempCenti, 3640 + i);
        }
        expect([for (final p in phones) p.sync.isAway],
            [false, true, false, true]);

        // Gelöscht auf einem heißt gelöscht auf allen.
        phones[3].clock = 2000;
        await phones[3].store.setLog(d1, const DayLog());
        for (var round = 0; round < 2; round++) {
          for (final p in phones) {
            expect(await p.sync.sync(), isTrue, reason: '${p.sync.error}');
          }
        }
        expect([for (final p in phones) p.store.log(d1).tempCenti],
            [null, null, null, null]);
      });
    });

    test('Fremde bekommen nur 404', () async {
      final http = HttpClient();
      addTearDown(http.close);
      Future<int> ask(String path) async {
        final r =
            await http.getUrl(Uri.parse('http://127.0.0.1:${server.web}$path'));
        final answer = await r.close();
        expect(await answer.length, 0);
        return answer.statusCode;
      }

      final keys = await SyncKeys.derive(pass);
      expect(await ask('/'), 404);
      expect(await ask('/${keys.webPath}'), 404);
      Future<WebSocket> enter() =>
          WebSocket.connect('ws://127.0.0.1:${server.web}/${keys.webPath}');
      await (await enter()).close();
      // Wer sich nur umsieht, versperrt die Tür nicht, wer rät, schon.
      for (var i = 0; i < 15; i++) {
        await ask('/wp-login.php');
      }
      await (await enter()).close();
      for (var i = 0; i < 10; i++) {
        await ask('/${'$i' * 32}');
      }
      await expectLater(enter(), throwsA(isA<WebSocketException>()));
      // Zu Hause geht es weiter.
      final a = await Phone.create();
      await a.sync.configure(server.address, pass);
      expect(await a.sync.sync(), isTrue);
    });
  });

  group('Schlüssel im Schlüsselspeicher', () {
    final auth = 'ab' * 32, enc = 'cd' * 32;
    Map<String, Object> before() => {
          'sync_address': '10.0.0.2',
          'sync_seen': 'x',
          'sync_auth': auth,
          'sync_enc': enc,
        };
    Set<String> left(Phone p) =>
        p.store.prefs.getKeys().intersection({'sync_auth', 'sync_enc'});
    Object? code(Phone p) => jsonDecode(
        utf8.decode(base64Url.decode(p.sync.pairingCode.substring(5))));

    test('ziehen aus den Einstellungen um', () async {
      final p = await Phone.create(before());
      expect(p.sync.configured, isTrue);
      expect(code(p), ['10.0.0.2', auth, enc], reason: 'sofort verbunden');
      await p.sync.ready;
      expect(p.secrets.value, '$auth:$enc');
      expect(left(p), isEmpty);
      expect(p.store.prefs.getString('sync_seen'), 'x');
      // Der nächste Start.
      final q = await Phone.create({'sync_address': '10.0.0.2'}, p.secrets);
      expect(q.sync.configured, isTrue);
      await q.sync.ready;
      expect(code(q), ['10.0.0.2', auth, enc]);
    });

    test('bleiben in den Einstellungen, bis sie sicher sind', () async {
      final p = await Phone.create(before(), Secrets()..writes = false);
      await p.sync.ready;
      expect(code(p), ['10.0.0.2', auth, enc]);
      expect(left(p), hasLength(2));
      final q = await Phone.create(before(), Secrets()..reads = false);
      await q.sync.ready;
      expect(left(q), hasLength(2));
    });

    test('ein unterbrochener Umzug geht beim nächsten Start weiter', () async {
      for (final there in ['$auth:$enc', 'x', '${'00' * 32}:${'11' * 32}']) {
        final p = await Phone.create(before(), Secrets(there));
        await p.sync.ready;
        expect(p.secrets.value, '$auth:$enc');
        expect(left(p), isEmpty);
        expect(code(p), ['10.0.0.2', auth, enc]);
      }
    });

    test('ein gesperrter Speicher heißt nicht „nicht verbunden“', () async {
      final p = await Phone.create(
          {'sync_address': '10.0.0.2', 'sync_seen': 'x'},
          Secrets('$auth:$enc')..reads = false);
      await p.sync.ready;
      expect(p.sync.pairingCode, isEmpty);
      await p.sync.check();
      expect(p.sync.configured, isTrue);
      expect(p.store.prefs.getString('sync_seen'), 'x');
      p.secrets.reads = true;
      await p.sync.check();
      expect(code(p), ['10.0.0.2', auth, enc]);
      expect(p.secrets.deleted, 0);
    });

    test('verloren: neu verbinden, die Adresse bleibt', () async {
      final p = await Phone.create({'sync_address': '10.0.0.2'});
      await p.sync.ready;
      expect(p.sync.configured, isFalse);
      expect(p.sync.address, '10.0.0.2');
      expect(await p.sync.sync(), isFalse);
      await p.sync.configure('10.0.0.3', 'correct horse');
      expect(p.sync.configured, isTrue);
    });

    test('Reste einer gelöschten App, und nach dem Trennen', () async {
      final p = await Phone.create(const {}, Secrets('$auth:$enc'));
      await p.sync.ready;
      expect(p.sync.configured, isFalse);
      expect(p.secrets.value, isNull);
      await p.sync.configure('10.0.0.2', 'correct horse');
      expect(p.secrets.value, isNotNull);
      expect(left(p), isEmpty);
      await p.sync.disconnect();
      expect(p.secrets.value, isNull);
      expect(
          p.store.prefs.getKeys().where((k) => k.startsWith('sync_')), isEmpty);
    });
  });

  group('Mit dem echten Server', () {
    test('ein mit 0.9.1 verbundenes Handy gleicht nach dem Update weiter ab',
        () async {
      const pass = 'correct horse battery';
      final server = await Server.start(pass);
      addTearDown(server.stop);
      final other = await Phone.create();
      await other.sync.configure(server.address, pass);
      await other.store.addPeriod(d1);
      expect(await other.sync.sync(), isTrue);

      // So hat 0.9.1 die Verbindung gespeichert.
      final keys = await SyncKeys.derive(pass);
      final p = await Phone.create({
        'sync_address': server.address,
        'sync_auth': toHex(keys.auth),
        'sync_enc': toHex(keys.encryption),
      });
      expect(await p.sync.sync(), isTrue, reason: '${p.sync.error}');
      expect(p.store.data.periods.single.start, d1);
      await p.sync.ready;
      expect(p.store.prefs.getString('sync_auth'), isNull);

      // Und nach dem nächsten Start, nur noch mit dem Schlüsselspeicher.
      final q = await Phone.create(
          {'sync_address': server.address}, Secrets(p.secrets.value));
      expect(await q.sync.sync(), isTrue, reason: '${q.sync.error}');
      expect(q.store.data.periods.single.start, d1);
    });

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
