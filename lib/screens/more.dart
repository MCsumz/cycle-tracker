import 'dart:convert';
import 'dart:io' show Platform;
import 'dart:math';

import 'package:file_picker/file_picker.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:share_plus/share_plus.dart';

import '../app_lock.dart';
import '../doc.dart';
import '../log.dart';
import '../models.dart';
import '../reminders.dart';
import '../save_file.dart';
import '../store.dart';
import '../sync/home_sync.dart';
import '../ui.dart';
import '../update.dart';
import '../version.dart';
import '../widgets/liquid_glass.dart';
import '../widgets/motion.dart';
import '../widgets/settings_group.dart';
import 'qr_screens.dart';
import 'sync_screen.dart';
import 'update_view.dart';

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

class UsualLengthTile extends StatelessWidget {
  const UsualLengthTile({super.key, required this.store});
  final Store store;

  @override
  Widget build(BuildContext context) {
    final l = context.l;
    final u = store.data.usualLength;
    return ListTile(
      contentPadding: EdgeInsets.zero,
      title: Text(l.usualTitle),
      subtitle: Text(u == null
          ? l.usualUnknown
          : l.usualValue(u.shortest, u.longest, u.typical)),
      trailing: const Icon(Icons.edit_outlined),
      onTap: () => showDialog<void>(
        context: context,
        builder: (_) => UsualLengthDialog(store: store),
      ),
    );
  }
}

class UsualLengthDialog extends StatefulWidget {
  const UsualLengthDialog({super.key, required this.store});
  final Store store;

  @override
  State<UsualLengthDialog> createState() => _UsualLengthDialogState();
}

class _UsualLengthDialogState extends State<UsualLengthDialog> {
  late final _old = widget.store.data.usualLength;
  late int _shortest = _old?.shortest ?? 26;
  late int _typical = _old?.typical ?? 28;
  late int _longest = _old?.longest ?? 30;

  Widget _row(String label, int value, void Function(int) set) {
    final l = context.l;
    Widget button(IconData icon, String tooltip, int to) => IconButton(
          tooltip: tooltip,
          icon: Icon(icon),
          onPressed: to < UsualLength.min || to > UsualLength.max
              ? null
              : () => setState(() => set(to)),
        );
    return Row(
      children: [
        Expanded(child: Text(label)),
        button(Icons.remove, l.less(label), value - 1),
        SizedBox(
          width: 28,
          child: Text('$value',
              textAlign: TextAlign.center,
              style: Theme.of(context).textTheme.titleMedium),
        ),
        button(Icons.add, l.moreOf(label), value + 1),
      ],
    );
  }

  @override
  Widget build(BuildContext context) {
    final l = context.l;
    return AlertDialog(
      scrollable: true,
      title: Text(l.usualTitle),
      content: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(l.usualText),
          const SizedBox(height: 12),
          // Die drei Werte schieben einander mit, damit sie immer passen.
          _row(l.usualShortest, _shortest, (v) {
            _shortest = v;
            _typical = max(_typical, v);
            _longest = max(_longest, v);
          }),
          _row(l.usualMostly, _typical, (v) {
            _typical = v;
            _shortest = min(_shortest, v);
            _longest = max(_longest, v);
          }),
          _row(l.usualLongest, _longest, (v) {
            _longest = v;
            _typical = min(_typical, v);
            _shortest = min(_shortest, v);
          }),
        ],
      ),
      actions: [
        if (_old != null)
          TextButton(
            onPressed: () {
              widget.store.setUsualLength(null);
              Navigator.pop(context);
            },
            child: Text(l.delete),
          ),
        TextButton(
            onPressed: () => Navigator.pop(context), child: Text(l.cancel)),
        FilledButton(
          onPressed: () {
            widget.store
                .setUsualLength(UsualLength(_shortest, _typical, _longest));
            Navigator.pop(context);
          },
          child: Text(l.save),
        ),
      ],
    );
  }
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

/// Hell oder dunkel und die Farbe der App.
class LookPicker extends StatelessWidget {
  const LookPicker({super.key, required this.store});
  final Store store;

  @override
  Widget build(BuildContext context) {
    final l = context.l;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            const Icon(Icons.brightness_6_outlined),
            const SizedBox(width: 14),
            Expanded(child: Text(l.look)),
            DropdownButton<ThemeMode>(
              value: store.themeMode,
              underline: const SizedBox.shrink(),
              onChanged: (m) => store.setThemeMode(m!),
              items: [
                DropdownMenuItem(
                    value: ThemeMode.system, child: Text(l.languageSystem)),
                DropdownMenuItem(
                    value: ThemeMode.light, child: Text(l.lookLight)),
                DropdownMenuItem(
                    value: ThemeMode.dark, child: Text(l.lookDark)),
              ],
            ),
          ],
        ),
        const SizedBox(height: 8),
        Row(
          children: [
            const Icon(Icons.palette_outlined),
            const SizedBox(width: 14),
            Expanded(child: Text(l.accent)),
          ],
        ),
        Row(
          children: [
            for (final a in Accent.values)
              Expanded(
                child: _Swatch(
                  accent: a,
                  selected: a == store.accent,
                  onTap: () => store.setAccent(a),
                ),
              ),
          ],
        ),
        Text(l.accentSub, style: Theme.of(context).textTheme.bodySmall),
        const SizedBox(height: 8),
        if (GlassShader.supported)
          SwitchListTile(
            contentPadding: EdgeInsets.zero,
            title: Text(l.glassMenu),
            subtitle: Text(l.glassMenuSub),
            value: store.glassMenu,
            onChanged: store.setGlassMenu,
          ),
      ],
    );
  }
}

