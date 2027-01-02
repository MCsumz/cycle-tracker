// ignore: unused_import
import 'package:intl/intl.dart' as intl;
import 'app_localizations.dart';

// ignore_for_file: type=lint

/// The translations for Hungarian (`hu`).
class AppLocalizationsHu extends AppLocalizations {
  AppLocalizationsHu([String locale = 'hu']) : super(locale);

  @override
  String get tabToday => 'Ma';

  @override
  String get tabCalendar => 'Naptár';

  @override
  String get tabCycles => 'Ciklusok';

  @override
  String get tabMore => 'Egyéb';

  @override
  String get cancel => 'Mégse';

  @override
  String get save => 'Mentés';

  @override
  String get delete => 'Törlés';

  @override
  String get next => 'Tovább';

  @override
  String days(int n) {
    String _temp0 = intl.Intl.pluralLogic(
      n,
      locale: localeName,
      other: '$n nap',
    );
    return '$_temp0';
  }

  @override
  String get greenDay => 'Zöld nap';

  @override
  String get redDay => 'Piros nap';

  @override
  String get noStatement => 'Nincs adat';

  @override
  String get meaningConfirmed =>
      'Valószínűleg nem termékeny, hőméréssel igazolva';

  @override
  String get meaningCalendar => 'A naptár szerint valószínűleg nem termékeny';

  @override
  String get meaningRed => 'Termékeny lehet – csak védekezéssel';

  @override
  String get meaningNone => 'Kezeld piros napként';

  @override
  String get phaseMenstruation => 'Menstruáció';

  @override
  String get phaseFollicular => 'Follikuláris fázis';

  @override
  String get phaseFertile => 'Termékeny időszak';

  @override
  String get phaseOvulation => 'Peteérés';

  @override
  String get phaseLuteal => 'Luteális fázis';

  @override
  String get reasonNoPeriod => 'Az első beírt menstruáció előtt.';

  @override
  String get reasonSpecial =>
      'Különleges helyzet bekapcsolva (szoptatás, szülés vagy hormonok után): nincsenek zöld napok.';

  @override
  String get reasonTempConfirmed =>
      'A hőmérséklet-emelkedés igazolt, a peteérés tehát valószínűleg lezajlott. Garancia nincs.';

  @override
  String get reasonTempDropped =>
      'A hőmérséklet újra leesett. Piros, amíg ismét magasabb nem lesz.';

  @override
  String get reasonLongerThanAll =>
      'Ez a ciklus hosszabb minden korábbinál. A peteérés eltolódhatott.';

  @override
  String get reasonCalendarAfter =>
      'A naptár szerint a peteérés valószínűleg lezajlott. Mérve nem volt. Garancia nincs.';

  @override
  String get reasonCalendarBefore =>
      'Korai ciklusnap, a naptár szerint még a termékeny időszak előtt. Garancia nincs.';

  @override
  String get reasonStrictNoTemps =>
      'Szigorú mód: zöld csak akkor lesz, ha a peteérés utáni hőmérséklet-emelkedés igazolt.';

  @override
  String get reasonWaiting =>
      'Még hiányzik az igazolt hőmérséklet-emelkedés. Addig piros marad.';

  @override
  String reasonTooFew(int n) {
    return 'Még kevés az adat: zöld napok $n teljes ciklus után vagy hőméréssel lesznek.';
  }

  @override
  String reasonOutside(int min, int max) {
    return 'Egy ciklus $min napnál rövidebb vagy $max napnál hosszabb volt, ezért a naptár nem megbízható.';
  }

  @override
  String get reasonVariable =>
      'A ciklusok túlságosan ingadoznak a naptárhoz. Zöld csak hőméréssel lehet.';

  @override
  String get reasonLateSign =>
      'Az LH-teszt, a méhnyaknyák vagy a peteérési fájdalom későbbi peteérésre utal.';

  @override
  String get reasonEarlySign =>
      'A méhnyaknyák, az LH-teszt vagy a peteérési fájdalom szerint a termékeny idő már elkezdődött.';

  @override
  String get reasonMaybeSpotting =>
      'Az előző vérzés óta 21 napnál kevesebb telt el. Ez köztes vérzés is lehet.';

  @override
  String get reasonPossible => 'Ebben az időszakban terhesség lehetséges.';

  @override
  String get reasonTooFar => 'Túl távoli nap, nem lehet megmondani.';

  @override
  String get reasonForecastVariable =>
      'Előrejelzés: a következő menstruáció kezdetétől függően ez a nap termékeny lehet.';

  @override
  String get reasonForecastOverdue =>
      'A menstruáció késik. Előrejelzés csak a beírása után lesz újra.';

  @override
  String get reasonForecastGreen =>
      'Előrejelzés. Csak akkor érvényes, ha a következő menstruáció a várt időben jön.';

  @override
  String get enterFirst => 'Írd be az utolsó menstruáció első napját.';

  @override
  String get cycleDay => 'Ciklusnap';

  @override
  String cycleDayPhase(int n, String phase) {
    return '$n. ciklusnap · $phase';
  }

  @override
  String get nextPeriod => 'Következő menstruáció';

  @override
  String get ovulationMeasured => 'Peteérés (mért)';

  @override
  String get ovulationEstimated => 'Peteérés (becsült)';

  @override
  String around(String date) {
    return 'kb. $date';
  }

  @override
  String periodLate(int n) {
    String _temp0 = intl.Intl.pluralLogic(
      n,
      locale: localeName,
      other: '$n napja esedékes',
    );
    return '$_temp0';
  }

