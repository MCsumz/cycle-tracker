import 'dart:async';

import 'package:flutter/material.dart';
import 'package:qr_flutter/qr_flutter.dart';

import '../app_lock.dart';
import '../store.dart';
import '../sync/client.dart';
import '../sync/home_sync.dart';
import '../ui.dart';
import '../widgets/motion.dart';
import '../widgets/pull_to_sync.dart';
import 'qr_screens.dart';

String syncStatus(AppLocalizations l, HomeSync s) => s.running
    ? l.syncRunning
    : switch (s.error) {
        SyncError.unreachable =>
          s.publicAddress == null ? l.syncUnreachable : l.syncNoWay,
        SyncError.passphrase => l.syncWrongPassphrase,
        SyncError.unreadable => l.syncUnreadable,
        SyncError.protocol => l.syncProtocol,
        SyncError.conflict => l.syncConflict,
        SyncError.refused => l.syncRefused,
        null when s.lastSync == null => l.syncNever,
        null when s.isAway => l.syncOkAway(l.time(s.lastSync!)),
        null => l.syncOk(l.time(s.lastSync!)),
      };

/// Von Hand abgleichen und das Ergebnis kurz melden.
/// Mit [run] nur, wenn das Zeichen nicht inzwischen weggeschoben wurde.
Future<void> syncNow(BuildContext context, HomeSync sync,
    [PullRun? run]) async {
  final l = context.l;
  final messenger = ScaffoldMessenger.of(context);
  final ok = await sync.syncNow();
  if (!sync.configured || (run?.dismissed ?? false)) return;
  messenger
    ..hideCurrentSnackBar()
    ..showSnackBar(SnackBar(
      duration: Duration(seconds: ok ? 2 : 4),
      content: Row(
        children: [
          Icon(ok ? Icons.check_circle : Icons.cloud_off,
              color: ok ? const Color(0xFF7BD8A8) : const Color(0xFFFFB4B4)),
          const SizedBox(width: 12),
          Expanded(
            child: Text(ok
                ? l.syncDone
                : sync.error == SyncError.unreachable &&
                        sync.publicAddress == null
                    ? l.syncAway
                    : syncStatus(l, sync)),
          ),
        ],
      ),
    ));
}

/// Liste einer Hauptseite: oben der Stand des Abgleichs, nach unten ziehen
/// gleicht sofort ab.
class SyncList extends StatelessWidget {
  const SyncList({super.key, required this.sync, required this.children});
  final HomeSync sync;
  final List<Widget> children;

  @override
  Widget build(BuildContext context) => ListenableBuilder(
        listenable: sync,
        builder: (context, _) {
          Widget list(ScrollPhysics physics) => ListView(
                padding: EdgeInsets.fromLTRB(
                    16, 8, 16, 24 + MediaQuery.paddingOf(context).bottom),
                physics: physics,
                children: [
                  if (sync.configured) _StatusLine(sync: sync),
                  ...staggered(children),
                ],
              );
          return sync.configured
              ? PullToSync(
                  onSync: (run) => syncNow(context, sync, run),
                  label: context.l.syncRunning,
                  builder: (_, physics) => list(physics))
              : list(const AlwaysScrollableScrollPhysics());
        },
      );
}

/// Dasselbe für eine Seite, die genau den Bildschirm füllt.
class SyncPage extends StatelessWidget {
  const SyncPage({super.key, required this.sync, required this.child});
  final HomeSync sync;
  final Widget child;

  @override
  Widget build(BuildContext context) => ListenableBuilder(
        listenable: sync,
        builder: (context, _) => LayoutBuilder(
          builder: (context, size) => PullToSync(
            onSync: (run) => syncNow(context, sync, run),
            label: context.l.syncRunning,
            builder: (_, physics) => SingleChildScrollView(
              physics: sync.configured
                  ? physics
                  : const NeverScrollableScrollPhysics(),
              child: SizedBox(
                height: size.maxHeight,
                child: Column(
                  children: [
                    if (sync.configured) _StatusLine(sync: sync),
                    Expanded(child: child),
                    // Platz für die Leiste aus Glas.
                    SizedBox(height: MediaQuery.paddingOf(context).bottom),
                  ],
                ),
              ),
            ),
          ),
        ),
      );
}

class _StatusLine extends StatelessWidget {
  const _StatusLine({required this.sync});
  final HomeSync sync;

