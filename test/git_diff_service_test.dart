import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:git_gui_expand/core/models/app_models.dart';
import 'package:git_gui_expand/core/models/git_review.dart';
import 'package:git_gui_expand/core/services/git_service.dart';
import 'package:git_gui_expand/core/utils/git_review_command_builder.dart';

void main() {
  late Directory repository;
  late GitService service;

  setUp(() async {
    repository = await Directory.systemTemp.createTemp('git_review_service_');
    await _git(repository, ['init', '-b', 'main']);
    await _git(repository, ['config', 'user.name', 'Review Test']);
    await _git(repository, ['config', 'user.email', 'review@example.invalid']);
    await File(_path(repository, 'alpha.txt')).writeAsString('one\ntwo\n');
    await File(_path(repository, 'binary.bin')).writeAsBytes([0, 1, 2, 3]);
    await _git(repository, ['add', '-A']);
    await _git(repository, ['commit', '-m', 'initial']);
    service = GitService(repository.path);
  });

  tearDown(() async {
    if (await repository.exists()) {
      await repository.delete(recursive: true);
    }
  });

  test('loads unstaged, staged, and combined diffs', () async {
    await File(_path(repository, 'alpha.txt')).writeAsString('one\nworktree\n');
    var file = await _reviewFile(service, 'alpha.txt');
    final unstaged = await service.fileDiff(
      file,
      scope: GitReviewScope.unstaged,
    );
    expect(unstaged.additions, 1);
    expect(unstaged.deletions, 1);
    expect(unstaged.hunks, isNotEmpty);

    await _git(repository, ['add', 'alpha.txt']);
    file = await _reviewFile(service, 'alpha.txt');
    final staged = await service.fileDiff(file, scope: GitReviewScope.staged);
    expect(staged.additions, 1);
    expect(staged.deletions, 1);
    expect(staged.hunks, isNotEmpty);

    await File(_path(repository, 'alpha.txt'))
        .writeAsString('one\nworktree\nmore\n');
    file = await _reviewFile(service, 'alpha.txt');
    final combined = await service.fileDiff(
      file,
      scope: GitReviewScope.combined,
    );
    expect(combined.additions, 2);
    expect(combined.deletions, 1);
  });

  test(
    'reports an unavailable combined diff for an unborn repository',
    () async {
      final unborn = await Directory.systemTemp.createTemp(
        'git_review_unborn_',
      );
      addTearDown(() async {
        if (await unborn.exists()) await unborn.delete(recursive: true);
      });
      await _git(unborn, ['init', '-b', 'main']);
      await File(_path(unborn, 'new.txt')).writeAsString('new\n');
      final unbornService = GitService(unborn.path);
      final file = await _reviewFile(unbornService, 'new.txt');

      final document = await unbornService.fileDiff(
        file,
        scope: GitReviewScope.combined,
      );

      expect(document.availability, GitDiffAvailability.headMissing);
      expect(document.hunks, isEmpty);
    },
  );

  test('loads an untracked file as an addition', () async {
    await File(_path(repository, 'new file.txt'))
        .writeAsString('new one\nnew two\n');
    final file = await _reviewFile(service, 'new file.txt');
    final document = await service.fileDiff(
      file,
      scope: GitReviewScope.unstaged,
    );

    expect(document.availability, GitDiffAvailability.available);
    expect(document.changeKind, GitChangeKind.added);
    expect(document.additions, 2);
  });

  test('passes a path beginning with a dash as a path', () async {
    final dashFile = File(_path(repository, '-dash.txt'));
    await dashFile.writeAsString('safe\n');
    await _git(repository, ['add', '--', '-dash.txt']);
    await _git(repository, ['commit', '-m', 'add dash file']);
    await dashFile.writeAsString('safe\nchanged\n');
    final file = await _reviewFile(service, '-dash.txt');

    final document = await service.fileDiff(
      file,
      scope: GitReviewScope.unstaged,
    );

    expect(document.availability, GitDiffAvailability.available);
    expect(document.hunks, isNotEmpty);
  });

  test('ignores repository external diff configuration', () async {
    await _git(repository, [
      'config',
      'diff.external',
      'definitely-not-a-diff-program',
    ]);
    await File(_path(repository, 'alpha.txt')).writeAsString('changed\n');
    final file = await _reviewFile(service, 'alpha.txt');

    final document = await service.fileDiff(
      file,
      scope: GitReviewScope.unstaged,
    );

    expect(document.availability, GitDiffAvailability.available);
    expect(document.hunks, isNotEmpty);
  });

  test('returns binary, deleted, and oversized availability states', () async {
    await File(_path(repository, 'binary.bin')).writeAsBytes([0, 9, 8, 7]);
    final binaryFile = await _reviewFile(service, 'binary.bin');
    final binary = await service.fileDiff(
      binaryFile,
      scope: GitReviewScope.unstaged,
    );
    expect(binary.availability, GitDiffAvailability.binary);

    await File(_path(repository, 'alpha.txt')).delete();
    final deletedFile = await _reviewFile(service, 'alpha.txt');
    final deleted = await service.fileDiff(
      deletedFile,
      scope: GitReviewScope.unstaged,
    );
    expect(deleted.changeKind, GitChangeKind.deleted);

    final large = File(_path(repository, 'large.txt'));
    await large.writeAsString(
      List.generate(
        gitReviewMaxLogicalLines + 1,
        (index) => 'line $index',
      ).join('\n'),
    );
    final largeFile = await _reviewFile(service, 'large.txt');
    final oversizedLines = await service.fileDiff(
      largeFile,
      scope: GitReviewScope.unstaged,
    );
    expect(oversizedLines.availability, GitDiffAvailability.tooLarge);

    final huge = File(_path(repository, 'huge.txt'));
    await huge.writeAsString('x' * (gitReviewMaxPatchBytes + 1));
    final hugeFile = await _reviewFile(service, 'huge.txt');
    final oversizedBytes = await service.fileDiff(
      hugeFile,
      scope: GitReviewScope.unstaged,
    );
    expect(oversizedBytes.availability, GitDiffAvailability.tooLarge);
  });

  test('rejects a path outside the repository', () async {
    final file = const GitReviewFile(
      path: '../outside.txt',
      indexCode: ' ',
      worktreeCode: 'M',
    );

    expect(
      () => service.fileDiff(file, scope: GitReviewScope.unstaged),
      throwsA(isA<GitException>()),
    );
  });

  test('review command construction contains only read-only diff commands', () {
    const builder = GitReviewCommandBuilder();
    final commands = [
      builder.diff(GitReviewScope.unstaged, 'file.txt', noIndex: false),
      builder.diff(GitReviewScope.staged, 'file.txt', noIndex: false),
      builder.diff(GitReviewScope.combined, 'file.txt', noIndex: false),
      builder.diff(GitReviewScope.unstaged, 'new.txt', noIndex: true),
    ];

    for (final command in commands) {
      expect(command.first, 'diff');
      expect(
        command,
        containsAll(['--no-ext-diff', '--no-textconv', '--no-color', '--']),
      );
      const mutatingCommands = {
        'add',
        'commit',
        'reset',
        'restore',
        'checkout',
        'mv',
        'rm',
        'update-index',
      };
      expect(
        command.where(mutatingCommands.contains),
        isEmpty,
        reason: command.join(' '),
      );
      expect(command.last, anyOf('file.txt', 'new.txt'));
    }
  });

  test('loading diffs leaves worktree and index unchanged', () async {
    await File(_path(repository, 'alpha.txt')).writeAsString('one\nworktree\n');
    await _git(repository, ['add', 'alpha.txt']);
    await File(_path(repository, 'alpha.txt'))
        .writeAsString('one\nworktree\nunstaged\n');
    final file = await _reviewFile(service, 'alpha.txt');
    final indexBefore = await _gitOutput(repository, ['ls-files', '-s']);
    final statusBefore = await _gitOutput(repository, [
      'status',
      '--porcelain=v1',
    ]);
    final contentBefore = await File(_path(repository, 'alpha.txt'))
        .readAsBytes();

    await service.fileDiff(file, scope: GitReviewScope.unstaged);
    await service.fileDiff(file, scope: GitReviewScope.staged);
    await service.fileDiff(file, scope: GitReviewScope.combined);

    expect(await _gitOutput(repository, ['ls-files', '-s']), indexBefore);
    expect(
      await _gitOutput(repository, ['status', '--porcelain=v1']),
      statusBefore,
    );
    expect(
      await File(_path(repository, 'alpha.txt')).readAsBytes(),
      contentBefore,
    );
  });
}

