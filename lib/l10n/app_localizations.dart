import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:intl/intl.dart' as intl;

import 'app_localizations_de.dart';
import 'app_localizations_en.dart';
import 'app_localizations_hu.dart';

// ignore_for_file: type=lint

/// Callers can lookup localized strings with an instance of AppLocalizations
/// returned by `AppLocalizations.of(context)`.
///
/// Applications need to include `AppLocalizations.delegate()` in their app's
/// `localizationDelegates` list, and the locales they support in the app's
/// `supportedLocales` list. For example:
///
/// ```dart
/// import 'l10n/app_localizations.dart';
///
/// return MaterialApp(
///   localizationsDelegates: AppLocalizations.localizationsDelegates,
///   supportedLocales: AppLocalizations.supportedLocales,
///   home: MyApplicationHome(),
/// );
/// ```
///
/// ## Update pubspec.yaml
///
/// Please make sure to update your pubspec.yaml to include the following
/// packages:
///
/// ```yaml
/// dependencies:
///   # Internationalization support.
///   flutter_localizations:
///     sdk: flutter
///   intl: any # Use the pinned version from flutter_localizations
///
///   # Rest of dependencies
/// ```
///
/// ## iOS Applications
///
/// iOS applications define key application metadata, including supported
/// locales, in an Info.plist file that is built into the application bundle.
/// To configure the locales supported by your app, you’ll need to edit this
/// file.
///
/// First, open your project’s ios/Runner.xcworkspace Xcode workspace file.
/// Then, in the Project Navigator, open the Info.plist file under the Runner
/// project’s Runner folder.
///
/// Next, select the Information Property List item, select Add Item from the
/// Editor menu, then select Localizations from the pop-up menu.
///
/// Select and expand the newly-created Localizations item then, for each
/// locale your application supports, add a new item and select the locale
/// you wish to add from the pop-up menu in the Value field. This list should
/// be consistent with the languages listed in the AppLocalizations.supportedLocales
/// property.
abstract class AppLocalizations {
  AppLocalizations(String locale)
      : localeName = intl.Intl.canonicalizedLocale(locale.toString());

  final String localeName;

  static AppLocalizations of(BuildContext context) {
    return Localizations.of<AppLocalizations>(context, AppLocalizations)!;
  }

  static const LocalizationsDelegate<AppLocalizations> delegate =
      _AppLocalizationsDelegate();

  /// A list of this localizations delegate along with the default localizations
  /// delegates.
  ///
  /// Returns a list of localizations delegates containing this delegate along with
  /// GlobalMaterialLocalizations.delegate, GlobalCupertinoLocalizations.delegate,
  /// and GlobalWidgetsLocalizations.delegate.
  ///
  /// Additional delegates can be added by appending to this list in
  /// MaterialApp. This list does not have to be used at all if a custom list
  /// of delegates is preferred or required.
  static const List<LocalizationsDelegate<dynamic>> localizationsDelegates =
      <LocalizationsDelegate<dynamic>>[
    delegate,
    GlobalMaterialLocalizations.delegate,
    GlobalCupertinoLocalizations.delegate,
    GlobalWidgetsLocalizations.delegate,
  ];

  /// A list of this localizations delegate's supported locales.
  static const List<Locale> supportedLocales = <Locale>[
    Locale('de'),
    Locale('en'),
    Locale('hu')
  ];

  /// No description provided for @tabToday.
  ///
  /// In en, this message translates to:
  /// **'Today'**
  String get tabToday;

  /// No description provided for @tabCalendar.
  ///
  /// In en, this message translates to:
  /// **'Calendar'**
  String get tabCalendar;

  /// No description provided for @tabCycles.
  ///
  /// In en, this message translates to:
  /// **'Cycles'**
  String get tabCycles;

  /// No description provided for @tabMore.
  ///
  /// In en, this message translates to:
  /// **'More'**
  String get tabMore;

  /// No description provided for @cancel.
  ///
  /// In en, this message translates to:
  /// **'Cancel'**
  String get cancel;

  /// No description provided for @save.
  ///
  /// In en, this message translates to:
  /// **'Save'**
  String get save;

  /// No description provided for @delete.
  ///
  /// In en, this message translates to:
  /// **'Delete'**
  String get delete;

  /// No description provided for @next.
  ///
  /// In en, this message translates to:
  /// **'Continue'**
  String get next;

  /// No description provided for @days.
  ///
  /// In en, this message translates to:
  /// **'{n, plural, =1{1 day} other{{n} days}}'**
  String days(int n);

  /// No description provided for @greenDay.
  ///
  /// In en, this message translates to:
  /// **'Green day'**
  String get greenDay;

  /// No description provided for @redDay.
  ///
  /// In en, this message translates to:
  /// **'Red day'**
  String get redDay;

  /// No description provided for @noStatement.
  ///
  /// In en, this message translates to:
  /// **'No statement'**
  String get noStatement;

  /// No description provided for @meaningConfirmed.
  ///
  /// In en, this message translates to:
  /// **'Probably infertile, confirmed by temperature'**
  String get meaningConfirmed;

  /// No description provided for @meaningCalendar.
  ///
  /// In en, this message translates to:
  /// **'Probably infertile according to the calendar'**
  String get meaningCalendar;

  /// No description provided for @meaningRed.
  ///
  /// In en, this message translates to:
  /// **'Possibly fertile – only with protection'**
  String get meaningRed;

  /// No description provided for @meaningNone.
  ///
  /// In en, this message translates to:
  /// **'Treat it like a red day'**
  String get meaningNone;

  /// No description provided for @phaseMenstruation.
  ///
  /// In en, this message translates to:
  /// **'Menstruation'**
  String get phaseMenstruation;

  /// No description provided for @phaseFollicular.
  ///
  /// In en, this message translates to:
  /// **'Follicular phase'**
  String get phaseFollicular;

  /// No description provided for @phaseFertile.
  ///
  /// In en, this message translates to:
  /// **'Fertile window'**
  String get phaseFertile;

  /// No description provided for @phaseOvulation.
  ///
  /// In en, this message translates to:
  /// **'Ovulation'**
  String get phaseOvulation;

  /// No description provided for @phaseLuteal.
  ///
  /// In en, this message translates to:
  /// **'Luteal phase'**
  String get phaseLuteal;

  /// No description provided for @reasonNoPeriod.
  ///
  /// In en, this message translates to:
  /// **'Before the first recorded period.'**
  String get reasonNoPeriod;

  /// No description provided for @reasonSpecial.
  ///
  /// In en, this message translates to:
  /// **'Special situation is on (breastfeeding, after birth or hormones): no green days.'**
  String get reasonSpecial;

  /// No description provided for @reasonTempConfirmed.
  ///
  /// In en, this message translates to:
  /// **'The temperature rise is confirmed, so ovulation is probably over. No guarantee.'**
  String get reasonTempConfirmed;

  /// No description provided for @reasonTempDropped.
  ///
  /// In en, this message translates to:
  /// **'The temperature has dropped again. Red until it is higher again.'**
  String get reasonTempDropped;

  /// No description provided for @reasonLongerThanAll.
  ///
  /// In en, this message translates to:
  /// **'This cycle is longer than all before. Ovulation may have shifted.'**
  String get reasonLongerThanAll;

  /// No description provided for @reasonCalendarAfter.
  ///
  /// In en, this message translates to:
  /// **'By the calendar, ovulation is probably over. It was not measured. No guarantee.'**
  String get reasonCalendarAfter;

  /// No description provided for @reasonCalendarBefore.
  ///
  /// In en, this message translates to:
  /// **'Early cycle day, by the calendar still before the fertile window. No guarantee.'**
  String get reasonCalendarBefore;

  /// No description provided for @reasonStrictNoTemps.
  ///
  /// In en, this message translates to:
  /// **'Strict mode: green only after the temperature rise following ovulation is confirmed.'**
  String get reasonStrictNoTemps;

  /// No description provided for @reasonWaiting.
  ///
  /// In en, this message translates to:
  /// **'The confirmed temperature rise is still missing. Until then it stays red.'**
  String get reasonWaiting;

  /// No description provided for @reasonTooFew.
  ///
  /// In en, this message translates to:
  /// **'Not enough data yet: green days start after {n} complete cycles or with temperature readings.'**
  String reasonTooFew(int n);

  /// No description provided for @reasonOutside.
  ///
  /// In en, this message translates to:
  /// **'A cycle was shorter than {min} or longer than {max} days, so the calendar is not reliable.'**
  String reasonOutside(int min, int max);

  /// No description provided for @reasonVariable.
  ///
  /// In en, this message translates to:
  /// **'The cycles vary too much for the calendar. Green only with temperature readings.'**
  String get reasonVariable;

  /// No description provided for @reasonLateSign.
  ///
  /// In en, this message translates to:
  /// **'LH test, cervical mucus or ovulation pain point to a later ovulation.'**
  String get reasonLateSign;

