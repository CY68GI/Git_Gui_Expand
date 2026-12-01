import 'package:flutter/material.dart';

import '../../core/accessibility/accessible_identities.dart';
import '../../core/models/app_models.dart';
import '../../core/models/git_review.dart';
import '../../core/models/repository_sync.dart';

class GitStateChainData {
  const GitStateChainData({
    required this.workingTreeCount,
    required this.indexCount,
    required this.branchName,
    required this.upstreamRef,
    required this.ahead,
    required this.behind,
    required this.hasUpstream,
    required this.isDetached,
    required this.isUnborn,
  });

  factory GitStateChainData.from({
    required List<GitFileStatus> statuses,
    required BranchSyncState? syncState,
    required String branchName,
  }) {
    final files = statuses.map(GitReviewFile.fromStatus);
    final workingTreeCount = files
        .where((file) => file.hasUnstagedChange)
        .length;
    final indexCount = files.where((file) => file.hasStagedChange).length;
    return GitStateChainData(
      workingTreeCount: workingTreeCount,
      indexCount: indexCount,
      branchName: branchName,
      upstreamRef: syncState?.upstreamRef ?? '',
      ahead: syncState?.ahead ?? 0,
      behind: syncState?.behind ?? 0,
      hasUpstream: syncState?.hasUpstream ?? false,
      isDetached: syncState?.isDetached ?? false,
      isUnborn: syncState?.isUnborn ?? false,
    );
  }

  final int workingTreeCount;
  final int indexCount;
  final String branchName;
  final String upstreamRef;
  final int ahead;
  final int behind;
  final bool hasUpstream;
  final bool isDetached;
  final bool isUnborn;
}

class GitStateChainLabels {
  const GitStateChainLabels({
    required this.workingTree,
    required this.index,
    required this.localBranch,
    required this.remote,
    required this.noBranch,
    required this.noUpstream,
    required this.detached,
    required this.unborn,
    required this.selectScope,
  });

  final String workingTree;
  final String index;
  final String localBranch;
  final String remote;
  final String noBranch;
  final String noUpstream;
  final String detached;
  final String unborn;
  final String selectScope;
}

class GitStateChain extends StatelessWidget {
  const GitStateChain({
    super.key,
    required this.data,
    required this.labels,
    this.activeScope,
    this.onScopeSelected,
  });

  final GitStateChainData data;
  final GitStateChainLabels labels;
  final GitReviewScope? activeScope;
  final ValueChanged<GitReviewScope>? onScopeSelected;

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    final segments = <Widget>[
      _StateSegment(
        icon: Icons.edit_note_rounded,
        label: labels.workingTree,
        value: '${data.workingTreeCount}',
        scope: GitReviewScope.unstaged,
        activeScope: activeScope,
        onScopeSelected: onScopeSelected,
        selectScopeLabel: labels.selectScope,
      ),
      _StateArrow(color: colors.onSurfaceVariant),
      _StateSegment(
        icon: Icons.layers_outlined,
        label: labels.index,
        value: '${data.indexCount}',
        scope: GitReviewScope.staged,
        activeScope: activeScope,
        onScopeSelected: onScopeSelected,
        selectScopeLabel: labels.selectScope,
      ),
      _StateArrow(color: colors.onSurfaceVariant),
      _StateSegment(
        icon: Icons.account_tree_outlined,
        label: labels.localBranch,
        value: data.isDetached
            ? labels.detached
            : data.isUnborn
            ? labels.unborn
            : data.branchName.isEmpty
            ? labels.noBranch
            : data.branchName,
        scope: GitReviewScope.combined,
        activeScope: activeScope,
        onScopeSelected: onScopeSelected,
        selectScopeLabel: labels.selectScope,
      ),
      _StateArrow(color: colors.onSurfaceVariant),
      _StateSegment(
        icon: Icons.cloud_outlined,
        label: labels.remote,
        value: data.hasUpstream ? data.upstreamRef : labels.noUpstream,
        supporting: data.hasUpstream
            ? '\u2191${data.ahead} \u2193${data.behind}'
            : null,
      ),
    ];

    return Semantics(
      container: true,
      label:
          '${labels.workingTree}: ${data.workingTreeCount}; '
          '${labels.index}: ${data.indexCount}; '
          '${labels.localBranch}: ${data.branchName}; '
          '${labels.remote}: '
          '${data.hasUpstream ? data.upstreamRef : labels.noUpstream}',
      child: SingleChildScrollView(
        scrollDirection: Axis.horizontal,
        child: Row(mainAxisSize: MainAxisSize.min, children: segments),
      ),
    );
  }
}

class _StateSegment extends StatelessWidget {
  const _StateSegment({
    required this.icon,
    required this.label,
    required this.value,
    this.supporting,
    this.scope,
    this.activeScope,
    this.onScopeSelected,
    this.selectScopeLabel,
  });

  final IconData icon;
  final String label;
  final String value;
  final String? supporting;
  final GitReviewScope? scope;
  final GitReviewScope? activeScope;
  final ValueChanged<GitReviewScope>? onScopeSelected;
  final String? selectScopeLabel;

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    final segmentScope = scope;
    final enabled = segmentScope != null && onScopeSelected != null;
    final selected = segmentScope != null && segmentScope == activeScope;
    final content = Container(
      constraints: const BoxConstraints(minWidth: 132, maxWidth: 210),
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 9),
      decoration: BoxDecoration(
        color: selected
            ? colors.primary.withValues(alpha: 0.1)
            : colors.surfaceContainerLow,
        borderRadius: BorderRadius.circular(10),
        border: Border.all(
          color: selected ? colors.primary : colors.outlineVariant,
          width: selected ? 1.5 : 1,
        ),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(
            icon,
            size: 17,
            color: selected ? colors.primary : colors.onSurfaceVariant,
          ),
          const SizedBox(width: 8),
          Flexible(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  label,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    fontSize: 10.5,
                    color: colors.onSurfaceVariant,
                    fontWeight: FontWeight.w600,
                  ),
                ),
                const SizedBox(height: 1),
                Text(
                  value,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    fontSize: 12.5,
                    fontWeight: FontWeight.w700,
                  ),
                ),
                if (supporting != null)
                  Text(
                    supporting!,
                    style: TextStyle(
                      fontSize: 10.5,
                      color: colors.onSurfaceVariant,
                    ),
                  ),
              ],
            ),
          ),
        ],
      ),
    );
    if (!enabled) return content;
    return Semantics(
      key: ValueKey(AccessibleIdentities.reviewScope(segmentScope.name)),
      identifier: AccessibleIdentities.reviewScope(segmentScope.name),
      button: true,
      selected: selected,
      label: '$selectScopeLabel: $label',
      child: Tooltip(
        message: selectScopeLabel ?? '',
        child: InkWell(
          borderRadius: BorderRadius.circular(10),
          onTap: () => onScopeSelected!(segmentScope),
          child: content,
        ),
      ),
    );
  }
}

class _StateArrow extends StatelessWidget {
  const _StateArrow({required this.color});

  final Color color;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 8),
      child: Icon(Icons.arrow_forward_rounded, size: 17, color: color),
    );
  }
}
