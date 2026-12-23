// ignore: unused_import
import 'package:intl/intl.dart' as intl;
import 'app_localizations.dart';

// ignore_for_file: type=lint

/// The translations for German (`de`).
class AppLocalizationsDe extends AppLocalizations {
  AppLocalizationsDe([String locale = 'de']) : super(locale);

  @override
  String get tabToday => 'Heute';

  @override
  String get tabCalendar => 'Kalender';

  @override
  String get tabCycles => 'Zyklen';

  @override
  String get tabMore => 'Mehr';

  @override
  String get cancel => 'Abbrechen';

  @override
  String get save => 'Speichern';

  @override
  String get delete => 'Löschen';

  @override
  String get next => 'Weiter';

  @override
  String days(int n) {
    String _temp0 = intl.Intl.pluralLogic(
      n,
      locale: localeName,
      other: '$n Tage',
      one: '1 Tag',
    );
    return '$_temp0';
  }

  @override
  String get greenDay => 'Grüner Tag';

  @override
  String get redDay => 'Roter Tag';

  @override
  String get noStatement => 'Keine Aussage';

  @override
  String get meaningConfirmed => 'Unfruchtbar, per Temperatur bestätigt';

  @override
  String get meaningCalendar => 'Laut Kalender unfruchtbar';

  @override
  String get meaningRed => 'Fruchtbar möglich – nur geschützt';

  @override
  String get meaningNone => 'Wie einen roten Tag behandeln';

  @override
  String get phaseMenstruation => 'Menstruation';

  @override
  String get phaseFollicular => 'Follikelphase';

  @override
  String get phaseFertile => 'Fruchtbares Fenster';

  @override
  String get phaseOvulation => 'Eisprung';

  @override
  String get phaseLuteal => 'Lutealphase';

  @override
  String get reasonNoPeriod => 'Vor der ersten eingetragenen Periode.';

  @override
  String get reasonSpecial =>
      'Besondere Situation aktiv (Stillzeit, nach Geburt oder Hormonen): keine grünen Tage.';

  @override
  String get reasonTempConfirmed =>
      'Der Temperaturanstieg ist bestätigt, der Eisprung ist vorbei.';

  @override
  String get reasonLongerThanAll =>
      'Der Zyklus ist länger als alle bisherigen. Der Eisprung kann sich verschoben haben.';

  @override
  String get reasonCalendarAfter =>
      'Nach dem Kalender ist der Eisprung vorbei. Er ist nicht gemessen.';

  @override
  String get reasonCalendarBefore =>
      'Früher Zyklustag, nach dem Kalender noch vor dem fruchtbaren Fenster.';

  @override
  String get reasonStrictNoTemps =>
      'Strenger Modus: Grün gibt es erst, wenn der Temperaturanstieg nach dem Eisprung bestätigt ist.';

  @override
  String get reasonWaiting =>
      'Es fehlt noch der bestätigte Temperaturanstieg. Bis dahin bleibt es rot.';

  @override
  String reasonTooFew(int n) {
    return 'Noch zu wenig Daten: Grüne Tage gibt es ab $n abgeschlossenen Zyklen oder mit Temperaturmessung.';
  }

  @override
  String reasonOutside(int min, int max) {
    return 'Ein Zyklus war kürzer als $min oder länger als $max Tage. Damit ist der Kalender nicht verlässlich.';
  }

  @override
  String get reasonVariable =>
      'Die Zyklen schwanken zu stark für den Kalender. Grün gibt es nur mit Temperaturmessung.';

  @override
  String get reasonLateSign =>
      'LH-Test, Zervixschleim oder Eisprungschmerz deuten auf einen späteren Eisprung hin.';

  @override
  String get reasonEarlySign =>
      'Zervixschleim, LH-Test oder Eisprungschmerz zeigen, dass die fruchtbare Zeit schon beginnt.';

