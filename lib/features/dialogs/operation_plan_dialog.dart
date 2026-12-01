import 'package:flutter/material.dart';

import '../../core/accessibility/accessible_control_semantics.dart';
import '../../core/accessibility/accessible_identities.dart';
import '../../core/localization/app_localizations.dart';
import '../../core/localization/localized_message.dart';
import '../../core/localization/runtime_messages.dart';
import '../../core/models/git_capability_contract.dart';
import '../../core/models/operation_plan.dart';
import '../../core/models/operation_safety.dart';

const operationPlanValidationLiveRegionKey = ValueKey<String>(
  'operation-plan-validation-live-region',
);
const operationPlanProgressLiveRegionKey = ValueKey<String>(
  'operation-plan-progress-live-region',
);
const operationPlanResultLiveRegionKey = ValueKey<String>(
  'operation-plan-result-live-region',
);

class OperationPlanDialog extends StatefulWidget {
  const OperationPlanDialog({super.key, required this.planHost});

  final OperationPlanHost planHost;

  @override
  State<OperationPlanDialog> createState() => _OperationPlanDialogState();
}

class _OperationPlanDialogState extends State<OperationPlanDialog> {
  final TextEditingController _confirmationController = TextEditingController();
  final Set<String> _acknowledgedHazardIds = {};
  bool _executing = false;
  LocalizedMessage? _validationMessage;
  OperationPlanResult? _result;
  int _currentStep = 0;
  int _totalSteps = 0;
  LocalizedMessage? _currentTitle;
  bool _approvalSubmitted = false;
  bool _allowPop = false;
  String? _displayedPlanRevision;

  @override
  void initState() {
    super.initState();
    final host = widget.planHost;
    if (host is RevisionedOperationPlanHost) {
      _displayedPlanRevision = host.pendingPlanRevision;
    }
  }

