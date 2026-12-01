enum GitCapabilityMechanism {
  gitCommand,
  gitPlumbing,
  filesystemException,
  readOnlyGit,
  systemIntegration,
}

class GitNativeException {
  const GitNativeException({
    required this.id,
    required this.operationId,
    required this.mechanism,
    required this.reason,
    required this.sourceEvidence,
  });

  final String id;
  final String operationId;
  final GitCapabilityMechanism mechanism;
  final String reason;
  final String sourceEvidence;

  List<String> validationIssues() {
    return [
      if (id.trim().isEmpty) 'Exception id is empty.',
      if (operationId.trim().isEmpty) 'Exception operation is empty.',
      if (mechanism == GitCapabilityMechanism.gitCommand)
        'A Git command does not need a non-Git exception.',
      if (reason.trim().isEmpty) 'Exception reason is empty.',
      if (sourceEvidence.trim().isEmpty) 'Exception evidence is empty.',
    ];
  }
}

class GitCapabilityContract {
  const GitCapabilityContract({
    required this.id,
    required this.visibleEntryKey,
    required this.previewSurfaceKey,
    required this.unavailableReasonKey,
    required this.progressSurfaceKey,
    required this.outcomeSurfaceKey,
    required this.mechanism,
    required this.sourceEvidence,
    this.exceptionId,
  });

  final String id;
  final String visibleEntryKey;
  final String previewSurfaceKey;
  final String unavailableReasonKey;
  final String progressSurfaceKey;
  final String outcomeSurfaceKey;
  final GitCapabilityMechanism mechanism;
  final String sourceEvidence;
  final String? exceptionId;

  List<String> validationIssues() {
    return [
      if (id.trim().isEmpty) 'Capability id is empty.',
      if (visibleEntryKey.trim().isEmpty) 'Visible entry key is empty.',
      if (previewSurfaceKey.trim().isEmpty) 'Preview surface key is empty.',
      if (unavailableReasonKey.trim().isEmpty)
        'Unavailable reason key is empty.',
      if (progressSurfaceKey.trim().isEmpty) 'Progress surface key is empty.',
      if (outcomeSurfaceKey.trim().isEmpty) 'Outcome surface key is empty.',
      if (sourceEvidence.trim().isEmpty) 'Source evidence is empty.',
      if (mechanism == GitCapabilityMechanism.filesystemException &&
          (exceptionId == null || exceptionId!.trim().isEmpty))
        'Filesystem exception capability has no exception id.',
      if (mechanism == GitCapabilityMechanism.gitPlumbing &&
          (exceptionId == null || exceptionId!.trim().isEmpty))
        'Git plumbing capability has no exception id.',
    ];
  }
}

const String gitOperationPlanPreviewSurfaceKey =
    'dialog:operation-plan.preview';
const String gitOperationPlanProgressSurfaceKey =
    'dialog:operation-plan.progress';
const String gitOperationOutcomeSurfaceKey = 'ui:app-outcome';
const String _planPreview = gitOperationPlanPreviewSurfaceKey;
const String _planProgress = gitOperationPlanProgressSurfaceKey;
const String _outcome = gitOperationOutcomeSurfaceKey;
const String _busyReason = 'command:unavailable.busy';

const List<GitNativeException> gitNativeExceptionRegistry = [
  GitNativeException(
    id: 'git-copy-via-index',
    operationId: 'file.copy',
    mechanism: GitCapabilityMechanism.gitPlumbing,
    reason: 'Git has no native copy command; copy through Git index/plumbing.',
    sourceEvidence: 'copyPaths',
  ),
  GitNativeException(
    id: 'git-metadata-removal',
    operationId: 'repository.metadata-clear',
    mechanism: GitCapabilityMechanism.filesystemException,
    reason: 'Git has no command that removes its repository metadata.',
    sourceEvidence: 'clearRepositoryMetadata',
  ),
  GitNativeException(
    id: 'os-open-repository-directory',
    operationId: 'system.open-repository-directory',
    mechanism: GitCapabilityMechanism.systemIntegration,
    reason:
        'Opening a directory in the operating system is not a Git mutation.',
    sourceEvidence: 'openDirectory',
  ),
  GitNativeException(
    id: 'os-open-default-application',
    operationId: 'system.open-default-application',
    mechanism: GitCapabilityMechanism.systemIntegration,
    reason: 'Opening a file in its default application is not a Git mutation.',
    sourceEvidence: 'openFileWithDefaultApp',
  ),
  GitNativeException(
    id: 'portable-application-data',
    operationId: 'system.portable-application-data',
    mechanism: GitCapabilityMechanism.systemIntegration,
    reason:
        'Settings, logs, versions, updates, and runtimes belong to the app.',
    sourceEvidence: 'softwareDirectory',
  ),
];