  @override
  Widget build(BuildContext context) {
    final color = Theme.of(context).colorScheme.onSurfaceVariant;
    return InkWell(
      onTap: () => Navigator.push(
        context,
        MaterialPageRoute<void>(
          settings: const RouteSettings(name: 'SyncScreen'),
          builder: (_) => SyncScreen(store: sync.store, sync: sync),
        ),
      ),
      child: Padding(
        padding: const EdgeInsets.only(bottom: 10, top: 2),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Spin(
              on: sync.running,
              child: Icon(
                sync.running
                    ? Icons.sync
                    : sync.error != null
                        ? Icons.cloud_off_outlined
                        : sync.isAway
                            ? Icons.public
                            : Icons.cloud_done_outlined,
                size: 14,
                color: color,
              ),
            ),
            const SizedBox(width: 6),
            Flexible(
              child: Text(
                syncStatus(context.l, sync),
                style: Theme.of(context)
                    .textTheme
                    .labelSmall
                    ?.copyWith(color: color),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class SyncScreen extends StatefulWidget {
  const SyncScreen({super.key, required this.store, required this.sync});
  final Store store;
  final HomeSync sync;

  @override
  State<SyncScreen> createState() => _SyncScreenState();
}

class _SyncScreenState extends State<SyncScreen> {
  final _form = GlobalKey<FormState>();
  final _address = TextEditingController();
  final _passphrase = TextEditingController();
  final _public = TextEditingController();
  bool _busy = false;
  bool _showCode = false;

  HomeSync get sync => widget.sync;

  @override
  void dispose() {
    if (_showCode) secureWindow(false);
    _address.dispose();
    _passphrase.dispose();
    _public.dispose();
    super.dispose();
  }

  /// Der Code enthält die Schlüssel zu allen Daten.
  void _toggleCode() {
    setState(() => _showCode = !_showCode);
    secureWindow(_showCode);
  }

  Future<void> _changePublic() async {
    final text = await showDialog<String>(
      context: context,
      builder: (_) => _PublicDialog(sync.publicAddress ?? ''),
    );
    if (text == null || !mounted) return;
    await sync.setPublicAddress(text);
    if (mounted) await syncNow(context, sync);
  }

  Future<void> _connect() async {
    if (!_form.currentState!.validate()) return;
    setState(() => _busy = true);
    await sync.configure(_address.text, _passphrase.text,
        publicAddress: _public.text);
    _passphrase.clear();
    await sync.syncNow();
    if (mounted) setState(() => _busy = false);
  }

  Future<void> _disconnect() async {
    final l = context.l;
    if (await confirm(context, '${l.syncDisconnect}?', l.syncDisconnectText,
        yes: l.syncDisconnect)) {
      await sync.disconnect();
      if (mounted && _showCode) _toggleCode();
    }
  }

  @override
  Widget build(BuildContext context) => ListenableBuilder(
        listenable: sync,
        builder: (context, _) => Scaffold(
          appBar: AppBar(title: Text(context.l.homeSync)),
          body: SafeArea(
            top: false,
            child: ListView(
              padding: const EdgeInsets.fromLTRB(16, 8, 16, 24),
              children: [
                Text(context.l.syncIntro),
                const SizedBox(height: 16),
                if (_busy && !sync.running)
                  const Center(child: CircularProgressIndicator())
                else if (sync.configured)
                  ..._status(context.l)
                else
                  ..._setup(context.l),
              ],
            ),
          ),
        ),
      );

  List<Widget> _setup(AppLocalizations l) => [
        FilledButton.icon(
          onPressed: () => scanQr(context, widget.store, sync),
          icon: const Icon(Icons.qr_code_scanner),
          label: Text(l.syncScan),
        ),
        const SizedBox(height: 20),
        Text(l.syncOrEnter),
        const SizedBox(height: 10),
        Form(
          key: _form,
          child: Column(
            children: [
              TextFormField(
                controller: _address,
                keyboardType: TextInputType.url,
                autocorrect: false,
                decoration: InputDecoration(
                  border: const OutlineInputBorder(),
                  labelText: l.syncAddress,
                  hintText: '192.168.0.10',
                ),
                validator: (v) => SyncClient.parseAddress(v ?? '') == null
                    ? l.syncAddressInvalid
                    : null,
              ),
              const SizedBox(height: 12),
              TextFormField(
                controller: _passphrase,
                obscureText: true,
                autocorrect: false,
                enableSuggestions: false,
                decoration: InputDecoration(
                  border: const OutlineInputBorder(),
                  labelText: l.syncPassphrase,
                ),
                validator: (v) =>
                    (v ?? '').length < 8 ? l.syncPassphraseShort : null,
              ),
              const SizedBox(height: 12),
              _PublicField(_public, label: l.syncPublicOptional),
            ],
          ),
        ),
        const SizedBox(height: 12),
        FilledButton.tonal(onPressed: _connect, child: Text(l.syncConnect)),
      ];

  List<Widget> _status(AppLocalizations l) => [
        Section(
          child: Row(
            children: [
              Icon(sync.error == null
                  ? Icons.cloud_done_outlined
                  : Icons.cloud_off_outlined),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(syncStatus(l, sync),
                        style: Theme.of(context).textTheme.titleMedium),
                    Text(sync.address!),
                  ],
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 12),
        Section(
          child: ListTile(
            contentPadding: EdgeInsets.zero,
            leading: const Icon(Icons.public),
            title: Text(l.syncPublic),
            subtitle: Text(sync.publicAddress ?? l.syncPublicNone),
            trailing: const Icon(Icons.edit_outlined, size: 20),
            onTap: sync.running ? null : _changePublic,
          ),
        ),
        if (sync.lastSync != null || sync.uploads != null) ...[
          const SizedBox(height: 12),
          UploadLog(uploads: sync.uploads),
        ],
        const SizedBox(height: 12),
        FilledButton.icon(
          onPressed: sync.running ? null : () => syncNow(context, sync),
          icon: const Icon(Icons.sync),
          label: Text(l.syncNow),
        ),
        OutlinedButton.icon(
          onPressed: _toggleCode,
          icon: const Icon(Icons.qr_code),
          label: Text(l.syncShowCode),
        ),
        if (_showCode && sync.pairingCode.isNotEmpty) ...[
          const SizedBox(height: 12),
          Center(child: QrCard(sync.pairingCode)),
          const SizedBox(height: 10),
          Text(l.syncCodeHint, textAlign: TextAlign.center),
        ],
        TextButton.icon(
          onPressed: _disconnect,
          icon: const Icon(Icons.link_off),
          label: Text(l.syncDisconnect),
        ),
      ];
}

/// Leer ist erlaubt: dann geht es nur zu Hause.
class _PublicField extends StatelessWidget {
  const _PublicField(this.controller, {required this.label});
  final TextEditingController controller;
  final String label;

  @override
  Widget build(BuildContext context) => TextFormField(
        controller: controller,
        keyboardType: TextInputType.url,
        autocorrect: false,
        enableSuggestions: false,
        decoration: InputDecoration(
          border: const OutlineInputBorder(),
          labelText: label,
          hintText: 'https://sync.example.com',
          errorMaxLines: 3,
        ),
        validator: (v) =>
            (v ?? '').trim().isNotEmpty && SyncClient.parsePublic(v!) == null
                ? context.l.syncAddressInvalid
                : null,
      );
}

/// Gibt die neue Adresse zurück, null beim Abbrechen.
class _PublicDialog extends StatefulWidget {
  const _PublicDialog(this.address);
  final String address;

  @override
  State<_PublicDialog> createState() => _PublicDialogState();
}

class _PublicDialogState extends State<_PublicDialog> {
  final _form = GlobalKey<FormState>();
  late final _text = TextEditingController(text: widget.address);

  @override
  void dispose() {
    _text.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final l = context.l;
    return AlertDialog(
      scrollable: true,
      title: Text(l.syncPublic),
      content: Form(
        key: _form,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(l.syncPublicText),
            const SizedBox(height: 16),
            _PublicField(_text, label: l.syncPublic),
          ],
        ),
      ),
      actions: [
        TextButton(
            onPressed: () => Navigator.pop(context), child: Text(l.cancel)),
        FilledButton(
          onPressed: () {
            if (_form.currentState!.validate()) {
              Navigator.pop(context, _text.text);
            }
          },
          child: Text(l.save),
        ),
      ],
    );
  }
}

/// Die letzten fünf Uploads, wie sie am Heimserver stehen.
class UploadLog extends StatelessWidget {
  const UploadLog({super.key, required this.uploads});
  final List<Upload>? uploads;

  @override
  Widget build(BuildContext context) {
    final l = context.l;
    final small = Theme.of(context).textTheme.bodySmall;
    return Section(
      title: l.uploads,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          if (uploads == null)
            Text(l.uploadsOldServer)
          else ...[
            for (final u in uploads!.take(5))
              Padding(
                padding: const EdgeInsets.only(bottom: 10),
                child: Row(
                  children: [
                    Icon(
                        u.device == 'iPhone'
                            ? Icons.phone_iphone
                            : Icons.phone_android,
                        size: 20),
                    const SizedBox(width: 12),
                    Expanded(child: Text(u.device)),
                    Text('${l.day(u.at.toLocal())}, '
                        '${l.time(u.at.toLocal())}'),
                  ],
                ),
              ),
            Text(l.uploadsText, style: small),
          ],
        ],
      ),
    );
  }
}

/// Immer schwarz auf weiß, auch im dunklen Design, sonst scheitern Kameras.
class QrCard extends StatelessWidget {
  const QrCard(this.data, {super.key});
  final String data;

  @override
  Widget build(BuildContext context) => Container(
        constraints: const BoxConstraints(maxWidth: 360),
        padding: const EdgeInsets.all(20),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(16),
        ),
        child: AspectRatio(
          aspectRatio: 1,
          child: QrImageView(data: data, padding: EdgeInsets.zero),
        ),
      );
}
