import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:git_gui_expand/core/constants/app_info.dart';
import 'package:git_gui_expand/core/constants/changelog.dart';

import 'support/platform_test_case.dart';

void main() {
  windowsOnlyTest(
    'application Launcher package and changelog versions match',
    () async {
      final root = Directory.current.path;
      final pubspec = await File('$root${Platform.pathSeparator}pubspec.yaml')
          .readAsString();
      final launcher = await File(
        '$root${Platform.pathSeparator}windows'
        '${Platform.pathSeparator}launcher'
        '${Platform.pathSeparator}launcher.rc',
      ).readAsString();
      final changelog = await File('$root${Platform.pathSeparator}CHANGELOG.md')
          .readAsString();

      expect(AppInfo.version, '0.13.0');
      expect(pubspec, contains('version: 0.13.0+26'));
      expect(launcher, contains('FILEVERSION 0,13,0,26'));
      expect(launcher, contains('PRODUCTVERSION 0,13,0,26'));
      expect(launcher, contains('VALUE "FileVersion", "0.13.0.26"'));
      expect(launcher, contains('VALUE "ProductVersion", "0.13.0.26"'));
      expect(changelog, contains('## 0.13.0 - 2026-12-11'));
      expect(builtInChangelog.first.version, AppInfo.version);
    },
  );
}
