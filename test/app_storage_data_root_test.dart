import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:git_gui_expand/core/services/app_storage_service.dart';

void main() {
  late Directory temporaryRoot;

  setUp(() async {
    temporaryRoot = await Directory.systemTemp.createTemp('git_gui_data_root_');
  });

  tearDown(() async {
    if (await temporaryRoot.exists()) {
      await temporaryRoot.delete(recursive: true);
    }
  });

  test('installed data root owns user data and runtime state', () async {
    final software = Directory(
      '${temporaryRoot.path}${Platform.pathSeparator}usr-lib-app',
    );
    final dataRoot = Directory(
      '${temporaryRoot.path}${Platform.pathSeparator}xdg-data',
    );
    final storage = AppStorageService(
      softwareDirectoryOverride: software.path,
      dataRootOverride: dataRoot.path,
    );

    expect(storage.softwareDirectory, software.absolute.path);
    expect(storage.dataRootDirectory, dataRoot.absolute.path);
    expect(
      storage.dataDirectory.path,
      '${dataRoot.absolute.path}${Platform.pathSeparator}userdata',
    );
    expect(
      storage.runtimeDirectory.path,
      '${dataRoot.absolute.path}${Platform.pathSeparator}runtime',
    );

    expect(await storage.ensureDataDirectory(), isA<Directory>());
    expect(await storage.ensureLogsDirectory(), isA<Directory>());
    expect(await storage.dataDirectory.exists(), isTrue);
    expect(await storage.logsDirectory.exists(), isTrue);

    final inspection = await storage.inspectLocations();
    expect(inspection.dataWriteError, isNull);
    expect(inspection.runtimeWriteError, isNull);
  });

  test('portable storage keeps using the software directory', () {
    final software = Directory(
      '${temporaryRoot.path}${Platform.pathSeparator}portable-app',
    );
    final storage = AppStorageService(softwareDirectoryOverride: software.path);

    expect(storage.dataRootDirectory, software.absolute.path);
    expect(
      storage.dataDirectory.path,
      '${software.absolute.path}${Platform.pathSeparator}userdata',
    );
    expect(
      storage.runtimeDirectory.path,
      '${software.absolute.path}${Platform.pathSeparator}runtime',
    );
  });
}
