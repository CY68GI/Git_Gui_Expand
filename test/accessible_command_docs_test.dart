import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

void main() {
  test('every user guide documents Ctrl+K, accessibility, and diagnostics', () {
    const guides = <String, ({String section, String readOnly})>{
      'docs/USER_GUIDE.md': (
        section: 'Command palette and diagnostics',
        readOnly: 'read-only',
      ),
      'docs/USER_GUIDE.zh-CN.md': (section: '命令面板与诊断', readOnly: '只读快照'),
      'docs/USER_GUIDE.zh-TW.md': (section: '命令面板與診斷', readOnly: '唯讀快照'),
    };
    for (final entry in guides.entries) {
      final text = File(entry.key).readAsStringSync();
      expect(text, contains('Ctrl+K'), reason: entry.key);
      expect(text, contains(entry.value.section), reason: entry.key);
      expect(text, contains(entry.value.readOnly), reason: entry.key);
    }
  });

  test('UX documentation describes stable semantics and read-only output', () {
    final text = File('docs/UX.md').readAsStringSync();
    expect(text, contains('无障碍命令与诊断'));
    expect(text, contains('Ctrl+K'));
    expect(text, contains('稳定语义标识'));
    expect(text, contains('只读快照'));
  });
}
