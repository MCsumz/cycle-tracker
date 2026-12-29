import 'package:flutter/material.dart';

import '../ui.dart';
import '../update.dart';
import '../version.dart';

/// Fragt einmal nach einer neuen Version. Wegwischen gilt als Später, außer
/// das Update läuft schon.
Future<void> showUpdateSheet(BuildContext context, Updater updater) async {
  await showModalBottomSheet<void>(
    context: context,
    showDragHandle: true,
    isScrollControlled: true,
    useSafeArea: true,
    builder: (context) => ListenableBuilder(
      listenable: updater,
      builder: (context, _) {
        final l = context.l;
        final r = updater.available;
        return SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(20, 0, 20, 20),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Icon(Icons.system_update,
                  size: 44, color: Theme.of(context).colorScheme.primary),
              const SizedBox(height: 12),
              if (r != null)
                Text(l.updateFound(r.version),
                    textAlign: TextAlign.center,
                    style: Theme.of(context).textTheme.titleLarge),
              const SizedBox(height: 8),
              UpdateBody(updater: updater, centered: true),
              TextButton(
                onPressed: () => Navigator.pop(context),
                child: Text(updater.progress == null ? l.updateLater : l.close),
              ),
            ],
          ),
        );
      },
    ),
  );
  // Läuft es schon, bedeutet Schließen nicht Abbrechen: Es lädt weiter und
  // öffnet dann die Installation.
  if (!updater.wanted) await updater.later();
}

/// Text und Knöpfe zu einer gefundenen Version, im Fenster und unter Mehr.
class UpdateBody extends StatelessWidget {
  const UpdateBody({super.key, required this.updater, this.centered = false});
  final Updater updater;
  final bool centered;

  @override
  Widget build(BuildContext context) {
    final l = context.l;
    final r = updater.available;
    if (r == null) return const SizedBox();
    final align = centered ? TextAlign.center : null;
    final progress = updater.progress;
    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text(l.updateFoundText(appVersion), textAlign: align),
        const SizedBox(height: 6),
        Text(updater.phone.canInstall ? l.updateAndroid : l.updateIos,
            textAlign: align, style: Theme.of(context).textTheme.bodySmall),
        if (updater.error != null) UpdateErrorText(updater.error!, align),
        const SizedBox(height: 12),
        if (progress != null) ...[
          LinearProgressIndicator(
              value: progress,
              minHeight: 8,
              borderRadius: BorderRadius.circular(4)),
          const SizedBox(height: 6),
          Text(l.updateLoading((progress * 100).floor()),
              textAlign: TextAlign.center),
          Text(l.updateLeave,
              textAlign: TextAlign.center,
              style: Theme.of(context).textTheme.bodySmall),
          TextButton(onPressed: updater.cancel, child: Text(l.cancel)),
        ] else ...[
          FilledButton.icon(
            onPressed: updater.update,
            icon: Icon(
                updater.phone.canInstall ? Icons.download : Icons.open_in_new),
            label: Text(!updater.phone.canInstall
                ? l.updateOpen
                : updater.ready
                    ? l.updateInstall
                    : l.updateNow((r.size / (1 << 20)).ceil())),
          ),
          if (updater.phone.canInstall)
            TextButton(onPressed: updater.openPage, child: Text(l.updateNews)),
        ],
      ],
    );
  }
}

class UpdateErrorText extends StatelessWidget {
  const UpdateErrorText(this.error, this.align, {super.key});
  final UpdateError error;
  final TextAlign? align;

  @override
  Widget build(BuildContext context) {
    final l = context.l;
    return Padding(
      padding: const EdgeInsets.only(top: 8),
      child: Semantics(
        liveRegion: true,
        child: Text(
          switch (error) {
            UpdateError.offline => l.updateOffline,
            UpdateError.damaged => l.updateDamaged,
            UpdateError.install => l.updateInstallFailed,
            UpdateError.browser => l.updateBrowserFailed,
          },
          textAlign: align,
          style: TextStyle(color: Theme.of(context).colorScheme.error),
        ),
      ),
    );
  }
}

/// Abschnitt unter Mehr.
class UpdateSection extends StatelessWidget {
  const UpdateSection({super.key, required this.updater});
  final Updater updater;

  @override
  Widget build(BuildContext context) => ListenableBuilder(
        listenable: updater,
        builder: (context, _) {
          final l = context.l;
          final r = updater.available;
          final checked = updater.lastCheck;
          return Section(
            title: r == null ? l.updates : l.updateFound(r.version),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                if (r != null)
                  UpdateBody(updater: updater)
                else ...[
                  Text(checked == null
                      ? l.updateNever(appVersion)
                      : l.updateNone(
                          appVersion, l.shortDate(checked), l.time(checked))),
                  if (updater.error != null)
                    UpdateErrorText(updater.error!, null),
                  const SizedBox(height: 10),
                  OutlinedButton.icon(
                    onPressed: updater.checking ? null : updater.check,
                    icon: const Icon(Icons.refresh),
                    label: Text(
                        updater.checking ? l.updateChecking : l.updateCheck),
                  ),
                ],
                const Divider(),
                SwitchListTile(
                  contentPadding: EdgeInsets.zero,
                  title: Text(l.updateAuto),
                  subtitle: Text(l.updateAutoSub),
                  value: updater.auto,
                  onChanged: updater.setAuto,
                ),
              ],
            ),
          );
        },
      );
}
