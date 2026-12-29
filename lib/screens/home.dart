import 'package:flutter/material.dart';

import '../engine.dart';
import '../insights.dart';
import '../models.dart';
import '../store.dart';
import '../sync/home_sync.dart';
import '../ui.dart';
import '../widgets/cycle_ring.dart';
import '../widgets/glow.dart';
import '../widgets/motion.dart';
import 'day_sheet.dart';
import 'sync_screen.dart';

class HomeScreen extends StatelessWidget {
  const HomeScreen({super.key, required this.store, required this.sync});
  final Store store;
  final HomeSync sync;

  @override
  Widget build(BuildContext context) {
    final e = store.engine;
    final info = e.info(store.today);
    final next = e.nextPeriod;
    final c = e.current;
    final text = Theme.of(context).textTheme;
    final l = context.l;
    final i = Insights(store);
    final late = i.lateDays;
    final emergency = i.emergencyDays;
    final read = store.readEmergencies;
    return SyncList(
      sync: sync,
      children: [
        _StatusCard(info: info),
        if (emergency.any((d) => !read.contains(dayKey(d)))) ...[
          const SizedBox(height: 12),
          Hint(
            l.morningAfterText(emergency.first),
            icon: Icons.medication_outlined,
            action: TextButton(
              style: TextButton.styleFrom(
                  foregroundColor:
                      Theme.of(context).colorScheme.onTertiaryContainer),
              onPressed: () => store.markEmergenciesRead(emergency),
              child: Text(l.read),
            ),
          ),
        ],
        if (e.longHighPhase || late != null) ...[
          const SizedBox(height: 12),
          Hint(
            [
              if (e.longHighPhase) l.hintLongHigh else l.hintLate(late!),
              _testText(l, i, store.today),
            ].join('\n'),
            icon: Icons.event_busy,
          ),
        ],
        const SizedBox(height: 12),
        Section(
          child: Column(
            children: [
              ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 330),
                child: CycleRing(
                  engine: e,
                  child: c == null
                      ? Text(l.enterFirst, textAlign: TextAlign.center)
                      : Column(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Text(l.cycleDay, style: text.labelLarge),
                            Text('${info.cycleDay}', style: text.displayMedium),
                            Text(l.phase(info.phase!),
                                style: text.titleMedium,
                                textAlign: TextAlign.center),
                          ],
                        ),
                ),
              ),
              if (c != null) ...[
                const SizedBox(height: 12),
                _Fact(
                  icon: Icons.water_drop,
                  color: AppColors.of(context).redIcon,
                  label: l.nextPeriod,
                  value: _nextText(l, next!, store.today),
                ),
                _Fact(
                  icon: Icons.egg,
                  color: AppColors.of(context).egg,
                  label: c.shift != null
                      ? l.ovulationMeasured
                      : l.ovulationEstimated,
                  value: l.around(l.day(addDays(c.start, c.ovulationDay - 1))),
                ),
              ],
            ],
          ),
        ),
        const SizedBox(height: 12),
        Press(child: _PeriodButton(store: store)),
        const SizedBox(height: 8),
        Press(
          child: OutlinedButton.icon(
            style: OutlinedButton.styleFrom(
                minimumSize: const Size.fromHeight(50)),
            onPressed: () => showDaySheet(context, store, store.today),
            icon: const Icon(Icons.edit_note),
            label: Text(l.logToday),
          ),
        ),
        // Ist die Periode überfällig, ist die Phase nur noch geraten.
        if (c != null && late == null && !store.data.specialSituation) ...[
          const SizedBox(height: 12),
          Section(
            title: l.phaseNow(l.phase(info.phase!)),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(l.phaseInfo(info.phase!,
                    ending: daysBetween(store.today, next!) <= 5)),
                if (c.shift == null && info.phase != Phase.menstruation) ...[
                  const SizedBox(height: 6),
                  Text(l.phaseEstimated, style: text.bodySmall),
                ],
              ],
            ),
          ),
        ],
        for (final h in _hints(e, l)) ...[const SizedBox(height: 12), h],
      ],
    );
  }

  static String _nextText(AppLocalizations l, DateTime next, DateTime today) {
    final d = daysBetween(today, next);
    if (d < 0) return l.periodLate(-d);
    return d == 0 ? l.periodToday : l.periodIn(d, l.day(next));
  }

  /// Ab wann ein Schwangerschaftstest verlässlich ist.
  static String _testText(AppLocalizations l, Insights i, DateTime today) {
    final sex = i.lastUnprotected;
    if (sex == null) return l.testUnknown;
    final from = addDays(sex, Insights.testAfterDays);
    return from.isAfter(today) ? l.testFrom(l.day(from)) : l.testNow;
  }

  static List<Widget> _hints(CycleEngine e, AppLocalizations l) {
    final s = e.stats;
    final unusual = e.current?.unusual ?? false;
    final calendar = !e.data.strictMode && !e.data.specialSituation && !unusual;
    return [
      if (e.data.specialSituation)
        Hint(l.hintSpecial)
      else if (e.data.strictMode && !(e.current?.tempMode ?? false))
        Hint(l.hintStrict, icon: Icons.thermostat)
      else if (unusual)
        Hint(l.hintUnusual, icon: Icons.warning_amber_rounded)
      else if (calendar && s.short && !(e.current?.tempMode ?? false))
        Hint(l.hintShort, icon: Icons.thermostat)
      else if (calendar && !s.enough)
        Hint(l.hintTooFew(s.count, minCycles), icon: Icons.school_outlined)
      else if (calendar && s.learning)
        Hint(l.hintLearning(s.count, learnedCycles),
            icon: Icons.school_outlined),
      if (calendar && s.enough && s.spread > 7)
        Hint(l.hintSpread(s.spread), icon: Icons.warning_amber_rounded),
      if (s.outside > 0)
        Hint(l.hintOutside(minLength, maxLength),
            icon: Icons.warning_amber_rounded),
    ];
  }
}

