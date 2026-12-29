import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:share_plus/share_plus.dart';

import '../log.dart';
import '../ui.dart';

/// Technisches Protokoll ansehen, kopieren, teilen, leeren.
class LogScreen extends StatelessWidget {
  const LogScreen({super.key});

  static final _bad = RegExp(r'error|exception|wrong', caseSensitive: false);

  @override
  Widget build(BuildContext context) => ListenableBuilder(
        listenable: appLog,
        builder: (context, _) {
          final l = context.l;
          final theme = Theme.of(context);
          final lines = appLog.lines;
          final any = lines.isNotEmpty;
          return Scaffold(
            appBar: AppBar(
              title: Text(l.log),
              actions: [
                IconButton(
                  tooltip: l.copy,
                  onPressed: any ? () => _copy(context) : null,
                  icon: const Icon(Icons.copy_rounded),
                ),
                Builder(
                  builder: (context) => IconButton(
                    tooltip: l.share,
                    onPressed: any ? () => _share(context) : null,
                    icon: const Icon(Icons.ios_share_rounded),
                  ),
                ),
                IconButton(
                  tooltip: l.delete,
                  onPressed: any ? appLog.clear : null,
                  icon: const Icon(Icons.delete_outline_rounded),
                ),
              ],
            ),
            body: SelectionArea(
              child: ListView.builder(
                padding: EdgeInsets.fromLTRB(
                    16, 8, 16, 24 + MediaQuery.paddingOf(context).bottom),
                itemCount: any ? lines.length + 1 : 2,
                itemBuilder: (context, i) {
                  if (i == 0) {
                    return Padding(
                      padding: const EdgeInsets.only(bottom: 16),
                      child: Text(l.logSub,
                          style: theme.textTheme.bodyMedium?.copyWith(
                              color: theme.colorScheme.onSurfaceVariant)),
                    );
                  }
                  if (!any) {
                    return Padding(
                      padding: const EdgeInsets.only(top: 80),
                      child: Column(
                        children: [
                          Icon(Icons.check_circle_outline_rounded,
                              size: 48, color: theme.colorScheme.primary),
                          const SizedBox(height: 12),
                          Text(l.logEmpty),
                        ],
                      ),
                    );
                  }
                  // Neueste oben.
                  final line = lines[lines.length - i];
                  return Padding(
                    padding: const EdgeInsets.only(bottom: 8),
                    child: Text(line,
                        style: theme.textTheme.bodySmall?.copyWith(
                          fontFamily: theme.platform == TargetPlatform.iOS
                              ? 'Menlo'
                              : 'monospace',
                          color: _bad.hasMatch(line)
                              ? theme.colorScheme.error
                              : null,
                        )),
                  );
                },
              ),
            ),
          );
        },
      );

  Future<void> _copy(BuildContext context) async {
    final l = context.l;
    final messenger = ScaffoldMessenger.of(context);
    await Clipboard.setData(ClipboardData(text: appLog.export()));
    messenger
      ..hideCurrentSnackBar()
      ..showSnackBar(SnackBar(content: Text(l.copied)));
  }

  Future<void> _share(BuildContext context) async {
    final box = context.findRenderObject() as RenderBox?;
    await SharePlus.instance.share(ShareParams(
      files: [
        XFile.fromData(utf8.encode(appLog.export()), mimeType: 'text/plain'),
      ],
      fileNameOverrides: const ['Cycle-Tracker-log.txt'],
      sharePositionOrigin:
          box == null ? null : box.localToGlobal(Offset.zero) & box.size,
    ));
  }
}
