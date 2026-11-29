import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../core/models/git_review.dart';
import 'git_change_badge.dart';
import 'git_review_controller.dart';

class GitDiffPaneLabels {
  const GitDiffPaneLabels({
    required this.noSelectedFile,
    required this.loading,
    required this.loadFailed,
    required this.retry,
    required this.technicalDetails,
    required this.binaryFile,
    required this.tooLarge,
    required this.headMissing,
    required this.unavailable,
    required this.noTextChanges,
    required this.previousPath,
    required this.lineUnit,
    required this.addedLine,
    required this.deletedLine,
    required this.contextLine,
    required this.changeBadges,
  });

  final String noSelectedFile;
  final String loading;
  final String loadFailed;
  final String retry;
  final String technicalDetails;
  final String binaryFile;
  final String tooLarge;
  final String headMissing;
  final String unavailable;
  final String noTextChanges;
  final String previousPath;
  final String lineUnit;
  final String addedLine;
  final String deletedLine;
  final String contextLine;
  final GitChangeBadgeLabels changeBadges;
}

class GitDiffPane extends StatelessWidget {
  const GitDiffPane({
    super.key,
    required this.controller,
    required this.labels,
  });

  final GitReviewController controller;
  final GitDiffPaneLabels labels;

  @override
  Widget build(BuildContext context) {
    if (controller.isLoadingDiff) {
      return _DiffMessage(
        icon: Icons.hourglass_top_rounded,
        message: labels.loading,
        loading: true,
      );
    }
    final error = controller.diffError;
    if (error != null) {
      return _DiffError(
        error: error,
        labels: labels,
        onRetry: controller.refresh,
      );
    }
    final document = controller.document;
    if (document == null) {
      return _DiffMessage(
        icon: Icons.difference_outlined,
        message: labels.noSelectedFile,
      );
    }
    if (document.availability != GitDiffAvailability.available) {
      return _DiffMessage(
        icon: switch (document.availability) {
          GitDiffAvailability.binary => Icons.data_object_rounded,
          GitDiffAvailability.tooLarge => Icons.warning_amber_rounded,
          GitDiffAvailability.headMissing => Icons.commit_outlined,
          _ => Icons.info_outline_rounded,
        },
        message: switch (document.availability) {
          GitDiffAvailability.binary => labels.binaryFile,
          GitDiffAvailability.tooLarge => labels.tooLarge,
          GitDiffAvailability.headMissing => labels.headMissing,
          _ => labels.unavailable,
        },
        supporting: document.availability == GitDiffAvailability.tooLarge
            ? _sizeSummary(document, labels)
            : null,
      );
    }
    if (document.hunks.isEmpty) {
      return _DiffMessage(
        icon: Icons.check_circle_outline_rounded,
        message: labels.noTextChanges,
      );
    }
    return _DiffDocumentView(document: document, labels: labels);
  }

  static String? _sizeSummary(
    GitDiffDocument document,
    GitDiffPaneLabels labels,
  ) {
    final parts = <String>[];
    if (document.patchBytes > 0) {
      parts.add('${document.patchBytes} B');
    }
    if (document.logicalLineCount > 0) {
      parts.add('${document.logicalLineCount} ${labels.lineUnit}');
    }
    return parts.isEmpty ? null : parts.join(' / ');
  }
}

class _DiffDocumentView extends StatefulWidget {
  const _DiffDocumentView({required this.document, required this.labels});

  final GitDiffDocument document;
  final GitDiffPaneLabels labels;

  @override
  State<_DiffDocumentView> createState() => _DiffDocumentViewState();
}

class _DiffDocumentViewState extends State<_DiffDocumentView> {
  final ScrollController _scrollController = ScrollController();
  final FocusNode _focusNode = FocusNode(debugLabel: 'git-diff');
  bool _hasFocus = false;

