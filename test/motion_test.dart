import 'package:cycle_tracker/widgets/glass_bar.dart';
import 'package:cycle_tracker/widgets/glow.dart';
import 'package:cycle_tracker/widgets/motion.dart';
import 'package:cycle_tracker/widgets/pull_to_sync.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

Widget host(Widget child, {bool still = false}) => MaterialApp(
      home: MediaQuery(
        data: MediaQueryData(
            size: const Size(800, 600), disableAnimations: still),
        child: Scaffold(body: child),
      ),
    );

/// Zeigt, wie weit die Animation ist.
Widget probe() => Reveal(
      builder: (context, t) => AnimatedBuilder(
        animation: t,
        builder: (context, _) =>
            SizedBox(height: 50, child: Text(t.value.toStringAsFixed(2))),
      ),
    );

void main() {
  testWidgets('spielt einmal und bleibt dann stehen', (t) async {
    await t.pumpWidget(host(probe()));
    expect(find.text('0.00'), findsOneWidget);
    await t.pumpAndSettle();
    expect(find.text('1.00'), findsOneWidget);
    await t.pumpWidget(host(probe()));
    expect(find.text('1.00'), findsOneWidget);
  });

  testWidgets('wartet, bis es zu sehen ist, und läuft nicht noch einmal',
      (t) async {
    final scroll = ScrollController();
    addTearDown(scroll.dispose);
    await t.pumpWidget(host(ListView(
      controller: scroll,
      children: [
        const SizedBox(height: 700),
        probe(),
        const SizedBox(height: 3000),
      ],
    )));
    await t.pumpAndSettle();
    expect(find.text('0.00', skipOffstage: false), findsOneWidget);
    scroll.jumpTo(300);
    await t.pumpAndSettle();
    expect(find.text('1.00'), findsOneWidget);
    scroll.jumpTo(3000);
    await t.pumpAndSettle();
    scroll.jumpTo(300);
    await t.pump();
    expect(find.text('1.00'), findsOneWidget);
  });

  testWidgets('ohne Animationen ist alles sofort da', (t) async {
    await t.pumpWidget(host(
        Column(children: [
          ...staggered([const Text('Karte')]),
          probe(),
          const Spin(on: true, child: Text('dreht')),
        ]),
        still: true));
    expect(find.text('1.00'), findsOneWidget);
    expect(
        t
            .widget<FadeTransition>(find
                .ancestor(
                    of: find.text('Karte'),
                    matching: find.byType(FadeTransition))
                .first)
            .opacity
            .value,
        1);
    // Es läuft nichts mehr.
    await t.pumpAndSettle();
  });

  testWidgets('Tippen geht auch, während es noch läuft', (t) async {
    var taps = 0;
    await t.pumpWidget(host(Column(
        children: staggered([
      Press(
          child: TextButton(onPressed: () => taps++, child: const Text('Los')))
    ]))));
    await t.pump(const Duration(milliseconds: 50));
    await t.tapAt(t.getCenter(find.byType(Reveal)));
    expect(taps, 1);
    await t.pumpAndSettle();
  });

  testWidgets('dreht nur, solange es soll', (t) async {
    await t.pumpWidget(host(const Spin(on: true, child: Text('x'))));
    await t.pump(const Duration(milliseconds: 300));
    expect(t.hasRunningAnimations, isTrue);
    await t.pumpWidget(host(const Spin(on: false, child: Text('x'))));
    await t.pumpAndSettle();
    expect(t.hasRunningAnimations, isFalse);
    expect(
        t
            .widget<RotationTransition>(find.descendant(
                of: find.byType(Spin),
                matching: find.byType(RotationTransition)))
            .turns
            .value,
        0);
  });

  testWidgets('Seiten schieben sich von der richtigen Seite herein', (t) async {
    var built = 0;
    Widget tabs(int i) => host(SlidingTabs(
        index: i, builder: (i) => _Page(i, onBuild: () => built++)));
    double x(String s) => t.getTopLeft(find.text(s)).dx;

    await t.pumpWidget(tabs(0));
    await t.pumpWidget(tabs(2));
    await t.pump(const Duration(milliseconds: 100));
    // Zuerst kommt die Seite dazwischen, dann das Ziel.
    expect(x('Seite 0'), lessThan(0));
    expect(x('Seite 1'), greaterThan(0));
    expect(find.text('Seite 2'), findsNothing);
    await t.pump(const Duration(milliseconds: 260));
    expect(x('Seite 1'), lessThan(0));
    expect(x('Seite 2'), greaterThan(0));
    // Nur die neue Seite nimmt Berührungen an.
    await t.tapAt(const Offset(780, 300));
    expect(_Page.taps, [2]);
    await t.pumpAndSettle();
    expect(x('Seite 2'), 0);
    expect(find.text('Seite 0'), findsNothing);

    // Zurück kommt sie von links, die alte behält dabei ihren Zustand.
    final before = built;
    await t.pumpWidget(tabs(1));
    await t.pump(const Duration(milliseconds: 100));
    expect(x('Seite 1'), lessThan(0));
    expect(x('Seite 2'), greaterThan(0));
    expect(built - before, 1);
    await t.pumpAndSettle();
  });

  // Erst allein losgeschickt und ein Bild später zu den Seiten zurückgerufen,
  // sprang sie vor: je weiter der Weg und je langsamer das Bild, desto mehr.
  for (final (from, to) in [(0, 3), (3, 0), (0, 2), (3, 1), (0, 1)]) {
    for (final first in [16, 50]) {
      testWidgets(
          'Die Linse springt nicht auf dem Weg von $from nach $to, '
          'erstes Bild $first ms', (t) async {
        await t.pumpWidget(_Both.host([]));
        Offset tab(int i) => t.getCenter(find.descendant(
            of: find.byType(GlassBar), matching: find.text('Tab $i')).first);
        double lens() {
          final clip = find
              .descendant(
                  of: find.byType(GlassBar), matching: find.byType(ClipPath))
              .last;
          final box = t.renderObject<RenderBox>(clip);
          return box
              .localToGlobal(t
                  .widget<ClipPath>(clip)
                  .clipper!
                  .getClip(box.size)
                  .getBounds()
                  .center)
              .dx;
        }

        final start = tab(from).dx;
        final way = tab(to).dx - start;
        final goal = tab(to);
        if (from != 0) {
          await t.tapAt(tab(from));
          await t.pumpAndSettle();
        }
        final finger = await t.startGesture(goal);
        await t.pump(const Duration(milliseconds: 16));
        await t.pump(const Duration(milliseconds: 50));
        await finger.up();
        await t.pump();
        final along = <double>[0];
        for (var i = 0; i < 70; i++) {
          await t.pump(Duration(milliseconds: i == 0 ? first : 16));
          along.add((lens() - start) / way);
        }
        final all = along.map((x) => x.toStringAsFixed(3)).join(' ');
        for (var i = 1; i < along.length; i++) {
          expect(along[i], greaterThan(along[i - 1] - .004),
              reason: 'Bild $i von $all');
        }
        expect(along.last, moreOrLessEquals(1, epsilon: .01));
      });
    }
  }

  testWidgets('Seiten und Leiste bewegen sich zusammen', (t) async {
    final picked = <int>[];
    await t.pumpWidget(_Both.host(picked));
    double x(int i) => t
        .getTopLeft(find.descendant(
            of: find.byType(SlidingTabs), matching: find.text('Seite $i')))
        .dx;
    bool shown(int i) => t.any(find.descendant(
        of: find.byType(SlidingTabs), matching: find.text('Seite $i')));
    Offset tab(int i) => t.getCenter(find.descendant(
        of: find.byType(GlassBar), matching: find.text('Tab $i')));
    TabDrag drag() => t.state<_BothState>(find.byType(_Both)).drag;

    // Linse ziehen: Die Seiten laufen schon vor dem Loslassen mit.
    var g = await t.startGesture(tab(0));
    final step = (tab(1).dx - tab(0).dx) / 10;
    for (var i = 0; i < 8; i++) {
      await g.moveBy(Offset(step, 0));
      await t.pump(const Duration(milliseconds: 16));
    }
    expect(picked, isEmpty);
    expect(x(0), lessThan(0));
    expect(x(1), greaterThan(0));
    expect(x(1) - x(0), moreOrLessEquals(800));
    // Bis zur dritten und zurück, die erste ist noch dieselbe.
    for (var i = 0; i < 40; i++) {
      await g.moveBy(Offset(i < 20 ? step : -step, 0));
      await t.pump(const Duration(milliseconds: 16));
    }
    await t.pump(const Duration(milliseconds: 300));
    await g.up();
    await t.pumpAndSettle();
    expect(drag().at, isNull);
    final now = picked.isEmpty ? 0 : picked.last;
    expect(x(now), 0);
    expect([for (var i = 0; i < 4; i++) i].where(shown), [now]);

    // Seite ziehen: genau am Finger, die Linse geht mit.
    await t.tapAt(tab(1));
    await t.pumpAndSettle();
    picked.clear();
    g = await t.startGesture(const Offset(600, 200));
    await g.moveBy(const Offset(-30, 0));
    await g.moveBy(const Offset(-200, 0));
    await t.pump();
    final before = x(1);
    expect(before, lessThan(-150));
    await g.moveBy(const Offset(-100, 0));
    await t.pump();
    expect(x(1), moreOrLessEquals(before - 100));
    // Weiter als eine Seite geht es mit einem Wisch nicht.
    await g.moveBy(const Offset(-1500, 0));
    await t.pump();
    expect(x(2), 0);
    await t.pump(const Duration(milliseconds: 300));
    await g.up();
    await t.pumpAndSettle();
    expect(picked, [2]);
    expect(x(2), 0);

    // Nur ein Stück: zurück. Ein schneller Wisch reicht aber.
    g = await t.startGesture(const Offset(300, 200));
    await g.moveBy(const Offset(30, 0));
    await g.moveBy(const Offset(100, 0));
    await t.pump(const Duration(milliseconds: 300));
    await g.up();
    await t.pumpAndSettle();
    expect(picked, [2]);
    expect(x(2), 0);
    await t.flingFrom(const Offset(300, 200), const Offset(120, 0), 1000);
    await t.pumpAndSettle();
    expect(picked, [2, 1]);
    expect(x(1), 0);

    // Am Rand bleibt sie stehen.
    await t.tapAt(tab(3));
    await t.pumpAndSettle();
    await t.flingFrom(const Offset(600, 200), const Offset(-300, 0), 1000);
    await t.pumpAndSettle();
    expect(picked.last, 3);
    expect(x(3), 0);

    // Tippen über mehrere: Alle dazwischen ziehen vorbei, die Linse auch.
    await t.tapAt(tab(0));
    await t.pumpAndSettle();
    picked.clear();
    for (final (from, to) in [(0, 3), (3, 0)]) {
      await t.tapAt(tab(to));
      final seen = <int>[];
      final spans = <double>[];
      await t.pump();
      for (var i = 0; i < 60; i++) {
        await t.pump(const Duration(milliseconds: 16));
        for (var p = 0; p < 4; p++) {
          if (shown(p) && x(p).abs() < 400 && !seen.contains(p)) seen.add(p);
        }
        final at = drag().passing.value;
        if (at != null) spans.add(at);
        // Unterwegs gibt es nie eine Lücke.
        final left = [
          for (var p = 0; p < 4; p++)
            if (shown(p)) x(p)
        ]..sort();
        expect(left.first, lessThanOrEqualTo(0));
        expect(left.last, greaterThanOrEqualTo(0));
      }
      expect(seen, from < to ? [0, 1, 2, 3] : [3, 2, 1, 0]);
      expect(spans.length, greaterThan(20));
      expect(drag().passing.value, isNull);
      await t.pumpAndSettle();
      expect(x(to), 0);
    }
    expect(picked, [3, 0]);

    // Unterwegs angefasst: bleibt am Finger und landet auf einer Seite.
    await t.tapAt(tab(3));
    await t.pump();
    await t.pump(const Duration(milliseconds: 330));
    g = await t.startGesture(const Offset(400, 200));
    await g.moveBy(const Offset(-30, 0));
    await g.moveBy(const Offset(-20, 0));
    await t.pump();
    final held = drag().at!;
    expect(held, inExclusiveRange(.5, 2.9));
    await t.pump(const Duration(milliseconds: 300));
    expect(drag().at, held);
    await g.up();
    await t.pumpAndSettle();
    expect(picked.last, held.round());
    expect(x(held.round()), 0);
    await t.tapAt(tab(3));
    await t.pumpAndSettle();

    // Mit Schwung über mehrere Seiten.
    await t.flingFrom(tab(3), Offset(tab(0).dx - tab(3).dx, 0), 3000);
    await t.pumpAndSettle();
    expect(picked.last, 0);
    expect(x(0), 0);
  });

  testWidgets('ohne Animationen wechselt die Seite sofort', (t) async {
    Widget tabs(int i) =>
        host(SlidingTabs(index: i, builder: (i) => _Page(i)), still: true);
    await t.pumpWidget(tabs(0));
    await t.pumpWidget(tabs(3));
    expect(find.text('Seite 0'), findsNothing);
    expect(t.getTopLeft(find.text('Seite 3')).dx, 0);
  });

  testWidgets('Leuchten spielt einmal und ist dann fertig', (t) async {
    await t.pumpWidget(host(const Column(children: [
      GlowCard(color: Colors.green, radius: 24, child: Text('Karte')),
      GlowPulse(color: Colors.red, radius: 12, child: Text('Heute')),
    ])));
    await t.pump(const Duration(milliseconds: 600));
    expect(t.hasRunningAnimations, isTrue);
    await t.pumpAndSettle();
    expect(t.hasRunningAnimations, isFalse);
    expect(find.text('Karte'), findsOneWidget);
    expect(find.text('Heute'), findsOneWidget);
  });

  testWidgets('läuft gleichmäßig weiter und hält an, wenn man es nicht sieht',
      (t) async {
    standingMotion = true;
    addTearDown(() => standingMotion = false);
    final scroll = ScrollController();
    addTearDown(scroll.dispose);
    var taps = 0;
    late ValueListenable<double> time;
    Widget app({bool still = false, bool visible = true, int build = 0}) =>
        host(
            TickerMode(
              enabled: visible,
              child: ListView(controller: scroll, children: [
                Idle(
                    key: ValueKey(build),
                    gap: const Duration(milliseconds: 10),
                    builder: (context, v) {
                      time = v;
                      return const SizedBox(height: 10);
                    }),
                Halo(
                    color: Colors.red,
                    radius: 12,
                    child: TextButton(
                        onPressed: () => taps++, child: const Text('Heute'))),
                const SizedBox(height: 3000),
              ]),
            ),
            still: still);
    Future<void> frames(int n) async {
      for (var i = 0; i < n; i++) {
        await t.pump(const Duration(milliseconds: 20));
      }
    }

    await t.pumpWidget(app());
    await frames(5);
    final a = time.value;
    await frames(50);
    expect(time.value - a, closeTo(1, .03));
    await t.tap(find.text('Heute'));
    expect(taps, 1);

    // Neu gebaut geht es an derselben Stelle weiter.
    final before = time.value;
    await t.pumpWidget(app(build: 1));
    await frames(3);
    expect(time.value - before, inInclusiveRange(0, .1));

    // Weggescrollt und unter der Sperre steht es.
    scroll.jumpTo(200);
    await frames(2);
    final hidden = time.value;
    await frames(20);
    expect(time.value, hidden);
    scroll.jumpTo(0);
    await frames(30);
    expect(time.value, greaterThan(hidden));
    await t.pumpWidget(app(build: 1, visible: false));
    await t.pumpAndSettle();
    expect(t.binding.transientCallbackCount, 0);

    await t.pumpWidget(app(build: 2, still: true));
    await t.pumpAndSettle();
    expect(time.value, 0);
  });

  for (final platform in [TargetPlatform.android, TargetPlatform.iOS]) {
    for (final rows in [3, 60]) {
      testWidgets(
          'Ziehen gleicht ab, Zurückschieben bricht ab: '
          '${platform.name}, $rows Zeilen', (t) async {
        var syncs = 0;
        PullRun? last;
        final scroll = ScrollController();
        addTearDown(scroll.dispose);
        await t.pumpWidget(MaterialApp(
          theme: ThemeData(platform: platform),
          home: Scaffold(
            body: PullToSync(
              label: 'läuft',
              onSync: (run) async {
                last = run;
                syncs++;
                await Future<void>.delayed(const Duration(seconds: 1));
              },
              builder: (context, physics) => ListView(
                controller: scroll,
                physics: physics,
                children: [
                  for (var i = 0; i < rows; i++)
                    SizedBox(height: 50, child: Text('Zeile $i')),
                ],
              ),
            ),
          ),
        ));
        Future<TestGesture> pull(double by) async {
          final g = await t.startGesture(const Offset(400, 100));
          for (var i = 0; i < 10; i++) {
            await g.moveBy(Offset(0, by / 10));
            await t.pump(const Duration(milliseconds: 16));
          }
          return g;
        }

        // Zu kurz.
        await (await pull(80)).up();
        await t.pumpAndSettle();
        expect(syncs, 0);
        expect(find.byIcon(Icons.sync), findsNothing);

        // Sehr weit gezogen und nur ein Stück zurück: abgebrochen, und die
        // Liste ist dabei nicht mitgelaufen.
        var g = await pull(450);
        await g.moveBy(const Offset(0, -50));
        await t.pump(const Duration(milliseconds: 200));
        await g.up();
        await t.pumpAndSettle();
        expect(syncs, 0);
        expect(scroll.offset, 0);
        expect(find.byIcon(Icons.sync), findsNothing);

        // Zurück und doch wieder hinunter gilt.
        g = await pull(450);
        await g.moveBy(const Offset(0, -60));
        await g.moveBy(const Offset(0, 60));
        await t.pump();
        await g.up();
        await t.pump();
        expect(syncs, 1);
        // Während es läuft, startet kein zweiter.
        await t.pump(const Duration(milliseconds: 300));
        expect(find.byType(CircularProgressIndicator), findsOneWidget);
        await (await pull(300)).up();
        await t.pumpAndSettle();
        expect(syncs, 1);
        expect(find.byType(CircularProgressIndicator), findsNothing);

        // Ein laufendes lässt sich nach oben wegschieben, ein Stück ist zu
        // wenig.
        await (await pull(300)).up();
        await t.pump(const Duration(milliseconds: 300));
        expect(syncs, 2);
        await (await pull(-40)).up();
        await t.pump(const Duration(milliseconds: 100));
        expect(last!.dismissed, isFalse);
        expect(find.byType(CircularProgressIndicator), findsOneWidget);
        await (await pull(-90)).up();
        await t.pump(const Duration(milliseconds: 300));
        expect(last!.dismissed, isTrue);
        expect(find.byType(CircularProgressIndicator), findsNothing);
        await t.pumpAndSettle(const Duration(seconds: 1));
        scroll.jumpTo(0);
        await t.pump();
        syncs = 1;

        // Ganz zurück und weiter hinauf blättert normal.
        if (rows == 60) {
          g = await pull(300);
          await g.moveBy(const Offset(0, -330));
          await t.pump(const Duration(milliseconds: 300));
          await g.up();
          await t.pumpAndSettle();
          expect(syncs, 1);
          expect(scroll.offset, greaterThan(150));
          // Von unten nach oben geblättert startet keinen Abgleich.
          await (await pull(600)).up();
          await t.pumpAndSettle();
          expect(syncs, 1);
        }
      });
    }
  }

  testWidgets('Leiste: tippen, ziehen, abbrechen', (t) async {
    final picked = <int>[];
    await t.pumpWidget(_Bar._host(false));
    final bar = t.state<_BarState>(find.byType(_Bar));
    bar.onPicked = picked.add;
    final box = t.getRect(find.byKey(const Key('leiste')));
    Offset at(int i) => t.getCenter(find.text('Seite $i'));

    await t.tapAt(at(2));
    await t.pumpAndSettle();
    expect(picked, [2]);

    // Mit dem Finger verschieben: gilt erst beim Loslassen.
    var g = await t.startGesture(at(2));
    for (var i = 0; i < 20; i++) {
      await g.moveBy(Offset((at(0).dx - at(2).dx - 20) / 20, 0));
      await t.pump(const Duration(milliseconds: 16));
    }
    expect(picked, [2]);
    await t.pump(const Duration(milliseconds: 300));
    await g.up();
    await t.pumpAndSettle();
    expect(picked, [2, 0]);

    // Über den Rand hinaus bleibt es bei der letzten Seite.
    g = await t.startGesture(at(0));
    for (var i = 0; i < 20; i++) {
      await g.moveBy(Offset(box.width / 10, 0));
      await t.pump(const Duration(milliseconds: 16));
    }
    await t.pump(const Duration(milliseconds: 300));
    await g.up();
    await t.pumpAndSettle();
    expect(picked, [2, 0, 3]);

    // Zurück auf dieselbe Seite wechselt nichts.
    g = await t.startGesture(at(3));
    await g.moveBy(const Offset(-60, 0));
    await t.pump(const Duration(milliseconds: 300));
    await g.moveBy(const Offset(60, 0));
    await t.pump(const Duration(milliseconds: 300));
    await g.up();
    await t.pumpAndSettle();
    expect(picked, [2, 0, 3]);

    // Schließen, während sie sich noch bewegt.
    await t.tapAt(at(1));
    await t.pump(const Duration(milliseconds: 50));
    await t.pumpWidget(const SizedBox());
  });

  testWidgets('Leiste: für die Sprachausgabe und ohne Animationen', (t) async {
    final handle = t.ensureSemantics();
    await t.pumpWidget(_Bar._host(true));
    expect(
        t.getSemantics(find.text('Seite 0')),
        matchesSemantics(
            label: 'Seite 0',
            isButton: true,
            isSelected: true,
            hasSelectedState: true,
            isInMutuallyExclusiveGroup: true,
            hasTapAction: true));
    await t.tap(find.text('Seite 1'));
    await t.pump();
    await t.pump();
    expect(t.hasRunningAnimations, isFalse);
    expect(t.getSemantics(find.text('Seite 1')),
        isSemantics(label: 'Seite 1', isSelected: true));
    handle.dispose();
  });
}

