import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../core/accessibility/accessible_control_semantics.dart';
import '../../core/accessibility/accessible_identities.dart';
import '../../core/models/git_review.dart';
import 'git_change_badge.dart';
import 'git_review_controller.dart';
import 'git_state_chain.dart';

class GitReviewPanelLabels {
  const GitReviewPanelLabels({
    required this.title,
    required this.close,
    required this.refresh,
    required this.unstagedScope,
    required this.stagedScope,
    required this.combinedScope,
    required this.changedFiles,
    required this.noChanges,
    required this.loading,
    required this.loadFailed,
    required this.retry,
    required this.technicalDetails,
    required this.noChangedFileSelected,
    required this.stateChain,
    required this.changeBadges,
  });

  final String title;
  final String close;
  final String refresh;
  final String unstagedScope;
  final String stagedScope;
  final String combinedScope;
  final String changedFiles;
  final String noChanges;
  final String loading;
  final String loadFailed;
  final String retry;
  final String technicalDetails;
  final String noChangedFileSelected;
  final GitStateChainLabels stateChain;
  final GitChangeBadgeLabels changeBadges;
}

class GitReviewPanel extends StatefulWidget {
  const GitReviewPanel({
    super.key,
    required this.controller,
    required this.stateChainData,
    required this.labels,
    required this.diffBuilder,
    required this.onClose,
    this.autoLoad = true,
  });

  final GitReviewController controller;
  final GitStateChainData stateChainData;
  final GitReviewPanelLabels labels;
  final Widget Function(BuildContext context, GitReviewController controller)
  diffBuilder;
  final VoidCallback onClose;
  final bool autoLoad;

  @override
  State<GitReviewPanel> createState() => _GitReviewPanelState();
}

class _GitReviewPanelState extends State<GitReviewPanel> {
  final FocusNode _panelFocus = FocusNode(debugLabel: 'git-review-panel');

  @override
  void initState() {
    super.initState();
    if (widget.autoLoad) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) widget.controller.refresh();
      });
    }
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) _panelFocus.requestFocus();
    });
  }

  @override
  void dispose() {
    _panelFocus.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    final controller = widget.controller;
    return Focus(
      focusNode: _panelFocus,
      onKeyEvent: (node, event) {
        if (event is! KeyDownEvent) return KeyEventResult.ignored;
        if (event.logicalKey == LogicalKeyboardKey.escape) {
          widget.onClose();
          return KeyEventResult.handled;
        }
        if (event.logicalKey == LogicalKeyboardKey.arrowRight) {
          _moveScope(1);
          return KeyEventResult.handled;
        }
        if (event.logicalKey == LogicalKeyboardKey.arrowLeft) {
          _moveScope(-1);
          return KeyEventResult.handled;
        }
        return KeyEventResult.ignored;
      },
      child: AnimatedBuilder(
        animation: controller,
        builder: (context, _) {
          return Container(
            decoration: BoxDecoration(
              color: colors.surface,
              border: Border.all(color: colors.outlineVariant),
              borderRadius: BorderRadius.circular(12),
            ),
            clipBehavior: Clip.antiAlias,
            child: Column(
              children: [
                _ReviewHeader(
                  labels: widget.labels,
                  onRefresh: controller.isLoading ? null : controller.refresh,
                  onClose: widget.onClose,
                ),
                if (controller.isLoadingFiles)
                  LinearProgressIndicator(
                    key: const Key('git-review-loading-files'),
                    minHeight: 2,
                    color: colors.primary,
                    backgroundColor: colors.surfaceContainerLow,
                  ),
                Expanded(
                  child: LayoutBuilder(
                    builder: (context, constraints) {
                      final stateChain = Padding(
                        padding: const EdgeInsets.fromLTRB(12, 10, 12, 8),
                        child: GitStateChain(
                          data: widget.stateChainData,
                          labels: widget.labels.stateChain,
                          activeScope: controller.scope,
                          onScopeSelected: controller.setScope,
                        ),
                      );
                      final files = _ReviewFilesPane(
                        controller: controller,
                        labels: widget.labels,
                      );
                      final diff = widget.diffBuilder(context, controller);
                      if (constraints.maxWidth >= 760) {
                        return Column(
                          children: [
                            stateChain,
                            const Divider(height: 1),
                            Expanded(
                              child: Row(
                                crossAxisAlignment: CrossAxisAlignment.stretch,
                                children: [
                                  SizedBox(width: 290, child: files),
                                  const VerticalDivider(width: 1),
                                  Expanded(child: diff),
                                ],
                              ),
                            ),
                          ],
                        );
                      }
                      return Column(
                        children: [
                          stateChain,
                          const Divider(height: 1),
                          SizedBox(height: 170, child: files),
                          const Divider(height: 1),
                          Expanded(child: diff),
                        ],
                      );
                    },
                  ),
                ),
              ],
            ),
          );
        },
      ),
    );
  }

  void _moveScope(int delta) {
    final values = GitReviewScope.values;
    final current = values.indexOf(widget.controller.scope);
    final next = (current + delta).clamp(0, values.length - 1);
    if (next != current) {
      widget.controller.setScope(values[next]);
    }
  }
}

