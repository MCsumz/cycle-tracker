/// Farben, Datumsformate und kleine Bausteine.
library;

import 'package:flutter/cupertino.dart' show CupertinoPageTransitionsBuilder;
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:intl/intl.dart' hide TextDirection;

import 'app_lock.dart' show BiometricKind;
import 'engine.dart';
import 'insights.dart';
import 'l10n/app_localizations.dart';
import 'models.dart';

export 'l10n/app_localizations.dart';

/// Farbe der App, für jedes Handy eigens wählbar. Kein Grün: Rot und Grün
/// sagen etwas über die Tage, die bleiben in jeder Farbe gleich.
enum Accent {
  rose(Color(0xFFD92B5E)),
  plum(Color(0xFF9C3587)),
  violet(Color(0xFF6A4BC4)),
  blue(Color(0xFF2F62C9)),
  ocean(Color(0xFF00758F)),
  copper(Color(0xFFA85A1C)),
  graphite(Color(0xFF5B6068));

  const Accent(this.color);
  final Color color;
}

class AppColors {
  const AppColors(this.dark);
  factory AppColors.of(BuildContext c) =>
      AppColors(Theme.of(c).brightness == Brightness.dark);
  final bool dark;

  /// Rot und Grün sind in beiden Designs gleich, damit ein Tag überall gleich
  /// aussieht. Blass, also näher am Hintergrund, heißt Prognose.
  Color get red => const Color(0xFFD8334F);
  Color get green => const Color(0xFF1E8E5C);
  Color get redSoft => dark ? const Color(0xFF5E2B36) : const Color(0xFFFFD3DA);
  Color get greenSoft =>
      dark ? const Color(0xFF1F4A38) : const Color(0xFFC9EEDB);

  /// Für kleine Symbole auf dem Hintergrund.
  Color get redIcon => dark ? const Color(0xFFFF8095) : red;
  Color get none => dark ? const Color(0xFF363636) : const Color(0xFFEDE6E8);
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

final _themes = <(Brightness, Accent), ThemeData>{};

ThemeData buildTheme(Brightness b, [Accent accent = Accent.rose]) =>
    _themes[(b, accent)] ??= _build(b, accent);

ThemeData _build(Brightness b, Accent accent) {
  final dark = b == Brightness.dark;
  var scheme = ColorScheme.fromSeed(
      seedColor: accent.color,
      // Das Rot von Material ist im Dunkeln ein blasses Rosa.
      error: dark ? const Color(0xFFFF5449) : null,
      onError: dark ? Colors.black : null,
      errorContainer: dark ? const Color(0xFF8C1410) : null,
      onErrorContainer: dark ? Colors.white : null,
      brightness: b,
      dynamicSchemeVariant: accent == Accent.graphite
          ? DynamicSchemeVariant.neutral
          : DynamicSchemeVariant.tonalSpot,
      primary: b == Brightness.dark
          ? null
          : accent == Accent.rose
              ? const Color(0xFFBF2354)
              : accent.color);
  if (dark) {
    // Aus Rosa macht Material im Dunkeln Braun, darum reines Grau.
    scheme = scheme.copyWith(
      surface: const Color(0xFF121212),
      onSurface: const Color(0xFFF5F5F5),
      onSurfaceVariant: const Color(0xFFC4C4C4),
      surfaceContainerLowest: const Color(0xFF0C0C0C),
      surfaceContainerLow: const Color(0xFF1C1C1C),
      surfaceContainer: const Color(0xFF202020),
      surfaceContainerHigh: const Color(0xFF262626),
      surfaceContainerHighest: const Color(0xFF333333),
      outline: const Color(0xFF8C8C8C),
      outlineVariant: const Color(0xFF404040),
      tertiaryContainer: const Color(0xFF333333),
      onTertiaryContainer: const Color(0xFFF5F5F5),
      surfaceTint: Colors.transparent,
    );
  }
  final theme = ThemeData(
    colorScheme: scheme,
    pageTransitionsTheme: const PageTransitionsTheme(builders: {
      TargetPlatform.android: FadeForwardsPageTransitionsBuilder(),
      TargetPlatform.iOS: CupertinoPageTransitionsBuilder(),
    }),
    scaffoldBackgroundColor: b == Brightness.light
        ? accent == Accent.rose
            ? const Color(0xFFFFF8F9)
            : Color.lerp(Colors.white, accent.color, .04)
        : null,
    cardTheme: CardThemeData(
      elevation: 0,
      margin: EdgeInsets.zero,
      color: b == Brightness.light ? Colors.white : scheme.surfaceContainer,
      shape: ThinOutline(
        borderRadius: BorderRadius.circular(20),
        side: BorderSide(color: scheme.outlineVariant.withValues(alpha: .5)),
      ),
    ),
    appBarTheme: AppBarTheme(
      backgroundColor: Colors.transparent,
      // Aus der durchsichtigen Farbe leitet Flutter sonst immer helle
      // Symbole ab, die im hellen Design unsichtbar sind.
      systemOverlayStyle: SystemUiOverlayStyle(
        statusBarColor: Colors.transparent,
        statusBarIconBrightness:
            b == Brightness.light ? Brightness.dark : Brightness.light,
        statusBarBrightness: b,
      ),
    ),
  );
  return theme.copyWith(
    // Im Dunkeln kein weißer Balken.
    snackBarTheme: SnackBarThemeData(
      behavior: SnackBarBehavior.floating,
      backgroundColor: dark ? const Color(0xFF333333) : const Color(0xFF2B2B2B),
      // Mit der Schrift der App.
      contentTextStyle: theme.textTheme.bodyMedium!
          .copyWith(color: Colors.white, fontSize: 14, height: 1.43),
      actionTextColor: dark ? scheme.primary : scheme.inversePrimary,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
    ),
  );
}

extension ContextL10n on BuildContext {
  AppLocalizations get l => AppLocalizations.of(this);
}

/// Datum, Zahlen und Bezeichnungen in der gewählten Sprache.
extension Format on AppLocalizations {
  String get _locale =>
      const {'de': 'de_AT', 'en': 'en_GB'}[localeName] ?? localeName;

