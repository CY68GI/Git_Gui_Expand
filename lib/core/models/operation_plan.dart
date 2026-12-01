import '../localization/localized_message.dart';
import 'git_remote.dart';
import 'operation_safety.dart';

class OperationOutcome {
  const OperationOutcome.success(this.message) : isSuccess = true;
  const OperationOutcome.failure(this.message) : isSuccess = false;

  final bool isSuccess;
  final LocalizedMessage message;
}

enum PlannedOperationKind {
  initializeRepository,
  cloneRepository,
  move,
  copy,
  rename,
  delete,
  clearGitMetadata,
  stageAll,
  unstageAll,
  commit,
  fetchCurrentRemote,
  fetchAllRemotes,
  pullFastForward,
  pushCurrentBranch,
  pushRemote,
  pushAllRemotes,
  addRemote,
  updateRemote,
  removeRemoteConfig,
  clearRemote,
  createBranch,
  switchBranch,
  renameBranch,
  deleteBranch,
  createStash,
  applyStash,
  popStash,
  dropStash,
}

class RemoteWriteTarget {
  RemoteWriteTarget({
    required this.remoteName,
    required String destination,
    required this.refName,
    required this.operation,
    this.force = false,
    this.replacesHistory = false,
  }) : destination = GitRemote.maskRemoteUrl(destination);

  final String remoteName;
  final String destination;
  final String refName;
  final String operation;
  final bool force;
  final bool replacesHistory;

  List<String> validationIssues() {
    return [
      if (remoteName.trim().isEmpty) 'Remote name is empty.',
      if (destination.trim().isEmpty) 'Remote destination is empty.',
      if (refName.trim().isEmpty) 'Remote ref is empty.',
      if (operation.trim().isEmpty) 'Remote operation is empty.',
    ];
  }

  Map<String, String> toLogDetails(String prefix) => {
    '${prefix}Remote': remoteName,
    '${prefix}Destination': destination,
    '${prefix}Ref': refName,
    '${prefix}Operation': operation,
    '${prefix}Force': '$force',
    '${prefix}ReplacesHistory': '$replacesHistory',
  };
}

class PlannedRepositoryOperation {
  const PlannedRepositoryOperation({
    required this.id,
    required this.kind,
    required this.title,
    required this.description,
    required this.run,
    this.isDangerous = false,
    this.isExclusive = false,
    this.strongConfirmationText,
    this.hazardId,
    this.remoteWriteTargets = const [],
    this.precondition,
    this.affectedPaths = const [],
  });

  final String id;
  final PlannedOperationKind kind;
  final LocalizedMessage title;
  final LocalizedMessage description;
  final bool isDangerous;
  final bool isExclusive;
  final String? strongConfirmationText;
  final String? hazardId;
  final List<RemoteWriteTarget> remoteWriteTargets;
  final OperationPrecondition? precondition;
  final List<String> affectedPaths;
  final Future<OperationOutcome> Function() run;

  bool get requiresStrongConfirmation =>
      isDangerous || strongConfirmationText != null;

  bool get requiresRemoteWriteConsent => const {
    PlannedOperationKind.pushCurrentBranch,
    PlannedOperationKind.pushRemote,
    PlannedOperationKind.pushAllRemotes,
    PlannedOperationKind.clearRemote,
  }.contains(kind);

  PlannedRepositoryOperation copyWith({
    String? id,
    LocalizedMessage? title,
    LocalizedMessage? description,
    bool? isDangerous,
    bool? isExclusive,
    String? strongConfirmationText,
    String? hazardId,
    List<RemoteWriteTarget>? remoteWriteTargets,
    OperationPrecondition? precondition,
    List<String>? affectedPaths,
    Future<OperationOutcome> Function()? run,
  }) {
    return PlannedRepositoryOperation(
      id: id ?? this.id,
      kind: kind,
      title: title ?? this.title,
      description: description ?? this.description,
      run: run ?? this.run,
      isDangerous: isDangerous ?? this.isDangerous,
      isExclusive: isExclusive ?? this.isExclusive,
      strongConfirmationText:
          strongConfirmationText ?? this.strongConfirmationText,
      hazardId: hazardId ?? this.hazardId,
      remoteWriteTargets: remoteWriteTargets ?? this.remoteWriteTargets,
      precondition: precondition ?? this.precondition,
      affectedPaths: affectedPaths ?? this.affectedPaths,
    );
  }
}

class OperationPlanProgress {
  const OperationPlanProgress({
    required this.step,
    required this.total,
    required this.title,
  });

  final int step;
  final int total;
  final LocalizedMessage title;
}

class OperationPlanResult {
  const OperationPlanResult({
    required this.isSuccess,
    required this.message,
    required this.completed,
    required this.total,
    required this.remaining,
    this.validation,
  });

  final bool isSuccess;
  final LocalizedMessage message;
  final int completed;
  final int total;
  final List<PlannedRepositoryOperation> remaining;
  final OperationValidationResult? validation;
}

abstract interface class OperationPlanHost {
  List<PlannedRepositoryOperation> get pendingOperations;
  bool get isBusy;
  bool get canExecutePlan;

  Future<OperationPlanResult> executePendingOperations({
    required bool confirmedDangerous,
    String? strongConfirmationText,
    void Function(OperationPlanProgress progress)? onProgress,
  });

  OperationOutcome removePendingOperation(String id);
  OperationOutcome clearPendingOperations();
  Future<void> recoverFromSafetyRejection();
}

abstract interface class RevisionedOperationPlanHost
    implements OperationPlanHost {
  String get pendingPlanRevision;

  void recordPlanConsentRejected({
    required String approvedPlanRevision,
    required String reason,
  });

  Future<OperationPlanResult> executeApprovedOperations({
    required bool confirmedDangerous,
    required String approvedPlanRevision,
    required Set<String> acknowledgedHazardIds,
    String? strongConfirmationText,
    void Function(OperationPlanProgress progress)? onProgress,
  });
}