  @override
  void dispose() {
    _confirmationController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    final l10n = context.l10n;
    final operations = widget.planHost.pendingOperations;
    final dangerous = operations
        .where((operation) => operation.isDangerous)
        .toList();
    final strongOperation = operations
        .where((operation) => operation.strongConfirmationText != null)
        .firstOrNull;
    final hasMissingRemoteTargets = operations.any(
      (operation) =>
          operation.requiresRemoteWriteConsent &&
          (operation.remoteWriteTargets.isEmpty ||
              operation.remoteWriteTargets.any(
                (target) => target.validationIssues().isNotEmpty,
              )),
    );
    final screen = MediaQuery.sizeOf(context);

    return PopScope<void>(
      canPop: _allowPop,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop && !_executing) {
          _requestClose();
        }
      },
      child: AlertDialog(
        key: const ValueKey(gitOperationPlanPreviewSurfaceKey),
        clipBehavior: Clip.antiAlias,
        contentPadding: EdgeInsets.zero,
        titlePadding: EdgeInsets.zero,
        actionsPadding: const EdgeInsets.fromLTRB(20, 12, 20, 16),
        content: SizedBox(
          width: 780,
          height: (screen.height * 0.72).clamp(420.0, 680.0),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Container(
                padding: const EdgeInsets.fromLTRB(22, 18, 18, 16),
                decoration: BoxDecoration(
                  color: colors.primary.withValues(alpha: 0.07),
                  border: Border(
                    bottom: BorderSide(color: colors.outlineVariant),
                  ),
                ),
                child: Row(
                  children: [
                    Container(
                      width: 42,
                      height: 42,
                      decoration: BoxDecoration(
                        color: colors.primary.withValues(alpha: 0.12),
                        borderRadius: BorderRadius.circular(11),
                      ),
                      child: Icon(
                        Icons.playlist_add_check_circle_outlined,
                        color: colors.primary,
                        size: 23,
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            _executing
                                ? l10n.tr('executingStepByStep')
                                : l10n.tr('pendingOperationPlan'),
                            style: const TextStyle(
                              fontSize: 18,
                              fontWeight: FontWeight.w800,
                            ),
                          ),
                          const SizedBox(height: 3),
                          Text(
                            operations.isEmpty
                                ? l10n.tr('noPendingSteps')
                                : l10n.tr(
                                    'stepsTheRepositoryIsUnchangedUntilConfirmation',
                                    {'count': operations.length},
                                  ),
                            style: TextStyle(
                              fontSize: 12.5,
                              height: 1.35,
                              color: colors.onSurfaceVariant,
                            ),
                          ),
                        ],
                      ),
                    ),
                    if (operations.isNotEmpty)
                      _CountBadge(
                        text: l10n.tr('stepsCount', {
                          'count': operations.length,
                        }),
                      ),
                  ],
                ),
              ),
              if (_executing)
                LinearProgressIndicator(
                  key: const ValueKey(gitOperationPlanProgressSurfaceKey),
                  value: operations.isEmpty
                      ? null
                      : (_currentStep / _totalSteps).clamp(0.0, 1.0),
                  minHeight: 3,
                ),
              Expanded(
                child: operations.isEmpty
                    ? _buildEmptyOrResult(context)
                    : ListView(
                        padding: const EdgeInsets.fromLTRB(20, 16, 20, 12),
                        children: [
                          if (_executing) ...[
                            _ProgressBanner(
                              step: _currentStep,
                              title: _currentTitle,
                            ),
                            const SizedBox(height: 12),
                          ],
                          if (_result != null) ...[
                            _ResultBanner(
                              result: _result!,
                              onRecover: _recoverFromSafetyRejection,
                            ),
                            const SizedBox(height: 12),
                          ],
                          for (
                            var index = 0;
                            index < operations.length;
                            index++
                          )
                            _OperationCard(
                              index: index,
                              operation: operations[index],
                              executing: _executing,
                              onRemove: () =>
                                  _removeOperation(operations[index]),
                            ),
                          if (dangerous.isNotEmpty) ...[
                            const SizedBox(height: 8),
                            _DangerConfirmation(
                              operations: dangerous,
                              confirmationController: _confirmationController,
                              strongOperation: strongOperation,
                              acknowledgedHazardIds: _acknowledgedHazardIds,
                              enabled: !_executing,
                              onHazardChanged: (hazardId, value) {
                                setState(() {
                                  if (value) {
                                    _acknowledgedHazardIds.add(hazardId);
                                  } else {
                                    _acknowledgedHazardIds.remove(hazardId);
                                  }
                                  _validationMessage = null;
                                });
                              },
                            ),
                          ],
                          if (hasMissingRemoteTargets) ...[
                            const SizedBox(height: 10),
                            Text(
                              l10n.tr('planRemoteWriteTargetsMissing'),
                              style: TextStyle(
                                fontSize: 12.5,
                                fontWeight: FontWeight.w700,
                                color: colors.error,
                              ),
                            ),
                          ],
                          if (_validationMessage != null) ...[
                            const SizedBox(height: 10),
                            Semantics(
                              key: operationPlanValidationLiveRegionKey,
                              container: true,
                              liveRegion: true,
                              label: _validationMessage!.resolve(l10n),
                              child: ExcludeSemantics(
                                child: Text(
                                  _validationMessage!.resolve(l10n),
                                  style: TextStyle(
                                    fontSize: 12.5,
                                    fontWeight: FontWeight.w600,
                                    color: colors.error,
                                  ),
                                ),
                              ),
                            ),
                          ],
                        ],
                      ),
              ),
            ],
          ),
        ),
        actions: [
          if (!_executing && operations.isNotEmpty)
            AccessibleControlSemantics(
              identifier: AccessibleIdentities.dialogAction(
                'operation-plan',
                'clear',
              ),
              label: l10n.tr('clearPlan'),
              onTap: _clearPlan,
              child: TextButton.icon(
                onPressed: _clearPlan,
                icon: const Icon(Icons.delete_sweep_outlined, size: 18),
                label: Text(l10n.tr('clearPlan')),
              ),
            ),
          AccessibleControlSemantics(
            identifier: AccessibleIdentities.dialogAction(
              'operation-plan',
              'close',
            ),
            label: _result?.isSuccess == true
                ? l10n.tr('done')
                : l10n.tr('close'),
            enabled: !_executing,
            onTap: _requestClose,
            child: TextButton(
              onPressed: _executing ? null : _requestClose,
              child: Text(
                _result?.isSuccess == true ? l10n.tr('done') : l10n.tr('close'),
              ),
            ),
          ),
          if (operations.isNotEmpty)
            AccessibleControlSemantics(
              identifier: AccessibleIdentities.operationPlanAction('execute'),
              label: _executing
                  ? l10n.tr('executing')
                  : l10n.tr('confirmAndExecute'),
              enabled: !_executing && !hasMissingRemoteTargets,
              hint: hasMissingRemoteTargets
                  ? l10n.tr('planRemoteWriteTargetsMissing')
                  : null,
              onTap: _execute,
              child: FilledButton.icon(
                key: const Key('operation-plan-execute'),
                onPressed: _executing || hasMissingRemoteTargets
                    ? null
                    : _execute,
                icon: _executing
                    ? SizedBox(
                        width: 16,
                        height: 16,
                        child: CircularProgressIndicator(
                          strokeWidth: 2,
                          color: colors.onPrimary,
                        ),
                      )
                    : const Icon(Icons.play_arrow_rounded, size: 19),
                label: Text(
                  _executing
                      ? l10n.tr('executing')
                      : l10n.tr('confirmAndExecute'),
                ),
                style: FilledButton.styleFrom(
                  backgroundColor: dangerous.isEmpty ? null : colors.error,
                  foregroundColor: dangerous.isEmpty ? null : colors.onError,
                ),
              ),
            ),
        ],
      ),
    );
  }

  void _requestClose() {
    if (_allowPop || _executing) return;
    final host = widget.planHost;
    if (!_approvalSubmitted &&
        _result == null &&
        host.pendingOperations.isNotEmpty &&
        host is RevisionedOperationPlanHost) {
      host.recordPlanConsentRejected(
        approvedPlanRevision: host.pendingPlanRevision,
        reason: 'dialog-closed-before-execution',
      );
    }
    setState(() {
      _allowPop = true;
    });
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) {
        Navigator.of(context).pop();
      }
    });
  }

  Widget _buildEmptyOrResult(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    final l10n = context.l10n;
    final result = _result;
    if (result != null) {
      final resultTitle = result.isSuccess
          ? l10n.tr('executionComplete')
          : l10n.tr('executionIncomplete');
      final resultMessage = result.message.resolve(l10n);
      return Center(
        child: Padding(
          padding: const EdgeInsets.all(28),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(
                result.isSuccess
                    ? Icons.check_circle_rounded
                    : Icons.error_rounded,
                size: 48,
                color: result.isSuccess ? colors.primary : colors.error,
              ),
              const SizedBox(height: 14),
              Semantics(
                key: operationPlanResultLiveRegionKey,
                container: true,
                liveRegion: true,
                label: '$resultTitle\n$resultMessage',
                child: ExcludeSemantics(
                  child: Column(
                    children: [
                      Text(
                        resultTitle,
                        style: const TextStyle(
                          fontSize: 17,
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                      const SizedBox(height: 8),
                      SelectableText(
                        resultMessage,
                        textAlign: TextAlign.center,
                        style: TextStyle(
                          fontSize: 13,
                          height: 1.5,
                          color: colors.onSurfaceVariant,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ],
          ),
        ),
      );
    }
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(30),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(Icons.playlist_add_rounded, size: 46, color: colors.outline),
            const SizedBox(height: 12),
            Text(
              l10n.tr('noPendingOperations'),
              style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w700),
            ),
            const SizedBox(height: 6),
            Text(
              l10n.tr(
                'chooseActionsInTheExplorerCommitAreaOrRemoteManagerTheyAppearHereFirst',
              ),
              textAlign: TextAlign.center,
              style: TextStyle(
                fontSize: 12.5,
                height: 1.45,
                color: colors.onSurfaceVariant,
              ),
            ),
          ],
        ),
      ),
    );
  }

  void _removeOperation(PlannedRepositoryOperation operation) {
    final outcome = widget.planHost.removePendingOperation(operation.id);
    setState(() {
      if (outcome.isSuccess) {
        _acknowledgedHazardIds.clear();
        _confirmationController.clear();
        final host = widget.planHost;
        if (host is RevisionedOperationPlanHost) {
          _displayedPlanRevision = host.pendingPlanRevision;
        }
      }
      _validationMessage = outcome.isSuccess ? null : outcome.message;
    });
  }

  void _clearPlan() {
    final outcome = widget.planHost.clearPendingOperations();
    setState(() {
      _result = null;
      _acknowledgedHazardIds.clear();
      _confirmationController.clear();
      final host = widget.planHost;
      if (host is RevisionedOperationPlanHost) {
        _displayedPlanRevision = host.pendingPlanRevision;
      }
      _validationMessage = outcome.isSuccess ? null : outcome.message;
    });
  }

  Future<void> _recoverFromSafetyRejection() async {
    await widget.planHost.recoverFromSafetyRejection();
    if (!mounted) return;
    setState(() {
      _result = null;
      _acknowledgedHazardIds.clear();
      _confirmationController.clear();
      final host = widget.planHost;
      if (host is RevisionedOperationPlanHost) {
        _displayedPlanRevision = host.pendingPlanRevision;
      }
      _validationMessage = null;
    });
  }

  Future<void> _execute() async {
    final host = widget.planHost;
    if (host is RevisionedOperationPlanHost) {
      final currentRevision = host.pendingPlanRevision;
      if (_displayedPlanRevision != currentRevision) {
        setState(() {
          _displayedPlanRevision = currentRevision;
          _acknowledgedHazardIds.clear();
          _confirmationController.clear();
          _validationMessage = RuntimeMessages.messageFor('planStateChanged');
        });
        return;
      }
    }
    final operations = widget.planHost.pendingOperations;
    final strongOperation = operations
        .where((operation) => operation.strongConfirmationText != null)
        .firstOrNull;
    final dangerousOperations = operations
        .where((operation) => operation.isDangerous)
        .toList(growable: false);
    final missingHazards = dangerousOperations.any(
      (operation) =>
          operation.hazardId == null ||
          !_acknowledgedHazardIds.contains(operation.hazardId),
    );
    if (missingHazards) {
      setState(() {
        _validationMessage = RuntimeMessages.messageFor(
          'selectTheDangerousOperationConfirmationFirst',
        );
      });
      return;
    }
    if (strongOperation != null &&
        _confirmationController.text.trim() !=
            strongOperation.strongConfirmationText) {
      setState(() {
        _validationMessage = RuntimeMessages.messageFor(
          'enterProjectBranchToConfirmAgain',
          parameters: {'confirmation': strongOperation.strongConfirmationText},
        );
      });
      return;
    }

    setState(() {
      _executing = true;
      _approvalSubmitted = true;
      _result = null;
      _validationMessage = null;
      _currentStep = 0;
      _totalSteps = operations.length;
      _currentTitle = null;
    });
    final result = host is RevisionedOperationPlanHost
        ? await host.executeApprovedOperations(
            confirmedDangerous: true,
            approvedPlanRevision: host.pendingPlanRevision,
            acknowledgedHazardIds: Set.unmodifiable(_acknowledgedHazardIds),
            strongConfirmationText: _confirmationController.text.trim(),
            onProgress: (progress) {
              if (!mounted) return;
              setState(() {
                _currentStep = progress.step;
                _currentTitle = progress.title;
              });
            },
          )
        : await host.executePendingOperations(
            confirmedDangerous: dangerousOperations.every(
              (operation) =>
                  _acknowledgedHazardIds.contains(operation.hazardId),
            ),
            strongConfirmationText: _confirmationController.text.trim(),
            onProgress: (progress) {
              if (!mounted) return;
              setState(() {
                _currentStep = progress.step;
                _currentTitle = progress.title;
              });
            },
          );
    if (!mounted) return;
    setState(() {
      _executing = false;
      _result = result;
      _acknowledgedHazardIds.clear();
      _confirmationController.clear();
      if (host is RevisionedOperationPlanHost) {
        _displayedPlanRevision = host.pendingPlanRevision;
      }
    });
  }
}

