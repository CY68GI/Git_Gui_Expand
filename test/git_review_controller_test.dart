import 'dart:async';

import 'package:flutter_test/flutter_test.dart';
import 'package:git_gui_expand/core/models/git_review.dart';
import 'package:git_gui_expand/features/review/git_review_controller.dart';

void main() {
  const first = GitReviewFile(
    path: 'first.txt',
    indexCode: ' ',
    worktreeCode: 'M',
  );
  const second = GitReviewFile(
    path: 'second.txt',
    indexCode: ' ',
    worktreeCode: 'M',
  );

  test(
    'newer file-list request wins when older request finishes later',
    () async {
      final pending = <Completer<List<GitReviewFile>>>[];
      final controller = GitReviewController(
        loadFiles: (_) {
          final completer = Completer<List<GitReviewFile>>();
          pending.add(completer);
          return completer.future;
        },
        loadDiff: (file, scope) async => _document(file.path, scope),
      );
      addTearDown(controller.dispose);

      final firstRequest = controller.refresh();
      final secondRequest = controller.refresh();
      expect(pending, hasLength(2));

      pending[1].complete([second]);
      await secondRequest;
      expect(controller.files, [second]);
      expect(controller.selectedPath, 'second.txt');
      expect(controller.document?.path, 'second.txt');

      pending[0].complete([first]);
      await firstRequest;
      expect(controller.files, [second]);
      expect(controller.selectedPath, 'second.txt');
    },
  );

  test(
    'scope changes reload files and clear stale diff before completion',
    () async {
      final scopeCompleter = Completer<List<GitReviewFile>>();
      GitReviewScope? requestedScope;
      final controller = GitReviewController(
        loadFiles: (scope) {
          requestedScope = scope;
          return scopeCompleter.future;
        },
        loadDiff: (file, scope) async => _document(file.path, scope),
      );
      addTearDown(controller.dispose);

      final request = controller.setScope(GitReviewScope.staged);
      expect(requestedScope, GitReviewScope.staged);
      expect(controller.isLoadingFiles, isTrue);
      expect(controller.document, isNull);

      scopeCompleter.complete(const []);
      await request;
      expect(controller.files, isEmpty);
      expect(controller.selectedPath, isNull);
      expect(controller.document, isNull);
      expect(controller.isLoading, isFalse);
    },
  );

  test('selecting a file loads its diff and rejects unknown paths', () async {
    final controller = GitReviewController(
      loadFiles: (_) async => const [first],
      loadDiff: (file, scope) async => _document(file.path, scope),
    );
    addTearDown(controller.dispose);

    await controller.refresh();
    expect(controller.document?.path, 'first.txt');

    await expectLater(controller.selectFile('missing.txt'), throwsStateError);
    expect(controller.selectedPath, 'first.txt');
  });

  test('file-list failures are exposed without stale content', () async {
    final controller = GitReviewController(
      loadFiles: (_) async => throw StateError('status failed'),
      loadDiff: (file, scope) async => _document(file.path, scope),
    );
    addTearDown(controller.dispose);

    await controller.refresh();

    expect(controller.files, isEmpty);
    expect(controller.document, isNull);
    expect(controller.filesError, isA<StateError>());
    expect(controller.isLoading, isFalse);
  });
}

GitDiffDocument _document(String path, GitReviewScope scope) {
  return GitDiffDocument(
    path: path,
    scope: scope,
    changeKind: GitChangeKind.modified,
    availability: GitDiffAvailability.available,
  );
}
