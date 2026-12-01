import 'dart:async';

import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';

import '../../core/accessibility/accessible_identities.dart';

enum ProjectCommandId {
  openRepository('project.open-repository', 'openRepository'),
  cutSelection('explorer.cut-selection', 'cut'),
  copySelection('explorer.copy-selection', 'copy'),
  pasteSelection('explorer.paste-selection', 'paste'),
  renameSelection('explorer.rename-selection', 'rename'),
  deleteSelection('explorer.delete-selection', 'delete'),
  refreshRepository('repository.refresh', 'refresh'),
  selectAllEntries('explorer.select-all', 'selectAllItems'),
  pushCurrentBranch('repository.push-current-branch', 'push'),
  showCommandPalette('workspace.command-palette', 'commandPalette'),
  showDiagnostics('workspace.diagnostics', 'workspaceDiagnostics');

  const ProjectCommandId(this.value, this.labelKey);

  final String value;
  final String labelKey;
}

class ProjectCommandShortcut {
  const ProjectCommandShortcut(
    this.key, {
    this.control = false,
    this.shift = false,
    this.alt = false,
    this.meta = false,
  });

  final LogicalKeyboardKey key;
  final bool control;
  final bool shift;
  final bool alt;
  final bool meta;

  SingleActivator get activator => SingleActivator(
    key,
    control: control,
    shift: shift,
    alt: alt,
    meta: meta,
  );

  String get label {
    final parts = <String>[
      if (control) 'Ctrl',
      if (shift) 'Shift',
      if (alt) 'Alt',
      if (meta) 'Meta',
      key.keyLabel,
    ];
    return parts.join('+');
  }

  bool matches(
    LogicalKeyboardKey pressedKey, {
    bool controlPressed = false,
    bool shiftPressed = false,
    bool altPressed = false,
    bool metaPressed = false,
  }) {
    return key == pressedKey &&
        control == controlPressed &&
        shift == shiftPressed &&
        alt == altPressed &&
        meta == metaPressed;
  }
}

class ProjectCommandDefinition {
  const ProjectCommandDefinition({
    required this.id,
    required this.descriptionKey,
    this.shortcut,
    this.paletteVisible = true,
  });

  final ProjectCommandId id;
  final String descriptionKey;
  final ProjectCommandShortcut? shortcut;
  final bool paletteVisible;

  String get labelKey => id.labelKey;
  String get commandId => id.value;
  String get semanticId => AccessibleIdentities.command(commandId);
  String get shortcutLabel => shortcut?.label ?? '';

  String? unavailableReasonKey(ProjectCommandAvailability availability) {
    final reason = availability.reason;
    return switch (reason) {
      null => null,
      ProjectCommandRejectionReason.modalRoute =>
        'commandUnavailableWhileDialogOpen',
      ProjectCommandRejectionReason.editableFocus =>
        'commandUnavailableWhileTextFocused',
      _ => projectCommandRejectionMessageKey(id, reason),
    };
  }