  @override
  String get reasonMaybeSpotting =>
      'Die letzte Blutung ist weniger als 21 Tage her. Das kann eine Zwischenblutung sein.';

  @override
  String get reasonPossible =>
      'In dieser Zeit ist eine Schwangerschaft möglich.';

  @override
  String get reasonTooFar => 'Zu weit in der Zukunft für eine Aussage.';

  @override
  String get reasonForecastVariable =>
      'Prognose: Je nach Beginn der nächsten Periode kann dieser Tag fruchtbar sein.';

  @override
  String get reasonForecastOverdue =>
      'Die Periode ist überfällig. Eine Prognose gibt es erst wieder, wenn sie eingetragen ist.';

  @override
  String get reasonForecastGreen =>
      'Prognose. Gilt nur, wenn die nächste Periode wie erwartet kommt.';

  @override
  String get enterFirst => 'Trag den ersten Tag der letzten Periode ein.';

  @override
  String get cycleDay => 'Zyklustag';

  @override
  String cycleDayPhase(int n, String phase) {
    return 'Zyklustag $n · $phase';
  }

  @override
  String get nextPeriod => 'Nächste Periode';

  @override
  String get ovulationMeasured => 'Eisprung (gemessen)';

  @override
  String get ovulationEstimated => 'Eisprung (geschätzt)';

  @override
  String around(String date) {
    return 'um $date';
  }

  @override
  String periodLate(int n) {
    String _temp0 = intl.Intl.pluralLogic(
      n,
      locale: localeName,
      other: 'seit $n Tagen erwartet',
      one: 'seit gestern erwartet',
    );
    return '$_temp0';
  }

  @override
  String get periodToday => 'heute erwartet';

  @override
  String periodIn(int n, String date) {
    String _temp0 = intl.Intl.pluralLogic(
      n,
      locale: localeName,
      other: 'in $n Tagen',
      one: 'morgen',
    );
    return '$_temp0, um $date';
  }

  @override
  String todayDate(String date) {
    return 'Heute, $date';
  }

  @override
  String get logToday => 'Heute eintragen';

  @override
  String get periodStarted => 'Periode hat begonnen';

  @override
  String get periodEnded => 'Periode ist zu Ende';

  @override
  String get firstBleedingDay => 'Erster Blutungstag';

  @override
  String get lastBleedingDay => 'Letzter Blutungstag';

  @override
  String get hintSpecial =>
      'Besondere Situation ist aktiv: Es gibt keine grünen Tage. Ändern unter „Mehr“.';

  @override
  String get hintStrict =>
      'Strenger Modus: Für grüne Tage braucht es ein Basalthermometer. Jeden Morgen vor dem Aufstehen messen und hier eintragen.';

  @override
  String hintTooFew(int n, int total) {
    return 'Lernphase: $n von $total Zyklen. Vorher gibt es grüne Tage nur mit bestätigtem Temperaturanstieg. Tipp: Frühere Periodenbeginne im Kalender nachtragen.';
  }

  @override
  String hintLearning(int n, int total) {
    return 'Lernphase: $n von $total Zyklen. Bis dahin sind zur Sicherheit mehr Tage rot.';
  }

  @override
  String get hintLongHigh =>
      'Die Temperatur ist seit 18 Tagen oder länger hoch. Ein Schwangerschaftstest ist sinnvoll.';

  @override
  String get hintOverdue =>
      'Der Zyklus ist länger als alle bisherigen. Falls die Periode schon da war, trag sie nach. Sonst ist ein Schwangerschaftstest sinnvoll.';

  @override
  String hintSpread(int n) {
    return 'Die Zyklen schwanken um $n Tage. Für den Kalender allein ist das viel. Die Temperaturmessung ist hier klar besser.';
  }

  @override
  String hintOutside(int min, int max) {
    return 'Ein eingetragener Zyklus ist kürzer als $min oder länger als $max Tage. Fehlt eine Periode? Dann im Kalender nachtragen.';
  }

