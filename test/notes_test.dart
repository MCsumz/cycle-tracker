import 'dart:io';

import 'package:cycle_tracker/notes.dart';
import 'package:cycle_tracker/update.dart';
import 'package:cycle_tracker/version.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('CHANGELOG.md ist lesbar und kennt diese Version', () {
    final all = parseChangelog(File('CHANGELOG.md').readAsStringSync());
    expect(all.first.version, appVersion);
    expect(all.length, greaterThan(10));
    for (final c in all) {
      expect(c.lines, isNotEmpty, reason: c.version);
    }
    expect(
        all.length,
        RegExp('^## ', multiLine: true)
            .allMatches(File('CHANGELOG.md').readAsStringSync())
            .length);
  });

  test('Text einer Version: nur was neu ist', () {
    final lines = releaseNotes('**Not effective.** Use another.\r\n\r\n'
        '**New**\r\n\r\n- **A** [link](https://example.com) `b`\r\n\r\n'
        'Unchanged.\r\n\r\nInstalls over earlier versions.\r\n\r\n'
        '### Checksums (SHA-256)\r\n```\r\nabc\r\n```');
    expect(lines, [
      (text: 'New', bullet: false, heading: true),
      (text: '**A** link b', bullet: true, heading: false),
      (text: 'Unchanged.', bullet: false, heading: false),
    ]);
    expect(releaseNotes(''), isEmpty);
    expect(releaseNotes('Only text').single.text, 'Only text');
  });

  test('gemerkte Version mit und ohne Text', () {
    final r = Release('1.0.0', Uri.parse('https://example.com'), 1, 'a', 'x');
    expect(Release.decode(r.encode())!.notes, 'x');
    expect(Release.decode('["1.0.0","https://example.com",1,"a"]')!.notes, '');
  });
}
