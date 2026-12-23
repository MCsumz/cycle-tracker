import 'dart:typed_data';

import 'package:file_picker/file_picker.dart';
import 'package:flutter/material.dart';

import 'ui.dart';

/// Fragt nach dem Ort, speichert die Datei und meldet, ob es geklappt hat.
Future<void> saveFile(BuildContext context, String name, String mimeType,
    Future<Uint8List> Function() content) async {
  final l = context.l;
  final messenger = ScaffoldMessenger.of(context);
  String text;
  try {
    final uri = await FilePicker.saveFile(
      fileName: name,
      bytes: await content(),
      mimeType: mimeType,
    );
    if (uri == null) return; // abgebrochen
    text = l.fileSaved;
  } catch (_) {
    text = l.fileNotSaved;
  }
  messenger.showSnackBar(SnackBar(content: Text(text)));
}
