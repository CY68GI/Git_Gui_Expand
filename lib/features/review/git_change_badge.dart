import 'package:flutter/material.dart';

import '../../core/models/git_review.dart';

class GitChangeBadgeLabels {
  const GitChangeBadgeLabels({
    required this.added,
    required this.modified,
    required this.deleted,
    required this.renamed,
    required this.copied,
    required this.conflicted,
    required this.untracked,
    required this.unknown,
  });

  final String added;
  final String modified;
  final String deleted;
  final String renamed;
  final String copied;
  final String conflicted;
  final String untracked;
  final String unknown;

  String forKind(GitChangeKind kind) {
    return switch (kind) {
      GitChangeKind.added => added,
      GitChangeKind.modified => modified,
      GitChangeKind.deleted => deleted,
      GitChangeKind.renamed => renamed,
      GitChangeKind.copied => copied,
      GitChangeKind.conflicted => conflicted,
      GitChangeKind.untracked => untracked,
      GitChangeKind.unknown => unknown,
    };
  }
}

class GitChangeBadge extends StatelessWidget {
  const GitChangeBadge({super.key, required this.kind, required this.labels});

  final GitChangeKind kind;
  final GitChangeBadgeLabels labels;

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    final color = switch (kind) {
      GitChangeKind.added || GitChangeKind.untracked => colors.primary,
      GitChangeKind.deleted || GitChangeKind.conflicted => colors.error,
      GitChangeKind.renamed || GitChangeKind.copied => colors.secondary,
      _ => colors.tertiary,
    };
    final symbol = switch (kind) {
      GitChangeKind.added => 'A',
      GitChangeKind.modified => 'M',
      GitChangeKind.deleted => 'D',
      GitChangeKind.renamed => 'R',
      GitChangeKind.copied => 'C',
      GitChangeKind.conflicted => 'U',
      GitChangeKind.untracked => '?',
      GitChangeKind.unknown => '?',
    };
    final text = labels.forKind(kind);
    return Semantics(
      label: text,
      excludeSemantics: true,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 3),
        decoration: BoxDecoration(
          color: color.withValues(alpha: 0.1),
          borderRadius: BorderRadius.circular(6),
          border: Border.all(color: color.withValues(alpha: 0.45)),
        ),
        child: Text(
          '$symbol $text',
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          style: TextStyle(
            color: color,
            fontSize: 10.5,
            fontWeight: FontWeight.w700,
          ),
        ),
      ),
    );
  }
}
