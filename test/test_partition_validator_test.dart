import 'package:flutter_test/flutter_test.dart';

import '../tool/test_partition_validator.dart';

void main() {
  test('repository test partition configuration is valid', () async {
    final result = await validateRepositoryTestPartitions();

    expect(result.issues, isEmpty);
  });

  test('accepts canonical platform test commands and golden placement', () {
    final result = validateTestPartitions(
      dartTestYaml: _validDartTestYaml,
      linuxTestScript:
          'flutter test --exclude-tags "windows-only,golden-windows"',
      windowsTestScript:
          'flutter test --exclude-tags "linux-only,golden-linux"',
      linuxWorkflow: 'run: bash tool/test_linux.sh',
      windowsWorkflow: 'run: pwsh -File tool/test_windows.ps1',
      windowsReleaseWorkflow:
          'run: flutter test --exclude-tags "linux-only,golden-linux"',
      goldenFiles: ['test/goldens/windows/dialog.png'],
      testSources: {
        'test/example_golden_test.dart': '''
windowsGoldenWidgetTest('dialog', (tester) async {
  await expectLater(find.byType(SizedBox), matchesGoldenFile('goldens/windows/dialog.png'));
});
''',
      },
    );

    expect(result.issues, isEmpty);
  });

  test('rejects a Linux suite that omits a Windows exclusion', () {
    final result = validateTestPartitions(
      dartTestYaml: _validDartTestYaml,
      linuxTestScript: 'flutter test --exclude-tags windows-only',
      windowsTestScript:
          'flutter test --exclude-tags "linux-only,golden-linux"',
      linuxWorkflow: 'run: bash tool/test_linux.sh',
      windowsWorkflow: 'run: pwsh -File tool/test_windows.ps1',
      windowsReleaseWorkflow:
          'run: flutter test --exclude-tags "linux-only,golden-linux"',
      goldenFiles: const [],
      testSources: const {},
    );

    expect(result.issues, contains(contains('must exclude golden-windows')));
  });

  test('rejects a Windows workflow that requests Linux tests', () {
    final result = validateTestPartitions(
      dartTestYaml: _validDartTestYaml,
      linuxTestScript:
          'flutter test --exclude-tags "windows-only,golden-windows"',
      windowsTestScript:
          'flutter test --exclude-tags "linux-only,golden-linux"',
      linuxWorkflow: 'run: bash tool/test_linux.sh',
      windowsWorkflow: '''
run: flutter test --exclude-tags "linux-only,golden-linux" --tags linux-only test/platform/linux/linux_platform_smoke_test.dart
''',
      windowsReleaseWorkflow:
          'run: flutter test --exclude-tags "linux-only,golden-linux"',
      goldenFiles: const [],
      testSources: const {},
    );

    expect(result.issues, contains(contains('must not run Linux-only')));
  });

  test('rejects a Windows release workflow that requests Linux goldens', () {
    final result = validateTestPartitions(
      dartTestYaml: _validDartTestYaml,
      linuxTestScript:
          'flutter test --exclude-tags "windows-only,golden-windows"',
      windowsTestScript:
          'flutter test --exclude-tags "linux-only,golden-linux"',
      linuxWorkflow: 'run: bash tool/test_linux.sh',
      windowsWorkflow: 'run: pwsh -File tool/test_windows.ps1',
      windowsReleaseWorkflow:
          'run: flutter test --exclude-tags "linux-only" --tags golden-linux',
      goldenFiles: const [],
      testSources: const {},
    );

    expect(result.issues, contains(contains('must exclude golden-linux')));
    expect(result.issues, contains(contains('must not run Linux-only')));
  });

  test('rejects goldens stored outside a platform directory', () {
    final result = validateTestPartitions(
      dartTestYaml: _validDartTestYaml,
      linuxTestScript:
          'flutter test --exclude-tags "windows-only,golden-windows"',
      windowsTestScript:
          'flutter test --exclude-tags "linux-only,golden-linux"',
      linuxWorkflow: 'run: bash tool/test_linux.sh',
      windowsWorkflow: 'run: pwsh -File tool/test_windows.ps1',
      windowsReleaseWorkflow:
          'run: flutter test --exclude-tags "linux-only,golden-linux"',
      goldenFiles: ['test/goldens/dialog.png'],
      testSources: {
        'test/example_golden_test.dart': '''
windowsGoldenWidgetTest('dialog', (tester) async {
  await expectLater(find.byType(SizedBox), matchesGoldenFile('goldens/dialog.png'));
});
''',
      },
    );

    expect(result.issues, contains(contains('platform-specific directory')));
    expect(result.issues, contains(contains('outside a platform golden')));
  });

  test('rejects a test that uses an undeclared tag', () {
    final result = validateTestPartitions(
      dartTestYaml: _validDartTestYaml,
      linuxTestScript:
          'flutter test --exclude-tags "windows-only,golden-windows"',
      windowsTestScript:
          'flutter test --exclude-tags "linux-only,golden-linux"',
      linuxWorkflow: 'run: bash tool/test_linux.sh',
      windowsWorkflow: 'run: pwsh -File tool/test_windows.ps1',
      windowsReleaseWorkflow:
          'run: flutter test --exclude-tags "linux-only,golden-linux"',
      goldenFiles: const [],
      testSources: {
        'test/example_test.dart': '''
test(
  'tagged test',
  () {},
  tags: const ['not-declared'],
);
''',
      },
    );

    expect(
      result.issues,
      contains(contains('undeclared test tag: not-declared')),
    );
  });
}

const _validDartTestYaml = '''
tags:
  windows-only: {}
  linux-only: {}
  golden-windows: {}
  golden-linux: {}
''';
