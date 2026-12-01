import 'dart:async';
import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:git_gui_expand/core/accessibility/accessible_identities.dart';
import 'package:git_gui_expand/core/localization/runtime_messages.dart';
import 'package:git_gui_expand/core/models/operation_plan.dart';
import 'package:git_gui_expand/core/models/operation_safety.dart';
import 'package:git_gui_expand/features/dialogs/operation_plan_dialog.dart';

import 'support/localized_message_fixture.dart';

void main() {
  testWidgets('operation plan presenter can cancel without executing', (
    tester,
  ) async {
    final host = _FakePlanHost([_operation()]);
    await tester.pumpWidget(_DialogLauncher(host: host));

    await tester.tap(find.text('Open plan'));
    await tester.pumpAndSettle();
    expect(find.text('暂存全部更改'), findsOneWidget);

    await tester.tap(find.text('关闭'));
    await tester.pumpAndSettle();

    expect(host.executeCount, 0);
    expect(find.byType(OperationPlanDialog), findsNothing);
  });

  testWidgets('operation plan presenter confirms once', (tester) async {
    final host = _FakePlanHost([_operation()]);
    await tester.pumpWidget(_DialogLauncher(host: host));

    await tester.tap(find.text('Open plan'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('确认并逐步执行'));
    await tester.pumpAndSettle();

    expect(host.executeCount, 1);
    expect(find.text('完成'), findsOneWidget);
  });

  testWidgets('operation plan presenter shows drift details', (tester) async {
    final operation = _operation();
    final host = _FakePlanHost(
      [operation],
      nextResult: OperationPlanResult(
        isSuccess: false,
        message: RuntimeMessages.messageFor('planStateChanged'),
        completed: 0,
        total: 1,
        remaining: [operation],
        validation: const OperationValidationResult.failure([
          OperationDrift(
            kind: OperationDriftKind.branch,
            label: 'branch',
            expected: 'main',
            actual: 'feature',
          ),
        ]),
      ),
    );
    await tester.pumpWidget(_DialogLauncher(host: host));

    await tester.tap(find.text('Open plan'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('确认并逐步执行'));
    await tester.pumpAndSettle();

    expect(find.text('状态变化详情'), findsOneWidget);
    expect(find.textContaining('main -> feature'), findsOneWidget);
  });

  testWidgets('remote-write preview lists every destination', (tester) async {
    final host = _FakePlanHost([
      _remoteOperation([
        RemoteWriteTarget(
          remoteName: 'github',
          destination: 'https://github.com/example/repo.git',
          refName: 'main',
          operation: 'push-all-remotes',
        ),
        RemoteWriteTarget(
          remoteName: 'gitee',
          destination: 'git@gitee.com:example/repo.git',
          refName: 'release',
          operation: 'push-all-remotes',
          force: true,
          replacesHistory: true,
        ),
      ]),
    ]);
    await tester.pumpWidget(_DialogLauncher(host: host));

    await tester.tap(find.text('Open plan'));
    await tester.pumpAndSettle();

    expect(
      find.byKey(const ValueKey('remote-write-target:push-all:github:main')),
      findsOneWidget,
    );
    expect(
      find.byKey(const ValueKey('remote-write-target:push-all:gitee:release')),
      findsOneWidget,
    );
    expect(
      find.textContaining('https://github.com/example/repo.git'),
      findsOneWidget,
    );
    expect(
      find.textContaining('git@gitee.com:example/repo.git'),
      findsOneWidget,
    );
    expect(find.textContaining('替换历史'), findsOneWidget);
  });

  testWidgets('remote-write plan without targets cannot execute', (
    tester,
  ) async {
    final host = _FakePlanHost([_remoteOperation(const [])]);
    await tester.pumpWidget(_DialogLauncher(host: host));

    await tester.tap(find.text('Open plan'));
    await tester.pumpAndSettle();

    final executeButton = tester.widget<FilledButton>(
      find.byKey(const Key('operation-plan-execute')),
    );
    expect(executeButton.onPressed, isNull);
    expect(find.textContaining('远端写入目标缺失或无效'), findsOneWidget);
  });

  testWidgets('danger acknowledgements are unchecked and independent', (
    tester,
  ) async {
    final semantics = tester.ensureSemantics();
    final host = _FakeRevisionedPlanHost([
      _dangerousOperation('delete-a', 'file-delete:delete-a'),
      _dangerousOperation('delete-b', 'file-delete:delete-b'),
    ]);
    await tester.pumpWidget(_DialogLauncher(host: host));

    await tester.tap(find.text('Open plan'));
    await tester.pumpAndSettle();

    expect(
      find.bySemanticsIdentifier(
        AccessibleIdentities.operationPlanAction('execute'),
      ),
      findsOneWidget,
    );
    expect(
      find.bySemanticsIdentifier(
        AccessibleIdentities.dialogAction('operation-plan', 'clear'),
      ),
      findsOneWidget,
    );
    expect(
      find.bySemanticsIdentifier(
        AccessibleIdentities.operationPlanAction('remove:delete-a'),
      ),
      findsOneWidget,
    );
    final hazardSemantics = tester.getSemantics(
      find.bySemanticsIdentifier(
        AccessibleIdentities.operationPlanAction('hazard:file-delete:delete-a'),
      ),
    );
    expect(
      hazardSemantics.getSemanticsData().flagsCollection.isChecked,
      ui.CheckedState.isFalse,
    );

    CheckboxListTile tile(String hazardId) => tester.widget<CheckboxListTile>(
      find.byKey(ValueKey('hazard:$hazardId')),
    );
    expect(tile('file-delete:delete-a').value, isFalse);
    expect(tile('file-delete:delete-b').value, isFalse);

    final firstHazard = find.byKey(
      const ValueKey('hazard:file-delete:delete-a'),
    );
    await tester.ensureVisible(firstHazard);
    await tester.pumpAndSettle();
    await tester.tap(firstHazard);
    await tester.pump();
    expect(tile('file-delete:delete-a').value, isTrue);
    expect(tile('file-delete:delete-b').value, isFalse);

    await tester.tap(find.byKey(const Key('operation-plan-execute')));
    await tester.pumpAndSettle();
    expect(host.executeCount, 0);

    final secondHazard = find.byKey(
      const ValueKey('hazard:file-delete:delete-b'),
    );
    await tester.ensureVisible(secondHazard);
    await tester.pumpAndSettle();
    await tester.tap(secondHazard);
    await tester.pump();
    await tester.tap(find.byKey(const Key('operation-plan-execute')));
    await tester.pumpAndSettle();
    expect(host.executeCount, 1);
    expect(host.acknowledgedHazardIds, {
      'file-delete:delete-a',
      'file-delete:delete-b',
    });
    semantics.dispose();
  });

  testWidgets('closing before execution records a rejected approval', (
    tester,
  ) async {
    final host = _FakeRevisionedPlanHost([
      _remoteOperation([
        RemoteWriteTarget(
          remoteName: 'origin',
          destination: 'https://github.com/example/repo.git',
          refName: 'main',
          operation: 'push-all-remotes',
        ),
      ]),
    ]);
    await tester.pumpWidget(_DialogLauncher(host: host));

    await tester.tap(find.text('Open plan'));
    await tester.pumpAndSettle();
    final revision = host.pendingPlanRevision;
    await tester.tap(find.text('关闭'));
    await tester.pumpAndSettle();

    expect(host.executeCount, 0);
    expect(host.rejectedRevision, revision);
    expect(host.rejectionReason, 'dialog-closed-before-execution');
  });

  testWidgets('plan revision changes clear old danger acknowledgements', (
    tester,
  ) async {
    final host = _FakeRevisionedPlanHost([
      _dangerousOperation(
        'delete-a',
        'file-delete:delete-a',
        strongConfirmationText: 'REVIEW A',
      ),
      _dangerousOperation('delete-b', 'file-delete:delete-b'),
    ]);
    await tester.pumpWidget(_DialogLauncher(host: host));

    await tester.tap(find.text('Open plan'));
    await tester.pumpAndSettle();
    final initialHazard = find.byKey(
      const ValueKey('hazard:file-delete:delete-a'),
    );
    await tester.ensureVisible(initialHazard);
    await tester.pumpAndSettle();
    await tester.tap(initialHazard);
    await tester.enterText(find.byType(TextField), 'REVIEW A');
    await tester.pump();

    host.advanceRevision();
    await tester.tap(find.byKey(const Key('operation-plan-execute')));
    await tester.pumpAndSettle();

    expect(host.executeCount, 0);
    final firstTile = tester.widget<CheckboxListTile>(
      find.byKey(const ValueKey('hazard:file-delete:delete-a')),
    );
    expect(firstTile.value, isFalse);
    expect(
      tester.widget<TextField>(find.byType(TextField)).controller!.text,
      '',
    );

    await tester.ensureVisible(initialHazard);
    await tester.pumpAndSettle();
    await tester.tap(initialHazard);
    final secondHazard = find.byKey(
      const ValueKey('hazard:file-delete:delete-b'),
    );
    await tester.ensureVisible(secondHazard);
    await tester.pumpAndSettle();
    await tester.tap(secondHazard);
    await tester.enterText(find.byType(TextField), 'REVIEW A');
    await tester.tap(find.byKey(const Key('operation-plan-execute')));
    await tester.pumpAndSettle();

    expect(host.executeCount, 1);
    expect(host.strongConfirmationText, 'REVIEW A');
  });

  testWidgets('removing any step clears every danger acknowledgement', (
    tester,
  ) async {
    final host = _FakeRevisionedPlanHost([
      _dangerousOperation('delete-a', 'file-delete:delete-a'),
      _dangerousOperation('delete-b', 'file-delete:delete-b'),
    ]);
    await tester.pumpWidget(_DialogLauncher(host: host));

    await tester.tap(find.text('Open plan'));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const ValueKey('hazard:file-delete:delete-a')));
    await tester.pump();
    expect(
      tester
          .widget<CheckboxListTile>(
            find.byKey(const ValueKey('hazard:file-delete:delete-a')),
          )
          .value,
      isTrue,
    );

    await tester.tap(
      find.byKey(const ValueKey('operation-plan-remove:delete-b')),
    );
    await tester.pumpAndSettle();

    expect(
      tester
          .widget<CheckboxListTile>(
            find.byKey(const ValueKey('hazard:file-delete:delete-a')),
          )
          .value,
      isFalse,
    );
  });

  testWidgets('danger validation rejection is announced as a live region', (
    tester,
  ) async {
    final semantics = tester.ensureSemantics();
    final host = _FakeRevisionedPlanHost([
      _dangerousOperation('delete-a', 'file-delete:delete-a'),
    ]);
    await tester.pumpWidget(_DialogLauncher(host: host));

    await tester.tap(find.text('Open plan'));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('operation-plan-execute')));
    await tester.pumpAndSettle();

    expect(host.executeCount, 0);
    final validation = tester
        .getSemantics(find.byKey(operationPlanValidationLiveRegionKey))
        .getSemanticsData();
    expect(validation.flagsCollection.isLiveRegion, isTrue);
    expect(validation.label, isNotEmpty);
    semantics.dispose();
  });

  testWidgets('progress and final result are announced as live regions', (
    tester,
  ) async {
    final semantics = tester.ensureSemantics();
    final host = _BlockingPlanHost([_operation()]);
    await tester.pumpWidget(_DialogLauncher(host: host));

    await tester.tap(find.text('Open plan'));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('operation-plan-execute')));
    await tester.pump();

    final progress = tester
        .getSemantics(find.byKey(operationPlanProgressLiveRegionKey))
        .getSemanticsData();
    expect(progress.flagsCollection.isLiveRegion, isTrue);
    expect(progress.label, isNotEmpty);

    host.completeSuccessfully();
    await tester.pumpAndSettle();
    final result = tester
        .getSemantics(find.byKey(operationPlanResultLiveRegionKey))
        .getSemanticsData();
    expect(result.flagsCollection.isLiveRegion, isTrue);
    expect(result.label, isNotEmpty);
    semantics.dispose();
  });
}

