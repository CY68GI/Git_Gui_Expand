import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

void main() {
  late String linuxWorkflow;
  late String windowsWorkflow;
  late String windowsReleaseWorkflow;
  late String linuxReleaseWorkflow;
  late String flutterVersion;

  setUpAll(() {
    linuxWorkflow = _readProjectFile('.github/workflows/linux-ci.yml');
    windowsWorkflow = _readProjectFile('.github/workflows/windows-ci.yml');
    windowsReleaseWorkflow = _readProjectFile(
      '.github/workflows/windows-release.yml',
    );
    linuxReleaseWorkflow = _readProjectFile(
      '.github/workflows/linux-release.yml',
    );
    final manifest = jsonDecode(
      _readProjectFile('tool/linux_development_manifest.json'),
    );
    flutterVersion = manifest['flutter']['version'] as String;
  });

  test('Linux CI validates and builds only the Linux desktop target', () {
    validateLinuxWorkflow(linuxWorkflow, flutterVersion: flutterVersion);
  });

  test('Windows CI validates and builds only the Windows desktop target', () {
    validateWindowsWorkflow(windowsWorkflow, flutterVersion: flutterVersion);
  });

  test(
    'Release workflows publish only on tags and retain native packaging',
    () {
      validateWindowsReleaseWorkflow(
        windowsReleaseWorkflow,
        flutterVersion: flutterVersion,
      );
      validateLinuxReleaseWorkflow(
        linuxReleaseWorkflow,
        flutterVersion: flutterVersion,
      );
      validateLinuxWorkflow(linuxWorkflow, flutterVersion: flutterVersion);
      validateWindowsWorkflow(windowsWorkflow, flutterVersion: flutterVersion);
    },
  );

  test('Linux contract rejects a Windows build', () {
    final invalid = linuxWorkflow.replaceFirst(
      'flutter build linux --release',
      'flutter build windows --release',
    );

    expect(
      () => validateLinuxWorkflow(invalid, flutterVersion: flutterVersion),
      throwsA(isA<FormatException>()),
    );
  });

  test('Windows contract rejects omitted Linux test exclusions', () {
    final invalid = windowsWorkflow.replaceFirst(
      'flutter test --exclude-tags "linux-only,golden-linux"',
      'flutter test',
    );

    expect(
      () => validateWindowsWorkflow(invalid, flutterVersion: flutterVersion),
      throwsA(isA<FormatException>()),
    );
  });

  test('Validation contract rejects write permissions and publication', () {
    final writable = linuxWorkflow.replaceFirst(
      'permissions:\n  contents: read',
      'permissions:\n  contents: write',
    );
    expect(
      () => validateLinuxWorkflow(writable, flutterVersion: flutterVersion),
      throwsA(isA<FormatException>()),
    );

    final publishing =
        '$windowsWorkflow\n      - name: Publish release\n'
        '        run: gh release create v-test\n';
    expect(
      () => validateWindowsWorkflow(publishing, flutterVersion: flutterVersion),
      throwsA(isA<FormatException>()),
    );
  });

  test('Validation contract rejects incomplete cache keys', () {
    final invalid = linuxWorkflow.replaceFirst(
      r"key: ${{ runner.os }}-flutter-3.47.9-pub-${{ hashFiles('pubspec.lock') }}",
      r'key: ${{ runner.os }}-flutter-3.47.9-pub-',
    );

    expect(
      () => validateLinuxWorkflow(invalid, flutterVersion: flutterVersion),
      throwsA(isA<FormatException>()),
    );
  });

  test('Linux release contract rejects branch-triggered publication', () {
    final invalid = linuxReleaseWorkflow.replaceFirst(
      'on:\n  push:\n    tags:\n      - "v*"\n',
      'on:\n  push:\n    branches:\n      - main\n',
    );
    expect(
      () =>
          validateLinuxReleaseWorkflow(invalid, flutterVersion: flutterVersion),
      throwsA(isA<FormatException>()),
    );
  });
}

