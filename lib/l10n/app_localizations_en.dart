// ignore: unused_import
import 'package:intl/intl.dart' as intl;
import 'app_localizations.dart';

// ignore_for_file: type=lint

/// The translations for English (`en`).
class AppLocalizationsEn extends AppLocalizations {
  AppLocalizationsEn([String locale = 'en']) : super(locale);

  @override
  String get tabToday => 'Today';

  @override
  String get tabCalendar => 'Calendar';

  @override
  String get tabCycles => 'Cycles';

  @override
  String get tabMore => 'More';

  @override
  String get cancel => 'Cancel';

  @override
  String get save => 'Save';

  @override
  String get delete => 'Delete';

  @override
  String get next => 'Continue';

  @override
  String days(int n) {
    String _temp0 = intl.Intl.pluralLogic(
      n,
      locale: localeName,
      other: '$n days',
      one: '1 day',
    );
    return '$_temp0';
  }

  @override
  String get greenDay => 'Green day';

  @override
  String get redDay => 'Red day';

  @override
  String get noStatement => 'No statement';

  @override
  String get meaningConfirmed => 'Probably infertile, confirmed by temperature';

  @override
  String get meaningCalendar => 'Probably infertile according to the calendar';

  @override
  String get meaningRed => 'Possibly fertile – only with protection';

  @override
  String get meaningNone => 'Treat it like a red day';

  @override
  String get phaseMenstruation => 'Menstruation';

  @override
  String get phaseFollicular => 'Follicular phase';

  @override
  String get phaseFertile => 'Fertile window';

  @override
  String get phaseOvulation => 'Ovulation';

  @override
  String get phaseLuteal => 'Luteal phase';

  @override
  String get reasonNoPeriod => 'Before the first recorded period.';

  @override
  String get reasonSpecial =>
      'Special situation is on (breastfeeding, after birth or hormones): no green days.';

  @override
  String get reasonTempConfirmed =>
      'The temperature rise is confirmed, so ovulation is probably over. No guarantee.';

  @override
  String get reasonTempDropped =>
      'The temperature has dropped again. Red until it is higher again.';

  @override
  String get reasonLongerThanAll =>
      'This cycle is longer than all before. Ovulation may have shifted.';

  @override
  String get reasonCalendarAfter =>
      'By the calendar, ovulation is probably over. It was not measured. No guarantee.';

  @override
  String get reasonCalendarBefore =>
      'Early cycle day, by the calendar still before the fertile window. No guarantee.';

  @override
  String get reasonStrictNoTemps =>
      'Strict mode: green only after the temperature rise following ovulation is confirmed.';

  @override
  String get reasonWaiting =>
      'The confirmed temperature rise is still missing. Until then it stays red.';

  @override
  String reasonTooFew(int n) {
    return 'Not enough data yet: green days start after $n complete cycles or with temperature readings.';
  }

  @override
  String reasonOutside(int min, int max) {
    return 'A cycle was shorter than $min or longer than $max days, so the calendar is not reliable.';
  }

  @override
  String get reasonVariable =>
      'The cycles vary too much for the calendar. Green only with temperature readings.';

  @override
  String get reasonLateSign =>
      'LH test, cervical mucus or ovulation pain point to a later ovulation.';

  @override
  String get reasonEarlySign =>
      'Cervical mucus, LH test or ovulation pain show that the fertile time has already started.';

  @override
  String get reasonMaybeSpotting =>
      'The last bleeding was less than 21 days ago. This may be bleeding between periods.';

  @override
  String get reasonPossible => 'Pregnancy is possible during this time.';

  @override
  String get reasonTooFar => 'Too far in the future for a statement.';

  @override
  String get reasonForecastVariable =>
      'Forecast: depending on when the next period starts, this day may be fertile.';

  @override
  String get reasonForecastOverdue =>
      'The period is overdue. The forecast returns once it is recorded.';

  @override
  String get reasonForecastGreen =>
      'Forecast. Only valid if the next period comes as expected.';

  @override
  String get enterFirst => 'Enter the first day of the last period.';

  @override
  String get cycleDay => 'Cycle day';

  @override
  String cycleDayPhase(int n, String phase) {
    return 'Cycle day $n · $phase';
  }

  @override
  String get nextPeriod => 'Next period';

  @override
  String get ovulationMeasured => 'Ovulation (measured)';

  @override
  String get ovulationEstimated => 'Ovulation (estimated)';

  @override
  String around(String date) {
    return 'around $date';
  }