class _DialogLauncher extends StatelessWidget {
  const _DialogLauncher({required this.host});

  final OperationPlanHost host;

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      home: Scaffold(
        body: Builder(
          builder: (context) => Center(
            child: FilledButton(
              onPressed: () => showDialog<void>(
                context: context,
                builder: (context) => OperationPlanDialog(planHost: host),
              ),
              child: const Text('Open plan'),
            ),
          ),
        ),
      ),
    );
  }
}

class _FakePlanHost implements OperationPlanHost {
  _FakePlanHost(List<PlannedRepositoryOperation> operations, {this.nextResult})
    : pendingOperations = operations;

  @override
  List<PlannedRepositoryOperation> pendingOperations;

  final OperationPlanResult? nextResult;
  int executeCount = 0;

  @override
  bool get canExecutePlan => pendingOperations.isNotEmpty && !isBusy;

  @override
  bool get isBusy => false;

  @override
  OperationOutcome clearPendingOperations() {
    final count = pendingOperations.length;
    pendingOperations = const [];
    return OperationOutcome.success(fixtureMessage('Cleared $count'));
  }

  @override
  Future<OperationPlanResult> executePendingOperations({
    required bool confirmedDangerous,
    String? strongConfirmationText,
    void Function(OperationPlanProgress progress)? onProgress,
  }) async {
    executeCount += 1;
    final result = nextResult;
    if (result != null) {
      pendingOperations = result.remaining;
      return result;
    }
    final total = pendingOperations.length;
    pendingOperations = const [];
    return OperationPlanResult(
      isSuccess: true,
      message: fixtureMessage('Executed $total'),
      completed: total,
      total: total,
      remaining: const [],
    );
  }

