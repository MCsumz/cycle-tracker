import 'dart:convert';

import 'package:file_picker/file_picker.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:share_plus/share_plus.dart';

import '../app_lock.dart';
import '../doc.dart';
import '../models.dart';
import '../reminders.dart';
import '../store.dart';
import '../sync/home_sync.dart';
import '../ui.dart';
import 'qr_screens.dart';
import 'sync_screen.dart';

const appVersion = '0.3.2';

class FactList extends StatelessWidget {
  const FactList({super.key});

  @override
  Widget build(BuildContext context) {
    final l = context.l;
    return Column(
      children: [
        for (final (icon, title, text) in [
          (Icons.calendar_month, l.fact1Title, l.fact1Text),
          (Icons.percent, l.fact2Title, l.fact2Text),
          (Icons.thermostat, l.fact3Title, l.fact3Text),
          (Icons.block, l.fact4Title, l.fact4Text),
          (Icons.health_and_safety_outlined, l.fact5Title, l.fact5Text),
        ])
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
                          style: const TextStyle(fontWeight: FontWeight.w700)),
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
}

class SpecialSwitch extends StatelessWidget {
  const SpecialSwitch({super.key, required this.store});
  final Store store;

  @override
  Widget build(BuildContext context) => SwitchListTile(
        contentPadding: EdgeInsets.zero,
        title: Text(context.l.specialTitle),
        subtitle: Text(context.l.specialSub),
        value: store.data.specialSituation,
        onChanged: store.setSpecialSituation,
      );
}

class LanguagePicker extends StatelessWidget {
  const LanguagePicker({super.key, required this.store});
  final Store store;

  @override
  Widget build(BuildContext context) => Row(
        children: [
          const Icon(Icons.language),
          const SizedBox(width: 14),
          Expanded(child: Text(context.l.language)),
          DropdownButton<String>(
            value: store.language ?? '',
            underline: const SizedBox.shrink(),
            onChanged: (v) => store.setLanguage(v!.isEmpty ? null : v),
            items: [
              DropdownMenuItem(
                  value: '', child: Text(context.l.languageSystem)),
              const DropdownMenuItem(value: 'de', child: Text('Deutsch')),
              const DropdownMenuItem(value: 'en', child: Text('English')),
              const DropdownMenuItem(value: 'hu', child: Text('Magyar')),
            ],
          ),
        ],
      );
}

/// Einstellungen, die nur für dieses Handy gelten.
class PhoneSettings extends StatelessWidget {
  const PhoneSettings(
      {super.key,
      required this.store,
      required this.reminders,
      required this.lock});
  final Store store;
  final Reminders reminders;
  final AppLock lock;

  @override
  Widget build(BuildContext context) => ListenableBuilder(
        listenable: Listenable.merge([reminders, lock]),
        builder: (context, _) {
          final l = context.l;
          final minutes = reminders.temperatureMinutes;
          return Section(
            title: l.thisPhone,
            child: Column(
              children: [
                SwitchListTile(
                  contentPadding: EdgeInsets.zero,
                  title: Text(l.remindPeriod),
                  subtitle: Text(l.remindPeriodSub),
                  value: reminders.period,
                  onChanged: (on) async {
                    final ok = await reminders.setPeriod(on);
                    if (context.mounted) _report(context, ok);
                  },
                ),
                SwitchListTile(
                  contentPadding: EdgeInsets.zero,
                  title: Text(l.remindTemperature),
                  subtitle: Text(minutes == null
                      ? l.remindTemperatureSub
                      : l.remindAt(l.time(DateTime(2024, 1, 1, 0, minutes)))),
                  value: minutes != null,
                  onChanged: (on) async {
                    if (!on) {
                      await reminders.setTemperature(null);
                      return;
                    }
                    final t = await showTimePicker(
                      context: context,
                      initialTime: const TimeOfDay(hour: 6, minute: 30),
                    );
                    if (t == null) return;
                    final ok =
                        await reminders.setTemperature(t.hour * 60 + t.minute);
                    if (context.mounted) _report(context, ok);
                  },
                ),
                SwitchListTile(
                  contentPadding: EdgeInsets.zero,
                  title: Text(l.lockTitle),
                  subtitle: Text(l.lockSub),
                  value: lock.enabled,
                  onChanged: (on) => _setLock(context, on),
                ),
                if (lock.enabled)
                  FutureBuilder(
                    future: lock.availableBiometric(),
                    builder: (context, kind) => kind.data == null
                        ? const SizedBox.shrink()
                        : SwitchListTile(
                            contentPadding: EdgeInsets.zero,
                            title: Text(l.unlockWith(l.biometric(kind.data!))),
                            subtitle: Text(l.unlockWithSub),
                            value: lock.biometric,
                            onChanged: (on) => lock.setBiometric(on, l),
                          ),
                  ),
                const Divider(),
                LanguagePicker(store: store),
              ],
            ),
          );
        },
      );

  Future<void> _setLock(BuildContext context, bool on) async {
    final l = context.l;
    final pin = await PinPage.open(context, lock, create: on);
    if (pin == null) return;
    if (!on) {
      await lock.disable();
      return;
    }
    await lock.setPin(pin);
    // Fingerabdruck oder Gesicht gleich mit einrichten.
    if (await lock.availableBiometric() != null) {
      await lock.setBiometric(true, l);
    }
  }

  void _report(BuildContext context, bool ok) {
    if (ok) return;
    ScaffoldMessenger.of(context)
        .showSnackBar(SnackBar(content: Text(context.l.remindDenied)));
  }
}

class MoreScreen extends StatelessWidget {
  const MoreScreen(
      {super.key,
      required this.store,
      required this.sync,
      required this.reminders,
      required this.lock});
  final Store store;
  final HomeSync sync;
  final Reminders reminders;
  final AppLock lock;

  @override
  Widget build(BuildContext context) {
    final l = context.l;
    void open(Widget screen) => Navigator.push(
        context, MaterialPageRoute<void>(builder: (_) => screen));
    return ListView(
      padding: const EdgeInsets.fromLTRB(16, 8, 16, 24),
      children: [
        Section(
          title: l.twoPhones,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text(l.twoPhonesText),
              const SizedBox(height: 10),
              FilledButton.tonalIcon(
                onPressed: () => open(SyncScreen(store: store, sync: sync)),
                icon: const Icon(Icons.sync),
                label: Text(l.homeSync),
              ),
              OutlinedButton.icon(
                onPressed: () => open(ShowQrScreen(store: store)),
                icon: const Icon(Icons.qr_code),
                label: Text(l.showQr),
              ),
              OutlinedButton.icon(
                onPressed: () => scanQr(context, store, sync),
                icon: const Icon(Icons.qr_code_scanner),
                label: Text(l.scanQr),
              ),
            ],
          ),
        ),
        const SizedBox(height: 12),
        Section(
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
          child: Column(
            children: [
              SwitchListTile(
                contentPadding: EdgeInsets.zero,
                title: Text(l.strictTitle),
                subtitle: Text(l.strictSub),
                value: store.data.strictMode,
                onChanged: (on) async {
                  if (on ||
                      await confirm(context, l.strictOffTitle, l.strictOffText,
                          yes: l.turnOff)) {
                    await store.setStrictMode(on);
                  }
                },
              ),
              const Divider(),
              SpecialSwitch(store: store),
            ],
          ),
        ),
        const SizedBox(height: 12),
        PhoneSettings(store: store, reminders: reminders, lock: lock),
        const SizedBox(height: 12),
        Section(
          title: l.backup,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text(l.backupText),
              const SizedBox(height: 10),
              OutlinedButton.icon(
                onPressed: () => _saveFile(context),
                icon: const Icon(Icons.save_alt),
                label: Text(l.saveFile),
              ),
              OutlinedButton.icon(
                onPressed: () => _openFile(context),
                icon: const Icon(Icons.folder_open),
                label: Text(l.openFile),
              ),
              Builder(
                builder: (context) => OutlinedButton.icon(
                  onPressed: () => _export(context),
                  icon: const Icon(Icons.ios_share),
                  label: Text(l.shareData),
                ),
              ),
              OutlinedButton.icon(
                onPressed: () => showDialog<void>(
                  context: context,
                  builder: (_) => ImportDialog(store: store),
                ),
                icon: const Icon(Icons.content_paste),
                label: Text(l.pasteData),
              ),
              TextButton.icon(
                onPressed: () async {
                  if (await confirm(context, l.deleteAllTitle, l.deleteAllText,
                      yes: l.delete)) {
                    // Erst trennen, sonst holt der Abgleich alles zurück.
                    await sync.disconnect();
                    await store.deleteAll();
                  }
                },
                icon: const Icon(Icons.delete_outline),
                label: Text(l.deleteAll),
              ),
            ],
          ),
        ),
        const SizedBox(height: 12),
        Section(title: l.goodToKnow, child: const FactList()),
        const SizedBox(height: 16),
        Text('Cycle Tracker $appVersion',
            textAlign: TextAlign.center,
            style: Theme.of(context).textTheme.bodySmall),
      ],
    );
  }

  Future<void> _saveFile(BuildContext context) async {
    final l = context.l;
    final messenger = ScaffoldMessenger.of(context);
    String text;
    try {
      final uri = await FilePicker.saveFile(
        fileName: 'cycle-tracker-${dayKey(store.today)}.json',
        bytes: utf8.encode(store.doc.encode()),
        mimeType: 'application/json',
      );
      if (uri == null) return; // abgebrochen
      text = l.fileSaved;
    } catch (_) {
      text = l.fileNotSaved;
    }
    messenger.showSnackBar(SnackBar(content: Text(text)));
  }

  Future<void> _openFile(BuildContext context) async {
    final l = context.l;
    final messenger = ScaffoldMessenger.of(context);
    final Doc doc;
    final String name;
    try {
      // Kein Filter auf .json: Manche Apps kennen den Dateityp nicht und
      // würden die Datei ausgrauen.
      final file = await FilePicker.pickFile();
      if (file == null) return;
      if ((await file.length() ?? 0) > 20 << 20) throw const FormatException();
      doc = Doc.parse(utf8.decode(await file.readAsBytes()));
      name = file.name;
    } catch (_) {
      messenger.showSnackBar(SnackBar(content: Text(l.dataInvalid)));
      return;
    }
    if (!context.mounted) return;
    await showDialog<void>(
      context: context,
      builder: (_) => ImportDialog(store: store, file: (name: name, doc: doc)),
    );
  }

  Future<void> _export(BuildContext context) async {
    final box = context.findRenderObject() as RenderBox?;
    await SharePlus.instance.share(ShareParams(
      text: store.doc.encodeCompact(),
      subject: context.l.shareSubject,
      sharePositionOrigin:
          box == null ? null : box.localToGlobal(Offset.zero) & box.size,
    ));
  }
}