  static const openRepository = ProjectCommandDefinition(
    id: ProjectCommandId.openRepository,
    descriptionKey: 'openRepositoryFromTheWorkspace',
    shortcut: ProjectCommandShortcut(LogicalKeyboardKey.keyO, control: true),
  );
  static const cutSelection = ProjectCommandDefinition(
    id: ProjectCommandId.cutSelection,
    descriptionKey: 'cutSelectedExplorerEntriesIntoTheOperationClipboard',
    shortcut: ProjectCommandShortcut(LogicalKeyboardKey.keyX, control: true),
  );
  static const copySelection = ProjectCommandDefinition(
    id: ProjectCommandId.copySelection,
    descriptionKey: 'copySelectedExplorerEntriesIntoTheOperationClipboard',
    shortcut: ProjectCommandShortcut(LogicalKeyboardKey.keyC, control: true),
  );
  static const pasteSelection = ProjectCommandDefinition(
    id: ProjectCommandId.pasteSelection,
    descriptionKey: 'pasteClipboardEntriesIntoTheActiveExplorer',
    shortcut: ProjectCommandShortcut(LogicalKeyboardKey.keyV, control: true),
  );
  static const renameSelection = ProjectCommandDefinition(
    id: ProjectCommandId.renameSelection,
    descriptionKey: 'renameTheSingleSelectedExplorerEntry',
    shortcut: ProjectCommandShortcut(LogicalKeyboardKey.f2),
  );
  static const deleteSelection = ProjectCommandDefinition(
    id: ProjectCommandId.deleteSelection,
    descriptionKey: 'deleteSelectedExplorerEntriesThroughTheOperationPlan',
    shortcut: ProjectCommandShortcut(LogicalKeyboardKey.delete),
  );
  static const refreshRepository = ProjectCommandDefinition(
    id: ProjectCommandId.refreshRepository,
    descriptionKey: 'refreshRepositoryStatusExplorerAndSyncState',
    shortcut: ProjectCommandShortcut(LogicalKeyboardKey.keyR, control: true),
  );
  static const selectAllEntries = ProjectCommandDefinition(
    id: ProjectCommandId.selectAllEntries,
    descriptionKey: 'selectEveryEntryInTheActiveExplorer',
    shortcut: ProjectCommandShortcut(LogicalKeyboardKey.keyA, control: true),
  );
  static const pushCurrentBranch = ProjectCommandDefinition(
    id: ProjectCommandId.pushCurrentBranch,
    descriptionKey: 'addTheCurrentBranchPushToTheOperationPlan',
    shortcut: ProjectCommandShortcut(
      LogicalKeyboardKey.keyU,
      control: true,
      shift: true,
    ),
  );
  static const showCommandPalette = ProjectCommandDefinition(
    id: ProjectCommandId.showCommandPalette,
    descriptionKey: 'searchAvailableWorkspaceCommandsAndShortcuts',
    shortcut: ProjectCommandShortcut(LogicalKeyboardKey.keyK, control: true),
    paletteVisible: false,
  );
  static const showDiagnostics = ProjectCommandDefinition(
    id: ProjectCommandId.showDiagnostics,
    descriptionKey: 'previewAndCopyReadOnlyWorkspaceDiagnostics',
  );

  static const all = <ProjectCommandDefinition>[
    openRepository,
    cutSelection,
    copySelection,
    pasteSelection,
    renameSelection,
    deleteSelection,
    refreshRepository,
    selectAllEntries,
    pushCurrentBranch,
    showCommandPalette,
    showDiagnostics,
  ];

  static const paletteEntries = <ProjectCommandDefinition>[
    openRepository,
    cutSelection,
    copySelection,
    pasteSelection,
    renameSelection,
    deleteSelection,
    refreshRepository,
    selectAllEntries,
    pushCurrentBranch,
    showDiagnostics,
  ];

  static ProjectCommandDefinition byId(ProjectCommandId id) {
    return all.firstWhere((definition) => definition.id == id);
  }
}

class ProjectCommandIntent extends Intent {
  const ProjectCommandIntent(this.commandId);

  final ProjectCommandId commandId;
}

bool projectCommandTextInteractionOwnsFocus() {
  final focusContext = FocusManager.instance.primaryFocus?.context;
  if (focusContext == null) return false;
  return focusContext.widget is EditableText ||
      focusContext.findAncestorStateOfType<EditableTextState>() != null ||
      focusContext.findAncestorStateOfType<SelectableRegionState>() != null;
}

class ProjectCommandShortcutManager extends ShortcutManager {
  ProjectCommandShortcutManager()
    : super(
        shortcuts: {
          for (final definition in ProjectCommandDefinition.all)
            if (definition.shortcut != null)
              definition.shortcut!.activator: ProjectCommandIntent(
                definition.id,
              ),
        },
      );