  @override
  String get periodToday => 'ma várható';

  @override
  String periodIn(int n, String date) {
    String _temp0 = intl.Intl.pluralLogic(
      n,
      locale: localeName,
      other: '$n nap múlva',
      one: 'holnap',
    );
    return '$_temp0, kb. $date';
  }

  @override
  String todayDate(String date) {
    return 'Ma, $date';
  }

  @override
  String get logToday => 'Mai nap beírása';

  @override
  String get periodStarted => 'Megjött a menstruáció';

  @override
  String get periodEnded => 'Vége a menstruációnak';

  @override
  String get firstBleedingDay => 'A vérzés első napja';

  @override
  String get lastBleedingDay => 'A vérzés utolsó napja';

  @override
  String get hintSpecial =>
      'Különleges helyzet bekapcsolva: nincsenek zöld napok. Az „Egyéb” alatt módosítható.';

  @override
  String get hintStrict =>
      'Szigorú mód: a zöld napokhoz bazálhőmérő kell. Mérj minden reggel felkelés előtt, és írd be ide.';

  @override
  String hintTooFew(int n, int total) {
    return 'Tanulás: $n/$total ciklus. Addig zöld nap csak igazolt hőmérséklet-emelkedéssel lehet. Tipp: írd be a naptárba a korábbi menstruációk kezdetét.';
  }

  @override
  String hintLearning(int n, int total) {
    return 'Tanulás: $n/$total ciklus. Addig a biztonság kedvéért több nap piros.';
  }

  @override
  String get hintLongHigh =>
      'A hőmérséklet legalább 18 napja magas. Érdemes terhességi tesztet csinálni.';

  @override
  String hintSpread(int n) {
    return 'A ciklusok $n napot ingadoznak. Ez a naptárhoz önmagában sok. A hőmérés itt egyértelműen jobb.';
  }

  @override
  String hintOutside(int min, int max) {
    return 'Egy beírt ciklus $min napnál rövidebb vagy $max napnál hosszabb. Hiányzik egy menstruáció? Akkor pótold a naptárban.';
  }

  @override
  String get prevMonth => 'Előző hónap';

  @override
  String get nextMonth => 'Következő hónap';

  @override
  String get period => 'Menstruáció';

  @override
  String get periodExpected => 'Menstruáció várható';

  @override
  String get legendGreen => 'valószínűleg nem termékeny';

  @override
  String get legendRed => 'termékeny lehet';

  @override
  String get legendForecast => 'halvány = előrejelzés';

  @override
  String get legendNone => 'nincs adat';

  @override
  String get legendMeasured => 'peteérés igazolva';

  @override
  String get sex => 'Szex';

  @override
  String get reallyNewTitle => 'Tényleg új menstruáció?';

  @override
  String reallyNewText(int n) {
    return 'A legközelebbi beírt kezdet csak $n napra van. Ez inkább köztes vérzés, például a peteérés körül, vagyis épp a termékeny időben. A pecsételő vérzést inkább csak vérzésként írd be az adott napra.';
  }

  @override
  String get enterAnyway => 'Beírom mégis';

  @override
  String forecastTitle(String title) {
    return '$title (előrejelzés)';
  }

  @override
  String get periodStarts => 'Menstruáció kezdete';

  @override
  String get deletePeriodTitle => 'Törlöd a menstruációt?';

  @override
  String deletePeriodText(String date) {
    return 'A bejegyzés törlődik: $date';
  }

  @override
  String get temperature => 'Ébredési hőmérséklet';

  @override
  String get temperatureSub =>
      'Reggel, felkelés előtt; ez javít a legtöbbet az eredményen';

  @override
  String temperatureHint(String value) {
    return 'pl. $value';
  }

  @override
  String get temperatureInvalid => '34 és 42 °C közötti érték';

  @override
  String get disturbed => 'Zavart mérés';

  @override
  String get disturbedSub =>
      'Betegség, alkohol, kevés vagy rossz alvás, más időpont';

  @override
  String get mucus => 'Méhnyaknyák';

  @override
  String get mucusSub =>
      'Az átlátszó, nyúlós nyák azt jelenti: közel a peteérés';

  @override
  String get mucusUnknown => 'Nem figyeltem';

  @override
  String get mucusDry => 'Száraz / semmi';

  @override
  String get mucusCreamy => 'Nedves / krémes';

  @override
  String get mucusEggwhite => 'Átlátszó / nyúlós / folyékony';

  @override
  String get lh => 'Ovulációs teszt (LH)';

  @override
  String get lhSub => 'Vizelet-tesztcsík';

  @override
  String get lhNone => 'Nincs teszt';

  @override
  String get lhNegative => 'Negatív';

  @override
  String get lhPositive => 'Pozitív';

  @override
  String get bleeding => 'Vérzés';

  @override
  String get bleedingNone => 'Nincs';

  @override
  String get bleedingSpotting => 'Pecsételő';

  @override
  String get bleedingLight => 'Enyhe';

  @override
  String get bleedingMedium => 'Közepes';

  @override
  String get bleedingHeavy => 'Erős';

  @override
  String get pain => 'Fájdalom';

  @override
  String get painNone => 'Nincs';

  @override
  String get painLight => 'Enyhe';

  @override
  String get painMedium => 'Közepes';

  @override
  String get painStrong => 'Erős';

  @override
  String get sexNone => 'Nem volt';