  @override
  String get prevMonth => 'Vorheriger Monat';

  @override
  String get nextMonth => 'Nächster Monat';

  @override
  String get period => 'Periode';

  @override
  String get periodExpected => 'Periode erwartet';

  @override
  String get legendGreen => 'unfruchtbar';

  @override
  String get legendRed => 'fruchtbar möglich';

  @override
  String get legendForecast => 'blass = Prognose';

  @override
  String get legendNone => 'keine Aussage';

  @override
  String get legendMeasured => 'gemessen';

  @override
  String get sex => 'Sex';

  @override
  String get reallyNewTitle => 'Wirklich eine neue Periode?';

  @override
  String reallyNewText(int n) {
    String _temp0 = intl.Intl.pluralLogic(
      n,
      locale: localeName,
      other: 'Der nächste eingetragene Beginn ist nur $n Tage entfernt.',
      one: 'Der nächste eingetragene Beginn ist nur 1 Tag entfernt.',
    );
    return '$_temp0 Das ist eher eine Zwischenblutung, etwa rund um den Eisprung, also mitten in der fruchtbaren Zeit. Schmierblutungen lieber nur als Blutung am jeweiligen Tag eintragen.';
  }

  @override
  String get enterAnyway => 'Trotzdem eintragen';

  @override
  String forecastTitle(String title) {
    return '$title (Prognose)';
  }

  @override
  String get periodStarts => 'Periode beginnt';

  @override
  String get deletePeriodTitle => 'Periode löschen?';

  @override
  String deletePeriodText(String date) {
    return 'Der Eintrag vom $date wird entfernt.';
  }

  @override
  String get temperature => 'Basaltemperatur';

  @override
  String get temperatureSub =>
      'Morgens vor dem Aufstehen, macht das Ergebnis am meisten besser';

  @override
  String temperatureHint(String value) {
    return 'z. B. $value';
  }

  @override
  String get temperatureInvalid => 'Wert zwischen 34 und 42 °C';

  @override
  String get disturbed => 'Messung gestört';

  @override
  String get disturbedSub =>
      'Krank, Alkohol, kurz oder schlecht geschlafen, andere Uhrzeit';

  @override
  String get mucus => 'Zervixschleim';

  @override
  String get mucusSub => 'Glasig und dehnbar heißt: Eisprung ist nah';

  @override
  String get mucusUnknown => 'Nicht beobachtet';

  @override
  String get mucusDry => 'Trocken / nichts';

  @override
  String get mucusCreamy => 'Feucht / cremig';

  @override
  String get mucusEggwhite => 'Glasig / dehnbar / flüssig';

  @override
  String get lh => 'Ovulationstest (LH)';

  @override
  String get lhSub => 'Teststreifen mit Urin';

  @override
  String get lhNone => 'Kein Test';

  @override
  String get lhNegative => 'Negativ';

  @override
  String get lhPositive => 'Positiv';

  @override
  String get bleeding => 'Blutung';

  @override
  String get bleedingNone => 'Keine';

  @override
  String get bleedingSpotting => 'Schmierblutung';

  @override
  String get bleedingLight => 'Leicht';

  @override
  String get bleedingMedium => 'Mittel';

  @override
  String get bleedingHeavy => 'Stark';

  @override
  String get pain => 'Schmerzen';

  @override
  String get painNone => 'Keine';

  @override
  String get painLight => 'Leicht';

  @override
  String get painMedium => 'Mittel';

  @override
  String get painStrong => 'Stark';

  @override
  String get sexNone => 'Keiner';

  @override
  String get sexProtected => 'Geschützt';

  @override
  String get sexUnprotected => 'Ungeschützt';

  @override
  String get morningAfter =>
      'Ungeschützt an einem roten Tag: Die „Pille danach“ wirkt umso besser, je früher sie genommen wird, je nach Wirkstoff bis 3 oder 5 Tage danach. Die Apotheke berät.';