  @override
  KeyEventResult handleKeypress(BuildContext context, KeyEvent event) {
    if (projectCommandTextInteractionOwnsFocus()) {
      return KeyEventResult.ignored;
    }
    return super.handleKeypress(context, event);
  }
}

class ProjectCommandShortcutScope extends StatefulWidget {
  const ProjectCommandShortcutScope({
    super.key,
    required this.onInvoke,
    required this.child,
  });

  final ValueChanged<ProjectCommandId> onInvoke;
  final Widget child;

  @override
  State<ProjectCommandShortcutScope> createState() =>
      _ProjectCommandShortcutScopeState();
}

class _ProjectCommandShortcutScopeState
    extends State<ProjectCommandShortcutScope> {
  late final ProjectCommandShortcutManager _manager =
      ProjectCommandShortcutManager();

  @override
  void dispose() {
    _manager.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Shortcuts.manager(
      manager: _manager,
      child: Actions(
        actions: {
          ProjectCommandIntent: CallbackAction<ProjectCommandIntent>(
            onInvoke: (intent) {
              widget.onInvoke(intent.commandId);
              return null;
            },
          ),
        },
        child: widget.child,
      ),
    );
  }
}

enum ProjectCommandInvocationSource { keyboard, button, palette, semantic }

enum ProjectCommandRejectionReason {
  modalRoute,
  editableFocus,
  busy,
  noRepository,
  noSelection,
  multipleSelection,
  missingClipboard,
  localOperationsLocked,
  alreadyInFlight,
}

class ProjectCommandAvailability {
  const ProjectCommandAvailability.available() : reason = null;

  const ProjectCommandAvailability.rejected(this.reason);

  final ProjectCommandRejectionReason? reason;

  bool get isAvailable => reason == null;
}

class ProjectCommandContext {
  const ProjectCommandContext({
    required this.hasRepository,
    required this.routeIsCurrent,
    required this.editableFocus,
    required this.commitFieldFocused,
    required this.busy,
    required this.localOperationsLocked,
    required this.selectionCount,
    required this.hasClipboard,
  });

  final bool hasRepository;
  final bool routeIsCurrent;
  final bool editableFocus;
  final bool commitFieldFocused;
  final bool busy;
  final bool localOperationsLocked;
  final int selectionCount;
  final bool hasClipboard;

  ProjectCommandAvailability evaluate(ProjectCommandId commandId) {
    if (!routeIsCurrent) {
      return const ProjectCommandAvailability.rejected(
        ProjectCommandRejectionReason.modalRoute,
      );
    }
    if (editableFocus || commitFieldFocused) {
      return const ProjectCommandAvailability.rejected(
        ProjectCommandRejectionReason.editableFocus,
      );
    }
    final utilityCommand =
        commandId == ProjectCommandId.showCommandPalette ||
        commandId == ProjectCommandId.showDiagnostics;
    if (busy && !utilityCommand) {
      return const ProjectCommandAvailability.rejected(
        ProjectCommandRejectionReason.busy,
      );
    }
    if (!hasRepository &&
        commandId != ProjectCommandId.openRepository &&
        !utilityCommand) {
      return const ProjectCommandAvailability.rejected(
        ProjectCommandRejectionReason.noRepository,
      );
    }

    return switch (commandId) {
      ProjectCommandId.openRepository =>
        const ProjectCommandAvailability.available(),
      ProjectCommandId.showCommandPalette || ProjectCommandId.showDiagnostics =>
        const ProjectCommandAvailability.available(),
      ProjectCommandId.cutSelection || ProjectCommandId.copySelection =>
        selectionCount == 0
            ? const ProjectCommandAvailability.rejected(
                ProjectCommandRejectionReason.noSelection,
              )
            : const ProjectCommandAvailability.available(),
      ProjectCommandId.pasteSelection =>
        localOperationsLocked
            ? const ProjectCommandAvailability.rejected(
                ProjectCommandRejectionReason.localOperationsLocked,
              )
            : hasClipboard
            ? const ProjectCommandAvailability.available()
            : const ProjectCommandAvailability.rejected(
                ProjectCommandRejectionReason.missingClipboard,
              ),
      ProjectCommandId.renameSelection =>
        localOperationsLocked
            ? const ProjectCommandAvailability.rejected(
                ProjectCommandRejectionReason.localOperationsLocked,
              )
            : switch (selectionCount) {
                0 => const ProjectCommandAvailability.rejected(
                  ProjectCommandRejectionReason.noSelection,
                ),
                1 => const ProjectCommandAvailability.available(),
                _ => const ProjectCommandAvailability.rejected(
                  ProjectCommandRejectionReason.multipleSelection,
                ),
              },
      ProjectCommandId.deleteSelection =>
        localOperationsLocked
            ? const ProjectCommandAvailability.rejected(
                ProjectCommandRejectionReason.localOperationsLocked,
              )
            : selectionCount == 0
            ? const ProjectCommandAvailability.rejected(
                ProjectCommandRejectionReason.noSelection,
              )
            : const ProjectCommandAvailability.available(),
      ProjectCommandId.refreshRepository ||
      ProjectCommandId.selectAllEntries ||
      ProjectCommandId.pushCurrentBranch =>
        const ProjectCommandAvailability.available(),
    };
  }
}