  @override
  String get sexProtected => 'Védekezéssel';

  @override
  String get sexUnprotected => 'Védekezés nélkül';

  @override
  String morningAfter(String day, String three, String until) {
    return 'Biztos védekezés nélkül piros napon ($day): az esemény utáni tabletta hatóanyagtól függően eddig lehetséges: $three vagy $until. Minél előbb, annál jobb, csak a peteérés előtt hat. A gyógyszertárban vagy orvosnál kérhető tanács. A szoptatást is említsd meg.';
  }

  @override
  String get note => 'Jegyzet';

  @override
  String get evaluation => 'Kiértékelés';

  @override
  String get typical => 'Jellemző';

  @override
  String get shortest => 'Legrövidebb';

  @override
  String get longest => 'Leghosszabb';

  @override
  String learned(int n) {
    return 'A tanulás kész. A számítás alapja az utolsó $n ciklus (legfeljebb 12).';
  }

  @override
  String learning(int n, int total) {
    return 'Tanulás: $n/$total ciklus.';
  }

  @override
  String calendarRed(int from, int to) {
    return 'A naptár szerint piros: $from–$to. ciklusnap.';
  }

  @override
  String get strictActive => 'Szigorú mód: zöld csak hőmérés alapján.';

  @override
  String get chartTitle => 'Hőmérséklet ebben a ciklusban';

  @override
  String get chartEmpty =>
      'Még nincs görbe. Mérj minden reggel bazálhőmérővel (két tizedesjegy), és írd be.';

  @override
  String riseConfirmed(int n) {
    return 'Emelkedés igazolva a(z) $n. ciklusnapon.';
  }

  @override
  String get riseMissing => 'Még nincs igazolt emelkedés.';

  @override
  String get history => 'Előzmények';

  @override
  String get historyEmpty => 'Még nincs beírt menstruáció.';

  @override
  String since(String date) {
    return '$date';
  }

  @override
  String running(int n) {
    return 'folyamatban, $n. nap';
  }

  @override
  String rowBleeding(int n) {
    return 'vérzés: $n nap';
  }

  @override
  String rowOvulation(int n) {
    return 'mért peteérés: kb. $n. nap';
  }

  @override
  String get rowOdd => 'szokatlan hossz, hiányzik egy bejegyzés?';

  @override
  String get fact1Title => 'Több a piros nap, mint gondolnád';

  @override
  String get fact1Text =>
      'Ciklusonként kb. 6 nap termékeny: a spermiumok akár 5 napig, a petesejt fél–egy napig él. A pontos napot előre senki sem tudja, ezért előtte és utána is kell tartalék.';

  @override
  String get fact2Title => 'A naptár gyenge módszer';

  @override
  String get fact2Text =>
      'A mindennapi használat első évében 100 nőből ennyi lesz terhes: védekezés nélkül kb. 85, egy hasonló naptármódszerrel (Standard Days) 13, tablettával 7, spirállal 1-nél kevesebb. A naptármódszernél hibátlan használat mellett is kb. 5.';

  @override
  String get fact3Title => 'A hőmérés számít igazán';

  @override
  String get fact3Text =>
      'Napi ébredési hőmérséklettel és méhnyaknyák-megfigyeléssel, szabályok szerint megtanulva (Sensiplan) a mindennapokban 100-ból 2 alatt van. Ez az app nem Sensiplan, és senki sem vizsgálta, mennyire biztonságos. Hőmérés nélkül 6 ciklus után a naptár alapján lesznek zöld napok. Ha mértek, a peteérés után a hőmérséklet dönt a zöldről. A legbiztonságosabb a szigorú mód az „Egyéb” alatt: ekkor csak a hőmérséklet számít.';

  @override
  String get fact4Title => 'Mikor nem érvényesek a szabályok';

  @override
  String get fact4Text =>
      'Szülés vagy vetélés után és szoptatás alatt, amíg a ciklusok újra szabályosak nem lesznek, a tabletta vagy hormonspirál elhagyása után, változókorban, erősen ingadozó ciklusoknál, egyes gyógyszereknél és betegségeknél. Ha a szoptatás érezhetően több vagy kevesebb lesz, a peteérés eltolódhat.';

  @override
  String get fact5Title => 'Nincs garancia, nincs felelősség';

  @override
  String get fact5Text =>
      'Nem hatékony fogamzásgátlási módszer, csak jobb a semminél. Ez az app hobbiprojekt, nem orvostechnikai eszköz. Sem orvos, sem hatóság, sem tanulmány nem vizsgálta. Tévedhet. Használata saját felelősségre történik: nincs garancia, és a törvény által megengedett mértékben felelősség sem, terhességért sem. Nem véd a fertőzésektől. Ha nem szeretnél teherbe esni, használj bevált módszert, és kérdezz meg egy orvost vagy gyógyszerészt.';

  @override
  String get language => 'Nyelv';

  @override
  String get languageSystem => 'Mint a telefonon';

  @override
  String get goodToKnow => 'Jó tudni';

  @override
  String get strictTitle => 'Szigorú mód';

  @override
  String get strictSub =>
      'Zöld csak igazolt hőmérséklet-emelkedés után, soha nem csak a naptár alapján.';

  @override
  String get strictOffTitle => 'Kikapcsolod a szigorú módot?';

  @override
  String get strictOffText =>
      'Ekkor a napok csak a naptár alapján is zöldek lehetnek. Ez jóval kevésbé biztonságos: hasonló naptármódszereknél évente 100 nőből kb. 13 lesz terhes.';

