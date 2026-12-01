import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:git_gui_expand/core/localization/app_localizations.dart';
import 'package:git_gui_expand/core/localization/runtime_messages.dart';
import 'package:git_gui_expand/core/services/app_log_service.dart';
import 'package:git_gui_expand/core/services/app_storage_service.dart';
import 'package:git_gui_expand/core/services/recent_repositories_service.dart';
import 'package:git_gui_expand/core/services/settings_service.dart';
import 'package:git_gui_expand/features/repository/repository_controller.dart';

import 'support/localized_message_fixture.dart';

void main() {
  late Directory temporaryRoot;
  late Directory repository;
  late AppLogService logService;
  late RepositoryController controller;

  setUp(() async {
    temporaryRoot = await Directory.systemTemp.createTemp(
      'git_gui_plan_consent_',
    );
    repository = Directory(
      '${temporaryRoot.path}${Platform.pathSeparator}repository',
    );
    await repository.create();
    await _git(repository, ['init', '-b', 'main']);
    await _git(repository, ['config', 'user.name', 'Plan Consent Test']);
    await _git(repository, ['config', 'user.email', 'consent@example.invalid']);
    await File('${repository.path}${Platform.pathSeparator}alpha.txt')
        .writeAsString('alpha');
    await File('${repository.path}${Platform.pathSeparator}beta.txt')
        .writeAsString('beta');
    await _git(repository, ['add', '-A']);
    await _git(repository, ['commit', '-m', 'initial']);

    final storage = AppStorageService(
      softwareDirectoryOverride: temporaryRoot.path,
    );
    logService = AppLogService(storage: storage)
      ..setLocale(AppLocalizations.english);
    controller = RepositoryController(
      settingsService: SettingsService(
        storage: storage,
        logService: logService,
      ),
      logService: logService,
      recentRepositoriesService: RecentRepositoriesService(
        storage: storage,
        logService: logService,
      ),
    );
    await controller.initialize();
    final opened = await controller.openRepository(repository.path);
    expect(opened.isSuccess, isTrue, reason: fixtureText(opened.message));
  });

  tearDown(() async {
    controller.dispose();
    await logService.flush();
    if (await temporaryRoot.exists()) {
      await temporaryRoot.delete(recursive: true);
    }
  });

  test(
    'remote-write approval is rejected without plan-scoped consent',
    () async {
      var runCount = 0;
      controller.pendingOperations = [
        _fakeOperation(
          id: 'push-without-target',
          kind: PlannedOperationKind.pushCurrentBranch,
          run: () async {
            runCount += 1;
            return OperationOutcome.success(fixtureMessage('pushed'));
          },
        ),
      ];

      final legacy = await controller.executePendingOperations(
        confirmedDangerous: true,
      );
      expect(legacy.isSuccess, isFalse);
      expect(runCount, 0);

      final missingTarget = await controller.executeApprovedOperations(
        confirmedDangerous: true,
        approvedPlanRevision: controller.pendingPlanRevision,
        acknowledgedHazardIds: const {},
      );
      expect(missingTarget.isSuccess, isFalse);
      expect(
        fixtureText(missingTarget.message),
        contains('Remote-write targets are missing'),
      );
      expect(runCount, 0);
    },
  );

  test(
    'changing any approved remote target expires the old approval',
    () async {
      var runCount = 0;
      final operation = _fakeOperation(
        id: 'push-target',
        kind: PlannedOperationKind.pushRemote,
        remoteWriteTargets: [
          RemoteWriteTarget(
            remoteName: 'origin',
            destination: 'https://github.com/example/original.git',
            refName: 'main',
            operation: 'push-remote',
          ),
        ],
        run: () async {
          runCount += 1;
          return OperationOutcome.success(fixtureMessage('pushed'));
        },
      );
      controller.pendingOperations = [operation];
      final approvedRevision = controller.pendingPlanRevision;

      controller.pendingOperations = [
        operation.copyWith(
          remoteWriteTargets: [
            RemoteWriteTarget(
              remoteName: 'origin',
              destination: 'https://github.com/example/changed.git',
              refName: 'release',
              operation: 'push-remote',
              force: true,
            ),
          ],
        ),
      ];
      expect(controller.pendingPlanRevision, isNot(approvedRevision));

      final result = await controller.executeApprovedOperations(
        confirmedDangerous: true,
        approvedPlanRevision: approvedRevision,
        acknowledgedHazardIds: const {},
      );
      expect(result.isSuccess, isFalse);
      expect(runCount, 0);
      await logService.flush();
      final detailed = await logService.readRecent(AppLogType.detailed);
      expect(detailed, contains('plan.approval.stale'));
    },
  );

  test(
    'all remote destinations are audited with credentials redacted',
    () async {
      var runCount = 0;
      controller.pendingOperations = [
        _fakeOperation(
          id: 'push-all',
          kind: PlannedOperationKind.pushAllRemotes,
          remoteWriteTargets: [
            RemoteWriteTarget(
              remoteName: 'github',
              destination:
                  'https://user:super-secret@github.com/example/repo.git',
              refName: 'main',
              operation: 'push-all-remotes',
            ),
            RemoteWriteTarget(
              remoteName: 'gitee',
              destination: 'git@gitee.com:example/repo.git',
              refName: 'main',
              operation: 'push-all-remotes',
              force: true,
              replacesHistory: true,
            ),
          ],
          run: () async {
            runCount += 1;
            return OperationOutcome.success(fixtureMessage('pushed all'));
          },
        ),
      ];
      final requestId = controller.pendingPlanRevision;

      final result = await controller.executeApprovedOperations(
        confirmedDangerous: true,
        approvedPlanRevision: requestId,
        acknowledgedHazardIds: const {},
      );
      expect(result.isSuccess, isTrue, reason: fixtureText(result.message));
      expect(runCount, 1);
      await logService.flush();

      final detailed = await logService.readRecent(AppLogType.detailed);
      expect(detailed, contains('plan.approval.accepted'));
      expect(detailed, contains('plan.execute.started'));
      expect(detailed, contains('requestId=$requestId'));
      expect(detailed, contains('target1_Remote=github'));
      expect(detailed, contains('target2_Remote=gitee'));
      expect(detailed, contains('target2_Force=true'));
      expect(detailed, contains('target2_ReplacesHistory=true'));
      expect(detailed, contains('https://***@github.com/example/repo.git'));
      expect(detailed, isNot(contains('super-secret')));
    },
  );

  test(
    'queued dangerous operations receive stable unique identities',
    () async {
      controller.setActiveSide(ExplorerSide.left);
      controller.toggleSelection(ExplorerSide.left, 'alpha.txt');
      expect((await controller.deleteSelectedPaths()).isSuccess, isTrue);
      controller.clearSelection(ExplorerSide.left);
      controller.toggleSelection(ExplorerSide.left, 'beta.txt');
      expect((await controller.deleteSelectedPaths()).isSuccess, isTrue);

      final hazards = controller.pendingOperations
          .map((operation) => operation.hazardId)
          .toList(growable: false);
      expect(hazards, hasLength(2));
      expect(
        hazards.every((value) => value?.startsWith('file-delete:') ?? false),
        isTrue,
      );
      expect(hazards.toSet(), hasLength(2));
    },
  );

  test('every dangerous step needs its own acknowledgement', () async {
    var runCount = 0;
    OperationOutcome run() {
      runCount += 1;
      return OperationOutcome.success(fixtureMessage('deleted'));
    }

    controller.pendingOperations = [
      _fakeOperation(
        id: 'delete-a',
        kind: PlannedOperationKind.delete,
        isDangerous: true,
        hazardId: 'file-delete:delete-a',
        run: () async => run(),
      ),
      _fakeOperation(
        id: 'delete-b',
        kind: PlannedOperationKind.delete,
        isDangerous: true,
        hazardId: 'file-delete:delete-b',
        run: () async => run(),
      ),
    ];

    final partial = await controller.executeApprovedOperations(
      confirmedDangerous: true,
      approvedPlanRevision: controller.pendingPlanRevision,
      acknowledgedHazardIds: const {'file-delete:delete-a'},
    );
    expect(partial.isSuccess, isFalse);
    expect(runCount, 0);

    final complete = await controller.executeApprovedOperations(
      confirmedDangerous: true,
      approvedPlanRevision: controller.pendingPlanRevision,
      acknowledgedHazardIds: const {
        'file-delete:delete-a',
        'file-delete:delete-b',
      },
    );
    expect(complete.isSuccess, isTrue, reason: fixtureText(complete.message));
    expect(runCount, 2);
  });

  test(
    'danger acknowledgement does not replace plan-level confirmation',
    () async {
      var runCount = 0;
      controller.pendingOperations = [
        _fakeOperation(
          id: 'delete-a',
          kind: PlannedOperationKind.delete,
          isDangerous: true,
          hazardId: 'file-delete:delete-a',
          run: () async {
            runCount += 1;
            return OperationOutcome.success(fixtureMessage('deleted'));
          },
        ),
      ];
      final approvedRevision = controller.pendingPlanRevision;

      final blocked = await controller.executeApprovedOperations(
        confirmedDangerous: false,
        approvedPlanRevision: approvedRevision,
        acknowledgedHazardIds: const {'file-delete:delete-a'},
      );
      expect(blocked.isSuccess, isFalse);
      expect(runCount, 0);

      final confirmed = await controller.executeApprovedOperations(
        confirmedDangerous: true,
        approvedPlanRevision: approvedRevision,
        acknowledgedHazardIds: const {'file-delete:delete-a'},
      );
      expect(
        confirmed.isSuccess,
        isTrue,
        reason: fixtureText(confirmed.message),
      );
      expect(runCount, 1);
    },
  );

  test('canceling consent invalidates the revision and is audited', () async {
    var runCount = 0;
    controller.pendingOperations = [
      _fakeOperation(
        id: 'cancel-push',
        kind: PlannedOperationKind.pushAllRemotes,
        remoteWriteTargets: [
          RemoteWriteTarget(
            remoteName: 'origin',
            destination: 'https://user:do-not-log@example.invalid/repo.git',
            refName: 'main',
            operation: 'push-all-remotes',
          ),
        ],
        run: () async {
          runCount += 1;
          return OperationOutcome.success(fixtureMessage('pushed'));
        },
      ),
    ];
    final canceledRevision = controller.pendingPlanRevision;

    controller.recordPlanConsentRejected(
      approvedPlanRevision: canceledRevision,
      reason: 'dialog-closed-before-execution',
    );
    expect(controller.pendingPlanRevision, isNot(canceledRevision));

    final stale = await controller.executeApprovedOperations(
      confirmedDangerous: true,
      approvedPlanRevision: canceledRevision,
      acknowledgedHazardIds: const {},
    );
    expect(stale.isSuccess, isFalse);
    expect(runCount, 0);

    await logService.flush();
    final detailed = await logService.readRecent(AppLogType.detailed);
    expect(detailed, contains('plan.approval.rejected'));
    expect(detailed, contains('requestId=$canceledRevision'));
    expect(detailed, contains('reason=dialog-closed-before-execution'));
    expect(detailed, contains('https://***@example.invalid/repo.git'));
    expect(detailed, isNot(contains('do-not-log')));
  });

  test(
    'an approval cannot be reused after a failed execution attempt',
    () async {
      var runCount = 0;
      controller.pendingOperations = [
        _fakeOperation(
          id: 'first',
          kind: PlannedOperationKind.stageAll,
          run: () async {
            runCount += 1;
            return OperationOutcome.success(fixtureMessage('first'));
          },
        ),
        _fakeOperation(
          id: 'second',
          kind: PlannedOperationKind.commit,
          run: () async {
            runCount += 1;
            return OperationOutcome.failure(fixtureMessage('failed'));
          },
        ),
      ];
      final approvedRevision = controller.pendingPlanRevision;

      final firstAttempt = await controller.executeApprovedOperations(
        confirmedDangerous: true,
        approvedPlanRevision: approvedRevision,
        acknowledgedHazardIds: const {},
      );
      expect(firstAttempt.isSuccess, isFalse);
      expect(firstAttempt.completed, 1);
      expect(runCount, 2);

      final reuseAttempt = await controller.executeApprovedOperations(
        confirmedDangerous: true,
        approvedPlanRevision: approvedRevision,
        acknowledgedHazardIds: const {},
      );
      expect(reuseAttempt.isSuccess, isFalse);
      expect(runCount, 2);
    },
  );
}

PlannedRepositoryOperation _fakeOperation({
  required String id,
  required PlannedOperationKind kind,
  required Future<OperationOutcome> Function() run,
  bool isDangerous = false,
  String? hazardId,
  List<RemoteWriteTarget> remoteWriteTargets = const [],
}) {
  return PlannedRepositoryOperation(
    id: id,
    kind: kind,
    title: RuntimeMessages.messageFor('planTitleStageAll'),
    description: RuntimeMessages.messageFor('planDescriptionStageAll'),
    run: run,
    isDangerous: isDangerous,
    hazardId: hazardId,
    remoteWriteTargets: remoteWriteTargets,
  );
}

Future<void> _git(Directory directory, List<String> arguments) async {
  final result = await Process.run(
    'git',
    arguments,
    workingDirectory: directory.path,
    runInShell: false,
  );
  if (result.exitCode != 0) {
    throw StateError(
      'git ${arguments.join(' ')} failed:\n${result.stdout}\n${result.stderr}',
    );
  }
}