  @override
  String periodLate(int n) {
    String _temp0 = intl.Intl.pluralLogic(
      n,
      locale: localeName,
      other: 'expected for $n days',
      one: 'expected since yesterday',
    );
    return '$_temp0';
  }

  @override
  String get periodToday => 'expected today';

  @override
  String periodIn(int n, String date) {
    String _temp0 = intl.Intl.pluralLogic(
      n,
      locale: localeName,
      other: 'in $n days',
      one: 'tomorrow',
    );
    return '$_temp0, around $date';
  }

  @override
  String todayDate(String date) {
    return 'Today, $date';
  }

  @override
  String get logToday => 'Log today';

  @override
  String get periodStarted => 'Period has started';

  @override
  String get periodEnded => 'Period is over';

  @override
  String get firstBleedingDay => 'First day of bleeding';

  @override
  String get lastBleedingDay => 'Last day of bleeding';

  @override
  String get hintSpecial =>
      'Special situation is on: there are no green days. Change it under “More”.';

  @override
  String get hintStrict =>
      'Strict mode: green days need a basal thermometer. Measure every morning before getting up and log it here.';

  @override
  String hintTooFew(int n, int total) {
    return 'Learning: $n of $total cycles. Until then there are green days only with a confirmed temperature rise. Tip: add earlier period starts in the calendar.';
  }

  @override
  String hintLearning(int n, int total) {
    return 'Learning: $n of $total cycles. Until then more days are red to be safe.';
  }

  @override
  String get hintLongHigh =>
      'The temperature has been high for 18 days or more. A pregnancy test makes sense.';

  @override
  String hintSpread(int n) {
    return 'The cycles vary by $n days. That is a lot for the calendar alone. Measuring temperature is clearly better here.';
  }

  @override
  String hintOutside(int min, int max) {
    return 'A recorded cycle is shorter than $min or longer than $max days. Is a period missing? Then add it in the calendar.';
  }

  @override
  String get prevMonth => 'Previous month';

  @override
  String get nextMonth => 'Next month';

  @override
  String get period => 'Period';

  @override
  String get periodExpected => 'Period expected';

  @override
  String get legendGreen => 'probably infertile';

  @override
  String get legendRed => 'possibly fertile';

  @override
  String get legendForecast => 'faded = forecast';

  @override
  String get legendNone => 'no statement';

  @override
  String get legendMeasured => 'ovulation confirmed';

  @override
  String get sex => 'Sex';

  @override
  String get reallyNewTitle => 'Really a new period?';

  @override
  String reallyNewText(int n) {
    String _temp0 = intl.Intl.pluralLogic(
      n,
      locale: localeName,
      other: 'The nearest recorded start is only $n days away.',
      one: 'The nearest recorded start is only 1 day away.',
    );
    return '$_temp0 This is more likely bleeding between periods, for example around ovulation, right in the fertile time. Better log spotting only as bleeding on that day.';
  }

  @override
  String get enterAnyway => 'Enter anyway';

  @override
  String forecastTitle(String title) {
    return '$title (forecast)';
  }

  @override
  String get periodStarts => 'Period starts';

  @override
  String get deletePeriodTitle => 'Delete period?';

  @override
  String deletePeriodText(String date) {
    return 'The entry of $date will be removed.';
  }

  @override
  String get temperature => 'Basal temperature';

  @override
  String get temperatureSub =>
      'In the morning before getting up, improves the result the most';

  @override
  String temperatureHint(String value) {
    return 'e.g. $value';
  }

  @override
  String get temperatureInvalid => 'Value between 34 and 42 °C';

  @override
  String get disturbed => 'Reading disturbed';

  @override
  String get disturbedSub => 'Ill, alcohol, short or bad sleep, different time';

  @override
  String get mucus => 'Cervical mucus';

  @override
  String get mucusSub => 'Clear and stretchy means ovulation is near';

  @override
  String get mucusUnknown => 'Not observed';

  @override
  String get mucusDry => 'Dry / nothing';

  @override
  String get mucusCreamy => 'Moist / creamy';

  @override
  String get mucusEggwhite => 'Clear / stretchy / watery';

  @override
  String get lh => 'Ovulation test (LH)';

  @override
  String get lhSub => 'Urine test strip';

  @override
  String get lhNone => 'No test';

  @override
  String get lhNegative => 'Negative';

  @override
  String get lhPositive => 'Positive';

  @override
  String get bleeding => 'Bleeding';

  @override
  String get bleedingNone => 'None';

