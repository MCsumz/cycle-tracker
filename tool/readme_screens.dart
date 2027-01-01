// Bilder für das README, siehe readme_screens.sh. Läuft als echtes Programm
// am Mac, denn in den Tests gibt es kein Impeller und damit kein Glas.
import 'dart:io';
import 'dart:ui' as ui;

import 'package:cycle_tracker/app_lock.dart';
import 'package:cycle_tracker/main.dart';
import 'package:cycle_tracker/reminders.dart';
import 'package:cycle_tracker/store.dart';
import 'package:cycle_tracker/sync/home_sync.dart';
import 'package:cycle_tracker/ui.dart' show Accent;
import 'package:cycle_tracker/screens/update_view.dart';
import 'package:cycle_tracker/update.dart';
import 'package:cycle_tracker/widgets/glass_bar.dart';
import 'package:cycle_tracker/widgets/liquid_glass.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter_test/flutter_test.dart';

import 'screens_test.dart' show FoundUpdate, NoPhone, NoUpdates, demo, fonts;

const _size = Size(390, 844);
final _out = Platform.environment['SCREENS_OUT']!;

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  debugDefaultTargetPlatformOverride = TargetPlatform.android;
  try {
    await fonts();
    await GlassShader.load(onError: (e) => throw StateError('$e'));
    if (GlassShader.program.value == null) throw StateError('kein Impeller');
    await _all(LiveWidgetController(WidgetsBinding.instance));
    exit(0);
  } catch (e, stack) {
    stderr.writeln('FEHLER $e\n$stack');
    exit(1);
  }
}

Future<void> _wait([int ms = 1300]) =>
    Future<void>.delayed(Duration(milliseconds: ms));

Future<void> _shot(LiveWidgetController t, Store s, String name,
    {int tab = 0,
    bool dark = false,
    UpdateClient? updates,
    Future<void> Function()? act}) async {
  final media = MediaQueryData(
      size: _size,
      devicePixelRatio: 2,
      platformBrightness: dark ? Brightness.dark : Brightness.light);
  // Je Bild ein neuer, sonst bliebe die vorige Seite offen.
  final area = GlobalKey();
  runApp(MediaQuery(
    key: UniqueKey(),
    data: media,
    child: Align(
      alignment: Alignment.topLeft,
      child: SizedBox.fromSize(
        size: _size,
        child: RepaintBoundary(
          key: area,
          child: CycleTrackerApp(
              store: s,
              sync: HomeSync(s),
              reminders: Reminders(s),
              lock: AppLock(s.prefs),
              updater: Updater(s.prefs,
                  client: updates ?? NoUpdates(), phone: NoPhone())),
        ),
      ),
    ),
  ));
  await _wait();
  if (tab != 0) {
    t.widget<GlassBar>(find.byType(GlassBar)).onSelected(tab);
    await _wait();
  }
  await act?.call();
  // Bis das Leuchten am Ring ganz da ist.
  await _wait(name.startsWith('today') ? 4000 : 1300);
  final box = area.currentContext!.findRenderObject()! as RenderRepaintBoundary;
  final image = await box.toImage(pixelRatio: 2);
  final data = await image.toByteData(format: ui.ImageByteFormat.png);
  File('$_out/$name.png').writeAsBytesSync(data!.buffer.asUint8List());
  stdout.writeln('BILD $name ${image.width}x${image.height}');
}

Future<void> _all(LiveWidgetController t) async {
  Future<void> show(Finder f, double alignment) async {
    await Scrollable.ensureVisible(t.element(f), alignment: alignment);
    await _wait(300);
  }

  await _shot(t, await demo(18, temps: true), 'today');
  await _shot(t, await demo(18, temps: true), 'calendar', tab: 1);
  await _shot(t, await demo(18, temps: true), 'cycles', tab: 2, act: () async {
    final list = t.state<ScrollableState>(find.byType(Scrollable).first);
    list.position.jumpTo(90);
  });
  await _shot(t, await demo(12), 'day', tab: 1, act: () async {
    await t.tap(find.text('23'));
  });
  await _shot(t, await demo(20), 'today-dark', dark: true);
  // Öffnet auf der Seite „Mehr“ eine Gruppe.
  Future<void> group(String title) async {
    await show(find.text(title), .5);
    await t.tap(find.text(title));
    await _wait();
  }

  final violet = await demo(18, temps: true);
  await violet.setAccent(Accent.violet);
  await _shot(t, violet, 'colors', tab: 3, act: () async {
    await group('Appearance and language');
    final list = t.state<ScrollableState>(find.byType(Scrollable).first);
    while (find.byTooltip('Violet').evaluate().isEmpty) {
      list.position.jumpTo(list.position.pixels + 200);
      await _wait(100);
    }
    await show(find.byTooltip('Violet'), .5);
  });
  await _shot(t, await demo(18, temps: true), 'update', updates: FoundUpdate(),
      act: () async {
    // Hinter anderen Fenstern fragt die App nicht.
    if (find.byType(UpdateSheet).evaluate().isEmpty) {
      WidgetsBinding.instance
        ..handleAppLifecycleStateChanged(AppLifecycleState.inactive)
        ..handleAppLifecycleStateChanged(AppLifecycleState.resumed);
      await _wait();
    }
    if (find.byType(UpdateSheet).evaluate().isEmpty) {
      stdout.writeln('FEHLER update: kein Fenster');
    }
  });
  await _shot(t, await demo(12), 'changes', tab: 3, dark: true, act: () async {
    await group('About the app');
    final list = t.state<ScrollableState>(find.byType(Scrollable).first);
    while (find.text("What's new").evaluate().isEmpty) {
      list.position.jumpTo(list.position.pixels + 200);
      await _wait(100);
    }
    await show(find.text("What's new"), .4);
    await t.tap(find.text("What's new"));
  });
}