class _OperationCard extends StatelessWidget {
  const _OperationCard({
    required this.index,
    required this.operation,
    required this.executing,
    required this.onRemove,
  });

  final int index;
  final PlannedRepositoryOperation operation;
  final bool executing;
  final VoidCallback onRemove;

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    final color = operation.isDangerous ? colors.error : colors.primary;
    return Container(
      margin: const EdgeInsets.only(bottom: 10),
      padding: const EdgeInsets.fromLTRB(13, 12, 8, 12),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.045),
        borderRadius: BorderRadius.circular(10),
        border: Border.all(color: color.withValues(alpha: 0.22)),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            width: 27,
            height: 27,
            alignment: Alignment.center,
            decoration: BoxDecoration(
              color: color.withValues(alpha: 0.12),
              shape: BoxShape.circle,
            ),
            child: Text(
              '${index + 1}',
              style: TextStyle(
                color: color,
                fontSize: 12,
                fontWeight: FontWeight.w800,
              ),
            ),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Flexible(
                      child: Text(
                        operation.title.resolve(context.l10n),
                        style: const TextStyle(
                          fontSize: 13.5,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ),
                    const SizedBox(width: 8),
                    _OperationTag(
                      label: _kindLabel(context, operation.kind),
                      dangerous: operation.isDangerous,
                    ),
                  ],
                ),
                const SizedBox(height: 5),
                Text(
                  operation.description.resolve(context.l10n),
                  style: TextStyle(
                    fontSize: 12.5,
                    height: 1.45,
                    color: colors.onSurfaceVariant,
                  ),
                ),
                for (final target in operation.remoteWriteTargets) ...[
                  const SizedBox(height: 7),
                  Container(
                    key: ValueKey(
                      'remote-write-target:${operation.id}:${target.remoteName}:${target.refName}',
                    ),
                    padding: const EdgeInsets.symmetric(
                      horizontal: 9,
                      vertical: 7,
                    ),
                    decoration: BoxDecoration(
                      color: colors.surfaceContainer,
                      borderRadius: BorderRadius.circular(7),
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          '${context.l10n.tr('remote')}: ${target.remoteName} · '
                          '${context.l10n.tr('remoteRef')}: ${target.refName}',
                          style: const TextStyle(
                            fontSize: 11.5,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                        const SizedBox(height: 2),
                        Text(
                          '${context.l10n.tr('remoteWriteOperation')}: '
                          '${_kindLabel(context, operation.kind)} '
                          '(${target.operation})',
                          style: const TextStyle(fontSize: 11),
                        ),
                        const SizedBox(height: 2),
                        Text(
                          target.destination,
                          style: TextStyle(
                            fontSize: 11,
                            color: colors.onSurfaceVariant,
                          ),
                        ),
                        if (target.force || target.replacesHistory) ...[
                          const SizedBox(height: 3),
                          Text(
                            [
                              context.l10n.tr('dangerous'),
                              if (target.force)
                                context.l10n.tr('remoteWriteForce'),
                              if (target.replacesHistory)
                                context.l10n.tr(
                                  'remoteWriteHistoryReplacement',
                                ),
                            ].join(' · '),
                            style: TextStyle(
                              fontSize: 10.5,
                              fontWeight: FontWeight.w800,
                              color: colors.error,
                            ),
                          ),
                        ],
                      ],
                    ),
                  ),
                ],
              ],
            ),
          ),
          AccessibleControlSemantics(
            identifier: AccessibleIdentities.operationPlanAction(
              'remove:${operation.id}',
            ),
            label: context.l10n.tr('removeFromPlan'),
            enabled: !executing,
            onTap: onRemove,
            child: IconButton(
              key: ValueKey('operation-plan-remove:${operation.id}'),
              onPressed: executing ? null : onRemove,
              tooltip: context.l10n.tr('removeFromPlan'),
              icon: const Icon(Icons.remove_circle_outline_rounded, size: 19),
            ),
          ),
        ],
      ),
    );
  }

  String _kindLabel(BuildContext context, PlannedOperationKind kind) {
    final key = switch (kind) {
      PlannedOperationKind.initializeRepository => 'planKindInitialize',
      PlannedOperationKind.cloneRepository => 'planKindClone',
      PlannedOperationKind.move => 'planKindMove',
      PlannedOperationKind.copy => 'planKindCopy',
      PlannedOperationKind.rename => 'planKindRename',
      PlannedOperationKind.delete => 'planKindDelete',
      PlannedOperationKind.clearGitMetadata => 'planKindClearGitMetadata',
      PlannedOperationKind.stageAll => 'planKindStageAll',
      PlannedOperationKind.unstageAll => 'planKindUnstageAll',
      PlannedOperationKind.commit => 'planKindCommit',
      PlannedOperationKind.fetchCurrentRemote => 'planKindFetchCurrent',
      PlannedOperationKind.fetchAllRemotes => 'planKindFetchAll',
      PlannedOperationKind.pullFastForward => 'planKindPull',
      PlannedOperationKind.pushCurrentBranch => 'planKindPush',
      PlannedOperationKind.pushRemote => 'planKindPush',
      PlannedOperationKind.pushAllRemotes => 'planKindPushAll',
      PlannedOperationKind.addRemote => 'planKindAddRemote',
      PlannedOperationKind.updateRemote => 'planKindUpdateRemote',
      PlannedOperationKind.removeRemoteConfig => 'planKindRemoveRemote',
      PlannedOperationKind.clearRemote => 'planKindClearRemote',
      PlannedOperationKind.createBranch => 'planKindCreateBranch',
      PlannedOperationKind.switchBranch => 'planKindSwitchBranch',
      PlannedOperationKind.renameBranch => 'planKindRenameBranch',
      PlannedOperationKind.deleteBranch => 'planKindDeleteBranch',
      PlannedOperationKind.createStash => 'planKindCreateStash',
      PlannedOperationKind.applyStash => 'planKindApplyStash',
      PlannedOperationKind.popStash => 'planKindPopStash',
      PlannedOperationKind.dropStash => 'planKindDropStash',
    };
    return context.l10n.tr(key);
  }
}

