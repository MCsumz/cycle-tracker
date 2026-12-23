import 'package:flutter/material.dart';

import '../models.dart';
import '../engine.dart';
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
      'Wirklich eine neue Periode?',
      'Der nächste eingetragene Beginn ist nur ${fmtDays(gap)} entfernt. Das '
          'ist eher eine Zwischenblutung, etwa rund um den Eisprung, also mitten '
          'in der fruchtbaren Zeit. Schmierblutungen lieber nur als Blutung am '
          'jeweiligen Tag eintragen.',
      yes: 'Trotzdem eintragen',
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
  late final DayLog _initial = widget.store.log(widget.date);
  late Bleeding _bleeding = _initial.bleeding;
  late int _pain = _initial.pain;
  late bool _disturbed = _initial.disturbed;
  late Mucus _mucus = _initial.mucus;
  late LhTest _lh = _initial.lh;
  late Sex _sex = _initial.sex;
  late final _temp = TextEditingController(
      text: _initial.tempCenti == null ? '' : fmtTemp(_initial.tempCenti!));
  late final _note = TextEditingController(text: _initial.note);

  Store get store => widget.store;
  DateTime get date => widget.date;

  @override
  void dispose() {
    _temp.dispose();
    _note.dispose();
    super.dispose();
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
        sex: _sex,
        note: _note.text.trim(),
      ),
    );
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
                    Text(fmtDay(date),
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
                    child: const Text('Speichern'),
                  ),
                ),
            ],
          ),
        );
      },
    );
  }

  Widget _header(BuildContext context, DayInfo info) {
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
                  '${colorTitle(info.color)}${info.forecast ? ' (Prognose)' : ''}',
                  style: const TextStyle(fontWeight: FontWeight.w700),
                ),
                Text(info.reason.isEmpty
                    ? 'Vor der ersten eingetragenen Periode.'
                    : info.reason),
                if (info.cycleDay != null)
                  Text('Zyklustag ${info.cycleDay} · ${info.phase!.label}'),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _periodControls(BuildContext context) {
    final starting = store.periodStartingOn(date);
    final before = store.periodBefore(date);
    final canEnd = before != null && daysBetween(before.start, date) <= 14;
    return Wrap(
      spacing: 8,
      runSpacing: 4,
      children: [
        FilterChip(
          avatar: const Icon(Icons.water_drop, size: 18),
          showCheckmark: false,
          label: const Text('Periode beginnt'),
          selected: starting != null,
          onSelected: (on) async {
            if (on) {
              await addPeriodChecked(context, store, date);
            } else if (await confirm(context, 'Periode löschen?',
                'Der Eintrag vom ${fmtShort(date)} wird entfernt.',
                yes: 'Löschen')) {
              await store.removePeriod(starting!);
            }
          },
        ),
        if (canEnd)
          FilterChip(
            avatar: const Icon(Icons.water_drop_outlined, size: 18),
            showCheckmark: false,
            label: const Text('Letzter Blutungstag'),
            selected: before.end == date,
            onSelected: (on) => store.setPeriodEnd(before, on ? date : null),
          ),
      ],
    );
  }

  List<Widget> _fields(BuildContext context, DayInfo info) => [
        _label(
            'Basaltemperatur',
            'Morgens vor dem Aufstehen, macht die '
                'Vorhersage am meisten besser'),
        TextField(
          controller: _temp,
          keyboardType: const TextInputType.numberWithOptions(decimal: true),
          onChanged: (_) => setState(() {}),
          decoration: InputDecoration(
            border: const OutlineInputBorder(),
            hintText: 'z. B. 36,52',
            suffixText: '°C',
            errorText: _tempInvalid ? 'Wert zwischen 34 und 42 °C' : null,
          ),
        ),
        if (_temp.text.trim().isNotEmpty)
          SwitchListTile(
            contentPadding: EdgeInsets.zero,
            title: const Text('Messung gestört'),
            subtitle: const Text(
                'Krank, Alkohol, kurz oder schlecht geschlafen, andere Uhrzeit'),
            value: _disturbed,
            onChanged: (v) => setState(() => _disturbed = v),
          ),
        _label('Zervixschleim', 'Glasig und dehnbar heißt: Eisprung ist nah'),
        _chips(Mucus.values, _mucus, (v) => v.label, (v) => _mucus = v),
        _label('Ovulationstest (LH)', 'Teststreifen mit Urin'),
        _chips(LhTest.values, _lh, (v) => v.label, (v) => _lh = v),
        _label('Blutung', null),
        _chips(
            Bleeding.values, _bleeding, (v) => v.label, (v) => _bleeding = v),
        _label('Schmerzen', null),
        _chips(const [0, 1, 2, 3], _pain, painLabel, (v) => _pain = v),
        _label('Sex', null),
        _chips(Sex.values, _sex, (v) => v.label, (v) => _sex = v),
        if (_sex == Sex.unprotected && info.color != DayColor.green) ...[
          const SizedBox(height: 10),
          const Hint('Ungeschützt an einem roten Tag: Die „Pille danach“ wirkt '
              'umso besser, je früher sie genommen wird, je nach Wirkstoff bis '
              '3 oder 5 Tage danach. Die Apotheke berät.'),
        ],
        _label('Notiz', null),
        TextField(
          controller: _note,
          minLines: 1,
          maxLines: 4,
          decoration: const InputDecoration(border: OutlineInputBorder()),
        ),
      ];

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