  @override
  String get bleedingSpotting => 'Spotting';

  @override
  String get bleedingLight => 'Light';

  @override
  String get bleedingMedium => 'Medium';

  @override
  String get bleedingHeavy => 'Heavy';

  @override
  String get pain => 'Pain';

  @override
  String get painNone => 'None';

  @override
  String get painLight => 'Mild';

  @override
  String get painMedium => 'Medium';

  @override
  String get painStrong => 'Strong';

  @override
  String get sexNone => 'None';

  @override
  String get sexProtected => 'Protected';

  @override
  String get sexUnprotected => 'Unprotected';

  @override
  String morningAfter(String day, String three, String until) {
    return 'No safe protection on a red day ($day): the morning-after pill is possible until $three or $until, depending on the active ingredient. The sooner, the better, it only works before ovulation. A pharmacy can advise. Tell them if you are breastfeeding.';
  }

  @override
  String get note => 'Note';

  @override
  String get evaluation => 'Evaluation';

  @override
  String get typical => 'Typical';

  @override
  String get shortest => 'Shortest';

  @override
  String get longest => 'Longest';

  @override
  String learned(int n) {
    return 'Learning complete. Based on the last $n cycles (at most 12).';
  }

  @override
  String learning(int n, int total) {
    return 'Learning: $n of $total cycles.';
  }

  @override
  String calendarRed(int from, int to) {
    return 'Red by calendar: cycle day $from to $to.';
  }

  @override
  String get strictActive => 'Strict mode: green only by temperature.';

  @override
  String get chartTitle => 'Temperature in this cycle';

  @override
  String get chartEmpty =>
      'No curve yet. Measure every morning with a basal thermometer (two decimals) and log it.';

  @override
  String riseConfirmed(int n) {
    return 'Rise confirmed on cycle day $n.';
  }

  @override
  String get riseMissing => 'No confirmed rise yet.';

  @override
  String get history => 'History';

  @override
  String get historyEmpty => 'No period recorded yet.';

  @override
  String since(String date) {
    return 'from $date';
  }

  @override
  String running(int n) {
    return 'running, day $n';
  }

  @override
  String rowBleeding(int n) {
    String _temp0 = intl.Intl.pluralLogic(
      n,
      locale: localeName,
      other: 'bleeding $n days',
      one: 'bleeding 1 day',
    );
    return '$_temp0';
  }

  @override
  String rowOvulation(int n) {
    return 'ovulation measured around day $n';
  }

  @override
  String get rowOdd => 'unusual length, is an entry missing?';

  @override
  String get fact1Title => 'More days are red than you might think';

  @override
  String get fact1Text =>
      'About 6 days per cycle are fertile: sperm survive up to 5 days, the egg about half a day to a day. Nobody knows the exact day in advance, so there has to be a margin before and after it.';

  @override
  String get fact2Title => 'The calendar is a weak method';

  @override
  String get fact2Text =>
      'Pregnant in the first year of typical use, out of 100 women: about 85 without contraception, 13 with a comparable calendar method (Standard Days), 7 with the pill, under 1 with an IUD. Even with perfect use the calendar method is at about 5.';

  @override
  String get fact3Title => 'Temperature makes the difference';

  @override
  String get fact3Text =>
      'With daily basal temperature and cervical mucus, learned by fixed rules (Sensiplan), it is under 2 of 100 in typical use. This app is not Sensiplan and nobody has studied how safe it is. Without temperature the app gives green days by the calendar after 6 cycles. Once you measure, the temperature decides about green after ovulation. For the most safety turn on strict mode under “More”: then only the temperature counts.';

  @override
  String get fact4Title => 'When the rules do not apply';

  @override
  String get fact4Text =>
      'After a birth or miscarriage and while breastfeeding, until cycles are regular again, after stopping the pill or a hormonal IUD, menopause, strongly varying cycles, some medicines and illnesses. If breastfeeding becomes clearly more or less, ovulation can shift.';

  @override
  String get fact5Title => 'No warranty, no liability';

  @override
  String get fact5Text =>
      'Not an effective method of contraception, only better than nothing. This app is a hobby project, not a medical device, and no doctor, authority or study has checked it. It can be wrong. You use it at your own risk: there is no warranty and, as far as the law allows, no liability, also not for a pregnancy. It does not protect against infections. If you do not want to get pregnant, use a proven method and ask a doctor or pharmacist.';

  @override
  String get language => 'Language';

  @override
  String get languageSystem => 'As on the phone';

  @override
  String get goodToKnow => 'Good to know';

