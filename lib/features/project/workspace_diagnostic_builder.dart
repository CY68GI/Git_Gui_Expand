import '../../core/constants/app_info.dart';
import '../../core/localization/app_localizations.dart';
import '../../core/models/workspace_diagnostic_snapshot.dart';
import '../repository/repository_controller.dart';
import '../review/git_review_controller.dart';
import 'project_commands.dart';

/// Projects live workspace state into the safe, immutable diagnostic model.
///
/// Raw error text, Git output, logs, environment variables, and clipboard data
/// are deliberately not accepted by this boundary.
WorkspaceDiagnosticSnapshot buildWorkspaceDiagnosticSnapshot({
  required RepositoryController controller,
  required GitReviewController? reviewController,
  required bool reviewVisible,
  required ProjectCommandAvailability Function(ProjectCommandId commandId)
  commandAvailability,
  required AppLocalizations localizations,
}) {
  final remotes = [
    for (final remote in controller.remotes)
      DiagnosticRemote(name: remote.name, url: remote.effectiveUrl),
  ];
  final syncState = controller.syncState;
  final commands = <DiagnosticCommandAvailability>[];
  for (final definition in ProjectCommandDefinition.all) {
    final availability = commandAvailability(definition.id);
    final reason = availability.reason;
    final reasonKey = reason == null
        ? null
        : projectCommandRejectionMessageKey(definition.id, reason);
    commands.add(
      DiagnosticCommandAvailability(
        commandId: definition.commandId,
        isAvailable: availability.isAvailable,
        reasonCode: reason?.name,
        reasonText: reasonKey == null ? null : localizations.tr(reasonKey),
      ),
    );
  }

  final pendingOperations = <DiagnosticPendingOperation>[];
  for (final operation in controller.pendingOperations) {
    pendingOperations.add(
      DiagnosticPendingOperation(
        id: operation.id,
        kind: operation.kind,
        title: operation.title.resolve(localizations),
        description: operation.description.resolve(localizations),
        isDangerous: operation.isDangerous,
        hazardId: operation.hazardId,
        affectedPaths: operation.affectedPaths,
        remoteWriteTargets: [
          for (final target in operation.remoteWriteTargets)
            DiagnosticRemoteWriteTarget(
              remoteName: target.remoteName,
              destination: target.destination,
              refName: target.refName,
              operation: target.operation,
              force: target.force,
              replacesHistory: target.replacesHistory,
            ),
        ],
      ),
    );
  }

  DiagnosticExplorerPanel panel(
    ExplorerSide side,
    ExplorerPanelState panelState,
  ) {
    return DiagnosticExplorerPanel(
      side: side.name,
      relativePath: panelState.relativePath,
      entryCount: panelState.entries.length,
      selectedPaths: panelState.selectedPaths.toList(growable: false),
      isLoading: panelState.isLoading,
      hasError: panelState.error != null,
    );
  }

  return WorkspaceDiagnosticSnapshot(
    appVersion: AppInfo.version,
    repository: DiagnosticRepositoryContext(
      isOpen: controller.hasRepository,
      displayName: controller.projectName ?? '',
      localPath: controller.repositoryPath ?? '',
      branch: controller.branch,
      hasUpstream: syncState?.hasUpstream ?? false,
      syncKind: syncState?.kind.name ?? 'unknown',
      syncRelation: syncState?.relation.name ?? 'unknown',
      ahead: syncState?.ahead ?? 0,
      behind: syncState?.behind ?? 0,
      worktreeClean:
          syncState?.worktreeClean ?? controller.changedFiles.isEmpty,
      changedFileCount: controller.changedFiles.length,
      remotes: remotes,
    ),
    explorer: DiagnosticExplorerContext(
      activeSide: controller.activeSide.name,
      left: panel(ExplorerSide.left, controller.leftPanel),
      right: panel(ExplorerSide.right, controller.rightPanel),
    ),
    commands: commands,
    pendingOperations: pendingOperations,
    state: DiagnosticWorkspaceState(
      isInitializing: controller.isInitializing,
      isBusy: controller.isBusy,
      isExecutingPlan: controller.isExecutingPlan,
      planCurrentStep: controller.planCurrentStep,
      planTotalSteps: controller.pendingOperations.length,
      hasWorkspaceError: controller.fatalError != null,
      reviewVisible: reviewVisible,
      reviewLoading: reviewController?.isLoading ?? false,
      reviewHasError:
          reviewController?.filesError != null ||
          reviewController?.diffError != null,
    ),
  );
}
