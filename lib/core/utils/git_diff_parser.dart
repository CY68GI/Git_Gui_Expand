import 'dart:convert';

import '../models/git_review.dart';

class GitDiffParser {
  const GitDiffParser();

  GitDiffDocument parse(
    String output, {
    required String path,
    required GitReviewScope scope,
    GitChangeKind fallbackKind = GitChangeKind.modified,
    String? originalPath,
  }) {
    final normalized = output.replaceAll('\r\n', '\n');
    final logicalLineCount = normalized.isEmpty
        ? 0
        : '\n'.allMatches(normalized).length +
              (normalized.endsWith('\n') ? 0 : 1);
    if (logicalLineCount > gitReviewMaxLogicalLines) {
      return GitDiffDocument(
        path: path,
        originalPath: originalPath,
        scope: scope,
        changeKind: fallbackKind,
        availability: GitDiffAvailability.tooLarge,
        patchBytes: normalized.length,
        logicalLineCount: logicalLineCount,
      );
    }

    final lines = normalized.split('\n');
    var changeKind = fallbackKind;
    String? oldPath;
    String? newPath;
    var binary = false;
    final hunks = <GitDiffHunk>[];
    _MutableHunk? currentHunk;

    void finishHunk() {
      final hunk = currentHunk;
      if (hunk == null) return;
      hunks.add(hunk.freeze());
      currentHunk = null;
    }

    for (final line in lines) {
      if (line.startsWith('new file mode ')) {
        changeKind = GitChangeKind.added;
      } else if (line.startsWith('deleted file mode ')) {
        changeKind = GitChangeKind.deleted;
      } else if (line.startsWith('rename from ')) {
        changeKind = GitChangeKind.renamed;
        oldPath = _decodePath(line.substring('rename from '.length));
      } else if (line.startsWith('rename to ')) {
        changeKind = GitChangeKind.renamed;
        newPath = _decodePath(line.substring('rename to '.length));
      } else if (line.startsWith('copy from ')) {
        changeKind = GitChangeKind.copied;
        oldPath = _decodePath(line.substring('copy from '.length));
      } else if (line.startsWith('copy to ')) {
        changeKind = GitChangeKind.copied;
        newPath = _decodePath(line.substring('copy to '.length));
      } else if (line.startsWith('--- ')) {
        oldPath = _parseHeaderPath(line.substring(4));
      } else if (line.startsWith('+++ ')) {
        newPath = _parseHeaderPath(line.substring(4));
      } else if (line == 'GIT binary patch' ||
          line.startsWith('Binary files ') ||
          line.startsWith('Files ')) {
        binary = true;
      }

      final hunkMatch = _hunkHeader.firstMatch(line);
      if (hunkMatch != null) {
        finishHunk();
        currentHunk = _MutableHunk(
          header: line,
          oldStart: int.parse(hunkMatch.group(1)!),
          oldCount: int.tryParse(hunkMatch.group(2) ?? '') ?? 1,
          newStart: int.parse(hunkMatch.group(3)!),
          newCount: int.tryParse(hunkMatch.group(4) ?? '') ?? 1,
        );
        continue;
      }

      final hunk = currentHunk;
      if (hunk == null || line.isEmpty) continue;
      if (line.startsWith('\\')) {
        hunk.addMetadata(line);
        continue;
      }
      final marker = line[0];
      final text = line.substring(1);
      switch (marker) {
        case ' ':
          hunk.addContext(text);
        case '+':
          hunk.addAdded(text);
        case '-':
          hunk.addDeleted(text);
        default:
          throw FormatException('Unexpected unified diff line: $line');
      }
    }
    finishHunk();

    if (binary) {
      return GitDiffDocument(
        path: path,
        originalPath: originalPath,
        oldPath: oldPath,
        newPath: newPath,
        scope: scope,
        changeKind: GitChangeKind.modified,
        availability: GitDiffAvailability.binary,
        patchBytes: normalized.length,
        logicalLineCount: logicalLineCount,
      );
    }

    final additions = hunks.fold<int>(
      0,
      (count, hunk) =>
          count +
          hunk.lines.where((line) => line.kind == GitDiffLineKind.added).length,
    );
    final deletions = hunks.fold<int>(
      0,
      (count, hunk) =>
          count +
          hunk.lines
              .where((line) => line.kind == GitDiffLineKind.deleted)
              .length,
    );
    return GitDiffDocument(
      path: path,
      originalPath: originalPath,
      oldPath: oldPath,
      newPath: newPath,
      scope: scope,
      changeKind: changeKind,
      availability: GitDiffAvailability.available,
      hunks: List.unmodifiable(hunks),
      patchBytes: normalized.length,
      logicalLineCount: logicalLineCount,
      additions: additions,
      deletions: deletions,
    );
  }

