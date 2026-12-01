import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter/semantics.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:git_gui_expand/core/accessibility/accessible_identities.dart';
import 'package:git_gui_expand/core/models/app_models.dart';
import 'package:git_gui_expand/core/models/settings_models.dart';
import 'package:git_gui_expand/features/explorer/file_explorer_panel.dart';
import 'package:git_gui_expand/features/repository/repository_controller.dart';
import 'package:git_gui_expand/l10n/app_l10n.dart';

void main() {
  testWidgets('left and right explorers expose distinct stable row semantics', (
    tester,
  ) async {
    _configureView(tester);
    final semantics = tester.ensureSemantics();
    final controller = _createController();
    addTearDown(controller.dispose);

    await tester.pumpWidget(
      _ExplorerHarness(
        controller: controller,
        locale: const Locale('en'),
        brightness: Brightness.light,
        seedColor: Colors.green,
        fontScale: 1,
      ),
    );
    await tester.pumpAndSettle();

    final leftPanelId = AccessibleIdentities.explorerPanel('left');
    final rightPanelId = AccessibleIdentities.explorerPanel('right');
    final leftRowId = AccessibleIdentities.explorerRow(
      'left',
      'docs/README.md',
    );
    final rightRowId = AccessibleIdentities.explorerRow(
      'right',
      'docs/README.md',
    );
    final leftDirectoryId = AccessibleIdentities.explorerRow('left', 'src');

    expect(leftPanelId, isNot(rightPanelId));
    expect(leftRowId, isNot(rightRowId));
    expect(find.bySemanticsIdentifier(leftPanelId), findsOneWidget);
    expect(find.bySemanticsIdentifier(rightPanelId), findsOneWidget);
    expect(find.bySemanticsIdentifier(leftRowId), findsOneWidget);
    expect(find.bySemanticsIdentifier(rightRowId), findsOneWidget);
    expect(find.bySemanticsIdentifier(leftDirectoryId), findsOneWidget);

    final leftPanel = tester.getSemantics(find.byKey(ValueKey(leftPanelId)));
    final rightPanel = tester.getSemantics(find.byKey(ValueKey(rightPanelId)));
    final leftRow = tester.getSemantics(find.byKey(ValueKey(leftRowId)));
    final rightRow = tester.getSemantics(find.byKey(ValueKey(rightRowId)));

    expect(leftPanel.identifier, leftPanelId);
    expect(leftPanel.label, 'Left explorer');
    expect(leftPanel.value, contains('sample_repo'));
    expect(leftPanel.value, contains('1 selected'));
    expect(
      leftPanel.getSemanticsData().flagsCollection.isSelected,
      ui.Tristate.isTrue,
    );
    expect(rightPanel.identifier, rightPanelId);
    expect(rightPanel.label, 'Right explorer');
    expect(
      rightPanel.getSemanticsData().flagsCollection.isSelected,
      ui.Tristate.isFalse,
    );

    expect(leftRow.identifier, leftRowId);
    expect(leftRow.label, 'README.md');
    expect(leftRow.value, contains('Left explorer'));
    expect(leftRow.value, contains('docs/README.md'));
    expect(leftRow.value, contains('Files'));
    expect(leftRow.value, contains('Size: 128 B'));
    expect(leftRow.value, contains('Status: M'));
    expect(leftRow.hint, 'Open with default app');
    expect(leftRow.getSemanticsData().flagsCollection.isButton, isTrue);
    expect(
      leftRow.getSemanticsData().flagsCollection.isSelected,
      ui.Tristate.isTrue,
    );
    expect(leftRow.getSemanticsData().hasAction(SemanticsAction.tap), isTrue);

    expect(rightRow.identifier, rightRowId);
    expect(rightRow.value, contains('Right explorer'));
    expect(
      rightRow.getSemanticsData().flagsCollection.isSelected,
      ui.Tristate.isFalse,
    );

    final leftDirectory = tester.getSemantics(
      find.byKey(ValueKey(leftDirectoryId)),
    );
    expect(leftDirectory.identifier, leftDirectoryId);
    expect(leftDirectory.label, 'src');
    expect(leftDirectory.value, contains('Folder'));
    expect(leftDirectory.value, contains('Size: None'));
    expect(leftDirectory.value, contains('Status: None'));
    expect(leftDirectory.hint, 'Double-click a folder to open');
    semantics.dispose();
  });

  testWidgets(
    'explorer identities survive locale theme color and font changes',
    (tester) async {
      _configureView(tester);
      final semantics = tester.ensureSemantics();
      final controller = _createController();
      addTearDown(controller.dispose);
      final rowId = AccessibleIdentities.explorerRow('left', 'docs/README.md');
      final panelId = AccessibleIdentities.explorerPanel('left');

      final variants = <_LocaleVariant>[
        const _LocaleVariant(
          locale: Locale('en'),
          brightness: Brightness.light,
          seedColor: Colors.green,
          fontScale: 0.9,
          panelLabel: 'Left explorer',
          sideLabel: 'Left explorer',
          fileKind: 'Files',
          sizeLabel: 'Size',
          statusLabel: 'Status',
          openHint: 'Open with default app',
        ),
        const _LocaleVariant(
          locale: Locale.fromSubtags(languageCode: 'zh', scriptCode: 'Hans'),
          brightness: Brightness.dark,
          seedColor: Colors.blue,
          fontScale: 1.1,
          panelLabel: '左侧资源',
          sideLabel: '左侧资源',
          fileKind: '文件',
          sizeLabel: '大小',
          statusLabel: '状态',
          openHint: '用默认打开方式打开',
        ),
        const _LocaleVariant(
          locale: Locale.fromSubtags(languageCode: 'zh', scriptCode: 'Hant'),
          brightness: Brightness.light,
          seedColor: Colors.purple,
          fontScale: 1,
          panelLabel: '左側資源',
          sideLabel: '左側資源',
          fileKind: '檔案',
          sizeLabel: '大小',
          statusLabel: '狀態',
          openHint: '用預設開啟方式開啟',
        ),
      ];

      for (final variant in variants) {
        await tester.pumpWidget(
          _ExplorerHarness(
            controller: controller,
            locale: variant.locale,
            brightness: variant.brightness,
            seedColor: variant.seedColor,
            fontScale: variant.fontScale,
          ),
        );
        await tester.pumpAndSettle();

        expect(find.byKey(ValueKey(panelId)), findsOneWidget);
        expect(find.byKey(ValueKey(rowId)), findsOneWidget);
        final panel = tester.getSemantics(find.byKey(ValueKey(panelId)));
        final row = tester.getSemantics(find.byKey(ValueKey(rowId)));
        expect(panel.identifier, panelId);
        expect(row.identifier, rowId);
        expect(panel.label, variant.panelLabel);
        expect(row.value, contains(variant.sideLabel));
        expect(row.value, contains(variant.fileKind));
        expect(row.value, contains(variant.sizeLabel));
        expect(row.value, contains(variant.statusLabel));
        expect(row.hint, variant.openHint);
      }
      semantics.dispose();
    },
  );

  testWidgets('semantic row activation uses the explorer selection path', (
    tester,
  ) async {
    _configureView(tester);
    final semantics = tester.ensureSemantics();
    final controller = _createController();
    addTearDown(controller.dispose);

    await tester.pumpWidget(
      _ExplorerHarness(
        controller: controller,
        locale: const Locale('en'),
        brightness: Brightness.light,
        seedColor: Colors.green,
        fontScale: 1,
      ),
    );
    await tester.pumpAndSettle();

    expect(controller.leftPanel.selectedPaths, contains('docs/README.md'));
    final rowId = AccessibleIdentities.explorerRow('left', 'docs/README.md');
    tester.semantics.tap(
      find.semantics.byPredicate((node) => node.identifier == rowId),
    );
    await tester.pumpAndSettle();

    expect(
      controller.leftPanel.selectedPaths,
      isNot(contains('docs/README.md')),
    );
    expect(controller.activeSide, ExplorerSide.left);
    semantics.dispose();
  });

  testWidgets('keyboard Enter opens the focused directory row', (tester) async {
    _configureView(tester);
    final controller = _createNavigatingController();
    addTearDown(controller.dispose);

    await tester.pumpWidget(
      _ExplorerHarness(
        controller: controller,
        locale: const Locale('en'),
        brightness: Brightness.light,
        seedColor: Colors.green,
        fontScale: 1,
      ),
    );
    await tester.pumpAndSettle();

    final directoryId = AccessibleIdentities.explorerRow('left', 'src');
    final row = find.byKey(ValueKey(directoryId));
    Focus.of(tester.element(row)).requestFocus();
    await tester.pump();
    await tester.sendKeyEvent(LogicalKeyboardKey.enter);
    await tester.pumpAndSettle();

    expect(controller.activeSide, ExplorerSide.left);
    expect(controller.lastNavigatedSide, ExplorerSide.left);
    expect(controller.lastNavigatedPath, 'src');
  });
}

