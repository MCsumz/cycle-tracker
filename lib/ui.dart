/// Farben, Datumsformate und kleine Bausteine.
library;

import 'package:flutter/material.dart';

import 'engine.dart';
import 'models.dart';

const rose = Color(0xFFD92B5E);

class AppColors {
  const AppColors(this.dark);
  factory AppColors.of(BuildContext c) =>
      AppColors(Theme.of(c).brightness == Brightness.dark);
  final bool dark;

  Color get red => dark ? const Color(0xFFF0546F) : const Color(0xFFD8334F);
  Color get green => dark ? const Color(0xFF3FBF86) : const Color(0xFF1E8E5C);
  Color get redSoft => dark ? const Color(0xFF5A2430) : const Color(0xFFFFD3DA);
  Color get greenSoft =>
      dark ? const Color(0xFF1C4A37) : const Color(0xFFC9EEDB);
  Color get none => dark ? const Color(0xFF3A3336) : const Color(0xFFEDE6E8);
  Color get egg => dark ? const Color(0xFFFFC857) : const Color(0xFFE09A00);

  Color strong(DayColor c) => switch (c) {
        DayColor.green => green,
        DayColor.red => red,
        DayColor.none => none,
      };
  Color soft(DayColor c) => switch (c) {
        DayColor.green => greenSoft,
        DayColor.red => redSoft,
        DayColor.none => none,
      };
}

ThemeData buildTheme(Brightness b) {
  final scheme = ColorScheme.fromSeed(
      seedColor: rose,
      brightness: b,
      primary: b == Brightness.light ? const Color(0xFFBF2354) : null);
  return ThemeData(
    colorScheme: scheme,
    scaffoldBackgroundColor:
        b == Brightness.light ? const Color(0xFFFFF8F9) : null,
    cardTheme: CardThemeData(
      elevation: 0,
      margin: EdgeInsets.zero,
      color: b == Brightness.light ? Colors.white : scheme.surfaceContainer,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(20),
        side: BorderSide(color: scheme.outlineVariant.withValues(alpha: .5)),
      ),
    ),
    appBarTheme: const AppBarTheme(backgroundColor: Colors.transparent),
  );
}

const months = [
  'Jänner', 'Februar', 'März', 'April', 'Mai', 'Juni', 'Juli', 'August', //
  'September', 'Oktober', 'November', 'Dezember',
];
const weekdays = ['Mo', 'Di', 'Mi', 'Do', 'Fr', 'Sa', 'So'];

String fmtDay(DateTime d) =>
    '${weekdays[d.weekday - 1]}, ${d.day}. ${months[d.month - 1]}';
String fmtShort(DateTime d) => '${d.day}.${d.month}.${d.year}';
String fmtTemp(int centi) =>
    '${centi ~/ 100},${(centi % 100).toString().padLeft(2, '0')}';
String fmtDays(int n) => n == 1 ? '1 Tag' : '$n Tage';

/// "36,52", "36.5" oder "36" als Hundertstel, null wenn unplausibel.
int? parseTemp(String s) {
  final v = double.tryParse(s.trim().replaceAll(',', '.'));
  if (v == null) return null;
  final centi = (v * 100).round();
  return centi >= 3400 && centi <= 4200 ? centi : null;
}

String colorTitle(DayColor c) => switch (c) {
      DayColor.green => 'Grüner Tag',
      DayColor.red => 'Roter Tag',
      DayColor.none => 'Keine Aussage',
    };

String colorMeaning(DayInfo i) => switch (i.color) {
      DayColor.green => i.confirmed
          ? 'Unfruchtbar, per Temperatur bestätigt'
          : 'Laut Kalender unfruchtbar',
      DayColor.red => 'Fruchtbar möglich – nur geschützt',
      DayColor.none => 'Wie einen roten Tag behandeln',
    };

IconData colorIcon(DayColor c) => switch (c) {
      DayColor.green => Icons.check_circle_rounded,
      DayColor.red => Icons.do_not_disturb_on_rounded,
      DayColor.none => Icons.help_rounded,
    };

class Section extends StatelessWidget {
  const Section({super.key, this.title, required this.child, this.padding});
  final String? title;
  final Widget child;
  final EdgeInsets? padding;

  @override
  Widget build(BuildContext context) => Card(
        child: Padding(
          padding: padding ?? const EdgeInsets.all(16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              if (title != null) ...[
                Text(title!, style: Theme.of(context).textTheme.titleMedium),
                const SizedBox(height: 10),
              ],
              child,
            ],
          ),
        ),
      );
}

class Hint extends StatelessWidget {
  const Hint(this.text, {super.key, this.icon = Icons.info_outline_rounded});
  final String text;
  final IconData icon;

  @override
  Widget build(BuildContext context) {
    final s = Theme.of(context).colorScheme;
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: s.tertiaryContainer,
        borderRadius: BorderRadius.circular(16),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(icon, size: 20, color: s.onTertiaryContainer),
          const SizedBox(width: 10),
          Expanded(
            child: Text(text, style: TextStyle(color: s.onTertiaryContainer)),
          ),
        ],
      ),
    );
  }
}

Future<bool> confirm(BuildContext context, String title, String text,
    {String yes = 'Ja', String no = 'Abbrechen'}) async {
  return await showDialog<bool>(
        context: context,
        builder: (c) => AlertDialog(
          title: Text(title),
          content: Text(text),
          actions: [
            TextButton(
                onPressed: () => Navigator.pop(c, false), child: Text(no)),
            FilledButton(
                onPressed: () => Navigator.pop(c, true), child: Text(yes)),
          ],
        ),
      ) ??
      false;
}

String painLabel(int p) => const ['Keine', 'Leicht', 'Mittel', 'Stark'][p];
DateTime firstOfMonth(DateTime d) => DateTime.utc(d.year, d.month);
DateTime dateFromPicker(DateTime d) => dayOf(d);