  @override
  String get note => 'Notiz';

  @override
  String get evaluation => 'Auswertung';

  @override
  String get typical => 'Typisch';

  @override
  String get shortest => 'Kürzester';

  @override
  String get longest => 'Längster';

  @override
  String learned(int n) {
    return 'Angelernt. Gerechnet wird mit den letzten $n Zyklen (höchstens 12).';
  }

  @override
  String learning(int n, int total) {
    return 'Lernphase: $n von $total Zyklen.';
  }

  @override
  String calendarRed(int from, int to) {
    return 'Rot nach Kalender: Zyklustag $from bis $to.';
  }

  @override
  String get strictActive => 'Strenger Modus: Grün nur nach Temperatur.';

  @override
  String get chartTitle => 'Temperatur in diesem Zyklus';

  @override
  String get chartEmpty =>
      'Noch keine Kurve. Mit einem Basalthermometer (zwei Nachkommastellen) jeden Morgen messen und eintragen.';

  @override
  String riseConfirmed(int n) {
    return 'Anstieg bestätigt an Zyklustag $n.';
  }

  @override
  String get riseMissing => 'Noch kein bestätigter Anstieg.';

  @override
  String get history => 'Verlauf';

  @override
  String get historyEmpty => 'Noch keine Periode eingetragen.';

  @override
  String since(String date) {
    return 'ab $date';
  }

  @override
  String running(int n) {
    return 'läuft, Tag $n';
  }

  @override
  String rowBleeding(int n) {
    String _temp0 = intl.Intl.pluralLogic(
      n,
      locale: localeName,
      other: 'Blutung $n Tage',
      one: 'Blutung 1 Tag',
    );
    return '$_temp0';
  }

  @override
  String rowOvulation(int n) {
    return 'Eisprung gemessen um Tag $n';
  }

  @override
  String get rowOdd => 'ungewöhnliche Länge, fehlt ein Eintrag?';

  @override
  String get fact1Title => 'Rot sind mehr Tage, als man denkt';

  @override
  String get fact1Text =>
      'Fruchtbar sind rund 6 Tage pro Zyklus: Spermien überleben bis zu 5 Tage, die Eizelle etwa einen halben bis einen Tag. Den genauen Tag kennt vorher niemand, deshalb braucht es davor und danach Reserve.';

  @override
  String get fact2Title => 'Der Kalender allein ist nicht sehr sicher';

  @override
  String get fact2Text =>
      'Bei einer vergleichbaren Kalendermethode (Standard Days) werden im Alltag etwa 13 von 100 Frauen im ersten Jahr schwanger. Auch bei fehlerfreier Anwendung sind es rund 5.';

  @override
  String get fact3Title => 'Temperatur macht den Unterschied';

  @override
  String get fact3Text =>
      'Mit täglicher Basaltemperatur und Zervixschleim, nach festen Regeln gelernt (Sensiplan), sind es im Alltag unter 2 von 100. Ohne Temperatur gibt es nach 6 Zyklen grüne Tage nach Kalender. Sobald ihr messt, entscheidet nach dem Eisprung die Temperatur über Grün. Am sichersten ist der strenge Modus unter „Mehr“: Dann zählt nur die Temperatur.';

  @override
  String get fact4Title => 'Wann die Regeln nicht gelten';

  @override
  String get fact4Text =>
      'Nach einer Geburt oder Fehlgeburt und in der Stillzeit, bis die Zyklen wieder regelmäßig sind, nach Absetzen von Pille oder Hormonspirale, Wechseljahre, stark schwankende Zyklen, manche Medikamente und Erkrankungen. Wird deutlich mehr oder weniger gestillt, kann sich der Eisprung verschieben.';

  @override
  String get fact5Title => 'Ohne Gewähr';

