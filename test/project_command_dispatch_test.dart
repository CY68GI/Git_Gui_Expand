import 'dart:async';
import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:git_gui_expand/core/localization/app_localizations.dart';
import 'package:git_gui_expand/core/services/app_log_service.dart';
import 'package:git_gui_expand/core/services/app_storage_service.dart';
import 'package:git_gui_expand/features/project/project_commands.dart';

void main() {
  test('command catalog covers every stable command and exact activator', () {
    expect(
      ProjectCommandDefinition.all.map((item) => item.id).toSet(),
      ProjectCommandId.values.toSet(),
    );
    for (final definition in ProjectCommandDefinition.all) {
      expect(definition.commandId, isNotEmpty);
      expect(definition.labelKey, isNotEmpty);
      expect(definition.descriptionKey, isNotEmpty);
      expect(definition.semanticId, 'command:${definition.commandId}');
      if (definition.shortcut != null) {
        expect(definition.shortcutLabel, isNotEmpty);
      }
    }

    final open = ProjectCommandDefinition.openRepository.shortcut!;
    expect(open.matches(LogicalKeyboardKey.keyO, controlPressed: true), isTrue);
    expect(
      open.matches(
        LogicalKeyboardKey.keyO,
        controlPressed: true,
        shiftPressed: true,
      ),
      isFalse,
    );
    expect(open.matches(LogicalKeyboardKey.keyO), isFalse);

    final push = ProjectCommandDefinition.pushCurrentBranch.shortcut!;
    expect(
      push.matches(
        LogicalKeyboardKey.keyU,
        controlPressed: true,
        shiftPressed: true,
      ),
      isTrue,
    );
    expect(
      push.matches(
        LogicalKeyboardKey.keyU,
        controlPressed: true,
        shiftPressed: true,
        altPressed: true,
      ),
      isFalse,
    );
  });

  test('availability returns stable command rejection reasons', () {
    const availableContext = ProjectCommandContext(
      hasRepository: true,
      routeIsCurrent: true,
      editableFocus: false,
      commitFieldFocused: false,
      busy: false,
      localOperationsLocked: false,
      selectionCount: 1,
      hasClipboard: true,
    );

    for (final definition in ProjectCommandDefinition.all) {
      expect(availableContext.evaluate(definition.id).isAvailable, isTrue);
    }

    expect(
      _reason(
        const ProjectCommandContext(
          hasRepository: true,
          routeIsCurrent: false,
          editableFocus: false,
          commitFieldFocused: false,
          busy: false,
          localOperationsLocked: false,
          selectionCount: 1,
          hasClipboard: true,
        ).evaluate(ProjectCommandId.openRepository),
      ),
      ProjectCommandRejectionReason.modalRoute,
    );
    expect(
      _reason(
        const ProjectCommandContext(
          hasRepository: true,
          routeIsCurrent: true,
          editableFocus: true,
          commitFieldFocused: false,
          busy: false,
          localOperationsLocked: false,
          selectionCount: 1,
          hasClipboard: true,
        ).evaluate(ProjectCommandId.copySelection),
      ),
      ProjectCommandRejectionReason.editableFocus,
    );
    expect(
      _reason(
        const ProjectCommandContext(
          hasRepository: true,
          routeIsCurrent: true,
          editableFocus: false,
          commitFieldFocused: false,
          busy: true,
          localOperationsLocked: false,
          selectionCount: 1,
          hasClipboard: true,
        ).evaluate(ProjectCommandId.refreshRepository),
      ),
      ProjectCommandRejectionReason.busy,
    );
    expect(
      const ProjectCommandContext(
        hasRepository: true,
        routeIsCurrent: true,
        editableFocus: false,
        commitFieldFocused: false,
        busy: true,
        localOperationsLocked: false,
        selectionCount: 0,
        hasClipboard: false,
      ).evaluate(ProjectCommandId.showCommandPalette).isAvailable,
      isTrue,
    );
    expect(
      _reason(
        const ProjectCommandContext(
          hasRepository: false,
          routeIsCurrent: true,
          editableFocus: false,
          commitFieldFocused: false,
          busy: false,
          localOperationsLocked: false,
          selectionCount: 0,
          hasClipboard: false,
        ).evaluate(ProjectCommandId.cutSelection),
      ),
      ProjectCommandRejectionReason.noRepository,
    );
    expect(
      _reason(
        const ProjectCommandContext(
          hasRepository: true,
          routeIsCurrent: true,
          editableFocus: false,
          commitFieldFocused: false,
          busy: false,
          localOperationsLocked: false,
          selectionCount: 2,
          hasClipboard: true,
        ).evaluate(ProjectCommandId.renameSelection),
      ),
      ProjectCommandRejectionReason.multipleSelection,
    );
    expect(
      _reason(
        const ProjectCommandContext(
          hasRepository: true,
          routeIsCurrent: true,
          editableFocus: false,
          commitFieldFocused: false,
          busy: false,
          localOperationsLocked: true,
          selectionCount: 1,
          hasClipboard: true,
        ).evaluate(ProjectCommandId.pasteSelection),
      ),
      ProjectCommandRejectionReason.localOperationsLocked,
    );
    expect(
      _reason(
        const ProjectCommandContext(
          hasRepository: true,
          routeIsCurrent: true,
          editableFocus: false,
          commitFieldFocused: false,
          busy: false,
          localOperationsLocked: false,
          selectionCount: 1,
          hasClipboard: false,
        ).evaluate(ProjectCommandId.pasteSelection),
      ),
      ProjectCommandRejectionReason.missingClipboard,
    );
  });

  test('localized metadata changes without changing semantic identities', () {
    for (final locale in AppLocalizations.supportedLocales) {
      final l10n = AppLocalizations(locale);
      for (final definition in ProjectCommandDefinition.all) {
        expect(l10n.tr(definition.labelKey), isNotEmpty);
        expect(l10n.tr(definition.descriptionKey), isNotEmpty);
        expect(
          definition.semanticId,
          'command:${definition.commandId}',
          reason: '${locale.toLanguageTag()}/${definition.commandId}',
        );
      }
    }
  });

  test('rejection reasons resolve through localized message keys', () {
    expect(
      projectCommandRejectionMessageKey(
        ProjectCommandId.renameSelection,
        ProjectCommandRejectionReason.noSelection,
      ),
      'selectAnItemToRename',
    );
    expect(
      projectCommandRejectionMessageKey(
        ProjectCommandId.cutSelection,
        ProjectCommandRejectionReason.noSelection,
      ),
      'selectItemsFirst',
    );
    expect(
      projectCommandRejectionMessageKey(
        ProjectCommandId.pasteSelection,
        ProjectCommandRejectionReason.missingClipboard,
      ),
      'clipboardEmpty',
    );
    expect(
      projectCommandRejectionMessageKey(
        ProjectCommandId.pushCurrentBranch,
        ProjectCommandRejectionReason.busy,
      ),
      'operationInProgress',
    );
    expect(
      projectCommandRejectionMessageKey(
        ProjectCommandId.openRepository,
        ProjectCommandRejectionReason.modalRoute,
      ),
      isNull,
    );
    expect(
      projectCommandRejectionMessageKey(
        ProjectCommandId.copySelection,
        ProjectCommandRejectionReason.editableFocus,
      ),
      isNull,
    );
  });

  test('command labels and outcomes resolve in every supported locale', () {
    for (final locale in AppLocalizations.supportedLocales) {
      final l10n = AppLocalizations(locale);
      for (final definition in ProjectCommandDefinition.all) {
        expect(
          l10n.tr(definition.labelKey),
          isNotEmpty,
          reason: '${locale.toLanguageTag()} ${definition.labelKey}',
        );
      }
      for (final key in const [
        'selectAnItemToRename',
        'selectItemsToDelete',
        'selectItemsFirst',
        'clipboardEmpty',
        'operationInProgress',
        'noRepositoryOpen',
        'selectExactlyOneItemToRename',
      ]) {
        expect(
          l10n.tr(key),
          isNotEmpty,
          reason: '${locale.toLanguageTag()} $key',
        );
      }
    }
  });

  test('dispatcher executes synchronous commands without another frame', () {
    final events = <String, Map<String, String>>{};
    final dispatcher = ProjectCommandDispatcher(
      (eventId, details) => events[eventId] = details,
    );
    addTearDown(dispatcher.dispose);
    var runs = 0;

    final result = dispatcher.dispatch(
      command: ProjectCommandDefinition.selectAllEntries,
      availability: const ProjectCommandAvailability.available(),
      source: ProjectCommandInvocationSource.keyboard,
      action: () => runs++,
    );

    expect(result.isAccepted, isTrue);
    expect(runs, 1);
    expect(events.keys, contains('keyboard.command.received'));
    expect(events.keys, contains('keyboard.command.accepted'));
    expect(events.keys, contains('keyboard.command.started'));
    expect(events.keys, contains('keyboard.command.completed'));
    expect(
      events['keyboard.command.completed']!['requestId'],
      result.requestId,
    );
  });

  test('dispatcher deduplicates an in-flight asynchronous command', () async {
    final events = <MapEntry<String, Map<String, String>>>[];
    final dispatcher = ProjectCommandDispatcher(
      (eventId, details) => events.add(MapEntry(eventId, details)),
    );
    addTearDown(dispatcher.dispose);
    final completer = Completer<void>();
    var runs = 0;

    final first = dispatcher.dispatch(
      command: ProjectCommandDefinition.pasteSelection,
      availability: const ProjectCommandAvailability.available(),
      source: ProjectCommandInvocationSource.button,
      action: () {
        runs += 1;
        return completer.future;
      },
    );
    final second = dispatcher.dispatch(
      command: ProjectCommandDefinition.pasteSelection,
      availability: const ProjectCommandAvailability.available(),
      source: ProjectCommandInvocationSource.keyboard,
      action: () => runs += 1,
    );

    expect(first.isAccepted, isTrue);
    expect(second.isAccepted, isFalse);
    expect(
      second.availability.reason,
      ProjectCommandRejectionReason.alreadyInFlight,
    );
    expect(runs, 1);
    expect(
      events.where((entry) => entry.key == 'keyboard.command.started').length,
      1,
    );

    completer.complete();
    await Future<void>.delayed(Duration.zero);
    expect(dispatcher.isInFlight(ProjectCommandId.pasteSelection), isFalse);
  });

  test('failed command logs only the error type', () async {
    final events = <String, Map<String, String>>{};
    final dispatcher = ProjectCommandDispatcher(
      (eventId, details) => events[eventId] = details,
    );
    addTearDown(dispatcher.dispose);

    dispatcher.dispatch(
      command: ProjectCommandDefinition.refreshRepository,
      availability: const ProjectCommandAvailability.available(),
      source: ProjectCommandInvocationSource.keyboard,
      action: () async => throw StateError('token=top-secret'),
    );
    await Future<void>.delayed(Duration.zero);

    expect(events.keys, contains('keyboard.command.failed'));
    expect(events['keyboard.command.failed']!['errorType'], 'StateError');
    expect(
      events.values.expand((details) => details.values).join(' '),
      isNot(contains('top-secret')),
    );
  });

  test(
    'detailed log correlates command stages without error secrets',
    () async {
      final root = Directory(
        '${Directory.current.path}${Platform.pathSeparator}build'
        '${Platform.pathSeparator}test_runtime'
        '${Platform.pathSeparator}command_log_'
        '${DateTime.now().microsecondsSinceEpoch}',
      );
      await root.create(recursive: true);
      addTearDown(() async {
        if (await root.exists()) await root.delete(recursive: true);
      });
      final logger = AppLogService(
        storage: AppStorageService(softwareDirectoryOverride: root.path),
      );
      final dispatcher = ProjectCommandDispatcher(
        (eventId, details) =>
            logger.detailEvent('keyboard', eventId, details: details),
      );
      addTearDown(dispatcher.dispose);

      dispatcher.dispatch(
        command: ProjectCommandDefinition.refreshRepository,
        availability: const ProjectCommandAvailability.available(),
        source: ProjectCommandInvocationSource.keyboard,
        action: () async => throw StateError('token=never-log-this'),
      );
      await Future<void>.delayed(Duration.zero);
      await logger.flush();

      final logsDirectory = Directory(
        '${root.path}${Platform.pathSeparator}userdata'
        '${Platform.pathSeparator}logs',
      );
      final detailed = await File(
        '${logsDirectory.path}${Platform.pathSeparator}detailed-'
        '${DateTime.now().year}-'
        '${DateTime.now().month.toString().padLeft(2, '0')}-'
        '${DateTime.now().day.toString().padLeft(2, '0')}.log',
      ).readAsString();

      for (final eventId in const [
        'keyboard.command.received',
        'keyboard.command.accepted',
        'keyboard.command.started',
        'keyboard.command.failed',
      ]) {
        expect(detailed, contains(eventId));
      }
      expect(detailed, contains('requestId=command-000001'));
      expect(detailed, contains('errorType=StateError'));
      expect(detailed, isNot(contains('never-log-this')));
    },
  );

  testWidgets('deferred dispatch requests exactly one frame', (tester) async {
    final dispatcher = ProjectCommandDispatcher((_, _) {});
    addTearDown(dispatcher.dispose);
    var runs = 0;

    final first = dispatcher.dispatch(
      command: ProjectCommandDefinition.renameSelection,
      availability: const ProjectCommandAvailability.available(),
      source: ProjectCommandInvocationSource.keyboard,
      action: () => runs += 1,
      deferToNextFrame: true,
    );
    final second = dispatcher.dispatch(
      command: ProjectCommandDefinition.renameSelection,
      availability: const ProjectCommandAvailability.available(),
      source: ProjectCommandInvocationSource.keyboard,
      action: () => runs += 1,
      deferToNextFrame: true,
    );

    expect(first.isAccepted, isTrue);
    expect(second.isAccepted, isFalse);
    expect(runs, 0);
    await tester.pump();
    expect(runs, 1);
  });

  testWidgets('workspace shortcut scope maps every documented key', (
    tester,
  ) async {
    final invoked = <ProjectCommandId>[];
    final results = <ProjectCommandDispatchResult>[];
    final eventIds = <String>[];
    final dispatcher = ProjectCommandDispatcher((eventId, _) {
      eventIds.add(eventId);
    });
    addTearDown(dispatcher.dispose);
    await tester.pumpWidget(
      MaterialApp(
        home: ProjectCommandShortcutScope(
          onInvoke: (commandId) {
            results.add(
              dispatcher.dispatch(
                command: ProjectCommandDefinition.byId(commandId),
                availability: const ProjectCommandAvailability.available(),
                source: ProjectCommandInvocationSource.keyboard,
                action: () => invoked.add(commandId),
              ),
            );
          },
          child: const Focus(
            autofocus: true,
            child: Scaffold(body: SizedBox.expand()),
          ),
        ),
      ),
    );
    await tester.pump();

    for (final definition in ProjectCommandDefinition.all) {
      if (definition.shortcut == null) continue;
      await _sendShortcut(tester, definition.shortcut!);
    }

    final shortcutCommands = ProjectCommandDefinition.all
        .where((definition) => definition.shortcut != null)
        .map((definition) => definition.id)
        .toList(growable: false);
    expect(invoked, shortcutCommands);
    expect(results.every((result) => result.isAccepted), isTrue);
    expect(
      eventIds.where((eventId) => eventId == 'keyboard.command.started'),
      hasLength(shortcutCommands.length),
    );
    expect(
      eventIds.where((eventId) => eventId == 'keyboard.command.completed'),
      hasLength(shortcutCommands.length),
    );
  });

  testWidgets('extra modifiers do not trigger a shorter shortcut', (
    tester,
  ) async {
    final invoked = <ProjectCommandId>[];
    await tester.pumpWidget(
      MaterialApp(
        home: ProjectCommandShortcutScope(
          onInvoke: invoked.add,
          child: const Focus(
            autofocus: true,
            child: Scaffold(body: SizedBox.expand()),
          ),
        ),
      ),
    );
    await tester.pump();

    await tester.sendKeyDownEvent(LogicalKeyboardKey.controlLeft);
    await tester.sendKeyDownEvent(LogicalKeyboardKey.shiftLeft);
    await tester.sendKeyEvent(LogicalKeyboardKey.keyO);
    await tester.sendKeyUpEvent(LogicalKeyboardKey.shiftLeft);
    await tester.sendKeyUpEvent(LogicalKeyboardKey.controlLeft);
    await tester.pump();

    expect(invoked, isEmpty);
  });

  testWidgets('editable controls keep standard editing shortcuts', (
    tester,
  ) async {
    final invoked = <ProjectCommandId>[];
    final controller = TextEditingController(text: 'abc');
    addTearDown(controller.dispose);
    await tester.pumpWidget(
      MaterialApp(
        home: ProjectCommandShortcutScope(
          onInvoke: invoked.add,
          child: Material(
            child: TextField(controller: controller, autofocus: true),
          ),
        ),
      ),
    );
    await tester.pump();

    for (final shortcut in const [
      ProjectCommandShortcut(LogicalKeyboardKey.keyX, control: true),
      ProjectCommandShortcut(LogicalKeyboardKey.keyC, control: true),
      ProjectCommandShortcut(LogicalKeyboardKey.keyV, control: true),
      ProjectCommandShortcut(LogicalKeyboardKey.keyA, control: true),
      ProjectCommandShortcut(LogicalKeyboardKey.delete),
    ]) {
      await _sendShortcut(tester, shortcut);
    }

    expect(invoked, isEmpty);
  });

  testWidgets('an open modal route blocks project shortcuts', (tester) async {
    final invoked = <ProjectCommandId>[];
    await tester.pumpWidget(
      MaterialApp(
        home: ProjectCommandShortcutScope(
          onInvoke: invoked.add,
          child: Builder(
            builder: (context) {
              return Focus(
                autofocus: true,
                child: Scaffold(
                  body: TextButton(
                    onPressed: () => showDialog<void>(
                      context: context,
                      builder: (context) =>
                          const AlertDialog(content: Text('modal')),
                    ),
                    child: const Text('open'),
                  ),
                ),
              );
            },
          ),
        ),
      ),
    );
    await tester.tap(find.text('open'));
    await tester.pumpAndSettle();
    expect(find.byType(AlertDialog), findsOneWidget);

    await _sendShortcut(
      tester,
      ProjectCommandDefinition.renameSelection.shortcut!,
    );

    expect(invoked, isEmpty);
    expect(find.byType(AlertDialog), findsOneWidget);
  });

  testWidgets('repeated F2 opens only one queued dialog', (tester) async {
    final dispatcher = ProjectCommandDispatcher((_, _) {});
    addTearDown(dispatcher.dispose);
    late BuildContext pageContext;
    await tester.pumpWidget(
      MaterialApp(
        home: ProjectCommandShortcutScope(
          onInvoke: (commandId) {
            dispatcher.dispatch(
              command: ProjectCommandDefinition.byId(commandId),
              availability: const ProjectCommandAvailability.available(),
              source: ProjectCommandInvocationSource.keyboard,
              action: () async {
                await showDialog<void>(
                  context: pageContext,
                  builder: (context) =>
                      const AlertDialog(content: Text('rename')),
                );
              },
            );
          },
          child: Builder(
            builder: (context) {
              pageContext = context;
              return const Focus(
                autofocus: true,
                child: Scaffold(body: SizedBox.expand()),
              );
            },
          ),
        ),
      ),
    );
    await tester.pump();

    await tester.sendKeyEvent(LogicalKeyboardKey.f2);
    await tester.sendKeyEvent(LogicalKeyboardKey.f2);
    await tester.pumpAndSettle();
    expect(find.byType(AlertDialog), findsOneWidget);
    await tester.pumpAndSettle();
    expect(find.byType(AlertDialog), findsOneWidget);
  });
}