String? projectCommandRejectionMessageKey(
  ProjectCommandId commandId,
  ProjectCommandRejectionReason reason,
) {
  return switch (reason) {
    ProjectCommandRejectionReason.modalRoute ||
    ProjectCommandRejectionReason.editableFocus => null,
    ProjectCommandRejectionReason.busy ||
    ProjectCommandRejectionReason.localOperationsLocked ||
    ProjectCommandRejectionReason.alreadyInFlight => 'operationInProgress',
    ProjectCommandRejectionReason.noRepository => 'noRepositoryOpen',
    ProjectCommandRejectionReason.missingClipboard => 'clipboardEmpty',
    ProjectCommandRejectionReason.multipleSelection =>
      'selectExactlyOneItemToRename',
    ProjectCommandRejectionReason.noSelection => switch (commandId) {
      ProjectCommandId.renameSelection => 'selectAnItemToRename',
      ProjectCommandId.deleteSelection => 'selectItemsToDelete',
      ProjectCommandId.cutSelection ||
      ProjectCommandId.copySelection => 'selectItemsFirst',
      _ => null,
    },
  };
}

typedef ProjectCommandLogSink = void Function(
  String eventId,
  Map<String, String> details,
);
typedef ProjectCommandAction = FutureOr<void> Function();

class ProjectCommandDispatchResult {
  const ProjectCommandDispatchResult({
    required this.commandId,
    required this.requestId,
    required this.availability,
  });

  final ProjectCommandId commandId;
  final String requestId;
  final ProjectCommandAvailability availability;

  bool get isAccepted => availability.isAvailable;
}

class ProjectCommandDispatcher {
  ProjectCommandDispatcher(this._log, {DateTime Function()? now})
    : _now = now ?? DateTime.now;

  final ProjectCommandLogSink _log;
  final DateTime Function() _now;
  final Set<ProjectCommandId> _inFlight = {};
  final Set<ProjectCommandId> _scheduled = {};
  int _requestSequence = 0;
  bool _disposed = false;

  bool isInFlight(ProjectCommandId commandId) => _inFlight.contains(commandId);

