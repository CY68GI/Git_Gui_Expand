import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:git_gui_expand/core/models/git_review.dart';
import 'package:git_gui_expand/features/project/project_commands.dart';
import 'package:git_gui_expand/features/review/git_change_badge.dart';
import 'package:git_gui_expand/features/review/git_diff_pane.dart';
import 'package:git_gui_expand/features/review/git_review_controller.dart';

void main() {
  testWidgets('renders multi-hunk text diffs with selection and scrolling', (
    tester,
  ) async {
    final document = GitDiffDocument(
      path: _file.path,
      originalPath: _file.originalPath,
      scope: GitReviewScope.unstaged,
      changeKind: GitChangeKind.renamed,
      availability: GitDiffAvailability.available,
      additions: 2,
      deletions: 1,
      hunks: const [
        GitDiffHunk(
          header: '@@ -1,2 +1,3 @@',
          oldStart: 1,
          oldCount: 2,
          newStart: 1,
          newCount: 3,
          lines: [
            GitDiffLine(
              kind: GitDiffLineKind.context,
              text: 'same',
              oldLineNumber: 1,
              newLineNumber: 1,
            ),
            GitDiffLine(
              kind: GitDiffLineKind.deleted,
              text: 'old',
              oldLineNumber: 2,
            ),
            GitDiffLine(
              kind: GitDiffLineKind.added,
              text: 'new',
              newLineNumber: 2,
            ),
            GitDiffLine(
              kind: GitDiffLineKind.added,
              text: 'extra',
              newLineNumber: 3,
            ),
          ],
        ),
        GitDiffHunk(
          header: '@@ -20,1 +21,1 @@',
          oldStart: 20,
          oldCount: 1,
          newStart: 21,
          newCount: 1,
          lines: [
            GitDiffLine(
              kind: GitDiffLineKind.deleted,
              text: 'before',
              oldLineNumber: 20,
            ),
            GitDiffLine(
              kind: GitDiffLineKind.added,
              text: 'after',
              newLineNumber: 21,
            ),
          ],
        ),
      ],
    );
    final controller = await _controllerFor(document);
    addTearDown(controller.dispose);
    await _pumpPane(tester, controller);

    expect(find.text('lib/example.dart'), findsOneWidget);
    expect(find.text('Previous path: lib/old.dart'), findsOneWidget);
    expect(find.text('@@ -1,2 +1,3 @@'), findsOneWidget);
    expect(find.text('@@ -20,1 +21,1 @@'), findsOneWidget);
    expect(find.text('new'), findsOneWidget);
    expect(find.text('before'), findsOneWidget);
    expect(find.byType(SelectionArea), findsOneWidget);
    expect(find.byKey(const Key('git-diff-horizontal-scroll')), findsOneWidget);
  });

  testWidgets('renders binary, oversized, unavailable, and empty notices', (
    tester,
  ) async {
    final cases = <GitDiffDocument, String>{
      GitDiffDocument(
        path: _file.path,
        scope: GitReviewScope.unstaged,
        changeKind: GitChangeKind.modified,
        availability: GitDiffAvailability.binary,
      ): 'Binary change',
      GitDiffDocument(
        path: _file.path,
        scope: GitReviewScope.unstaged,
        changeKind: GitChangeKind.modified,
        availability: GitDiffAvailability.tooLarge,
        patchBytes: 2048,
        logicalLineCount: 6000,
      ): 'Large change',
      GitDiffDocument(
        path: _file.path,
        scope: GitReviewScope.combined,
        changeKind: GitChangeKind.modified,
        availability: GitDiffAvailability.headMissing,
      ): 'No commit exists',
      GitDiffDocument(
        path: _file.path,
        scope: GitReviewScope.unstaged,
        changeKind: GitChangeKind.modified,
        availability: GitDiffAvailability.available,
      ): 'No textual changes',
    };

    for (final entry in cases.entries) {
      final controller = await _controllerFor(entry.key);
      addTearDown(controller.dispose);
      await _pumpPane(tester, controller);
      expect(find.text(entry.value), findsOneWidget);
    }
  });

  testWidgets('renders diff loading and Git failure states', (tester) async {
    final errorController = GitReviewController(
      loadFiles: (_) async => const [_file],
      loadDiff: (_, _) async => throw StateError('diff failed'),
    );
    addTearDown(errorController.dispose);
    await _pumpPane(tester, errorController, autoLoad: true);
    await tester.pumpAndSettle();

    expect(find.text('Unable to load diff'), findsOneWidget);
    expect(find.text('Technical details'), findsOneWidget);
  });

  testWidgets('diff supports keyboard paging and home/end scrolling', (
    tester,
  ) async {
    final hunks = [
      GitDiffHunk(
        header: '@@ -1,100 +1,100 @@',
        oldStart: 1,
        oldCount: 100,
        newStart: 1,
        newCount: 100,
        lines: List.generate(
          100,
          (index) => GitDiffLine(
            kind: GitDiffLineKind.context,
            text: 'line $index',
            oldLineNumber: index + 1,
            newLineNumber: index + 1,
          ),
        ),
      ),
    ];
    final document = GitDiffDocument(
      path: _file.path,
      scope: GitReviewScope.unstaged,
      changeKind: GitChangeKind.modified,
      availability: GitDiffAvailability.available,
      hunks: hunks,
    );
    final controller = await _controllerFor(document);
    addTearDown(controller.dispose);
    await _pumpPane(tester, controller);
    await tester.tap(find.text('line 0'));
    await tester.pump();

    final listFinder = find.byKey(const Key('git-diff-lines'));
    final list = tester.widget<ListView>(listFinder);
    await tester.sendKeyEvent(LogicalKeyboardKey.pageDown);
    await tester.pump();
    expect(list.controller!.offset, greaterThan(0));

    await tester.sendKeyEvent(LogicalKeyboardKey.end);
    await tester.pump();
    expect(list.controller!.offset, list.controller!.position.maxScrollExtent);

    await tester.sendKeyEvent(LogicalKeyboardKey.home);
    await tester.pump();
    expect(list.controller!.offset, 0);
  });

  testWidgets('selectable diff text keeps project clipboard commands out', (
    tester,
  ) async {
    final document = GitDiffDocument(
      path: _file.path,
      scope: GitReviewScope.unstaged,
      changeKind: GitChangeKind.modified,
      availability: GitDiffAvailability.available,
      hunks: const [
        GitDiffHunk(
          header: '@@ -1,1 +1,1 @@',
          oldStart: 1,
          oldCount: 1,
          newStart: 1,
          newCount: 1,
          lines: [
            GitDiffLine(
              kind: GitDiffLineKind.context,
              text: 'copyable diff text',
              oldLineNumber: 1,
              newLineNumber: 1,
            ),
          ],
        ),
      ],
    );
    final controller = await _controllerFor(document);
    addTearDown(controller.dispose);
    final invoked = <ProjectCommandId>[];
    await _pumpPane(tester, controller, onCommandInvoked: invoked.add);

    await tester.tap(find.text('copyable diff text'));
    await tester.pump();
    expect(projectCommandTextInteractionOwnsFocus(), isTrue);

    await _sendControlShortcut(tester, LogicalKeyboardKey.keyC);
    await _sendControlShortcut(tester, LogicalKeyboardKey.keyA);
    await tester.sendKeyEvent(LogicalKeyboardKey.delete);
    await tester.pump();

    expect(invoked, isEmpty);
  });
}

