import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:git_gui_expand/core/localization/app_localizations.dart';
import 'package:git_gui_expand/core/models/workspace_diagnostic_snapshot.dart';
import 'package:git_gui_expand/features/dialogs/diagnostic_snapshot_dialog.dart';
import 'package:git_gui_expand/l10n/app_l10n.dart';

void main() {
  testWidgets('preview is selectable and copy uses the exact displayed text', (
    tester,
  ) async {
    String? copiedText;
    int? copiedLength;
    const preview = '{\n  "schemaVersion": 1,\n  "branch": "main"\n}';

    await tester.pumpWidget(
      MaterialApp(
        localizationsDelegates: AppL10n.localizationsDelegates,
        supportedLocales: AppL10n.supportedLocales,
        home: Scaffold(
          body: DiagnosticSnapshotDialog(
            snapshot: _snapshot(),
            text: preview,
            clipboardWriter: (text) async {
              copiedText = text;
            },
            onCopied: (length) => copiedLength = length,
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();

    final selectable = tester.widget<SelectableText>(
      find.byKey(diagnosticSnapshotPreviewKey),
    );
    expect(selectable.data, preview);
    expect(find.byKey(diagnosticSnapshotCopiedKey), findsNothing);

    await tester.tap(find.byKey(diagnosticSnapshotCopyKey));
    await tester.pumpAndSettle();

    expect(copiedText, preview);
    expect(copiedLength, preview.length);
    expect(find.byKey(diagnosticSnapshotCopiedKey), findsOneWidget);
    expect(
      tester
          .widget<SelectableText>(find.byKey(diagnosticSnapshotPreviewKey))
          .data,
      preview,
    );
  });

  testWidgets('preview and copy labels follow every supported locale', (
    tester,
  ) async {
    for (final locale in AppLocalizations.supportedLocales) {
      final l10n = AppLocalizations(locale);
      await tester.pumpWidget(
        MaterialApp(
          locale: locale,
          supportedLocales: AppLocalizations.supportedLocales,
          localizationsDelegates: AppL10n.localizationsDelegates,
          home: Scaffold(
            body: DiagnosticSnapshotDialog(
              snapshot: _snapshot(),
              text: '{"schemaVersion":1}',
              clipboardWriter: (_) async {},
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.text(l10n.tr('workspaceDiagnostics')), findsOneWidget);
      expect(find.text(l10n.tr('copyDiagnostics')), findsOneWidget);
      expect(find.byKey(diagnosticSnapshotPreviewKey), findsOneWidget);
    }
  });

  testWidgets('preview semantics expose the exact diagnostic text', (
    tester,
  ) async {
    final semantics = tester.ensureSemantics();
    const preview = '{\n  "schemaVersion": 1,\n  "branch": "main"\n}';

    await tester.pumpWidget(
      MaterialApp(
        localizationsDelegates: AppL10n.localizationsDelegates,
        supportedLocales: AppL10n.supportedLocales,
        home: Scaffold(
          body: DiagnosticSnapshotDialog(
            snapshot: _snapshot(),
            text: preview,
            clipboardWriter: (_) async {},
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();

    final node = tester.getSemantics(find.byKey(diagnosticSnapshotPreviewKey));
    expect(node.label, contains(preview));
    expect(
      tester
          .widget<SelectableText>(find.byKey(diagnosticSnapshotPreviewKey))
          .data,
      preview,
    );
    semantics.dispose();
  });
}

WorkspaceDiagnosticSnapshot _snapshot() {
  return WorkspaceDiagnosticSnapshot(
    appVersion: '0.11.0',
    repository: DiagnosticRepositoryContext(
      isOpen: true,
      displayName: 'sample-repository',
      localPath: 'C:\\Projects\\sample-repository',
      branch: 'main',
      hasUpstream: true,
      syncKind: 'tracked',
      syncRelation: 'upToDate',
      ahead: 0,
      behind: 0,
      worktreeClean: true,
      changedFileCount: 0,
      remotes: const [],
    ),
    explorer: DiagnosticExplorerContext(
      activeSide: 'left',
      left: DiagnosticExplorerPanel(
        side: 'left',
        relativePath: '',
        entryCount: 0,
        selectedPaths: const [],
        isLoading: false,
        hasError: false,
      ),
      right: DiagnosticExplorerPanel(
        side: 'right',
        relativePath: '',
        entryCount: 0,
        selectedPaths: const [],
        isLoading: false,
        hasError: false,
      ),
    ),
    commands: const [],
    pendingOperations: const [],
    state: const DiagnosticWorkspaceState(
      isInitializing: false,
      isBusy: false,
      isExecutingPlan: false,
      planCurrentStep: 0,
      planTotalSteps: 0,
      hasWorkspaceError: false,
      reviewVisible: false,
      reviewLoading: false,
      reviewHasError: false,
    ),
  );
}