  /// No description provided for @reasonEarlySign.
  ///
  /// In en, this message translates to:
  /// **'Cervical mucus, LH test or ovulation pain show that the fertile time has already started.'**
  String get reasonEarlySign;

  /// No description provided for @reasonMaybeSpotting.
  ///
  /// In en, this message translates to:
  /// **'The last bleeding was less than 21 days ago. This may be bleeding between periods.'**
  String get reasonMaybeSpotting;

  /// No description provided for @reasonPossible.
  ///
  /// In en, this message translates to:
  /// **'Pregnancy is possible during this time.'**
  String get reasonPossible;

  /// No description provided for @reasonTooFar.
  ///
  /// In en, this message translates to:
  /// **'Too far in the future for a statement.'**
  String get reasonTooFar;

  /// No description provided for @reasonForecastVariable.
  ///
  /// In en, this message translates to:
  /// **'Forecast: depending on when the next period starts, this day may be fertile.'**
  String get reasonForecastVariable;

  /// No description provided for @reasonForecastOverdue.
  ///
  /// In en, this message translates to:
  /// **'The period is overdue. The forecast returns once it is recorded.'**
  String get reasonForecastOverdue;

  /// No description provided for @reasonForecastGreen.
  ///
  /// In en, this message translates to:
  /// **'Forecast. Only valid if the next period comes as expected.'**
  String get reasonForecastGreen;

  /// No description provided for @enterFirst.
  ///
  /// In en, this message translates to:
  /// **'Enter the first day of the last period.'**
  String get enterFirst;

  /// No description provided for @cycleDay.
  ///
  /// In en, this message translates to:
  /// **'Cycle day'**
  String get cycleDay;

  /// No description provided for @cycleDayPhase.
  ///
  /// In en, this message translates to:
  /// **'Cycle day {n} · {phase}'**
  String cycleDayPhase(int n, String phase);

  /// No description provided for @nextPeriod.
  ///
  /// In en, this message translates to:
  /// **'Next period'**
  String get nextPeriod;

  /// No description provided for @ovulationMeasured.
  ///
  /// In en, this message translates to:
  /// **'Ovulation (measured)'**
  String get ovulationMeasured;

  /// No description provided for @ovulationEstimated.
  ///
  /// In en, this message translates to:
  /// **'Ovulation (estimated)'**
  String get ovulationEstimated;

  /// No description provided for @around.
  ///
  /// In en, this message translates to:
  /// **'around {date}'**
  String around(String date);

  /// No description provided for @periodLate.
  ///
  /// In en, this message translates to:
  /// **'{n, plural, =1{expected since yesterday} other{expected for {n} days}}'**
  String periodLate(int n);

  /// No description provided for @periodToday.
  ///
  /// In en, this message translates to:
  /// **'expected today'**
  String get periodToday;

  /// No description provided for @periodIn.
  ///
  /// In en, this message translates to:
  /// **'{n, plural, =1{tomorrow} other{in {n} days}}, around {date}'**
  String periodIn(int n, String date);

  /// No description provided for @todayDate.
  ///
  /// In en, this message translates to:
  /// **'Today, {date}'**
  String todayDate(String date);

  /// No description provided for @logToday.
  ///
  /// In en, this message translates to:
  /// **'Log today'**
  String get logToday;

  /// No description provided for @periodStarted.
  ///
  /// In en, this message translates to:
  /// **'Period has started'**
  String get periodStarted;

  /// No description provided for @periodEnded.
  ///
  /// In en, this message translates to:
  /// **'Period is over'**
  String get periodEnded;

  /// No description provided for @firstBleedingDay.
  ///
  /// In en, this message translates to:
  /// **'First day of bleeding'**
  String get firstBleedingDay;

  /// No description provided for @lastBleedingDay.
  ///
  /// In en, this message translates to:
  /// **'Last day of bleeding'**
  String get lastBleedingDay;

  /// No description provided for @hintSpecial.
  ///
  /// In en, this message translates to:
  /// **'Special situation is on: there are no green days. Change it under “More”.'**
  String get hintSpecial;

  /// No description provided for @hintStrict.
  ///
  /// In en, this message translates to:
  /// **'Strict mode: green days need a basal thermometer. Measure every morning before getting up and log it here.'**
  String get hintStrict;

  /// No description provided for @hintTooFew.
  ///
  /// In en, this message translates to:
  /// **'Learning: {n} of {total} cycles. Until then there are green days only with a confirmed temperature rise. Tip: add earlier period starts in the calendar.'**
  String hintTooFew(int n, int total);

  /// No description provided for @hintLearning.
  ///
  /// In en, this message translates to:
  /// **'Learning: {n} of {total} cycles. Until then more days are red to be safe.'**
  String hintLearning(int n, int total);

  /// No description provided for @hintLongHigh.
  ///
  /// In en, this message translates to:
  /// **'The temperature has been high for 18 days or more. A pregnancy test makes sense.'**
  String get hintLongHigh;

  /// No description provided for @hintSpread.
  ///
  /// In en, this message translates to:
  /// **'The cycles vary by {n} days. That is a lot for the calendar alone. Measuring temperature is clearly better here.'**
  String hintSpread(int n);

  /// No description provided for @hintOutside.
  ///
  /// In en, this message translates to:
  /// **'A recorded cycle is shorter than {min} or longer than {max} days. Is a period missing? Then add it in the calendar.'**
  String hintOutside(int min, int max);

  /// No description provided for @prevMonth.
  ///
  /// In en, this message translates to:
  /// **'Previous month'**
  String get prevMonth;

  /// No description provided for @nextMonth.
  ///
  /// In en, this message translates to:
  /// **'Next month'**
  String get nextMonth;

  /// No description provided for @period.
  ///
  /// In en, this message translates to:
  /// **'Period'**
  String get period;

  /// No description provided for @periodExpected.
  ///
  /// In en, this message translates to:
  /// **'Period expected'**
  String get periodExpected;

  /// No description provided for @legendGreen.
  ///
  /// In en, this message translates to:
  /// **'probably infertile'**
  String get legendGreen;

  /// No description provided for @legendRed.
  ///
  /// In en, this message translates to:
  /// **'possibly fertile'**
  String get legendRed;

  /// No description provided for @legendForecast.
  ///
  /// In en, this message translates to:
  /// **'faded = forecast'**
  String get legendForecast;

  /// No description provided for @legendNone.
  ///
  /// In en, this message translates to:
  /// **'no statement'**
  String get legendNone;

  /// No description provided for @legendMeasured.
  ///
  /// In en, this message translates to:
  /// **'ovulation confirmed'**
  String get legendMeasured;

  /// No description provided for @sex.
  ///
  /// In en, this message translates to:
  /// **'Sex'**
  String get sex;

  /// No description provided for @reallyNewTitle.
  ///
  /// In en, this message translates to:
  /// **'Really a new period?'**
  String get reallyNewTitle;

  /// No description provided for @reallyNewText.
  ///
  /// In en, this message translates to:
  /// **'{n, plural, =1{The nearest recorded start is only 1 day away.} other{The nearest recorded start is only {n} days away.}} This is more likely bleeding between periods, for example around ovulation, right in the fertile time. Better log spotting only as bleeding on that day.'**
  String reallyNewText(int n);

  /// No description provided for @enterAnyway.
  ///
  /// In en, this message translates to:
  /// **'Enter anyway'**
  String get enterAnyway;

  /// No description provided for @forecastTitle.
  ///
  /// In en, this message translates to:
  /// **'{title} (forecast)'**
  String forecastTitle(String title);

  /// No description provided for @periodStarts.
  ///
  /// In en, this message translates to:
  /// **'Period starts'**
  String get periodStarts;

  /// No description provided for @deletePeriodTitle.
  ///
  /// In en, this message translates to:
  /// **'Delete period?'**
  String get deletePeriodTitle;

  /// No description provided for @deletePeriodText.
  ///
  /// In en, this message translates to:
  /// **'The entry of {date} will be removed.'**
  String deletePeriodText(String date);

  /// No description provided for @temperature.
  ///
  /// In en, this message translates to:
  /// **'Basal temperature'**
  String get temperature;

  /// No description provided for @temperatureSub.
  ///
  /// In en, this message translates to:
  /// **'In the morning before getting up, improves the result the most'**
  String get temperatureSub;

  /// No description provided for @temperatureHint.
  ///
  /// In en, this message translates to:
  /// **'e.g. {value}'**
  String temperatureHint(String value);

  /// No description provided for @temperatureInvalid.
  ///
  /// In en, this message translates to:
  /// **'Value between 34 and 42 °C'**
  String get temperatureInvalid;

  /// No description provided for @disturbed.
  ///
  /// In en, this message translates to:
  /// **'Reading disturbed'**
  String get disturbed;