void _configureView(WidgetTester tester) {
  tester.view.physicalSize = const Size(2000, 900);
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.resetPhysicalSize);
  addTearDown(tester.view.resetDevicePixelRatio);
}

RepositoryController _createController() {
  return _populateExplorerPanels(RepositoryController());
}

_NavigatingRepositoryController _createNavigatingController() {
  return _populateExplorerPanels(_NavigatingRepositoryController());
}

T _populateExplorerPanels<T extends RepositoryController>(T controller) {
  const file = RepositoryEntry(
    relativePath: 'docs/README.md',
    name: 'README.md',
    kind: EntryKind.file,
    size: 128,
    statusCode: 'M',
  );
  const directory = RepositoryEntry(
    relativePath: 'src',
    name: 'src',
    kind: EntryKind.directory,
  );
  controller
    ..leftPanel = const ExplorerPanelState(
      entries: [directory, file],
      selectedPaths: {'docs/README.md'},
    )
    ..rightPanel = const ExplorerPanelState(entries: [directory, file]);
  return controller;
}

class _NavigatingRepositoryController extends RepositoryController {
  ExplorerSide? lastNavigatedSide;
  String? lastNavigatedPath;

  @override
  Future<void> navigate(ExplorerSide side, String relativePath) async {
    lastNavigatedSide = side;
    lastNavigatedPath = relativePath;
    setActiveSide(side);
  }
}

