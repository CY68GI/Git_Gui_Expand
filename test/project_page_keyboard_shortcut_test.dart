import 'dart:async';
import 'dart:io';
import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:git_gui_expand/core/localization/app_localizations.dart';
import 'package:git_gui_expand/core/models/app_models.dart';
import 'package:git_gui_expand/core/models/settings_models.dart';
import 'package:git_gui_expand/core/services/app_log_service.dart';
import 'package:git_gui_expand/core/services/app_storage_service.dart';
import 'package:git_gui_expand/core/services/folder_picker_service.dart';
import 'package:git_gui_expand/core/services/git_service.dart';
import 'package:git_gui_expand/core/services/installation_maintenance_service.dart';
import 'package:git_gui_expand/core/theme/app_theme.dart';
import 'package:git_gui_expand/features/dialogs/diagnostic_snapshot_dialog.dart';
import 'package:git_gui_expand/features/project/project_commands.dart';
import 'package:git_gui_expand/features/project/project_page.dart';
import 'package:git_gui_expand/features/project/widgets/command_palette.dart';
import 'package:git_gui_expand/features/repository/repository_controller.dart';
import 'package:git_gui_expand/l10n/app_l10n.dart';

void main() {
  setUpAll(() async {
    final fontLoader = FontLoader(AppSettings.defaultFontFamily)
      ..addFont(rootBundle.load('assets/fonts/NotoSansSC-Variable.ttf'));
    await fontLoader.load();
  });

  testWidgets('F2 opens one rename dialog without an unrelated frame', (
    tester,
  ) async {
    await _setViewport(tester);
    final harness = _ProjectKeyboardHarness.create();
    addTearDown(harness.dispose);
    await tester.pumpWidget(harness.app);
    await _pumpUi(tester);

    await tester.sendKeyEvent(LogicalKeyboardKey.f2);
    await _pumpUi(tester);

    expect(find.byType(AlertDialog), findsOneWidget);
    expect(
      find.descendant(
        of: find.byType(AlertDialog),
        matching: find.text('Rename'),
      ),
      findsOneWidget,
    );
  });

  testWidgets('repeated F2 does not queue a second rename dialog', (
    tester,
  ) async {
    await _setViewport(tester);
    final harness = _ProjectKeyboardHarness.create();
    addTearDown(harness.dispose);
    await tester.pumpWidget(harness.app);
    await _pumpUi(tester);

    await tester.sendKeyEvent(LogicalKeyboardKey.f2);
    await tester.sendKeyEvent(LogicalKeyboardKey.f2);
    await _pumpUi(tester);

    expect(find.byType(AlertDialog), findsOneWidget);
    await _pumpUi(tester);
    expect(find.byType(AlertDialog), findsOneWidget);
  });

  testWidgets('Ctrl+K opens the command palette on the next frame', (
    tester,
  ) async {
    await _setViewport(tester);
    final harness = _ProjectKeyboardHarness.create();
    addTearDown(harness.dispose);
    await tester.pumpWidget(harness.app);
    await _pumpUi(tester);

    await _sendControlShortcut(tester, LogicalKeyboardKey.keyK);
    await _pumpUi(tester);

    expect(find.byKey(commandPaletteDialogKey), findsOneWidget);
    expect(
      tester.widget<TextField>(find.byKey(commandPaletteSearchKey)).autofocus,
      isTrue,
    );
    await tester.sendKeyEvent(LogicalKeyboardKey.escape);
    await _pumpUi(tester);
    expect(find.byKey(commandPaletteDialogKey), findsNothing);
    await tester.sendKeyEvent(LogicalKeyboardKey.f2);
    await _pumpUi(tester);
    expect(find.byType(AlertDialog), findsOneWidget);
    await tester.tap(
      find.descendant(
        of: find.byType(AlertDialog),
        matching: find.text('Cancel'),
      ),
    );
    await tester.pumpAndSettle();
  });

  testWidgets('Ctrl+K yields to modals and editable focus', (tester) async {
    await _setViewport(tester);
    final harness = _ProjectKeyboardHarness.create();
    addTearDown(harness.dispose);
    await tester.pumpWidget(harness.app);
    await _pumpUi(tester);

    await tester.sendKeyEvent(LogicalKeyboardKey.f2);
    await _pumpUi(tester);
    await _sendControlShortcut(tester, LogicalKeyboardKey.keyK);
    await tester.pump();
    expect(find.byKey(commandPaletteDialogKey), findsNothing);
    expect(find.byType(AlertDialog), findsOneWidget);

    await tester.tap(
      find.descendant(
        of: find.byType(AlertDialog),
        matching: find.text('Cancel'),
      ),
    );
    await _pumpUi(tester);
    await tester.tap(find.byType(TextField));
    await tester.pump();
    await _sendControlShortcut(tester, LogicalKeyboardKey.keyK);
    await tester.pump();
    expect(find.byKey(commandPaletteDialogKey), findsNothing);
    FocusManager.instance.primaryFocus?.unfocus();
    await tester.pump();
  });

  testWidgets('palette exposes localized disabled reasons', (tester) async {
    await _setViewport(tester);
    final harness = _ProjectKeyboardHarness.create(selected: false);
    addTearDown(harness.dispose);
    await tester.pumpWidget(harness.app);
    await _pumpUi(tester);

    await _sendControlShortcut(tester, LogicalKeyboardKey.keyK);
    await _pumpUi(tester);
    await tester.enterText(find.byKey(commandPaletteSearchKey), 'rename');
    await tester.pump();

    expect(find.text('Select an item to rename.'), findsOneWidget);
    expect(
      find.byKey(
        commandPaletteResultKey(
          ProjectCommandDefinition.renameSelection.commandId,
        ),
      ),
      findsOneWidget,
    );
    await tester.sendKeyEvent(LogicalKeyboardKey.escape);
    await _pumpUi(tester);
  });

  testWidgets('palette rename preserves the existing confirmation surface', (
    tester,
  ) async {
    await _setViewport(tester);
    final harness = _ProjectKeyboardHarness.create();
    addTearDown(harness.dispose);
    await tester.pumpWidget(harness.app);
    await _pumpUi(tester);

    await _sendControlShortcut(tester, LogicalKeyboardKey.keyK);
    await _pumpUi(tester);
    await tester.enterText(find.byKey(commandPaletteSearchKey), 'rename');
    await tester.sendKeyEvent(LogicalKeyboardKey.enter);
    await _pumpUi(tester);

    expect(find.byKey(commandPaletteDialogKey), findsNothing);
    expect(find.byType(AlertDialog), findsOneWidget);
    expect(
      find.descendant(
        of: find.byType(AlertDialog),
        matching: find.byType(TextField),
      ),
      findsOneWidget,
    );
    expect(
      File(
        '${harness.controller.repositoryPath}${Platform.pathSeparator}'
        'tracked.txt',
      ).existsSync(),
      isTrue,
    );
    await tester.tap(find.text('Cancel'));
    await tester.pumpAndSettle();
    expect(harness.controller.pendingOperations, isEmpty);
    expect(
      File(
        '${harness.controller.repositoryPath}${Platform.pathSeparator}'
        'renamed.txt',
      ).existsSync(),
      isFalse,
    );
  });

  testWidgets('palette push and diagnostics use production command paths', (
    tester,
  ) async {
    await _setViewport(tester);
    final harness = _ProjectKeyboardHarness.create();
    addTearDown(harness.dispose);
    await tester.pumpWidget(harness.app);
    await _pumpUi(tester);

    await _sendControlShortcut(tester, LogicalKeyboardKey.keyK);
    await _pumpUi(tester);
    await tester.enterText(find.byKey(commandPaletteSearchKey), 'push');
    await tester.sendKeyEvent(LogicalKeyboardKey.enter);
    await _pumpUi(tester);
    expect(find.textContaining('Add push of'), findsOneWidget);
    await tester.tap(find.text('Cancel'));
    await _pumpUi(tester);

    await _sendControlShortcut(tester, LogicalKeyboardKey.keyK);
    await _pumpUi(tester);
    await tester.enterText(find.byKey(commandPaletteSearchKey), 'diagnostics');
    await tester.sendKeyEvent(LogicalKeyboardKey.enter);
    await _pumpUi(tester);
    expect(find.byKey(commandPaletteDialogKey), findsNothing);
    expect(find.byKey(diagnosticSnapshotDialogKey), findsOneWidget);
    await tester.tap(
      find.descendant(
        of: find.byKey(diagnosticSnapshotDialogKey),
        matching: find.text('Close'),
      ),
    );
    await tester.pumpAndSettle();
    expect(
      harness.logger.detailEventIds,
      contains('keyboard.command.completed'),
    );
    FocusManager.instance.primaryFocus?.unfocus();
    await tester.pump();
  });

  testWidgets('Ctrl+O is deduplicated while the picker is open', (
    tester,
  ) async {
    await _setViewport(tester);
    final harness = _ProjectKeyboardHarness.create();
    addTearDown(harness.dispose);
    harness.folderPicker.completer = Completer<String?>();
    await tester.pumpWidget(harness.app);
    await _pumpUi(tester);

    await _sendControlShortcut(tester, LogicalKeyboardKey.keyO);
    await _sendControlShortcut(tester, LogicalKeyboardKey.keyO);
    await tester.pump();

    expect(harness.folderPicker.repositoryPickerCalls, 1);
    harness.folderPicker.completer!.complete(null);
    await _pumpUi(tester);
  });

  testWidgets('extra modifiers do not invoke Ctrl+O', (tester) async {
    await _setViewport(tester);
    final harness = _ProjectKeyboardHarness.create();
    addTearDown(harness.dispose);
    await tester.pumpWidget(harness.app);
    await _pumpUi(tester);

    await tester.sendKeyDownEvent(LogicalKeyboardKey.controlLeft);
    await tester.sendKeyDownEvent(LogicalKeyboardKey.shiftLeft);
    await tester.sendKeyEvent(LogicalKeyboardKey.keyO);
    await tester.sendKeyUpEvent(LogicalKeyboardKey.shiftLeft);
    await tester.sendKeyUpEvent(LogicalKeyboardKey.controlLeft);
    await tester.pump();

    expect(harness.folderPicker.repositoryPickerCalls, 0);
  });

  testWidgets('an open dialog blocks project shortcuts', (tester) async {
    await _setViewport(tester);
    final harness = _ProjectKeyboardHarness.create();
    addTearDown(harness.dispose);
    await tester.pumpWidget(harness.app);
    await _pumpUi(tester);

    await tester.sendKeyEvent(LogicalKeyboardKey.f2);
    await _pumpUi(tester);
    expect(find.byType(AlertDialog), findsOneWidget);

    await _sendControlShortcut(tester, LogicalKeyboardKey.keyO);
    await tester.pump();

    expect(harness.folderPicker.repositoryPickerCalls, 0);
    expect(find.byType(AlertDialog), findsOneWidget);
  });

  testWidgets('commit text focus keeps F2 out of the workspace commands', (
    tester,
  ) async {
    await _setViewport(tester);
    final harness = _ProjectKeyboardHarness.create();
    addTearDown(harness.dispose);
    await tester.pumpWidget(harness.app);
    await _pumpUi(tester);

    await tester.tap(find.byType(TextField));
    await tester.pump();
    await tester.sendKeyEvent(LogicalKeyboardKey.f2);
    await _pumpUi(tester);

    expect(find.byType(AlertDialog), findsNothing);
    expect(harness.controller.isBusy, isFalse);
  });

  testWidgets('busy state disables rename button and shortcut', (tester) async {
    await _setViewport(tester);
    final harness = _ProjectKeyboardHarness.create();
    addTearDown(harness.dispose);
    await tester.pumpWidget(harness.app);
    await _pumpUi(tester);

    harness.controller.setBusyForTest(true);
    await tester.pump();
    final renameButton = find.descendant(
      of: find.byKey(const ValueKey('command:explorer.rename-selection')),
      matching: find.byType(TextButton),
    );
    expect(tester.widget<TextButton>(renameButton).onPressed, isNull);

    await tester.sendKeyEvent(LogicalKeyboardKey.f2);
    await _pumpUi(tester);
    expect(find.byType(AlertDialog), findsNothing);
  });

  testWidgets('no selection reports the shared localized rename rejection', (
    tester,
  ) async {
    await _setViewport(tester);
    final harness = _ProjectKeyboardHarness.create(selected: false);
    addTearDown(harness.dispose);
    await tester.pumpWidget(harness.app);
    await _pumpUi(tester);

    await tester.sendKeyEvent(LogicalKeyboardKey.f2);
    await tester.pump();

    expect(find.byType(AlertDialog), findsNothing);
    expect(
      find.text(
        const AppLocalizations(AppLocalizations.english).tr(
          projectCommandRejectionMessageKey(
            ProjectCommandId.renameSelection,
            ProjectCommandRejectionReason.noSelection,
          )!,
        ),
      ),
      findsOneWidget,
    );
  });

  testWidgets('closing rename restores the workspace command focus', (
    tester,
  ) async {
    await _setViewport(tester);
    final harness = _ProjectKeyboardHarness.create();
    addTearDown(harness.dispose);
    await tester.pumpWidget(harness.app);
    await _pumpUi(tester);

    await tester.sendKeyEvent(LogicalKeyboardKey.f2);
    await _pumpUi(tester);
    await tester.tap(
      find.descendant(
        of: find.byType(AlertDialog),
        matching: find.text('Cancel'),
      ),
    );
    await _pumpUi(tester);
    expect(find.byType(AlertDialog), findsNothing);

    await tester.sendKeyEvent(LogicalKeyboardKey.f2);
    await _pumpUi(tester);
    expect(find.byType(AlertDialog), findsOneWidget);
  });

  testWidgets('toolbar controls use the shared command availability', (
    tester,
  ) async {
    final semantics = tester.ensureSemantics();
    await _setViewport(tester);
    final harness = _ProjectKeyboardHarness.create(selected: false);
    addTearDown(harness.dispose);
    await tester.pumpWidget(harness.app);
    await _pumpUi(tester);

    final renameSemantics = tester.getSemantics(
      find.bySemanticsIdentifier(
        ProjectCommandDefinition.renameSelection.semanticId,
      ),
    );
    expect(renameSemantics.label, 'Rename');
    expect(
      renameSemantics.getSemanticsData().flagsCollection.isEnabled,
      ui.Tristate.isFalse,
    );
    expect(renameSemantics.hint, contains('Select an item to rename.'));
    final pushSemantics = tester.getSemantics(
      find.bySemanticsIdentifier(
        ProjectCommandDefinition.pushCurrentBranch.semanticId,
      ),
    );
    expect(pushSemantics.hint, contains('Ctrl+Shift+U'));
    expect(
      pushSemantics.getSemanticsData().flagsCollection.isEnabled,
      ui.Tristate.isTrue,
    );

    for (final commandId in const [
      ProjectCommandId.cutSelection,
      ProjectCommandId.copySelection,
      ProjectCommandId.pasteSelection,
      ProjectCommandId.renameSelection,
      ProjectCommandId.deleteSelection,
    ]) {
      final control = _operationControl(commandId);
      expect(tester.widget<TextButton>(control).onPressed, isNull);
    }
    expect(
      tester
          .widget<TextButton>(
            _operationControl(ProjectCommandId.pushCurrentBranch),
          )
          .onPressed,
      isNotNull,
    );
    expect(
      find.byKey(const ValueKey('command:repository.refresh')),
      findsNWidgets(2),
    );

    harness.controller.setSelectionForTest({'tracked.txt'});
    await tester.pump();
    for (final commandId in const [
      ProjectCommandId.cutSelection,
      ProjectCommandId.copySelection,
      ProjectCommandId.renameSelection,
      ProjectCommandId.deleteSelection,
    ]) {
      expect(
        tester.widget<TextButton>(_operationControl(commandId)).onPressed,
        isNotNull,
      );
    }
    expect(
      tester
          .widget<TextButton>(
            _operationControl(ProjectCommandId.pasteSelection),
          )
          .onPressed,
      isNull,
    );

    harness.controller.setClipboardForTest();
    await tester.pump();
    expect(
      tester
          .widget<TextButton>(
            _operationControl(ProjectCommandId.pasteSelection),
          )
          .onPressed,
      isNotNull,
    );
    semantics.dispose();
  });
}

