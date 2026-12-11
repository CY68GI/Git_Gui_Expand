import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:git_gui_expand/core/models/git_capability_contract.dart';

import '../tool/test_repository_guard.dart';
import '../tool/validate_git_native_contract.dart';

void main() {
  final localTestRepositoryAvailable = Directory(approvedTestRepositoryPath)
      .existsSync();

  test(
    'agent policy names the only approved test repository and consent rule',
    () {
      final policy = File('AGENTS.md').readAsStringSync();

      expect(policy, contains(approvedTestRepositoryPath));
      expect(policy, contains(canonicalTestRemote));
      expect(policy, contains('pre-authorized'));
      expect(policy, contains('production `Git_Gui_Expand` repository'));
      expect(policy, contains('fresh explicit user consent'));
      expect(policy, contains('release-asset uploads'));
      expect(policy, contains('does not inherit test privileges'));
      expect(policy.toLowerCase(), contains('portable'));
      expect(policy, contains('operation plan'));
      expect(policy, contains('Git commands'));
    },
  );

  test(
    'test repository identity accepts only the canonical pair',
    () {
      expect(
        testRepositoryPathsMatch(
          approvedTestRepositoryPath,
          approvedTestRepositoryPath.toUpperCase(),
        ),
        isTrue,
      );
      expect(
        testRepositoryPathsMatch(
          approvedTestRepositoryPath,
          '${approvedTestRepositoryPath}_copy',
        ),
        isFalse,
      );
      expect(
        testRepositoryRemotesMatch(canonicalTestRemote, canonicalTestRemote),
        isTrue,
      );
      expect(
        testRepositoryRemotesMatch(
          canonicalTestRemote,
          'git@github.com:CY68GI/Git_Gui_Expand_Test_Repository.git',
        ),
        isFalse,
      );
    },
    tags: const ['windows-only'],
    skip: Platform.isWindows ? false : 'Requires Windows path semantics.',
  );

  test(
    'only the exact Codex test pair inherits remote-write exemption',
    () {
      expect(
        codexRemoteWriteNeedsFreshConsent(
          repositoryPath: approvedTestRepositoryPath,
          remoteUrl: canonicalTestRemote,
        ),
        isFalse,
      );
      expect(
        codexRemoteWriteNeedsFreshConsent(
          repositoryPath: '${approvedTestRepositoryPath}_copy',
          remoteUrl: canonicalTestRemote,
        ),
        isTrue,
      );
      expect(
        codexRemoteWriteNeedsFreshConsent(
          repositoryPath: approvedTestRepositoryPath,
          remoteUrl: 'git@github.com:CY68GI/Git_Gui_Expand_Test_Repository.git',
        ),
        isTrue,
      );
      expect(
        codexRemoteWriteNeedsFreshConsent(
          repositoryPath: Directory.current.path,
          remoteUrl: productionGitHubRemote,
        ),
        isTrue,
      );
      expect(
        codexRemoteWriteNeedsFreshConsent(
          repositoryPath: approvedTestRepositoryPath,
          remoteUrl: canonicalTestRemote,
          releaseAssetUpload: true,
        ),
        isTrue,
      );
    },
    tags: const ['windows-only'],
    skip: Platform.isWindows ? false : 'Requires Windows test boundary.',
  );

  test('test repository guard rejects redirected paths', () async {
    final temporaryRoot = await Directory.systemTemp.createTemp(
      'git_gui_guard_redirect_',
    );
    final target = Directory(
      '${temporaryRoot.path}${Platform.pathSeparator}target',
    );
    final link = Directory(
      '${temporaryRoot.path}${Platform.pathSeparator}link',
    );
    await target.create();
    expect(await _createDirectoryAlias(link, target), isTrue);
    addTearDown(() async {
      await _removeDirectoryAlias(link);
      if (await temporaryRoot.exists()) {
        await temporaryRoot.delete(recursive: true);
      }
    });

    expect(testRepositoryPathIsRedirected(link.path), isTrue);
  });

  test('contributor guide repeats only the approved test target', () {
    final guide = File('docs/CONTRIBUTING.md').readAsStringSync();

    expect(guide, contains(approvedTestRepositoryPath));
    expect(guide, contains(canonicalTestRemote));
    expect(guide, contains('production `Git_Gui_Expand` repository'));
    expect(guide, contains('fresh explicit user consent'));
    expect(guide, contains('GIT_CONFIG_KEY_0'));
  });

  test('release checklist requires fresh consent at every remote write', () {
    final checklist = File('docs/RELEASE_CHECKLIST.md').readAsStringSync();

    expect(checklist, contains('Immediately before a source push'));
    expect(checklist, contains('Immediately before uploading or replacing'));
    expect(checklist, contains('fresh consent'));
    expect(checklist, contains(approvedTestRepositoryPath));
    expect(checklist, contains(canonicalTestRemote));
    expect(checklist, contains('no standing-approval path'));
    expect(checklist, isNot(contains('standing approval grants')));
  });

  test(
    'approved test repository exists with canonical origin',
    () {
      final inspection = inspectTestRepository();
      expect(inspection.issues, isEmpty);
      expect(inspection.remoteUrl, canonicalTestRemote);
    },
    skip: localTestRepositoryAvailable
        ? false
        : 'Requires the locally approved test repository.',
    tags: const ['windows-only'],
  );

  test('every supported Git capability has a complete visual contract', () {
    final ids = gitCapabilityCatalog.map((item) => item.id).toList();
    expect(ids.toSet(), hasLength(ids.length));
    for (final capability in gitCapabilityCatalog) {
      expect(capability.validationIssues(), isEmpty, reason: capability.id);
    }

    const incomplete = GitCapabilityContract(
      id: 'incomplete',
      visibleEntryKey: '',
      previewSurfaceKey: '',
      unavailableReasonKey: '',
      progressSurfaceKey: '',
      outcomeSurfaceKey: '',
      mechanism: GitCapabilityMechanism.gitCommand,
      sourceEvidence: '',
    );
    expect(incomplete.validationIssues(), isNotEmpty);
  });

  test('Git-native exception registry is complete and referenced', () {
    final exceptionIds = <String>{};
    for (final exception in gitNativeExceptionRegistry) {
      expect(exception.validationIssues(), isEmpty, reason: exception.id);
      expect(exceptionIds.add(exception.id), isTrue);
    }
    for (final capability in gitCapabilityCatalog) {
      if (capability.exceptionId case final exceptionId?) {
        expect(exceptionIds, contains(exceptionId), reason: capability.id);
      }
    }
  });

  test(
    'production UI wires every catalogued capability and shared surface',
    () {
      final sourceFiles = Directory('lib')
          .listSync(recursive: true)
          .whereType<File>()
          .where((file) => file.path.endsWith('.dart'))
          .where((file) => !file.path.endsWith('git_capability_contract.dart'))
          .toList(growable: false);
      final source = sourceFiles
          .map((file) => file.readAsStringSync())
          .join('\n');

      for (final capability in gitCapabilityCatalog) {
        expect(
          source.contains(capability.id) ||
              source.contains(capability.visibleEntryKey),
          isTrue,
          reason: 'No visible UI wiring for ${capability.id}',
        );
        expect(
          _surfaceEvidence(source, capability.previewSurfaceKey),
          isTrue,
          reason: 'No preview surface for ${capability.id}',
        );
        expect(
          _surfaceEvidence(source, capability.progressSurfaceKey),
          isTrue,
          reason: 'No progress surface for ${capability.id}',
        );
        expect(
          _surfaceEvidence(source, capability.outcomeSurfaceKey),
          isTrue,
          reason: 'No outcome surface for ${capability.id}',
        );
      }
    },
  );

  test(
    'Git-native validator accepts registered command and exception paths',
    () {
      final result = validateGitNativeContract();
      expect(result.issues, isEmpty);
    },
  );
}

