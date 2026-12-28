import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../models.dart';
import '../engine.dart';
import '../insights.dart';
import '../store.dart';
import '../ui.dart';

Future<void> showDaySheet(BuildContext context, Store store, DateTime date) =>
    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      showDragHandle: true,
      useSafeArea: true,
      builder: (_) => DaySheet(store: store, date: date),
    );

/// Trägt einen Periodenbeginn ein und fragt bei auffällig kurzem Abstand nach.
Future<void> addPeriodChecked(
    BuildContext context, Store store, DateTime start) async {
  final gap = store.distanceToNearestStart(start);
  if (gap != null && gap < 21) {
    final ok = await confirm(
      context,
      context.l.reallyNewTitle,
      context.l.reallyNewText(gap),
      yes: context.l.enterAnyway,
    );
    if (!ok) return;
  }
  await store.addPeriod(start);
}

class DaySheet extends StatefulWidget {
  const DaySheet({super.key, required this.store, required this.date});
  final Store store;
  final DateTime date;

  @override
  State<DaySheet> createState() => _DaySheetState();
}

class _DaySheetState extends State<DaySheet> {
  late final DayLog _initial = widget.store.fullLog(widget.date);

  /// Vom Schalter „Für die ganze Periode“, null = noch nicht angetippt.
  bool? _whole;
  late Bleeding _bleeding = _initial.bleeding;
  late int _pain = _initial.pain;
  late bool _disturbed = _initial.disturbed;
  late Mucus _mucus = _initial.mucus;
  late LhTest _lh = _initial.lh;
  late bool _ovulationPain = _initial.ovulationPain;
  late Sex _sex = _initial.sex;
  late final _temp = TextEditingController(
      text: _initial.tempCenti == null
          ? ''
          : context.l.temp(_initial.tempCenti!));
  late final _note = TextEditingController(text: _initial.note);

  Store get store => widget.store;
  DateTime get date => widget.date;

  @override
  void dispose() {
    _temp.dispose();
    _note.dispose();
    super.dispose();
  }

  /// Solange alle Tage gleich sind, gilt eine Änderung für alle.
  bool get _wholePeriod {
    final p = store.periodOn(date);
    return p != null && (_whole ?? store.sameAllPeriod(p));
  }

  bool get _tempInvalid =>
      _temp.text.trim().isNotEmpty && parseTemp(_temp.text) == null;