class _ProjectKeyboardHarness {
  _ProjectKeyboardHarness._({
    required this.root,
    required this.data,
    required this.logger,
    required this.controller,
    required this.folderPicker,
  });

  final Directory root;
  final Directory data;
  final _MemoryLogService logger;
  final _PreparedRepositoryController controller;
  final _FakeFolderPicker folderPicker;

  static _ProjectKeyboardHarness create({bool selected = true}) {
    final root = Directory(
      '${Directory.current.path}${Platform.pathSeparator}build'
      '${Platform.pathSeparator}test_runtime'
      '${Platform.pathSeparator}keyboard_'
      '${DateTime.now().microsecondsSinceEpoch}',
    );
    final data = Directory('${root.path}${Platform.pathSeparator}data');
    final repository = Directory(
      '${root.path}${Platform.pathSeparator}repository',
    );
    repository.createSync(recursive: true);
    File('${repository.path}${Platform.pathSeparator}tracked.txt')
        .writeAsStringSync('tracked');
    _gitSync(repository, ['init', '-b', 'main']);
    _gitSync(repository, ['config', 'user.name', 'Keyboard Fixture']);
    _gitSync(repository, ['config', 'user.email', 'keyboard@example.invalid']);
    _gitSync(repository, ['add', '-A']);
    _gitSync(repository, ['commit', '-m', 'initial']);

    final storage = AppStorageService(softwareDirectoryOverride: data.path);
    final logger = _MemoryLogService()..setLocale(AppLocalizations.english);
    final controller = _PreparedRepositoryController(
      repository.path,
      logger,
      selected: selected,
    );
    final folderPicker = _FakeFolderPicker(
      storage: storage,
      logService: logger,
    );
    return _ProjectKeyboardHarness._(
      root: root,
      data: data,
      logger: logger,
      controller: controller,
      folderPicker: folderPicker,
    );
  }

