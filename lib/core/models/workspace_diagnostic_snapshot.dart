import 'dart:convert';

import 'package:flutter/foundation.dart';

import '../utils/credential_redactor.dart';
import 'operation_plan.dart';

/// Versioned, immutable data that may be shown in a diagnostic preview.
///
/// This model intentionally contains only values assembled from application
/// state. It has no access to environment variables, clipboard data, log
/// contents, credential stores, or raw Git process output.
@immutable
class WorkspaceDiagnosticSnapshot {
  WorkspaceDiagnosticSnapshot({
    required this.appVersion,
    required this.repository,
    required this.explorer,
    required List<DiagnosticCommandAvailability> commands,
    required List<DiagnosticPendingOperation> pendingOperations,
    required this.state,
    this.schemaVersion = currentSchemaVersion,
  }) : commands = List.unmodifiable(
         commands.toList(growable: false)
           ..sort((left, right) => left.commandId.compareTo(right.commandId)),
       ),
       pendingOperations = List.unmodifiable(
         pendingOperations.toList(growable: false),
       );

  static const int currentSchemaVersion = 1;

  final int schemaVersion;
  final String appVersion;
  final DiagnosticRepositoryContext repository;
  final DiagnosticExplorerContext explorer;
  final List<DiagnosticCommandAvailability> commands;
  final List<DiagnosticPendingOperation> pendingOperations;
  final DiagnosticWorkspaceState state;

  Map<String, Object?> toJson() => {
    'schemaVersion': schemaVersion,
    'appVersion': appVersion,
    'repository': repository.toJson(),
    'explorer': explorer.toJson(),
    'commands': [for (final command in commands) command.toJson()],
    'pendingOperations': [
      for (final operation in pendingOperations) operation.toJson(),
    ],
    'state': state.toJson(),
  };

  /// Produces deterministic, versioned JSON for the exact preview text.
  String serialize({bool pretty = true}) {
    final encoder = pretty
        ? const JsonEncoder.withIndent('  ')
        : const JsonEncoder();
    return encoder.convert(toJson());
  }
}

@immutable
class DiagnosticRepositoryContext {
  DiagnosticRepositoryContext({
    required this.isOpen,
    required this.displayName,
    required this.localPath,
    required this.branch,
    required this.hasUpstream,
    required this.syncKind,
    required this.syncRelation,
    required this.ahead,
    required this.behind,
    required this.worktreeClean,
    required this.changedFileCount,
    required List<DiagnosticRemote> remotes,
  }) : remotes = List.unmodifiable(
         remotes.toList(growable: false)..sort((left, right) {
           final byName = left.name.compareTo(right.name);
           return byName != 0 ? byName : left.url.compareTo(right.url);
         }),
       );

  final bool isOpen;
  final String displayName;
  final String localPath;
  final String branch;
  final bool hasUpstream;
  final String syncKind;
  final String syncRelation;
  final int ahead;
  final int behind;
  final bool worktreeClean;
  final int changedFileCount;
  final List<DiagnosticRemote> remotes;

  Map<String, Object?> toJson() => {
    'isOpen': isOpen,
    'displayName': displayName,
    'localPath': localPath,
    'branch': branch,
    'hasUpstream': hasUpstream,
    'syncKind': syncKind,
    'syncRelation': syncRelation,
    'ahead': ahead,
    'behind': behind,
    'worktreeClean': worktreeClean,
    'changedFileCount': changedFileCount,
    'remotes': [for (final remote in remotes) remote.toJson()],
  };
}

@immutable
class DiagnosticRemote {
  DiagnosticRemote({required String name, required String url})
    : name = redactCredentials(name.trim()),
      url = sanitizeDiagnosticRemoteUrl(url);

  final String name;
  final String url;

  Map<String, Object?> toJson() => {'name': name, 'url': url};
}

@immutable
class DiagnosticExplorerContext {
  const DiagnosticExplorerContext({
    required this.activeSide,
    required this.left,
    required this.right,
  });

  final String activeSide;
  final DiagnosticExplorerPanel left;
  final DiagnosticExplorerPanel right;

  Map<String, Object?> toJson() => {
    'activeSide': activeSide,
    'left': left.toJson(),
    'right': right.toJson(),
  };
}

@immutable
class DiagnosticExplorerPanel {
  DiagnosticExplorerPanel({
    required this.side,
    required this.relativePath,
    required this.entryCount,
    required List<String> selectedPaths,
    required this.isLoading,
    required this.hasError,
  }) : selectedPaths = List.unmodifiable(
         selectedPaths.toList(growable: false)..sort(),
       );

  final String side;
  final String relativePath;
  final int entryCount;
  final List<String> selectedPaths;
  final bool isLoading;
  final bool hasError;

  Map<String, Object?> toJson() => {
    'side': side,
    'relativePath': relativePath,
    'entryCount': entryCount,
    'selectedPaths': selectedPaths,
    'isLoading': isLoading,
    'hasError': hasError,
  };
}

@immutable
class DiagnosticCommandAvailability {
  DiagnosticCommandAvailability({
    required String commandId,
    required this.isAvailable,
    String? reasonCode,
    String? reasonText,
  }) : commandId = redactCredentials(commandId),
       reasonCode = _redactNullable(reasonCode),
       reasonText = _redactNullable(reasonText);

