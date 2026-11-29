import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:git_gui_expand/core/models/git_review.dart';
import 'package:git_gui_expand/features/review/git_change_badge.dart';
import 'package:git_gui_expand/features/review/git_review_controller.dart';
import 'package:git_gui_expand/features/review/git_review_panel.dart';
import 'package:git_gui_expand/features/review/git_state_chain.dart';

void main() {
  const first = GitReviewFile(
    path: 'first.txt',
    indexCode: ' ',
    worktreeCode: 'M',
  );
  const stagedFile = GitReviewFile(
    path: 'staged.txt',
    indexCode: 'M',
    worktreeCode: ' ',
  );

  testWidgets('shows loading, empty, and error states', (tester) async {
    final loadingCompleter = Completer<List<GitReviewFile>>();
    final loadingController = GitReviewController(
      loadFiles: (_) => loadingCompleter.future,
      loadDiff: _document,
    );
    addTearDown(loadingController.dispose);
    await _pumpPanel(tester, loadingController);
    expect(find.byKey(const Key('git-review-loading-files')), findsOneWidget);

    loadingCompleter.complete(const []);
    await tester.pumpAndSettle();
    expect(find.text('No changes'), findsOneWidget);

    final errorController = GitReviewController(
      loadFiles: (_) async => throw StateError('status failed'),
      loadDiff: _document,
    );
    addTearDown(errorController.dispose);
    await _pumpPanel(tester, errorController);
    await tester.pumpAndSettle();
    expect(find.text('Unable to load changes'), findsOneWidget);
    expect(find.text('Technical details'), findsOneWidget);
  });

  testWidgets('renders files and replaces stale files when scope changes', (
    tester,
  ) async {
    final controller = GitReviewController(
      loadFiles: (scope) async {
        return scope == GitReviewScope.unstaged
            ? const [first]
            : const [stagedFile];
      },
      loadDiff: _document,
    );
    addTearDown(controller.dispose);
    await _pumpPanel(tester, controller);
    await tester.pumpAndSettle();

    expect(find.text('first.txt'), findsOneWidget);
    expect(find.text('diff:first.txt'), findsOneWidget);

    await tester.tap(find.text('Staged'));
    await tester.pumpAndSettle();

    expect(find.text('first.txt'), findsNothing);
    expect(find.text('staged.txt'), findsOneWidget);
    expect(find.text('diff:staged.txt'), findsOneWidget);
  });

  testWidgets('close action returns control through the callback', (
    tester,
  ) async {
    var closed = 0;
    final controller = GitReviewController(
      loadFiles: (_) async => const [],
      loadDiff: _document,
    );
    addTearDown(controller.dispose);
    await _pumpPanel(tester, controller, onClose: () => closed++);
    await tester.pumpAndSettle();

    await tester.tap(find.byKey(const Key('git-review-close')));
    expect(closed, 1);
  });

  testWidgets('keyboard changes scope, selects files, and closes', (
    tester,
  ) async {
    const second = GitReviewFile(
      path: 'second.txt',
      indexCode: ' ',
      worktreeCode: 'M',
    );
    var closed = 0;
    final controller = GitReviewController(
      loadFiles: (scope) async {
        return scope == GitReviewScope.unstaged
            ? const [first, second]
            : const [stagedFile];
      },
      loadDiff: _document,
    );
    addTearDown(controller.dispose);
    await _pumpPanel(tester, controller, onClose: () => closed++);
    await tester.pumpAndSettle();

    await tester.tap(find.text('first.txt'));
    await tester.sendKeyEvent(LogicalKeyboardKey.arrowDown);
    await tester.pumpAndSettle();
    expect(controller.selectedPath, 'second.txt');

    await tester.sendKeyEvent(LogicalKeyboardKey.arrowRight);
    await tester.pumpAndSettle();
    expect(controller.scope, GitReviewScope.staged);
    expect(controller.selectedPath, 'staged.txt');

    await tester.sendKeyEvent(LogicalKeyboardKey.escape);
    expect(closed, 1);
  });
}

Future<void> _pumpPanel(
  WidgetTester tester,
  GitReviewController controller, {
  VoidCallback? onClose,
}) async {
  tester.view.physicalSize = const Size(1100, 720);
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.resetPhysicalSize);
  addTearDown(tester.view.resetDevicePixelRatio);
  await tester.pumpWidget(
    MaterialApp(
      home: Scaffold(
        body: GitReviewPanel(
          key: ValueKey(controller),
          controller: controller,
          stateChainData: const GitStateChainData(
            workingTreeCount: 1,
            indexCount: 0,
            branchName: 'main',
            upstreamRef: 'origin/main',
            ahead: 0,
            behind: 0,
            hasUpstream: true,
            isDetached: false,
            isUnborn: false,
          ),
          labels: _labels,
          autoLoad: true,
          onClose: onClose ?? () {},
          diffBuilder: (context, controller) {
            return Center(child: Text('diff:${controller.selectedPath}'));
          },
        ),
      ),
    ),
  );
  await tester.pump();
}

Future<GitDiffDocument> _document(
  GitReviewFile file,
  GitReviewScope scope,
) async {
  return GitDiffDocument(
    path: file.path,
    scope: scope,
    changeKind: file.changeKind,
    availability: GitDiffAvailability.available,
  );
}

const _labels = GitReviewPanelLabels(
  title: 'Review changes',
  close: 'Close',
  refresh: 'Refresh',
  unstagedScope: 'Working',
  stagedScope: 'Staged',
  combinedScope: 'Combined',
  changedFiles: 'Changed files',
  noChanges: 'No changes',
  loading: 'Loading',
  loadFailed: 'Unable to load changes',
  retry: 'Retry',
  technicalDetails: 'Technical details',
  noChangedFileSelected: 'Select a changed file',
  stateChain: GitStateChainLabels(
    workingTree: 'Working Tree',
    index: 'Index',
    localBranch: 'Local Branch',
    remote: 'Remote',
    noBranch: 'No branch',
    noUpstream: 'No upstream',
    detached: 'Detached',
    unborn: 'No commits',
    selectScope: 'Select review scope',
  ),
  changeBadges: GitChangeBadgeLabels(
    added: 'Added',
    modified: 'Modified',
    deleted: 'Deleted',
    renamed: 'Renamed',
    copied: 'Copied',
    conflicted: 'Conflicted',
    untracked: 'Untracked',
    unknown: 'Unknown',
  ),
);
