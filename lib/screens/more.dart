import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:share_plus/share_plus.dart';

import '../store.dart';
import '../ui.dart';

const facts = [
  (
    Icons.calendar_month,
    'Rot sind mehr Tage, als man denkt',
    'Fruchtbar sind rund 6 Tage pro Zyklus: Spermien überleben bis zu 5 Tage, '
        'die Eizelle etwa einen halben bis einen Tag. Weil der Kalender den Eisprung nur '
        'schätzt, braucht es davor und danach Reserve. Ohne Messung sind '
        'deshalb etwa 12 bis 18 Tage rot.'
  ),
  (
    Icons.percent,
    'Der Kalender allein ist nicht sehr sicher',
    'Bei einer vergleichbaren Kalendermethode (Standard Days) werden im '
        'Alltag etwa 13 von 100 Frauen im ersten Jahr schwanger. Auch bei '
        'fehlerfreier Anwendung sind es rund 5.'
  ),
  (
    Icons.thermostat,
    'Temperatur macht den Unterschied',
    'Mit täglicher Basaltemperatur und Zervixschleim, nach festen Regeln '
        'gelernt (Sensiplan), sind es im Alltag unter 2 von 100. Mit '
        'bestätigtem Temperaturanstieg gibt die App früher frei und muss den '
        'Eisprung nicht schätzen.'
  ),
  (
    Icons.block,
    'Wann die Regeln nicht gelten',
    'Stillzeit, nach einer Geburt oder Fehlgeburt, nach Absetzen von Pille '
        'oder Hormonspirale, Wechseljahre, stark schwankende Zyklen, manche '
        'Medikamente und Erkrankungen.'
  ),
  (
    Icons.health_and_safety_outlined,
    'Ohne Gewähr',
    'Diese App ist ein privates Hilfsmittel und kein geprüftes '
        'Medizinprodukt. Sie garantiert keine Verhütung und schützt nicht vor '
        'Infektionen. An roten Tagen und im Zweifel verhüten.'
  ),
];

class FactList extends StatelessWidget {
  const FactList({super.key});

  @override
  Widget build(BuildContext context) => Column(
        children: [
          for (final (icon, title, text) in facts)
            Padding(
              padding: const EdgeInsets.symmetric(vertical: 8),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Icon(icon, color: Theme.of(context).colorScheme.primary),
                  const SizedBox(width: 14),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(title,
                            style:
                                const TextStyle(fontWeight: FontWeight.w700)),
                        Text(text),
                      ],
                    ),
                  ),
                ],
              ),
            ),
        ],
      );
}

class SpecialSwitch extends StatelessWidget {
  const SpecialSwitch({super.key, required this.store});
  final Store store;

  @override
  Widget build(BuildContext context) => SwitchListTile(
        contentPadding: EdgeInsets.zero,
        title: const Text('Besondere Situation'),
        subtitle: const Text(
            'Stillzeit, kürzlich schwanger, hormonelle Verhütung aktuell oder '
            'vor Kurzem abgesetzt, Wechseljahre. Dann bleibt alles rot, bis '
            'wieder regelmäßige Zyklen da sind.'),
        value: store.data.specialSituation,
        onChanged: store.setSpecialSituation,
      );
}

class MoreScreen extends StatelessWidget {
  const MoreScreen({super.key, required this.store});
  final Store store;

  @override
  Widget build(BuildContext context) => ListView(
        padding: const EdgeInsets.fromLTRB(16, 8, 16, 24),
        children: [
          Section(
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
              child: SpecialSwitch(store: store)),
          const SizedBox(height: 12),
          Section(
            title: 'Daten',
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                const Text(
                    'Die App schickt nichts ins Internet: kein Konto, kein '
                    'Server. Für das zweite Handy: hier teilen, dort den '
                    'Text einfügen. Der Text enthält alle Einträge.'),
                const SizedBox(height: 10),
                FilledButton.tonalIcon(
                  onPressed: () => _export(context),
                  icon: const Icon(Icons.ios_share),
                  label: const Text('Daten teilen / sichern'),
                ),
                OutlinedButton.icon(
                  onPressed: () => _import(context),
                  icon: const Icon(Icons.download),
                  label: const Text('Daten einfügen'),
                ),
                TextButton.icon(
                  onPressed: () async {
                    if (await confirm(context, 'Alle Daten löschen?',
                        'Alle Perioden und Einträge werden endgültig gelöscht.',
                        yes: 'Löschen')) {
                      await store.deleteAll();
                    }
                  },
                  icon: const Icon(Icons.delete_outline),
                  label: const Text('Alle Daten löschen'),
                ),
              ],
            ),
          ),
          const SizedBox(height: 12),
          const Section(title: 'Gut zu wissen', child: FactList()),
          const SizedBox(height: 16),
          Text('Cycle Tracker 0.1.0',
              textAlign: TextAlign.center,
              style: Theme.of(context).textTheme.bodySmall),
        ],
      );

  Future<void> _export(BuildContext context) async {
    final box = context.findRenderObject() as RenderBox?;
    await SharePlus.instance.share(ShareParams(
      text: store.export(),
      subject: 'Cycle Tracker Daten',
      sharePositionOrigin:
          box == null ? null : box.localToGlobal(Offset.zero) & box.size,
    ));
  }

  Future<void> _import(BuildContext context) async {
    final text = await showDialog<String>(
        context: context, builder: (_) => const _ImportDialog());
    if (text == null || !context.mounted) return;
    final messenger = ScaffoldMessenger.of(context);
    if (store.data.periods.isNotEmpty || store.data.logs.isNotEmpty) {
      final ok = await confirm(context, 'Daten ersetzen?',
          'Die Einträge auf diesem Gerät werden durch die eingefügten ersetzt.',
          yes: 'Ersetzen');
      if (!ok) return;
    }
    try {
      await store.import(text);
      messenger
          .showSnackBar(const SnackBar(content: Text('Daten übernommen.')));
    } on FormatException {
      messenger.showSnackBar(const SnackBar(
          content: Text('Das sind keine Daten aus dem Cycle Tracker.')));
    }
  }
}

class _ImportDialog extends StatefulWidget {
  const _ImportDialog();

  @override
  State<_ImportDialog> createState() => _ImportDialogState();
}

class _ImportDialogState extends State<_ImportDialog> {
  final _text = TextEditingController();

  @override
  void dispose() {
    _text.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => AlertDialog(
        title: const Text('Daten einfügen'),
        content: TextField(
          controller: _text,
          minLines: 3,
          maxLines: 6,
          decoration: InputDecoration(
            border: const OutlineInputBorder(),
            suffixIcon: IconButton(
              tooltip: 'Aus Zwischenablage',
              icon: const Icon(Icons.content_paste),
              onPressed: () async {
                final d = await Clipboard.getData(Clipboard.kTextPlain);
                if (d?.text != null) _text.text = d!.text!;
              },
            ),
          ),
        ),
        actions: [
          TextButton(
              onPressed: () => Navigator.pop(context),
              child: const Text('Abbrechen')),
          FilledButton(
              onPressed: () => Navigator.pop(context, _text.text),
              child: const Text('Übernehmen')),
        ],
      );
}
