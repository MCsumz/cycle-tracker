import 'package:cycle_tracker/widgets/motion.dart';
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
}