  /// No description provided for @disturbedSub.
  ///
  /// In en, this message translates to:
  /// **'Ill, alcohol, short or bad sleep, different time'**
  String get disturbedSub;

  /// No description provided for @mucus.
  ///
  /// In en, this message translates to:
  /// **'Cervical mucus'**
  String get mucus;

  /// No description provided for @mucusSub.
  ///
  /// In en, this message translates to:
  /// **'Clear and stretchy means ovulation is near'**
  String get mucusSub;

  /// No description provided for @mucusUnknown.
  ///
  /// In en, this message translates to:
  /// **'Not observed'**
  String get mucusUnknown;

  /// No description provided for @mucusDry.
  ///
  /// In en, this message translates to:
  /// **'Dry / nothing'**
  String get mucusDry;

  /// No description provided for @mucusCreamy.
  ///
  /// In en, this message translates to:
  /// **'Moist / creamy'**
  String get mucusCreamy;

  /// No description provided for @mucusEggwhite.
  ///
  /// In en, this message translates to:
  /// **'Clear / stretchy / watery'**
  String get mucusEggwhite;

  /// No description provided for @lh.
  ///
  /// In en, this message translates to:
  /// **'Ovulation test (LH)'**
  String get lh;

  /// No description provided for @lhSub.
  ///
  /// In en, this message translates to:
  /// **'Urine test strip'**
  String get lhSub;

  /// No description provided for @lhNone.
  ///
  /// In en, this message translates to:
  /// **'No test'**
  String get lhNone;

  /// No description provided for @lhNegative.
  ///
  /// In en, this message translates to:
  /// **'Negative'**
  String get lhNegative;

  /// No description provided for @lhPositive.
  ///
  /// In en, this message translates to:
  /// **'Positive'**
  String get lhPositive;

  /// No description provided for @bleeding.
  ///
  /// In en, this message translates to:
  /// **'Bleeding'**
  String get bleeding;

  /// No description provided for @bleedingNone.
  ///
  /// In en, this message translates to:
  /// **'None'**
  String get bleedingNone;

  /// No description provided for @bleedingSpotting.
  ///
  /// In en, this message translates to:
  /// **'Spotting'**
  String get bleedingSpotting;

  /// No description provided for @bleedingLight.
  ///
  /// In en, this message translates to:
  /// **'Light'**
  String get bleedingLight;

  /// No description provided for @bleedingMedium.
  ///
  /// In en, this message translates to:
  /// **'Medium'**
  String get bleedingMedium;

  /// No description provided for @bleedingHeavy.
  ///
  /// In en, this message translates to:
  /// **'Heavy'**
  String get bleedingHeavy;

  /// No description provided for @pain.
  ///
  /// In en, this message translates to:
  /// **'Pain'**
  String get pain;

  /// No description provided for @painNone.
  ///
  /// In en, this message translates to:
  /// **'None'**
  String get painNone;

  /// No description provided for @painLight.
  ///
  /// In en, this message translates to:
  /// **'Mild'**
  String get painLight;

  /// No description provided for @painMedium.
  ///
  /// In en, this message translates to:
  /// **'Medium'**
  String get painMedium;

  /// No description provided for @painStrong.
  ///
  /// In en, this message translates to:
  /// **'Strong'**
  String get painStrong;

  /// No description provided for @sexNone.
  ///
  /// In en, this message translates to:
  /// **'None'**
  String get sexNone;

  /// No description provided for @sexProtected.
  ///
  /// In en, this message translates to:
  /// **'Protected'**
  String get sexProtected;

  /// No description provided for @sexUnprotected.
  ///
  /// In en, this message translates to:
  /// **'Unprotected'**
  String get sexUnprotected;

  /// No description provided for @morningAfter.
  ///
  /// In en, this message translates to:
  /// **'No safe protection on a red day ({day}): the morning-after pill is possible until {three} or {until}, depending on the active ingredient. The sooner, the better, it only works before ovulation. A pharmacy can advise. Tell them if you are breastfeeding.'**
  String morningAfter(String day, String three, String until);

  /// No description provided for @note.
  ///
  /// In en, this message translates to:
  /// **'Note'**
  String get note;

  /// No description provided for @evaluation.
  ///
  /// In en, this message translates to:
  /// **'Evaluation'**
  String get evaluation;

  /// No description provided for @typical.
  ///
  /// In en, this message translates to:
  /// **'Typical'**
  String get typical;

  /// No description provided for @shortest.
  ///
  /// In en, this message translates to:
  /// **'Shortest'**
  String get shortest;

  /// No description provided for @longest.
  ///
  /// In en, this message translates to:
  /// **'Longest'**
  String get longest;

  /// No description provided for @learned.
  ///
  /// In en, this message translates to:
  /// **'Learning complete. Based on the last {n} cycles (at most 12).'**
  String learned(int n);

  /// No description provided for @learning.
  ///
  /// In en, this message translates to:
  /// **'Learning: {n} of {total} cycles.'**
  String learning(int n, int total);

  /// No description provided for @calendarRed.
  ///
  /// In en, this message translates to:
  /// **'Red by calendar: cycle day {from} to {to}.'**
  String calendarRed(int from, int to);

  /// No description provided for @strictActive.
  ///
  /// In en, this message translates to:
  /// **'Strict mode: green only by temperature.'**
  String get strictActive;

  /// No description provided for @chartTitle.
  ///
  /// In en, this message translates to:
  /// **'Temperature in this cycle'**
  String get chartTitle;

  /// No description provided for @chartEmpty.
  ///
  /// In en, this message translates to:
  /// **'No curve yet. Measure every morning with a basal thermometer (two decimals) and log it.'**
  String get chartEmpty;

  /// No description provided for @riseConfirmed.
  ///
  /// In en, this message translates to:
  /// **'Rise confirmed on cycle day {n}.'**
  String riseConfirmed(int n);

  /// No description provided for @riseMissing.
  ///
  /// In en, this message translates to:
  /// **'No confirmed rise yet.'**
  String get riseMissing;

  /// No description provided for @history.
  ///
  /// In en, this message translates to:
  /// **'History'**
  String get history;

  /// No description provided for @historyEmpty.
  ///
  /// In en, this message translates to:
  /// **'No period recorded yet.'**
  String get historyEmpty;

  /// No description provided for @since.
  ///
  /// In en, this message translates to:
  /// **'from {date}'**
  String since(String date);

  /// No description provided for @running.
  ///
  /// In en, this message translates to:
  /// **'running, day {n}'**
  String running(int n);

  /// No description provided for @rowBleeding.
  ///
  /// In en, this message translates to:
  /// **'{n, plural, =1{bleeding 1 day} other{bleeding {n} days}}'**
  String rowBleeding(int n);

  /// No description provided for @rowOvulation.
  ///
  /// In en, this message translates to:
  /// **'ovulation measured around day {n}'**
  String rowOvulation(int n);

  /// No description provided for @rowOdd.
  ///
  /// In en, this message translates to:
  /// **'unusual length, is an entry missing?'**
  String get rowOdd;

  /// No description provided for @fact1Title.
  ///
  /// In en, this message translates to:
  /// **'More days are red than you might think'**
  String get fact1Title;

  /// No description provided for @fact1Text.
  ///
  /// In en, this message translates to:
  /// **'About 6 days per cycle are fertile: sperm survive up to 5 days, the egg about half a day to a day. Nobody knows the exact day in advance, so there has to be a margin before and after it.'**
  String get fact1Text;

  /// No description provided for @fact2Title.
  ///
  /// In en, this message translates to:
  /// **'The calendar is a weak method'**
  String get fact2Title;

  /// No description provided for @fact2Text.
  ///
  /// In en, this message translates to:
  /// **'Pregnant in the first year of typical use, out of 100 women: about 85 without contraception, 13 with a comparable calendar method (Standard Days), 7 with the pill, under 1 with an IUD. Even with perfect use the calendar method is at about 5.'**
  String get fact2Text;

  /// No description provided for @fact3Title.
  ///
  /// In en, this message translates to:
  /// **'Temperature makes the difference'**
  String get fact3Title;

  /// No description provided for @fact3Text.
  ///
  /// In en, this message translates to:
  /// **'With daily basal temperature and cervical mucus, learned by fixed rules (Sensiplan), it is under 2 of 100 in typical use. This app is not Sensiplan and nobody has studied how safe it is. Without temperature the app gives green days by the calendar after 6 cycles. Once you measure, the temperature decides about green after ovulation. For the most safety turn on strict mode under “More”: then only the temperature counts.'**
  String get fact3Text;

  /// No description provided for @fact4Title.
  ///
  /// In en, this message translates to:
  /// **'When the rules do not apply'**
  String get fact4Title;

  /// No description provided for @fact4Text.
  ///
  /// In en, this message translates to:
  /// **'After a birth or miscarriage and while breastfeeding, until cycles are regular again, after stopping the pill or a hormonal IUD, menopause, strongly varying cycles, some medicines and illnesses. If breastfeeding becomes clearly more or less, ovulation can shift.'**
  String get fact4Text;