  @override
  OperationOutcome removePendingOperation(String id) {
    pendingOperations = pendingOperations
        .where((operation) => operation.id != id)
        .toList(growable: false);
    return OperationOutcome.success(fixtureMessage('Removed'));
  }

  @override
  Future<void> recoverFromSafetyRejection() async {
    pendingOperations = const [];
  }
}

class _BlockingPlanHost extends _FakePlanHost {
  _BlockingPlanHost(super.operations);

  final Completer<OperationPlanResult> _completion =
      Completer<OperationPlanResult>();

  @override
  Future<OperationPlanResult> executePendingOperations({
    required bool confirmedDangerous,
    String? strongConfirmationText,
    void Function(OperationPlanProgress progress)? onProgress,
  }) {
    executeCount += 1;
    onProgress?.call(
      OperationPlanProgress(
        step: 1,
        total: pendingOperations.length,
        title: pendingOperations.first.title,
      ),
    );
    return _completion.future;
  }

  void completeSuccessfully() {
    final total = pendingOperations.length;
    pendingOperations = const [];
    _completion.complete(
      OperationPlanResult(
        isSuccess: true,
        message: fixtureMessage('Executed $total'),
        completed: total,
        total: total,
        remaining: const [],
      ),
    );
  }
}

class _FakeRevisionedPlanHost extends _FakePlanHost
    implements RevisionedOperationPlanHost {
  _FakeRevisionedPlanHost(super.operations);

  String? acknowledgedHazardIdsRecord;
  Set<String>? acknowledgedHazardIds;
  String? strongConfirmationText;
  String? rejectedRevision;
  String? rejectionReason;
  int _revision = 0;

  @override
  String get pendingPlanRevision => 'plan-revision-$_revision';

  @override
  Future<OperationPlanResult> executeApprovedOperations({
    required bool confirmedDangerous,
    required String approvedPlanRevision,
    required Set<String> acknowledgedHazardIds,
    String? strongConfirmationText,
    void Function(OperationPlanProgress progress)? onProgress,
  }) {
    _revision += 1;
    this.acknowledgedHazardIds = acknowledgedHazardIds;
    this.strongConfirmationText = strongConfirmationText;
    acknowledgedHazardIdsRecord = acknowledgedHazardIds.join(',');
    return executePendingOperations(
      confirmedDangerous: confirmedDangerous,
      strongConfirmationText: strongConfirmationText,
      onProgress: onProgress,
    );
  }

  void advanceRevision() {
    _revision += 1;
  }

  @override
  OperationOutcome clearPendingOperations() {
    final outcome = super.clearPendingOperations();
    if (outcome.isSuccess) _revision += 1;
    return outcome;
  }

  @override
  OperationOutcome removePendingOperation(String id) {
    final outcome = super.removePendingOperation(id);
    if (outcome.isSuccess) _revision += 1;
    return outcome;
  }

  @override
  void recordPlanConsentRejected({
    required String approvedPlanRevision,
    required String reason,
  }) {
    rejectedRevision = approvedPlanRevision;
    rejectionReason = reason;
    _revision += 1;
  }
}