class _ExplorerHarness extends StatelessWidget {
  const _ExplorerHarness({
    required this.controller,
    required this.locale,
    required this.brightness,
    required this.seedColor,
    required this.fontScale,
  });

  final RepositoryController controller;
  final Locale locale;
  final Brightness brightness;
  final Color seedColor;
  final double fontScale;

  @override
  Widget build(BuildContext context) {
    final theme = ThemeData(
      brightness: brightness,
      colorScheme: ColorScheme.fromSeed(
        seedColor: seedColor,
        brightness: brightness,
      ),
    );
    return MaterialApp(
      theme: theme,
      locale: locale,
      localizationsDelegates: AppL10n.localizationsDelegates,
      supportedLocales: AppL10n.supportedLocales,
      builder: (context, child) {
        final media = MediaQuery.of(context);
        return MediaQuery(
          data: media.copyWith(textScaler: TextScaler.linear(fontScale)),
          child: child!,
        );
      },
      home: Scaffold(
        body: Padding(
          padding: const EdgeInsets.all(20),
          child: AnimatedBuilder(
            animation: controller,
            builder: (context, _) => Row(
              children: [
                Expanded(
                  child: FileExplorerPanel(
                    side: ExplorerSide.left,
                    state: controller.leftPanel,
                    rootPath: r'C:\Projects\sample_repo',
                    settings: AppSettings(fontScale: fontScale),
                    isActive: controller.activeSide == ExplorerSide.left,
                    controller: controller,
                    showOutcome: (_) {},
                  ),
                ),
                const SizedBox(width: 20),
                Expanded(
                  child: FileExplorerPanel(
                    side: ExplorerSide.right,
                    state: controller.rightPanel,
                    rootPath: r'C:\Projects\sample_repo',
                    settings: AppSettings(fontScale: fontScale),
                    isActive: controller.activeSide == ExplorerSide.right,
                    controller: controller,
                    showOutcome: (_) {},
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _LocaleVariant {
  const _LocaleVariant({
    required this.locale,
    required this.brightness,
    required this.seedColor,
    required this.fontScale,
    required this.panelLabel,
    required this.sideLabel,
    required this.fileKind,
    required this.sizeLabel,
    required this.statusLabel,
    required this.openHint,
  });

  final Locale locale;
  final Brightness brightness;
  final Color seedColor;
  final double fontScale;
  final String panelLabel;
  final String sideLabel;
  final String fileKind;
  final String sizeLabel;
  final String statusLabel;
  final String openHint;
}