class _ReviewHeader extends StatelessWidget {
  const _ReviewHeader({
    required this.labels,
    required this.onRefresh,
    required this.onClose,
  });

  final GitReviewPanelLabels labels;
  final VoidCallback? onRefresh;
  final VoidCallback onClose;

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    return Container(
      height: 44,
      padding: const EdgeInsets.symmetric(horizontal: 12),
      decoration: BoxDecoration(
        color: colors.surfaceContainerLow,
        border: Border(bottom: BorderSide(color: colors.outlineVariant)),
      ),
      child: Row(
        children: [
          Icon(Icons.difference_outlined, size: 18, color: colors.primary),
          const SizedBox(width: 8),
          Expanded(
            child: Text(
              labels.title,
              style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w700),
            ),
          ),
          AccessibleControlSemantics(
            identifier: AccessibleIdentities.command('review.refresh'),
            label: labels.refresh,
            enabled: onRefresh != null,
            onTap: onRefresh,
            child: IconButton(
              onPressed: onRefresh,
              tooltip: labels.refresh,
              icon: const Icon(Icons.refresh_rounded, size: 18),
              visualDensity: VisualDensity.compact,
            ),
          ),
          AccessibleControlSemantics(
            identifier: AccessibleIdentities.command('review.close'),
            label: labels.close,
            onTap: onClose,
            child: IconButton(
              key: const Key('git-review-close'),
              onPressed: onClose,
              tooltip: labels.close,
              icon: const Icon(Icons.close_rounded, size: 18),
              visualDensity: VisualDensity.compact,
            ),
          ),
        ],
      ),
    );
  }
}

class _ReviewFilesPane extends StatelessWidget {
  const _ReviewFilesPane({required this.controller, required this.labels});

  final GitReviewController controller;
  final GitReviewPanelLabels labels;

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(10, 8, 10, 5),
          child: _ScopeSelector(controller: controller, labels: labels),
        ),
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 10),
          child: Row(
            children: [
              Text(
                labels.changedFiles,
                style: const TextStyle(
                  fontSize: 11.5,
                  fontWeight: FontWeight.w700,
                ),
              ),
              const SizedBox(width: 6),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                decoration: BoxDecoration(
                  color: colors.primary.withValues(alpha: 0.08),
                  borderRadius: BorderRadius.circular(5),
                ),
                child: Text(
                  '${controller.files.length}',
                  style: TextStyle(
                    color: colors.primary,
                    fontSize: 10.5,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 4),
        Expanded(
          child: _ReviewFileList(controller: controller, labels: labels),
        ),
      ],
    );
  }
}

class _ScopeSelector extends StatelessWidget {
  const _ScopeSelector({required this.controller, required this.labels});

  final GitReviewController controller;
  final GitReviewPanelLabels labels;