  String day(DateTime d) => DateFormat.MMMEd(_locale).format(d);
  String shortDate(DateTime d) => DateFormat.yMd(_locale).format(d);
  String month(DateTime d) => DateFormat.yMMMM(_locale).format(d);
  String weekdayName(int weekday) =>
      DateFormat.EEEE(_locale).format(DateTime.utc(2024, 1, weekday));
  String decimal(double v) => NumberFormat('0.#', _locale).format(v);
  String biometric(BiometricKind k) => switch (k) {
        BiometricKind.fingerprint => fingerprint,
        BiometricKind.faceId => 'Face ID',
        BiometricKind.touchId => 'Touch ID',
      };
  String time(DateTime d) => DateFormat.Hm(_locale).format(d);

  /// Montag bis Sonntag, abgekürzt.
  List<String> get weekdays => [
        for (var i = 0; i < 7; i++)
          DateFormat('ccc', _locale).format(DateTime.utc(2024, 1, 1 + i)),
      ];

  String temp(int centi) => NumberFormat('0.00', _locale).format(centi / 100);

  String colorTitle(DayColor c) => switch (c) {
        DayColor.green => greenDay,
        DayColor.red => redDay,
        DayColor.none => noStatement,
      };

  String colorMeaning(DayInfo i) => switch (i.color) {
        DayColor.green => i.confirmed ? meaningConfirmed : meaningCalendar,
        DayColor.red => meaningRed,
        DayColor.none => meaningNone,
      };

  String phase(Phase p) => switch (p) {
        Phase.menstruation => phaseMenstruation,
        Phase.follicular => phaseFollicular,
        Phase.fertile => phaseFertile,
        Phase.ovulation => phaseOvulation,
        Phase.luteal => phaseLuteal,
      };

  String phaseInfo(Phase p, {required bool ending}) => switch (p) {
        Phase.menstruation => infoMenstruation,
        Phase.follicular => infoFollicular,
        Phase.fertile => infoFertile,
        Phase.ovulation => infoOvulation,
        Phase.luteal => ending ? infoLutealEnd : infoLuteal,
      };

  /// Hinweis auf die Pille danach nach riskantem Sex am Tag [d].
  String morningAfterText(DateTime d) => morningAfter(
      day(d), day(addDays(d, 3)), day(addDays(d, morningAfterDays)));

