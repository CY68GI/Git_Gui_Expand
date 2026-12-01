import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../../core/accessibility/accessible_control_semantics.dart';
import '../../../core/accessibility/accessible_identities.dart';
import '../project_commands.dart';

const Key commandPaletteDialogKey = ValueKey<String>('command-palette');
const Key commandPaletteSearchKey = ValueKey<String>('command-palette-search');
const Key commandPaletteResultsKey = ValueKey<String>(
  'command-palette-results',
);
const Key commandPaletteNoResultsKey = ValueKey<String>(
  'command-palette-no-results',
);

Key commandPaletteResultKey(String commandId) {
  return ValueKey<String>('command-palette-result:$commandId');
}

@immutable
class CommandPaletteItem {
  CommandPaletteItem({
    required this.command,
    required this.availability,
    required this.label,
    required this.description,
    this.unavailableReason,
    this.searchAliases = const [],
  }) : assert(
         availability.reason == null || unavailableReason != null,
         'Unavailable palette entries must explain why they cannot run.',
       );

  final ProjectCommandDefinition command;
  final ProjectCommandAvailability availability;
  final String label;
  final String description;
  final String? unavailableReason;
  final List<String> searchAliases;

  bool get isAvailable => availability.isAvailable;

  bool matches(String normalizedQuery) {
    if (normalizedQuery.isEmpty) return true;
    final searchable = <String>[
      label,
      description,
      command.commandId,
      command.shortcutLabel,
      ...searchAliases,
    ];
    return searchable.any(
      (value) => value.toLowerCase().contains(normalizedQuery),
    );
  }
}

Future<ProjectCommandId?> showCommandPaletteDialog(
  BuildContext context, {
  required List<CommandPaletteItem> items,
  required String title,
  required String searchHint,
  required String noResultsLabel,
  required String closeLabel,
  String initialQuery = '',
}) {
  return showDialog<ProjectCommandId>(
    context: context,
    builder: (context) => CommandPaletteDialog(
      items: items,
      title: title,
      searchHint: searchHint,
      noResultsLabel: noResultsLabel,
      closeLabel: closeLabel,
      initialQuery: initialQuery,
    ),
  );
}

class CommandPaletteDialog extends StatefulWidget {
  const CommandPaletteDialog({
    super.key,
    required this.items,
    required this.title,
    required this.searchHint,
    required this.noResultsLabel,
    required this.closeLabel,
    this.initialQuery = '',
  });

  final List<CommandPaletteItem> items;
  final String title;
  final String searchHint;
  final String noResultsLabel;
  final String closeLabel;
  final String initialQuery;

  @override
  State<CommandPaletteDialog> createState() => _CommandPaletteDialogState();
}

class _CommandPaletteDialogState extends State<CommandPaletteDialog> {
  static const double _resultExtent = 84;

  late final TextEditingController _searchController;
  final FocusNode _searchFocusNode = FocusNode(
    debugLabel: 'command-palette-search',
  );
  final ScrollController _resultsScrollController = ScrollController();
  late String _query;
  int _selectedIndex = 0;

  @override
  void initState() {
    super.initState();
    _query = widget.initialQuery;
    _searchController = TextEditingController(text: _query);
  }

  @override
  void dispose() {
    _searchController.dispose();
    _searchFocusNode.dispose();
    _resultsScrollController.dispose();
    super.dispose();
  }

  List<CommandPaletteItem> get _visibleItems {
    final normalizedQuery = _query.trim().toLowerCase();
    final matches = <({int sourceIndex, CommandPaletteItem item})>[];
    for (var index = 0; index < widget.items.length; index += 1) {
      final item = widget.items[index];
      if (item.matches(normalizedQuery)) {
        matches.add((sourceIndex: index, item: item));
      }
    }
    matches.sort((left, right) {
      if (left.item.isAvailable != right.item.isAvailable) {
        return left.item.isAvailable ? -1 : 1;
      }
      return left.sourceIndex.compareTo(right.sourceIndex);
    });
    return [for (final match in matches) match.item];
  }

  void _onQueryChanged(String value) {
    setState(() {
      _query = value;
      _selectedIndex = 0;
    });
    _scrollSelectionIntoView();
  }

