import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:git_gui_expand/core/localization/app_localizations.dart';
import 'package:git_gui_expand/features/project/project_commands.dart';
import 'package:git_gui_expand/features/project/widgets/command_palette.dart';

void main() {
  testWidgets(
    'searches labels, IDs, and shortcuts with available items first',
    (tester) async {
      await _pumpHost(tester, items: [_renameUnavailable, _push, _open]);
      await _openPalette(tester);

      expect(_resultKey(_push), findsOneWidget);
      expect(_resultKey(_renameUnavailable), findsOneWidget);
      expect(
        tester.getTopLeft(_resultKey(_push)).dy,
        lessThan(tester.getTopLeft(_resultKey(_renameUnavailable)).dy),
      );
      expect(find.text('Ctrl+Shift+U'), findsOneWidget);

      await tester.enterText(
        find.byKey(commandPaletteSearchKey),
        'repository.push-current-branch',
      );
      await tester.pump();

      expect(_resultKey(_push), findsOneWidget);
      expect(_resultKey(_open), findsNothing);
      expect(_resultKey(_renameUnavailable), findsNothing);

      await tester.enterText(
        find.byKey(commandPaletteSearchKey),
        'ctrl+shift+u',
      );
      await tester.pump();

      expect(_resultKey(_push), findsOneWidget);
      expect(find.byKey(commandPaletteNoResultsKey), findsNothing);
    },
  );

  testWidgets('keyboard navigation skips execution for unavailable commands', (
    tester,
  ) async {
    ProjectCommandId? selected;
    await _pumpHost(
      tester,
      items: [_renameUnavailable, _open],
      onSelected: (value) => selected = value,
    );
    await _openPalette(tester);

    expect(_resultKey(_open), findsOneWidget);
    expect(_resultKey(_renameUnavailable), findsOneWidget);
    expect(
      tester.getTopLeft(_resultKey(_open)).dy,
      lessThan(tester.getTopLeft(_resultKey(_renameUnavailable)).dy),
    );

    await tester.sendKeyEvent(LogicalKeyboardKey.arrowDown);
    await tester.pump();
    await tester.sendKeyEvent(LogicalKeyboardKey.enter);
    await tester.pump();

    expect(find.byKey(commandPaletteDialogKey), findsOneWidget);
    expect(selected, isNull);

    await tester.sendKeyEvent(LogicalKeyboardKey.arrowDown);
    await tester.pump();
    await tester.sendKeyEvent(LogicalKeyboardKey.enter);
    await tester.pumpAndSettle();

    expect(find.byKey(commandPaletteDialogKey), findsNothing);
    expect(selected, ProjectCommandId.openRepository);
  });

  testWidgets('mouse activation closes first and returns the command ID', (
    tester,
  ) async {
    ProjectCommandId? selected;
    await _pumpHost(
      tester,
      items: [_open, _renameUnavailable],
      onSelected: (value) => selected = value,
    );
    await _openPalette(tester);

    await tester.tap(_resultKey(_open));
    await tester.pumpAndSettle();

    expect(find.byKey(commandPaletteDialogKey), findsNothing);
    expect(selected, ProjectCommandId.openRepository);
  });

  testWidgets('disabled results expose their reason semantically', (
    tester,
  ) async {
    await _pumpHost(tester, items: [_renameUnavailable]);
    await _openPalette(tester);

    expect(find.text('Select exactly one item to rename.'), findsOneWidget);
    final semantics = tester.widget<Semantics>(
      find
          .descendant(
            of: _resultKey(_renameUnavailable),
            matching: find.byType(Semantics),
          )
          .first,
    );
    expect(semantics.properties.label, 'Rename');
    expect(semantics.properties.enabled, isFalse);
    expect(
      semantics.properties.hint,
      contains('Select exactly one item to rename.'),
    );
    expect(semantics.properties.selected, isTrue);
  });

  testWidgets('no match and Escape both leave a clear closed state', (
    tester,
  ) async {
    final semantics = tester.ensureSemantics();
    ProjectCommandId? selected;
    await _pumpHost(
      tester,
      items: [_open],
      onSelected: (value) => selected = value,
    );
    await _openPalette(tester);

    await tester.enterText(
      find.byKey(commandPaletteSearchKey),
      'does-not-exist',
    );
    await tester.pump();
    expect(find.byKey(commandPaletteNoResultsKey), findsOneWidget);
    final noResults = tester.getSemantics(
      find.byKey(commandPaletteNoResultsKey),
    );
    expect(noResults.label, 'No matching commands');
    expect(noResults.getSemanticsData().flagsCollection.isLiveRegion, isTrue);

    await tester.sendKeyEvent(LogicalKeyboardKey.escape);
    await tester.pumpAndSettle();

    expect(find.byKey(commandPaletteDialogKey), findsNothing);
    expect(selected, isNull);
    semantics.dispose();
  });

  testWidgets('localized labels search while semantic identities stay stable', (
    tester,
  ) async {
    final semantics = tester.ensureSemantics();
    for (final locale in AppLocalizations.supportedLocales) {
      final l10n = AppLocalizations(locale);
      final label = l10n.tr('push');
      final description = l10n.tr('addTheCurrentBranchPushToTheOperationPlan');
      final item = CommandPaletteItem(
        command: ProjectCommandDefinition.pushCurrentBranch,
        availability: const ProjectCommandAvailability.available(),
        label: label,
        description: description,
      );
      await _pumpHost(tester, items: [item]);
      await _openPalette(tester);

      expect(find.text(label), findsWidgets);
      expect(
        find.bySemanticsIdentifier(item.command.semanticId),
        findsOneWidget,
      );
      await tester.enterText(find.byKey(commandPaletteSearchKey), label);
      await tester.pump();
      expect(_resultKey(item), findsOneWidget);

      await tester.sendKeyEvent(LogicalKeyboardKey.escape);
      await tester.pumpAndSettle();
    }
    semantics.dispose();
  });
}