class _StatusCard extends StatelessWidget {
  const _StatusCard({required this.info});
  final DayInfo info;

  @override
  Widget build(BuildContext context) {
    final l = context.l;
    final colors = AppColors.of(context);
    final none = info.color == DayColor.none;
    final bg = none
        ? Theme.of(context).colorScheme.surfaceContainerHighest
        : colors.strong(info.color);
    final fg = none ? Theme.of(context).colorScheme.onSurface : Colors.white;
    final text = Theme.of(context).textTheme;
    return GlowCard(
      color: none ? Colors.transparent : bg,
      radius: 24,
      child: _content(context, l, bg, fg, text),
    );
  }

  Widget _content(BuildContext context, AppLocalizations l, Color bg, Color fg,
      TextTheme text) {
    return Container(
      padding: const EdgeInsets.all(20),
      decoration:
          BoxDecoration(color: bg, borderRadius: BorderRadius.circular(24)),
      child: Row(
        children: [
          PopIn(
            delay: const Duration(milliseconds: 200),
            child: Icon(colorIcon(info.color), size: 56, color: fg),
          ),
          const SizedBox(width: 16),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(l.todayDate(l.day(info.date)),
                    style: text.labelLarge?.copyWith(color: fg)),
                Text(l.colorTitle(info.color),
                    style: text.headlineMedium
                        ?.copyWith(color: fg, fontWeight: FontWeight.w700)),
                Text(l.colorMeaning(info),
                    style: text.titleSmall?.copyWith(color: fg)),
                const SizedBox(height: 6),
                Text(l.reason(info.reason),
                    style: text.bodySmall?.copyWith(color: fg)),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _Fact extends StatelessWidget {
  const _Fact(
      {required this.icon,
      required this.color,
      required this.label,
      required this.value});
  final IconData icon;
  final Color color;
  final String label;
  final String value;

  @override
  Widget build(BuildContext context) => Padding(
        padding: const EdgeInsets.symmetric(vertical: 4),
        child: Row(
          children: [
            Icon(icon, color: color, size: 20),
            const SizedBox(width: 10),
            Expanded(
              child: Text.rich(TextSpan(children: [
                TextSpan(
                    text: '$label: ',
                    style: const TextStyle(fontWeight: FontWeight.w600)),
                TextSpan(text: value),
              ])),
            ),
          ],
        ),
      );
}

class _PeriodButton extends StatelessWidget {
  const _PeriodButton({required this.store});
  final Store store;

  @override
  Widget build(BuildContext context) {
    final p = store.periodBefore(store.today);
    final open =
        p != null && p.end == null && daysBetween(p.start, store.today) <= 10;
    final style =
        FilledButton.styleFrom(minimumSize: const Size.fromHeight(54));
    if (open) {
      return FilledButton.icon(
        style: style,
        onPressed: () => endPeriod(context, store, p),
        icon: const Icon(Icons.water_drop_outlined),
        label: Text(context.l.periodEnded),
      );
    }
    return FilledButton.icon(
      style: style,
      onPressed: () => startPeriod(context, store),
      icon: const Icon(Icons.water_drop),
      label: Text(context.l.periodStarted),
    );
  }
}

/// Fragt nach dem ersten Blutungstag und trägt ihn ein.
Future<void> startPeriod(BuildContext context, Store store) async {
  final picked = await showDatePicker(
    context: context,
    helpText: context.l.firstBleedingDay,
    initialDate: DateTime(store.today.year, store.today.month, store.today.day),
    firstDate: DateTime(store.today.year - 2),
    lastDate: DateTime(store.today.year, store.today.month, store.today.day),
  );
  if (picked == null || !context.mounted) return;
  await addPeriodChecked(context, store, dayOf(picked));
}

Future<void> endPeriod(BuildContext context, Store store, Period p) async {
  final picked = await showDatePicker(
    context: context,
    helpText: context.l.lastBleedingDay,
    initialDate: DateTime(store.today.year, store.today.month, store.today.day),
    firstDate: DateTime(p.start.year, p.start.month, p.start.day),
    lastDate: DateTime(store.today.year, store.today.month, store.today.day),
  );
  if (picked == null) return;
  await store.setPeriodEnd(p, dayOf(picked));
}