class _DangerConfirmation extends StatelessWidget {
  const _DangerConfirmation({
    required this.operations,
    required this.confirmationController,
    required this.strongOperation,
    required this.acknowledgedHazardIds,
    required this.enabled,
    required this.onHazardChanged,
  });

  final List<PlannedRepositoryOperation> operations;
  final TextEditingController confirmationController;
  final PlannedRepositoryOperation? strongOperation;
  final Set<String> acknowledgedHazardIds;
  final bool enabled;
  final void Function(String hazardId, bool value) onHazardChanged;

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    final confirmationText = strongOperation?.strongConfirmationText;
    final l10n = context.l10n;
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: colors.error.withValues(alpha: 0.07),
        borderRadius: BorderRadius.circular(10),
        border: Border.all(color: colors.error.withValues(alpha: 0.3)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              Icon(Icons.warning_amber_rounded, color: colors.error, size: 21),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  l10n.tr('confirmDangerousOperations'),
                  style: TextStyle(
                    fontSize: 14,
                    fontWeight: FontWeight.w800,
                    color: colors.error,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 7),
          Text(
            l10n.tr(
              'thisPlanIncludesDangerousStepsFileDeletionCannotBeUndoneHereRemoteResetKeepsOnlyOneEmptyCommit',
              {'count': operations.length},
            ),
            style: TextStyle(
              fontSize: 12.5,
              height: 1.45,
              color: colors.onSurface,
            ),
          ),
          if (confirmationText != null) ...[
            const SizedBox(height: 12),
            TextField(
              controller: confirmationController,
              enabled: enabled,
              decoration: InputDecoration(
                labelText: l10n.tr('enterProjectBranchToConfirm', {
                  'confirmation': confirmationText,
                }),
                hintText: confirmationText,
              ),
              style: const TextStyle(fontSize: 13),
            ),
          ],
          const SizedBox(height: 8),
          for (final operation in operations)
            Material(
              type: MaterialType.transparency,
              child: Semantics(
                key: ValueKey(
                  'hazard-semantics:${operation.hazardId ?? operation.id}',
                ),
                identifier: AccessibleIdentities.operationPlanAction(
                  'hazard:${operation.hazardId ?? operation.id}',
                ),
                container: true,
                checked:
                    operation.hazardId != null &&
                    acknowledgedHazardIds.contains(operation.hazardId),
                enabled: enabled && operation.hazardId != null,
                label: operation.title.resolve(l10n),
                onTap: enabled && operation.hazardId != null
                    ? () => onHazardChanged(
                        operation.hazardId!,
                        !acknowledgedHazardIds.contains(operation.hazardId),
                      )
                    : null,
                excludeSemantics: true,
                child: CheckboxListTile(
                  key: ValueKey('hazard:${operation.hazardId ?? operation.id}'),
                  value:
                      operation.hazardId != null &&
                      acknowledgedHazardIds.contains(operation.hazardId),
                  onChanged: enabled && operation.hazardId != null
                      ? (value) =>
                            onHazardChanged(operation.hazardId!, value ?? false)
                      : null,
                  dense: true,
                  contentPadding: EdgeInsets.zero,
                  controlAffinity: ListTileControlAffinity.leading,
                  title: Text(
                    operation.title.resolve(l10n),
                    style: const TextStyle(
                      fontSize: 12.5,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ),
              ),
            ),
        ],
      ),
    );
  }
}

