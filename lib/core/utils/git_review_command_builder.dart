import '../models/git_review.dart';

class GitReviewCommandBuilder {
  const GitReviewCommandBuilder();

  List<String> diff(
    GitReviewScope scope,
    String path, {
    required bool noIndex,
    bool numstat = false,
  }) {
    if (noIndex) {
      return [
        'diff',
        '--no-index',
        if (numstat) '--numstat',
        '--no-ext-diff',
        '--no-textconv',
        '--no-color',
        '--unified=3',
        '--',
        '/dev/null',
        path,
      ];
    }
    return [
      'diff',
      if (scope == GitReviewScope.staged) '--cached',
      if (scope == GitReviewScope.combined) 'HEAD',
      if (numstat) '--numstat',
      '--no-ext-diff',
      '--no-textconv',
      '--no-color',
      '--find-renames',
      '--unified=3',
      '--',
      path,
    ];
  }
}
