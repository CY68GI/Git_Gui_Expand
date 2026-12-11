import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:git_gui_expand/core/services/app_log_service.dart';
import 'package:git_gui_expand/core/services/app_storage_service.dart';
import 'package:git_gui_expand/core/services/font_catalog_service.dart';
import 'package:git_gui_expand/core/services/git_service.dart';
import 'package:git_gui_expand/core/utils/portable_path_guard.dart';

import '../../support/platform_test_case.dart';

void main() {
  late Directory root;

  setUp(() async {
    root = await Directory.systemTemp.createTemp('git_gui_linux_smoke_');
  });

  tearDown(() async {
    if (await root.exists()) await root.delete(recursive: true);
  });

  linuxOnlyTest('workspace paths remain native Linux absolute paths', () async {
    final workspace = Directory.current.absolute;
    final repository = Directory(
      '${root.path}${Platform.pathSeparator}workspace-repository',
    );
    await repository.create();

    expect(workspace.path, startsWith('/'));
    expect(workspace.path, isNot(contains('\\')));
    expect(repository.path, startsWith(root.absolute.path));
  });

  linuxOnlyTest(
    'Git commands operate in a workspace-relative checkout',
    () async {
      final repository = Directory(
        '${root.path}${Platform.pathSeparator}relative-repository',
      );
      await repository.create();

      await GitService.initializeRepository(repository.path);
      await File('${repository.path}${Platform.pathSeparator}README.md')
          .writeAsString('# Linux smoke\n');
      final git = await Process.run(
        'git',
        ['rev-parse', '--show-toplevel'],
        workingDirectory: repository.path,
        runInShell: false,
      );

      expect(git.exitCode, 0, reason: '${git.stdout}\n${git.stderr}');
      expect(
        Directory((git.stdout as String).trim()).absolute.path,
        repository.absolute.path,
      );
      expect(
        await GitService.resolveRepositoryRoot(repository.path),
        repository.absolute.path,
      );
    },
  );

  linuxOnlyTest(
    'font catalog keeps Linux fallbacks when fc-list is absent',
    () async {
      final storage = AppStorageService(softwareDirectoryOverride: root.path);
      final fonts = await FontCatalogService(
        logService: AppLogService(storage: storage),
      ).loadInstalledFonts();

      expect(fonts, containsAll(['Noto Sans', 'Ubuntu', 'DejaVu Sans']));
    },
  );

  linuxOnlyTest(
    'portable storage stays outside repository worktrees',
    () async {
      final software = Directory(
        '${root.path}${Platform.pathSeparator}software',
      );
      final repository = Directory(
        '${root.path}${Platform.pathSeparator}repository',
      );
      await software.create();
      await repository.create();
      final storage = AppStorageService(
        softwareDirectoryOverride: software.path,
      );

      final data = await storage.ensureDataDirectory();
      final logs = await storage.ensureLogsDirectory();
      final inspection = await storage.inspectLocations(
        openedRepositoryPath: repository.path,
      );

      expect(
        await PortablePathGuard.requireWithin(
          path: data.path,
          root: software.path,
        ),
        data.path,
      );
      expect(
        await PortablePathGuard.requireWithin(path: logs.path, root: data.path),
        logs.path,
      );
      expect(inspection.isWritable, isTrue);
      await expectLater(
        PortablePathGuard.rejectRepositoryOverlap(
          path: repository.path,
          repositoryPath: repository.path,
        ),
        throwsA(
          isA<PortablePathGuardException>().having(
            (error) => error.violation,
            'violation',
            PortablePathViolation.repositoryOverlap,
          ),
        ),
      );
    },
  );
}