  @override
  void dispose() {
    _scrollController.dispose();
    _focusNode.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    final document = widget.document;
    final labels = widget.labels;
    final maxTextLength = document.hunks
        .expand((hunk) => hunk.lines)
        .map((line) => line.text.length)
        .fold<int>(0, math.max);
    final contentWidth = math.max(520.0, 122.0 + maxTextLength * 7.4);
    final rows = _buildRows(document);
    return Focus(
      key: const Key('git-diff-focus'),
      focusNode: _focusNode,
      onFocusChange: (value) => setState(() => _hasFocus = value),
      onKeyEvent: (node, event) {
        if (event is! KeyDownEvent) return KeyEventResult.ignored;
        if (event.logicalKey == LogicalKeyboardKey.pageDown) {
          _scrollByPage(1);
          return KeyEventResult.handled;
        }
        if (event.logicalKey == LogicalKeyboardKey.pageUp) {
          _scrollByPage(-1);
          return KeyEventResult.handled;
        }
        if (event.logicalKey == LogicalKeyboardKey.home &&
            !HardwareKeyboard.instance.isControlPressed) {
          _scrollTo(0);
          return KeyEventResult.handled;
        }
        if (event.logicalKey == LogicalKeyboardKey.end &&
            !HardwareKeyboard.instance.isControlPressed) {
          _scrollTo(_scrollController.position.maxScrollExtent);
          return KeyEventResult.handled;
        }
        return KeyEventResult.ignored;
      },
      child: Listener(
        onPointerDown: (_) => _focusNode.requestFocus(),
        child: DecoratedBox(
          decoration: BoxDecoration(
            border: _hasFocus
                ? Border.all(color: colors.primary, width: 1.5)
                : null,
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              _FileHeader(document: document, labels: labels),
              if (document.originalPath != null &&
                  document.originalPath != document.path)
                Padding(
                  padding: const EdgeInsets.fromLTRB(12, 5, 12, 7),
                  child: Text(
                    '${labels.previousPath}: ${document.originalPath}',
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      fontSize: 10.5,
                      color: colors.onSurfaceVariant,
                    ),
                  ),
                ),
              Divider(height: 1, color: colors.outlineVariant),
              Expanded(
                child: LayoutBuilder(
                  builder: (context, constraints) {
                    return SingleChildScrollView(
                      key: const Key('git-diff-horizontal-scroll'),
                      scrollDirection: Axis.horizontal,
                      child: SizedBox(
                        width: math.max(contentWidth, constraints.maxWidth),
                        height: constraints.maxHeight,
                        child: SelectionArea(
                          child: ListView.builder(
                            key: const Key('git-diff-lines'),
                            controller: _scrollController,
                            itemCount: rows.length,
                            itemBuilder: (context, index) => rows[index],
                          ),
                        ),
                      ),
                    );
                  },
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  List<Widget> _buildRows(GitDiffDocument document) {
    final rows = <Widget>[];
    for (final hunk in document.hunks) {
      rows.add(_HunkHeaderRow(hunk: hunk));
      for (var index = 0; index < hunk.lines.length; index++) {
        rows.add(
          _DiffLineRow(
            key: ValueKey(
              'git-diff-line-${hunk.newStart}-${hunk.oldStart}-$index',
            ),
            line: hunk.lines[index],
            labels: widget.labels,
          ),
        );
      }
    }
    return rows;
  }

  void _scrollByPage(int direction) {
    if (!_scrollController.hasClients) return;
    final position = _scrollController.position;
    _scrollTo(
      (_scrollController.offset + direction * position.viewportDimension * 0.85)
          .clamp(0.0, position.maxScrollExtent)
          .toDouble(),
    );
  }

  void _scrollTo(double offset) {
    if (!_scrollController.hasClients) return;
    _scrollController.jumpTo(offset);
  }
}

class _FileHeader extends StatelessWidget {
  const _FileHeader({required this.document, required this.labels});

  final GitDiffDocument document;
  final GitDiffPaneLabels labels;

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    return Padding(
      padding: const EdgeInsets.fromLTRB(12, 9, 12, 8),
      child: Row(
        children: [
          Icon(
            Icons.description_outlined,
            size: 17,
            color: colors.onSurfaceVariant,
          ),
          const SizedBox(width: 7),
          Expanded(
            child: Text(
              document.path,
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
              style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w700),
            ),
          ),
          const SizedBox(width: 8),
          GitChangeBadge(
            kind: document.changeKind,
            labels: labels.changeBadges,
          ),
          const SizedBox(width: 8),
          Text(
            '+${document.additions} -${document.deletions}',
            style: TextStyle(
              fontSize: 10.5,
              color: colors.onSurfaceVariant,
              fontWeight: FontWeight.w600,
            ),
          ),
        ],
      ),
    );
  }
}

class _HunkHeaderRow extends StatelessWidget {
  const _HunkHeaderRow({required this.hunk});

  final GitDiffHunk hunk;

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    return Container(
      color: colors.tertiaryContainer.withValues(alpha: 0.45),
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
      child: Text(
        hunk.header,
        maxLines: 1,
        softWrap: false,
        style: TextStyle(
          color: colors.onTertiaryContainer,
          fontFamily: 'Consolas',
          fontFamilyFallback: const ['Cascadia Mono', 'monospace'],
          fontSize: 10.5,
          fontWeight: FontWeight.w600,
        ),
      ),
    );
  }
}

class _DiffLineRow extends StatelessWidget {
  const _DiffLineRow({super.key, required this.line, required this.labels});

  final GitDiffLine line;
  final GitDiffPaneLabels labels;

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    final (background, foreground) = switch (line.kind) {
      GitDiffLineKind.added => (
        colors.primary.withValues(alpha: 0.1),
        colors.onSurface,
      ),
      GitDiffLineKind.deleted => (
        colors.error.withValues(alpha: 0.1),
        colors.onSurface,
      ),
      GitDiffLineKind.metadata => (
        colors.surfaceContainerHighest,
        colors.onSurfaceVariant,
      ),
      GitDiffLineKind.context => (Colors.transparent, colors.onSurface),
    };
    final semantics = switch (line.kind) {
      GitDiffLineKind.added =>
        '${labels.addedLine} ${line.newLineNumber ?? ''}: ${line.text}',
      GitDiffLineKind.deleted =>
        '${labels.deletedLine} ${line.oldLineNumber ?? ''}: ${line.text}',
      GitDiffLineKind.context =>
        '${labels.contextLine} ${line.newLineNumber ?? ''}: ${line.text}',
      GitDiffLineKind.metadata => line.text,
    };
    return Semantics(
      label: semantics,
      child: Container(
        color: background,
        child: IntrinsicHeight(
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              _LineNumber(value: line.oldLineNumber),
              _LineNumber(value: line.newLineNumber),
              SizedBox(
                width: 18,
                child: Text(
                  line.prefix,
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    color: foreground,
                    fontFamily: 'Consolas',
                    fontFamilyFallback: const ['Cascadia Mono', 'monospace'],
                    fontSize: 11.5,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
              Expanded(
                child: Padding(
                  padding: const EdgeInsets.only(right: 12),
                  child: Text(
                    line.text,
                    maxLines: 1,
                    softWrap: false,
                    overflow: TextOverflow.clip,
                    style: TextStyle(
                      color: foreground,
                      fontFamily: 'Consolas',
                      fontFamilyFallback: const ['Cascadia Mono', 'monospace'],
                      fontSize: 11.5,
                      height: 1.55,
                    ),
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

class _LineNumber extends StatelessWidget {
  const _LineNumber({required this.value});

  final int? value;

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    return Container(
      width: 47,
      alignment: Alignment.centerRight,
      padding: const EdgeInsets.only(right: 7),
      color: colors.surfaceContainerLow.withValues(alpha: 0.65),
      child: Text(
        value?.toString() ?? '',
        maxLines: 1,
        style: TextStyle(
          color: colors.onSurfaceVariant,
          fontFamily: 'Consolas',
          fontFamilyFallback: const ['Cascadia Mono', 'monospace'],
          fontSize: 10,
        ),
      ),
    );
  }
}

class _DiffMessage extends StatelessWidget {
  const _DiffMessage({
    required this.icon,
    required this.message,
    this.supporting,
    this.loading = false,
  });

  final IconData icon;
  final String message;
  final String? supporting;
  final bool loading;

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            if (loading)
              const SizedBox(
                width: 20,
                height: 20,
                child: CircularProgressIndicator(strokeWidth: 2),
              )
            else
              Icon(icon, size: 26, color: colors.onSurfaceVariant),
            const SizedBox(height: 9),
            Text(
              message,
              textAlign: TextAlign.center,
              style: TextStyle(fontSize: 12, color: colors.onSurfaceVariant),
            ),
            if (supporting != null) ...[
              const SizedBox(height: 4),
              Text(
                supporting!,
                textAlign: TextAlign.center,
                style: TextStyle(
                  fontSize: 10.5,
                  color: colors.onSurfaceVariant,
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }
}

class _DiffError extends StatelessWidget {
  const _DiffError({
    required this.error,
    required this.labels,
    required this.onRetry,
  });

  final Object error;
  final GitDiffPaneLabels labels;
  final Future<void> Function() onRetry;

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    return SingleChildScrollView(
      padding: const EdgeInsets.all(20),
      child: Column(
        children: [
          Icon(Icons.error_outline_rounded, size: 26, color: colors.error),
          const SizedBox(height: 8),
          Text(
            labels.loadFailed,
            textAlign: TextAlign.center,
            style: TextStyle(
              color: colors.error,
              fontSize: 12,
              fontWeight: FontWeight.w700,
            ),
          ),
          const SizedBox(height: 8),
          TextButton.icon(
            onPressed: onRetry,
            icon: const Icon(Icons.refresh_rounded, size: 16),
            label: Text(labels.retry),
          ),
          Material(
            color: Colors.transparent,
            child: ExpansionTile(
              title: Text(
                labels.technicalDetails,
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
