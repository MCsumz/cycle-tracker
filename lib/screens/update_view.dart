import 'package:flutter/material.dart';

import '../notes.dart';
import '../ui.dart';
import '../update.dart';
import '../version.dart';
import 'changes_screen.dart';
import 'log_screen.dart';

/// Zeigt die neue Version oder den Stand. Weggewischt kommt sie beim nächsten
/// Start wieder, Später gilt drei Tage.
Future<void> showUpdateSheet(BuildContext context, Updater updater) async {
  final answered = await showModalBottomSheet<bool>(
    context: context,
    showDragHandle: true,
    isScrollControlled: true,
    useSafeArea: true,
    builder: (_) => UpdateSheet(updater: updater),
  );
  // Läuft es schon, bedeutet Schließen nicht Abbrechen: Es lädt weiter und
  // öffnet dann die Installation.
  if (!(answered ?? false)) updater.closed();
}

class UpdateSheet extends StatelessWidget {
  const UpdateSheet({super.key, required this.updater});
  final Updater updater;

  @override
  Widget build(BuildContext context) => ListenableBuilder(
        listenable: updater,
        builder: (context, _) {
          final l = context.l;
          final theme = Theme.of(context);
          final r = updater.available;
          final checked = updater.lastCheck;
          final news = r == null ? const <NoteLine>[] : releaseNotes(r.notes);
          final head = [
            Text(r == null ? l.updates : l.updateFound(r.version),
                style: theme.textTheme.titleLarge),
            const SizedBox(height: 4),
            Text(
                r != null
                    ? l.updateFoundText(appVersion)
                    : checked == null
                        ? l.updateNever(appVersion)
                        : l.updateNone(
                            appVersion, l.shortDate(checked), l.time(checked)),
                style: theme.textTheme.bodyMedium
                    ?.copyWith(color: theme.colorScheme.onSurfaceVariant)),
            const SizedBox(height: 16),
          ];
          final foot = [
            if (r != null)
              Text(updater.phone.canInstall ? l.updateAndroid : l.updateIos,
                  style: theme.textTheme.bodySmall),
            if (updater.error != null) UpdateErrorText(updater.error!, null),
            if (r != null || updater.error != null) const SizedBox(height: 12),
            if (updater.progress case final progress?)
              ..._loading(context, progress)
            else if (r != null)
              ..._choices(context, r)
            else
              FilledButton.icon(
                onPressed: updater.checking ? null : updater.check,
                icon: const Icon(Icons.refresh),
                label:
                    Text(updater.checking ? l.updateChecking : l.updateCheck),
              ),
            const SizedBox(height: 8),
            SwitchListTile(
              contentPadding: EdgeInsets.zero,
              title: Text(l.updateAuto),
              subtitle: Text(l.updateAutoSub),
              value: updater.auto,
              onChanged: updater.setAuto,
            ),
          ];
          Widget column(List<Widget> children) => Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: children,
              );
          const padding = EdgeInsets.fromLTRB(20, 0, 20, 12);
          // Es scrollt nur, was neu ist, so sind die Knöpfe immer zu sehen.
          // Bei großer Schrift oder quer hätte das keinen Platz.
          final size = MediaQuery.sizeOf(context);
          if (size.height < 620 ||
              MediaQuery.textScalerOf(context).scale(10) > 13) {
            return SingleChildScrollView(
              padding: padding,
              child: column([
                ...head,
                if (news.isNotEmpty) ...[
                  NotesText(news),
                  const SizedBox(height: 16),
                ],
                ...foot,
              ]),
            );
          }
          return Padding(
            padding: padding,
            child: column([
              ...head,
              if (news.isNotEmpty) ...[
                Flexible(child: SingleChildScrollView(child: NotesText(news))),
                const SizedBox(height: 16),
              ],
              ...foot,
            ]),
          );
        },
      );

  List<Widget> _loading(BuildContext context, double progress) {
    final l = context.l;
    return [
      LinearProgressIndicator(
          value: progress,
          minHeight: 8,
          borderRadius: BorderRadius.circular(4)),
      const SizedBox(height: 8),
      Text(l.updateLoading((progress * 100).floor()),
          textAlign: TextAlign.center),
      Text(l.updateLeave,
          textAlign: TextAlign.center,
          style: Theme.of(context).textTheme.bodySmall),
      Row(
        children: [
          Expanded(
              child:
                  TextButton(onPressed: updater.cancel, child: Text(l.cancel))),
          Expanded(
              child: TextButton(
                  onPressed: () => Navigator.pop(context),
                  child: Text(l.close))),
        ],
      ),
    ];
  }

  List<Widget> _choices(BuildContext context, Release r) {
    final l = context.l;
    final install = updater.phone.canInstall;
    return [
      FilledButton.icon(
        onPressed: updater.update,
        icon: Icon(install ? Icons.download : Icons.open_in_new),
        label: Text(!install
            ? l.updateOpen
            : updater.ready
                ? l.updateInstall
                : l.updateNow((r.size / (1 << 20)).ceil())),
      ),
      if (install && updater.error == UpdateError.install)
        TextButton(onPressed: updater.openPage, child: Text(l.updateOpen)),
      const SizedBox(height: 4),
      Row(
        children: [
          Expanded(
            child: TextButton(
              onPressed: () {
                updater.skip();
                Navigator.pop(context);
              },
              child: Text(l.updateSkip, textAlign: TextAlign.center),
            ),
          ),
          Expanded(
            child: TextButton(
              onPressed: () {
                updater.later();
                Navigator.pop(context, true);
              },
              child: Text(l.updateLater),
            ),
          ),
        ],
      ),
    ];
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

/// Unter Mehr: Updates, was neu ist und das Protokoll.
class AppSection extends StatelessWidget {
  const AppSection({super.key, required this.updater});
  final Updater updater;

  @override
  Widget build(BuildContext context) {
    final l = context.l;
    void open(Widget screen) => Navigator.push(
        context,
        MaterialPageRoute<void>(
            settings: RouteSettings(name: '${screen.runtimeType}'),
            builder: (_) => screen));
    return Section(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 6),
      child: Column(
        children: [
          ListenableBuilder(
            listenable: updater,
            builder: (context, _) {
              final r = updater.available;
              return _Row(
                icon: Icons.system_update,
                title: l.updates,
                subtitle: switch (updater.progress) {
                  final p? => l.updateLoading((p * 100).floor()),
                  null when r != null => l.updateFound(r.version),
                  null when updater.lastCheck == null =>
                    l.updateNever(appVersion),
                  null => l.updateNewest(appVersion),
                },
                badge: r == null ? null : l.updateBadge,
                onTap: () {
                  showUpdateSheet(context, updater);
                  // Wer selbst nachsieht, will den neuesten Stand.
                  updater.check();
                },
              );
            },
          ),
          const Divider(height: 1),
          _Row(
            icon: Icons.auto_awesome_outlined,
            title: l.updateNews,
            subtitle: l.changesSub,
            onTap: () => open(ChangesScreen(updater: updater)),
          ),
          const Divider(height: 1),
          _Row(
            icon: Icons.article_outlined,
            title: l.log,
            subtitle: l.logTile,
            onTap: () => open(const LogScreen()),
          ),
        ],
      ),
    );
  }
}

class _Row extends StatelessWidget {
  const _Row(
      {required this.icon,
      required this.title,
      required this.subtitle,
      this.badge,
      required this.onTap});
  final IconData icon;
  final String title;
  final String subtitle;
  final String? badge;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) => ListTile(
        contentPadding: EdgeInsets.zero,
        leading: Icon(icon, color: Theme.of(context).colorScheme.primary),
        title: Text(title),
        subtitle: Text(subtitle),
        trailing: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            if (badge != null) NewsBadge(badge!),
            const Icon(Icons.chevron_right),
          ],
        ),
        onTap: onTap,
      );
}
