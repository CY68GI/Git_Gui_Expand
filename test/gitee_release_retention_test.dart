import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

void main() {
  test('Gitee release workflow publishes only retained standard packages', () {
    final workflow = File(
      '${Directory.current.path}${Platform.pathSeparator}.github'
      '${Platform.pathSeparator}workflows'
      '${Platform.pathSeparator}windows-release.yml',
    ).readAsStringSync();
    final giteeStep = workflow.substring(
      workflow.indexOf(
        'Upload standard package to Gitee Release and prune old assets',
      ),
    );

    expect(giteeStep, contains('upload_gitee_release.ps1'));
    expect(giteeStep, contains('prune_gitee_release_assets.ps1'));
    expect(
      giteeStep,
      contains(r'dist/Git_Gui_Expand-'),
    );
    expect(giteeStep, contains('GITHUB_REF_NAME-windows-x64.zip'));
    expect(giteeStep, isNot(contains('PortableGit')));

    final pruneScript = File(
      '${Directory.current.path}${Platform.pathSeparator}tool'
      '${Platform.pathSeparator}prune_gitee_release_assets.ps1',
    ).readAsStringSync();
    expect(pruneScript, contains('RetainStandardCount'));
    expect(pruneScript, contains('attach_files'));
    expect(pruneScript, contains('Invoke-RestMethod -Method Delete'));

    final checklist = File(
      '${Directory.current.path}${Platform.pathSeparator}docs'
      '${Platform.pathSeparator}RELEASE_CHECKLIST.md',
    ).readAsStringSync();
    expect(checklist, contains('Gitee attachment retention'));
    expect(checklist, contains('current release and the immediately'));
    expect(checklist, contains('Never upload PortableGit'));
  });
}
