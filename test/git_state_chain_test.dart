import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:git_gui_expand/core/accessibility/accessible_identities.dart';
import 'package:git_gui_expand/core/models/app_models.dart';
import 'package:git_gui_expand/core/models/git_review.dart';
import 'package:git_gui_expand/core/models/repository_sync.dart';
import 'package:git_gui_expand/features/review/git_state_chain.dart';

void main() {
  const labels = GitStateChainLabels(
    workingTree: 'Working Tree',
    index: 'Index',
    localBranch: 'Local Branch',
    remote: 'Remote',
    noBranch: 'No branch',
    noUpstream: 'No upstream',
    detached: 'Detached',
    unborn: 'No commits',
    selectScope: 'Select review scope',
  );

  test('computes staged and unstaged counts from status', () {
    final data = GitStateChainData.from(
      statuses: const [
        GitFileStatus(path: 'staged.txt', indexCode: 'M', worktreeCode: ' '),
        GitFileStatus(path: 'working.txt', indexCode: ' ', worktreeCode: 'M'),
        GitFileStatus(path: 'new.txt', indexCode: '?', worktreeCode: '?'),
      ],
      syncState: const BranchSyncState(
        kind: BranchSyncKind.tracked,
        branch: 'main',
        upstreamRef: 'origin/main',
        upstreamRemote: 'origin',
        upstreamBranch: 'main',
        ahead: 2,
        behind: 1,
        worktreeClean: false,
      ),
      branchName: 'main',
    );

    expect(data.indexCount, 1);
    expect(data.workingTreeCount, 2);
    expect(data.hasUpstream, isTrue);
    expect(data.upstreamRef, 'origin/main');
    expect((data.ahead, data.behind), (2, 1));
  });

  test('represents missing upstream, detached, and unborn states', () {
    final statuses = const <GitFileStatus>[];
    final noUpstream = GitStateChainData.from(
      statuses: statuses,
      syncState: const BranchSyncState.noUpstream(
        branch: 'feature',
        worktreeClean: true,
      ),
      branchName: 'feature',
    );
    final detached = GitStateChainData.from(
      statuses: statuses,
      syncState: const BranchSyncState.detached(worktreeClean: true),
      branchName: '',
    );
    final unborn = GitStateChainData.from(
      statuses: statuses,
      syncState: const BranchSyncState.unborn(worktreeClean: false),
      branchName: 'main',
    );

    expect(noUpstream.hasUpstream, isFalse);
    expect(detached.isDetached, isTrue);
    expect(unborn.isUnborn, isTrue);
  });

  testWidgets('renders state values and supports scope selection', (
    tester,
  ) async {
    final semantics = tester.ensureSemantics();
    tester.view.physicalSize = const Size(1400, 600);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    GitReviewScope? selected;
    final data = GitStateChainData.from(
      statuses: const [
        GitFileStatus(path: 'staged.txt', indexCode: 'M', worktreeCode: ' '),
        GitFileStatus(path: 'working.txt', indexCode: ' ', worktreeCode: 'M'),
      ],
      syncState: const BranchSyncState(
        kind: BranchSyncKind.tracked,
        branch: 'main',
        upstreamRef: 'origin/main',
        upstreamRemote: 'origin',
        upstreamBranch: 'main',
        ahead: 3,
        behind: 2,
        worktreeClean: false,
      ),
      branchName: 'main',
    );

    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: GitStateChain(
            data: data,
            labels: labels,
            activeScope: GitReviewScope.unstaged,
            onScopeSelected: (scope) => selected = scope,
          ),
        ),
      ),
    );

    expect(find.text('Working Tree'), findsOneWidget);
    expect(find.text('Index'), findsOneWidget);
    expect(find.text('Local Branch'), findsOneWidget);
    expect(find.text('origin/main'), findsOneWidget);
    expect(find.text('\u21913 \u21932'), findsOneWidget);

    final workingTreeId = AccessibleIdentities.reviewScope(
      GitReviewScope.unstaged.name,
    );
    final workingTreeNode = tester.getSemantics(
      find.bySemanticsIdentifier(workingTreeId),
    );
    expect(workingTreeNode.identifier, workingTreeId);
    expect(workingTreeNode.label, contains('Working Tree'));
    expect(
      workingTreeNode.getSemanticsData().flagsCollection.isSelected,
      ui.Tristate.isTrue,
    );

    await tester.tap(find.text('Working Tree'));
    expect(selected, GitReviewScope.unstaged);
    await tester.tap(find.text('Index'));
    expect(selected, GitReviewScope.staged);
    await tester.tap(find.text('Local Branch'));
    expect(selected, GitReviewScope.combined);
    semantics.dispose();
  });
}
