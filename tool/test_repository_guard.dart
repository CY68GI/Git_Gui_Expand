import 'dart:convert';
import 'dart:io';

const String approvedTestRepositoryPath =
    r'C:\Data\ChatGPT_Files\ChatGPT_Codex_Files\Git_GUI_Expand_Test_Repository';
const String canonicalTestRemote =
    'git@github.com:CY68GI/Git_GUI_Expand_Test_Repository.git';
const String productionGitHubRemote =
    'git@github.com:CY68GI/Git_Gui_Expand.git';
const String productionGiteeRemote =
    'git@gitee.com:CY68EWZRY/Git_Gui_Expand.git';

class TestRepositoryInspection {
  const TestRepositoryInspection({
    required this.repositoryPath,
    required this.remoteUrl,
    required this.issues,
  });

  final String repositoryPath;
  final String? remoteUrl;
  final List<String> issues;

  bool get isValid => issues.isEmpty;

  Map<String, Object?> toJson() => {
    'repositoryPath': repositoryPath,
    'remoteUrl': remoteUrl,
    'isValid': isValid,
    'issues': issues,
  };
}

TestRepositoryInspection inspectTestRepository({
  String repositoryPath = approvedTestRepositoryPath,
}) {
  final issues = <String>[];
  final resolvedPath = canonicalTestRepositoryPath(repositoryPath);
  if (!testRepositoryPathsMatch(resolvedPath, approvedTestRepositoryPath)) {
    issues.add('Repository path is not the approved test repository.');
  }
  if (testRepositoryPathIsRedirected(resolvedPath)) {
    issues.add('Test repository path is a link or resolves to another path.');
  }
  final physicalPath = resolveTestRepositoryPath(resolvedPath);
  if (!Directory(physicalPath).existsSync()) {
    issues.add('Test repository does not exist.');
  }
  final gitMetadata = Directory('$physicalPath${Platform.pathSeparator}.git');
  if (!gitMetadata.existsSync()) {
    issues.add('Test repository has no .git metadata.');
  }

  String? remoteUrl;
  final configFile = File('${gitMetadata.path}${Platform.pathSeparator}config');
  if (configFile.existsSync()) {
    remoteUrl = _readRemoteUrl(configFile.readAsLinesSync(), 'origin');
  }
  if (remoteUrl == null) {
    issues.add('Test repository has no origin remote.');
  } else if (!testRepositoryRemotesMatch(remoteUrl, canonicalTestRemote)) {
    issues.add('origin does not match the canonical test remote.');
  }

  return TestRepositoryInspection(
    repositoryPath: physicalPath,
    remoteUrl: remoteUrl,
    issues: List<String>.unmodifiable(issues),
  );
}

Future<ProcessResult> runTestRepositoryGit(List<String> arguments) async {
  final inspection = inspectTestRepository();
  if (!inspection.isValid) {
    throw StateError(
      'Refusing test-repository Git command: ${inspection.issues.join(' ')}',
    );
  }
  return Process.run(
    'git',
    ['-C', inspection.repositoryPath, ...arguments],
    environment: {
      'GIT_CONFIG_COUNT': '1',
      'GIT_CONFIG_KEY_0': 'safe.directory',
      'GIT_CONFIG_VALUE_0': approvedTestRepositoryPath,
    },
    includeParentEnvironment: true,
    runInShell: false,
  );
}

String canonicalTestRepositoryPath(String path) {
  var resolved = path.trim().replaceAll('/', Platform.pathSeparator);
  while (resolved.length > 3 && resolved.endsWith(Platform.pathSeparator)) {
    resolved = resolved.substring(0, resolved.length - 1);
  }
  return resolved;
}

bool testRepositoryPathsMatch(String left, String right) {
  if (Platform.isWindows) {
    return canonicalTestRepositoryPath(left).toLowerCase() ==
        canonicalTestRepositoryPath(right).toLowerCase();
  }
  return canonicalTestRepositoryPath(left) ==
      canonicalTestRepositoryPath(right);
}

String resolveTestRepositoryPath(String path) {
  final lexical = canonicalTestRepositoryPath(path);
  try {
    if (FileSystemEntity.typeSync(lexical, followLinks: false) ==
        FileSystemEntityType.notFound) {
      return lexical;
    }
    return canonicalTestRepositoryPath(
      Directory(lexical).resolveSymbolicLinksSync(),
    );
  } catch (_) {
    return lexical;
  }
}

bool testRepositoryPathIsRedirected(String path) {
  final lexical = canonicalTestRepositoryPath(path);
  try {
    if (FileSystemEntity.isLinkSync(lexical)) return true;
    final physical = resolveTestRepositoryPath(lexical);
    return !testRepositoryPathsMatch(lexical, physical);
  } catch (_) {
    return true;
  }
}

bool testRepositoryRemotesMatch(String left, String right) {
  return left.trim() == right.trim();
}

bool isExactCodexTestPair(String repositoryPath, String remoteUrl) {
  return testRepositoryPathsMatch(repositoryPath, approvedTestRepositoryPath) &&
      testRepositoryRemotesMatch(remoteUrl, canonicalTestRemote);
}

bool codexRemoteWriteNeedsFreshConsent({
  required String repositoryPath,
  required String remoteUrl,
  bool releaseAssetUpload = false,
}) {
  if (releaseAssetUpload) return true;
  return !isExactCodexTestPair(repositoryPath, remoteUrl);
}

String? _readRemoteUrl(List<String> lines, String remoteName) {
  var inRemote = false;
  for (final rawLine in lines) {
    final line = rawLine.trim();
    if (line.startsWith('[') && line.endsWith(']')) {
      inRemote = line.toLowerCase() == '[remote "${remoteName.toLowerCase()}"]';
      continue;
    }
    if (inRemote && line.toLowerCase().startsWith('url')) {
      final separator = line.indexOf('=');
      if (separator >= 0) {
        return line.substring(separator + 1).trim();
      }
    }
  }
  return null;
}

Future<void> main() async {
  final inspection = inspectTestRepository();
  stdout.writeln(
    const JsonEncoder.withIndent('  ').convert(inspection.toJson()),
  );
  if (!inspection.isValid) {
    exitCode = 1;
  }
}