class _Swatch extends StatelessWidget {
  const _Swatch(
      {required this.accent, required this.selected, required this.onTap});
  final Accent accent;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) => Semantics(
        button: true,
        selected: selected,
        inMutuallyExclusiveGroup: true,
        child: IconButton(
          tooltip: context.l.accentName(accent.name),
          padding: EdgeInsets.zero,
          onPressed: onTap,
          icon: AnimatedContainer(
            duration: Duration(milliseconds: motionOff(context) ? 0 : 220),
            width: 34,
            height: 34,
            decoration: BoxDecoration(
              color: accent.color,
              shape: BoxShape.circle,
              border: Border.all(
                  width: selected ? 3 : 0,
                  color: selected
                      ? Theme.of(context).colorScheme.onSurface
                      : accent.color),
            ),
            child: selected
                ? const Icon(Icons.check, size: 18, color: Colors.white)
                : null,
          ),
        ),
      );
}

/// Seite für freiwillige Spenden. Solange hier nichts steht, zeigt die App
/// keinen Knopf dafür.
const donateUrl = 'https://www.paypal.me/MCsumzz';

/// Ganz unten und immer zu sehen: welche App das ist, wer sie macht, Probleme
/// melden, Spenden.
class AppSignature extends StatelessWidget {
  const AppSignature({super.key, required this.phone, this.donate = donateUrl});
  static const author = 'Marcell Marko';
  static final page = Uri.https('github.com', '/MCsumz');

  final UpdatePhone phone;
  final String donate;

  @override
  Widget build(BuildContext context) {
    final l = context.l;
    final theme = Theme.of(context);
    final soft = theme.colorScheme.onSurfaceVariant;
    return Padding(
      padding: const EdgeInsets.only(top: 16),
      child: Column(
        children: [
          ExcludeSemantics(
            child: ClipRRect(
              borderRadius: BorderRadius.circular(15),
              child: Image.asset('assets/icon.png',
                  width: 64,
                  height: 64,
                  // In der Größe, in der es zu sehen ist, statt 1024.
                  cacheWidth:
                      (64 * MediaQuery.devicePixelRatioOf(context)).round()),
            ),
          ),
          const SizedBox(height: 8),
          Text('Cycle Tracker', style: theme.textTheme.titleLarge),
          Text(l.appVersion(appVersion),
              style: theme.textTheme.bodyMedium?.copyWith(color: soft)),
          TextButton(
            onPressed: () => _open(context, page),
            child: Text('${l.developedBy(author)}\ngithub.com/MCsumz',
                textAlign: TextAlign.center),
          ),
          Wrap(
            alignment: WrapAlignment.center,
            children: [
              TextButton.icon(
                onPressed: () => _open(
                    context,
                    Uri.https(
                        'github.com', '/MCsumz/cycle-tracker/issues/new', {
                      'body': '${l.reportHint}\n\n\n\n'
                          'Cycle Tracker $appVersion, '
                          '${Platform.isIOS ? 'iPhone' : 'Android'}',
                    })),
                icon: const Icon(Icons.bug_report_outlined, size: 18),
                label: Text(l.reportProblem),
              ),
              if (donate.isNotEmpty)
                TextButton.icon(
                  onPressed: () => _open(context, Uri.parse(donate)),
                  icon: const Icon(Icons.favorite_border, size: 18),
                  label: Text(l.donate),
                ),
            ],
          ),
          Text(l.reportHint,
              textAlign: TextAlign.center,
              style: theme.textTheme.bodySmall?.copyWith(color: soft)),
        ],
      ),
    );
  }

  Future<void> _open(BuildContext context, Uri uri) async {
    final messenger = ScaffoldMessenger.of(context);
    try {
      await phone.open(uri);
    } catch (e) {
      appLog.error('open link', e);
      messenger
          .showSnackBar(SnackBar(content: Text('${uri.replace(query: '')}')));
    }
  }
}

class ReminderSettings extends StatelessWidget {
  const ReminderSettings({super.key, required this.reminders});
  final Reminders reminders;

  @override
  Widget build(BuildContext context) => ListenableBuilder(
        listenable: reminders,
        builder: (context, _) {
          final l = context.l;
          final minutes = reminders.temperatureMinutes;
          return Column(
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
            ],
          );
        },
      );

  void _report(BuildContext context, bool ok) {
    if (ok) return;
    ScaffoldMessenger.of(context)
        .showSnackBar(SnackBar(content: Text(context.l.remindDenied)));
  }
}