  @override
  String get fact5Text =>
      'Diese App ist ein privates Hilfsmittel und kein geprüftes Medizinprodukt. Sie garantiert keine Verhütung und schützt nicht vor Infektionen. An roten Tagen und im Zweifel verhüten.';

  @override
  String get language => 'Sprache';

  @override
  String get languageSystem => 'Wie am Handy';

  @override
  String get goodToKnow => 'Gut zu wissen';

  @override
  String get strictTitle => 'Strenger Modus';

  @override
  String get strictSub =>
      'Grün nur nach bestätigtem Temperaturanstieg, nie allein nach Kalender.';

  @override
  String get strictOffTitle => 'Strengen Modus ausschalten?';

  @override
  String get strictOffText =>
      'Dann werden Tage auch allein nach Kalender grün. Das ist deutlich unsicherer: Bei vergleichbaren Kalendermethoden werden im Alltag etwa 13 von 100 Frauen pro Jahr schwanger.';

  @override
  String get turnOff => 'Ausschalten';

  @override
  String get specialTitle => 'Besondere Situation';

  @override
  String get specialSub =>
      'Stillzeit oder nach einer Geburt, solange die Zyklen noch nicht regelmäßig sind, hormonelle Verhütung aktuell oder vor Kurzem abgesetzt, Wechseljahre. Dann bleibt alles rot, bis du es ausschaltest.';

  @override
  String get twoPhones => 'Zwei Handys';

  @override
  String get twoPhonesText =>
      'Die Einträge beider Handys werden zusammengeführt. Wurde auf beiden dasselbe geändert, gilt die neuere Änderung.';

  @override
  String get homeSync => 'Automatisch im Heimnetz';

  @override
  String get showQr => 'Daten als QR-Code zeigen';

  @override
  String get scanQr => 'QR-Code scannen';

  @override
  String get backup => 'Sicherung';

  @override
  String get backupText =>
      'Datei und Text enthalten alle Einträge, unverschlüsselt. Nur für dich aufbewahren.';

  @override
  String get shareData => 'Als Text teilen';

  @override
  String get shareSubject => 'Cycle Tracker Daten';

  @override
  String get pasteData => 'Text einfügen';

  @override
  String get fromClipboard => 'Aus Zwischenablage';

  @override
  String get merge => 'Zusammenführen';

  @override
  String get replace => 'Ersetzen';

  @override
  String get replaceTitle => 'Alle Daten ersetzen?';

  @override
  String get replaceText =>
      'Alle Einträge werden so wie in der Sicherung. Das gilt auch für ein verbundenes zweites Handy.';

  @override
  String get dataTaken => 'Daten übernommen.';

  @override
  String get dataSame => 'Es war schon alles aktuell.';

  @override
  String get dataInvalid => 'Das sind keine Daten aus dem Cycle Tracker.';

  @override
  String get deleteAll => 'Alle Daten löschen';

  @override
  String get deleteAllTitle => 'Alle Daten löschen?';

  @override
  String get deleteAllText =>
      'Alle Einträge auf diesem Handy werden endgültig gelöscht und die Verbindung zum Heimserver getrennt. Das andere Handy und der Server behalten ihre Daten.';

  @override
  String get qrHint =>
      'Am anderen Handy: Mehr > QR-Code scannen. Über diesen Code halten, bis alles übertragen ist. Danach Rollen tauschen, dann haben beide alles.';

  @override
  String qrPart(int i, int n) {
    return 'Code $i von $n';
  }

  @override
  String get scanHint => 'Kamera auf den Code am anderen Handy richten.';

  @override
  String scanProgress(int done, int n) {
    return '$done von $n Teilen';
  }

  @override
  String get scanFailed => 'Das hat nicht geklappt. Bitte noch einmal scannen.';

  @override
  String get cameraFailed =>
      'Kein Zugriff auf die Kamera. In den Handy-Einstellungen für Cycle Tracker erlauben.';

  @override
  String get connected => 'Mit dem Heimserver verbunden.';