class _ProgressBanner extends StatelessWidget {
  const _ProgressBanner({required this.step, required this.title});

  final int step;
  final LocalizedMessage? title;

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    final message = context.l10n.tr('step', {
      'step': step,
      'title':
          title?.resolve(context.l10n) ?? context.l10n.tr('preparingToExecute'),
    });
    return Semantics(
      key: operationPlanProgressLiveRegionKey,
      container: true,
      liveRegion: true,
      label: message,
      child: ExcludeSemantics(
        child: Container(
          padding: const EdgeInsets.all(12),
          decoration: BoxDecoration(
            color: colors.primary.withValues(alpha: 0.08),
            borderRadius: BorderRadius.circular(9),
          ),
          child: Row(
            children: [
              const SizedBox(
                width: 17,
                height: 17,
                child: CircularProgressIndicator(strokeWidth: 2),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Text(
                  message,
                  style: const TextStyle(
                    fontSize: 13,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _ResultBanner extends StatelessWidget {
  const _ResultBanner({required this.result, required this.onRecover});

  final OperationPlanResult result;
  final VoidCallback onRecover;

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    final color = result.isSuccess ? colors.primary : colors.error;
    final resultTitle = result.isSuccess
        ? context.l10n.tr('executionComplete')
        : context.l10n.tr('executionIncomplete');
    final resultMessage = result.message.resolve(context.l10n);
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.08),
        borderRadius: BorderRadius.circular(9),
        border: Border.all(color: color.withValues(alpha: 0.2)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Semantics(
            key: operationPlanResultLiveRegionKey,
            container: true,
            liveRegion: true,
            label: '$resultTitle\n$resultMessage',
            child: ExcludeSemantics(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  if (result.validation?.isSuccess == false) ...[
                    Text(
                      context.l10n.tr('stateChangedBeforeExecution'),
                      style: TextStyle(
                        color: color,
                        fontSize: 13,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                    const SizedBox(height: 5),
                  ],
                  SelectableText(
                    resultMessage,
                    style: TextStyle(
                      fontSize: 12.5,
                      height: 1.45,
                      color: color,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ],
              ),
            ),
          ),
          if (result.validation?.isSuccess == false)
            _SafetyDriftDetails(validation: result.validation!),
          if (result.validation?.isSuccess == false) ...[
            const SizedBox(height: 9),
            AccessibleControlSemantics(
              identifier: AccessibleIdentities.operationPlanAction('recover'),
              label: context.l10n.tr('refreshRepositoryAndRebuildPlan'),
              onTap: onRecover,
              child: OutlinedButton.icon(
                onPressed: onRecover,
                icon: const Icon(Icons.refresh_rounded, size: 17),
                label: Text(context.l10n.tr('refreshRepositoryAndRebuildPlan')),
              ),
            ),
          ],
        ],
      ),
    );
  }
}

class _SafetyDriftDetails extends StatelessWidget {
  const _SafetyDriftDetails({required this.validation});

  final OperationValidationResult validation;

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    final l10n = context.l10n;
    return Container(
      margin: const EdgeInsets.only(top: 10),
      padding: const EdgeInsets.all(11),
      decoration: BoxDecoration(
        color: colors.error.withValues(alpha: 0.06),
        borderRadius: BorderRadius.circular(8),
        border: Border.all(color: colors.error.withValues(alpha: 0.2)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            l10n.tr('stateChangeDetails'),
            style: TextStyle(
              color: colors.error,
              fontSize: 12,
              fontWeight: FontWeight.w800,
            ),
          ),
          const SizedBox(height: 6),
          for (final drift in validation.drifts)
            Padding(
              padding: const EdgeInsets.only(bottom: 4),
              child: SelectableText(
                '${_driftLabel(context, drift.kind)}: '
                '${drift.expected} -> ${drift.actual}',
                style: const TextStyle(fontSize: 11.5, height: 1.4),
              ),
            ),
        ],
      ),
    );
  }

  String _driftLabel(BuildContext context, OperationDriftKind kind) {
    final key = switch (kind) {
      OperationDriftKind.repositoryRoot => 'driftRepositoryRoot',
      OperationDriftKind.branch => 'driftBranch',
      OperationDriftKind.head => 'driftHead',
      OperationDriftKind.status => 'driftStatus',
      OperationDriftKind.remotes => 'driftRemotes',
      OperationDriftKind.pathType => 'driftPathType',
      OperationDriftKind.destinationParent => 'driftDestinationParent',
      OperationDriftKind.destinationExists => 'driftDestinationExists',
      OperationDriftKind.destinationEmpty => 'driftDestinationEmpty',
      OperationDriftKind.gitMetadata => 'driftGitMetadata',
      OperationDriftKind.source => 'driftSource',
      OperationDriftKind.remoteName => 'driftRemoteName',
      OperationDriftKind.remoteTargetBranch => 'driftRemoteTargetBranch',
      OperationDriftKind.remoteRefs => 'driftRemoteRefs',
    };
    return context.l10n.tr(key);
  }
}

class _OperationTag extends StatelessWidget {
  const _OperationTag({required this.label, required this.dangerous});

  final String label;
  final bool dangerous;

  @override
  Widget build(BuildContext context) {
    final color = dangerous
        ? Theme.of(context).colorScheme.error
        : Theme.of(context).colorScheme.primary;
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 3),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.1),
        borderRadius: BorderRadius.circular(5),
      ),
      child: Text(
        label,
        style: TextStyle(
          fontSize: 11,
          color: color,
          fontWeight: FontWeight.w700,
        ),
      ),
    );
  }
}

class _CountBadge extends StatelessWidget {
  const _CountBadge({required this.text});

  final String text;

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
      decoration: BoxDecoration(
        color: colors.primary.withValues(alpha: 0.12),
        borderRadius: BorderRadius.circular(7),
      ),
      child: Text(
        text,
        style: TextStyle(
          fontSize: 12,
          color: colors.primary,
          fontWeight: FontWeight.w800,
        ),
      ),
    );
  }
}
