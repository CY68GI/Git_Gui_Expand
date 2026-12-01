import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:git_gui_expand/core/accessibility/accessible_identity.dart';

void main() {
  testWidgets('preserves action semantics under a stable identity', (
    tester,
  ) async {
    final semantics = tester.ensureSemantics();
    var taps = 0;

    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: AccessibleIdentity(
            identifier: 'dialog:sample.confirm',
            child: FilledButton(
              onPressed: () => taps++,
              child: const Text('Confirm'),
            ),
          ),
        ),
      ),
    );

    final identityFinder = find.semantics.byPredicate(
      (node) =>
          node.mergeAllDescendantsIntoThisNode &&
          node.getSemanticsData().identifier == 'dialog:sample.confirm',
    );
    final data = identityFinder.evaluate().single.getSemanticsData();
    expect(data.identifier, 'dialog:sample.confirm');
    expect(data.label, 'Confirm');
    expect(data.flagsCollection.isButton, isTrue);
    expect(data.flagsCollection.isEnabled, ui.Tristate.isTrue);

    tester.semantics.tap(identityFinder);
    await tester.pump();
    expect(taps, 1);

    semantics.dispose();
  });

  testWidgets('retains disabled state from the wrapped control', (
    tester,
  ) async {
    final semantics = tester.ensureSemantics();

    await tester.pumpWidget(
      const MaterialApp(
        home: Scaffold(
          body: AccessibleIdentity(
            identifier: 'dialog:sample.disabled',
            child: FilledButton(onPressed: null, child: Text('Unavailable')),
          ),
        ),
      ),
    );

    final data = find.semantics
        .byPredicate(
          (node) =>
              node.mergeAllDescendantsIntoThisNode &&
              node.getSemanticsData().identifier == 'dialog:sample.disabled',
        )
        .evaluate()
        .single
        .getSemanticsData();
    expect(data.identifier, 'dialog:sample.disabled');
    expect(data.flagsCollection.isEnabled, ui.Tristate.isFalse);

    semantics.dispose();
  });
}