  @override
  String get syncIntro =>
      'Beide Handys bleiben automatisch gleich, solange sie im WLAN zu Hause sind. Dafür muss das kleine Server-Programm aus dem Ordner „server“ auf GitHub auf einem Rechner zu Hause laufen. Alles ist verschlüsselt, der Server kann nichts lesen.';

  @override
  String get syncScan => 'Verbindungscode vom anderen Handy scannen';

  @override
  String get syncOrEnter => 'Oder beim ersten Handy eingeben:';

  @override
  String get syncAddress => 'Adresse des Servers';

  @override
  String get syncAddressInvalid => 'Das ist keine gültige Adresse';

  @override
  String get syncPassphrase => 'Passphrase';

  @override
  String get syncPassphraseShort => 'Mindestens 8 Zeichen';

  @override
  String get syncConnect => 'Verbinden';

  @override
  String get syncNow => 'Jetzt abgleichen';

  @override
  String get syncShowCode => 'Zweites Handy verbinden';

  @override
  String get syncCodeHint =>
      'Am anderen Handy: Mehr > QR-Code scannen. Der Code enthält den Schlüssel zu allen Daten, also niemandem schicken.';

  @override
  String get syncDisconnect => 'Verbindung trennen';

  @override
  String get syncDisconnectText =>
      'Dieses Handy behält dann seine Daten, gleicht aber nicht mehr ab.';

  @override
  String get syncRunning => 'Gleicht ab …';

  @override
  String syncOk(String time) {
    return 'Abgeglichen um $time';
  }

  @override
  String get syncNever => 'Noch nicht abgeglichen';

  @override
  String get syncUnreachable => 'Heimserver nicht erreichbar';

  @override
  String get syncWrongPassphrase => 'Der Server lehnt die Passphrase ab';

  @override
  String get syncUnreadable => 'Die Daten am Server sind nicht lesbar';

  @override
  String get syncProtocol => 'An der Adresse läuft kein Cycle-Tracker-Server';

  @override
  String get syncConflict =>
      'Das andere Handy gleicht gerade ab, gleich noch einmal';

  @override
  String get introText =>
      'Grün heißt unfruchtbar, Rot heißt: Eine Schwangerschaft ist möglich.';

  @override
  String get introCheck =>
      'Gelesen. Mir ist klar, dass die App keine sichere Verhütung garantiert.';

  @override
  String get pastPeriods => 'Bisherige Perioden';

  @override
  String get pastPeriodsText =>
      'Trag den ersten Blutungstag der letzten Perioden ein, so viele du sicher weißt. Je mehr, desto besser die Prognose. Bitte nicht raten: Falsche Daten sind schlechter als keine.';

  @override
  String get fromOtherPhone => 'Vom anderen Handy übernehmen';

  @override
  String get remove => 'Entfernen';

  @override
  String get firstDayOfPeriod => 'Erster Tag einer Periode';

  @override
  String get addLastPeriod => 'Letzte Periode eintragen';

  @override
  String get addEarlierPeriod => 'Frühere Periode eintragen';

  @override
  String get enterLater => 'Später eintragen';

  @override
  String get letsGo => 'Los geht’s';

  @override
  String get ovulationPain => 'Eisprungschmerz';

  @override
  String get ovulationPainSub =>
      'Ziehen im Unterbauch rund um den Eisprung, oft auf einer Seite. Macht nur Tage rot, nie grün';

  @override
  String rowOvulationPain(String days) {
    return 'Eisprungschmerz: Tag $days';
  }

  @override
  String get legendFertile => 'am fruchtbarsten (geschätzt)';

  @override
  String get unusualCycle => 'Ungewöhnlicher Zyklus';

  @override
  String get unusualTitle => 'Diesen Zyklus als ungewöhnlich markieren?';