  String reason(Reason r) => switch (r) {
        Reason.noPeriod => reasonNoPeriod,
        Reason.special => reasonSpecial,
        Reason.tempConfirmed => reasonTempConfirmed,
        Reason.tempDropped => reasonTempDropped,
        Reason.longerThanAll => reasonLongerThanAll,
        Reason.calendarAfter => reasonCalendarAfter,
        Reason.calendarBefore => reasonCalendarBefore,
        Reason.strictNoTemps => reasonStrictNoTemps,
        Reason.waiting => reasonWaiting,
        Reason.unusual => reasonUnusual,
        Reason.tooFew => reasonTooFew(minCycles),
        Reason.outside => reasonOutside(minLength, maxLength),
        Reason.variable => reasonVariable,
        Reason.lateSign => reasonLateSign,
        Reason.earlySign => reasonEarlySign,
        Reason.maybeSpotting => reasonMaybeSpotting,
        Reason.possible => reasonPossible,
        Reason.tooFar => reasonTooFar,
        Reason.forecastVariable => reasonForecastVariable,
        Reason.forecastOverdue => reasonForecastOverdue,
        Reason.forecastGreen => reasonForecastGreen,
      };

  String bleedingLabel(Bleeding b) => switch (b) {
        Bleeding.none => bleedingNone,
        Bleeding.spotting => bleedingSpotting,
        Bleeding.light => bleedingLight,
        Bleeding.medium => bleedingMedium,
        Bleeding.heavy => bleedingHeavy,
      };

  String painLabel(int p) => [painNone, painLight, painMedium, painStrong][p];

  String mucusLabel(Mucus m) => switch (m) {
        Mucus.unknown => mucusUnknown,
        Mucus.dry => mucusDry,
        Mucus.creamy => mucusCreamy,
        Mucus.eggwhite => mucusEggwhite,
      };

  String lhLabel(LhTest t) => switch (t) {
        LhTest.none => lhNone,
        LhTest.negative => lhNegative,
        LhTest.positive => lhPositive,
      };

  String sexLabel(Sex s) => switch (s) {
        Sex.none => sexNone,
        Sex.protected => sexProtected,
        Sex.withdrawal => sexWithdrawal,
        Sex.unprotected => sexUnprotected,
      };
}

/// "36,52", "36.5" oder "36" als Hundertstel, null wenn unplausibel.
int? parseTemp(String s) {
  final v = double.tryParse(s.trim().replaceAll(',', '.'));
  if (v == null) return null;
  final centi = (v * 100).round();
  return centi >= 3400 && centi <= 4200 ? centi : null;
}

IconData colorIcon(DayColor c) => switch (c) {
      DayColor.green => Icons.check_circle_rounded,
      DayColor.red => Icons.do_not_disturb_on_rounded,
      DayColor.none => Icons.help_rounded,
    };

/// Der Rand einer Karte als Linie. Sonst füllt Flutter den Ring zwischen zwei
/// Umrissen, was beim Scrollen in jedem Bild so viel kostet wie die ganze
/// Fläche der Karte.
class ThinOutline extends RoundedRectangleBorder {
  const ThinOutline({super.side, super.borderRadius});

  @override
  void paint(Canvas canvas, Rect rect, {TextDirection? textDirection}) {
    if (side.style == BorderStyle.none) return;
    canvas.drawRRect(
        borderRadius
            .resolve(textDirection)
            .toRRect(rect)
            .deflate(side.width / 2),
        side.toPaint());
  }
}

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
  const Hint(this.text,
      {super.key, this.icon = Icons.info_outline_rounded, this.action});
  final String text;
  final Widget? action;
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
          Icon(icon,
              size: 20,
              // Auf dem Grau macht erst die Farbe es zum Hinweis.
              color: s.brightness == Brightness.dark
                  ? s.primary
                  : s.onTertiaryContainer),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(text, style: TextStyle(color: s.onTertiaryContainer)),
                if (action != null)
                  Align(alignment: Alignment.centerRight, child: action),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

Future<bool> confirm(BuildContext context, String title, String text,
    {required String yes}) async {
  return await showDialog<bool>(
        context: context,
        builder: (c) => AlertDialog(
          title: Text(title),
          content: Text(text),
          actions: [
            TextButton(
                onPressed: () => Navigator.pop(c, false),
                child: Text(c.l.cancel)),
            FilledButton(
                onPressed: () => Navigator.pop(c, true), child: Text(yes)),
          ],
        ),
      ) ??
      false;
}

DateTime firstOfMonth(DateTime d) => DateTime.utc(d.year, d.month);