  @override
  String get strictTitle => 'Strict mode';

  @override
  String get strictSub =>
      'Green only after a confirmed temperature rise, never by the calendar alone.';

  @override
  String get strictOffTitle => 'Turn off strict mode?';

  @override
  String get strictOffText =>
      'Days will then also turn green by the calendar alone. That is clearly less safe: with comparable calendar methods about 13 of 100 women get pregnant per year.';

  @override
  String get turnOff => 'Turn off';

  @override
  String get specialTitle => 'Special situation';

  @override
  String get specialSub =>
      'Breastfeeding or after a birth as long as cycles are not regular yet, hormonal contraception now or recently stopped, menopause. Everything stays red until you turn this off.';

  @override
  String get twoPhones => 'Several phones';

  @override
  String get twoPhonesText =>
      'Entries from all phones are merged. If the same thing was changed on more than one, the newest change wins.';

  @override
  String get homeSync => 'Automatic sync';

  @override
  String get showQr => 'Show data as QR code';

  @override
  String get scanQr => 'Scan QR code';

  @override
  String get backup => 'Backup';

  @override
  String get backupText =>
      'The file and the text contain all entries, unencrypted. Keep them private.';

  @override
  String get shareData => 'Share as text';

  @override
  String get shareSubject => 'Cycle Tracker data';

  @override
  String get pasteData => 'Paste text';

  @override
  String get fromClipboard => 'From clipboard';

  @override
  String get merge => 'Merge';

  @override
  String get replace => 'Replace';

  @override
  String get replaceTitle => 'Replace all data?';

  @override
  String get replaceText =>
      'All entries will become as they are in the backup. This also applies to all connected phones.';

  @override
  String get dataTaken => 'Data taken over.';

  @override
  String get dataSame => 'Everything was already up to date.';

  @override
  String get dataInvalid => 'This is not Cycle Tracker data.';

  @override
  String get deleteAll => 'Delete all data';

  @override
  String get deleteAllTitle => 'Delete all data?';

  @override
  String get deleteAllText =>
      'All entries on this phone are deleted for good and the connection to the home server is removed. The other phones and the server keep their data.';

  @override
  String get qrHint =>
      'On the other phone: More > Several phones > Scan QR code. Hold it over this code until everything is transferred. Then swap roles so both phones have everything.';

  @override
  String qrPart(int i, int n) {
    return 'Code $i of $n';
  }

  @override
  String get scanHint => 'Point the camera at the code on the other phone.';

  @override
  String scanProgress(int done, int n) {
    return '$done of $n parts';
  }

  @override
  String get scanFailed => 'That did not work. Please scan again.';

  @override
  String get cameraFailed =>
      'No access to the camera. Allow it for Cycle Tracker in the phone settings.';

  @override
  String get connected => 'Connected to the home server.';

  @override
  String get syncIntro =>
      'All phones stay the same automatically while the app is open: at home over Wi-Fi and, if you enter an address for it, on the go as well. This needs the small server program from the “server” folder on GitHub, running on a computer at home. Everything is encrypted, neither the server nor anyone on the way can read it.';

  @override
  String get syncScan => 'Scan connection code of the other phone';

  @override
  String get syncOrEnter => 'Or enter it for the first phone:';

  @override
  String get syncAddress => 'Server address';

  @override
  String get syncAddressInvalid => 'This is not a valid address';

  @override
  String get syncPassphrase => 'Passphrase';

  @override
  String get syncPassphraseShort => 'At least 8 characters';

  @override
  String get syncConnect => 'Connect';

  @override
  String get syncNow => 'Sync now';

  @override
  String get syncShowCode => 'Connect another phone';

  @override
  String get syncCodeHint =>
      'On the other phone: More > Several phones > Scan QR code. The code contains the key to all data, do not send it to anyone.';

  @override
  String get syncDisconnect => 'Disconnect';

  @override
  String get syncDisconnectText =>
      'This phone then keeps its data but no longer syncs.';

  @override
  String get syncRunning => 'Syncing …';

  @override
  String syncOk(String time) {
    return 'Synced at $time';
  }

  @override
  String get syncPublic => 'Address for on the go';

  @override
  String get syncPublicOptional => 'Address for on the go (optional)';

  @override
  String get syncPublicNone => 'Not set up, it only syncs at home';

  @override
  String get syncPublicText =>
      'A tunnel, such as Cloudflare\'s, leads from this address to your server at home. At home the app still connects directly. Leave it empty to sync only at home.';