ProjectCommandRejectionReason? _reason(
  ProjectCommandAvailability availability,
) {
  return availability.reason;
}

Future<void> _sendShortcut(
  WidgetTester tester,
  ProjectCommandShortcut shortcut,
) async {
  if (shortcut.control) {
    await tester.sendKeyDownEvent(LogicalKeyboardKey.controlLeft);
  }
  if (shortcut.shift) {
    await tester.sendKeyDownEvent(LogicalKeyboardKey.shiftLeft);
  }
  if (shortcut.alt) {
    await tester.sendKeyDownEvent(LogicalKeyboardKey.altLeft);
  }
  if (shortcut.meta) {
    await tester.sendKeyDownEvent(LogicalKeyboardKey.metaLeft);
  }
  await tester.sendKeyEvent(shortcut.key);
  if (shortcut.meta) {
    await tester.sendKeyUpEvent(LogicalKeyboardKey.metaLeft);
  }
  if (shortcut.alt) {
    await tester.sendKeyUpEvent(LogicalKeyboardKey.altLeft);
  }
  if (shortcut.shift) {
    await tester.sendKeyUpEvent(LogicalKeyboardKey.shiftLeft);
  }
  if (shortcut.control) {
    await tester.sendKeyUpEvent(LogicalKeyboardKey.controlLeft);
  }
  await tester.pump();
}