  @override
  Widget build(BuildContext context) {
    return SingleChildScrollView(
      scrollDirection: Axis.horizontal,
      child: SegmentedButton<GitReviewScope>(
        key: const Key('git-review-scope-selector'),
        showSelectedIcon: false,
        segments: [
          ButtonSegment(
            value: GitReviewScope.unstaged,
            label: Semantics(
              identifier: AccessibleIdentities.reviewScope(
                GitReviewScope.unstaged.name,
              ),
              button: true,
              selected: controller.scope == GitReviewScope.unstaged,
              enabled: !controller.isLoading,
              label: labels.unstagedScope,
              child: Text(labels.unstagedScope),
            ),
          ),
          ButtonSegment(
            value: GitReviewScope.staged,
            label: Semantics(
              identifier: AccessibleIdentities.reviewScope(
                GitReviewScope.staged.name,
              ),
              button: true,
              selected: controller.scope == GitReviewScope.staged,
              enabled: !controller.isLoading,
              label: labels.stagedScope,
              child: Text(labels.stagedScope),
            ),
          ),
          ButtonSegment(
            value: GitReviewScope.combined,
            label: Semantics(
              identifier: AccessibleIdentities.reviewScope(
                GitReviewScope.combined.name,
              ),
              button: true,
              selected: controller.scope == GitReviewScope.combined,
              enabled: !controller.isLoading,
              label: labels.combinedScope,
              child: Text(labels.combinedScope),
            ),
          ),
        ],
        selected: {controller.scope},
        onSelectionChanged: controller.isLoading
            ? null
            : (selection) => controller.setScope(selection.single),
        style: ButtonStyle(
          visualDensity: VisualDensity.compact,
          textStyle: WidgetStatePropertyAll(
            Theme.of(context).textTheme.labelSmall,
          ),
        ),
      ),
    );
  }
}

class _ReviewFileList extends StatefulWidget {
  const _ReviewFileList({required this.controller, required this.labels});

  final GitReviewController controller;
  final GitReviewPanelLabels labels;

  @override
  State<_ReviewFileList> createState() => _ReviewFileListState();
}

class _ReviewFileListState extends State<_ReviewFileList> {
  final FocusNode _focusNode = FocusNode(debugLabel: 'git-review-file-list');
  bool _hasFocus = false;

  @override
  void dispose() {
    _focusNode.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final controller = widget.controller;
    final labels = widget.labels;
    final error = controller.filesError;
    if (controller.isLoadingFiles && controller.files.isEmpty) {
      return _CenteredReviewState(
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            const SizedBox(
              width: 16,
              height: 16,
              child: CircularProgressIndicator(strokeWidth: 2),
            ),
            const SizedBox(width: 8),
            Flexible(child: Text(labels.loading)),
          ],
        ),
      );
    }
    if (error != null) {
      return _ReviewErrorState(
        error: error,
        title: labels.loadFailed,
        retry: labels.retry,
        technicalDetails: labels.technicalDetails,
        onRetry: controller.refresh,
      );
    }
    if (controller.files.isEmpty) {
      return _CenteredReviewState(
        child: Text(labels.noChanges, textAlign: TextAlign.center),
      );
    }
    final colors = Theme.of(context).colorScheme;
    return Focus(
      key: const Key('git-review-file-navigation'),
      focusNode: _focusNode,
      canRequestFocus: true,
      onFocusChange: (value) => setState(() => _hasFocus = value),
      onKeyEvent: (node, event) {
        if (event is! KeyDownEvent) return KeyEventResult.ignored;
        if (event.logicalKey == LogicalKeyboardKey.arrowDown) {
          _moveSelection(1);
          return KeyEventResult.handled;
        }
        if (event.logicalKey == LogicalKeyboardKey.arrowUp) {
          _moveSelection(-1);
          return KeyEventResult.handled;
        }
        if (event.logicalKey == LogicalKeyboardKey.home) {
          _selectAt(0);
          return KeyEventResult.handled;
        }
        if (event.logicalKey == LogicalKeyboardKey.end) {
          _selectAt(controller.files.length - 1);
          return KeyEventResult.handled;
        }
        return KeyEventResult.ignored;
      },
      child: DecoratedBox(
        decoration: BoxDecoration(
          border: _hasFocus
              ? Border.all(color: colors.primary, width: 1.5)
              : null,
        ),
        child: ListView.builder(
          key: const Key('git-review-files'),
          padding: const EdgeInsets.only(bottom: 8),
          itemCount: controller.files.length,
          itemBuilder: (context, index) {
            final file = controller.files[index];
            final selected = file.path == controller.selectedPath;
            return _ReviewFileTile(
              file: file,
              selected: selected,
              labels: labels,
              onTap: () {
                _focusNode.requestFocus();
                controller.selectFile(file.path);
              },
            );
          },
        ),
      ),
    );
  }

  void _moveSelection(int delta) {
    final files = widget.controller.files;
    if (files.isEmpty) return;
    final current = files.indexWhere(
      (file) => file.path == widget.controller.selectedPath,
    );
    final start = current < 0 ? 0 : current;
    _selectAt((start + delta).clamp(0, files.length - 1));
  }

  void _selectAt(int index) {
    final files = widget.controller.files;
    if (files.isEmpty) return;
    final safeIndex = index.clamp(0, files.length - 1);
    widget.controller.selectFile(files[safeIndex].path);
  }
}

