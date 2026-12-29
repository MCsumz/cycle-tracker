/// Texte zu den Versionen: aus CHANGELOG.md und von GitHub.
library;

/// Ein Absatz. Der Text darf noch **fett** und *kursiv* enthalten.
typedef NoteLine = ({String text, bool bullet, bool heading});

/// Eine Version aus CHANGELOG.md.
typedef Change = ({String version, DateTime date, List<NoteLine> lines});

final _heading = RegExp(r'^(?:#+\s*(.+)|\*\*([^*]+)\*\*)$');

List<NoteLine> noteLines(String text) {
  final out = <NoteLine>[];
  for (final raw in text.split('\n')) {
    final line = raw
        .trim()
        .replaceAll('`', '')
        .replaceAllMapped(RegExp(r'\[([^\]]+)\]\([^)]*\)'), (m) => m[1]!);
    if (line.isEmpty) continue;
    final heading = _heading.firstMatch(line);
    final bullet = RegExp(r'^[-*]\s+(.+)$').firstMatch(line);
    out.add((
      text: heading?[1] ?? heading?[2] ?? bullet?[1] ?? line,
      bullet: bullet != null,
      heading: heading != null,
    ));
  }
  return out;
}

/// Nur was neu ist: ohne die Warnung davor, die in der App ohnehin steht, und
/// ohne Hinweise für alle, die von Hand herunterladen.
List<NoteLine> releaseNotes(String body) {
  final lines =
      noteLines(body.split(RegExp(r'^#+ *Checksums', multiLine: true))[0]);
  final first = lines.indexWhere((l) => l.heading || l.bullet);
  return [
    for (final l in lines.skip(first < 0 ? 0 : first))
      if (!l.text.startsWith('Installs over')) l,
  ];
}

List<Change> parseChangelog(String text) {
  final head =
      RegExp(r'^## (\d+\.\d+\.\d+) - (\d{4}-\d{2}-\d{2})$', multiLine: true);
  final found = head.allMatches(text).toList();
  return [
    for (final (i, m) in found.indexed)
      (
        version: m[1]!,
        date: DateTime.parse('${m[2]}T00:00:00Z'),
        lines: noteLines(text.substring(
            m.end, i + 1 < found.length ? found[i + 1].start : null)),
      ),
  ];
}
