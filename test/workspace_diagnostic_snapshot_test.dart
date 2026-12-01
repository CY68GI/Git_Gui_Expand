import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:git_gui_expand/core/models/operation_plan.dart';
import 'package:git_gui_expand/core/models/workspace_diagnostic_snapshot.dart';

void main() {
  test('serializer is deterministic, versioned, and sorted', () {
    final selectedPaths = ['src/z.dart', 'src/a.dart'];
    final snapshot = _snapshot(selectedPaths: selectedPaths);
    final repeated = _snapshot(
      selectedPaths: selectedPaths.reversed.toList(growable: false),
    );

    final encoded = snapshot.serialize();
    expect(encoded, repeated.serialize());
    expect(encoded, isNot(contains('generatedAt')));

    final json = jsonDecode(encoded) as Map<String, dynamic>;
    expect(json['schemaVersion'], 1);
    expect(json['appVersion'], '9.8.7');
    expect(
      (json['commands'] as List<dynamic>).map(
        (item) => (item as Map<String, dynamic>)['commandId'],
      ),
      orderedEquals(['command:a', 'command:b']),
    );
    expect(
      ((json['explorer'] as Map<String, dynamic>)['left']
          as Map<String, dynamic>)['selectedPaths'],
      ['src/a.dart', 'src/z.dart'],
    );
    expect((json['repository'] as Map<String, dynamic>)['remotes'], [
      {'name': 'alpha', 'url': 'https://example.com/alpha.git'},
      {'name': 'zeta', 'url': 'https://example.com/zeta.git'},
    ]);
  });

  test('snapshot copies input collections and never exposes credentials', () {
    final selectedPaths = ['private.txt'];
    final snapshot = _snapshot(selectedPaths: selectedPaths);
    selectedPaths.add('later.txt');

    expect(snapshot.explorer.left.selectedPaths, ['private.txt']);
    expect(snapshot.commands, hasLength(2));
    expect(
      () => snapshot.commands.add(snapshot.commands.first),
      throwsA(isA<UnsupportedError>()),
    );

    final encoded = snapshot.serialize();
    expect(encoded, isNot(contains('user:secret')));
    expect(encoded, isNot(contains('secret-token')));
    expect(encoded, isNot(contains('token=abc')));
    final root = jsonDecode(encoded) as Map<String, dynamic>;
    expect(root.keys, isNot(contains('environment')));
    expect(root.keys, isNot(contains('clipboard')));
    expect(root.keys, isNot(contains('logs')));
    expect(root.keys, isNot(contains('gitOutput')));
  });

  test('remote diagnostics retain safe host and path components', () {
    expect(
      sanitizeDiagnosticRemoteUrl(
        'https://user:password@example.com/owner/repo.git?token=abc#fragment',
      ),
      'https://example.com/owner/repo.git',
    );
    expect(
      sanitizeDiagnosticRemoteUrl('git@github.com:owner/repo.git'),
      '***@github.com:owner/repo.git',
    );
    expect(
      sanitizeDiagnosticRemoteUrl('C:\\Projects\\sample-repository'),
      'C:\\Projects\\sample-repository',
    );
  });
}

WorkspaceDiagnosticSnapshot _snapshot({required List<String> selectedPaths}) {
  return WorkspaceDiagnosticSnapshot(
    appVersion: '9.8.7',
    repository: DiagnosticRepositoryContext(
      isOpen: true,
      displayName: 'sample-repository',
      localPath: 'C:\\Projects\\sample-repository',
      branch: 'main',
      hasUpstream: true,
      syncKind: 'tracked',
      syncRelation: 'ahead',
      ahead: 2,
      behind: 0,
      worktreeClean: false,
      changedFileCount: 3,
      remotes: [
        DiagnosticRemote(
          name: 'zeta',
          url: 'https://user:secret@example.com/zeta.git?token=abc',
        ),
        DiagnosticRemote(
          name: 'alpha',
          url: 'https://user:secret@example.com/alpha.git?token=abc',
        ),
      ],
    ),
    explorer: DiagnosticExplorerContext(
      activeSide: 'left',
      left: DiagnosticExplorerPanel(
        side: 'left',
        relativePath: 'src',
        entryCount: 2,
        selectedPaths: selectedPaths,
        isLoading: false,
        hasError: false,
      ),
      right: DiagnosticExplorerPanel(
        side: 'right',
        relativePath: '',
        entryCount: 0,
        selectedPaths: const [],
        isLoading: true,
        hasError: true,
      ),
    ),
    commands: [
      DiagnosticCommandAvailability(
        commandId: 'command:b',
        isAvailable: false,
        reasonCode: 'busy',
        reasonText: 'Authorization: secret-token',
      ),
      DiagnosticCommandAvailability(commandId: 'command:a', isAvailable: true),
    ],
    pendingOperations: [
      DiagnosticPendingOperation(
        id: 'operation-2',
        kind: PlannedOperationKind.pushCurrentBranch,
        title: 'Push https://user:secret@example.com/repo.git',
        description: 'Authorization: secret-token',
        isDangerous: false,
        hazardId: null,
        affectedPaths: const ['b.txt', 'a.txt'],
        remoteWriteTargets: [
          DiagnosticRemoteWriteTarget(
            remoteName: 'origin',
            destination:
                'https://user:secret@example.com/repo.git?token=abc#fragment',
            refName: 'refs/heads/main',
            operation: 'push',
            force: false,
            replacesHistory: false,
          ),
        ],
      ),
    ],
    state: const DiagnosticWorkspaceState(
      isInitializing: false,
      isBusy: false,
      isExecutingPlan: false,
      planCurrentStep: 0,
      planTotalSteps: 1,
      hasWorkspaceError: false,
      reviewVisible: true,
      reviewLoading: false,
      reviewHasError: true,
    ),
  );
}