  @override
  String get turnOff => 'Kikapcsolás';

  @override
  String get specialTitle => 'Különleges helyzet';

  @override
  String get specialSub =>
      'Szoptatás vagy szülés után, amíg a ciklusok még nem szabályosak, jelenlegi vagy nemrég abbahagyott hormonális fogamzásgátlás, változókor. Ilyenkor minden piros, amíg ki nem kapcsolod.';

  @override
  String get twoPhones => 'Több telefon';

  @override
  String get twoPhonesText =>
      'Az összes telefon bejegyzései összefésülődnek. Ha ugyanaz több telefonon is változott, a legújabb módosítás érvényes.';

  @override
  String get homeSync => 'Automatikus szinkronizálás';

  @override
  String get showQr => 'Adatok megjelenítése QR-kódként';

  @override
  String get scanQr => 'QR-kód beolvasása';

  @override
  String get backup => 'Biztonsági mentés';

  @override
  String get backupText =>
      'A fájl és a szöveg minden bejegyzést tartalmaz, titkosítás nélkül. Csak magadnak őrizd meg.';

  @override
  String get shareData => 'Megosztás szövegként';

  @override
  String get shareSubject => 'Cycle Tracker adatok';

  @override
  String get pasteData => 'Szöveg beillesztése';

  @override
  String get fromClipboard => 'Vágólapról';

  @override
  String get merge => 'Összefésülés';

  @override
  String get replace => 'Csere';

  @override
  String get replaceTitle => 'Lecseréled az összes adatot?';

  @override
  String get replaceText =>
      'Minden bejegyzés olyan lesz, mint a mentésben. Ez az összes összekapcsolt telefonra is érvényes.';

  @override
  String get dataTaken => 'Adatok átvéve.';

  @override
  String get dataSame => 'Már minden naprakész volt.';

  @override
  String get dataInvalid => 'Ezek nem Cycle Tracker adatok.';

  @override
  String get deleteAll => 'Minden adat törlése';

  @override
  String get deleteAllTitle => 'Törlöd az összes adatot?';

  @override
  String get deleteAllText =>
      'A telefonon minden bejegyzés végleg törlődik, és megszűnik a kapcsolat az otthoni szerverrel. A többi telefon és a szerver megtartja az adatait.';

  @override
  String get qrHint =>
      'A másik telefonon: Egyéb > Több telefon > QR-kód beolvasása. Tartsd a kód fölé, amíg minden átmegy. Utána cseréljetek, így mindkettőn minden meglesz.';

  @override
  String qrPart(int i, int n) {
    return '$i/$n. kód';
  }

  @override
  String get scanHint => 'Irányítsd a kamerát a másik telefonon lévő kódra.';

  @override
  String scanProgress(int done, int n) {
    return '$done/$n rész';
  }

  @override
  String get scanFailed => 'Nem sikerült. Kérlek, olvasd be újra.';

  @override
  String get cameraFailed =>
      'Nincs hozzáférés a kamerához. Engedélyezd a Cycle Trackernek a telefon beállításaiban.';

  @override
  String get connected => 'Kapcsolódva az otthoni szerverhez.';

  @override
  String get syncIntro =>
      'Minden telefon automatikusan egyforma marad, amíg az app nyitva van: otthon a Wi-Fi-n, és ha megadsz hozzá egy címet, útközben is. Ehhez a GitHubon a „server” mappában lévő kis szerverprogramnak kell futnia egy otthoni gépen. Minden titkosított, sem a szerver, sem más az úton nem tud semmit elolvasni.';

  @override
  String get syncScan => 'A másik telefon kapcsolati kódjának beolvasása';

  @override
  String get syncOrEnter => 'Vagy az első telefonon add meg:';

  @override
  String get syncAddress => 'A szerver címe';

  @override
  String get syncAddressInvalid => 'Ez nem érvényes cím';

  @override
  String get syncPassphrase => 'Jelmondat';

  @override
  String get syncPassphraseShort => 'Legalább 8 karakter';

  @override
  String get syncConnect => 'Kapcsolódás';

  @override
  String get syncNow => 'Szinkronizálás most';

  @override
  String get syncShowCode => 'További telefon csatlakoztatása';

  @override
  String get syncCodeHint =>
      'A másik telefonon: Egyéb > Több telefon > QR-kód beolvasása. A kód az összes adat kulcsát tartalmazza, ne küldd el senkinek.';

  @override
  String get syncDisconnect => 'Kapcsolat bontása';

  @override
  String get syncDisconnectText =>
      'Ez a telefon megtartja az adatait, de többé nem szinkronizál.';

  @override
  String get syncRunning => 'Szinkronizálás …';

  @override
  String syncOk(String time) {
    return 'Szinkronizálva: $time';
  }

  @override
  String get syncPublic => 'Cím útközbenre';

  @override
  String get syncPublicOptional => 'Cím útközbenre (nem kötelező)';

  @override
  String get syncPublicNone => 'Nincs beállítva, csak otthon szinkronizál';

  @override
  String get syncPublicText =>
      'Egy alagút, például a Cloudflare-é, erről a címről az otthoni szerveredhez vezet. Otthon az app továbbra is közvetlenül kapcsolódik. Hagyd üresen, ha csak otthon szinkronizálnál.';

  @override
  String get syncRefused =>
      'Az útközbeni cím nem ismeri ezt a telefont. Ellenőrizd a címet és a jelmondatot.';

