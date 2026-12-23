import 'package:flutter/material.dart';

import '../engine.dart';
import '../models.dart';
import '../store.dart';
import '../ui.dart';
import 'day_sheet.dart';

class CalendarScreen extends StatefulWidget {
  const CalendarScreen({super.key, required this.store});
  final Store store;

  @override
  State<CalendarScreen> createState() => _CalendarScreenState();
}

class _CalendarScreenState extends State<CalendarScreen> {
  static const _origin = 1200;
  final _pages = PageController(initialPage: _origin);
  late final DateTime _base = firstOfMonth(widget.store.today);
  int _page = _origin;

  DateTime _month(int page) =>
      DateTime.utc(_base.year, _base.month + page - _origin);

  @override
  void dispose() {
    _pages.dispose();
    super.dispose();
  }

  void _go(int page) => _pages.animateToPage(page,
      duration: const Duration(milliseconds: 250), curve: Curves.easeOut);

  @override
  Widget build(BuildContext context) {
    final m = _month(_page);
    return Column(
      children: [
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 8),
          child: Row(
            children: [
              IconButton(
                  tooltip: context.l.prevMonth,
                  onPressed: () => _go(_page - 1),
                  icon: const Icon(Icons.chevron_left)),
              Expanded(
                child: GestureDetector(
                  onTap: () => _go(_origin),
                  child: Text(context.l.month(m),
                      textAlign: TextAlign.center,
                      style: Theme.of(context).textTheme.titleLarge),
                ),
              ),
              IconButton(
                  tooltip: context.l.nextMonth,
                  onPressed: () => _go(_page + 1),
                  icon: const Icon(Icons.chevron_right)),
            ],
          ),
        ),
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
          child: Row(
            children: [
              for (final w in context.l.weekdays)
                Expanded(
                    child: Text(w,
                        textAlign: TextAlign.center,
                        style: Theme.of(context).textTheme.labelMedium)),
            ],
          ),
        ),
        Expanded(
          child: PageView.builder(
            controller: _pages,
            onPageChanged: (p) => setState(() => _page = p),
            itemBuilder: (context, p) =>
                MonthGrid(store: widget.store, month: _month(p)),
          ),
        ),
        // Bei großer Schrift scrollt die Legende, statt den Kalender zu
        // verdrängen.
        ConstrainedBox(
          constraints:
              BoxConstraints(maxHeight: MediaQuery.sizeOf(context).height * .2),
          child: const SingleChildScrollView(child: _Legend()),
        ),
      ],
    );
  }
}

class MonthGrid extends StatelessWidget {
  const MonthGrid({super.key, required this.store, required this.month});
  final Store store;
  final DateTime month;

  @override
  Widget build(BuildContext context) {
    final first = addDays(month, 1 - month.weekday);
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 12),
      child: Column(
        children: [
          for (var w = 0; w < 6; w++)
            Expanded(
              child: Row(
                children: [
                  for (var d = 0; d < 7; d++)
                    Expanded(child: _cell(context, addDays(first, w * 7 + d))),
                ],
              ),
            ),
        ],
      ),
    );
  }

  Widget _cell(BuildContext context, DateTime date) {
    if (date.month != month.month) return const SizedBox.expand();
    return DayCell(
      info: store.engine.info(date),
      log: store.log(date),
      today: date == store.today,
      onTap: () => showDaySheet(context, store, date),
    );
  }
}

/// Balken der fruchtbarsten Tage.
const _gold = Color(0xFFFFC857);

