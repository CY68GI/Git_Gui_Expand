import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:git_gui_expand/core/accessibility/accessible_identities.dart';
import 'package:git_gui_expand/core/models/app_models.dart';
import 'package:git_gui_expand/features/commit/commit_panel.dart';
import 'package:git_gui_expand/features/repository/repository_controller.dart';
import 'package:git_gui_expand/l10n/app_l10n.dart';

void main() {
  testWidgets('commit workspace opens review from header and file row', (
    tester,
  ) async {
    final semantics = tester.ensureSemantics();
    tester.view.physicalSize = const Size(1400, 800);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    final controller = RepositoryController()
      ..branch = 'main'
      ..changedFiles = const [
        GitFileStatus(path: 'alpha.txt', indexCode: ' ', worktreeCode: 'M'),
      ];
    addTearDown(controller.dispose);
    var reviewAll = 0;
    String? reviewedPath;

    await tester.pumpWidget(
      MaterialApp(
        locale: const Locale('en'),
        supportedLocales: AppL10n.supportedLocales,
        localizationsDelegates: const [
          AppL10n.delegate,
          GlobalMaterialLocalizations.delegate,
          GlobalWidgetsLocalizations.delegate,
          GlobalCupertinoLocalizations.delegate,
        ],
        home: Scaffold(
          body: SizedBox(
            height: 240,
            child: CommitPanel(
              controller: controller,
              showOutcome: (_) {},
              onTextEditingChanged: (_) {},
              onPushRequested: () {},
              onManageRemotes: () {},
              onManageBranches: () {},
              onManageStashes: () {},
              onPlanRequested: () async {},
              onReviewChanges: () => reviewAll++,
              onReviewFile: (status) => reviewedPath = status.path,
            ),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();

    for (final commandId in const [
      'review.changes',
      'index.stage-all',
      'commit.create',
      'repository.push-current-branch',
    ]) {
      expect(
        find.bySemanticsIdentifier(AccessibleIdentities.command(commandId)),
        findsOneWidget,
      );
    }
    expect(find.bySemanticsIdentifier('review.file:alpha.txt'), findsOneWidget);
    final review = tester.getSemantics(
      find.bySemanticsIdentifier(
        AccessibleIdentities.command('review.changes'),
      ),
    );
    expect(review.label, 'Review changes');
    expect(review.getSemanticsData().flagsCollection.isButton, isTrue);
    expect(
      review.getSemanticsData().flagsCollection.isEnabled,
      ui.Tristate.isTrue,
    );

    await tester.tap(find.byKey(const Key('commit-review-changes')));
    expect(reviewAll, 1);
    await tester.tap(find.text('alpha.txt'));
    expect(reviewedPath, 'alpha.txt');
    expect(controller.changedFiles.single.path, 'alpha.txt');
    expect(controller.pendingOperations, isEmpty);
    semantics.dispose();
  });

  testWidgets(
    'commit controls announce a local operation lock instead of an empty tree',
    (tester) async {
      final semantics = tester.ensureSemantics();
      tester.view.physicalSize = const Size(1400, 800);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);
      final controller = _LockedRepositoryController()..branch = 'main';
      addTearDown(controller.dispose);

      await tester.pumpWidget(
        MaterialApp(
          locale: const Locale('en'),
          supportedLocales: AppL10n.supportedLocales,
          localizationsDelegates: const [
            AppL10n.delegate,
            GlobalMaterialLocalizations.delegate,
            GlobalWidgetsLocalizations.delegate,
            GlobalCupertinoLocalizations.delegate,
          ],
          home: Scaffold(
            body: SizedBox(
              height: 240,
              child: CommitPanel(
                controller: controller,
                showOutcome: (_) {},
                onTextEditingChanged: (_) {},
                onPushRequested: () {},
                onManageRemotes: () {},
                onManageBranches: () {},
                onManageStashes: () {},
                onPlanRequested: () async {},
                onReviewChanges: () {},
                onReviewFile: (_) {},
              ),
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();

      final commit = tester.getSemantics(
        find.bySemanticsIdentifier(
          AccessibleIdentities.command('commit.create'),
        ),
      );
      expect(commit.hint, 'Another operation is still running.');
      expect(
        commit.getSemanticsData().flagsCollection.isEnabled,
        ui.Tristate.isFalse,
      );
      semantics.dispose();
    },
  );
}

class _LockedRepositoryController extends RepositoryController {
  @override
  bool get localOperationsLocked => true;
}