  @override
  String get syncNoWay => 'A szerver nem érhető el, sem otthon, sem útközben';

  @override
  String syncOkAway(String time) {
    return 'Szinkronizálva útközben: $time';
  }

  @override
  String get syncNever => 'Még nincs szinkronizálva';

  @override
  String get syncUnreachable => 'Az otthoni szerver nem érhető el';

  @override
  String get syncWrongPassphrase => 'A szerver elutasítja a jelmondatot';

  @override
  String get syncUnreadable => 'A szerveren lévő adatok nem olvashatók';

  @override
  String get syncProtocol => 'Ezen a címen nem fut Cycle Tracker szerver';

  @override
  String get syncConflict =>
      'Egy másik telefon épp szinkronizál, mindjárt újra';

  @override
  String get introWeak =>
      'Nem hatékony fogamzásgátlási módszer, csak jobb a semminél.';

  @override
  String get introText =>
      'A zöld azt jelenti: a szabályok szerint valószínűleg nem termékeny. A piros azt: terhesség lehetséges.';

  @override
  String get introCheck =>
      'Elolvastam. Értem, hogy ez gyenge módszer, csak jobb a semminél, és hogy egy zöld nap téves is lehet.';

  @override
  String get pastPeriods => 'Korábbi menstruációk';

  @override
  String get pastPeriodsText =>
      'Írd be az utolsó menstruációk első napját, annyit, amennyit biztosan tudsz. Minél több, annál jobb az előrejelzés. Ne tippelj: a rossz adat rosszabb, mint a semmi.';

  @override
  String get fromOtherPhone => 'Átvétel a másik telefonról';

  @override
  String get remove => 'Eltávolítás';

  @override
  String get firstDayOfPeriod => 'Egy menstruáció első napja';

  @override
  String get addLastPeriod => 'Utolsó menstruáció beírása';

  @override
  String get addEarlierPeriod => 'Korábbi menstruáció beírása';

  @override
  String get enterLater => 'Később írom be';

  @override
  String get letsGo => 'Kezdjük';

  @override
  String get ovulationPain => 'Peteérési fájdalom';

  @override
  String get ovulationPainSub =>
      'Húzó érzés az alhasban a peteérés körül, gyakran az egyik oldalon. Csak pirossá tehet napokat, zölddé soha';

  @override
  String rowOvulationPain(String days) {
    return 'peteérési fájdalom: $days. nap';
  }

  @override
  String get legendFertile => 'legtermékenyebb (becsült)';

  @override
  String get unusualCycle => 'Szokatlan ciklus';

  @override
  String get unusualTitle => 'Szokatlannak jelölöd ezt a ciklust?';

  @override
  String get unusualText =>
      'Betegség, sok stressz, nagy utazás esetén, vagy ha a szoptatás érezhetően több vagy kevesebb lesz. Ilyenkor a peteérés eltolódhat. Ebben a ciklusban zöld csak igazolt hőmérséklet-emelkedés után lehet.';

  @override
  String get unusualMark => 'Megjelölés';

  @override
  String get reasonUnusual =>
      'Ez a ciklus szokatlannak van jelölve. Zöld csak igazolt hőmérséklet-emelkedés után lehet.';

  @override
  String get hintUnusual =>
      'Ez a ciklus szokatlannak van jelölve, ezért a naptár nem ad zöld napot. Visszavonás: a naptárban koppints a ciklus egyik napjára.';

  @override
  String get rowUnusual => 'szokatlannak jelölve';

  @override
  String get setCalculation => 'Számítás';

  @override
  String get setSafety => 'Biztonság';

  @override
  String get setLook => 'Megjelenés és nyelv';

  @override
  String get setAbout => 'Az appról';

  @override
  String appVersion(String version) {
    return '$version verzió';
  }

  @override
  String get thisPhone => 'Csak ez a telefon';

  @override
  String get reminders => 'Emlékeztetők';

  @override
  String get remindPeriod => 'Emlékeztető a menstruációra';

  @override
  String get remindPeriodSub =>
      '19 órakor a várt napon, majd 2 és 5 nap múlva, ha nincs beírva semmi';

  @override
  String get remindTemperature => 'Emlékeztető a mérésre';

  @override
  String get remindTemperatureSub => 'Minden reggel a választott időpontban';

  @override
  String remindAt(String time) {
    return 'Minden nap: $time';
  }

  @override
  String get remindDenied =>
      'Az értesítések nincsenek engedélyezve. Kapcsold be a Cycle Trackernél a telefon beállításaiban.';

  @override
  String get notifyPeriod => 'Van mit beírni?';

  @override
  String get notifyTemperature => 'Jó reggelt! Írd be a mai értéket.';

  @override
  String get lockTitle => 'Alkalmazászár';

  @override
  String get lockSub => 'Megnyitás csak saját PIN-kóddal';

  @override
  String get lockReason => 'Cycle Tracker feloldása';

  @override
  String get fingerprint => 'ujjlenyomat';

  @override
  String unlockWith(String method) {
    return 'Feloldás ezzel: $method';
  }

  @override
  String get unlockWithSub => 'A PIN-kód emellett mindig működik';

  @override
  String get usePin => 'PIN megadása';

  @override
  String get pinEnter => 'Add meg a PIN-kódot';

  @override
  String get pinNew => 'Válassz PIN-kódot';

  @override
  String get pinDone => 'Kész';

  @override
  String get pinChange => 'PIN-kód módosítása';