  ProjectCommandDispatchResult dispatch({
    required ProjectCommandDefinition command,
    required ProjectCommandAvailability availability,
    required ProjectCommandInvocationSource source,
    required ProjectCommandAction action,
    void Function(ProjectCommandAvailability availability)? onRejected,
    bool deferToNextFrame = false,
  }) {
    final requestId =
        'command-${(++_requestSequence).toString().padLeft(6, '0')}';
    _safeLog('keyboard.command.received', {
      'requestId': requestId,
      'commandId': command.commandId,
      'shortcut': command.shortcutLabel,
      'source': source.name,
    });

    var effectiveAvailability = availability;
    if (effectiveAvailability.isAvailable && isInFlight(command.id)) {
      effectiveAvailability = const ProjectCommandAvailability.rejected(
        ProjectCommandRejectionReason.alreadyInFlight,
      );
    }
    if (!effectiveAvailability.isAvailable) {
      final reason = effectiveAvailability.reason!;
      _safeLog('keyboard.command.rejected', {
        'requestId': requestId,
        'commandId': command.commandId,
        'shortcut': command.shortcutLabel,
        'source': source.name,
        'reason': reason.name,
      });
      onRejected?.call(effectiveAvailability);
      return ProjectCommandDispatchResult(
        commandId: command.id,
        requestId: requestId,
        availability: effectiveAvailability,
      );
    }

    _inFlight.add(command.id);
    _safeLog('keyboard.command.accepted', {
      'requestId': requestId,
      'commandId': command.commandId,
      'shortcut': command.shortcutLabel,
      'source': source.name,
    });
    final startedAt = _now();

    if (deferToNextFrame) {
      _scheduled.add(command.id);
      WidgetsBinding.instance.scheduleFrame();
      WidgetsBinding.instance.addPostFrameCallback((_) {
        _scheduled.remove(command.id);
        if (_disposed) {
          _inFlight.remove(command.id);
          return;
        }
        _invoke(
          command: command,
          requestId: requestId,
          source: source,
          action: action,
          startedAt: startedAt,
        );
      });
    } else {
      _invoke(
        command: command,
        requestId: requestId,
        source: source,
        action: action,
        startedAt: startedAt,
      );
    }

    return ProjectCommandDispatchResult(
      commandId: command.id,
      requestId: requestId,
      availability: effectiveAvailability,
    );
  }

  void _invoke({
    required ProjectCommandDefinition command,
    required String requestId,
    required ProjectCommandInvocationSource source,
    required ProjectCommandAction action,
    required DateTime startedAt,
  }) {
    _safeLog('keyboard.command.started', {
      'requestId': requestId,
      'commandId': command.commandId,
      'shortcut': command.shortcutLabel,
      'source': source.name,
    });
    try {
      final result = action();
      if (result is Future<void>) {
        unawaited(
          result.then<void>(
            (_) => _complete(command, requestId, source, startedAt),
            onError: (Object error, StackTrace _) {
              _fail(command, requestId, source, startedAt, error);
            },
          ),
        );
      } else {
        _complete(command, requestId, source, startedAt);
      }
    } catch (error) {
      _fail(command, requestId, source, startedAt, error);
    }
  }

  void _complete(
    ProjectCommandDefinition command,
    String requestId,
    ProjectCommandInvocationSource source,
    DateTime startedAt,
  ) {
    _inFlight.remove(command.id);
    _safeLog('keyboard.command.completed', {
      'requestId': requestId,
      'commandId': command.commandId,
      'shortcut': command.shortcutLabel,
      'source': source.name,
      'elapsedMs': '${_now().difference(startedAt).inMilliseconds}',
    });
  }

  void _fail(
    ProjectCommandDefinition command,
    String requestId,
    ProjectCommandInvocationSource source,
    DateTime startedAt,
    Object error,
  ) {
    _inFlight.remove(command.id);
    _safeLog('keyboard.command.failed', {
      'requestId': requestId,
      'commandId': command.commandId,
      'shortcut': command.shortcutLabel,
      'source': source.name,
      'errorType': error.runtimeType.toString(),
      'elapsedMs': '${_now().difference(startedAt).inMilliseconds}',
    });
  }

  void _safeLog(String eventId, Map<String, String> details) {
    if (_disposed) return;
    try {
      _log(eventId, details);
    } catch (_) {
      // Diagnostic logging must never prevent command dispatch.
    }
  }

  void dispose() {
    _disposed = true;
    _inFlight.clear();
    _scheduled.clear();
  }
}