  /// No description provided for @fact5Title.
  ///
  /// In en, this message translates to:
  /// **'No warranty, no liability'**
  String get fact5Title;

  /// No description provided for @fact5Text.
  ///
  /// In en, this message translates to:
  /// **'Not an effective method of contraception, only better than nothing. This app is a hobby project, not a medical device, and no doctor, authority or study has checked it. It can be wrong. You use it at your own risk: there is no warranty and, as far as the law allows, no liability, also not for a pregnancy. It does not protect against infections. If you do not want to get pregnant, use a proven method and ask a doctor or pharmacist.'**
  String get fact5Text;

  /// No description provided for @language.
  ///
  /// In en, this message translates to:
  /// **'Language'**
  String get language;

  /// No description provided for @languageSystem.
  ///
  /// In en, this message translates to:
  /// **'As on the phone'**
  String get languageSystem;

  /// No description provided for @goodToKnow.
  ///
  /// In en, this message translates to:
  /// **'Good to know'**
  String get goodToKnow;

  /// No description provided for @strictTitle.
  ///
  /// In en, this message translates to:
  /// **'Strict mode'**
  String get strictTitle;

  /// No description provided for @strictSub.
  ///
  /// In en, this message translates to:
  /// **'Green only after a confirmed temperature rise, never by the calendar alone.'**
  String get strictSub;

  /// No description provided for @strictOffTitle.
  ///
  /// In en, this message translates to:
  /// **'Turn off strict mode?'**
  String get strictOffTitle;

  /// No description provided for @strictOffText.
  ///
  /// In en, this message translates to:
  /// **'Days will then also turn green by the calendar alone. That is clearly less safe: with comparable calendar methods about 13 of 100 women get pregnant per year.'**
  String get strictOffText;

  /// No description provided for @turnOff.
  ///
  /// In en, this message translates to:
  /// **'Turn off'**
  String get turnOff;

  /// No description provided for @specialTitle.
  ///
  /// In en, this message translates to:
  /// **'Special situation'**
  String get specialTitle;

  /// No description provided for @specialSub.
  ///
  /// In en, this message translates to:
  /// **'Breastfeeding or after a birth as long as cycles are not regular yet, hormonal contraception now or recently stopped, menopause. Everything stays red until you turn this off.'**
  String get specialSub;

  /// No description provided for @twoPhones.
  ///
  /// In en, this message translates to:
  /// **'Several phones'**
  String get twoPhones;

  /// No description provided for @twoPhonesText.
  ///
  /// In en, this message translates to:
  /// **'Entries from all phones are merged. If the same thing was changed on more than one, the newest change wins.'**
  String get twoPhonesText;

  /// No description provided for @homeSync.
  ///
  /// In en, this message translates to:
  /// **'Automatic sync'**
  String get homeSync;

  /// No description provided for @showQr.
  ///
  /// In en, this message translates to:
  /// **'Show data as QR code'**
  String get showQr;

  /// No description provided for @scanQr.
  ///
  /// In en, this message translates to:
  /// **'Scan QR code'**
  String get scanQr;

  /// No description provided for @backup.
  ///
  /// In en, this message translates to:
  /// **'Backup'**
  String get backup;

  /// No description provided for @backupText.
  ///
  /// In en, this message translates to:
  /// **'The file and the text contain all entries, unencrypted. Keep them private.'**
  String get backupText;

  /// No description provided for @shareData.
  ///
  /// In en, this message translates to:
  /// **'Share as text'**
  String get shareData;

  /// No description provided for @shareSubject.
  ///
  /// In en, this message translates to:
  /// **'Cycle Tracker data'**
  String get shareSubject;

  /// No description provided for @pasteData.
  ///
  /// In en, this message translates to:
  /// **'Paste text'**
  String get pasteData;

  /// No description provided for @fromClipboard.
  ///
  /// In en, this message translates to:
  /// **'From clipboard'**
  String get fromClipboard;

  /// No description provided for @merge.
  ///
  /// In en, this message translates to:
  /// **'Merge'**
  String get merge;

  /// No description provided for @replace.
  ///
  /// In en, this message translates to:
  /// **'Replace'**
  String get replace;

  /// No description provided for @replaceTitle.
  ///
  /// In en, this message translates to:
  /// **'Replace all data?'**
  String get replaceTitle;

  /// No description provided for @replaceText.
  ///
  /// In en, this message translates to:
  /// **'All entries will become as they are in the backup. This also applies to all connected phones.'**
  String get replaceText;

  /// No description provided for @dataTaken.
  ///
  /// In en, this message translates to:
  /// **'Data taken over.'**
  String get dataTaken;

  /// No description provided for @dataSame.
  ///
  /// In en, this message translates to:
  /// **'Everything was already up to date.'**
  String get dataSame;

  /// No description provided for @dataInvalid.
  ///
  /// In en, this message translates to:
  /// **'This is not Cycle Tracker data.'**
  String get dataInvalid;

  /// No description provided for @deleteAll.
  ///
  /// In en, this message translates to:
  /// **'Delete all data'**
  String get deleteAll;

  /// No description provided for @deleteAllTitle.
  ///
  /// In en, this message translates to:
  /// **'Delete all data?'**
  String get deleteAllTitle;

  /// No description provided for @deleteAllText.
  ///
  /// In en, this message translates to:
  /// **'All entries on this phone are deleted for good and the connection to the home server is removed. The other phones and the server keep their data.'**
  String get deleteAllText;

  /// No description provided for @qrHint.
  ///
  /// In en, this message translates to:
  /// **'On the other phone: More > Several phones > Scan QR code. Hold it over this code until everything is transferred. Then swap roles so both phones have everything.'**
  String get qrHint;

  /// No description provided for @qrPart.
  ///
  /// In en, this message translates to:
  /// **'Code {i} of {n}'**
  String qrPart(int i, int n);

  /// No description provided for @scanHint.
  ///
  /// In en, this message translates to:
  /// **'Point the camera at the code on the other phone.'**
  String get scanHint;

  /// No description provided for @scanProgress.
  ///
  /// In en, this message translates to:
  /// **'{done} of {n} parts'**
  String scanProgress(int done, int n);

  /// No description provided for @scanFailed.
  ///
  /// In en, this message translates to:
  /// **'That did not work. Please scan again.'**
  String get scanFailed;

  /// No description provided for @cameraFailed.
  ///
  /// In en, this message translates to:
  /// **'No access to the camera. Allow it for Cycle Tracker in the phone settings.'**
  String get cameraFailed;

  /// No description provided for @connected.
  ///
  /// In en, this message translates to:
  /// **'Connected to the home server.'**
  String get connected;

  /// No description provided for @syncIntro.
  ///
  /// In en, this message translates to:
  /// **'All phones stay the same automatically while the app is open: at home over Wi-Fi and, if you enter an address for it, on the go as well. This needs the small server program from the “server” folder on GitHub, running on a computer at home. Everything is encrypted, neither the server nor anyone on the way can read it.'**
  String get syncIntro;

  /// No description provided for @syncScan.
  ///
  /// In en, this message translates to:
  /// **'Scan connection code of the other phone'**
  String get syncScan;

  /// No description provided for @syncOrEnter.
  ///
  /// In en, this message translates to:
  /// **'Or enter it for the first phone:'**
  String get syncOrEnter;

  /// No description provided for @syncAddress.
  ///
  /// In en, this message translates to:
  /// **'Server address'**
  String get syncAddress;

  /// No description provided for @syncAddressInvalid.
  ///
  /// In en, this message translates to:
  /// **'This is not a valid address'**
  String get syncAddressInvalid;

  /// No description provided for @syncPassphrase.
  ///
  /// In en, this message translates to:
  /// **'Passphrase'**
  String get syncPassphrase;

  /// No description provided for @syncPassphraseShort.
  ///
  /// In en, this message translates to:
  /// **'At least 8 characters'**
  String get syncPassphraseShort;

  /// No description provided for @syncConnect.
  ///
  /// In en, this message translates to:
  /// **'Connect'**
  String get syncConnect;

  /// No description provided for @syncNow.
  ///
  /// In en, this message translates to:
  /// **'Sync now'**
  String get syncNow;

  /// No description provided for @syncShowCode.
  ///
  /// In en, this message translates to:
  /// **'Connect another phone'**
  String get syncShowCode;

  /// No description provided for @syncCodeHint.
  ///
  /// In en, this message translates to:
  /// **'On the other phone: More > Several phones > Scan QR code. The code contains the key to all data, do not send it to anyone.'**
  String get syncCodeHint;

  /// No description provided for @syncDisconnect.
  ///
  /// In en, this message translates to:
  /// **'Disconnect'**
  String get syncDisconnect;

  /// No description provided for @syncDisconnectText.
  ///
  /// In en, this message translates to:
  /// **'This phone then keeps its data but no longer syncs.'**
  String get syncDisconnectText;