class _Page extends StatefulWidget {
  const _Page(this.i, {this.onBuild});
  final int i;

  /// Beim Anlegen, nicht bei jedem Neuaufbau.
  final VoidCallback? onBuild;
  static final taps = <int>[];

  @override
  State<_Page> createState() => _PageState();
}

class _PageState extends State<_Page> {
  @override
  void initState() {
    super.initState();
    widget.onBuild?.call();
  }

  @override
  Widget build(BuildContext context) => GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: () => _Page.taps.add(widget.i),
        child: Align(
            alignment: Alignment.topLeft, child: Text('Seite ${widget.i}')),
      );
}

/// Seiten und Leiste wie in der App.
class _Both extends StatefulWidget {
  const _Both(this.picked);
  final List<int> picked;

  static Widget host(List<int> picked) => MaterialApp(home: _Both(picked));

  @override
  State<_Both> createState() => _BothState();
}

class _BothState extends State<_Both> {
  final drag = TabDrag(4);
  var index = 0;

  void _select(int i) {
    widget.picked.add(i);
    setState(() => index = i);
  }

  @override
  Widget build(BuildContext context) => Scaffold(
        body: SlidingTabs(
            index: index,
            drag: drag,
            onSelected: _select,
            builder: (i) => _Page(i)),
        bottomNavigationBar: GlassBar(
          index: index,
          drag: drag,
          onSelected: _select,
          tabs: [
            for (var i = 0; i < 4; i++)
              (
                icon: Icons.circle_outlined,
                selected: Icons.circle,
                label: 'Tab $i',
                badge: null
              ),
          ],
        ),
      );
}

class _Bar extends StatefulWidget {
  const _Bar();

  static Widget _host(bool still) =>
      host(const Align(alignment: Alignment.bottomCenter, child: _Bar()),
          still: still);

  @override
  State<_Bar> createState() => _BarState();
}

class _BarState extends State<_Bar> {
  var index = 0;
  ValueChanged<int>? onPicked;

  @override
  Widget build(BuildContext context) => GlassBar(
        key: const Key('leiste'),
        index: index,
        onSelected: (i) {
          onPicked?.call(i);
          setState(() => index = i);
        },
        tabs: [
          for (var i = 0; i < 4; i++)
            (
              icon: Icons.circle_outlined,
              badge: null,
              selected: Icons.circle,
              label: 'Seite $i'
            ),
        ],
      );
}
