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
  String get meaningConfirmed =>
      'Wahrscheinlich unfruchtbar, per Temperatur bestätigt';

  @override
  String get meaningCalendar => 'Laut Kalender wahrscheinlich unfruchtbar';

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
      'Der Temperaturanstieg ist bestätigt, der Eisprung ist also wahrscheinlich vorbei. Ohne Garantie.';

  @override
  String get reasonTempDropped =>
      'Die Temperatur ist wieder gefallen. Rot, bis sie wieder höher ist.';

  @override
  String get reasonLongerThanAll =>
      'Der Zyklus ist länger als alle bisherigen. Der Eisprung kann sich verschoben haben.';

  @override
  String get reasonCalendarAfter =>
      'Laut Kalender ist der Eisprung wahrscheinlich vorbei. Gemessen wurde er nicht. Ohne Garantie.';

  @override
  String get reasonCalendarBefore =>
      'Früher Zyklustag, laut Kalender noch vor der fruchtbaren Zeit. Ohne Garantie.';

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
  String get legendGreen => 'wahrscheinlich unfruchtbar';

  @override
  String get legendRed => 'fruchtbar möglich';

  @override
  String get legendForecast => 'blass = Prognose';

  @override
  String get legendNone => 'keine Aussage';

  @override
  String get legendMeasured => 'Eisprung bestätigt';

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
  String morningAfter(String day, String three, String until) {
    return 'Ohne sicheren Schutz an einem roten Tag ($day): Die „Pille danach“ ist je nach Wirkstoff bis $three oder $until möglich. Je früher, desto besser, sie wirkt nur vor dem Eisprung. Die Apotheke berät. Stillen bitte dazusagen.';
  }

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
  String get fact2Title => 'Der Kalender ist eine schwache Methode';

  @override
  String get fact2Text =>
      'Im ersten Jahr werden im Alltag von 100 Frauen schwanger: ohne Verhütung etwa 85, mit einer vergleichbaren Kalendermethode (Standard Days) 13, mit der Pille 7, mit einer Spirale unter 1. Auch bei fehlerfreier Anwendung sind es mit der Kalendermethode rund 5.';

  @override
  String get fact3Title => 'Temperatur macht den Unterschied';

  @override
  String get fact3Text =>
      'Mit täglicher Basaltemperatur und Zervixschleim, nach festen Regeln gelernt (Sensiplan), sind es im Alltag unter 2 von 100. Diese App ist nicht Sensiplan, und niemand hat untersucht, wie sicher sie ist. Ohne Temperatur gibt es nach 6 Zyklen grüne Tage nach Kalender. Sobald ihr messt, entscheidet nach dem Eisprung die Temperatur über Grün. Am sichersten ist der strenge Modus unter „Mehr“: Dann zählt nur die Temperatur.';

  @override
  String get fact4Title => 'Wann die Regeln nicht gelten';

  @override
  String get fact4Text =>
      'Nach einer Geburt oder Fehlgeburt und in der Stillzeit, bis die Zyklen wieder regelmäßig sind, nach Absetzen von Pille oder Hormonspirale, Wechseljahre, stark schwankende Zyklen, manche Medikamente und Erkrankungen. Wird deutlich mehr oder weniger gestillt, kann sich der Eisprung verschieben.';

  @override
  String get fact5Title => 'Keine Gewähr, keine Haftung';

  @override
  String get fact5Text =>
      'Keine wirksame Verhütungsmethode, nur besser als nichts. Diese App ist ein Hobbyprojekt und kein Medizinprodukt. Weder Ärzte noch Behörden noch eine Studie haben sie geprüft. Sie kann falsch liegen. Benutzung auf eigenes Risiko: ohne Gewähr und, soweit gesetzlich zulässig, ohne Haftung, auch nicht für eine Schwangerschaft. Sie schützt nicht vor Infektionen. Wer nicht schwanger werden will, sollte eine bewährte Methode nutzen und ärztlich oder in der Apotheke nachfragen.';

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
  String get twoPhones => 'Mehrere Handys';

  @override
  String get twoPhonesText =>
      'Die Einträge aller Handys werden zusammengeführt. Wurde auf mehreren dasselbe geändert, gilt die neueste Änderung.';

  @override
  String get homeSync => 'Automatisch abgleichen';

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
      'Alle Einträge werden so wie in der Sicherung. Das gilt auch für alle verbundenen Handys.';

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
      'Alle Einträge auf diesem Handy werden endgültig gelöscht und die Verbindung zum Heimserver getrennt. Die anderen Handys und der Server behalten ihre Daten.';

  @override
  String get qrHint =>
      'Am anderen Handy: Mehr > Mehrere Handys > QR-Code scannen. Über diesen Code halten, bis alles übertragen ist. Danach Rollen tauschen, dann haben beide alles.';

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
      'Alle Handys bleiben automatisch gleich, solange die App offen ist: zu Hause über das WLAN und, wenn du eine Adresse dafür einträgst, auch unterwegs. Dafür muss das kleine Server-Programm aus dem Ordner „server“ auf GitHub auf einem Rechner zu Hause laufen. Alles ist verschlüsselt, weder der Server noch jemand auf dem Weg dorthin kann etwas lesen.';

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
  String get syncShowCode => 'Weiteres Handy verbinden';

  @override
  String get syncCodeHint =>
      'Am anderen Handy: Mehr > Mehrere Handys > QR-Code scannen. Der Code enthält den Schlüssel zu allen Daten, also niemandem schicken.';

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
  String get syncPublic => 'Adresse für unterwegs';

  @override
  String get syncPublicOptional => 'Adresse für unterwegs (optional)';

  @override
  String get syncPublicNone => 'Nicht eingerichtet, Abgleich nur zu Hause';

  @override
  String get syncPublicText =>
      'Ein Tunnel, zum Beispiel von Cloudflare, führt von dieser Adresse zu deinem Server zu Hause. Zu Hause verbindet sich die App weiterhin direkt. Leer lassen, um nur zu Hause abzugleichen.';

  @override
  String get syncRefused =>
      'Die Adresse für unterwegs kennt dieses Handy nicht. Prüfe Adresse und Passphrase.';

  @override
  String get syncNoWay =>
      'Server nicht erreichbar, weder zu Hause noch unterwegs';

  @override
  String syncOkAway(String time) {
    return 'Abgeglichen um $time, von unterwegs';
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
      'Ein anderes Handy gleicht gerade ab, gleich noch einmal';

  @override
  String get introWeak =>
      'Keine wirksame Verhütungsmethode, nur besser als nichts.';

  @override
  String get introText =>
      'Grün heißt: nach den Regeln wahrscheinlich unfruchtbar. Rot heißt: Eine Schwangerschaft ist möglich.';

  @override
  String get introCheck =>
      'Gelesen. Mir ist klar, dass das eine schwache Methode ist, nur besser als nichts, und dass ein grüner Tag falsch sein kann.';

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
  String get setCalculation => 'Berechnung';

  @override
  String get setSafety => 'Sicherheit';

  @override
  String get setLook => 'Darstellung und Sprache';

  @override
  String get setAbout => 'Über die App';

  @override
  String appVersion(String version) {
    return 'Version $version';
  }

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
  String get pinNew => 'PIN wählen';

  @override
  String get pinDone => 'Fertig';

  @override
  String get pinChange => 'PIN ändern';

  @override
  String get pinChangeSub => '4 oder 6 Ziffern';

  @override
  String get pinChanged => 'Die neue PIN gilt ab jetzt';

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
      'Gut merken. Wenn du die PIN vergisst und auch die Biometrie nicht geht, muss die App neu installiert werden. Die Daten kommen dann nur von einem anderen Handy oder vom Heimserver zurück.';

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
      'Nicht abgeglichen: Heimserver nicht erreichbar. Außer Haus braucht es eine Adresse für unterwegs, siehe „Automatisch abgleichen“.';

  @override
  String get wholePeriod => 'Für die ganze Periode';

  @override
  String get wholePeriodSub =>
      'Gilt für Blutung und Schmerzen. Ausschalten, wenn nur dieser Tag anders war.';

  @override
  String get usualTitle => 'Übliche Zykluslänge';

  @override
  String get usualUnknown => 'Nicht angegeben, geschätzt wird mit 28 Tagen';

  @override
  String usualValue(int shortest, int longest, int typical) {
    return '$shortest bis $longest, meist $typical Tage';
  }

  @override
  String get usualText =>
      'Wie du es von früher kennst, in Tagen vom ersten Tag einer Periode bis zum ersten Tag der nächsten. Verbessert am Anfang die Schätzung. Nach 6 eingetragenen Zyklen nimmt die App dafür nur noch die eigenen Daten. Grün wird dadurch nie ein Tag.';

  @override
  String get usualShortest => 'Kürzeste';

  @override
  String get usualMostly => 'Meist';

  @override
  String get usualLongest => 'Längste';

  @override
  String less(String what) {
    return '$what: ein Tag weniger';
  }

  @override
  String moreOf(String what) {
    return '$what: ein Tag mehr';
  }

  @override
  String get hintShort =>
      'Bei kurzen Zyklen kann der Eisprung schon gleich nach oder sogar während der Periode kommen. Der Kalender kann dann kaum grüne Tage geben, das geht nur mit Temperatur.';

  @override
  String get statistics => 'Statistik';

  @override
  String get lengthChart => 'Länge der letzten Zyklen in Tagen';

  @override
  String get testTitle => 'Schwangerschaftstest';

  @override
  String testText(String day, String test) {
    return 'Letzter Sex ohne sicheren Schutz in diesem Zyklus: $day\nBleibt die Periode aus, ist ein Test ab $test verlässlich.';
  }

  @override
  String get regularYes => 'Regelmäßige Zyklen';

  @override
  String get regularSomewhat => 'Leicht schwankende Zyklen';

  @override
  String get regularNo => 'Stark schwankende Zyklen';

  @override
  String regularText(int n, int year) {
    String _temp0 = intl.Intl.pluralLogic(
      n,
      locale: localeName,
      other: 'Kürzester und längster Zyklus liegen $n Tage auseinander.',
      one: 'Kürzester und längster Zyklus liegen 1 Tag auseinander.',
      zero: 'Alle Zyklen waren gleich lang.',
    );
    return '$_temp0 Das sind etwa $year Perioden im Jahr.';
  }

  @override
  String get predictionTitle => 'Vorhersage der nächsten Periode';

  @override
  String predictionText(String days) {
    return 'Lag bisher im Schnitt $days Tage daneben.';
  }

  @override
  String bleedingAverage(String days) {
    return 'Im Schnitt $days Tage';
  }

  @override
  String bleedingUsual(String strength) {
    return 'Blutung meist: $strength';
  }

  @override
  String painUsual(String strength) {
    return 'Schmerzen meist: $strength';
  }

  @override
  String get bleedingLong =>
      'Mehr als 8 Tage sind lang, besser ärztlich abklären lassen.';

  @override
  String ovulationSame(int day, int count) {
    return 'Immer an Zyklustag $day ($count gemessene Zyklen)';
  }

  @override
  String ovulationRange(int first, int last, int count) {
    return 'Zwischen Zyklustag $first und $last ($count gemessene Zyklen)';
  }

  @override
  String lutealText(String days) {
    return 'Von dort bis zur nächsten Periode: im Schnitt $days Tage';
  }

  @override
  String painMatch(int close, int count) {
    return 'In $close von $count gemessenen Zyklen höchstens einen Tag neben dem Eisprung.';
  }

  @override
  String get laterTitle => 'Kommt noch dazu:';

  @override
  String get laterRegular => 'Regelmäßigkeit (ab 3 Zyklen)';

  @override
  String get laterBleeding => 'Dauer der Blutung (ab 2 beendeten Perioden)';

  @override
  String get laterOvulation => 'Eisprung (ab 2 Zyklen mit Temperatur)';

  @override
  String get didYouKnow => 'Wusstest du?';

  @override
  String get nextFact => 'Noch etwas';

  @override
  String get know1 => 'Nur etwa jeder achte Zyklus dauert genau 28 Tage.';

  @override
  String get know2 =>
      'Ist ein Zyklus länger oder kürzer, liegt das meist an der Zeit vor dem Eisprung. Die Zeit danach ist gleichmäßiger.';

  @override
  String get know3 =>
      'Nach dem Eisprung steigt die Körpertemperatur um etwa 0,2 bis 0,5 °C. Deshalb zeigt Messen, dass der Eisprung vorbei ist.';

  @override
  String get know4 =>
      'Nach einer Geburt kann der Eisprung schon vor der ersten Periode kommen. Eine Schwangerschaft ist also auch ohne Periode möglich.';

  @override
  String get know5 =>
      'Bei kurzen Zyklen können die fruchtbaren Tage schon während der Periode beginnen.';

  @override
  String get know6 =>
      'Rausziehen allein ist nicht sehr sicher: Im Alltag werden damit etwa 20 von 100 Paaren innerhalb eines Jahres schwanger.';

  @override
  String bleedingLast(String strength) {
    return 'Blutung zuletzt: $strength';
  }

  @override
  String painLast(String strength) {
    return 'Schmerzen zuletzt: $strength';
  }

  @override
  String get funFacts => 'Fun Facts';

  @override
  String get funSexNone => 'Noch nichts eingetragen';

  @override
  String funSexMonth(int n) {
    String _temp0 = intl.Intl.pluralLogic(
      n,
      locale: localeName,
      other: 'Diesen Monat an $n Tagen',
      one: 'Diesen Monat an 1 Tag',
      zero: 'Diesen Monat noch nicht',
    );
    return '$_temp0';
  }

  @override
  String funSexAverage(String n) {
    return 'Im Schnitt an $n Tagen im Monat';
  }

  @override
  String funSexWeekday(String day) {
    return 'Am häufigsten am $day';
  }

  @override
  String funPeriodDays(int days, int n) {
    String _temp0 = intl.Intl.pluralLogic(
      n,
      locale: localeName,
      other: '$n Zyklen',
      one: '1 Zyklus',
    );
    return '$days Tage Periode in $_temp0 eingetragen';
  }

  @override
  String funPeriodWeekday(String day) {
    return 'Beginnt am häufigsten am $day';
  }

  @override
  String get read => 'Gelesen';

  @override
  String get sexWithdrawal => 'Rausziehen';

  @override
  String hintLate(int n) {
    String _temp0 = intl.Intl.pluralLogic(
      n,
      locale: localeName,
      other: 'Die Periode ist seit $n Tagen überfällig (geschätzt).',
      one: 'Die Periode ist seit 1 Tag überfällig (geschätzt).',
    );
    return '$_temp0 War sie schon da, trag sie nach.';
  }

  @override
  String testFrom(String day) {
    return 'Ein Schwangerschaftstest ist ab $day verlässlich.';
  }

  @override
  String get testNow => 'Ein Schwangerschaftstest ist jetzt verlässlich.';

  @override
  String get testUnknown =>
      'Ein Schwangerschaftstest ist ab 3 Wochen nach dem letzten Sex ohne sicheren Schutz verlässlich.';

  @override
  String phaseNow(String phase) {
    return 'Gerade: $phase';
  }

  @override
  String get phaseEstimated => 'Nach dem Kalender geschätzt, nicht gemessen.';

  @override
  String get infoMenstruation =>
      'Die Gebärmutterschleimhaut wird abgestoßen, das ist die Blutung. Östrogen und Progesteron sind niedrig, Krämpfe und Müdigkeit sind häufig. Gleichzeitig reifen schon neue Eizellen heran.';

  @override
  String get infoFollicular =>
      'Eine Eizelle reift heran und das Östrogen steigt. Die Gebärmutterschleimhaut baut sich wieder auf. Viele haben jetzt mehr Energie.';

  @override
  String get infoFertile =>
      'Der Eisprung steht bevor. Der Schleim wird oft klar und dehnbar, Spermien können darin bis zu 5 Tage überleben. Jetzt ist eine Schwangerschaft am wahrscheinlichsten.';

  @override
  String get infoOvulation =>
      'Eine Eizelle verlässt den Eierstock und ist etwa 12 bis 24 Stunden befruchtbar. Manche spüren dabei ein Ziehen im Unterbauch.';

  @override
  String get infoLuteal =>
      'Nach dem Eisprung steigt das Progesteron und bereitet die Gebärmutter auf eine mögliche Schwangerschaft vor. Dadurch steigt auch die Körpertemperatur. Müdigkeit und empfindliche Brüste sind möglich.';

  @override
  String get infoLutealEnd =>
      'Die Periode rückt näher. Ohne Schwangerschaft sinken Progesteron und Östrogen, das löst die Blutung aus. Stimmungsschwankungen, Ziehen im Bauch oder Heißhunger sind jetzt häufig.';

  @override
  String get reportButton => 'PDF für den Arztbesuch';

  @override
  String get reportSub =>
      'Zyklen, Blutung, Schmerzen und Eisprung auf einer Seite. Ohne Sex und Notizen.';

  @override
  String get reportTitle => 'Zyklusübersicht';

  @override
  String reportDate(String date) {
    return 'Stand $date';
  }

  @override
  String get reportName => 'Name';

  @override
  String get reportLength => 'Zykluslänge';

  @override
  String reportLengthValue(int typical, int shortest, int longest, int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count Zyklen',
      one: '1 Zyklus',
    );
    return 'typisch $typical Tage, $shortest bis $longest ($_temp0)';
  }

  @override
  String get reportStart => 'Beginn';

  @override
  String get reportCycle => 'Zyklus';

  @override
  String get reportStrength => 'Blutung';

  @override
  String get reportOvulation => 'Eisprung (gemessen)';

  @override
  String reportDay(int n) {
    return 'Tag $n';
  }

  @override
  String get reportRemark => 'Anmerkung';

  @override
  String get reportFooter =>
      'Eigene Einträge aus der App Cycle Tracker, ohne Gewähr. Blutung und Schmerzen: stärkster Eintrag der Periode.';

  @override
  String get uploads => 'Letzte Uploads';

  @override
  String get uploadsText =>
      'Höchstens die letzten 5. Ein Handy lädt nur hoch, wenn dort etwas geändert wurde. Was geändert wurde, ist verschlüsselt, das kann der Server nicht anzeigen.';

  @override
  String get uploadsOldServer =>
      'Dafür braucht der Heimserver ein Update: install.sh aus dem Ordner „server“ noch einmal ausführen.';

  @override
  String get updates => 'Updates';

  @override
  String updateNever(String version) {
    return 'Du hast Version $version.';
  }

  @override
  String updateNone(String version, String date, String time) {
    return 'Du hast Version $version. Keine neuere gefunden (geprüft am $date, $time).';
  }

  @override
  String get updateCheck => 'Jetzt suchen';

  @override
  String get updateChecking => 'Suche läuft…';

  @override
  String updateFound(String version) {
    return 'Version $version ist da';
  }

  @override
  String updateFoundText(String version) {
    return 'Du hast $version. Deine Einträge bleiben erhalten. Bitte alle Handys aktualisieren.';
  }

  @override
  String get updateAndroid =>
      'Android fragt vor der Installation noch einmal nach. Beim ersten Mal musst du Cycle Tracker das Installieren erlauben.';

  @override
  String updateNow(int size) {
    return 'Aktualisieren ($size MB)';
  }

  @override
  String get updateLater => 'Später';

  @override
  String get updateNews => 'Was ist neu';

  @override
  String updateLoading(int percent) {
    return 'Wird geladen… $percent %';
  }

  @override
  String get updateOffline =>
      'GitHub ist gerade nicht erreichbar. Bitte später noch einmal versuchen.';

  @override
  String get updateDamaged =>
      'Die geladene Datei ist nicht die veröffentlichte. Sie wurde gelöscht und nicht installiert.';

  @override
  String get updateInstallFailed =>
      'Die Installation konnte nicht geöffnet werden. Du kannst das Update auch auf GitHub herunterladen.';

  @override
  String get updateAuto => 'Automatisch suchen';

  @override
  String get updateAutoSub =>
      'Bei GitHub, solange die App offen ist. Deine Einträge werden nicht gesendet. Wann installiert wird, entscheidest du.';

  @override
  String get updateIos =>
      'Es öffnet sich die Version auf GitHub. Dort die IPA laden und wie bisher installieren.';

  @override
  String get updateOpen => 'Auf GitHub öffnen';

  @override
  String get updateBrowserFailed => 'Der Browser konnte nicht geöffnet werden.';

  @override
  String get updateInstall => 'Jetzt installieren';

  @override
  String get updateLeave =>
      'Du kannst diese Seite verlassen. Wechselst du die App, geht es beim Zurückkommen weiter.';

  @override
  String get close => 'Schließen';

  @override
  String get log => 'Protokoll';

  @override
  String get logSub =>
      'Für die Fehlersuche. Nur Technisches, nie deine Einträge. Bleibt auf diesem Handy, bis du es kopierst oder teilst.';

  @override
  String get logEmpty => 'Noch nichts da.';

  @override
  String get copy => 'Kopieren';

  @override
  String get copied => 'Kopiert';

  @override
  String get share => 'Teilen';

  @override
  String get look => 'Darstellung';

  @override
  String get lookLight => 'Hell';

  @override
  String get lookDark => 'Dunkel';

  @override
  String get accent => 'Farbe';

  @override
  String get accentSub => 'Rote und grüne Tage behalten immer ihre Farben.';

  @override
  String accentName(String name) {
    String _temp0 = intl.Intl.selectLogic(
      name,
      {
        'rose': 'Rosenrot',
        'plum': 'Pflaume',
        'violet': 'Violett',
        'blue': 'Blau',
        'ocean': 'Ozean',
        'copper': 'Kupfer',
        'other': 'Graphit',
      },
    );
    return '$_temp0';
  }

  @override
  String developedBy(String name) {
    return 'Entwickelt von $name';
  }

  @override
  String get reportProblem => 'Problem melden';

  @override
  String get reportHint =>
      'Meldungen sind auf GitHub öffentlich, also bitte keine persönlichen Daten oder Einträge hineinschreiben.';

  @override
  String get donate => 'App unterstützen';

  @override
  String get updateSkip => 'Diese Version auslassen';

  @override
  String get updateBadge => 'Neu';

  @override
  String updateNewest(String version) {
    return '$version ist die neueste Version';
  }

  @override
  String get changesSub => 'Was sich in jeder Version geändert hat';

  @override
  String get changesInstalled => 'Installiert';

  @override
  String get changesEnglish => 'Diese Texte gibt es nur auf Englisch.';

  @override
  String get logTile => 'Für die Fehlersuche, zum Kopieren oder Teilen';

  @override
  String get glassMenu => 'Menü aus Glas';

  @override
  String get glassMenuSub =>
      'Durchsichtig wie Glas. Ausschalten, falls die App ruckelt.';
}