  void _moveSelection(int delta) {
    final itemCount = _visibleItems.length;
    if (itemCount == 0) return;
    setState(() {
      _selectedIndex = (_selectedIndex + delta) % itemCount;
      if (_selectedIndex < 0) _selectedIndex += itemCount;
    });
    _scrollSelectionIntoView();
  }

  void _scrollSelectionIntoView() {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted || !_resultsScrollController.hasClients) return;
      final target = (_selectedIndex * _resultExtent)
          .clamp(0.0, _resultsScrollController.position.maxScrollExtent)
          .toDouble();
      _resultsScrollController.animateTo(
        target,
        duration: const Duration(milliseconds: 100),
        curve: Curves.easeOut,
      );
    });
  }

  void _activateSelection() {
    final items = _visibleItems;
    if (items.isEmpty) return;
    final item = items[math.min(_selectedIndex, items.length - 1)];
    if (!item.isAvailable) return;
    Navigator.of(context).pop(item.command.id);
  }

  void _activateItem(CommandPaletteItem item) {
    if (!item.isAvailable) return;
    Navigator.of(context).pop(item.command.id);
  }

  void _dismiss() {
    Navigator.of(context).pop();
  }

  @override
  Widget build(BuildContext context) {
    final items = _visibleItems;
    if (_selectedIndex >= items.length && items.isNotEmpty) {
      _selectedIndex = items.length - 1;
    }
    final screenSize = MediaQuery.sizeOf(context);
    final dialogWidth = math.min(680.0, math.max(280.0, screenSize.width - 32));
    final dialogHeight = math.min(
      600.0,
      math.max(300.0, screenSize.height - 48),
    );
    final colors = Theme.of(context).colorScheme;

    return CallbackShortcuts(
      bindings: <ShortcutActivator, VoidCallback>{
        const SingleActivator(LogicalKeyboardKey.arrowDown): () =>
            _moveSelection(1),
        const SingleActivator(LogicalKeyboardKey.arrowUp): () =>
            _moveSelection(-1),
        const SingleActivator(LogicalKeyboardKey.enter): _activateSelection,
        const SingleActivator(LogicalKeyboardKey.numpadEnter):
            _activateSelection,
        const SingleActivator(LogicalKeyboardKey.escape): _dismiss,
      },
      child: Dialog(
        key: commandPaletteDialogKey,
        insetPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 24),
        clipBehavior: Clip.antiAlias,
        child: SizedBox(
          width: dialogWidth,
          height: dialogHeight,
          child: Padding(
            padding: const EdgeInsets.fromLTRB(18, 16, 18, 14),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Row(
                  children: [
                    Icon(
                      Icons.keyboard_command_key_rounded,
                      color: colors.primary,
                      size: 20,
                    ),
                    const SizedBox(width: 9),
                    Expanded(
                      child: Text(
                        widget.title,
                        style: Theme.of(context).textTheme.titleLarge,
                      ),
                    ),
                    AccessibleControlSemantics(
                      identifier: AccessibleIdentities.dialogAction(
                        'command-palette',
                        'close',
                      ),
                      label: widget.closeLabel,
                      onTap: _dismiss,
                      child: IconButton(
                        key: const ValueKey<String>('command-palette-close'),
                        onPressed: _dismiss,
                        icon: const Icon(Icons.close_rounded, size: 20),
                        visualDensity: VisualDensity.compact,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 12),
                TextField(
                  key: commandPaletteSearchKey,
                  controller: _searchController,
                  focusNode: _searchFocusNode,
                  autofocus: true,
                  onChanged: _onQueryChanged,
                  onSubmitted: (_) => _activateSelection(),
                  textInputAction: TextInputAction.go,
                  decoration: InputDecoration(
                    hintText: widget.searchHint,
                    prefixIcon: const Icon(Icons.search_rounded, size: 20),
                  ),
                ),
                const SizedBox(height: 10),
                Expanded(
                  child: items.isEmpty
                      ? Center(
                          child: Semantics(
                            key: commandPaletteNoResultsKey,
                            container: true,
                            liveRegion: true,
                            label: widget.noResultsLabel,
                            child: ExcludeSemantics(
                              child: Text(
                                widget.noResultsLabel,
                                textAlign: TextAlign.center,
                                style: TextStyle(
                                  color: colors.onSurfaceVariant,
                                  fontSize: 13,
                                ),
                              ),
                            ),
                          ),
                        )
                      : ListView.builder(
                          key: commandPaletteResultsKey,
                          controller: _resultsScrollController,
                          itemExtent: _resultExtent,
                          itemCount: items.length,
                          itemBuilder: (context, index) {
                            final item = items[index];
                            return _CommandPaletteResultTile(
                              key: commandPaletteResultKey(
                                item.command.commandId,
                              ),
                              item: item,
                              selected: index == _selectedIndex,
                              onActivate: () => _activateItem(item),
                            );
                          },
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

class _CommandPaletteResultTile extends StatelessWidget {
  const _CommandPaletteResultTile({
    super.key,
    required this.item,
    required this.selected,
    required this.onActivate,
  });

  final CommandPaletteItem item;
  final bool selected;
  final VoidCallback onActivate;

  String get _semanticHint {
    final details = <String>[
      if (item.command.shortcutLabel.isNotEmpty) item.command.shortcutLabel,
      ?item.unavailableReason,
    ];
    return details.join(' · ');
  }

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    final foreground = item.isAvailable
        ? colors.onSurface
        : colors.onSurfaceVariant;
    return Semantics(
      identifier: AccessibleIdentities.command(item.command.commandId),
      container: true,
      button: true,
      enabled: item.isAvailable,
      selected: selected,
      liveRegion: selected,
      label: item.label,
      value: item.description,
      hint: _semanticHint,
      onTap: item.isAvailable ? onActivate : null,
      excludeSemantics: true,
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 2),
        child: Material(
          color: selected
              ? colors.secondaryContainer.withValues(alpha: 0.7)
              : Colors.transparent,
          borderRadius: BorderRadius.circular(10),
          child: InkWell(
            onTap: item.isAvailable ? onActivate : null,
            borderRadius: BorderRadius.circular(10),
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
              child: Row(
                children: [
                  Icon(
                    _commandIcon(item.command.id),
                    size: 18,
                    color: item.isAvailable
                        ? colors.primary
                        : colors.onSurfaceVariant.withValues(alpha: 0.7),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          item.label,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(
                            color: foreground,
                            fontSize: 13,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                        const SizedBox(height: 1),
                        Text(
                          item.isAvailable
                              ? item.description
                              : item.unavailableReason!,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(
                            color: item.isAvailable
                                ? colors.onSurfaceVariant
                                : colors.error,
                            fontSize: 11.5,
                          ),
                        ),
                      ],
                    ),
                  ),
                  if (item.command.shortcutLabel.isNotEmpty) ...[
                    const SizedBox(width: 10),
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 7,
                        vertical: 4,
                      ),
                      decoration: BoxDecoration(
                        color: colors.surfaceContainerHighest,
                        borderRadius: BorderRadius.circular(5),
                      ),
                      child: Text(
                        item.command.shortcutLabel,
                        style: TextStyle(
                          color: colors.onSurfaceVariant,
                          fontSize: 10.5,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ),
                  ],
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

IconData _commandIcon(ProjectCommandId commandId) {
  return switch (commandId) {
    ProjectCommandId.openRepository => Icons.folder_open_rounded,
    ProjectCommandId.cutSelection => Icons.content_cut_rounded,
    ProjectCommandId.copySelection => Icons.content_copy_rounded,
    ProjectCommandId.pasteSelection => Icons.content_paste_rounded,
    ProjectCommandId.renameSelection => Icons.drive_file_rename_outline_rounded,
    ProjectCommandId.deleteSelection => Icons.delete_outline_rounded,
    ProjectCommandId.refreshRepository => Icons.refresh_rounded,
    ProjectCommandId.selectAllEntries => Icons.select_all_rounded,
    ProjectCommandId.pushCurrentBranch => Icons.arrow_upward_rounded,
    ProjectCommandId.showCommandPalette => Icons.keyboard_command_key_rounded,
    ProjectCommandId.showDiagnostics => Icons.monitor_heart_outlined,
  };
}