  @override
  String get syncRefused =>
      'The address for on the go does not know this phone. Check the address and the passphrase.';

  @override
  String get syncNoWay => 'Server not reachable, neither at home nor on the go';

  @override
  String syncOkAway(String time) {
    return 'Synced at $time, on the go';
  }

  @override
  String get syncNever => 'Not synced yet';

  @override
  String get syncUnreachable => 'Home server not reachable';

  @override
  String get syncWrongPassphrase => 'The server rejects the passphrase';

  @override
  String get syncUnreadable => 'The data on the server cannot be read';

  @override
  String get syncProtocol => 'There is no Cycle Tracker server at this address';

  @override
  String get syncConflict => 'Another phone is syncing right now, trying again';

  @override
  String get introWeak =>
      'Not an effective method of contraception, only better than nothing.';

  @override
  String get introText =>
      'Green means: probably infertile according to the rules. Red means: pregnancy is possible.';

  @override
  String get introCheck =>
      'I have read this. I understand that this is a weak method, only better than nothing, and that a green day can be wrong.';

  @override
  String get pastPeriods => 'Past periods';

  @override
  String get pastPeriodsText =>
      'Enter the first day of bleeding of the last periods, as many as you know for sure. The more, the better the forecast. Please do not guess: wrong data is worse than none.';

  @override
  String get fromOtherPhone => 'Take over from the other phone';

  @override
  String get remove => 'Remove';

  @override
  String get firstDayOfPeriod => 'First day of a period';

  @override
  String get addLastPeriod => 'Add last period';

  @override
  String get addEarlierPeriod => 'Add earlier period';

  @override
  String get enterLater => 'Enter later';

  @override
  String get letsGo => 'Let’s go';

  @override
  String get ovulationPain => 'Ovulation pain';

  @override
  String get ovulationPainSub =>
      'Pulling in the lower abdomen around ovulation, often on one side. Only makes days red, never green';

  @override
  String rowOvulationPain(String days) {
    return 'ovulation pain: day $days';
  }

  @override
  String get legendFertile => 'most fertile (estimate)';

  @override
  String get unusualCycle => 'Unusual cycle';

  @override
  String get unusualTitle => 'Mark this cycle as unusual?';

  @override
  String get unusualText =>
      'For illness, a lot of stress, a long journey or when breastfeeding becomes clearly more or less. Ovulation can shift then. In this cycle green is only possible after a confirmed temperature rise.';

  @override
  String get unusualMark => 'Mark';

  @override
  String get reasonUnusual =>
      'This cycle is marked as unusual. Green only after a confirmed temperature rise.';

  @override
  String get hintUnusual =>
      'This cycle is marked as unusual, so the calendar gives no green days. You can undo it by tapping any day of this cycle in the calendar.';

  @override
  String get rowUnusual => 'marked as unusual';

  @override
  String get setCalculation => 'Calculation';

  @override
  String get setSafety => 'Security';

  @override
  String get setLook => 'Appearance and language';

  @override
  String get setAbout => 'About the app';

  @override
  String appVersion(String version) {
    return 'Version $version';
  }

  @override
  String get thisPhone => 'This phone only';

  @override
  String get reminders => 'Reminders';

  @override
  String get remindPeriod => 'Period reminder';

  @override
  String get remindPeriodSub =>
      'At 7 pm on the expected day, then 2 and 5 days later if nothing is logged';

  @override
  String get remindTemperature => 'Temperature reminder';

  @override
  String get remindTemperatureSub => 'Every morning at a time you choose';

  @override
  String remindAt(String time) {
    return 'Every day at $time';
  }

  @override
  String get remindDenied =>
      'Notifications are not allowed. Turn them on for Cycle Tracker in the phone settings.';

  @override
  String get notifyPeriod => 'Is there something to log?';

  @override
  String get notifyTemperature => 'Good morning! Please log today’s value.';

  @override
  String get lockTitle => 'App lock';

  @override
  String get lockSub => 'Open only with your own PIN';

  @override
  String get lockReason => 'Unlock Cycle Tracker';

  @override
  String get fingerprint => 'fingerprint';

  @override
  String unlockWith(String method) {
    return 'Unlock with $method';
  }

  @override
  String get unlockWithSub => 'The PIN always works as well';

  @override
  String get usePin => 'Use PIN';

  @override
  String get pinEnter => 'Enter PIN';

  @override
  String get pinNew => 'Choose a PIN';

  @override
  String get pinDone => 'Done';

  @override
  String get pinChange => 'Change PIN';