Future<bool> _createDirectoryAlias(Directory link, Directory target) async {
  if (Platform.isWindows) {
    final result = await Process.run('cmd.exe', [
      '/d',
      '/c',
      'mklink',
      '/J',
      link.path,
      target.path,
    ], runInShell: false);
    return result.exitCode == 0;
  }
  await Link(link.path).create(target.path);
  return true;
}

Future<void> _removeDirectoryAlias(Directory link) async {
  if (Platform.isWindows) {
    if (await link.exists()) {
      await Process.run('cmd.exe', [
        '/d',
        '/c',
        'rmdir',
        link.path,
      ], runInShell: false);
    }
    return;
  }
  if (await Link(link.path).exists()) {
    await Link(link.path).delete();
  }
}

bool _surfaceEvidence(String source, String key) {
  final symbol = switch (key) {
    gitOperationPlanPreviewSurfaceKey => 'gitOperationPlanPreviewSurfaceKey',
    gitOperationPlanProgressSurfaceKey => 'gitOperationPlanProgressSurfaceKey',
    gitOperationOutcomeSurfaceKey => 'gitOperationOutcomeSurfaceKey',
    'dialog:git-metadata-clear' =>
      "gitCapabilityById('repository.metadata-clear').previewSurfaceKey",
    _ => key,
  };
  return source.contains(symbol);
}
