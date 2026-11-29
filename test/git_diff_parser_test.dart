import 'package:flutter_test/flutter_test.dart';
import 'package:git_gui_expand/core/models/git_review.dart';
import 'package:git_gui_expand/core/utils/git_diff_parser.dart';

void main() {
  const parser = GitDiffParser();

  test('parses a modified file with line numbers', () {
    final document = parser.parse(
      '''
diff --git a/example.txt b/example.txt
index 1111111..2222222 100644
--- a/example.txt
+++ b/example.txt
@@ -2,3 +2,4 @@ heading
 keep
-old
+new
+extra
 tail
''',
      path: 'example.txt',
      scope: GitReviewScope.unstaged,
    );

    expect(document.availability, GitDiffAvailability.available);
    expect(document.changeKind, GitChangeKind.modified);
    expect(document.oldPath, 'example.txt');
    expect(document.newPath, 'example.txt');
    expect(document.hunks, hasLength(1));
    final lines = document.hunks.single.lines;
    expect(lines[0].kind, GitDiffLineKind.context);
    expect((lines[0].oldLineNumber, lines[0].newLineNumber), (2, 2));
    expect(lines[1].kind, GitDiffLineKind.deleted);
    expect((lines[1].oldLineNumber, lines[1].newLineNumber), (3, null));
    expect(lines[2].kind, GitDiffLineKind.added);
    expect((lines[2].oldLineNumber, lines[2].newLineNumber), (null, 3));
    expect((lines[3].oldLineNumber, lines[3].newLineNumber), (null, 4));
    expect((lines[4].oldLineNumber, lines[4].newLineNumber), (4, 5));
    expect(document.additions, 2);
    expect(document.deletions, 1);
  });

  test('parses multiple hunks in source order', () {
    final document = parser.parse(
      '''
--- a/file.txt
+++ b/file.txt
@@ -1 +1 @@
-first
+FIRST
@@ -10 +10 @@
-last
+LAST
''',
      path: 'file.txt',
      scope: GitReviewScope.staged,
    );

    expect(document.hunks, hasLength(2));
    expect(document.hunks.first.oldStart, 1);
    expect(document.hunks.last.oldStart, 10);
  });

  test('recognizes new, deleted, renamed, and copied files', () {
    final added = parser.parse(
      '''
diff --git a/new.txt b/new.txt
new file mode 100644
--- /dev/null
+++ b/new.txt
@@ -0,0 +1 @@
+content
''',
      path: 'new.txt',
      scope: GitReviewScope.unstaged,
    );
    final deleted = parser.parse(
      '''
diff --git a/old.txt b/old.txt
deleted file mode 100644
--- a/old.txt
+++ /dev/null
@@ -1 +0,0 @@
-content
''',
      path: 'old.txt',
      scope: GitReviewScope.staged,
    );
    final renamed = parser.parse(
      '''
diff --git a/old.txt b/new.txt
similarity index 90%
rename from old.txt
rename to new.txt
''',
      path: 'new.txt',
      originalPath: 'old.txt',
      scope: GitReviewScope.combined,
    );
    final copied = parser.parse(
      '''
diff --git a/source.txt b/copy.txt
copy from source.txt
copy to copy.txt
''',
      path: 'copy.txt',
      scope: GitReviewScope.combined,
    );

    expect(added.changeKind, GitChangeKind.added);
    expect(added.oldPath, isNull);
    expect(added.newPath, 'new.txt');
    expect(deleted.changeKind, GitChangeKind.deleted);
    expect(deleted.oldPath, 'old.txt');
    expect(deleted.newPath, isNull);
    expect(renamed.changeKind, GitChangeKind.renamed);
    expect(renamed.oldPath, 'old.txt');
    expect(renamed.newPath, 'new.txt');
    expect(renamed.originalPath, 'old.txt');
    expect(copied.changeKind, GitChangeKind.copied);
  });

  test('recognizes binary changes without parsing binary bytes', () {
    final document = parser.parse(
      'Binary files a/image.png and b/image.png differ\n',
      path: 'image.png',
      scope: GitReviewScope.unstaged,
    );

    expect(document.availability, GitDiffAvailability.binary);
    expect(document.hunks, isEmpty);
  });

  test('parses metadata and quoted paths', () {
    final document = parser.parse(
      '''
--- "a/\\346\\226\\207\\344\\273\\266.txt"
+++ "b/\\346\\226\\207\\344\\273\\266.txt"
@@ -1 +1 @@
-old
\\ No newline at end of file
+new
\\ No newline at end of file
''',
      path: '文件.txt',
      scope: GitReviewScope.unstaged,
    );

    expect(document.oldPath, '文件.txt');
    expect(document.newPath, '文件.txt');
    expect(
      document.hunks.single.lines.where(
        (line) => line.kind == GitDiffLineKind.metadata,
      ),
      hasLength(2),
    );
  });

  test('rejects malformed hunk content', () {
    expect(
      () => parser.parse(
        '''
--- a/file.txt
+++ b/file.txt
@@ -1 +1 @@
?invalid
''',
        path: 'file.txt',
        scope: GitReviewScope.unstaged,
      ),
      throwsFormatException,
    );
  });

  test('reports oversized text before returning parsed hunks', () {
    final output = StringBuffer('--- a/file.txt\n+++ b/file.txt\n');
    for (var index = 0; index <= gitReviewMaxLogicalLines; index++) {
      output.writeln(index == 0 ? '@@ -1 +1 @@' : '+line');
    }
    final document = parser.parse(
      output.toString(),
      path: 'file.txt',
      scope: GitReviewScope.unstaged,
    );

    expect(document.availability, GitDiffAvailability.tooLarge);
    expect(document.hunks, isEmpty);
  });
}