/// Übernimmt Daten aus eingefügtem Text oder aus einer Datei.
class ImportDialog extends StatefulWidget {
  const ImportDialog({super.key, required this.store, this.file});
  final Store store;
  final ({String name, Doc doc})? file;

  @override
  State<ImportDialog> createState() => _ImportDialogState();
}

class _ImportDialogState extends State<ImportDialog> {
  final _text = TextEditingController();
  bool _invalid = false;

  @override
  void dispose() {
    _text.dispose();
    super.dispose();
  }

  Future<void> _apply({required bool replace}) async {
    final l = context.l;
    final messenger = ScaffoldMessenger.of(context);
    final Doc doc;
    try {
      doc = widget.file?.doc ?? Doc.parse(_text.text);
    } on FormatException {
      setState(() => _invalid = true);
      return;
    }
    if (replace) {
      if (!await confirm(context, l.replaceTitle, l.replaceText,
          yes: l.replace)) {
        return;
      }
      await widget.store.restore(doc);
    } else {
      await widget.store.mergeIn(doc);
    }
    if (mounted) Navigator.pop(context);
    messenger.showSnackBar(SnackBar(content: Text(l.dataTaken)));
  }

  @override
  Widget build(BuildContext context) {
    final l = context.l;
    final data = widget.file?.doc.toData();
    return AlertDialog(
      title: Text(widget.file == null ? l.pasteData : l.openFile),
      content: data != null
          ? Text(
              '${widget.file!.name}\n\n${l.fileContent(data.periods.length, data.logs.length)}')
          : TextField(
              controller: _text,
              minLines: 3,
              maxLines: 6,
              onChanged: (_) => setState(() => _invalid = false),
              decoration: InputDecoration(
                border: const OutlineInputBorder(),
                errorText: _invalid ? l.dataInvalid : null,
                errorMaxLines: 3,
                suffixIcon: IconButton(
                  tooltip: l.fromClipboard,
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
            onPressed: () => Navigator.pop(context), child: Text(l.cancel)),
        TextButton(
            onPressed: () => _apply(replace: true), child: Text(l.replace)),
        FilledButton(
            onPressed: () => _apply(replace: false), child: Text(l.merge)),
      ],
    );
  }
}