  /// No description provided for @syncRunning.
  ///
  /// In en, this message translates to:
  /// **'Syncing …'**
  String get syncRunning;

  /// No description provided for @syncOk.
  ///
  /// In en, this message translates to:
  /// **'Synced at {time}'**
  String syncOk(String time);

  /// No description provided for @syncPublic.
  ///
  /// In en, this message translates to:
  /// **'Address for on the go'**
  String get syncPublic;

  /// No description provided for @syncPublicOptional.
  ///
  /// In en, this message translates to:
  /// **'Address for on the go (optional)'**
  String get syncPublicOptional;

  /// No description provided for @syncPublicNone.
  ///
  /// In en, this message translates to:
  /// **'Not set up, it only syncs at home'**
  String get syncPublicNone;

  /// No description provided for @syncPublicText.
  ///
  /// In en, this message translates to:
  /// **'A tunnel, such as Cloudflare\'s, leads from this address to your server at home. At home the app still connects directly. Leave it empty to sync only at home.'**
  String get syncPublicText;

  /// No description provided for @syncRefused.
  ///
  /// In en, this message translates to:
  /// **'The address for on the go does not know this phone. Check the address and the passphrase.'**
  String get syncRefused;

  /// No description provided for @syncNoWay.
  ///
  /// In en, this message translates to:
  /// **'Server not reachable, neither at home nor on the go'**
  String get syncNoWay;

  /// No description provided for @syncOkAway.
  ///
  /// In en, this message translates to:
  /// **'Synced at {time}, on the go'**
  String syncOkAway(String time);

  /// No description provided for @syncNever.
  ///
  /// In en, this message translates to:
  /// **'Not synced yet'**
  String get syncNever;

  /// No description provided for @syncUnreachable.
  ///
  /// In en, this message translates to:
  /// **'Home server not reachable'**
  String get syncUnreachable;

  /// No description provided for @syncWrongPassphrase.
  ///
  /// In en, this message translates to:
  /// **'The server rejects the passphrase'**
  String get syncWrongPassphrase;

  /// No description provided for @syncUnreadable.
  ///
  /// In en, this message translates to:
  /// **'The data on the server cannot be read'**
  String get syncUnreadable;

  /// No description provided for @syncProtocol.
  ///
  /// In en, this message translates to:
  /// **'There is no Cycle Tracker server at this address'**
  String get syncProtocol;

  /// No description provided for @syncConflict.
  ///
  /// In en, this message translates to:
  /// **'Another phone is syncing right now, trying again'**
  String get syncConflict;

  /// No description provided for @introWeak.
  ///
  /// In en, this message translates to:
  /// **'Not an effective method of contraception, only better than nothing.'**
  String get introWeak;

  /// No description provided for @introText.
  ///
  /// In en, this message translates to:
  /// **'Green means: probably infertile according to the rules. Red means: pregnancy is possible.'**
  String get introText;

  /// No description provided for @introCheck.
  ///
  /// In en, this message translates to:
  /// **'I have read this. I understand that this is a weak method, only better than nothing, and that a green day can be wrong.'**
  String get introCheck;

  /// No description provided for @pastPeriods.
  ///
  /// In en, this message translates to:
  /// **'Past periods'**
  String get pastPeriods;

  /// No description provided for @pastPeriodsText.
  ///
  /// In en, this message translates to:
  /// **'Enter the first day of bleeding of the last periods, as many as you know for sure. The more, the better the forecast. Please do not guess: wrong data is worse than none.'**
  String get pastPeriodsText;

  /// No description provided for @fromOtherPhone.
  ///
  /// In en, this message translates to:
  /// **'Take over from the other phone'**
  String get fromOtherPhone;

  /// No description provided for @remove.
  ///
  /// In en, this message translates to:
  /// **'Remove'**
  String get remove;

  /// No description provided for @firstDayOfPeriod.
  ///
  /// In en, this message translates to:
  /// **'First day of a period'**
  String get firstDayOfPeriod;

  /// No description provided for @addLastPeriod.
  ///
  /// In en, this message translates to:
  /// **'Add last period'**
  String get addLastPeriod;

  /// No description provided for @addEarlierPeriod.
  ///
  /// In en, this message translates to:
  /// **'Add earlier period'**
  String get addEarlierPeriod;

  /// No description provided for @enterLater.
  ///
  /// In en, this message translates to:
  /// **'Enter later'**
  String get enterLater;

  /// No description provided for @letsGo.
  ///
  /// In en, this message translates to:
  /// **'Let’s go'**
  String get letsGo;

  /// No description provided for @ovulationPain.
  ///
  /// In en, this message translates to:
  /// **'Ovulation pain'**
  String get ovulationPain;

  /// No description provided for @ovulationPainSub.
  ///
  /// In en, this message translates to:
  /// **'Pulling in the lower abdomen around ovulation, often on one side. Only makes days red, never green'**
  String get ovulationPainSub;

  /// No description provided for @rowOvulationPain.
  ///
  /// In en, this message translates to:
  /// **'ovulation pain: day {days}'**
  String rowOvulationPain(String days);

  /// No description provided for @legendFertile.
  ///
  /// In en, this message translates to:
  /// **'most fertile (estimate)'**
  String get legendFertile;

  /// No description provided for @unusualCycle.
  ///
  /// In en, this message translates to:
  /// **'Unusual cycle'**
  String get unusualCycle;

  /// No description provided for @unusualTitle.
  ///
  /// In en, this message translates to:
  /// **'Mark this cycle as unusual?'**
  String get unusualTitle;

  /// No description provided for @unusualText.
  ///
  /// In en, this message translates to:
  /// **'For illness, a lot of stress, a long journey or when breastfeeding becomes clearly more or less. Ovulation can shift then. In this cycle green is only possible after a confirmed temperature rise.'**
  String get unusualText;

  /// No description provided for @unusualMark.
  ///
  /// In en, this message translates to:
  /// **'Mark'**
  String get unusualMark;

  /// No description provided for @reasonUnusual.
  ///
  /// In en, this message translates to:
  /// **'This cycle is marked as unusual. Green only after a confirmed temperature rise.'**
  String get reasonUnusual;

  /// No description provided for @hintUnusual.
  ///
  /// In en, this message translates to:
  /// **'This cycle is marked as unusual, so the calendar gives no green days. You can undo it by tapping any day of this cycle in the calendar.'**
  String get hintUnusual;

  /// No description provided for @rowUnusual.
  ///
  /// In en, this message translates to:
  /// **'marked as unusual'**
  String get rowUnusual;

  /// No description provided for @setCalculation.
  ///
  /// In en, this message translates to:
  /// **'Calculation'**
  String get setCalculation;

  /// No description provided for @setSafety.
  ///
  /// In en, this message translates to:
  /// **'Security'**
  String get setSafety;

  /// No description provided for @setLook.
  ///
  /// In en, this message translates to:
  /// **'Appearance and language'**
  String get setLook;

  /// No description provided for @setAbout.
  ///
  /// In en, this message translates to:
  /// **'About the app'**
  String get setAbout;

  /// No description provided for @appVersion.
  ///
  /// In en, this message translates to:
  /// **'Version {version}'**
  String appVersion(String version);

  /// No description provided for @thisPhone.
  ///
  /// In en, this message translates to:
  /// **'This phone only'**
  String get thisPhone;

  /// No description provided for @reminders.
  ///
  /// In en, this message translates to:
  /// **'Reminders'**
  String get reminders;

  /// No description provided for @remindPeriod.
  ///
  /// In en, this message translates to:
  /// **'Period reminder'**
  String get remindPeriod;

  /// No description provided for @remindPeriodSub.
  ///
  /// In en, this message translates to:
  /// **'At 7 pm on the expected day, then 2 and 5 days later if nothing is logged'**
  String get remindPeriodSub;

  /// No description provided for @remindTemperature.
  ///
  /// In en, this message translates to:
  /// **'Temperature reminder'**
  String get remindTemperature;

  /// No description provided for @remindTemperatureSub.
  ///
  /// In en, this message translates to:
  /// **'Every morning at a time you choose'**
  String get remindTemperatureSub;

  /// No description provided for @remindAt.
  ///
  /// In en, this message translates to:
  /// **'Every day at {time}'**
  String remindAt(String time);

  /// No description provided for @remindDenied.
  ///
  /// In en, this message translates to:
  /// **'Notifications are not allowed. Turn them on for Cycle Tracker in the phone settings.'**
  String get remindDenied;

  /// No description provided for @notifyPeriod.
  ///
  /// In en, this message translates to:
  /// **'Is there something to log?'**
  String get notifyPeriod;

  /// No description provided for @notifyTemperature.
  ///
  /// In en, this message translates to:
  /// **'Good morning! Please log today’s value.'**
  String get notifyTemperature;

