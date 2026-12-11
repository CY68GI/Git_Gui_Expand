import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:git_gui_expand/core/services/app_log_service.dart';
import 'package:git_gui_expand/core/services/app_storage_service.dart';
import 'package:git_gui_expand/core/services/installation_maintenance_service.dart';
import 'package:git_gui_expand/core/utils/portable_path_guard.dart';

import 'support/platform_test_case.dart';

void main() {
  late Directory temporaryRoot;

  setUp(() async {
    temporaryRoot = await Directory.systemTemp.createTemp(
      'git_gui_portable_boundary_',
    );
  });

  tearDown(() async {
    if (await temporaryRoot.exists()) {
      await temporaryRoot.delete(recursive: true);
    }
  });

  test('canonical path guard rejects escapes and ambiguous segments', () async {
    final software = Directory(
      '${temporaryRoot.path}${Platform.pathSeparator}software',
    );
    final managed = Directory(
      '${software.path}${Platform.pathSeparator}userdata',
    );
    final outside = Directory(
      '${temporaryRoot.path}${Platform.pathSeparator}outside',
    );
    await software.create();
    await managed.create();
    await outside.create();

    expect(
      await PortablePathGuard.requireWithin(
        path: managed.path,
        root: software.path,
      ),
      isNotEmpty,
    );
    await expectLater(
      PortablePathGuard.requireWithin(path: outside.path, root: software.path),
      throwsA(
        isA<PortablePathGuardException>().having(
          (error) => error.violation,
          'violation',
          PortablePathViolation.outsideBoundary,
        ),
      ),
    );
    final separator = Platform.pathSeparator;
    await expectLater(
      PortablePathGuard.requireWithin(
        path:
            '${software.path}$separator..$separator'
            'outside',
        root: software.path,
      ),
      throwsA(
        isA<PortablePathGuardException>().having(
          (error) => error.violation,
          'violation',
          PortablePathViolation.ambiguousSegments,
        ),
      ),
    );
  });

  test('canonical path guard rejects directory link escapes', () async {
    final software = Directory(
      '${temporaryRoot.path}${Platform.pathSeparator}software',
    );
    final outside = Directory(
      '${temporaryRoot.path}${Platform.pathSeparator}outside',
    );
    final versions = Directory(
      '${software.path}${Platform.pathSeparator}versions',
    );
    final redirected = Directory(
      '${versions.path}${Platform.pathSeparator}redirected',
    );
    await versions.create(recursive: true);
    await outside.create();
    expect(await _createDirectoryAlias(redirected, outside), isTrue);
    addTearDown(() => _removeDirectoryAlias(redirected));

    await expectLater(
      PortablePathGuard.requireWithin(
        path: redirected.path,
        root: software.path,
      ),
      throwsA(
        isA<PortablePathGuardException>().having(
          (error) => error.violation,
          'violation',
          PortablePathViolation.outsideBoundary,
        ),
      ),
    );
  });

  test(
    'repository-local lookalike directories never become app storage',
    () async {
      final software = Directory(
        '${temporaryRoot.path}${Platform.pathSeparator}software',
      );
      final repository = Directory(
        '${temporaryRoot.path}${Platform.pathSeparator}repository',
      );
      await software.create();
      await repository.create();
      for (final name in ['userdata', 'versions', 'runtime', 'updates']) {
        await Directory('${repository.path}${Platform.pathSeparator}$name')
            .create();
      }
      final storage = AppStorageService(
        softwareDirectoryOverride: software.path,
      );

      await storage.ensureDataDirectory();
      await storage.ensureLogsDirectory();

      expect(
        PortablePathGuard.isSameOrWithin(
          storage.dataDirectory.path,
          repository.path,
        ),
        isFalse,
      );
      expect(
        PortablePathGuard.isSameOrWithin(
          storage.gitRuntimeRoot.path,
          repository.path,
        ),
        isFalse,
      );
      expect(
        await Directory('${repository.path}${Platform.pathSeparator}userdata')
            .list()
            .isEmpty,
        isTrue,
      );
    },
  );

  test('maintenance refuses a scan root from another installation', () async {
    final software = Directory(
      '${temporaryRoot.path}${Platform.pathSeparator}software',
    );
    final otherSoftware = Directory(
      '${temporaryRoot.path}${Platform.pathSeparator}other-software',
    );
    final target = File(
      '${otherSoftware.path}${Platform.pathSeparator}versions'
      '${Platform.pathSeparator}0.9.0${Platform.pathSeparator}version.json',
    );
    await target.parent.create(recursive: true);
    await target.writeAsString('old');
    final storage = AppStorageService(softwareDirectoryOverride: software.path);
    final service = InstallationMaintenanceService(storage: storage);
    final scan = MaintenanceScanResult(
      softwareDirectory: otherSoftware.path,
      currentVersion: '1.0.0',
      items: [
        MaintenanceItem(
          path: target.parent.path,
          kind: MaintenanceItemKind.oldVersion,
          size: 3,
        ),
      ],
    );

    final result = await service.cleanup(scan);

    expect(result.removed, isEmpty);
    expect(result.failed, hasLength(1));
    expect(await target.exists(), isTrue);
  });

  test(
    'maintenance refuses targets overlapping an opened repository',
    () async {
      final software = Directory(
        '${temporaryRoot.path}${Platform.pathSeparator}software',
      );
      final obsoleteVersion = Directory(
        '${software.path}${Platform.pathSeparator}versions'
        '${Platform.pathSeparator}0.9.0',
      );
      final repository = Directory(
        '${obsoleteVersion.path}${Platform.pathSeparator}worktree',
      );
      await Directory('${repository.path}${Platform.pathSeparator}.git')
          .create(recursive: true);
      final keep = File('${repository.path}${Platform.pathSeparator}keep.txt');
      await keep.writeAsString('keep');
      final storage = AppStorageService(
        softwareDirectoryOverride: software.path,
      );
      final service = InstallationMaintenanceService(
        storage: storage,
        logService: AppLogService(storage: storage),
      );

      final result = await service.cleanup(
        MaintenanceScanResult(
          softwareDirectory: software.path,
          currentVersion: '1.0.0',
          items: [
            MaintenanceItem(
              path: obsoleteVersion.path,
              kind: MaintenanceItemKind.oldVersion,
              size: 1,
            ),
          ],
        ),
        openedRepositoryPath: repository.path,
      );

      expect(result.removed, isEmpty);
      expect(result.failed, hasLength(1));
      expect(await keep.exists(), isTrue);
    },
  );

  windowsOnlyTest(
    'launcher maintenance refuses a redirected staging directory',
    () async {
      final software = Directory(
        '${temporaryRoot.path}${Platform.pathSeparator}software',
      );
      final outside = Directory(
        '${temporaryRoot.path}${Platform.pathSeparator}outside-maintenance',
      );
      final dataDirectory = Directory(
        '${software.path}${Platform.pathSeparator}userdata',
      );
      final maintenanceAlias = Directory(
        '${dataDirectory.path}${Platform.pathSeparator}maintenance',
      );
      await dataDirectory.create(recursive: true);
      await outside.create();
      expect(await _createDirectoryAlias(maintenanceAlias, outside), isTrue);
      addTearDown(() => _removeDirectoryAlias(maintenanceAlias));

      final storage = AppStorageService(
        softwareDirectoryOverride: software.path,
      );
      await storage.currentVersionFile.writeAsString('1.0.0');
      await storage.launcherFile.writeAsString('old launcher');
      final source = File(
        '${storage.versionsDirectory.path}${Platform.pathSeparator}1.0.0'
        '${Platform.pathSeparator}maintenance'
        '${Platform.pathSeparator}GitGuiExpandLauncher.exe',
      );
      await source.parent.create(recursive: true);
      await source.writeAsString('new launcher');

      final service = InstallationMaintenanceService(
        storage: storage,
        logService: AppLogService(storage: storage),
      );

      await expectLater(
        service.scheduleLauncherSelfUpdate(),
        throwsA(isA<PortablePathGuardException>()),
      );
      expect(
        await File(
          '${outside.path}${Platform.pathSeparator}update-launcher.ps1',
        ).exists(),
        isFalse,
      );
    },
  );

  test('storage inspection reports writable and failure states', () async {
    final software = Directory(
      '${temporaryRoot.path}${Platform.pathSeparator}software',
    );
    await software.create();
    final healthy = await AppStorageService(
      softwareDirectoryOverride: software.path,
    ).inspectLocations();
    expect(healthy.isWritable, isTrue);
    expect(healthy.dataDirectory, contains('userdata'));
    expect(healthy.gitRuntimeDirectory, contains('runtime'));

    final fileAsRoot = File(
      '${temporaryRoot.path}${Platform.pathSeparator}not-a-directory',
    );
    await fileAsRoot.writeAsString('file');
    final broken = await AppStorageService(
      softwareDirectoryOverride: fileAsRoot.path,
    ).inspectLocations();
    expect(broken.isWritable, isFalse);
    expect(broken.dataWriteError, isNotNull);
    expect(broken.runtimeWriteError, isNotNull);
  });

  test('unsafe runtime version paths are rejected before construction', () {
    final storage = AppStorageService(
      softwareDirectoryOverride: temporaryRoot.path,
    );

    expect(
      () => storage.gitRuntimeVersionDirectory('../outside'),
      throwsA(isA<FormatException>()),
    );
    expect(
      () => storage.gitRuntimeStageDirectory('..\\outside'),
      throwsA(isA<FormatException>()),
    );
  });
}

Future<bool> _createDirectoryAlias(Directory link, Directory target) async {
  if (Platform.isWindows) {
    final result = await Process.run('cmd.exe', [
      '/d',
      '/c',
      'mklink',
      '/J',
      link.path,
      target.path,
    ], runInShell: false);
    return result.exitCode == 0;
  }
  await Link(link.path).create(target.path);
  return true;
}

Future<void> _removeDirectoryAlias(Directory link) async {
  if (Platform.isWindows) {
    if (await link.exists()) {
      await Process.run('cmd.exe', [
        '/d',
        '/c',
        'rmdir',
        link.path,
      ], runInShell: false);
    }
    return;
  }
  if (await Link(link.path).exists()) {
    await Link(link.path).delete();
  }
}
