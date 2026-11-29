import 'app_models.dart';

const int gitReviewMaxPatchBytes = 2 * 1024 * 1024;
const int gitReviewMaxLogicalLines = 5000;

enum GitReviewScope { unstaged, staged, combined }

extension GitReviewScopeProperties on GitReviewScope {
  bool get requiresHead =>
      this == GitReviewScope.staged || this == GitReviewScope.combined;
}

enum GitChangeKind {
  added,
  modified,
  deleted,
  renamed,
  copied,
  conflicted,
  untracked,
  unknown,
}

enum GitDiffAvailability {
  available,
  binary,
  tooLarge,
  headMissing,
  unavailable,
}

enum GitDiffLineKind { context, added, deleted, metadata }

class GitDiffLine {
  const GitDiffLine({
    required this.kind,
    required this.text,
    this.oldLineNumber,
    this.newLineNumber,
  });

  final GitDiffLineKind kind;
  final String text;
  final int? oldLineNumber;
  final int? newLineNumber;

  String get prefix => switch (kind) {
    GitDiffLineKind.added => '+',
    GitDiffLineKind.deleted => '-',
    GitDiffLineKind.context => ' ',
    GitDiffLineKind.metadata => '\\',
  };
}

class GitDiffHunk {
  const GitDiffHunk({
    required this.header,
    required this.oldStart,
    required this.oldCount,
    required this.newStart,
    required this.newCount,
    required this.lines,
  });

  final String header;
  final int oldStart;
  final int oldCount;
  final int newStart;
  final int newCount;
  final List<GitDiffLine> lines;
}

class GitDiffDocument {
  const GitDiffDocument({
    required this.path,
    required this.scope,
    required this.changeKind,
    required this.availability,
    this.originalPath,
    this.oldPath,
    this.newPath,
    this.hunks = const [],
    this.patchBytes = 0,
    this.logicalLineCount = 0,
    this.additions = 0,
    this.deletions = 0,
  });

  final String path;
  final String? originalPath;
  final String? oldPath;
  final String? newPath;
  final GitReviewScope scope;
  final GitChangeKind changeKind;
  final GitDiffAvailability availability;
  final List<GitDiffHunk> hunks;
  final int patchBytes;
  final int logicalLineCount;
  final int additions;
  final int deletions;

  bool get isAvailable => availability == GitDiffAvailability.available;
  bool get hasChanges => hunks.isNotEmpty;
}

class GitReviewFile {
  const GitReviewFile({
    required this.path,
    required this.indexCode,
    required this.worktreeCode,
    this.originalPath,
  });

  factory GitReviewFile.fromStatus(GitFileStatus status) {
    return GitReviewFile(
      path: status.path,
      originalPath: status.originalPath,
      indexCode: status.indexCode,
      worktreeCode: status.worktreeCode,
    );
  }

  final String path;
  final String? originalPath;
  final String indexCode;
  final String worktreeCode;

  bool get isUntracked => indexCode == '?' && worktreeCode == '?';

  bool get isConflicted {
    final code = '$indexCode$worktreeCode';
    return const {'DD', 'AU', 'UD', 'UA', 'DU', 'AA', 'UU'}.contains(code);
  }

  bool get hasStagedChange => !isUntracked && indexCode != ' ';
  bool get hasUnstagedChange => isUntracked || worktreeCode != ' ';

  GitChangeKind get changeKind {
    if (isConflicted) return GitChangeKind.conflicted;
    if (isUntracked) return GitChangeKind.untracked;
    final code = '$indexCode$worktreeCode';
    if (code.contains('R')) return GitChangeKind.renamed;
    if (code.contains('C')) return GitChangeKind.copied;
    if (code.contains('D')) return GitChangeKind.deleted;
    if (code.contains('A')) return GitChangeKind.added;
    if (indexCode == ' ' && worktreeCode == ' ') {
      return GitChangeKind.unknown;
    }
    return GitChangeKind.modified;
  }

  bool appearsIn(GitReviewScope scope) {
    return switch (scope) {
      GitReviewScope.unstaged => hasUnstagedChange,
      GitReviewScope.staged => hasStagedChange,
      GitReviewScope.combined => hasStagedChange || hasUnstagedChange,
    };
  }
}
