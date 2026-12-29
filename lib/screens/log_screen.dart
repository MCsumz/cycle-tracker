import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:share_plus/share_plus.dart';

import '../log.dart';
import '../ui.dart';

/// Technisches Protokoll ansehen, kopieren, teilen, leeren.
class LogScreen extends StatelessWidget {
  const LogScreen({super.key});

  @override
  Widget build(BuildContext context) => ListenableBuilder(
        listenable: appLog,
        builder: (context, _) {
          final l = context.l;
          final lines = appLog.lines;
          return Scaffold(
            appBar: AppBar(
              title: Text(l.log),
              actions: [
                IconButton(
                  tooltip: l.delete,
                  onPressed: lines.isEmpty ? null : appLog.clear,
                  icon: const Icon(Icons.delete_outline),
                ),
              ],
            ),
            body: SafeArea(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Expanded(
                    child: lines.isEmpty
                        ? Center(child: Text(l.logEmpty))
                        : SelectionArea(
                            // Neueste oben.
                            child: ListView.builder(
                              padding: const EdgeInsets.all(16),
                              itemCount: lines.length,
                              itemBuilder: (context, i) => Padding(
                                padding: const EdgeInsets.only(bottom: 8),
                                child: Text(lines[lines.length - 1 - i],
                                    style:
                                        Theme.of(context).textTheme.bodySmall),
                              ),
                            ),
                          ),
                  ),
                  Padding(
                    padding: const EdgeInsets.fromLTRB(16, 8, 16, 16),
                    child: Row(
                      children: [
                        Expanded(
                          child: OutlinedButton.icon(
                            onPressed: () => _copy(context),
                            icon: const Icon(Icons.copy),
                            label: Text(l.copy),
                          ),
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: Builder(
                            builder: (context) => FilledButton.tonalIcon(
                              onPressed: () => _share(context),
                              icon: const Icon(Icons.ios_share),
                              label: Text(l.share),
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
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
      text: appLog.export(),
      subject: 'Cycle Tracker Log',
      sharePositionOrigin:
          box == null ? null : box.localToGlobal(Offset.zero) & box.size,
    ));
  }
}
