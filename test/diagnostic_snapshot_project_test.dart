import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:git_gui_expand/core/localization/app_localizations.dart';
import 'package:git_gui_expand/core/models/app_models.dart';
import 'package:git_gui_expand/core/models/settings_models.dart';
import 'package:git_gui_expand/core/services/app_log_service.dart';
import 'package:git_gui_expand/core/services/git_service.dart';
import 'package:git_gui_expand/core/services/installation_maintenance_service.dart';
import 'package:git_gui_expand/core/theme/app_theme.dart';
import 'package:git_gui_expand/features/dialogs/diagnostic_snapshot_dialog.dart';
import 'package:git_gui_expand/features/project/project_page.dart';
import 'package:git_gui_expand/features/repository/repository_controller.dart';
import 'package:git_gui_expand/l10n/app_l10n.dart';

void main() {
  testWidgets('diagnostic preview and copy leave repository state unchanged', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(2000, 1000);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    final logger = _RecordingLogService();
    final controller = _DiagnosticController(logger);
    final originalSelection = controller.leftPanel.selectedPaths.toList();
    final originalPlanLength = controller.pendingOperations.length;
    final originalClipboard = controller.clipboard;
    String? clipboardText;
    final messenger =
        TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger;
    messenger.setMockMethodCallHandler(SystemChannels.platform, (call) async {
      if (call.method == 'Clipboard.setData') {
        clipboardText = (call.arguments as Map<Object?, Object?>)['text']
            as String?;
      }
      return null;
    });
    addTearDown(
      () => messenger.setMockMethodCallHandler(SystemChannels.platform, null),
    );

    await tester.pumpWidget(
      MaterialApp(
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
          data: MediaQuery.of(
            context,
          ).copyWith(textScaler: TextScaler.noScaling),
          child: child!,
        ),
        home: ProjectPage(
          repositoryController: controller,
          maintenanceService: const _NoopMaintenanceService(),
          logService: logger,
          onThemeModeChanged: (_) {},
          onColorSchemeChanged: (_) {},
          onFontFamilyChanged: (_) {},
          onFontScaleChanged: (_) {},
          onLanguagePreferenceChanged: (_) {},
        ),
      ),
    );
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 350));

    await tester.tap(find.byIcon(Icons.monitor_heart_outlined));
    await tester.pumpAndSettle();

    final preview = tester
        .widget<SelectableText>(find.byKey(diagnosticSnapshotPreviewKey))
        .data;
    expect(preview, contains('"branch": "main"'));
    expect(preview, contains('explorer.cut-selection'));
    expect(preview, isNot(contains('private-clipboard.txt')));
    expect(controller.repositoryPath, 'C:\\Projects\\diagnostic-fixture');
    expect(controller.leftPanel.selectedPaths, originalSelection);
    expect(controller.pendingOperations, hasLength(originalPlanLength));
    expect(controller.clipboard, same(originalClipboard));

    await tester.tap(find.byKey(diagnosticSnapshotCopyKey));
    await tester.pumpAndSettle();

    expect(clipboardText, preview);
    expect(controller.repositoryPath, 'C:\\Projects\\diagnostic-fixture');
    expect(controller.leftPanel.selectedPaths, originalSelection);
    expect(controller.pendingOperations, hasLength(originalPlanLength));
    expect(controller.clipboard, same(originalClipboard));
    expect(logger.eventIds, contains('diagnostics.snapshot.generated'));
    expect(logger.eventIds, contains('diagnostics.snapshot.copied'));
    final loggedDetails = logger.details.values
        .expand((details) => details.values)
        .join('|');
    expect(loggedDetails, isNot(contains('C:\\Projects\\diagnostic-fixture')));
    expect(loggedDetails, isNot(contains('tracked.txt')));
    expect(loggedDetails, isNot(contains('private-clipboard.txt')));
  });
}

class _DiagnosticController extends RepositoryController {
  _DiagnosticController(AppLogService logger)
    : super(
        gitService: GitService('C:\\Projects\\diagnostic-fixture'),
        logService: logger,
      ) {
    repositoryPath = 'C:\\Projects\\diagnostic-fixture';
    projectName = 'diagnostic-fixture';
    branch = 'main';
    repositoryStats = const RepositoryStats(
      totalBytes: 8,
      fileCount: 1,
      directoryCount: 0,
    );
    leftPanel = const ExplorerPanelState(
      entries: [
        RepositoryEntry(
          relativePath: 'tracked.txt',
          name: 'tracked.txt',
          kind: EntryKind.file,
          size: 8,
        ),
      ],
      selectedPaths: {'tracked.txt'},
    );
    rightPanel = const ExplorerPanelState();
    clipboard = const ExplorerSelection(
      paths: ['private-clipboard.txt'],
      mode: ClipboardMode.copy,
    );
  }

  @override
  Future<void> initialize() async {}
}

class _RecordingLogService extends AppLogService {
  final List<String> eventIds = [];
  final Map<String, Map<String, String>> details = {};

  @override
  void detailEvent(
    String area,
    String eventId, {
    Map<String, String> details = const {},
  }) {
    eventIds.add(eventId);
    this.details[eventId] = Map.unmodifiable(details);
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
}

class _NoopMaintenanceService extends InstallationMaintenanceService {
  const _NoopMaintenanceService();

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