PlannedRepositoryOperation _operation() {
  return PlannedRepositoryOperation(
    id: 'demo',
    kind: PlannedOperationKind.stageAll,
    title: RuntimeMessages.messageFor('planTitleStageAll'),
    description: RuntimeMessages.messageFor('planDescriptionStageAll'),
    run: () async => OperationOutcome.success(fixtureMessage('Done')),
  );
}

PlannedRepositoryOperation _remoteOperation(List<RemoteWriteTarget> targets) {
  return PlannedRepositoryOperation(
    id: 'push-all',
    kind: PlannedOperationKind.pushAllRemotes,
    title: RuntimeMessages.messageFor(
      'planTitlePushAllRemotes',
      parameters: {'count': targets.length},
    ),
    description: RuntimeMessages.messageFor(
      'planDescriptionPushAllRemotes',
      parameters: {
        'remotes': targets.map((target) => target.remoteName).join(' | '),
      },
    ),
    remoteWriteTargets: targets,
    run: () async => OperationOutcome.success(fixtureMessage('Done')),
  );
}

PlannedRepositoryOperation _dangerousOperation(
  String id,
  String hazardId, {
  String? strongConfirmationText,
}) {
  return PlannedRepositoryOperation(
    id: id,
    kind: PlannedOperationKind.delete,
    title: RuntimeMessages.messageFor(
      'planTitleDelete',
      parameters: {'count': 1},
    ),
    description: RuntimeMessages.messageFor(
      'planDescriptionDelete',
      parameters: {'count': 1, 'paths': id},
    ),
    isDangerous: true,
    hazardId: hazardId,
    strongConfirmationText: strongConfirmationText,
    run: () async => OperationOutcome.success(fixtureMessage('Done')),
  );
}
