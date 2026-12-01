import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:git_gui_expand/core/services/app_log_service.dart';
import 'package:git_gui_expand/core/services/app_storage_service.dart';
import 'package:git_gui_expand/core/services/font_catalog_service.dart';
import 'package:git_gui_expand/core/services/settings_service.dart';
import 'package:git_gui_expand/features/dialogs/settings_dialog.dart';
import 'package:git_gui_expand/features/repository/repository_controller.dart';

void main() {
  late Directory temporaryRoot;

  setUp(() async {
    temporaryRoot = await Directory.systemTemp.createTemp(
      'git_gui_settings_storage_',
    );
  });

  tearDown(() async {
    if (await temporaryRoot.exists()) {
      await temporaryRoot.delete(recursive: true);
    }
  });

  testWidgets('Git settings shows portable storage success locations', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(1200, 900);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    final software = Directory(
      '${temporaryRoot.path}${Platform.pathSeparator}software',
    );
    await tester.runAsync(software.create);
    final storage = AppStorageService(softwareDirectoryOverride: software.path);
    final controller = RepositoryController(
      settingsService: SettingsService(storage: storage),
      logService: AppLogService(storage: storage),
    );
    addTearDown(controller.dispose);
    final inspection = PortableStorageInspection(
      softwareDirectory: storage.softwareDirectory,
      dataDirectory: storage.dataDirectory.path,
      gitRuntimeDirectory: storage.gitRuntimeRoot.path,
      dataWriteError: null,
      runtimeWriteError: null,
    );

    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: SettingsDialog(
            controller: controller,
            initialSection: SettingsSection.git,
            fontCatalogService: _FakeFontCatalogService(),
            storageInspectionOverride: inspection,
          ),
        ),
      ),
    );
    await tester.pump();

    expect(find.text('设置数据目录'), findsOneWidget);
    expect(find.text('托管的 Git 运行时位置'), findsOneWidget);
    expect(find.text(storage.dataDirectory.path), findsOneWidget);
    expect(find.text(storage.gitRuntimeRoot.path), findsOneWidget);
    expect(find.text('便携数据目录可正常写入。'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets(
    'Git settings reports write failure without repository fallback',
    (tester) async {
      tester.view.physicalSize = const Size(1200, 900);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);
      final fileAsRoot = File(
        '${temporaryRoot.path}${Platform.pathSeparator}not-a-directory',
      );
      await tester.runAsync(() => fileAsRoot.writeAsString('file'));
      final storage = AppStorageService(
        softwareDirectoryOverride: fileAsRoot.path,
      );
      final controller = RepositoryController(
        settingsService: SettingsService(storage: storage),
        logService: AppLogService(storage: storage),
      );
      addTearDown(controller.dispose);
      final inspection = PortableStorageInspection(
        softwareDirectory: storage.softwareDirectory,
        dataDirectory: storage.dataDirectory.path,
        gitRuntimeDirectory: storage.gitRuntimeRoot.path,
        dataWriteError: 'permission denied',
        runtimeWriteError: 'permission denied',
      );

      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: SettingsDialog(
              controller: controller,
              initialSection: SettingsSection.git,
              fontCatalogService: _FakeFontCatalogService(),
              storageInspectionOverride: inspection,
            ),
          ),
        ),
      );
      await tester.pump();

      expect(find.textContaining('无法写入便携数据目录'), findsWidgets);
      expect(find.textContaining('不会回退到已打开仓库内部'), findsWidgets);
      expect(tester.takeException(), isNull);
    },
  );
}

class _FakeFontCatalogService extends FontCatalogService {
  @override
  Future<List<String>> loadInstalledFonts() async => const ['Segoe UI'];
}