final _open = CommandPaletteItem(
  command: ProjectCommandDefinition.openRepository,
  availability: ProjectCommandAvailability.available(),
  label: 'Open repository',
  description: 'Open a Git repository from this workspace.',
);

final _push = CommandPaletteItem(
  command: ProjectCommandDefinition.pushCurrentBranch,
  availability: ProjectCommandAvailability.available(),
  label: 'Push current branch',
  description: 'Add the current branch push to the operation plan.',
);

final _renameUnavailable = CommandPaletteItem(
  command: ProjectCommandDefinition.renameSelection,
  availability: ProjectCommandAvailability.rejected(
    ProjectCommandRejectionReason.multipleSelection,
  ),
  label: 'Rename',
  description: 'Rename the selected explorer entry.',
  unavailableReason: 'Select exactly one item to rename.',
);

Finder _resultKey(CommandPaletteItem item) {
  return find.byKey(commandPaletteResultKey(item.command.commandId));
}

Future<void> _pumpHost(
  WidgetTester tester, {
  required List<CommandPaletteItem> items,
  ValueChanged<ProjectCommandId?>? onSelected,
}) async {
  tester.view.physicalSize = const Size(1000, 760);
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.resetPhysicalSize);
  addTearDown(tester.view.resetDevicePixelRatio);
  await tester.pumpWidget(
    MaterialApp(
      home: Builder(
        builder: (context) => Scaffold(
          body: Center(
            child: TextButton(
              key: const ValueKey<String>('open-command-palette'),
              onPressed: () async {
                final selected = await showCommandPaletteDialog(
                  context,
                  items: items,
                  title: 'Command palette',
                  searchHint: 'Search commands',
                  noResultsLabel: 'No matching commands',
                  closeLabel: 'Close',
                );
                onSelected?.call(selected);
              },
              child: const Text('Open'),
            ),
          ),
        ),
      ),
    ),
  );
}

Future<void> _openPalette(WidgetTester tester) async {
  await tester.tap(find.byKey(const ValueKey<String>('open-command-palette')));
  await tester.pumpAndSettle();
  expect(find.byKey(commandPaletteDialogKey), findsOneWidget);
  expect(
    tester.widget<TextField>(find.byKey(commandPaletteSearchKey)).focusNode,
    isNotNull,
  );
}