  @override
  String get pinChangeSub => '4 or 6 digits';

  @override
  String get pinChanged => 'The new PIN is set';

  @override
  String get pinRepeat => 'Enter the PIN again';

  @override
  String get pinMismatch => 'The two PINs were different. Please start again.';

  @override
  String get pinWrong => 'Wrong PIN';

  @override
  String pinWait(String time) {
    return 'Too many attempts. Try again from $time.';
  }

  @override
  String get pinForgot =>
      'Remember it well. If you forget the PIN and biometrics do not work either, the app has to be reinstalled. The data then comes back only from another phone or the home server.';

  @override
  String get saveFile => 'Save as file';

  @override
  String get openFile => 'Import file';

  @override
  String get fileSaved => 'File saved.';

  @override
  String get fileNotSaved =>
      'The file could not be saved. Please choose another place.';

  @override
  String fileContent(int periods, int days) {
    return 'Periods: $periods\nDays with entries: $days';
  }

  @override
  String get syncDone => 'Synced.';

  @override
  String get syncAway =>
      'Not synced: home server not reachable. Away from home you need an address for on the go, see Automatic sync.';

  @override
  String get wholePeriod => 'For the whole period';

  @override
  String get wholePeriodSub =>
      'Applies to bleeding and pain. Turn off if only this day was different.';

  @override
  String get usualTitle => 'Usual cycle length';

  @override
  String get usualUnknown => 'Not entered, the estimate uses 28 days';

  @override
  String usualValue(int shortest, int longest, int typical) {
    return '$shortest to $longest, mostly $typical days';
  }

  @override
  String get usualText =>
      'As you know it from before, in days from one first day to the next. It improves the estimate at the start. After 6 logged cycles only your own data is used for it. It never makes a day green.';

  @override
  String get usualShortest => 'Shortest';

  @override
  String get usualMostly => 'Mostly';

  @override
  String get usualLongest => 'Longest';

  @override
  String less(String what) {
    return '$what: one day less';
  }

  @override
  String moreOf(String what) {
    return '$what: one day more';
  }

  @override
  String get hintShort =>
      'With short cycles ovulation can already come right after the period or during it. The calendar can hardly give green days then, only temperature can.';

  @override
  String get statistics => 'Statistics';

  @override
  String get lengthChart => 'Length of the last cycles in days';

  @override
  String get testTitle => 'Pregnancy test';

  @override
  String testText(String day, String test) {
    return 'Last sex without safe protection in this cycle: $day\nIf your period does not come, a test is reliable from $test.';
  }

  @override
  String get regularYes => 'Regular cycles';

  @override
  String get regularSomewhat => 'Slightly varying cycles';

  @override
  String get regularNo => 'Strongly varying cycles';

  @override
  String regularText(int n, int year) {
    String _temp0 = intl.Intl.pluralLogic(
      n,
      locale: localeName,
      other: 'Shortest and longest cycle differ by $n days.',
      one: 'Shortest and longest cycle differ by 1 day.',
      zero: 'All cycles were the same length.',
    );
    return '$_temp0 That makes about $year periods a year.';
  }

  @override
  String get predictionTitle => 'Forecast of the next period';

  @override
  String predictionText(String days) {
    return 'Off by $days days on average so far.';
  }

  @override
  String bleedingAverage(String days) {
    return '$days days on average';
  }

  @override
  String bleedingUsual(String strength) {
    return 'Bleeding mostly: $strength';
  }

  @override
  String painUsual(String strength) {
    return 'Pain mostly: $strength';
  }

  @override
  String get bleedingLong =>
      'More than 8 days is long, better have it checked by a doctor.';

  @override
  String ovulationSame(int day, int count) {
    return 'Always on cycle day $day ($count measured cycles)';
  }

  @override
  String ovulationRange(int first, int last, int count) {
    return 'Between cycle day $first and $last ($count measured cycles)';
  }

  @override
  String lutealText(String days) {
    return 'From then to the next period: $days days on average';
  }

  @override
  String painMatch(int close, int count) {
    return 'In $close of $count measured cycles at most one day away from ovulation.';
  }

  @override
  String get laterTitle => 'Still to come:';

  @override
  String get laterRegular => 'regularity (from 3 cycles)';

  @override
  String get laterBleeding => 'duration of bleeding (from 2 completed periods)';

  @override
  String get laterOvulation => 'ovulation (from 2 cycles with temperature)';

  @override
  String get didYouKnow => 'Did you know?';