void validateLinuxWorkflow(String workflow, {required String flutterVersion}) {
  final text = _normalize(workflow);
  _validateValidationMetadata(text, 'Linux CI');
  _expect(text, 'runs-on: ubuntu-latest', 'Linux CI runner');
  _expect(text, 'tool/linux_development_manifest.json', 'Linux package source');
  _expect(text, 'flutter gen-l10n', 'Linux localization generation');
  _expect(
    text,
    'dart run tool/validate_localizations.dart',
    'Linux localization catalog validation',
  );
  _expect(
    text,
    'dart run tool/validate_localization_scripts.dart',
    'Linux localization script validation',
  );
  _expect(
    text,
    'dart run tool/validate_localization_source.dart',
    'Linux localization source validation',
  );
  _expect(text, 'flutter analyze', 'Linux analyzer');
  _expect(
    text,
    'flutter test --exclude-tags "windows-only,golden-windows"',
    'Linux test partition',
  );
  _expect(text, 'flutter build linux --release', 'Linux build');
  _expect(text, 'uses: actions/upload-artifact@v4', 'Linux artifact upload');
  _expect(text, 'path: build/linux/x64/release/bundle/', 'Linux artifact path');
  _expect(
    text,
    'if-no-files-found: error',
    'Linux artifact missing-file failure',
  );
  _expectCacheContract(text, flutterVersion);
  _reject(text, 'flutter build windows', 'Linux CI Windows build');
}

void validateWindowsWorkflow(
  String workflow, {
  required String flutterVersion,
}) {
  final text = _normalize(workflow);
  _validateValidationMetadata(text, 'Windows CI');
  _expect(text, 'runs-on: windows-latest', 'Windows CI runner');
  _expect(text, 'flutter gen-l10n', 'Windows localization generation');
  _expect(
    text,
    'dart run tool/validate_localizations.dart',
    'Windows localization catalog validation',
  );
  _expect(
    text,
    'dart run tool/validate_localization_scripts.dart',
    'Windows localization script validation',
  );
  _expect(
    text,
    'dart run tool/validate_localization_source.dart',
    'Windows localization source validation',
  );
  _expect(text, 'flutter analyze', 'Windows analyzer');
  _expect(
    text,
    'flutter test --exclude-tags "linux-only,golden-linux"',
    'Windows test partition',
  );
  _expect(text, 'flutter build windows --release', 'Windows build');
  _expectCacheContract(text, flutterVersion);
  for (final forbidden in const [
    'PortableGit',
    'package_windows_release.ps1',
    'GITEE_TOKEN',
    'upload_gitee_release.ps1',
    'prune_gitee_release_assets.ps1',
  ]) {
    _reject(text, forbidden, 'Windows CI release-only content');
  }
  _reject(text, 'flutter build linux', 'Windows CI Linux build');
}

void validateWindowsReleaseWorkflow(
  String workflow, {
  required String flutterVersion,
}) {
  final text = _normalize(workflow);
  _expect(
    text,
    'on:\n  push:\n    tags:\n      - "v*"\n',
    'tag-only release trigger',
  );
  _reject(text, 'pull_request:', 'release pull-request trigger');
  _reject(text, '  branches:', 'release branch trigger');
  _expect(text, 'permissions:\n  contents: write', 'release write permission');
  _expect(text, 'runs-on: windows-latest', 'release runner');
  _expect(text, 'flutter-version: "$flutterVersion"', 'release Flutter pin');
  _expect(
    text,
    'flutter test --exclude-tags "linux-only,golden-linux"',
    'release Windows test partition',
  );
  _expect(text, 'flutter build windows --release', 'release Windows build');
  _expect(text, 'fetch_portablegit_runtime.ps1', 'PortableGit fetch');
  _expect(text, 'package_windows_release.ps1', 'Windows packaging');
  _expect(text, 'gh release create', 'GitHub release publication');
  _expect(text, 'upload_gitee_release.ps1', 'Gitee release publication');
  _expect(text, 'prune_gitee_release_assets.ps1', 'Gitee release retention');
  _reject(text, 'flutter build linux', 'release Linux build');
}