Future<GitReviewFile> _reviewFile(GitService service, String path) async {
  final status = (await service.status()).singleWhere(
    (entry) => entry.path == path,
  );
  return GitReviewFile.fromStatus(status);
}

String _path(Directory repository, String relative) {
  return '${repository.path}${Platform.pathSeparator}'
      '${relative.replaceAll('/', Platform.pathSeparator)}';
}

Future<void> _git(Directory repository, List<String> arguments) async {
  final result = await Process.run(
    'git',
    [
      '-c',
      'safe.directory=${repository.path}',
      '-C',
      repository.path,
      ...arguments,
    ],
    stdoutEncoding: utf8,
    stderrEncoding: utf8,
    runInShell: false,
  );
  if (result.exitCode != 0) {
    throw StateError('${result.stdout}\n${result.stderr}');
  }
}

Future<String> _gitOutput(Directory repository, List<String> arguments) async {
  final result = await Process.run(
    'git',
    [
      '-c',
      'safe.directory=${repository.path}',
      '-C',
      repository.path,
      ...arguments,
    ],
    stdoutEncoding: utf8,
    stderrEncoding: utf8,
    runInShell: false,
  );
  if (result.exitCode != 0) {
    throw StateError('${result.stdout}\n${result.stderr}');
  }
  return result.stdout as String? ?? '';
}