  @override
  String get nextFact => 'Another one';

  @override
  String get know1 => 'Only about one cycle in eight is exactly 28 days long.';

  @override
  String get know2 =>
      'When a cycle is longer or shorter, it is mostly the time before ovulation that changes. The time after it is steadier.';

  @override
  String get know3 =>
      'After ovulation the body temperature rises by about 0.2 to 0.5 °C. That is why measuring shows that ovulation is over.';

  @override
  String get know4 =>
      'After a birth ovulation can come before the first period. So pregnancy is possible without having had a period.';

  @override
  String get know5 =>
      'In short cycles the fertile days can begin during the period.';

  @override
  String get know6 =>
      'Withdrawal alone is not very safe: in everyday use about 20 in 100 couples become pregnant within a year.';

  @override
  String bleedingLast(String strength) {
    return 'Bleeding last time: $strength';
  }

  @override
  String painLast(String strength) {
    return 'Pain last time: $strength';
  }

  @override
  String get funFacts => 'Fun facts';

  @override
  String get funSexNone => 'Nothing logged yet';

  @override
  String funSexMonth(int n) {
    String _temp0 = intl.Intl.pluralLogic(
      n,
      locale: localeName,
      other: 'On $n days this month',
      one: 'On 1 day this month',
      zero: 'Not yet this month',
    );
    return '$_temp0';
  }

  @override
  String funSexAverage(String n) {
    return 'On average on $n days a month';
  }

  @override
  String funSexWeekday(String day) {
    return 'Most often on: $day';
  }

  @override
  String funPeriodDays(int days, int n) {
    String _temp0 = intl.Intl.pluralLogic(
      n,
      locale: localeName,
      other: '$n cycles',
      one: '1 cycle',
    );
    return '$days days of period in $_temp0 logged';
  }

  @override
  String funPeriodWeekday(String day) {
    return 'It starts most often on: $day';
  }

  @override
  String get read => 'Got it';

  @override
  String get sexWithdrawal => 'Withdrawal';

  @override
  String hintLate(int n) {
    String _temp0 = intl.Intl.pluralLogic(
      n,
      locale: localeName,
      other: 'Your period is $n days late (estimated).',
      one: 'Your period is 1 day late (estimated).',
    );
    return '$_temp0 If it has already started, log it.';
  }

  @override
  String testFrom(String day) {
    return 'A pregnancy test is reliable from $day.';
  }

  @override
  String get testNow => 'A pregnancy test is reliable now.';

  @override
  String get testUnknown =>
      'A pregnancy test is reliable from 3 weeks after the last sex without safe protection.';

  @override
  String phaseNow(String phase) {
    return 'Now: $phase';
  }

  @override
  String get phaseEstimated => 'Estimated by the calendar, not measured.';

  @override
  String get infoMenstruation =>
      'The lining of the uterus is shed, that is the bleeding. Oestrogen and progesterone are low, cramps and tiredness are common. New egg cells are already starting to mature.';

  @override
  String get infoFollicular =>
      'An egg cell is maturing and oestrogen rises. The lining of the uterus builds up again. Many people have more energy now.';

  @override
  String get infoFertile =>
      'Ovulation is close. Cervical mucus often becomes clear and stretchy, and sperm can survive in it for up to 5 days. Pregnancy is most likely now.';

  @override
  String get infoOvulation =>
      'An egg cell leaves the ovary and can be fertilised for about 12 to 24 hours. Some feel a pulling pain in the lower abdomen.';

  @override
  String get infoLuteal =>
      'After ovulation progesterone rises and prepares the uterus for a possible pregnancy. It also raises body temperature. Tiredness and tender breasts are possible.';

  @override
  String get infoLutealEnd =>
      'The period is coming up. Without a pregnancy, progesterone and oestrogen fall, and that triggers the bleeding. Mood swings, cramps or cravings are common now.';

  @override
  String get reportButton => 'PDF for the doctor';

  @override
  String get reportSub =>
      'Cycles, bleeding, pain and ovulation on one page. Without sex and notes.';

  @override
  String get reportTitle => 'Cycle overview';

  @override
  String reportDate(String date) {
    return 'As of $date';
  }

  @override
  String get reportName => 'Name';

  @override
  String get reportLength => 'Cycle length';