  /// No description provided for @lockTitle.
  ///
  /// In en, this message translates to:
  /// **'App lock'**
  String get lockTitle;

  /// No description provided for @lockSub.
  ///
  /// In en, this message translates to:
  /// **'Open only with your own PIN'**
  String get lockSub;

  /// No description provided for @lockReason.
  ///
  /// In en, this message translates to:
  /// **'Unlock Cycle Tracker'**
  String get lockReason;

  /// No description provided for @fingerprint.
  ///
  /// In en, this message translates to:
  /// **'fingerprint'**
  String get fingerprint;

  /// No description provided for @unlockWith.
  ///
  /// In en, this message translates to:
  /// **'Unlock with {method}'**
  String unlockWith(String method);

  /// No description provided for @unlockWithSub.
  ///
  /// In en, this message translates to:
  /// **'The PIN always works as well'**
  String get unlockWithSub;

  /// No description provided for @usePin.
  ///
  /// In en, this message translates to:
  /// **'Use PIN'**
  String get usePin;

  /// No description provided for @pinEnter.
  ///
  /// In en, this message translates to:
  /// **'Enter PIN'**
  String get pinEnter;

  /// No description provided for @pinNew.
  ///
  /// In en, this message translates to:
  /// **'Choose a PIN'**
  String get pinNew;

  /// No description provided for @pinDone.
  ///
  /// In en, this message translates to:
  /// **'Done'**
  String get pinDone;

  /// No description provided for @pinChange.
  ///
  /// In en, this message translates to:
  /// **'Change PIN'**
  String get pinChange;

  /// No description provided for @pinChangeSub.
  ///
  /// In en, this message translates to:
  /// **'4 or 6 digits'**
  String get pinChangeSub;

  /// No description provided for @pinChanged.
  ///
  /// In en, this message translates to:
  /// **'The new PIN is set'**
  String get pinChanged;

  /// No description provided for @pinRepeat.
  ///
  /// In en, this message translates to:
  /// **'Enter the PIN again'**
  String get pinRepeat;

  /// No description provided for @pinMismatch.
  ///
  /// In en, this message translates to:
  /// **'The two PINs were different. Please start again.'**
  String get pinMismatch;

  /// No description provided for @pinWrong.
  ///
  /// In en, this message translates to:
  /// **'Wrong PIN'**
  String get pinWrong;

  /// No description provided for @pinWait.
  ///
  /// In en, this message translates to:
  /// **'Too many attempts. Try again from {time}.'**
  String pinWait(String time);

  /// No description provided for @pinForgot.
  ///
  /// In en, this message translates to:
  /// **'Remember it well. If you forget the PIN and biometrics do not work either, the app has to be reinstalled. The data then comes back only from another phone or the home server.'**
  String get pinForgot;

  /// No description provided for @saveFile.
  ///
  /// In en, this message translates to:
  /// **'Save as file'**
  String get saveFile;

  /// No description provided for @openFile.
  ///
  /// In en, this message translates to:
  /// **'Import file'**
  String get openFile;

  /// No description provided for @fileSaved.
  ///
  /// In en, this message translates to:
  /// **'File saved.'**
  String get fileSaved;

  /// No description provided for @fileNotSaved.
  ///
  /// In en, this message translates to:
  /// **'The file could not be saved. Please choose another place.'**
  String get fileNotSaved;

  /// No description provided for @fileContent.
  ///
  /// In en, this message translates to:
  /// **'Periods: {periods}\nDays with entries: {days}'**
  String fileContent(int periods, int days);

  /// No description provided for @syncDone.
  ///
  /// In en, this message translates to:
  /// **'Synced.'**
  String get syncDone;

  /// No description provided for @syncAway.
  ///
  /// In en, this message translates to:
  /// **'Not synced: home server not reachable. Away from home you need an address for on the go, see Automatic sync.'**
  String get syncAway;

  /// No description provided for @wholePeriod.
  ///
  /// In en, this message translates to:
  /// **'For the whole period'**
  String get wholePeriod;

  /// No description provided for @wholePeriodSub.
  ///
  /// In en, this message translates to:
  /// **'Applies to bleeding and pain. Turn off if only this day was different.'**
  String get wholePeriodSub;

  /// No description provided for @usualTitle.
  ///
  /// In en, this message translates to:
  /// **'Usual cycle length'**
  String get usualTitle;

  /// No description provided for @usualUnknown.
  ///
  /// In en, this message translates to:
  /// **'Not entered, the estimate uses 28 days'**
  String get usualUnknown;

  /// No description provided for @usualValue.
  ///
  /// In en, this message translates to:
  /// **'{shortest} to {longest}, mostly {typical} days'**
  String usualValue(int shortest, int longest, int typical);

  /// No description provided for @usualText.
  ///
  /// In en, this message translates to:
  /// **'As you know it from before, in days from one first day to the next. It improves the estimate at the start. After 6 logged cycles only your own data is used for it. It never makes a day green.'**
  String get usualText;

  /// No description provided for @usualShortest.
  ///
  /// In en, this message translates to:
  /// **'Shortest'**
  String get usualShortest;

  /// No description provided for @usualMostly.
  ///
  /// In en, this message translates to:
  /// **'Mostly'**
  String get usualMostly;

  /// No description provided for @usualLongest.
  ///
  /// In en, this message translates to:
  /// **'Longest'**
  String get usualLongest;

  /// No description provided for @less.
  ///
  /// In en, this message translates to:
  /// **'{what}: one day less'**
  String less(String what);

  /// No description provided for @moreOf.
  ///
  /// In en, this message translates to:
  /// **'{what}: one day more'**
  String moreOf(String what);

  /// No description provided for @hintShort.
  ///
  /// In en, this message translates to:
  /// **'With short cycles ovulation can already come right after the period or during it. The calendar can hardly give green days then, only temperature can.'**
  String get hintShort;

  /// No description provided for @statistics.
  ///
  /// In en, this message translates to:
  /// **'Statistics'**
  String get statistics;

  /// No description provided for @lengthChart.
  ///
  /// In en, this message translates to:
  /// **'Length of the last cycles in days'**
  String get lengthChart;

  /// No description provided for @testTitle.
  ///
  /// In en, this message translates to:
  /// **'Pregnancy test'**
  String get testTitle;

  /// No description provided for @testText.
  ///
  /// In en, this message translates to:
  /// **'Last sex without safe protection in this cycle: {day}\nIf your period does not come, a test is reliable from {test}.'**
  String testText(String day, String test);

  /// No description provided for @regularYes.
  ///
  /// In en, this message translates to:
  /// **'Regular cycles'**
  String get regularYes;

  /// No description provided for @regularSomewhat.
  ///
  /// In en, this message translates to:
  /// **'Slightly varying cycles'**
  String get regularSomewhat;

  /// No description provided for @regularNo.
  ///
  /// In en, this message translates to:
  /// **'Strongly varying cycles'**
  String get regularNo;

  /// No description provided for @regularText.
  ///
  /// In en, this message translates to:
  /// **'{n, plural, =0{All cycles were the same length.} =1{Shortest and longest cycle differ by 1 day.} other{Shortest and longest cycle differ by {n} days.}} That makes about {year} periods a year.'**
  String regularText(int n, int year);

  /// No description provided for @predictionTitle.
  ///
  /// In en, this message translates to:
  /// **'Forecast of the next period'**
  String get predictionTitle;

  /// No description provided for @predictionText.
  ///
  /// In en, this message translates to:
  /// **'Off by {days} days on average so far.'**
  String predictionText(String days);

  /// No description provided for @bleedingAverage.
  ///
  /// In en, this message translates to:
  /// **'{days} days on average'**
  String bleedingAverage(String days);

  /// No description provided for @bleedingUsual.
  ///
  /// In en, this message translates to:
  /// **'Bleeding mostly: {strength}'**
  String bleedingUsual(String strength);

  /// No description provided for @painUsual.
  ///
  /// In en, this message translates to:
  /// **'Pain mostly: {strength}'**
  String painUsual(String strength);

  /// No description provided for @bleedingLong.
  ///
  /// In en, this message translates to:
  /// **'More than 8 days is long, better have it checked by a doctor.'**
  String get bleedingLong;

  /// No description provided for @ovulationSame.
  ///
  /// In en, this message translates to:
  /// **'Always on cycle day {day} ({count} measured cycles)'**
  String ovulationSame(int day, int count);

  /// No description provided for @ovulationRange.
  ///
  /// In en, this message translates to:
  /// **'Between cycle day {first} and {last} ({count} measured cycles)'**
  String ovulationRange(int first, int last, int count);

  /// No description provided for @lutealText.
  ///
  /// In en, this message translates to:
  /// **'From then to the next period: {days} days on average'**
  String lutealText(String days);

  /// No description provided for @painMatch.
  ///
  /// In en, this message translates to:
  /// **'In {close} of {count} measured cycles at most one day away from ovulation.'**
  String painMatch(int close, int count);

