import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../notes.dart';
import '../ui.dart';
import '../update.dart';
import '../version.dart';

/// Was sich in jeder Version geändert hat, die neueste oben.
class ChangesScreen extends StatefulWidget {
  const ChangesScreen({super.key, required this.updater});
  final Updater updater;

  @override
  State<ChangesScreen> createState() => _ChangesScreenState();
}

class _ChangesScreenState extends State<ChangesScreen> {
  List<Change> _changes = const [];

  /// Schon veröffentlicht, aber nicht installiert.
  List<Change> _newer = const [];

  @override
  void initState() {
    super.initState();
    _load();
    _loadNewer();
  }

  /// Von GitHub, damit nach ausgelassenen Versionen nichts fehlt. Bis es da
  /// ist und ohne Verbindung steht oben nur die neueste.
  Future<void> _loadNewer() async {
    final text = await widget.updater.client.changelog();
    if (text == null || !mounted) return;
    setState(() => _newer = [
          for (final c in parseChangelog(text))
            if (Release.isNewer(c.version, widget.updater.current)) c,
        ]);
  }

  Future<void> _load() async {
    final text = await rootBundle.loadString('CHANGELOG.md', cache: false);
    if (mounted) setState(() => _changes = parseChangelog(text));
  }

  @override
  Widget build(BuildContext context) => Scaffold(
        appBar: AppBar(title: Text(context.l.updateNews)),
        body: ListenableBuilder(
          listenable: widget.updater,
          builder: (context, _) {
            final l = context.l;
            final r = widget.updater.available;
            final cards = [
              if (l.localeName != 'en')
                Text(l.changesEnglish,
                    style: Theme.of(context).textTheme.bodySmall),
              if (r != null &&
                  r.notes.isNotEmpty &&
                  !_newer.any((c) => c.version == r.version))
                _Card(
                    version: r.version,
                    chip: l.updateBadge,
                    lines: releaseNotes(r.notes)),
              for (final c in _newer)
                _Card(
                  version: c.version,
                  date: l.shortDate(c.date),
                  chip: l.updateBadge,
                  lines: c.lines,
                ),
              for (final c in _changes)
                _Card(
                  version: c.version,
                  date: l.shortDate(c.date),
                  chip: c.version == appVersion ? l.changesInstalled : null,
                  lines: c.lines,
                ),
            ];
            return ListView.separated(
              padding: EdgeInsets.fromLTRB(
                  16, 8, 16, 24 + MediaQuery.paddingOf(context).bottom),
              itemCount: cards.length,
              separatorBuilder: (_, __) => const SizedBox(height: 12),
              itemBuilder: (_, i) => cards[i],
            );
          },
        ),
      );
}

class _Card extends StatelessWidget {
  const _Card(
      {required this.version, this.date, this.chip, required this.lines});
  final String version;
  final String? date;
  final String? chip;
  final List<NoteLine> lines;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Section(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              Text(version, style: theme.textTheme.titleLarge),
              const SizedBox(width: 10),
              if (chip != null) NewsBadge(chip!),
              Expanded(
                child: Text(date ?? '',
                    textAlign: TextAlign.end, style: theme.textTheme.bodySmall),
              ),
            ],
          ),
          const SizedBox(height: 10),
          NotesText(lines),
        ],
      ),
    );
  }
}

/// Kleines Schild in der Farbe der App.
class NewsBadge extends StatelessWidget {
  const NewsBadge(this.text, {super.key});
  final String text;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 3),
      decoration: BoxDecoration(
        color: theme.colorScheme.primary,
        borderRadius: BorderRadius.circular(20),
      ),
      child: Text(text,
          style: theme.textTheme.labelSmall
              ?.copyWith(color: theme.colorScheme.onPrimary)),
    );
  }
}

/// Überschriften, Punkte und Absätze.
class NotesText extends StatelessWidget {
  const NotesText(this.lines, {super.key});
  final List<NoteLine> lines;

  static final _marked = RegExp(r'\*\*(.+?)\*\*|\*(.+?)\*');

  TextSpan _span(String text) {
    final out = <TextSpan>[];
    var end = 0;
    for (final m in _marked.allMatches(text)) {
      out
        ..add(TextSpan(text: text.substring(end, m.start)))
        ..add(TextSpan(
            text: m[1] ?? m[2],
            style: m[1] != null
                ? const TextStyle(fontWeight: FontWeight.w700)
                : const TextStyle(fontStyle: FontStyle.italic)));
      end = m.end;
    }
    return TextSpan(children: [...out, TextSpan(text: text.substring(end))]);
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        for (final (i, l) in lines.indexed)
          Padding(
            padding: EdgeInsets.only(top: i == 0 ? 0 : (l.heading ? 12 : 8)),
            child: l.heading
                ? Text(l.text, style: theme.textTheme.titleSmall)
                : l.bullet
                    ? Row(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          ExcludeSemantics(
                              child: Text('•  ',
                                  style: TextStyle(
                                      color: theme.colorScheme.primary))),
                          Expanded(child: Text.rich(_span(l.text))),
                        ],
                      )
                    : Text.rich(_span(l.text)),
          ),
      ],
    );
  }
}