  @override
  String get pinChangeSub => '4 vagy 6 számjegy';

  @override
  String get pinChanged => 'Az új PIN-kód beállítva';

  @override
  String get pinRepeat => 'Add meg újra a PIN-kódot';

  @override
  String get pinMismatch => 'A két PIN-kód eltért. Kezdd újra.';

  @override
  String get pinWrong => 'Hibás PIN-kód';

  @override
  String pinWait(String time) {
    return 'Túl sok próbálkozás. Újra próbálhatod: $time.';
  }

  @override
  String get pinForgot =>
      'Jegyezd meg jól. Ha elfelejted a PIN-kódot, és a biometria sem működik, újra kell telepíteni az alkalmazást. Az adatok ekkor csak egy másik telefonról vagy az otthoni szerverről jönnek vissza.';

  @override
  String get saveFile => 'Mentés fájlba';

  @override
  String get openFile => 'Fájl importálása';

  @override
  String get fileSaved => 'Fájl elmentve.';

  @override
  String get fileNotSaved =>
      'A fájlt nem sikerült menteni. Válassz másik helyet.';

  @override
  String fileContent(int periods, int days) {
    return 'Menstruációk: $periods\nNapok bejegyzéssel: $days';
  }

  @override
  String get syncDone => 'Szinkronizálva.';

  @override
  String get syncAway =>
      'Nincs szinkronizálva: az otthoni szerver nem érhető el. Házon kívül meg kell adni egy címet útközbenre, lásd: Automatikus szinkronizálás.';

  @override
  String get wholePeriod => 'Az egész menstruációra';

  @override
  String get wholePeriodSub =>
      'A vérzésre és a fájdalomra vonatkozik. Kapcsold ki, ha csak ez a nap volt más.';

  @override
  String get usualTitle => 'Szokásos ciklushossz';

  @override
  String get usualUnknown => 'Nincs megadva, a becslés 28 nappal számol';

  @override
  String usualValue(int shortest, int longest, int typical) {
    return '$shortest–$longest, többnyire $typical nap';
  }

  @override
  String get usualText =>
      'Ahogy korábbról ismered, napokban az egyik menstruáció első napjától a következő első napjáig. Kezdetben javítja a becslést. 6 beírt ciklus után ehhez már csak a saját adatokat használja az alkalmazás. Ettől egy nap sem lesz zöld.';

  @override
  String get usualShortest => 'Legrövidebb';

  @override
  String get usualMostly => 'Többnyire';

  @override
  String get usualLongest => 'Leghosszabb';

  @override
  String less(String what) {
    return '$what: egy nappal kevesebb';
  }

  @override
  String moreOf(String what) {
    return '$what: egy nappal több';
  }

  @override
  String get hintShort =>
      'Rövid ciklusnál a peteérés már rögtön a menstruáció után vagy akár közben is bekövetkezhet. A naptár ilyenkor alig adhat zöld napot, ez csak hőmérséklettel megy.';

  @override
  String get statistics => 'Statisztika';

  @override
  String get lengthChart => 'Az utolsó ciklusok hossza napokban';

  @override
  String get testTitle => 'Terhességi teszt';

  @override
  String testText(String day, String test) {
    return 'Utolsó szex biztos védekezés nélkül ebben a ciklusban: $day\nHa a menstruáció elmarad, a teszt ettől megbízható: $test';
  }

  @override
  String get regularYes => 'Szabályos ciklusok';

  @override
  String get regularSomewhat => 'Enyhén ingadozó ciklusok';

  @override
  String get regularNo => 'Erősen ingadozó ciklusok';

  @override
  String regularText(int n, int year) {
    String _temp0 = intl.Intl.pluralLogic(
      n,
      locale: localeName,
      other: 'A legrövidebb és a leghosszabb ciklus között $n nap a különbség.',
      zero: 'Minden ciklus egyforma hosszú volt.',
    );
    return '$_temp0 Ez évente körülbelül $year menstruáció.';
  }

  @override
  String get predictionTitle => 'A következő menstruáció előrejelzése';

  @override
  String predictionText(String days) {
    return 'Eddig átlagosan $days nap volt az eltérés.';
  }

  @override
  String bleedingAverage(String days) {
    return 'Átlagosan $days nap';
  }

  @override
  String bleedingUsual(String strength) {
    return 'Vérzés többnyire: $strength';
  }

  @override
  String painUsual(String strength) {
    return 'Fájdalom többnyire: $strength';
  }

  @override
  String get bleedingLong =>
      '8 napnál több hosszúnak számít, érdemes orvossal megnézetni.';

  @override
  String ovulationSame(int day, int count) {
    return 'Mindig a ciklus $day. napján ($count mért ciklus)';
  }

  @override
  String ovulationRange(int first, int last, int count) {
    return 'A ciklus $first. és $last. napja között ($count mért ciklus)';
  }

  @override
  String lutealText(String days) {
    return 'Onnan a következő menstruációig: átlagosan $days nap';
  }

  @override
  String painMatch(int close, int count) {
    return '$count mért ciklusból $close esetben legfeljebb egy nap eltérés a peteéréstől.';
  }

  @override
  String get laterTitle => 'Később megjelenik:';

  @override
  String get laterRegular => 'szabályosság (3 ciklustól)';

  @override
  String get laterBleeding => 'a vérzés hossza (2 befejezett menstruációtól)';

  @override
  String get laterOvulation => 'peteérés (2 ciklustól hőmérséklettel)';