class LockSettings extends StatelessWidget {
  const LockSettings({super.key, required this.lock});
  final AppLock lock;

  @override
  Widget build(BuildContext context) => ListenableBuilder(
        listenable: lock,
        builder: (context, _) {
          final l = context.l;
          return Column(
            children: [
              SwitchListTile(
                contentPadding: EdgeInsets.zero,
                title: Text(l.lockTitle),
                subtitle: Text(l.lockSub),
                value: lock.enabled,
                onChanged: (on) => _setLock(context, on),
              ),
              if (lock.enabled)
                ListTile(
                  contentPadding: EdgeInsets.zero,
                  title: Text(l.pinChange),
                  subtitle: Text(l.pinChangeSub),
                  trailing: const Icon(Icons.chevron_right),
                  onTap: () => _changePin(context),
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
            ],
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

  Future<void> _changePin(BuildContext context) async {
    if (await PinPage.open(context, lock, create: false) == null) return;
    if (!context.mounted) return;
    final pin = await PinPage.open(context, lock, create: true);
    if (pin == null) return;
    await lock.setPin(pin);
    if (!context.mounted) return;
    ScaffoldMessenger.of(context)
        .showSnackBar(SnackBar(content: Text(context.l.pinChanged)));
  }
}

class MoreScreen extends StatelessWidget {
  const MoreScreen(
      {super.key,
      required this.store,
      required this.sync,
      required this.reminders,
      required this.lock,
      required this.updater});
  final Store store;
  final HomeSync sync;
  final Reminders reminders;
  final AppLock lock;
  final Updater updater;

  @override
  Widget build(BuildContext context) {
    final l = context.l;
    void open(Widget screen) => Navigator.push(
        context,
        MaterialPageRoute<void>(
            settings: RouteSettings(name: '${screen.runtimeType}'),
            builder: (_) => screen));
    final active = [
      if (store.data.specialSituation) l.specialTitle,
      if (store.data.strictMode) l.strictTitle,
    ];
    return ListView(
      padding: EdgeInsets.fromLTRB(
          16, 8, 16, 24 + MediaQuery.paddingOf(context).bottom),
      children: staggered([
        for (final group in [
          SettingsGroup(
            icon: Icons.rule,
            color: Accent.plum.color,
            title: l.setCalculation,
            // Was davon gilt, soll man auch sehen, wenn sie zu ist.
            subtitle: active.isEmpty ? null : active.join(', '),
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
              UsualLengthTile(store: store),
              const Divider(),
              SpecialSwitch(store: store),
            ],
          ),
          ListenableBuilder(
            listenable: sync,
            builder: (context, _) => SettingsGroup(
              icon: Icons.cloud_sync,
              color: Accent.blue.color,
              title: l.twoPhones,
              subtitle: sync.configured ? syncStatus(l, sync) : null,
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
          SettingsGroup(
            icon: Icons.notifications,
            color: Accent.copper.color,
            title: l.reminders,
            subtitle: l.thisPhone,
            children: [ReminderSettings(reminders: reminders)],
          ),
          SettingsGroup(
            icon: Icons.lock,
            color: Accent.violet.color,
            title: l.setSafety,
            subtitle: l.thisPhone,
            children: [LockSettings(lock: lock)],
          ),
          SettingsGroup(
            icon: Icons.palette,
            color: Accent.ocean.color,
            title: l.setLook,
            subtitle: l.thisPhone,
            children: [LanguagePicker(store: store), LookPicker(store: store)],
          ),
          SettingsGroup(
            icon: Icons.save_alt,
            color: Accent.graphite.color,
            title: l.backup,
            children: [
              Text(l.backupText),
              const SizedBox(height: 10),
              OutlinedButton.icon(
                onPressed: () => saveFile(
                    context,
                    'cycle-tracker-${dayKey(store.today)}.json',
                    'application/json',
                    () async => utf8.encode(store.doc.encode())),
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
                    appLog.clear();
                  }
                },
                icon: const Icon(Icons.delete_outline),
                label: Text(l.deleteAll),
              ),
            ],
          ),
          SettingsGroup(
            icon: Icons.menu_book,
            color: const Color(0xFFA87400),
            title: l.goodToKnow,
            // Die Warnung steht auch da, wenn sie zu ist.
            subtitle: l.fact2Title,
            children: const [FactList()],
          ),
          ListenableBuilder(
            listenable: updater,
            builder: (context, _) => SettingsGroup(
              icon: Icons.info,
              color: const Color(0xFF7D5A4F),
              title: l.setAbout,
              subtitle: switch (updater.available) {
                final r? => l.updateFound(r.version),
                null => l.appVersion(appVersion),
              },
              badge: updater.available != null,
              children: [AppRows(updater: updater)],
            ),
          ),
        ])
          Padding(padding: const EdgeInsets.only(bottom: 10), child: group),
        AppSignature(phone: updater.phone),
      ]),
    );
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