class DayCell extends StatelessWidget {
  const DayCell(
      {super.key,
      required this.info,
      required this.log,
      required this.today,
      required this.onTap});
  final DayInfo info;
  final DayLog log;
  final bool today;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final l = context.l;
    final colors = AppColors.of(context);
    final scheme = Theme.of(context).colorScheme;
    final solid = !info.forecast && info.color != DayColor.none;
    final bg = solid ? colors.strong(info.color) : colors.soft(info.color);
    final fg = solid ? Colors.white : scheme.onSurface;
    // Auf kräftigem Rot braucht es das hellere Gold.
    final gold = solid ? _gold : colors.egg;
    final fertile = info.isFertileWindow ||
        info.isOvulation && info.color != DayColor.green;
    final icons = <Widget>[
      if (info.isPeriod)
        Icon(Icons.water_drop, size: 14, color: fg)
      else if (info.isPredictedPeriod)
        Icon(Icons.water_drop_outlined, size: 14, color: colors.redIcon),
      if (info.isOvulation) Icon(Icons.egg, size: 14, color: gold),
      if (info.confirmed)
        const Icon(Icons.verified, size: 13, color: Colors.white),
      if (log.sex != Sex.none) Icon(Icons.favorite, size: 12, color: fg),
      if (log.ovulationPain) Icon(Icons.bolt, size: 13, color: fg),
      if (log.tempCenti != null) Icon(Icons.thermostat, size: 12, color: fg),
    ];
    return Semantics(
      button: true,
      label: [
        l.day(info.date),
        l.colorTitle(info.color),
        if (info.isPeriod) l.period,
        if (info.isPredictedPeriod) l.periodExpected,
        if (info.isOvulation) l.phaseOvulation,
        if (info.isFertileWindow) l.phaseFertile,
      ].join(', '),
      excludeSemantics: true,
      onTap: onTap,
      child: Padding(
        padding: const EdgeInsets.all(2),
        child: Material(
          color: bg,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(12),
            side: today
                ? BorderSide(color: scheme.onSurface, width: 2.5)
                : BorderSide.none,
          ),
          clipBehavior: Clip.antiAlias,
          child: InkWell(
            onTap: onTap,
            child: Container(
              constraints: const BoxConstraints.expand(),
              decoration: fertile
                  ? BoxDecoration(
                      border:
                          Border(bottom: BorderSide(color: _gold, width: 8)))
                  : null,
              child: FittedBox(
                fit: BoxFit.scaleDown,
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Text('${info.date.day}',
                        style: TextStyle(
                            color: fg,
                            fontSize: 16,
                            fontWeight:
                                today ? FontWeight.w800 : FontWeight.w600)),
                    SizedBox(
                      height: 16,
                      child:
                          Row(mainAxisSize: MainAxisSize.min, children: icons),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _Legend extends StatelessWidget {
  const _Legend();

  @override
  Widget build(BuildContext context) {
    final l = context.l;
    final c = AppColors.of(context);
    final style = Theme.of(context).textTheme.bodySmall;
    Widget box(Color color, String t) => Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
                width: 14,
                height: 14,
                decoration: BoxDecoration(
                    color: color, borderRadius: BorderRadius.circular(4))),
            const SizedBox(width: 5),
            Flexible(child: Text(t, style: style)),
          ],
        );
    Widget icon(IconData i, Color color, String t) => Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(i, size: 15, color: color),
            const SizedBox(width: 4),
            Flexible(child: Text(t, style: style)),
          ],
        );
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 8, 16, 12),
      child: Wrap(
        alignment: WrapAlignment.center,
        spacing: 14,
        runSpacing: 6,
        children: [
          box(c.green, l.legendGreen),
          box(c.red, l.legendRed),
          Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              box(c.greenSoft, ''),
              Flexible(child: box(c.redSoft, l.legendForecast)),
            ],
          ),
          box(c.none, l.legendNone),
          icon(Icons.water_drop, c.redIcon, l.period),
          icon(Icons.egg, c.egg, l.phaseOvulation),
          box(_gold, l.legendFertile),
          icon(Icons.verified, c.green, l.legendMeasured),
          icon(Icons.bolt, Theme.of(context).colorScheme.onSurface,
              l.ovulationPain),
          icon(Icons.favorite, Theme.of(context).colorScheme.onSurface, l.sex),
        ],
      ),
    );
  }
}