  final String commandId;
  final bool isAvailable;
  final String? reasonCode;
  final String? reasonText;

  Map<String, Object?> toJson() => {
    'commandId': commandId,
    'available': isAvailable,
    'reasonCode': reasonCode,
    'reasonText': reasonText,
  };
}

@immutable
class DiagnosticPendingOperation {
  DiagnosticPendingOperation({
    required String id,
    required this.kind,
    required String title,
    required String description,
    required this.isDangerous,
    required this.hazardId,
    required List<String> affectedPaths,
    required List<DiagnosticRemoteWriteTarget> remoteWriteTargets,
  }) : id = redactCredentials(id),
       title = redactCredentials(title),
       description = redactCredentials(description),
       affectedPaths = List.unmodifiable(
         affectedPaths.toList(growable: false)..sort(),
       ),
       remoteWriteTargets = List.unmodifiable(
         remoteWriteTargets.toList(growable: false)..sort((left, right) {
           final byRemote = left.remoteName.compareTo(right.remoteName);
           if (byRemote != 0) return byRemote;
           final byRef = left.refName.compareTo(right.refName);
           return byRef != 0
               ? byRef
               : left.destination.compareTo(right.destination);
         }),
       );

  final String id;
  final PlannedOperationKind kind;
  final String title;
  final String description;
  final bool isDangerous;
  final String? hazardId;
  final List<String> affectedPaths;
  final List<DiagnosticRemoteWriteTarget> remoteWriteTargets;

  Map<String, Object?> toJson() => {
    'id': id,
    'kind': kind.name,
    'title': title,
    'description': description,
    'dangerous': isDangerous,
    'hazardId': hazardId,
    'affectedPaths': affectedPaths,
    'remoteWriteTargets': [
      for (final target in remoteWriteTargets) target.toJson(),
    ],
  };
}

@immutable
class DiagnosticRemoteWriteTarget {
  DiagnosticRemoteWriteTarget({
    required String remoteName,
    required String destination,
    required String refName,
    required String operation,
    required this.force,
    required this.replacesHistory,
  }) : remoteName = redactCredentials(remoteName),
       destination = sanitizeDiagnosticRemoteUrl(destination),
       refName = redactCredentials(refName),
       operation = redactCredentials(operation);

  final String remoteName;
  final String destination;
  final String refName;
  final String operation;
  final bool force;
  final bool replacesHistory;

  Map<String, Object?> toJson() => {
    'remoteName': remoteName,
    'destination': destination,
    'refName': refName,
    'operation': operation,
    'force': force,
    'replacesHistory': replacesHistory,
  };
}

@immutable
class DiagnosticWorkspaceState {
  const DiagnosticWorkspaceState({
    required this.isInitializing,
    required this.isBusy,
    required this.isExecutingPlan,
    required this.planCurrentStep,
    required this.planTotalSteps,
    required this.hasWorkspaceError,
    required this.reviewVisible,
    required this.reviewLoading,
    required this.reviewHasError,
  });

  final bool isInitializing;
  final bool isBusy;
  final bool isExecutingPlan;
  final int planCurrentStep;
  final int planTotalSteps;
  final bool hasWorkspaceError;
  final bool reviewVisible;
  final bool reviewLoading;
  final bool reviewHasError;

  Map<String, Object?> toJson() => {
    'isInitializing': isInitializing,
    'isBusy': isBusy,
    'isExecutingPlan': isExecutingPlan,
    'planCurrentStep': planCurrentStep,
    'planTotalSteps': planTotalSteps,
    'hasWorkspaceError': hasWorkspaceError,
    'reviewVisible': reviewVisible,
    'reviewLoading': reviewLoading,
    'reviewHasError': reviewHasError,
  };
}

/// Removes user information, query parameters, fragments, and credentials.
///
/// A local filesystem path is preserved because it is repository context that
/// the user explicitly previews before copying. Remote destinations never keep
/// credential-bearing user information or token-bearing query parameters.
String sanitizeDiagnosticRemoteUrl(String rawValue) {
  final value = redactCredentials(rawValue.trim());
  if (value.isEmpty) return '';

  if (RegExp(r'^[A-Za-z]:[\\/]').hasMatch(value)) {
    return value;
  }

  final uri = Uri.tryParse(value);
  if (uri != null && uri.hasScheme) {
    if (uri.host.isEmpty) {
      return Uri(scheme: uri.scheme, path: uri.path).toString();
    }
    return Uri(
      scheme: uri.scheme,
      host: uri.host,
      port: uri.hasPort ? uri.port : null,
      path: uri.path,
    ).toString();
  }

  final scpStyle = RegExp(r'^[^@\s/:]+@([^:\s/]+):(.+)$').firstMatch(value);
  if (scpStyle != null) {
    return '***@${scpStyle.group(1)}:${scpStyle.group(2)}';
  }

  return value.split(RegExp(r'[?#]')).first;
}

String? _redactNullable(String? value) {
  return value == null ? null : redactCredentials(value);
}
