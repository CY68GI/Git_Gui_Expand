import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:git_gui_expand/core/models/git_review.dart';
import 'package:git_gui_expand/core/theme/app_theme.dart';
import 'package:git_gui_expand/features/review/git_change_badge.dart';
import 'package:git_gui_expand/features/review/git_diff_pane.dart';
import 'package:git_gui_expand/features/review/git_review_controller.dart';
import 'package:git_gui_expand/features/review/git_review_panel.dart';
import 'package:git_gui_expand/features/review/git_state_chain.dart';

const _file = GitReviewFile(
  path: 'lib/features/a-very-long-folder-name/an-even-longer-file-name-for-layout.dart',
  indexCode: ' ',
  worktreeCode: 'M',
);

void main() {
  const path =
      'lib/features/a-very-long-folder-name/an-even-longer-file-name-for-layout.dart';
  const wideLine =
      'const value = "This is a deliberately very long diff line used to verify horizontal scrolling without clipping or overflowing the review layout.";';
  const document = GitDiffDocument(
    path: path,
    scope: GitReviewScope.unstaged,
    changeKind: GitChangeKind.modified,
    availability: GitDiffAvailability.available,
    additions: 1,
    deletions: 1,
    hunks: [
      GitDiffHunk(
        header: '@@ -1,2 +1,2 @@',
        oldStart: 1,
        oldCount: 2,
        newStart: 1,
        newCount: 2,
        lines: [
          GitDiffLine(
            kind: GitDiffLineKind.context,
            text: 'context',
            oldLineNumber: 1,
            newLineNumber: 1,
          ),
          GitDiffLine(
            kind: GitDiffLineKind.deleted,
            text: 'old value',
            oldLineNumber: 2,
          ),
          GitDiffLine(
            kind: GitDiffLineKind.added,
            text: wideLine,
            newLineNumber: 2,
          ),
        ],
      ),
    ],
  );

  for (final scale in const [0.9, 1.0, 1.1]) {
    for (final themeMode in [ThemeMode.light, ThemeMode.dark]) {
      testWidgets(
        'review remains readable at ${(scale * 100).round()} percent in $themeMode',
        (tester) async {
          final controller = await _controller(document);
          addTearDown(controller.dispose);
          await _setViewport(tester, const Size(1400, 820));
          await tester.pumpWidget(
            _app(controller, themeMode: themeMode, textScale: scale),
          );
          await tester.pumpAndSettle();

          expect(find.text(path), findsWidgets);
          expect(tester.takeException(), isNull);
        },
      );
    }
  }

  testWidgets('review uses stacked layout in a constrained window', (
    tester,
  ) async {
    final controller = await _controller(document);
    addTearDown(controller.dispose);
    await _setViewport(tester, const Size(700, 560));
    await tester.pumpWidget(
      _app(controller, themeMode: ThemeMode.dark, textScale: 1.1),
    );
    await tester.pumpAndSettle();

    expect(find.text('Working'), findsOneWidget);
    expect(find.byKey(const Key('git-diff-horizontal-scroll')), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('empty review state remains accessible at minimum size', (
    tester,
  ) async {
    final controller = GitReviewController(
      loadFiles: (_) async => const [],
      loadDiff: (_, _) async => document,
    );
    addTearDown(controller.dispose);
    await _setViewport(tester, const Size(700, 520));
    await tester.pumpWidget(
      _app(controller, themeMode: ThemeMode.light, textScale: 0.9),
    );
    await tester.pumpAndSettle();

    expect(find.text('No changes'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });
}

Future<GitReviewController> _controller(GitDiffDocument reviewDocument) async {
  final controller = GitReviewController(
    loadFiles: (_) async => const [_file],
    loadDiff: (_, _) async => reviewDocument,
  );
  await controller.refresh();
  return controller;
}

Future<void> _setViewport(WidgetTester tester, Size size) async {
  tester.view.physicalSize = size;
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.resetPhysicalSize);
  addTearDown(tester.view.resetDevicePixelRatio);
}

Widget _app(
  GitReviewController controller, {
  required ThemeMode themeMode,
  required double textScale,
}) {
  return MaterialApp(
    debugShowCheckedModeBanner: false,
    theme: AppTheme.light(fontFamily: 'Noto Sans SC'),
    darkTheme: AppTheme.dark(fontFamily: 'Noto Sans SC'),
    themeMode: themeMode,
    builder: (context, child) {
      final media = MediaQuery.of(context);
      return MediaQuery(
        data: media.copyWith(textScaler: TextScaler.linear(textScale)),
        child: child ?? const SizedBox.shrink(),
      );
    },
    home: Scaffold(
      body: Padding(
        padding: const EdgeInsets.all(12),
        child: GitReviewPanel(
          controller: controller,
          stateChainData: const GitStateChainData(
            workingTreeCount: 1,
            indexCount: 1,
            branchName: 'feature/a-very-long-branch-name-for-layout-validation',
            upstreamRef:
                'origin/feature/a-very-long-branch-name-for-layout-validation',
            ahead: 123,
            behind: 45,
            hasUpstream: true,
            isDetached: false,
            isUnborn: false,
          ),
          labels: _labels,
          autoLoad: false,
          onClose: () {},
          diffBuilder: (context, controller) =>
              GitDiffPane(controller: controller, labels: _diffLabels),
        ),
      ),
    ),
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

const _diffLabels = GitDiffPaneLabels(
  noSelectedFile: 'Select a changed file',
  loading: 'Loading',
  loadFailed: 'Unable to load diff',
  retry: 'Retry',
  technicalDetails: 'Technical details',
  binaryFile: 'Binary change',
  tooLarge: 'Large change',
  headMissing: 'No commit exists',
  unavailable: 'Diff unavailable',
  noTextChanges: 'No textual changes',
  previousPath: 'Previous path',
  lineUnit: 'lines',
  addedLine: 'Added line',
  deletedLine: 'Deleted line',
  contextLine: 'Context line',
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