Future<GitReviewController> _controllerFor(GitDiffDocument document) async {
  final controller = GitReviewController(
    loadFiles: (_) async => const [_file],
    loadDiff: (_, _) async => document,
  );
  await controller.refresh();
  return controller;
}

const _file = GitReviewFile(
  path: 'lib/example.dart',
  originalPath: 'lib/old.dart',
  indexCode: ' ',
  worktreeCode: 'M',
);

Future<void> _pumpPane(
  WidgetTester tester,
  GitReviewController controller, {
  bool autoLoad = false,
  ValueChanged<ProjectCommandId>? onCommandInvoked,
}) async {
  tester.view.physicalSize = const Size(1000, 640);
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.resetPhysicalSize);
  addTearDown(tester.view.resetDevicePixelRatio);
  if (autoLoad) {
    controller.refresh();
  }
  Widget pane = GitDiffPane(controller: controller, labels: _labels);
  if (onCommandInvoked != null) {
    pane = ProjectCommandShortcutScope(onInvoke: onCommandInvoked, child: pane);
  }
  await tester.pumpWidget(
    MaterialApp(
      home: Scaffold(body: SizedBox(width: 900, height: 560, child: pane)),
    ),
  );
  await tester.pump();
}

Future<void> _sendControlShortcut(
  WidgetTester tester,
  LogicalKeyboardKey key,
) async {
  await tester.sendKeyDownEvent(LogicalKeyboardKey.controlLeft);
  await tester.sendKeyEvent(key);
  await tester.sendKeyUpEvent(LogicalKeyboardKey.controlLeft);
}

const _labels = GitDiffPaneLabels(
  noSelectedFile: 'Select a changed file',
  loading: 'Loading diff',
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