  @override
  String reportLengthValue(int typical, int shortest, int longest, int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count cycles',
      one: '1 cycle',
    );
    return 'typically $typical days, $shortest to $longest ($_temp0)';
  }

  @override
  String get reportStart => 'Start';

  @override
  String get reportCycle => 'Cycle';

  @override
  String get reportStrength => 'Bleeding';

  @override
  String get reportOvulation => 'Ovulation (measured)';

  @override
  String reportDay(int n) {
    return 'Day $n';
  }

  @override
  String get reportRemark => 'Remark';

  @override
  String get reportFooter =>
      'Self-reported entries from the Cycle Tracker app, no warranty. Bleeding and pain: strongest entry of the period.';

  @override
  String get uploads => 'Last uploads';

  @override
  String get uploadsText =>
      'The last 5 at most. A phone only uploads when something was changed on it. What was changed is encrypted, so the server cannot show it.';

  @override
  String get uploadsOldServer =>
      'The home server needs an update for this: run install.sh from the “server” folder again.';

  @override
  String get updates => 'Updates';

  @override
  String updateNever(String version) {
    return 'You have version $version.';
  }

  @override
  String updateNone(String version, String date, String time) {
    return 'You have version $version. No newer one found (checked $date, $time).';
  }

  @override
  String get updateCheck => 'Check now';

  @override
  String get updateChecking => 'Checking…';

  @override
  String updateFound(String version) {
    return 'Version $version is available';
  }

  @override
  String updateFoundText(String version) {
    return 'You have $version. Your entries are kept. Please update all phones.';
  }

  @override
  String get updateAndroid =>
      'Android asks once more before installing. The first time you have to allow Cycle Tracker to install apps.';

  @override
  String updateNow(int size) {
    return 'Update ($size MB)';
  }

  @override
  String get updateLater => 'Later';

  @override
  String get updateNews => 'What\'s new';

  @override
  String updateLoading(int percent) {
    return 'Downloading… $percent%';
  }

  @override
  String get updateOffline =>
      'GitHub cannot be reached right now. Please try again later.';

  @override
  String get updateDamaged =>
      'The downloaded file is not the published one. It was deleted and not installed.';

  @override
  String get updateInstallFailed =>
      'The installation could not be opened. You can also download the update from GitHub.';

  @override
  String get updateAuto => 'Check automatically';

  @override
  String get updateAutoSub =>
      'At GitHub, while the app is open. Your entries are not sent. You decide when to install.';

  @override
  String get updateIos =>
      'This opens the release on GitHub. Download the IPA there and install it as before.';

  @override
  String get updateOpen => 'Open on GitHub';

  @override
  String get updateBrowserFailed => 'The browser could not be opened.';

  @override
  String get updateInstall => 'Install now';

  @override
  String get updateLeave =>
      'You can leave this page. If you switch apps, it continues when you come back.';

  @override
  String get close => 'Close';

  @override
  String get log => 'Log';

  @override
  String get logSub =>
      'For troubleshooting. Technical only, never your entries. Stays on this phone until you copy or share it.';

  @override
  String get logEmpty => 'Nothing here yet.';

  @override
  String get copy => 'Copy';

  @override
  String get copied => 'Copied';

  @override
  String get share => 'Share';

  @override
  String get look => 'Appearance';

  @override
  String get lookLight => 'Light';

  @override
  String get lookDark => 'Dark';

  @override
  String get accent => 'Color';

  @override
  String get accentSub => 'Red and green days always keep their colors.';

  @override
  String accentName(String name) {
    String _temp0 = intl.Intl.selectLogic(
      name,
      {
        'rose': 'Rose',
        'plum': 'Plum',
        'violet': 'Violet',
        'blue': 'Blue',
        'ocean': 'Ocean',
        'copper': 'Copper',
        'other': 'Graphite',
      },
    );
    return '$_temp0';
  }

  @override
  String developedBy(String name) {
    return 'Developed by $name';
  }

  @override
  String get reportProblem => 'Report a problem';

  @override
  String get reportHint =>
      'Reports are public on GitHub, so please don\'t include any personal data or cycle entries.';

  @override
  String get donate => 'Support the app';

  @override
  String get updateSkip => 'Skip this version';

  @override
  String get updateBadge => 'New';

  @override
  String updateNewest(String version) {
    return '$version is the newest version';
  }

  @override
  String get changesSub => 'What changed in each version';

  @override
  String get changesInstalled => 'Installed';

  @override
  String get changesEnglish => 'These texts are in English.';

  @override
  String get logTile => 'For troubleshooting, to copy or share';

  @override
  String get glassMenu => 'Glass menu';

  @override
  String get glassMenuSub =>
      'See-through like glass. Turn it off if the app feels slow.';
}
