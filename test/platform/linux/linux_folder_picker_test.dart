import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:git_gui_expand/core/services/app_log_service.dart';
import 'package:git_gui_expand/core/services/app_storage_service.dart';
import 'package:git_gui_expand/core/services/folder_picker_service.dart';

import '../../support/platform_test_case.dart';

void main() {
  late Directory temporaryRoot;
  late AppLogService logger;

  setUp(() async {
    temporaryRoot = await Directory.systemTemp.createTemp(
      'git_gui_linux_picker_',
    );
    final storage = AppStorageService(
      softwareDirectoryOverride: temporaryRoot.path,
    );
    logger = AppLogService(storage: storage);
  });

  tearDown(() async {
    await logger.flush();
    if (await temporaryRoot.exists()) {
      await temporaryRoot.delete(recursive: true);
    }
  });

  linuxOnlyTest(
    'Linux folder picker forwards title and initial directory',
    () async {
      final initial = Directory(
        '${temporaryRoot.path}${Platform.pathSeparator}initial',
      );
      await initial.create();
      List<String>? received;
      final picker = FolderPickerService(
        logService: logger,
        zenityRunner: (arguments) async {
          received = arguments;
          return ProcessResult(1, 0, '${initial.absolute.path}\n', '');
        },
      );

      final selected = await picker.pickFolder(
        initialDirectory: initial.path,
        title: 'Choose repository',
      );

      expect(selected, initial.absolute.path);
      expect(received, contains('--directory'));
      expect(received, contains('--title=Choose repository'));
      expect(
        received,
        contains(
          '--filename=${initial.absolute.path}${Platform.pathSeparator}',
        ),
      );
    },
  );

  linuxOnlyTest(
    'Linux folder picker treats zenity cancel as no selection',
    () async {
      final picker = FolderPickerService(
        logService: logger,
        zenityRunner: (_) async => ProcessResult(1, 1, '', ''),
      );

      expect(await picker.pickFolder(), isNull);
    },
  );

  linuxOnlyTest(
    'Linux folder picker omits a missing initial directory',
    () async {
      final missing = Directory(
        '${temporaryRoot.path}${Platform.pathSeparator}missing-initial',
      );
      List<String>? received;
      final picker = FolderPickerService(
        logService: logger,
        zenityRunner: (arguments) async {
          received = arguments;
          return ProcessResult(0, 1, '', '');
        },
      );

      await picker.pickFolder(initialDirectory: missing.path);

      expect(received, isNot(contains(startsWith('--filename='))));
    },
  );

  linuxOnlyTest(
    'Linux folder picker preserves whitespace in a selected path',
    () async {
      final selectedDirectory = Directory(
        '${temporaryRoot.path}${Platform.pathSeparator} spaced folder ',
      );
      await selectedDirectory.create();
      final picker = FolderPickerService(
        logService: logger,
        zenityRunner: (_) async =>
            ProcessResult(0, 0, '${selectedDirectory.absolute.path}\n', ''),
      );

      expect(await picker.pickFolder(), selectedDirectory.absolute.path);
    },
  );

  linuxOnlyTest(
    'Linux folder picker rejects a missing selected path',
    () async {
      final missing = Directory(
        '${temporaryRoot.path}${Platform.pathSeparator}missing',
      );
      final picker = FolderPickerService(
        logService: logger,
        zenityRunner: (_) async => ProcessResult(0, 0, '${missing.path}\n', ''),
      );

      await expectLater(
        picker.pickFolder(),
        throwsA(isA<FileSystemException>()),
      );
    },
  );

  linuxOnlyTest('Linux folder picker surfaces zenity failures', () async {
    final picker = FolderPickerService(
      logService: logger,
      zenityRunner: (_) async => ProcessResult(0, 5, '', 'dialog timeout'),
    );

    await expectLater(
      picker.pickFolder(),
      throwsA(
        isA<Exception>().having(
          (error) => error.toString(),
          'message',
          contains('dialog timeout'),
        ),
      ),
    );
  });
}
