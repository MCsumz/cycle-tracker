import 'package:flutter/material.dart';

import '../engine.dart';
import '../models.dart';
import '../store.dart';
import '../sync/home_sync.dart';
import '../ui.dart';
import '../widgets/glow.dart';
import '../widgets/motion.dart';
import 'day_sheet.dart';
import 'sync_screen.dart';

class CalendarScreen extends StatefulWidget {
  const CalendarScreen({super.key, required this.store, required this.sync});
  final Store store;
  final HomeSync sync;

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
    return SyncPage(
        sync: widget.sync,
        child: Column(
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
                itemBuilder: (context, p) => p == _origin
                    ? Reveal(
                        duration: const Duration(milliseconds: 800),
                        builder: (context, t) => MonthGrid(
                            store: widget.store, month: _month(p), wave: t),
                      )
                    : MonthGrid(store: widget.store, month: _month(p)),
              ),
            ),
            // Bei großer Schrift scrollt die Legende, statt den Kalender zu
            // verdrängen.
            ConstrainedBox(
              constraints: BoxConstraints(
                  maxHeight: MediaQuery.sizeOf(context).height * .2),
              child: const SingleChildScrollView(child: _Legend()),
            ),
          ],
        ));
  }
}

class MonthGrid extends StatelessWidget {
  const MonthGrid(
      {super.key, required this.store, required this.month, this.wave});

  /// Beim Öffnen des Kalenders springen die Tage in einer Welle auf.
  final Animation<double>? wave;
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
                    Expanded(
                        child: _waved(
                            w + d, _cell(context, addDays(first, w * 7 + d)))),
                ],
              ),
            ),
        ],
      ),
    );
  }

  Widget _waved(int i, Widget cell) => wave == null
      ? cell
      : ScaleTransition(
          scale: part(wave!, .05 * i, .05 * i + .45, Curves.easeOutBack),
          child: cell,
        );

  Widget _cell(BuildContext context, DateTime date) {
    if (date.month != month.month) return const SizedBox.expand();
    final cell = _dayCell(context, date);
    if (date != store.today) return cell;
    final info = store.engine.info(date);
    final color = info.color == DayColor.none
        ? Theme.of(context).colorScheme.onSurface
        : AppColors.of(context).strong(info.color);
    final halo = Halo(color: color, radius: 12, child: cell);
    if (wave == null) return halo;
    return GlowPulse(color: color, radius: 12, child: halo);
  }

  Widget _dayCell(BuildContext context, DateTime date) {
    return DayCell(
      info: store.engine.info(date),
      log: store.log(date),
      today: date == store.today,
      onTap: () => showDaySheet(context, store, date),
    );
  }
}

/// Symbole im Kalender. Sie stehen immer auf Weiß und haben dadurch auf jeder
/// Tagesfarbe und in der Legende dieselbe Farbe.
enum Mark {
  period(Icons.water_drop, Color(0xFFD8334F)),
  expected(Icons.water_drop_outlined, Color(0xFFD8334F)),
  ovulation(Icons.egg, Color(0xFFE09A00)),
  measured(Icons.verified, Color(0xFF1E8E5C)),
  sex(Icons.favorite, Color(0xFF7B3FA0)),
  pain(Icons.bolt, Color(0xFF2B2225)),
  temperature(Icons.thermostat, Color(0xFF2B6CB0));

  const Mark(this.icon, this.color);
  final IconData icon;
  final Color color;
}

class _Marks extends StatelessWidget {
  const _Marks(this.marks);
  final List<Mark> marks;

  @override
  Widget build(BuildContext context) => Container(
        height: 18,
        padding: const EdgeInsets.symmetric(horizontal: 3),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(9),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            for (final m in marks) Icon(m.icon, size: 14, color: m.color),
          ],
        ),
      );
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
    final fertile = info.isFertileWindow ||
        info.isOvulation && info.color != DayColor.green;
    final marks = [
      if (info.isPeriod)
        Mark.period
      else if (info.isPredictedPeriod)
        Mark.expected,
      if (info.isOvulation) Mark.ovulation,
      if (info.confirmed) Mark.measured,
      if (log.sex != Sex.none) Mark.sex,
      if (log.ovulationPain) Mark.pain,
      if (log.tempCenti != null) Mark.temperature,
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
        child: Press(
            scale: .88,
            child: Material(
              color: bg,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(12),
                side: today
                    ? BorderSide(color: scheme.onSurface, width: 2.5)
                    : BorderSide.none,
              ),
              // Zuschneiden kostet bei jedem Bild, nur der goldene Streifen
              // unten braucht es.
              clipBehavior: fertile ? Clip.antiAlias : Clip.none,
              child: InkWell(
                borderRadius: BorderRadius.circular(12),
                onTap: onTap,
                child: Container(
                  constraints: const BoxConstraints.expand(),
                  decoration: fertile
                      ? BoxDecoration(
                          border: Border(
                              bottom: BorderSide(color: _gold, width: 8)))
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
                          height: 18,
                          child: React(
                            value: marks.length,
                            child: marks.isEmpty
                                ? const SizedBox()
                                : _Marks(marks),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            )),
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
    Widget mark(Mark m, String t) => Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            _Marks([m]),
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
          box(_gold, l.legendFertile),
          mark(Mark.period, l.period),
          mark(Mark.expected, l.periodExpected),
          mark(Mark.ovulation, l.phaseOvulation),
          mark(Mark.measured, l.legendMeasured),
          mark(Mark.temperature, l.temperature),
          mark(Mark.pain, l.ovulationPain),
          mark(Mark.sex, l.sex),
        ],
      ),
    );
  }
}