  @override
  String get didYouKnow => 'Tudtad?';

  @override
  String get nextFact => 'Még egyet';

  @override
  String get know1 =>
      'Csak körülbelül minden nyolcadik ciklus tart pontosan 28 napig.';

  @override
  String get know2 =>
      'Ha egy ciklus hosszabb vagy rövidebb, többnyire a peteérés előtti idő változik. Az utána lévő idő egyenletesebb.';

  @override
  String get know3 =>
      'A peteérés után a testhőmérséklet körülbelül 0,2–0,5 °C-kal emelkedik. Ezért mutatja meg a mérés, hogy a peteérés lezajlott.';

  @override
  String get know4 =>
      'Szülés után a peteérés már az első menstruáció előtt bekövetkezhet. Tehát menstruáció nélkül is lehetséges a terhesség.';

  @override
  String get know5 =>
      'Rövid ciklusnál a termékeny napok már a menstruáció alatt elkezdődhetnek.';

  @override
  String get know6 =>
      'A megszakítás önmagában nem túl biztonságos: a mindennapokban 100 párból körülbelül 20-nál egy éven belül terhesség lesz.';

  @override
  String bleedingLast(String strength) {
    return 'Vérzés legutóbb: $strength';
  }

  @override
  String painLast(String strength) {
    return 'Fájdalom legutóbb: $strength';
  }

  @override
  String get funFacts => 'Érdekességek';

  @override
  String get funSexNone => 'Még nincs beírva semmi';

  @override
  String funSexMonth(int n) {
    String _temp0 = intl.Intl.pluralLogic(
      n,
      locale: localeName,
      other: 'Ebben a hónapban $n napon',
      zero: 'Ebben a hónapban még nem',
    );
    return '$_temp0';
  }

  @override
  String funSexAverage(String n) {
    return 'Átlagosan havi $n napon';
  }

  @override
  String funSexWeekday(String day) {
    return 'Leggyakoribb nap: $day';
  }

  @override
  String funPeriodDays(int days, int n) {
    return '$n ciklusban összesen $days nap menstruáció';
  }

  @override
  String funPeriodWeekday(String day) {
    return 'Leggyakrabban ezen a napon kezdődik: $day';
  }

  @override
  String get read => 'Elolvastam';

  @override
  String get sexWithdrawal => 'Megszakítás';

  @override
  String hintLate(int n) {
    String _temp0 = intl.Intl.pluralLogic(
      n,
      locale: localeName,
      other: 'A menstruáció $n napja késik (becslés).',
    );
    return '$_temp0 Ha már megjött, írd be.';
  }

  @override
  String testFrom(String day) {
    return 'A terhességi teszt ettől megbízható: $day';
  }

  @override
  String get testNow => 'A terhességi teszt most már megbízható.';

  @override
  String get testUnknown =>
      'A terhességi teszt 3 héttel az utolsó, biztos védekezés nélküli szex után megbízható.';

  @override
  String phaseNow(String phase) {
    return 'Most: $phase';
  }

  @override
  String get phaseEstimated => 'A naptár alapján becsülve, nem mérve.';

  @override
  String get infoMenstruation =>
      'A méhnyálkahártya leválik, ez a vérzés. Az ösztrogén és a progeszteron szintje alacsony, a görcsök és a fáradtság gyakoriak. Közben már új petesejtek kezdenek érni.';

  @override
  String get infoFollicular =>
      'Egy petesejt érik, és emelkedik az ösztrogénszint. A méhnyálkahártya újra felépül. Sokan ilyenkor energikusabbak.';

  @override
  String get infoFertile =>
      'Közeleg a peteérés. A nyák gyakran átlátszó és nyúlós lesz, a spermiumok akár 5 napig is életben maradhatnak benne. Most a legvalószínűbb a terhesség.';

  @override
  String get infoOvulation =>
      'Egy petesejt elhagyja a petefészket, és körülbelül 12–24 óráig termékenyíthető meg. Van, aki ilyenkor húzó fájdalmat érez az alhasában.';

  @override
  String get infoLuteal =>
      'A peteérés után emelkedik a progeszteronszint, és felkészíti a méhet egy lehetséges terhességre. Ettől a testhőmérséklet is emelkedik. Előfordulhat fáradtság és mellérzékenység.';

  @override
  String get infoLutealEnd =>
      'Közeleg a menstruáció. Terhesség nélkül csökken a progeszteron és az ösztrogén szintje, ez indítja el a vérzést. Hangulatingadozás, hasi görcsök vagy falánkság ilyenkor gyakori.';

  @override
  String get reportButton => 'PDF az orvosnak';

  @override
  String get reportSub =>
      'Ciklusok, vérzés, fájdalom és peteérés egy oldalon. Szex és jegyzetek nélkül.';

  @override
  String get reportTitle => 'Ciklusáttekintés';

  @override
  String reportDate(String date) {
    return 'Dátum: $date';
  }

  @override
  String get reportName => 'Név';

  @override
  String get reportLength => 'Ciklushossz';

  @override
  String reportLengthValue(int typical, int shortest, int longest, int count) {
    return 'jellemzően $typical nap, $shortest–$longest ($count ciklus)';
  }

  @override
  String get reportStart => 'Kezdet';

  @override
  String get reportCycle => 'Ciklus';

  @override
  String get reportStrength => 'Vérzés';

  @override
  String get reportOvulation => 'Peteérés (mért)';

