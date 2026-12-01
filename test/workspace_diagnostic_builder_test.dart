import 'package:flutter_test/flutter_test.dart';
import 'package:git_gui_expand/core/localization/app_localizations.dart';
import 'package:git_gui_expand/core/localization/localized_message.dart';
import 'package:git_gui_expand/core/models/app_models.dart';
import 'package:git_gui_expand/core/models/git_remote.dart';
import 'package:git_gui_expand/core/services/git_service.dart';
import 'package:git_gui_expand/features/project/project_commands.dart';
import 'package:git_gui_expand/features/project/workspace_diagnostic_builder.dart';
import 'package:git_gui_expand/features/repository/repository_controller.dart';

void main() {
  test(
    'builder captures live context without raw errors or clipboard data',
    () {
      var operationRunCount = 0;
      final controller = RepositoryController(
        gitService: GitService('C:\\Projects\\sample-repository'),
      );
      addTearDown(controller.dispose);
      controller.repositoryPath = 'C:\\Projects\\sample-repository';
      controller.projectName = 'sample-repository';
      controller.branch = 'main';
      controller.activeSide = ExplorerSide.right;
      controller.changedFiles = const [
        GitFileStatus(path: 'changed.txt', indexCode: ' ', worktreeCode: 'M'),
      ];
      controller.remotes = const [
        GitRemote(
          name: 'origin',
          fetchUrl: 'https://user:secret@example.com/repo.git?token=abc',
          pushUrl: 'https://user:secret@example.com/repo.git?token=abc',
          platform: GitRemotePlatform.github,
        ),
      ];
      controller.leftPanel = const ExplorerPanelState(
        relativePath: 'src',
        entries: [
          RepositoryEntry(
            relativePath: 'src/a.dart',
            name: 'a.dart',
            kind: EntryKind.file,
          ),
        ],
        selectedPaths: {'src/a.dart'},
      );
      controller.rightPanel = const ExplorerPanelState(isLoading: true);
      controller.clipboard = const ExplorerSelection(
        paths: ['private-clipboard.txt'],
        mode: ClipboardMode.copy,
      );
      controller.fatalError = 'Git output with secret-token';
      controller.pendingOperations = [
        PlannedRepositoryOperation(
          id: 'operation-1',
          kind: PlannedOperationKind.pushCurrentBranch,
          title: LocalizedMessage(key: 'push'),
          description: LocalizedMessage(key: 'review'),
          run: () async {
            operationRunCount += 1;
            return OperationOutcome.success(LocalizedMessage(key: 'copy'));
          },
        ),
      ];

      final context = const ProjectCommandContext(
        hasRepository: true,
        routeIsCurrent: true,
        editableFocus: false,
        commitFieldFocused: false,
        busy: false,
        localOperationsLocked: false,
        selectionCount: 1,
        hasClipboard: true,
      );
      final snapshot = buildWorkspaceDiagnosticSnapshot(
        controller: controller,
        reviewController: null,
        reviewVisible: false,
        commandAvailability: context.evaluate,
        localizations: const AppLocalizations(AppLocalizations.english),
      );
      final text = snapshot.serialize();

      expect(snapshot.repository.displayName, 'sample-repository');
      expect(snapshot.explorer.activeSide, 'right');
      expect(snapshot.explorer.left.selectedPaths, ['src/a.dart']);
      expect(snapshot.explorer.right.isLoading, isTrue);
      expect(snapshot.pendingOperations, hasLength(1));
      expect(snapshot.state.hasWorkspaceError, isTrue);
      expect(text, contains('https://example.com/repo.git'));
      expect(text, isNot(contains('user')));
      expect(text, isNot(contains('secret')));
      expect(text, isNot(contains('token=abc')));
      expect(text, isNot(contains('private-clipboard.txt')));
      expect(text, isNot(contains('Git output with')));
      expect(controller.pendingOperations.single.id, 'operation-1');
      expect(operationRunCount, 0);
    },
  );
}