  @override
  String get unusualText =>
      'Für Krankheit, viel Stress, eine große Reise oder wenn deutlich mehr oder weniger gestillt wird. Der Eisprung kann sich dann verschieben. In diesem Zyklus gibt es Grün nur noch nach bestätigtem Temperaturanstieg.';

  @override
  String get unusualMark => 'Markieren';

  @override
  String get reasonUnusual =>
      'Dieser Zyklus ist als ungewöhnlich markiert. Grün gibt es nur nach bestätigtem Temperaturanstieg.';

  @override
  String get hintUnusual =>
      'Dieser Zyklus ist als ungewöhnlich markiert, der Kalender gibt daher kein Grün. Rückgängig machen: im Kalender auf einen Tag dieses Zyklus tippen.';

  @override
  String get rowUnusual => 'als ungewöhnlich markiert';

  @override
  String get thisPhone => 'Nur dieses Handy';

  @override
  String get reminders => 'Erinnerungen';

  @override
  String get remindPeriod => 'An die Periode erinnern';

  @override
  String get remindPeriodSub =>
      'Um 19 Uhr am erwarteten Tag, dann 2 und 5 Tage später, falls nichts eingetragen ist';

  @override
  String get remindTemperature => 'Ans Messen erinnern';

  @override
  String get remindTemperatureSub =>
      'Jeden Morgen zu einer Uhrzeit, die du wählst';

  @override
  String remindAt(String time) {
    return 'Jeden Tag um $time';
  }

  @override
  String get remindDenied =>
      'Benachrichtigungen sind nicht erlaubt. In den Handy-Einstellungen für Cycle Tracker einschalten.';

  @override
  String get notifyPeriod => 'Gibt es etwas einzutragen?';

  @override
  String get notifyTemperature =>
      'Guten Morgen! Bitte den Wert von heute eintragen.';

  @override
  String get lockTitle => 'App-Sperre';

  @override
  String get lockSub => 'Öffnen nur mit eigener PIN';

  @override
  String get lockReason => 'Cycle Tracker entsperren';

  @override
  String get fingerprint => 'Fingerabdruck';

  @override
  String unlockWith(String method) {
    return 'Entsperren mit $method';
  }

  @override
  String get unlockWithSub => 'Die PIN funktioniert immer zusätzlich';

  @override
  String get usePin => 'PIN eingeben';

  @override
  String get pinEnter => 'PIN eingeben';

  @override
  String get pinNew => 'PIN mit 4 Ziffern wählen';

  @override
  String get pinRepeat => 'PIN noch einmal eingeben';

  @override
  String get pinMismatch =>
      'Die beiden PINs waren verschieden. Bitte noch einmal von vorn.';

  @override
  String get pinWrong => 'Falsche PIN';

  @override
  String pinWait(String time) {
    return 'Zu viele Versuche. Ab $time geht es wieder.';
  }

  @override
  String get pinForgot =>
      'Gut merken. Wenn du die PIN vergisst und auch die Biometrie nicht geht, muss die App neu installiert werden. Die Daten kommen dann nur vom zweiten Handy oder vom Heimserver zurück.';

  @override
  String get saveFile => 'Als Datei speichern';

  @override
  String get openFile => 'Datei importieren';

  @override
  String get fileSaved => 'Datei gespeichert.';

  @override
  String get fileNotSaved =>
      'Die Datei konnte nicht gespeichert werden. Bitte einen anderen Ort wählen.';

  @override
  String fileContent(int periods, int days) {
    return 'Perioden: $periods\nTage mit Einträgen: $days';
  }

  @override
  String get syncDone => 'Abgeglichen.';

  @override
  String get syncAway =>
      'Nicht abgeglichen: Heimserver nicht erreichbar. Bist du im WLAN zu Hause?';

  @override
  String get wholePeriod => 'Für die ganze Periode';

  @override
  String get wholePeriodSub =>
      'Gilt für Blutung und Schmerzen. Ausschalten, wenn nur dieser Tag anders war.';
}