const List<GitCapabilityContract> gitCapabilityCatalog = [
  GitCapabilityContract(
    id: 'repository.init',
    visibleEntryKey: 'entry:start.open-empty-folder',
    previewSurfaceKey: _planPreview,
    unavailableReasonKey: 'command:unavailable.repository-context',
    progressSurfaceKey: _planProgress,
    outcomeSurfaceKey: _outcome,
    mechanism: GitCapabilityMechanism.gitCommand,
    sourceEvidence: "'init'",
  ),
  GitCapabilityContract(
    id: 'repository.clone',
    visibleEntryKey: 'entry:start.clone-repository',
    previewSurfaceKey: _planPreview,
    unavailableReasonKey: 'command:unavailable.clone-destination',
    progressSurfaceKey: _planProgress,
    outcomeSurfaceKey: _outcome,
    mechanism: GitCapabilityMechanism.gitCommand,
    sourceEvidence: "'clone'",
  ),
  GitCapabilityContract(
    id: 'repository.metadata-clear',
    visibleEntryKey: 'entry:topbar.git-metadata',
    previewSurfaceKey: 'dialog:git-metadata-clear',
    unavailableReasonKey: 'command:unavailable.remote-present',
    progressSurfaceKey: _planProgress,
    outcomeSurfaceKey: _outcome,
    mechanism: GitCapabilityMechanism.filesystemException,
    sourceEvidence: 'clearRepositoryMetadata',
    exceptionId: 'git-metadata-removal',
  ),
  GitCapabilityContract(
    id: 'review.changes',
    visibleEntryKey: 'entry:commit.review-changes',
    previewSurfaceKey: 'git-review-panel',
    unavailableReasonKey: _busyReason,
    progressSurfaceKey: 'git-review-loading-files',
    outcomeSurfaceKey: 'git-review-files',
    mechanism: GitCapabilityMechanism.readOnlyGit,
    sourceEvidence: 'fileDiff',
  ),
  GitCapabilityContract(
    id: 'file.move',
    visibleEntryKey: 'entry:files.paste-selection',
    previewSurfaceKey: _planPreview,
    unavailableReasonKey: 'command:unavailable.selection-or-clipboard',
    progressSurfaceKey: _planProgress,
    outcomeSurfaceKey: _outcome,
    mechanism: GitCapabilityMechanism.gitCommand,
    sourceEvidence: "'mv'",
  ),
  GitCapabilityContract(
    id: 'file.copy',
    visibleEntryKey: 'entry:files.paste-selection',
    previewSurfaceKey: _planPreview,
    unavailableReasonKey: 'command:unavailable.selection-or-clipboard',
    progressSurfaceKey: _planProgress,
    outcomeSurfaceKey: _outcome,
    mechanism: GitCapabilityMechanism.gitPlumbing,
    sourceEvidence: 'copyPaths',
    exceptionId: 'git-copy-via-index',
  ),
  GitCapabilityContract(
    id: 'file.rename',
    visibleEntryKey: 'entry:files.rename-selection',
    previewSurfaceKey: _planPreview,
    unavailableReasonKey: 'command:unavailable.exactly-one-selection',
    progressSurfaceKey: _planProgress,
    outcomeSurfaceKey: _outcome,
    mechanism: GitCapabilityMechanism.gitCommand,
    sourceEvidence: 'renamePath',
  ),
  GitCapabilityContract(
    id: 'file.delete',
    visibleEntryKey: 'entry:files.delete-selection',
    previewSurfaceKey: _planPreview,
    unavailableReasonKey: 'command:unavailable.no-selection',
    progressSurfaceKey: _planProgress,
    outcomeSurfaceKey: _outcome,
    mechanism: GitCapabilityMechanism.gitCommand,
    sourceEvidence: 'deletePaths',
  ),
  GitCapabilityContract(
    id: 'index.stage-all',
    visibleEntryKey: 'entry:commit.stage-all',
    previewSurfaceKey: _planPreview,
    unavailableReasonKey: _busyReason,
    progressSurfaceKey: _planProgress,
    outcomeSurfaceKey: _outcome,
    mechanism: GitCapabilityMechanism.gitCommand,
    sourceEvidence: "'add', '-A'",
  ),
  GitCapabilityContract(
    id: 'index.unstage-all',
    visibleEntryKey: 'entry:commit.unstage-all',
    previewSurfaceKey: _planPreview,
    unavailableReasonKey: _busyReason,
    progressSurfaceKey: _planProgress,
    outcomeSurfaceKey: _outcome,
    mechanism: GitCapabilityMechanism.gitCommand,
    sourceEvidence: "'reset', '--'",
  ),
  GitCapabilityContract(
    id: 'commit.create',
    visibleEntryKey: 'entry:commit.add-to-plan',
    previewSurfaceKey: _planPreview,
    unavailableReasonKey: 'command:unavailable.commit-identity-or-selection',
    progressSurfaceKey: _planProgress,
    outcomeSurfaceKey: _outcome,
    mechanism: GitCapabilityMechanism.gitCommand,
    sourceEvidence: "'commit', '-m'",
  ),
  GitCapabilityContract(
    id: 'branch.create',
    visibleEntryKey: 'entry:branch-management.create',
    previewSurfaceKey: _planPreview,
    unavailableReasonKey: _busyReason,
    progressSurfaceKey: _planProgress,
    outcomeSurfaceKey: _outcome,
    mechanism: GitCapabilityMechanism.gitCommand,
    sourceEvidence: "'branch', '--'",
  ),
  GitCapabilityContract(
    id: 'branch.switch',
    visibleEntryKey: 'entry:branch-management.switch',
    previewSurfaceKey: _planPreview,
    unavailableReasonKey: _busyReason,
    progressSurfaceKey: _planProgress,
    outcomeSurfaceKey: _outcome,
    mechanism: GitCapabilityMechanism.gitCommand,
    sourceEvidence: 'switchBranch',
  ),
  GitCapabilityContract(
    id: 'branch.rename',
    visibleEntryKey: 'entry:branch-management.rename',
    previewSurfaceKey: _planPreview,
    unavailableReasonKey: _busyReason,
    progressSurfaceKey: _planProgress,
    outcomeSurfaceKey: _outcome,
    mechanism: GitCapabilityMechanism.gitCommand,
    sourceEvidence: "'branch', '-m'",
  ),
  GitCapabilityContract(
    id: 'branch.delete',
    visibleEntryKey: 'entry:branch-management.delete',
    previewSurfaceKey: _planPreview,
    unavailableReasonKey: _busyReason,
    progressSurfaceKey: _planProgress,
    outcomeSurfaceKey: _outcome,
    mechanism: GitCapabilityMechanism.gitCommand,
    sourceEvidence: "force ? '-D' : '-d'",
  ),
  GitCapabilityContract(
    id: 'stash.create',
    visibleEntryKey: 'entry:stash-management.create',
    previewSurfaceKey: _planPreview,
    unavailableReasonKey: _busyReason,
    progressSurfaceKey: _planProgress,
    outcomeSurfaceKey: _outcome,
    mechanism: GitCapabilityMechanism.gitCommand,
    sourceEvidence: "'stash', 'push'",
  ),
  GitCapabilityContract(
    id: 'stash.apply',
    visibleEntryKey: 'entry:stash-management.apply',
    previewSurfaceKey: _planPreview,
    unavailableReasonKey: _busyReason,
    progressSurfaceKey: _planProgress,
    outcomeSurfaceKey: _outcome,
    mechanism: GitCapabilityMechanism.gitCommand,
    sourceEvidence: "'stash', 'apply'",
  ),
  GitCapabilityContract(
    id: 'stash.pop',
    visibleEntryKey: 'entry:stash-management.pop',
    previewSurfaceKey: _planPreview,
    unavailableReasonKey: _busyReason,
    progressSurfaceKey: _planProgress,
    outcomeSurfaceKey: _outcome,
    mechanism: GitCapabilityMechanism.gitCommand,
    sourceEvidence: "'stash', 'pop'",
  ),
  GitCapabilityContract(
    id: 'stash.drop',
    visibleEntryKey: 'entry:stash-management.delete',
    previewSurfaceKey: _planPreview,
    unavailableReasonKey: _busyReason,
    progressSurfaceKey: _planProgress,
    outcomeSurfaceKey: _outcome,
    mechanism: GitCapabilityMechanism.gitCommand,
    sourceEvidence: "'stash', 'drop'",
  ),
  GitCapabilityContract(
    id: 'sync.fetch-current',
    visibleEntryKey: 'repository-sync-fetch-current',
    previewSurfaceKey: _planPreview,
    unavailableReasonKey: 'command:unavailable.upstream',
    progressSurfaceKey: _planProgress,
    outcomeSurfaceKey: _outcome,
    mechanism: GitCapabilityMechanism.gitCommand,
    sourceEvidence: "'fetch', '--prune'",
  ),
  GitCapabilityContract(
    id: 'sync.fetch-all',
    visibleEntryKey: 'repository-sync-fetch-all',
    previewSurfaceKey: _planPreview,
    unavailableReasonKey: 'command:unavailable.remotes',
    progressSurfaceKey: _planProgress,
    outcomeSurfaceKey: _outcome,
    mechanism: GitCapabilityMechanism.gitCommand,
    sourceEvidence: 'fetchRemote',
  ),
  GitCapabilityContract(
    id: 'sync.pull-fast-forward',
    visibleEntryKey: 'repository-sync-pull',
    previewSurfaceKey: _planPreview,
    unavailableReasonKey: 'command:unavailable.pull-preconditions',
    progressSurfaceKey: _planProgress,
    outcomeSurfaceKey: _outcome,
    mechanism: GitCapabilityMechanism.gitCommand,
    sourceEvidence: "'merge', '--ff-only'",
  ),
  GitCapabilityContract(
    id: 'push.current-branch',
    visibleEntryKey: 'entry:commit.push',
    previewSurfaceKey: _planPreview,
    unavailableReasonKey: _busyReason,
    progressSurfaceKey: _planProgress,
    outcomeSurfaceKey: _outcome,
    mechanism: GitCapabilityMechanism.gitCommand,
    sourceEvidence: "['push']",
  ),
  GitCapabilityContract(
    id: 'push.remote',
    visibleEntryKey: 'entry:remote-management.push',
    previewSurfaceKey: _planPreview,
    unavailableReasonKey: 'command:unavailable.remotes',
    progressSurfaceKey: _planProgress,
    outcomeSurfaceKey: _outcome,
    mechanism: GitCapabilityMechanism.gitCommand,
    sourceEvidence: "['push', remoteName, name]",
  ),
  GitCapabilityContract(
    id: 'push.all-remotes',
    visibleEntryKey: 'entry:remote-management.push-all',
    previewSurfaceKey: _planPreview,
    unavailableReasonKey: 'command:unavailable.remotes',
    progressSurfaceKey: _planProgress,
    outcomeSurfaceKey: _outcome,
    mechanism: GitCapabilityMechanism.gitCommand,
    sourceEvidence: 'pushToRemote',
  ),
  GitCapabilityContract(
    id: 'remote.add',
    visibleEntryKey: 'entry:remote-management.add',
    previewSurfaceKey: _planPreview,
    unavailableReasonKey: 'command:unavailable.remote-input',
    progressSurfaceKey: _planProgress,
    outcomeSurfaceKey: _outcome,
    mechanism: GitCapabilityMechanism.gitCommand,
    sourceEvidence: "'remote', 'add'",
  ),
  GitCapabilityContract(
    id: 'remote.update',
    visibleEntryKey: 'entry:remote-management.update',
    previewSurfaceKey: _planPreview,
    unavailableReasonKey: 'command:unavailable.remote-input',
    progressSurfaceKey: _planProgress,
    outcomeSurfaceKey: _outcome,
    mechanism: GitCapabilityMechanism.gitCommand,
    sourceEvidence: "'remote', 'set-url'",
  ),
  GitCapabilityContract(
    id: 'remote.remove',
    visibleEntryKey: 'entry:remote-management.remove',
    previewSurfaceKey: _planPreview,
    unavailableReasonKey: 'command:unavailable.remote',
    progressSurfaceKey: _planProgress,
    outcomeSurfaceKey: _outcome,
    mechanism: GitCapabilityMechanism.gitCommand,
    sourceEvidence: "'remote', 'remove'",
  ),
  GitCapabilityContract(
    id: 'remote.clear-history',
    visibleEntryKey: 'entry:remote-management.clear-history',
    previewSurfaceKey: _planPreview,
    unavailableReasonKey: 'command:unavailable.remote-clear-preconditions',
    progressSurfaceKey: _planProgress,
    outcomeSurfaceKey: _outcome,
    mechanism: GitCapabilityMechanism.gitCommand,
    sourceEvidence: 'clearRemote',
  ),
];

GitCapabilityContract gitCapabilityById(String id) {
  return gitCapabilityCatalog.firstWhere(
    (capability) => capability.id == id,
    orElse: () => throw ArgumentError.value(id, 'id', 'Unknown Git capability'),
  );
}
