import 'dart:convert';
import 'dart:io';

const requiredTestTags = <String>[
  'windows-only',
  'linux-only',
  'golden-windows',
  'golden-linux',
];

class TestPartitionValidationResult {
  const TestPartitionValidationResult(this.issues);

  final List<String> issues;

  bool get isValid => issues.isEmpty;
}

TestPartitionValidationResult validateTestPartitions({
  required String dartTestYaml,
  required String linuxTestScript,
  required String windowsTestScript,
  required String linuxWorkflow,
  required String windowsWorkflow,
  required String windowsReleaseWorkflow,
  required Iterable<String> goldenFiles,
  required Map<String, String> testSources,
}) {
  final issues = <String>[];

  for (final tag in requiredTestTags) {
    if (!RegExp(
      '^  ${RegExp.escape(tag)}:\\s*(?:\\{\\})?\\s*\$',
      multiLine: true,
    ).hasMatch(dartTestYaml)) {
      issues.add('dart_test.yaml does not declare the $tag tag.');
    }
  }

  final literalTagPattern = RegExp(
    r'''(?:@Tags\(\[|tags:\s*(?:const\s*)?\[)([^\]]*)\]''',
  );
  final quotedTagPattern = RegExp(r'''['"]([^'"]+)['"]''');
  for (final entry in testSources.entries) {
    for (final listMatch in literalTagPattern.allMatches(entry.value)) {
      for (final tagMatch in quotedTagPattern.allMatches(listMatch.group(1)!)) {
        final tag = tagMatch.group(1)!;
        if (!requiredTestTags.contains(tag)) {
          issues.add('${entry.key} uses an undeclared test tag: $tag.');
        }
      }
    }
  }

  final linuxCommands = '$linuxTestScript\n$linuxWorkflow';
  _requireExcludedTagsForTestCommands(
    label: 'Linux test script',
    commands: linuxTestScript,
    requiredTags: const ['windows-only', 'golden-windows'],
    issues: issues,
  );
  _requireExcludedTagsForTestCommands(
    label: 'Linux workflow',
    commands: linuxWorkflow,
    requiredTags: const ['windows-only', 'golden-windows'],
    issues: issues,
  );
  if (_containsIncludedPlatformTest(linuxCommands, const [
    'windows-only',
    'golden-windows',
  ])) {
    issues.add('The Linux workflow must not request Windows-only tests.');
  }

  final windowsCommands =
      '$windowsTestScript\n$windowsWorkflow\n$windowsReleaseWorkflow';
  _requireExcludedTagsForTestCommands(
    label: 'Windows test script',
    commands: windowsTestScript,
    requiredTags: const ['linux-only', 'golden-linux'],
    issues: issues,
  );
  _requireExcludedTagsForTestCommands(
    label: 'Windows CI workflow',
    commands: windowsWorkflow,
    requiredTags: const ['linux-only', 'golden-linux'],
    issues: issues,
  );
  _requireExcludedTagsForTestCommands(
    label: 'Windows release workflow',
    commands: windowsReleaseWorkflow,
    requiredTags: const ['linux-only', 'golden-linux'],
    issues: issues,
  );
  final windowsTestLines = _testCommandLines(windowsCommands).join('\n');
  if (windowsTestLines.contains('test/platform/linux') ||
      windowsTestLines.contains('tool/test_linux.sh') ||
      _containsIncludedPlatformTest(windowsCommands, const [
        'linux-only',
        'golden-linux',
      ])) {
    issues.add('The Windows workflow must not run Linux-only tests.');
  }

  final knownGoldenFiles = goldenFiles
      .map((path) => path.replaceAll('\\', '/'))
      .toSet();
  final referencedGoldenFiles = <String>{};
  final goldenPattern = RegExp(r'''['"](goldens/[^'"]+\.png)['"]''');
  for (final entry in testSources.entries) {
    final references = goldenPattern
        .allMatches(entry.value)
        .map((match) => match.group(1)!)
        .toSet();
    if (references.isEmpty) continue;
    referencedGoldenFiles.addAll(references);

    for (final reference in references) {
      if (!reference.startsWith('goldens/windows/') &&
          !reference.startsWith('goldens/linux/')) {
        issues.add(
          '${entry.key} references $reference outside a platform golden directory.',
        );
      }
    }
    if (references.any((path) => path.startsWith('goldens/windows/')) &&
        !entry.value.contains('windowsGoldenWidgetTest')) {
      issues.add(
        '${entry.key} references Windows goldens without windowsGoldenWidgetTest.',
      );
    }
    if (references.any((path) => path.startsWith('goldens/linux/')) &&
        !entry.value.contains('linuxGoldenWidgetTest')) {
      issues.add(
        '${entry.key} references Linux goldens without linuxGoldenWidgetTest.',
      );
    }
  }

  for (final file in knownGoldenFiles) {
    if (!file.startsWith('test/goldens/windows/') &&
        !file.startsWith('test/goldens/linux/')) {
      issues.add('Golden file $file is not in a platform-specific directory.');
    }
    final packageRelative = file.substring('test/'.length);
    if (!referencedGoldenFiles.contains(packageRelative)) {
      issues.add('Golden file $file is not referenced by a test.');
    }
  }
  for (final reference in referencedGoldenFiles) {
    if (!knownGoldenFiles.contains('test/$reference')) {
      issues.add('Golden reference $reference has no matching file.');
    }
  }

  return TestPartitionValidationResult(List.unmodifiable(issues));
}

