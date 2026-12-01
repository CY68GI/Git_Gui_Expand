import 'dart:convert';
import 'dart:io';

import 'package:git_gui_expand/core/models/git_capability_contract.dart';

class GitNativeValidationResult {
  const GitNativeValidationResult(this.issues);

  final List<String> issues;

  bool get isValid => issues.isEmpty;
}

GitNativeValidationResult validateGitNativeContract() {
  final issues = <String>[];
  final gitServiceSource = File('lib/core/services/git_service.dart')
      .readAsStringSync();
  final allLibrarySource = Directory('lib')
      .listSync(recursive: true)
      .whereType<File>()
      .where((file) => file.path.endsWith('.dart'))
      .map((file) => file.readAsStringSync())
      .join('\n');

  final exceptionIds = <String>{};
  for (final exception in gitNativeExceptionRegistry) {
    issues.addAll(exception.validationIssues());
    if (!exceptionIds.add(exception.id)) {
      issues.add('Duplicate exception id: ${exception.id}.');
    }
    if (!allLibrarySource.contains(exception.sourceEvidence)) {
      issues.add('Exception evidence missing: ${exception.id}.');
    }
  }

  final capabilityIds = <String>{};
  for (final capability in gitCapabilityCatalog) {
    issues.addAll(capability.validationIssues());
    if (!capabilityIds.add(capability.id)) {
      issues.add('Duplicate capability id: ${capability.id}.');
    }
    final evidenceSource =
        capability.mechanism == GitCapabilityMechanism.gitCommand
        ? gitServiceSource
        : allLibrarySource;
    if (!evidenceSource.contains(capability.sourceEvidence)) {
      issues.add('Capability evidence missing: ${capability.id}.');
    }
    if (capability.exceptionId case final exceptionId?) {
      if (!exceptionIds.contains(exceptionId)) {
        issues.add(
          'Capability ${capability.id} references unknown exception $exceptionId.',
        );
      }
    }
  }

  const forbiddenGitServicePatterns = <String>[
    'File.copy',
    'copySync(',
    'renameSync(',
    'writeAsString(',
    "['cp'",
  ];
  for (final pattern in forbiddenGitServicePatterns) {
    if (gitServiceSource.contains(pattern)) {
      issues.add('Git service contains forbidden direct mutation: $pattern.');
    }
  }
  for (final marker in const [
    "'hash-object'",
    "'update-index'",
    "'checkout-index'",
  ]) {
    if (!gitServiceSource.contains(marker)) {
      issues.add('Git copy exception is missing $marker.');
    }
  }

  final metadataDeleteCount = RegExp(
    r'Directory\(gitPath\)\.delete\(recursive: true\)',
  ).allMatches(gitServiceSource).length;
  if (metadataDeleteCount != 1) {
    issues.add('Expected exactly one .git metadata deletion exception.');
  }
  final clearIndex = gitServiceSource.indexOf(
    'static Future<void> clearRepositoryMetadata',
  );
  final remoteCheckIndex = gitServiceSource.indexOf(
    "if (remotes.stdout.trim().isNotEmpty)",
    clearIndex,
  );
  final deleteIndex = gitServiceSource.indexOf(
    'Directory(gitPath).delete(recursive: true)',
    clearIndex,
  );
  if (clearIndex < 0 ||
      remoteCheckIndex <= clearIndex ||
      deleteIndex <= remoteCheckIndex) {
    issues.add('.git metadata deletion is not gated by the remote check.');
  }

  return GitNativeValidationResult(List.unmodifiable(issues));
}

void main() {
  final result = validateGitNativeContract();
  stdout.writeln(
    const JsonEncoder.withIndent('  ')
        .convert({'isValid': result.isValid, 'issues': result.issues}),
  );
  if (!result.isValid) {
    exitCode = 1;
  }
}