class _ReviewFileTile extends StatelessWidget {
  const _ReviewFileTile({
    required this.file,
    required this.selected,
    required this.labels,
    required this.onTap,
  });

  final GitReviewFile file;
  final bool selected;
  final GitReviewPanelLabels labels;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    final original = file.originalPath;
    return Semantics(
      key: ValueKey('review.file:${file.path}'),
      identifier: 'review.file:${file.path}',
      selected: selected,
      button: true,
      label: file.path,
      child: Material(
        color: Colors.transparent,
        child: ListTile(
          key: ValueKey('git-review-file-${file.path}'),
          dense: true,
          selected: selected,
          selectedTileColor: colors.primary.withValues(alpha: 0.08),
          contentPadding: const EdgeInsets.symmetric(horizontal: 10),
          leading: Icon(
            file.isUntracked
                ? Icons.note_add_outlined
                : Icons.insert_drive_file_outlined,
            size: 17,
            color: selected ? colors.primary : colors.onSurfaceVariant,
          ),
          title: Text(
            file.path,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: const TextStyle(fontSize: 11.5, fontWeight: FontWeight.w600),
          ),
          subtitle: original != null && original != file.path
              ? Text(
                  original,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(fontSize: 10),
                )
              : null,
          trailing: GitChangeBadge(
            kind: file.changeKind,
            labels: labels.changeBadges,
          ),
          onTap: onTap,
        ),
      ),
    );
  }
}

class _CenteredReviewState extends StatelessWidget {
  const _CenteredReviewState({required this.child});

  final Widget child;

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(18),
        child: DefaultTextStyle(
          style: TextStyle(
            fontSize: 11.5,
            color: Theme.of(context).colorScheme.onSurfaceVariant,
          ),
          child: child,
        ),
      ),
    );
  }
}

class _ReviewErrorState extends StatelessWidget {
  const _ReviewErrorState({
    required this.error,
    required this.title,
    required this.retry,
    required this.technicalDetails,
    required this.onRetry,
  });

  final Object error;
  final String title;
  final String retry;
  final String technicalDetails;
  final Future<void> Function() onRetry;

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    return SingleChildScrollView(
      padding: const EdgeInsets.all(12),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              Icon(Icons.error_outline_rounded, color: colors.error, size: 18),
              const SizedBox(width: 7),
              Expanded(
                child: Text(
                  title,
                  style: TextStyle(
                    color: colors.error,
                    fontSize: 11.5,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),
          TextButton.icon(
            onPressed: onRetry,
            icon: const Icon(Icons.refresh_rounded, size: 16),
            label: Text(retry),
          ),
          Material(
            color: Colors.transparent,
            child: ExpansionTile(
              tilePadding: EdgeInsets.zero,
              childrenPadding: EdgeInsets.zero,
              title: Text(
                technicalDetails,
                style: const TextStyle(fontSize: 11),
              ),
              children: [
                SelectableText(
                  error.toString(),
                  style: const TextStyle(fontSize: 10.5, height: 1.4),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