void validateLinuxReleaseWorkflow(
  String workflow, {
  required String flutterVersion,
}) {
  final text = _normalize(workflow);
  _expect(
    text,
    'on:\n  push:\n    tags:\n      - "v*"\n',
    'Linux DEB tag-only release trigger',
  );
  _reject(text, 'pull_request:', 'Linux DEB pull-request trigger');
  _reject(text, '  branches:', 'Linux DEB branch trigger');
  _expect(
    text,
    'permissions:\n  contents: write',
    'Linux DEB release write permission',
  );
  _expect(text, 'runs-on: ubuntu-latest', 'Linux DEB runner');
  _expect(text, 'flutter-version: "$flutterVersion"', 'Linux DEB Flutter pin');
  _expect(
    text,
    'flutter test --exclude-tags "windows-only,golden-windows"',
    'Linux DEB test partition',
  );
  _expect(text, 'flutter build linux --release', 'Linux DEB bundle');
  _expect(text, 'package_linux_deb.sh', 'Linux DEB packaging');
  _expect(text, 'dpkg-deb --info', 'Linux DEB verification');
  _expect(text, 'gh release upload', 'Linux DEB GitHub publication');
  _expect(text, 'upload_gitee_release.ps1', 'Linux DEB Gitee publication');
  _expect(text, 'prune_gitee_release_assets.ps1', 'Linux DEB Gitee retention');
  _expectCacheContract(text, flutterVersion);
  _reject(text, 'flutter build windows', 'Linux release Windows build');
}

void _validateValidationMetadata(String workflow, String label) {
  _expect(
    workflow,
    'on:\n  push:\n  pull_request:\n',
    '$label push and pull-request triggers',
  );
  _expect(
    workflow,
    'permissions:\n  contents: read',
    '$label read-only repository permission',
  );
  _rejectPattern(
    RegExp(r'^  [a-z-]+:\s+write\s*$', multiLine: true),
    workflow,
    '$label write permission',
  );
  _expect(
    workflow,
    r'group: ${{ github.workflow }}-${{ github.ref }}',
    '$label concurrency group',
  );
  _expect(workflow, 'cancel-in-progress: true', '$label cancellation');
  _rejectPattern(
    RegExp(r'^    tags:', multiLine: true),
    workflow,
    '$label tag-only trigger',
  );
  _rejectPattern(
    RegExp(r'\bgh\s+release\s+create\b'),
    workflow,
    '$label release publication',
  );
  _reject(workflow, 'upload_gitee_release.ps1', '$label Gitee publication');
  _reject(
    workflow,
    'prune_gitee_release_assets.ps1',
    '$label release retention',
  );
}

void _expectCacheContract(String workflow, String flutterVersion) {
  _expect(workflow, 'uses: actions/cache@v4', 'dependency cache');
  _expect(workflow, r'path: ${{ env.PUB_CACHE }}', 'dependency cache path');
  final key =
      "key: \${{ runner.os }}-flutter-$flutterVersion-pub-"
      "\${{ hashFiles('pubspec.lock') }}";
  _expect(workflow, key, 'dependency cache key');
  _expect(
    workflow,
    "restore-keys: |\n            "
        "\${{ runner.os }}-flutter-$flutterVersion-pub-\n",
    'dependency cache fallback key',
  );
}

String _readProjectFile(String relativePath) {
  final path = [
    Directory.current.path,
    ...relativePath.split('/'),
  ].join(Platform.pathSeparator);
  return _normalize(File(path).readAsStringSync());
}

String _normalize(String text) =>
    text.replaceAll('\r\n', '\n').replaceAll('\r', '\n').trim();

void _expect(String text, String expected, String description) {
  if (!text.contains(expected)) {
    throw FormatException('$description is missing: $expected');
  }
}

void _reject(String text, String forbidden, String description) {
  if (text.contains(forbidden)) {
    throw FormatException('$description must not contain: $forbidden');
  }
}

void _rejectPattern(RegExp pattern, String text, String description) {
  final match = pattern.firstMatch(text);
  if (match != null) {
    throw FormatException('$description must not contain: ${match.group(0)}');
  }
}