  Widget get app => MaterialApp(
    locale: AppLocalizations.english,
    supportedLocales: AppLocalizations.supportedLocales,
    localizationsDelegates: const [
      AppL10n.delegate,
      GlobalMaterialLocalizations.delegate,
      GlobalWidgetsLocalizations.delegate,
      GlobalCupertinoLocalizations.delegate,
    ],
    theme: AppTheme.light(fontFamily: AppSettings.defaultFontFamily),
    builder: (context, child) => MediaQuery(
      data: MediaQuery.of(context).copyWith(textScaler: TextScaler.noScaling),
      child: child!,
    ),
    home: ProjectPage(
      repositoryController: controller,
      folderPickerService: folderPicker,
      maintenanceService: const _FakeMaintenanceService(),
      logService: logger,
      onThemeModeChanged: (_) {},
      onColorSchemeChanged: (_) {},
      onFontFamilyChanged: (_) {},
      onFontScaleChanged: (_) {},
      onLanguagePreferenceChanged: (_) {},
    ),
  );

  Future<void> dispose() async {
    if (await root.exists()) {
      await root.delete(recursive: true);
    }
  }
}

class _PreparedRepositoryController extends RepositoryController {
  _PreparedRepositoryController(
    String repositoryPath,
    AppLogService logger, {
    required bool selected,
  }) : super(gitService: GitService(repositoryPath), logService: logger) {
    this.repositoryPath = repositoryPath;
    projectName = 'keyboard-fixture';
    branch = 'main';
    repositoryStats = const RepositoryStats(
      totalBytes: 8,
      fileCount: 1,
      directoryCount: 0,
    );
    const entry = RepositoryEntry(
      relativePath: 'tracked.txt',
      name: 'tracked.txt',
      kind: EntryKind.file,
      size: 7,
    );
    leftPanel = ExplorerPanelState(
      entries: const [entry],
      selectedPaths: selected ? const {'tracked.txt'} : const {},
    );
    rightPanel = const ExplorerPanelState(entries: [entry]);
  }