  static final RegExp _hunkHeader = RegExp(
    r'^@@ -(\d+)(?:,(\d+))? \+(\d+)(?:,(\d+))? @@',
  );

  static String? _parseHeaderPath(String value) {
    final trimmed = value.trim();
    if (trimmed == '/dev/null') return null;
    final decoded = _decodePath(trimmed);
    if (decoded.startsWith('a/') || decoded.startsWith('b/')) {
      return decoded.substring(2);
    }
    return decoded;
  }

  static String _decodePath(String value) {
    final trimmed = value.trim();
    if (trimmed.length < 2 ||
        !trimmed.startsWith('"') ||
        !trimmed.endsWith('"')) {
      return trimmed;
    }
    final bytes = <int>[];
    for (var index = 1; index < trimmed.length - 1; index++) {
      final code = trimmed.codeUnitAt(index);
      if (code != 92) {
        bytes.add(code);
        continue;
      }
      index++;
      if (index >= trimmed.length - 1) break;
      final escaped = trimmed[index];
      switch (escaped) {
        case 'a':
          bytes.add(7);
        case 'b':
          bytes.add(8);
        case 't':
          bytes.add(9);
        case 'n':
          bytes.add(10);
        case 'v':
          bytes.add(11);
        case 'f':
          bytes.add(12);
        case 'r':
          bytes.add(13);
        case '"':
          bytes.add(34);
        case '\\':
          bytes.add(92);
        default:
          if (_isOctal(escaped) &&
              index + 2 < trimmed.length &&
              _isOctal(trimmed[index + 1]) &&
              _isOctal(trimmed[index + 2])) {
            bytes.add(int.parse(trimmed.substring(index, index + 3), radix: 8));
            index += 2;
          } else {
            bytes.addAll(escaped.codeUnits);
          }
      }
    }
    return utf8.decode(bytes, allowMalformed: true);
  }

  static bool _isOctal(String value) =>
      value.codeUnitAt(0) >= 48 && value.codeUnitAt(0) <= 55;
}

class _MutableHunk {
  _MutableHunk({
    required this.header,
    required this.oldStart,
    required this.oldCount,
    required this.newStart,
    required this.newCount,
  });

  final String header;
  final int oldStart;
  final int oldCount;
  final int newStart;
  final int newCount;
  final List<GitDiffLine> lines = [];
  int _oldLine = 0;
  int _newLine = 0;
  bool _started = false;

  void _ensureLines() {
    if (_started) return;
    _oldLine = oldStart;
    _newLine = newStart;
    _started = true;
  }

  void addContext(String text) {
    _ensureLines();
    lines.add(
      GitDiffLine(
        kind: GitDiffLineKind.context,
        text: text,
        oldLineNumber: _oldLine++,
        newLineNumber: _newLine++,
      ),
    );
  }

  void addAdded(String text) {
    _ensureLines();
    lines.add(
      GitDiffLine(
        kind: GitDiffLineKind.added,
        text: text,
        newLineNumber: _newLine++,
      ),
    );
  }

  void addDeleted(String text) {
    _ensureLines();
    lines.add(
      GitDiffLine(
        kind: GitDiffLineKind.deleted,
        text: text,
        oldLineNumber: _oldLine++,
      ),
    );
  }

  void addMetadata(String text) {
    lines.add(GitDiffLine(kind: GitDiffLineKind.metadata, text: text));
  }

  GitDiffHunk freeze() {
    return GitDiffHunk(
      header: header,
      oldStart: oldStart,
      oldCount: oldCount,
      newStart: newStart,
      newCount: newCount,
      lines: List.unmodifiable(lines),
    );
  }
}
