import 'package:flutter/material.dart';

import '../engine.dart';
import '../models.dart';
import '../store.dart';
import '../ui.dart';
import 'day_sheet.dart';
import 'more.dart';

class Onboarding extends StatefulWidget {
  const Onboarding({super.key, required this.store});
  final Store store;

  @override
  State<Onboarding> createState() => _OnboardingState();
}

class _OnboardingState extends State<Onboarding> {
  bool _read = false;
  int _step = 0;

  Store get store => widget.store;

  Future<void> _pick() async {
    final t = store.today;
    final before = store.data.periods.isEmpty
        ? t
        : addDays(store.data.periods.first.start, -28);
    final picked = await showDatePicker(
      context: context,
      helpText: 'Erster Tag einer Periode',
      initialDate: DateTime(before.year, before.month, before.day),
      firstDate: DateTime(t.year - 3),
      lastDate: DateTime(t.year, t.month, t.day),
    );
    if (picked != null && mounted) {
      await addPeriodChecked(context, store, dayOf(picked));
    }
  }

  @override
  Widget build(BuildContext context) => Scaffold(
        body: SafeArea(
          child: Column(
            children: [
              Expanded(
                child: ListView(
                  padding: const EdgeInsets.all(20),
                  children: _step == 0 ? _intro(context) : _dates(context),
                ),
              ),
              Padding(
                padding: const EdgeInsets.fromLTRB(20, 8, 20, 16),
                child: FilledButton(
                  style: FilledButton.styleFrom(
                      minimumSize: const Size.fromHeight(54)),
                  onPressed: _step == 0
                      ? (_read ? () => setState(() => _step = 1) : null)
                      : store.accept,
                  child: Text(_step == 0
                      ? 'Weiter'
                      : store.data.periods.isEmpty
                          ? 'Später eintragen'
                          : 'Los geht’s'),
                ),
              ),
            ],
          ),
        ),
      );

  List<Widget> _intro(BuildContext context) => [
        Center(
          child: ClipRRect(
            borderRadius: BorderRadius.circular(22),
            child: Image.asset('assets/icon.png', width: 96),
          ),
        ),
        const SizedBox(height: 12),
        Text('Cycle Tracker',
            textAlign: TextAlign.center,
            style: Theme.of(context).textTheme.headlineMedium),
        const SizedBox(height: 8),
        const Text(
          'Grün heißt unfruchtbar, Rot heißt: Eine Schwangerschaft ist möglich.',
          textAlign: TextAlign.center,
        ),
        const SizedBox(height: 12),
        const FactList(),
        CheckboxListTile(
          contentPadding: EdgeInsets.zero,
          controlAffinity: ListTileControlAffinity.leading,
          value: _read,
          onChanged: (v) => setState(() => _read = v ?? false),
          title: const Text(
              'Gelesen. Mir ist klar, dass die App keine sichere Verhütung '
              'garantiert.'),
        ),
      ];

  List<Widget> _dates(BuildContext context) {
    final starts = store.data.periods.reversed.toList();
    final cycles = store.engine.stats.count;
    return [
      Text('Bisherige Perioden',
          style: Theme.of(context).textTheme.headlineSmall),
      const SizedBox(height: 8),
      const Text('Trag den ersten Blutungstag der letzten Perioden ein, so '
          'viele du sicher weißt. Mit 7 Einträgen (6 vollen Zyklen) gibt es '
          'sofort grüne Tage, mit 13 ist die Lernphase vorbei. Bitte nicht '
          'raten: Falsche Daten sind schlechter als keine.'),
      const SizedBox(height: 12),
      for (final p in starts)
        ListTile(
          contentPadding: EdgeInsets.zero,
          leading: Icon(Icons.water_drop, color: AppColors.of(context).red),
          title: Text(fmtDay(p.start)),
          subtitle: Text('${p.start.year}'),
          trailing: IconButton(
            tooltip: 'Entfernen',
            icon: const Icon(Icons.close),
            onPressed: () => store.removePeriod(p),
          ),
        ),
      OutlinedButton.icon(
        onPressed: _pick,
        icon: const Icon(Icons.add),
        label: Text(starts.isEmpty
            ? 'Letzte Periode eintragen'
            : 'Frühere Periode eintragen'),
      ),
      const SizedBox(height: 8),
      Text('$cycles von $minCycles nötigen Zyklen'),
      const Divider(height: 32),
      SpecialSwitch(store: store),
    ];
  }
}
