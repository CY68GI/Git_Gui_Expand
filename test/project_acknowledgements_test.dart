import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

const _englishAcknowledgement =
    'Thanks to DeepSeek and ChatGPT Codex for their collaboration across '
    'ideation, implementation, testing, documentation, and ongoing iteration. '
    'Thanks to OpenSpec for providing a structured workflow for requirement '
    'exploration, change planning, specification synchronization, task review, '
    'and archival.';
const _simplifiedChineseAcknowledgement =
    '感谢 DeepSeek 与 ChatGPT Codex 在项目构思、代码实现、测试验证、文档编写与持续迭代中的协作。'
    '感谢 OpenSpec 为需求探索、变更规划、规范同步、任务审查与归档提供的结构化支持。';
const _traditionalChineseAcknowledgement =
    '感謝 DeepSeek 與 ChatGPT Codex 在專案構思、程式實作、測試驗證、文件編寫與持續迭代中的協作。'
    '感謝 OpenSpec 為需求探索、變更規劃、規範同步、任務審查與歸檔提供的結構化支援。';

void main() {
  const documents = [
    (
      path: 'README.md',
      heading: 'Acknowledgements',
      acknowledgement: _englishAcknowledgement,
    ),
    (
      path: 'README.zh-CN.md',
      heading: '致谢',
      acknowledgement: _simplifiedChineseAcknowledgement,
    ),
    (
      path: 'README.zh-TW.md',
      heading: '致謝',
      acknowledgement: _traditionalChineseAcknowledgement,
    ),
    (
      path: 'docs/USER_GUIDE.md',
      heading: 'Acknowledgements',
      acknowledgement: _englishAcknowledgement,
    ),
    (
      path: 'docs/USER_GUIDE.zh-CN.md',
      heading: '致谢',
      acknowledgement: _simplifiedChineseAcknowledgement,
    ),
    (
      path: 'docs/USER_GUIDE.zh-TW.md',
      heading: '致謝',
      acknowledgement: _traditionalChineseAcknowledgement,
    ),
  ];

  for (final document in documents) {
    test('${document.path} uses the approved acknowledgement', () async {
      final markdown = await File(document.path).readAsString();

      expect(
        _acknowledgementUnderHeading(markdown, document.heading),
        document.acknowledgement,
        reason: document.path,
      );
    });
  }

  test('documentation rejects the obsolete two-party sentence', () async {
    for (final document in documents) {
      final markdown = await File(document.path).readAsString();
      expect(
        markdown,
        isNot(
          contains(
            'DeepSeek AI and ChatGPT Codex for jointly creating, writing, and',
          ),
        ),
        reason: document.path,
      );
      expect(markdown, isNot(contains('两者合力')), reason: document.path);
      expect(markdown, isNot(contains('兩者合力')), reason: document.path);
    }
  });
}

String _acknowledgementUnderHeading(String markdown, String heading) {
  final lines = markdown.replaceAll('\r\n', '\n').split('\n');
  final headingIndex = lines.indexOf('## $heading');
  expect(headingIndex, isNonNegative, reason: 'Missing heading: ## $heading');

  final body = <String>[];
  for (var index = headingIndex + 1; index < lines.length; index++) {
    final line = lines[index];
    if (line.startsWith('## ')) break;
    body.add(line);
  }
  return body.join(' ').trim().replaceAll(RegExp(r'\s+'), ' ');
}