  Future<void> _save() async {
    if (_tempInvalid) return;
    final centi = parseTemp(_temp.text);
    await store.setLog(
      date,
      DayLog(
        bleeding: _bleeding,
        pain: _pain,
        tempCenti: centi,
        disturbed: centi != null && _disturbed,
        mucus: _mucus,
        lh: _lh,
        ovulationPain: _ovulationPain,
        sex: _sex,
        note: _note.text.trim(),
      ),
      before: _initial,
      wholePeriod: _wholePeriod,
    );
    unawaited(HapticFeedback.lightImpact());
    if (mounted) Navigator.pop(context);
  }

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: store,
      builder: (context, _) {
        final info = store.engine.info(date);
        final future = date.isAfter(store.today);
        return Padding(
          padding:
              EdgeInsets.only(bottom: MediaQuery.viewInsetsOf(context).bottom),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Flexible(
                child: ListView(
                  shrinkWrap: true,
                  padding: const EdgeInsets.fromLTRB(20, 0, 20, 16),
                  children: [
                    Text(context.l.day(date),
                        style: Theme.of(context).textTheme.headlineSmall),
                    const SizedBox(height: 8),
                    _header(context, info),
                    if (!future) ...[
                      const SizedBox(height: 12),
                      _periodControls(context),
                      const Divider(height: 28),
                      ..._fields(context, info),
                    ],
                  ],
                ),
              ),
              if (!future)
                Padding(
                  padding: const EdgeInsets.fromLTRB(20, 8, 20, 16),
                  child: FilledButton(
                    style: FilledButton.styleFrom(
                        minimumSize: const Size.fromHeight(52)),
                    onPressed: _tempInvalid ? null : _save,
                    child: Text(context.l.save),
                  ),
                ),
            ],
          ),
        );
      },
    );
  }

  Widget _header(BuildContext context, DayInfo info) {
    final l = context.l;
    final colors = AppColors.of(context);
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: colors.soft(info.color),
        borderRadius: BorderRadius.circular(16),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(colorIcon(info.color),
              color: info.color == DayColor.none
                  ? null
                  : colors.strong(info.color)),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  info.forecast
                      ? l.forecastTitle(l.colorTitle(info.color))
                      : l.colorTitle(info.color),
                  style: const TextStyle(fontWeight: FontWeight.w700),
                ),
                Text(l.reason(info.reason)),
                if (info.cycleDay != null)
                  Text(l.cycleDayPhase(info.cycleDay!, l.phase(info.phase!))),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _periodControls(BuildContext context) {
    final l = context.l;
    final starting = store.periodStartingOn(date);
    final before = store.periodBefore(date);
    final cycle = store.engine.cycleFor(date);
    final canEnd = before != null && daysBetween(before.start, date) <= 14;
    return Wrap(
      spacing: 8,
      runSpacing: 4,
      children: [
        FilterChip(
          avatar: const Icon(Icons.water_drop, size: 18),
          showCheckmark: false,
          label: Text(l.periodStarts),
          selected: starting != null,
          onSelected: (on) async {
            if (on) {
              await addPeriodChecked(context, store, date);
            } else if (await confirm(context, l.deletePeriodTitle,
                l.deletePeriodText(l.shortDate(date)),
                yes: l.delete)) {
              await store.removePeriod(starting!);
            }
          },
        ),
        if (canEnd)
          FilterChip(
            avatar: const Icon(Icons.water_drop_outlined, size: 18),
            showCheckmark: false,
            label: Text(l.lastBleedingDay),
            selected: before.end == date,
            onSelected: (on) => store.setPeriodEnd(before, on ? date : null),
          ),
        if (cycle != null)
          FilterChip(
            avatar: const Icon(Icons.warning_amber_rounded, size: 18),
            showCheckmark: false,
            label: Text(l.unusualCycle),
            selected: cycle.unusual,
            onSelected: (on) async {
              if (!on ||
                  await confirm(context, l.unusualTitle, l.unusualText,
                      yes: l.unusualMark)) {
                await store.setUnusual(date, on);
              }
            },
          ),
      ],
    );
  }

  List<Widget> _fields(BuildContext context, DayInfo info) {
    final l = context.l;
    final bleeding = [
      _label(l.bleeding, null),
      _chips(Bleeding.values, _bleeding, l.bleedingLabel, (v) => _bleeding = v),
      _label(l.pain, null),
      _chips(const [0, 1, 2, 3], _pain, l.painLabel, (v) => _pain = v),
    ];
    return [
      if (info.isPeriod) ...[
        ...bleeding,
        const SizedBox(height: 8),
        SwitchListTile(
          contentPadding: EdgeInsets.zero,
          title: Text(l.wholePeriod),
          subtitle: Text(l.wholePeriodSub),
          value: _wholePeriod,
          onChanged: (v) => setState(() => _whole = v),
        ),
      ],
      _label(l.temperature, l.temperatureSub),
      TextField(
        controller: _temp,
        keyboardType: const TextInputType.numberWithOptions(decimal: true),
        onChanged: (_) => setState(() {}),
        decoration: InputDecoration(
          border: const OutlineInputBorder(),
          hintText: l.temperatureHint(l.temp(3652)),
          suffixText: '°C',
          errorText: _tempInvalid ? l.temperatureInvalid : null,
        ),
      ),
      if (_temp.text.trim().isNotEmpty)
        SwitchListTile(
          contentPadding: EdgeInsets.zero,
          title: Text(l.disturbed),
          subtitle: Text(l.disturbedSub),
          value: _disturbed,
          onChanged: (v) => setState(() => _disturbed = v),
        ),
      _label(l.mucus, l.mucusSub),
      _chips(Mucus.values, _mucus, l.mucusLabel, (v) => _mucus = v),
      _label(l.lh, l.lhSub),
      _chips(LhTest.values, _lh, l.lhLabel, (v) => _lh = v),
      SwitchListTile(
        contentPadding: EdgeInsets.zero,
        title: Text(l.ovulationPain),
        subtitle: Text(l.ovulationPainSub),
        value: _ovulationPain,
        onChanged: (v) => setState(() => _ovulationPain = v),
      ),
      if (!info.isPeriod) ...bleeding,
      _label(l.sex, null),
      _chips(Sex.values, _sex, l.sexLabel, (v) => _sex = v),
      if (Insights(store).isEmergency(date, _sex)) ...[
        const SizedBox(height: 10),
        Hint(l.morningAfterText(date)),
      ],
      _label(l.note, null),
      TextField(
        controller: _note,
        minLines: 1,
        maxLines: 4,
        decoration: const InputDecoration(border: OutlineInputBorder()),
      ),
    ];
  }

  Widget _label(String title, String? sub) => Padding(
        padding: const EdgeInsets.only(top: 16, bottom: 6),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(title, style: Theme.of(context).textTheme.titleSmall),
            if (sub != null)
              Text(sub, style: Theme.of(context).textTheme.bodySmall),
          ],
        ),
      );

  Widget _chips<T>(List<T> values, T selected, String Function(T) label,
          void Function(T) set) =>
      Wrap(
        spacing: 8,
        children: [
          for (final v in values)
            ChoiceChip(
              label: Text(label(v)),
              selected: v == selected,
              onSelected: (_) => setState(() => set(v)),
            ),
        ],
      );
}
