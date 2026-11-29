import 'package:flutter_test/flutter_test.dart';
import 'package:git_gui_expand/core/models/git_review.dart';

void main() {
  test('review scopes declare HEAD requirements', () {
    expect(GitReviewScope.unstaged.requiresHead, isFalse);
    expect(GitReviewScope.staged.requiresHead, isTrue);
    expect(GitReviewScope.combined.requiresHead, isTrue);
  });

  test('review files map status codes to change kinds', () {
    final files = [
      _file('added', 'A ', ' '),
      _file('modified', ' ', 'M'),
      _file('deleted', 'D ', ' '),
      _file('renamed', 'R ', ' '),
      _file('copied', 'C ', ' '),
      _file('untracked', '?', '?'),
      _file('conflict', 'U', 'U'),
    ];

    expect(files.map((file) => file.changeKind), [
      GitChangeKind.added,
      GitChangeKind.modified,
      GitChangeKind.deleted,
      GitChangeKind.renamed,
      GitChangeKind.copied,
      GitChangeKind.untracked,
      GitChangeKind.conflicted,
    ]);
  });

  test('review files appear in the relevant comparison scopes', () {
    final unstaged = _file('working', ' ', 'M');
    final staged = _file('staged', 'M', ' ');
    final untracked = _file('untracked', '?', '?');

    expect(unstaged.appearsIn(GitReviewScope.unstaged), isTrue);
    expect(unstaged.appearsIn(GitReviewScope.staged), isFalse);
    expect(unstaged.appearsIn(GitReviewScope.combined), isTrue);
    expect(staged.appearsIn(GitReviewScope.unstaged), isFalse);
    expect(staged.appearsIn(GitReviewScope.staged), isTrue);
    expect(staged.appearsIn(GitReviewScope.combined), isTrue);
    expect(untracked.appearsIn(GitReviewScope.unstaged), isTrue);
    expect(untracked.appearsIn(GitReviewScope.staged), isFalse);
    expect(untracked.appearsIn(GitReviewScope.combined), isTrue);
  });

  test('diff line kinds expose visible prefixes', () {
    expect(
      const GitDiffLine(kind: GitDiffLineKind.added, text: 'new').prefix,
      '+',
    );
    expect(
      const GitDiffLine(kind: GitDiffLineKind.deleted, text: 'old').prefix,
      '-',
    );
    expect(
      const GitDiffLine(kind: GitDiffLineKind.context, text: 'same').prefix,
      ' ',
    );
    expect(
      const GitDiffLine(
        kind: GitDiffLineKind.metadata,
        text: r'\ No newline at end of file',
      ).prefix,
      r'\',
    );
  });

  test('review limits are positive and explicit unavailable states exist', () {
    expect(gitReviewMaxPatchBytes, greaterThan(0));
    expect(gitReviewMaxLogicalLines, greaterThan(0));
    expect(GitDiffAvailability.values, contains(GitDiffAvailability.binary));
    expect(GitDiffAvailability.values, contains(GitDiffAvailability.tooLarge));
    expect(
      GitDiffAvailability.values,
      contains(GitDiffAvailability.headMissing),
    );
    expect(
      GitDiffAvailability.values,
      contains(GitDiffAvailability.unavailable),
    );
  });
}

GitReviewFile _file(String path, String indexCode, String worktreeCode) {
  return GitReviewFile(
    path: path,
    indexCode: indexCode,
    worktreeCode: worktreeCode,
  );
}