  @override
  String reportDay(int n) {
    return '$n. nap';
  }

  @override
  String get reportRemark => 'Megjegyzés';

  @override
  String get reportFooter =>
      'Saját bejegyzések a Cycle Tracker alkalmazásból, garancia nélkül. Vérzés és fájdalom: a menstruáció legerősebb bejegyzése.';

  @override
  String get uploads => 'Utolsó feltöltések';

  @override
  String get uploadsText =>
      'Legfeljebb az utolsó 5. Egy telefon csak akkor tölt fel, ha módosítottak rajta valamit. Hogy mit, az titkosítva van, ezt a szerver nem tudja megmutatni.';

  @override
  String get uploadsOldServer =>
      'Ehhez frissíteni kell az otthoni szervert: futtasd újra az install.sh fájlt a „server” mappából.';

  @override
  String get updates => 'Frissítések';

  @override
  String updateNever(String version) {
    return 'A telefonodon a $version verzió van.';
  }

  @override
  String updateNone(String version, String date, String time) {
    return 'A telefonodon a $version verzió van. Nincs újabb (ellenőrizve: $date, $time).';
  }

  @override
  String get updateCheck => 'Keresés most';

  @override
  String get updateChecking => 'Keresés…';

  @override
  String updateFound(String version) {
    return 'Elérhető a $version verzió';
  }

  @override
  String updateFoundText(String version) {
    return 'A telefonodon a $version van. A bejegyzéseid megmaradnak. Kérlek, minden telefont frissíts.';
  }

  @override
  String get updateAndroid =>
      'Az Android a telepítés előtt még egyszer rákérdez. Első alkalommal engedélyezned kell, hogy a Cycle Tracker alkalmazást telepítsen.';

  @override
  String updateNow(int size) {
    return 'Frissítés ($size MB)';
  }

  @override
  String get updateLater => 'Később';

  @override
  String get updateNews => 'Újdonságok';

  @override
  String updateLoading(int percent) {
    return 'Letöltés… $percent%';
  }

  @override
  String get updateOffline =>
      'A GitHub most nem érhető el. Kérlek, próbáld újra később.';

  @override
  String get updateDamaged =>
      'A letöltött fájl nem a közzétett fájl. Törölve lett, nem települt.';

  @override
  String get updateInstallFailed =>
      'A telepítést nem sikerült megnyitni. A frissítést a GitHubról is letöltheted.';

  @override
  String get updateAuto => 'Automatikus keresés';

  @override
  String get updateAutoSub =>
      'A GitHubon, amíg az app nyitva van. A bejegyzéseid nem kerülnek elküldésre. Te döntöd el, mikor telepíted.';

  @override
  String get updateIos =>
      'Megnyílik a verzió a GitHubon. Töltsd le onnan az IPA fájlt, és telepítsd úgy, mint eddig.';

  @override
  String get updateOpen => 'Megnyitás a GitHubon';

  @override
  String get updateBrowserFailed => 'A böngészőt nem sikerült megnyitni.';

  @override
  String get updateInstall => 'Telepítés most';

  @override
  String get updateLeave =>
      'Elhagyhatod ezt az oldalt. Ha másik alkalmazásra váltasz, visszatéréskor folytatódik.';

  @override
  String get close => 'Bezárás';

  @override
  String get log => 'Napló';

  @override
  String get logSub =>
      'Hibakereséshez. Csak műszaki adatok, soha nem a bejegyzéseid. Ezen a telefonon marad, amíg ki nem másolod vagy meg nem osztod.';

  @override
  String get logEmpty => 'Még nincs itt semmi.';

  @override
  String get copy => 'Másolás';

  @override
  String get copied => 'Kimásolva';

  @override
  String get share => 'Megosztás';

  @override
  String get look => 'Megjelenés';

  @override
  String get lookLight => 'Világos';

  @override
  String get lookDark => 'Sötét';

  @override
  String get accent => 'Szín';

  @override
  String get accentSub => 'A piros és zöld napok színe mindig ugyanaz marad.';

  @override
  String accentName(String name) {
    String _temp0 = intl.Intl.selectLogic(
      name,
      {
        'rose': 'Rózsa',
        'plum': 'Szilva',
        'violet': 'Ibolya',
        'blue': 'Kék',
        'ocean': 'Óceán',
        'copper': 'Réz',
        'other': 'Grafit',
      },
    );
    return '$_temp0';
  }

  @override
  String developedBy(String name) {
    return 'Fejlesztette: $name';
  }

  @override
  String get reportProblem => 'Hiba bejelentése';

  @override
  String get reportHint =>
      'A bejelentések nyilvánosak a GitHubon, ezért kérjük, ne írj bele személyes adatot vagy bejegyzést.';

  @override
  String get donate => 'Az app támogatása';

  @override
  String get updateSkip => 'Verzió kihagyása';

  @override
  String get updateBadge => 'Új';

  @override
  String updateNewest(String version) {
    return 'A legújabb verzió van telepítve: $version';
  }

  @override
  String get changesSub => 'Mi változott az egyes verziókban';

  @override
  String get changesInstalled => 'Telepítve';

  @override
  String get changesEnglish => 'Ezek a szövegek csak angolul érhetők el.';

  @override
  String get logTile => 'Hibakereséshez, másolható és megosztható';

  @override
  String get glassMenu => 'Üveg menü';

  @override
  String get glassMenuSub =>
      'Átlátszó, mint az üveg. Kapcsold ki, ha az app akadozik.';
}