  /// No description provided for @laterTitle.
  ///
  /// In en, this message translates to:
  /// **'Still to come:'**
  String get laterTitle;

  /// No description provided for @laterRegular.
  ///
  /// In en, this message translates to:
  /// **'regularity (from 3 cycles)'**
  String get laterRegular;

  /// No description provided for @laterBleeding.
  ///
  /// In en, this message translates to:
  /// **'duration of bleeding (from 2 completed periods)'**
  String get laterBleeding;

  /// No description provided for @laterOvulation.
  ///
  /// In en, this message translates to:
  /// **'ovulation (from 2 cycles with temperature)'**
  String get laterOvulation;

  /// No description provided for @didYouKnow.
  ///
  /// In en, this message translates to:
  /// **'Did you know?'**
  String get didYouKnow;

  /// No description provided for @nextFact.
  ///
  /// In en, this message translates to:
  /// **'Another one'**
  String get nextFact;

  /// No description provided for @know1.
  ///
  /// In en, this message translates to:
  /// **'Only about one cycle in eight is exactly 28 days long.'**
  String get know1;

  /// No description provided for @know2.
  ///
  /// In en, this message translates to:
  /// **'When a cycle is longer or shorter, it is mostly the time before ovulation that changes. The time after it is steadier.'**
  String get know2;

  /// No description provided for @know3.
  ///
  /// In en, this message translates to:
  /// **'After ovulation the body temperature rises by about 0.2 to 0.5 °C. That is why measuring shows that ovulation is over.'**
  String get know3;

  /// No description provided for @know4.
  ///
  /// In en, this message translates to:
  /// **'After a birth ovulation can come before the first period. So pregnancy is possible without having had a period.'**
  String get know4;

  /// No description provided for @know5.
  ///
  /// In en, this message translates to:
  /// **'In short cycles the fertile days can begin during the period.'**
  String get know5;

  /// No description provided for @know6.
  ///
  /// In en, this message translates to:
  /// **'Withdrawal alone is not very safe: in everyday use about 20 in 100 couples become pregnant within a year.'**
  String get know6;

  /// No description provided for @bleedingLast.
  ///
  /// In en, this message translates to:
  /// **'Bleeding last time: {strength}'**
  String bleedingLast(String strength);

  /// No description provided for @painLast.
  ///
  /// In en, this message translates to:
  /// **'Pain last time: {strength}'**
  String painLast(String strength);

  /// No description provided for @funFacts.
  ///
  /// In en, this message translates to:
  /// **'Fun facts'**
  String get funFacts;

  /// No description provided for @funSexNone.
  ///
  /// In en, this message translates to:
  /// **'Nothing logged yet'**
  String get funSexNone;

  /// No description provided for @funSexMonth.
  ///
  /// In en, this message translates to:
  /// **'{n, plural, =0{Not yet this month} =1{On 1 day this month} other{On {n} days this month}}'**
  String funSexMonth(int n);

  /// No description provided for @funSexAverage.
  ///
  /// In en, this message translates to:
  /// **'On average on {n} days a month'**
  String funSexAverage(String n);

  /// No description provided for @funSexWeekday.
  ///
  /// In en, this message translates to:
  /// **'Most often on: {day}'**
  String funSexWeekday(String day);

  /// No description provided for @funPeriodDays.
  ///
  /// In en, this message translates to:
  /// **'{days} days of period in {n, plural, =1{1 cycle} other{{n} cycles}} logged'**
  String funPeriodDays(int days, int n);

  /// No description provided for @funPeriodWeekday.
  ///
  /// In en, this message translates to:
  /// **'It starts most often on: {day}'**
  String funPeriodWeekday(String day);

  /// No description provided for @read.
  ///
  /// In en, this message translates to:
  /// **'Got it'**
  String get read;

  /// No description provided for @sexWithdrawal.
  ///
  /// In en, this message translates to:
  /// **'Withdrawal'**
  String get sexWithdrawal;

  /// No description provided for @hintLate.
  ///
  /// In en, this message translates to:
  /// **'{n, plural, =1{Your period is 1 day late (estimated).} other{Your period is {n} days late (estimated).}} If it has already started, log it.'**
  String hintLate(int n);

  /// No description provided for @testFrom.
  ///
  /// In en, this message translates to:
  /// **'A pregnancy test is reliable from {day}.'**
  String testFrom(String day);

  /// No description provided for @testNow.
  ///
  /// In en, this message translates to:
  /// **'A pregnancy test is reliable now.'**
  String get testNow;

  /// No description provided for @testUnknown.
  ///
  /// In en, this message translates to:
  /// **'A pregnancy test is reliable from 3 weeks after the last sex without safe protection.'**
  String get testUnknown;

  /// No description provided for @phaseNow.
  ///
  /// In en, this message translates to:
  /// **'Now: {phase}'**
  String phaseNow(String phase);

  /// No description provided for @phaseEstimated.
  ///
  /// In en, this message translates to:
  /// **'Estimated by the calendar, not measured.'**
  String get phaseEstimated;

  /// No description provided for @infoMenstruation.
  ///
  /// In en, this message translates to:
  /// **'The lining of the uterus is shed, that is the bleeding. Oestrogen and progesterone are low, cramps and tiredness are common. New egg cells are already starting to mature.'**
  String get infoMenstruation;

  /// No description provided for @infoFollicular.
  ///
  /// In en, this message translates to:
  /// **'An egg cell is maturing and oestrogen rises. The lining of the uterus builds up again. Many people have more energy now.'**
  String get infoFollicular;

  /// No description provided for @infoFertile.
  ///
  /// In en, this message translates to:
  /// **'Ovulation is close. Cervical mucus often becomes clear and stretchy, and sperm can survive in it for up to 5 days. Pregnancy is most likely now.'**
  String get infoFertile;

  /// No description provided for @infoOvulation.
  ///
  /// In en, this message translates to:
  /// **'An egg cell leaves the ovary and can be fertilised for about 12 to 24 hours. Some feel a pulling pain in the lower abdomen.'**
  String get infoOvulation;

  /// No description provided for @infoLuteal.
  ///
  /// In en, this message translates to:
  /// **'After ovulation progesterone rises and prepares the uterus for a possible pregnancy. It also raises body temperature. Tiredness and tender breasts are possible.'**
  String get infoLuteal;

  /// No description provided for @infoLutealEnd.
  ///
  /// In en, this message translates to:
  /// **'The period is coming up. Without a pregnancy, progesterone and oestrogen fall, and that triggers the bleeding. Mood swings, cramps or cravings are common now.'**
  String get infoLutealEnd;

  /// No description provided for @reportButton.
  ///
  /// In en, this message translates to:
  /// **'PDF for the doctor'**
  String get reportButton;

  /// No description provided for @reportSub.
  ///
  /// In en, this message translates to:
  /// **'Cycles, bleeding, pain and ovulation on one page. Without sex and notes.'**
  String get reportSub;

  /// No description provided for @reportTitle.
  ///
  /// In en, this message translates to:
  /// **'Cycle overview'**
  String get reportTitle;

  /// No description provided for @reportDate.
  ///
  /// In en, this message translates to:
  /// **'As of {date}'**
  String reportDate(String date);

  /// No description provided for @reportName.
  ///
  /// In en, this message translates to:
  /// **'Name'**
  String get reportName;

  /// No description provided for @reportLength.
  ///
  /// In en, this message translates to:
  /// **'Cycle length'**
  String get reportLength;

  /// No description provided for @reportLengthValue.
  ///
  /// In en, this message translates to:
  /// **'typically {typical} days, {shortest} to {longest} ({count, plural, =1{1 cycle} other{{count} cycles}})'**
  String reportLengthValue(int typical, int shortest, int longest, int count);

  /// No description provided for @reportStart.
  ///
  /// In en, this message translates to:
  /// **'Start'**
  String get reportStart;

  /// No description provided for @reportCycle.
  ///
  /// In en, this message translates to:
  /// **'Cycle'**
  String get reportCycle;

  /// No description provided for @reportStrength.
  ///
  /// In en, this message translates to:
  /// **'Bleeding'**
  String get reportStrength;

  /// No description provided for @reportOvulation.
  ///
  /// In en, this message translates to:
  /// **'Ovulation (measured)'**
  String get reportOvulation;

  /// No description provided for @reportDay.
  ///
  /// In en, this message translates to:
  /// **'Day {n}'**
  String reportDay(int n);

  /// No description provided for @reportRemark.
  ///
  /// In en, this message translates to:
  /// **'Remark'**
  String get reportRemark;

  /// No description provided for @reportFooter.
  ///
  /// In en, this message translates to:
  /// **'Self-reported entries from the Cycle Tracker app, no warranty. Bleeding and pain: strongest entry of the period.'**
  String get reportFooter;

