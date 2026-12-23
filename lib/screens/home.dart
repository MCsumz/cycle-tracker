import 'package:flutter/material.dart';

import '../engine.dart';
import '../models.dart';
import '../store.dart';
import '../ui.dart';
import '../widgets/cycle_ring.dart';
import 'day_sheet.dart';

class HomeScreen extends StatelessWidget {
  const HomeScreen({super.key, required this.store});
  final Store store;

  @override
  Widget build(BuildContext context) {
    final e = store.engine;
    final info = e.info(store.today);
    final next = e.nextPeriod;
    final c = e.current;
    final text = Theme.of(context).textTheme;
    return ListView(
      padding: const EdgeInsets.fromLTRB(16, 8, 16, 24),
      children: [
        _StatusCard(info: info),
        const SizedBox(height: 12),
        Section(
          child: Column(
            children: [
              ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 330),
                child: CycleRing(
                  engine: e,
                  child: c == null
                      ? const Text(
                          'Trag den ersten Tag der letzten Periode ein.',
                          textAlign: TextAlign.center)
                      : Column(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Text('Zyklustag', style: text.labelLarge),
                            Text('${info.cycleDay}', style: text.displayMedium),
                            Text(info.phase!.label,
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
                  color: AppColors.of(context).red,
                  label: 'Nächste Periode',
                  value: _nextText(e, next!, store.today),
                ),
                _Fact(
                  icon: Icons.egg,
                  color: AppColors.of(context).egg,
                  label: c.shift != null
                      ? 'Eisprung (gemessen)'
                      : 'Eisprung (geschätzt)',
                  value: 'um ${fmtDay(addDays(c.start, c.ovulationDay - 1))}',
                ),
              ],
            ],
          ),
        ),
        const SizedBox(height: 12),
        _PeriodButton(store: store),
        const SizedBox(height: 8),
        OutlinedButton.icon(
          style:
              OutlinedButton.styleFrom(minimumSize: const Size.fromHeight(50)),
          onPressed: () => showDaySheet(context, store, store.today),
          icon: const Icon(Icons.edit_note),
          label: const Text('Heute eintragen'),
        ),
        for (final h in _hints(e)) ...[const SizedBox(height: 12), h],
      ],
    );
  }

  static String _nextText(CycleEngine e, DateTime next, DateTime today) {
    final d = daysBetween(today, next);
    if (d < 0) return 'seit ${d == -1 ? '1 Tag' : '${-d} Tagen'} erwartet';
    if (d == 0) return 'heute erwartet';
    return 'in ${d == 1 ? '1 Tag' : '$d Tagen'}, um ${fmtDay(next)}';
  }

  static List<Widget> _hints(CycleEngine e) {
    final s = e.stats;
    return [
      if (e.data.specialSituation)
        const Hint('Besondere Situation ist aktiv: Es gibt keine grünen Tage. '
            'Ändern unter „Mehr“.')
      else if (!s.enough)
        Hint(
          'Lernphase: ${s.count} von $minCycles Zyklen. Vorher gibt es grüne '
          'Tage nur mit bestätigtem Temperaturanstieg. Tipp: Frühere '
          'Periodenbeginne im Kalender nachtragen.',
          icon: Icons.school_outlined,
        )
      else if (s.learning)
        Hint(
          'Lernphase: ${s.count} von $learnedCycles Zyklen. Bis dahin sind '
          'zur Sicherheit mehr Tage rot.',
          icon: Icons.school_outlined,
        ),
      if (e.longHighPhase)
        const Hint('Die Temperatur ist seit 18 Tagen oder länger hoch. '
            'Ein Schwangerschaftstest ist sinnvoll.')
      else if (e.overdue)
        const Hint('Der Zyklus ist länger als alle bisherigen. Falls die '
            'Periode schon da war, trag sie nach. Sonst ist ein '
            'Schwangerschaftstest sinnvoll.'),
      if (!e.data.specialSituation && s.enough && s.spread > 7)
        Hint(
          'Die Zyklen schwanken um ${s.spread} Tage. Für den Kalender allein '
          'ist das viel. Die Temperaturmessung ist hier klar besser.',
          icon: Icons.warning_amber_rounded,
        ),
      if (!e.data.specialSituation && s.excluded >= 2)
        const Hint(
          'Mehrere Abstände sind ungewöhnlich lang oder kurz. Fehlt eine '
          'Periode? Dann im Kalender nachtragen.',
          icon: Icons.warning_amber_rounded,
        ),
    ];
  }
}

class _StatusCard extends StatelessWidget {
  const _StatusCard({required this.info});
  final DayInfo info;

  @override
  Widget build(BuildContext context) {
    final colors = AppColors.of(context);
    final none = info.color == DayColor.none;
    final bg = none
        ? Theme.of(context).colorScheme.surfaceContainerHighest
        : colors.dark
            ? colors.soft(info.color)
            : colors.strong(info.color);
    final fg = none ? Theme.of(context).colorScheme.onSurface : Colors.white;
    final text = Theme.of(context).textTheme;
    return Container(
      padding: const EdgeInsets.all(20),
      decoration:
          BoxDecoration(color: bg, borderRadius: BorderRadius.circular(24)),
      child: Row(
        children: [
          Icon(colorIcon(info.color), size: 56, color: fg),
          const SizedBox(width: 16),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text('Heute, ${fmtDay(info.date)}',
                    style: text.labelLarge?.copyWith(color: fg)),
                Text(colorTitle(info.color),
                    style: text.headlineMedium
                        ?.copyWith(color: fg, fontWeight: FontWeight.w700)),
                Text(colorMeaning(info),
                    style: text.titleSmall?.copyWith(color: fg)),
                if (info.reason.isNotEmpty) ...[
                  const SizedBox(height: 6),
                  Text(info.reason, style: text.bodySmall?.copyWith(color: fg)),
                ],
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
        label: const Text('Periode ist zu Ende'),
      );
    }
    return FilledButton.icon(
      style: style,
      onPressed: () => startPeriod(context, store),
      icon: const Icon(Icons.water_drop),
      label: const Text('Periode hat begonnen'),
    );
  }
}

/// Fragt nach dem ersten Blutungstag und trägt ihn ein.
Future<void> startPeriod(BuildContext context, Store store) async {
  final picked = await showDatePicker(
    context: context,
    helpText: 'Erster Blutungstag',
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
    helpText: 'Letzter Blutungstag',
    initialDate: DateTime(store.today.year, store.today.month, store.today.day),
    firstDate: DateTime(p.start.year, p.start.month, p.start.day),
    lastDate: DateTime(store.today.year, store.today.month, store.today.day),
  );
  if (picked == null) return;
  await store.setPeriodEnd(p, dayOf(picked));
}
