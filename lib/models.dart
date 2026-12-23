/// Datenmodell. Alle Tage sind UTC-Mitternacht, damit die Sommerzeit
/// beim Tagezählen keine Rolle spielt.
library;

DateTime dayOf(DateTime d) => DateTime.utc(d.year, d.month, d.day);
DateTime todayDate() => dayOf(DateTime.now());
int daysBetween(DateTime a, DateTime b) => b.difference(a).inDays;
DateTime addDays(DateTime d, int n) => DateTime.utc(d.year, d.month, d.day + n);

String dayKey(DateTime d) =>
    '${d.year.toString().padLeft(4, '0')}-${d.month.toString().padLeft(2, '0')}-${d.day.toString().padLeft(2, '0')}';
DateTime parseDay(String s) => dayOf(DateTime.parse(s));

enum Bleeding {
  none('Keine'),
  spotting('Schmierblutung'),
  light('Leicht'),
  medium('Mittel'),
  heavy('Stark');

  const Bleeding(this.label);
  final String label;
}

enum Mucus {
  unknown('Nicht beobachtet'),
  dry('Trocken / nichts'),
  creamy('Feucht / cremig'),
  eggwhite('Glasig / dehnbar / flüssig');

  const Mucus(this.label);
  final String label;
}

enum LhTest {
  none('Kein Test'),
  negative('Negativ'),
  positive('Positiv');

  const LhTest(this.label);
  final String label;
}

enum Sex {
  none('Keiner'),
  protected('Geschützt'),
  unprotected('Ungeschützt');

  const Sex(this.label);
  final String label;
}

T _byName<T extends Enum>(List<T> values, Object? name, T fallback) {
  for (final v in values) {
    if (v.name == name) return v;
  }
  return fallback;
}

class Period {
  Period(this.start, [this.end]);

  DateTime start;

  /// Letzter Blutungstag, null solange er nicht eingetragen ist.
  DateTime? end;

  int? get length => end == null ? null : daysBetween(start, end!) + 1;

  Map<String, dynamic> toJson() => {
        'start': dayKey(start),
        if (end != null) 'end': dayKey(end!),
      };

  factory Period.fromJson(Map<String, dynamic> j) => Period(
        parseDay(j['start'] as String),
        j['end'] == null ? null : parseDay(j['end'] as String),
      );
}

class DayLog {
  const DayLog({
    this.bleeding = Bleeding.none,
    this.pain = 0,
    this.tempCenti,
    this.disturbed = false,
    this.mucus = Mucus.unknown,
    this.lh = LhTest.none,
    this.sex = Sex.none,
    this.note = '',
  });

  final Bleeding bleeding;

  /// 0 = keine, 3 = stark.
  final int pain;

  /// Basaltemperatur in Hundertstel Grad (3652 = 36,52 °C). Ganze Zahlen,
  /// damit der Vergleich mit der 0,2-Grad-Regel exakt ist.
  final int? tempCenti;

  /// Messung gestört (Fieber, Alkohol, zu wenig Schlaf ...): zählt nicht.
  final bool disturbed;
  final Mucus mucus;
  final LhTest lh;
  final Sex sex;
  final String note;

  bool get isEmpty =>
      bleeding == Bleeding.none &&
      pain == 0 &&
      tempCenti == null &&
      !disturbed &&
      mucus == Mucus.unknown &&
      lh == LhTest.none &&
      sex == Sex.none &&
      note.isEmpty;

  Map<String, dynamic> toJson() => {
        if (bleeding != Bleeding.none) 'bleeding': bleeding.name,
        if (pain > 0) 'pain': pain,
        if (tempCenti != null) 'temp': tempCenti,
        if (disturbed) 'disturbed': true,
        if (mucus != Mucus.unknown) 'mucus': mucus.name,
        if (lh != LhTest.none) 'lh': lh.name,
        if (sex != Sex.none) 'sex': sex.name,
        if (note.isNotEmpty) 'note': note,
      };

  factory DayLog.fromJson(Map<String, dynamic> j) => DayLog(
        bleeding: _byName(Bleeding.values, j['bleeding'], Bleeding.none),
        pain: ((j['pain'] as int?) ?? 0).clamp(0, 3),
        tempCenti: j['temp'] as int?,
        disturbed: j['disturbed'] == true,
        mucus: _byName(Mucus.values, j['mucus'], Mucus.unknown),
        lh: _byName(LhTest.values, j['lh'], LhTest.none),
        sex: _byName(Sex.values, j['sex'], Sex.none),
        note: (j['note'] as String?) ?? '',
      );
}

class AppData {
  AppData({
    List<Period>? periods,
    Map<String, DayLog>? logs,
    this.accepted = false,
    this.specialSituation = false,
  })  : periods = periods ?? [],
        logs = logs ?? {};

  final List<Period> periods;
  final Map<String, DayLog> logs;

  /// Hinweise beim ersten Start gelesen und bestätigt.
  bool accepted;

  /// Stillzeit, kürzliche Geburt, kürzlich abgesetzte Hormone, Wechseljahre:
  /// Dann gelten die Regeln nicht und es gibt keine grünen Tage.
  bool specialSituation;

  Map<String, dynamic> toJson() => {
        'format': 1,
        'accepted': accepted,
        'specialSituation': specialSituation,
        'periods': [for (final p in periods) p.toJson()],
        'logs': {for (final e in logs.entries) e.key: e.value.toJson()},
      };

  factory AppData.fromJson(Map<String, dynamic> j) {
    if (j['format'] != 1 || j['periods'] is! List) {
      throw const FormatException('Keine Cycle-Tracker-Daten');
    }
    final periods = [
      for (final p in j['periods'] as List)
        Period.fromJson(Map<String, dynamic>.from(p as Map)),
    ]..sort((a, b) => a.start.compareTo(b.start));
    return AppData(
      periods: periods,
      logs: {
        for (final e in ((j['logs'] as Map?) ?? {}).entries)
          dayKey(parseDay(e.key as String)):
              DayLog.fromJson(Map<String, dynamic>.from(e.value as Map)),
      },
      accepted: j['accepted'] == true,
      specialSituation: j['specialSituation'] == true,
    );
  }
}
