import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:git_gui_expand/core/models/git_review.dart';
import 'package:git_gui_expand/features/review/git_change_badge.dart';

void main() {
  const labels = GitChangeBadgeLabels(
    added: 'Added',
    modified: 'Modified',
    deleted: 'Deleted',
    renamed: 'Renamed',
    copied: 'Copied',
    conflicted: 'Conflicted',
    untracked: 'Untracked',
    unknown: 'Unknown',
  );

  testWidgets('status badges include text and accessible labels', (
    tester,
  ) async {
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: Wrap(
            children: [
              for (final kind in GitChangeKind.values)
                GitChangeBadge(kind: kind, labels: labels),
            ],
          ),
        ),
      ),
    );

    expect(find.text('A Added'), findsOneWidget);
    expect(find.text('M Modified'), findsOneWidget);
    expect(find.text('D Deleted'), findsOneWidget);
    expect(find.text('R Renamed'), findsOneWidget);
    expect(find.text('C Copied'), findsOneWidget);
    expect(find.text('U Conflicted'), findsOneWidget);
    expect(find.text('? Untracked'), findsOneWidget);
    expect(find.bySemanticsLabel('Conflicted'), findsOneWidget);
    expect(find.bySemanticsLabel('Added'), findsOneWidget);
  });

  test('change labels map every status without color as the only cue', () {
    for (final kind in GitChangeKind.values) {
      expect(labels.forKind(kind), isNotEmpty);
    }
    expect(labels.forKind(GitChangeKind.deleted), 'Deleted');
    expect(labels.forKind(GitChangeKind.conflicted), 'Conflicted');
  });
}