  /// No description provided for @uploads.
  ///
  /// In en, this message translates to:
  /// **'Last uploads'**
  String get uploads;

  /// No description provided for @uploadsText.
  ///
  /// In en, this message translates to:
  /// **'The last 5 at most. A phone only uploads when something was changed on it. What was changed is encrypted, so the server cannot show it.'**
  String get uploadsText;

  /// No description provided for @uploadsOldServer.
  ///
  /// In en, this message translates to:
  /// **'The home server needs an update for this: run install.sh from the “server” folder again.'**
  String get uploadsOldServer;

  /// No description provided for @updates.
  ///
  /// In en, this message translates to:
  /// **'Updates'**
  String get updates;

  /// No description provided for @updateNever.
  ///
  /// In en, this message translates to:
  /// **'You have version {version}.'**
  String updateNever(String version);

  /// No description provided for @updateNone.
  ///
  /// In en, this message translates to:
  /// **'You have version {version}. No newer one found (checked {date}, {time}).'**
  String updateNone(String version, String date, String time);

  /// No description provided for @updateCheck.
  ///
  /// In en, this message translates to:
  /// **'Check now'**
  String get updateCheck;

  /// No description provided for @updateChecking.
  ///
  /// In en, this message translates to:
  /// **'Checking…'**
  String get updateChecking;

  /// No description provided for @updateFound.
  ///
  /// In en, this message translates to:
  /// **'Version {version} is available'**
  String updateFound(String version);

  /// No description provided for @updateFoundText.
  ///
  /// In en, this message translates to:
  /// **'You have {version}. Your entries are kept. Please update all phones.'**
  String updateFoundText(String version);

  /// No description provided for @updateAndroid.
  ///
  /// In en, this message translates to:
  /// **'Android asks once more before installing. The first time you have to allow Cycle Tracker to install apps.'**
  String get updateAndroid;

  /// No description provided for @updateNow.
  ///
  /// In en, this message translates to:
  /// **'Update ({size} MB)'**
  String updateNow(int size);

  /// No description provided for @updateLater.
  ///
  /// In en, this message translates to:
  /// **'Later'**
  String get updateLater;

  /// No description provided for @updateNews.
  ///
  /// In en, this message translates to:
  /// **'What\'s new'**
  String get updateNews;

  /// No description provided for @updateLoading.
  ///
  /// In en, this message translates to:
  /// **'Downloading… {percent}%'**
  String updateLoading(int percent);

  /// No description provided for @updateOffline.
  ///
  /// In en, this message translates to:
  /// **'GitHub cannot be reached right now. Please try again later.'**
  String get updateOffline;

  /// No description provided for @updateDamaged.
  ///
  /// In en, this message translates to:
  /// **'The downloaded file is not the published one. It was deleted and not installed.'**
  String get updateDamaged;

  /// No description provided for @updateInstallFailed.
  ///
  /// In en, this message translates to:
  /// **'The installation could not be opened. You can also download the update from GitHub.'**
  String get updateInstallFailed;

  /// No description provided for @updateAuto.
  ///
  /// In en, this message translates to:
  /// **'Check automatically'**
  String get updateAuto;

  /// No description provided for @updateAutoSub.
  ///
  /// In en, this message translates to:
  /// **'At GitHub, while the app is open. Your entries are not sent. You decide when to install.'**
  String get updateAutoSub;

  /// No description provided for @updateIos.
  ///
  /// In en, this message translates to:
  /// **'This opens the release on GitHub. Download the IPA there and install it as before.'**
  String get updateIos;

  /// No description provided for @updateOpen.
  ///
  /// In en, this message translates to:
  /// **'Open on GitHub'**
  String get updateOpen;

  /// No description provided for @updateBrowserFailed.
  ///
  /// In en, this message translates to:
  /// **'The browser could not be opened.'**
  String get updateBrowserFailed;

  /// No description provided for @updateInstall.
  ///
  /// In en, this message translates to:
  /// **'Install now'**
  String get updateInstall;

  /// No description provided for @updateLeave.
  ///
  /// In en, this message translates to:
  /// **'You can leave this page. If you switch apps, it continues when you come back.'**
  String get updateLeave;

  /// No description provided for @close.
  ///
  /// In en, this message translates to:
  /// **'Close'**
  String get close;

  /// No description provided for @log.
  ///
  /// In en, this message translates to:
  /// **'Log'**
  String get log;

  /// No description provided for @logSub.
  ///
  /// In en, this message translates to:
  /// **'For troubleshooting. Technical only, never your entries. Stays on this phone until you copy or share it.'**
  String get logSub;

  /// No description provided for @logEmpty.
  ///
  /// In en, this message translates to:
  /// **'Nothing here yet.'**
  String get logEmpty;

  /// No description provided for @copy.
  ///
  /// In en, this message translates to:
  /// **'Copy'**
  String get copy;

  /// No description provided for @copied.
  ///
  /// In en, this message translates to:
  /// **'Copied'**
  String get copied;

  /// No description provided for @share.
  ///
  /// In en, this message translates to:
  /// **'Share'**
  String get share;

  /// No description provided for @look.
  ///
  /// In en, this message translates to:
  /// **'Appearance'**
  String get look;

  /// No description provided for @lookLight.
  ///
  /// In en, this message translates to:
  /// **'Light'**
  String get lookLight;

  /// No description provided for @lookDark.
  ///
  /// In en, this message translates to:
  /// **'Dark'**
  String get lookDark;

  /// No description provided for @accent.
  ///
  /// In en, this message translates to:
  /// **'Color'**
  String get accent;

  /// No description provided for @accentSub.
  ///
  /// In en, this message translates to:
  /// **'Red and green days always keep their colors.'**
  String get accentSub;

  /// No description provided for @accentName.
  ///
  /// In en, this message translates to:
  /// **'{name, select, rose{Rose} plum{Plum} violet{Violet} blue{Blue} ocean{Ocean} copper{Copper} other{Graphite}}'**
  String accentName(String name);

  /// No description provided for @developedBy.
  ///
  /// In en, this message translates to:
  /// **'Developed by {name}'**
  String developedBy(String name);

  /// No description provided for @reportProblem.
  ///
  /// In en, this message translates to:
  /// **'Report a problem'**
  String get reportProblem;

  /// No description provided for @reportHint.
  ///
  /// In en, this message translates to:
  /// **'Reports are public on GitHub, so please don\'t include any personal data or cycle entries.'**
  String get reportHint;

  /// No description provided for @donate.
  ///
  /// In en, this message translates to:
  /// **'Support the app'**
  String get donate;

  /// No description provided for @updateSkip.
  ///
  /// In en, this message translates to:
  /// **'Skip this version'**
  String get updateSkip;

  /// No description provided for @updateBadge.
  ///
  /// In en, this message translates to:
  /// **'New'**
  String get updateBadge;

  /// No description provided for @updateNewest.
  ///
  /// In en, this message translates to:
  /// **'{version} is the newest version'**
  String updateNewest(String version);

  /// No description provided for @changesSub.
  ///
  /// In en, this message translates to:
  /// **'What changed in each version'**
  String get changesSub;

  /// No description provided for @changesInstalled.
  ///
  /// In en, this message translates to:
  /// **'Installed'**
  String get changesInstalled;

  /// No description provided for @changesEnglish.
  ///
  /// In en, this message translates to:
  /// **'These texts are in English.'**
  String get changesEnglish;

  /// No description provided for @logTile.
  ///
  /// In en, this message translates to:
  /// **'For troubleshooting, to copy or share'**
  String get logTile;

  /// No description provided for @glassMenu.
  ///
  /// In en, this message translates to:
  /// **'Glass menu'**
  String get glassMenu;

  /// No description provided for @glassMenuSub.
  ///
  /// In en, this message translates to:
  /// **'See-through like glass. Turn it off if the app feels slow.'**
  String get glassMenuSub;
}

class _AppLocalizationsDelegate
    extends LocalizationsDelegate<AppLocalizations> {
  const _AppLocalizationsDelegate();

  @override
  Future<AppLocalizations> load(Locale locale) {
    return SynchronousFuture<AppLocalizations>(lookupAppLocalizations(locale));
  }

  @override
  bool isSupported(Locale locale) =>
      <String>['de', 'en', 'hu'].contains(locale.languageCode);

  @override
  bool shouldReload(_AppLocalizationsDelegate old) => false;
}

AppLocalizations lookupAppLocalizations(Locale locale) {
  // Lookup logic when only language code is specified.
  switch (locale.languageCode) {
    case 'de':
      return AppLocalizationsDe();
    case 'en':
      return AppLocalizationsEn();
    case 'hu':
      return AppLocalizationsHu();
  }

  throw FlutterError(
      'AppLocalizations.delegate failed to load unsupported locale "$locale". This is likely '
      'an issue with the localizations generation tool. Please file an issue '
      'on GitHub with a reproducible sample app and the gen-l10n configuration '
      'that was used.');
}
