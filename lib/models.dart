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

enum Bleeding { none, spotting, light, medium, heavy }

enum Mucus { unknown, dry, creamy, eggwhite }

enum LhTest { none, negative, positive }

enum Sex {
  none,
  protected,

  /// Rausziehen: kein verlässlicher Schutz, zählt wie ungeschützt.
  withdrawal,
  unprotected;

  bool get risky => this == withdrawal || this == unprotected;
}

T _byName<T extends Enum>(List<T> values, Object? name, T fallback) {
  for (final v in values) {
    if (v.name == name) return v;
  }
  return fallback;
}

class Period {
  const Period(this.start, [this.end]);

  final DateTime start;

  /// Letzter Blutungstag, null solange er nicht eingetragen ist.
  final DateTime? end;

  int? get length => end == null ? null : daysBetween(start, end!) + 1;
}

class DayLog {
  const DayLog({
    this.bleeding = Bleeding.none,
    this.pain = 0,
    this.tempCenti,
    this.disturbed = false,
    this.mucus = Mucus.unknown,
    this.lh = LhTest.none,
    this.ovulationPain = false,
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

  /// Mittelschmerz: Ziehen im Unterbauch rund um den Eisprung.
  final bool ovulationPain;
  final Sex sex;
  final String note;

  /// Feldnamen im Speicherformat. Eine gestörte Messung steht als
  /// `[3652, 1]`, damit Wert und Markierung immer zusammenbleiben.
  static const fieldNames = [
    'bleeding',
    'pain',
    'temp',
    'mucus',
    'lh',
    'ovpain',
    'sex',
    'note',
  ];

  /// Diese Angaben gelten in einer Periode für alle Tage, an denen nichts
  /// anderes eingetragen ist.
  static const periodFields = ['bleeding', 'pain'];

  Map<String, Object?> toFields() => {
        'bleeding': bleeding == Bleeding.none ? null : bleeding.name,
        'pain': pain == 0 ? null : pain,
        'temp': tempCenti == null
            ? null
            : disturbed
                ? [tempCenti, 1]
                : tempCenti,
        'mucus': mucus == Mucus.unknown ? null : mucus.name,
        'lh': lh == LhTest.none ? null : lh.name,
        'ovpain': ovulationPain ? true : null,
        'sex': sex == Sex.none ? null : sex.name,
        'note': note.isEmpty ? null : note,
      };

  factory DayLog.fromFields(Map<String, Object?> f) {
    final temp = f['temp'];
    return DayLog(
      bleeding: _byName(Bleeding.values, f['bleeding'], Bleeding.none),
      pain: ((f['pain'] as int?) ?? 0).clamp(0, 3),
      tempCenti: temp is List ? temp[0] as int : temp as int?,
      disturbed: temp is List,
      mucus: _byName(Mucus.values, f['mucus'], Mucus.unknown),
      lh: _byName(LhTest.values, f['lh'], LhTest.none),
      ovulationPain: (f['ovpain'] as bool?) ?? false,
      sex: _byName(Sex.values, f['sex'], Sex.none),
      note: (f['note'] as String?) ?? '',
    );
  }
}

/// Zykluslänge nach eigener Erfahrung. Dient als Start, bis genug Zyklen
/// eingetragen sind.
class UsualLength {
  const UsualLength(this.shortest, this.typical, this.longest);

  /// Wirft [FormatException] bei unmöglichen Werten.
  factory UsualLength.fromJson(Object v) {
    if (v case [final int s, final int t, final int l]
        when min <= s && s <= t && t <= l && l <= max) {
      return UsualLength(s, t, l);
    }
    throw const FormatException('Zykluslänge');
  }

  static const min = 15;
  static const max = 60;

  final int shortest;
  final int typical;
  final int longest;

  List<int> toJson() => [shortest, typical, longest];
}

class AppData {
  AppData({
    List<Period>? periods,
    Map<String, DayLog>? logs,
    Map<String, DayLog>? periodLogs,
    Set<DateTime>? unusualDays,
    this.usualLength,
    this.accepted = false,
    this.specialSituation = false,
    this.strictMode = false,
  })  : periods = periods ?? [],
        logs = logs ?? {},
        periodLogs = periodLogs ?? {},
        unusualDays = unusualDays ?? {};

  final List<Period> periods;
  final Map<String, DayLog> logs;

  /// Blutung und Schmerzen für eine ganze Periode, nach deren Beginn.
  final Map<String, DayLog> periodLogs;

  /// Tage mit Krankheit, Stress, Reise oder geändertem Stillen. Im Zyklus, in
  /// den so ein Tag fällt, gilt der Kalender nicht.
  final Set<DateTime> unusualDays;
  final UsualLength? usualLength;

  /// Hinweise beim ersten Start gelesen und bestätigt.
  bool accepted;

  /// Stillzeit, kürzliche Geburt, kürzlich abgesetzte Hormone, Wechseljahre:
  /// Dann gelten die Regeln nicht und es gibt keine grünen Tage.
  bool specialSituation;

  /// Grün nur nach bestätigtem Temperaturanstieg, nie nach Kalender.
  bool strictMode;
}