  @override
  Future<void> initialize() async {}

  void setBusyForTest(bool value) {
    isBusy = value;
    notifyListeners();
  }

  void setSelectionForTest(Set<String> paths) {
    leftPanel = leftPanel.copyWith(selectedPaths: paths);
    notifyListeners();
  }

  void setClipboardForTest() {
    clipboard = const ExplorerSelection(
      paths: ['tracked.txt'],
      mode: ClipboardMode.cut,
    );
    notifyListeners();
  }
}

class _FakeFolderPicker extends FolderPickerService {
  _FakeFolderPicker({required super.storage, required super.logService});

  Completer<String?>? completer;
  int repositoryPickerCalls = 0;

  @override
  Future<String?> pickRepositoryFolder({String? initialDirectory}) {
    repositoryPickerCalls += 1;
    return completer?.future ?? Future<String?>.value();
  }
}

class _MemoryLogService extends AppLogService {
  final List<String> detailEventIds = [];
  final List<({String eventId, Map<String, String> details})> detailEvents = [];

  @override
  void detailEvent(
    String area,
    String eventId, {
    Map<String, String> details = const {},
  }) {
    detailEventIds.add(eventId);
    detailEvents.add((eventId: eventId, details: Map.unmodifiable(details)));
  }

  @override
  void infoEvent(
    String area,
    String eventId, {
    Map<String, String> details = const {},
  }) {}