Set<String> _excludedTags(String content) {
  final tags = <String>{};
  final pattern = RegExp(
    r'''--exclude-tags(?:=|\s+)(?:"([^"]*)"|'([^']*)'|([^\s\\]+))''',
  );
  for (final match in pattern.allMatches(content)) {
    final value = match.group(1) ?? match.group(2) ?? match.group(3) ?? '';
    tags.addAll(
      value.split(RegExp(r'[^A-Za-z0-9_-]+')).where((tag) => tag.isNotEmpty),
    );
  }
  return tags;
}

void _requireExcludedTagsForTestCommands({
  required String label,
  required String commands,
  required List<String> requiredTags,
  required List<String> issues,
}) {
  final commandLines = _directTestCommandLines(commands).toList();
  for (final command in commandLines) {
    final excluded = _excludedTags(command);
    for (final tag in requiredTags) {
      if (!excluded.contains(tag)) {
        issues.add('$label must exclude $tag.');
      }
    }
  }
}

bool _containsIncludedPlatformTest(String content, List<String> tags) {
  final included = <String>{};
  final pattern = RegExp(
    r'''--(?:tags|include-tags)(?:=|\s+)(?:"([^"]*)"|'([^']*)'|([^\s\\]+))''',
  );
  for (final match in pattern.allMatches(content)) {
    final value = match.group(1) ?? match.group(2) ?? match.group(3) ?? '';
    included.addAll(
      value.split(RegExp(r'[^A-Za-z0-9_-]+')).where((tag) => tag.isNotEmpty),
    );
  }
  return tags.any(included.contains);
}

Iterable<String> _testCommandLines(String content) sync* {
  for (final line in const LineSplitter().convert(content)) {
    if (line.contains('flutter test') ||
        line.contains('dart test') ||
        line.contains('tool/test_linux.sh')) {
      yield line;
    }
  }
}

Iterable<String> _directTestCommandLines(String content) sync* {
  for (final line in const LineSplitter().convert(content)) {
    if (line.contains('flutter test') || line.contains('dart test')) {
      yield line;
    }
  }
}

Future<TestPartitionValidationResult> validateRepositoryTestPartitions() async {
  final issues = <String>[];
  final dartTestYaml = await _readOptional('dart_test.yaml', issues);
  final linuxScript = await _readOptional('tool/test_linux.sh', issues);
  final windowsScript = await _readOptional('tool/test_windows.ps1', issues);
  final linuxWorkflow = await _readOptional(
    '.github/workflows/linux-ci.yml',
    issues,
  );
  final windowsWorkflow = await _readOptional(
    '.github/workflows/windows-ci.yml',
    issues,
  );
  final windowsReleaseWorkflow = await _readOptional(
    '.github/workflows/windows-release.yml',
    issues,
  );

  final goldenDirectory = Directory('test/goldens');
  final goldenFiles = await goldenDirectory.exists()
      ? await goldenDirectory
            .list(recursive: true)
            .where((entry) => entry is File && entry.path.endsWith('.png'))
            .map((entry) => entry.path.replaceAll('\\', '/'))
            .toList()
      : const <String>[];
  final testSources = <String, String>{};
  await for (final entry in Directory('test').list(recursive: true)) {
    if (entry is File &&
        entry.path.endsWith('.dart') &&
        !entry.path.endsWith('test_partition_validator_test.dart')) {
      testSources[entry.path.replaceAll('\\', '/')] = await entry
          .readAsString();
    }
  }

  final result = validateTestPartitions(
    dartTestYaml: dartTestYaml,
    linuxTestScript: linuxScript,
    windowsTestScript: windowsScript,
    linuxWorkflow: linuxWorkflow,
    windowsWorkflow: windowsWorkflow,
    windowsReleaseWorkflow: windowsReleaseWorkflow,
    goldenFiles: goldenFiles,
    testSources: testSources,
  );
  issues.addAll(result.issues);
  return TestPartitionValidationResult(List.unmodifiable(issues));
}

Future<void> main() async {
  final result = await validateRepositoryTestPartitions();
  stdout.writeln(
    const JsonEncoder.withIndent('  ')
        .convert({'isValid': result.isValid, 'issues': result.issues}),
  );
  if (!result.isValid) exitCode = 1;
}

Future<String> _readOptional(String path, List<String> issues) async {
  final file = File(path);
  if (!await file.exists()) {
    issues.add('Required partition file is missing: $path.');
    return '';
  }
  return file.readAsString();
}
