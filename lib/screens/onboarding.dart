import 'package:flutter/material.dart';

import '../models.dart';
import '../store.dart';
import '../sync/home_sync.dart';
import '../ui.dart';
import 'day_sheet.dart';
import 'more.dart';
import 'qr_screens.dart';

class Onboarding extends StatefulWidget {
  const Onboarding({super.key, required this.store, required this.sync});
  final Store store;
  final HomeSync sync;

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
      helpText: context.l.firstDayOfPeriod,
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
                      ? context.l.next
                      : store.data.periods.isEmpty
                          ? context.l.enterLater
                          : context.l.letsGo),
                ),
              ),
            ],
          ),
        ),
      );

  List<Widget> _intro(BuildContext context) => [
        LanguagePicker(store: store),
        const SizedBox(height: 12),
        Center(
          child: ClipRRect(
            borderRadius: BorderRadius.circular(22),
            child: Image.asset('assets/icon.png',
                width: 96,
                cacheWidth:
                    (96 * MediaQuery.devicePixelRatioOf(context)).round()),
          ),
        ),
        const SizedBox(height: 12),
        Text('Cycle Tracker',
            textAlign: TextAlign.center,
            style: Theme.of(context).textTheme.headlineMedium),
        const SizedBox(height: 8),
        Text(
          context.l.introWeak,
          textAlign: TextAlign.center,
          style: Theme.of(context)
              .textTheme
              .titleMedium
              ?.copyWith(fontWeight: FontWeight.bold),
        ),
        const SizedBox(height: 8),
        Text(
          context.l.introText,
          textAlign: TextAlign.center,
        ),
        const SizedBox(height: 12),
        const FactList(),
        CheckboxListTile(
          contentPadding: EdgeInsets.zero,
          controlAffinity: ListTileControlAffinity.leading,
          value: _read,
          onChanged: (v) => setState(() => _read = v ?? false),
          title: Text(context.l.introCheck),
        ),
      ];

  List<Widget> _dates(BuildContext context) {
    final starts = store.data.periods.reversed.toList();
    final l = context.l;
    return [
      Text(l.pastPeriods, style: Theme.of(context).textTheme.headlineSmall),
      const SizedBox(height: 8),
      Text(l.pastPeriodsText),
      const SizedBox(height: 12),
      for (final p in starts)
        ListTile(
          contentPadding: EdgeInsets.zero,
          leading: Icon(Icons.water_drop, color: AppColors.of(context).redIcon),
          title: Text(l.day(p.start)),
          subtitle: Text('${p.start.year}'),
          trailing: IconButton(
            tooltip: l.remove,
            icon: const Icon(Icons.close),
            onPressed: () => store.removePeriod(p),
          ),
        ),
      OutlinedButton.icon(
        onPressed: _pick,
        icon: const Icon(Icons.add),
        label: Text(starts.isEmpty ? l.addLastPeriod : l.addEarlierPeriod),
      ),
      OutlinedButton.icon(
        onPressed: () => scanQr(context, store, widget.sync),
        icon: const Icon(Icons.qr_code_scanner),
        label: Text(l.fromOtherPhone),
      ),
      const Divider(height: 32),
      SpecialSwitch(store: store),
    ];
  }
}