  @override
  void warningEvent(
    String area,
    String eventId, {
    Map<String, String> details = const {},
  }) {}

  @override
  void errorEvent(
    String area,
    String eventId, {
    Map<String, String> details = const {},
  }) {}

  @override
  Future<void> flush() async {}
}

class _FakeMaintenanceService extends InstallationMaintenanceService {
  const _FakeMaintenanceService();

  @override
  Future<MaintenanceScanResult> scan() async {
    return const MaintenanceScanResult(
      softwareDirectory: '',
      currentVersion: '',
      items: [],
    );
  }

  @override
  Future<void> scheduleLauncherSelfUpdate() async {}
}

Future<void> _setViewport(WidgetTester tester) async {
  tester.view.physicalSize = const Size(1600, 900);
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.resetPhysicalSize);
  addTearDown(tester.view.resetDevicePixelRatio);
}

Future<void> _pumpUi(WidgetTester tester) async {
  await tester.pump();
  await tester.pump(const Duration(milliseconds: 350));
}

void _gitSync(Directory directory, List<String> arguments) {
  final result = Process.runSync(
    'git',
    arguments,
    workingDirectory: directory.path,
    runInShell: false,
  );
  if (result.exitCode != 0) {
    throw StateError(
      'git ${arguments.join(' ')} failed:\n'
      '${result.stdout}\n${result.stderr}',
    );
  }
}

Future<void> _sendControlShortcut(
  WidgetTester tester,
  LogicalKeyboardKey key,
) async {
  await tester.sendKeyDownEvent(LogicalKeyboardKey.controlLeft);
  await tester.sendKeyEvent(key);
  await tester.sendKeyUpEvent(LogicalKeyboardKey.controlLeft);
}

Finder _operationControl(ProjectCommandId commandId) {
  return find.descendant(
    of: find.byKey(ValueKey('command:${commandId.value}')),
    matching: find.byType(TextButton),
  );
}
