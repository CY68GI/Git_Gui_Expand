import 'package:flutter/material.dart';

import '../../core/accessibility/accessible_identity.dart';
import '../../core/accessibility/accessible_identities.dart';
import '../../core/localization/app_localizations.dart';
import '../../core/models/bundled_font.dart';

class FontFamilySelection {
  const FontFamilySelection(this.family);

  const FontFamilySelection.systemDefault() : family = null;

  final String? family;

  bool get isSystemDefault => family == null;
}

Future<FontFamilySelection?> showSystemFontPicker({
  required BuildContext context,
  required Future<List<String>> fontFamilies,
  required String selectedFamily,
  Set<String> bundledFamilies = const {},
}) {
  return showDialog<FontFamilySelection>(
    context: context,
    builder: (context) => SystemFontPickerDialog(
      fontFamilies: fontFamilies,
      selectedFamily: selectedFamily,
      bundledFamilies: bundledFamilies,
    ),
  );
}

class SystemFontPickerDialog extends StatefulWidget {
  const SystemFontPickerDialog({
    super.key,
    required this.fontFamilies,
    required this.selectedFamily,
    this.bundledFamilies = const {},
  });

  final Future<List<String>> fontFamilies;
  final String selectedFamily;
  final Set<String> bundledFamilies;

  @override
  State<SystemFontPickerDialog> createState() => _SystemFontPickerDialogState();
}

class _SystemFontPickerDialogState extends State<SystemFontPickerDialog> {
  final TextEditingController _searchController = TextEditingController();
  final ScrollController _resultsController = ScrollController();
  String _query = '';

  Set<String> get _bundledFamilies => {
    ...widget.bundledFamilies,
    ...bundledUiFonts.map((font) => font.family),
  }.map((font) => font.toLowerCase()).toSet();

  String? get _selectedNamedFamily {
    final family = widget.selectedFamily.trim();
    return family.isEmpty ? null : family;
  }

  bool get _selectedFamilyIsBundled {
    final family = _selectedNamedFamily;
    return family != null && _bundledFamilies.contains(family.toLowerCase());
  }

  @override
  void dispose() {
    _searchController.dispose();
    _resultsController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final colors = Theme.of(context).colorScheme;
    final screen = MediaQuery.sizeOf(context);
    final dialogHeight = (screen.height * 0.78).clamp(360.0, 680.0);
    return Dialog(
      insetPadding: const EdgeInsets.all(24),
      clipBehavior: Clip.antiAlias,
      child: SizedBox(
        width: 760,
        height: dialogHeight,
        child: Column(
          children: [
            Container(
              padding: const EdgeInsets.fromLTRB(20, 14, 12, 14),
              decoration: BoxDecoration(
                color: colors.surfaceContainerLow,
                border: Border(
                  bottom: BorderSide(color: colors.outlineVariant),
                ),
              ),
              child: Row(
                children: [
                  Container(
                    width: 34,
                    height: 34,
                    decoration: BoxDecoration(
                      color: colors.primary.withValues(alpha: 0.1),
                      borderRadius: BorderRadius.circular(9),
                    ),
                    child: Icon(
                      Icons.computer_rounded,
                      size: 18,
                      color: colors.primary,
                    ),
                  ),
                  const SizedBox(width: 11),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          l10n.tr('chooseSystemFont'),
                          style: const TextStyle(
                            fontSize: 16,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                        const SizedBox(height: 2),
                        Text(
                          l10n.tr('systemFontPickerDescription'),
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(
                            fontSize: 11.5,
                            color: colors.onSurfaceVariant,
                          ),
                        ),
                      ],
                    ),
                  ),
                  AccessibleIdentity(
                    identifier: AccessibleIdentities.dialogAction(
                      'system-font-picker',
                      'close',
                    ),
                    child: IconButton(
                      tooltip: l10n.tr('close'),
                      onPressed: () => Navigator.pop(context),
                      icon: const Icon(Icons.close_rounded, size: 19),
                    ),
                  ),
                ],
              ),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(20, 16, 20, 0),
              child: AccessibleIdentity(
                identifier: AccessibleIdentities.dialogAction(
                  'system-font-picker',
                  'search',
                ),
                child: TextField(
                  controller: _searchController,
                  autofocus: true,
                  onChanged: (value) => setState(() => _query = value),
                  decoration: InputDecoration(
                    hintText: l10n.tr('searchInstalledSystemFonts'),
                    prefixIcon: const Icon(Icons.search_rounded, size: 19),
                    suffixIcon: _query.isEmpty
                        ? null
                        : AccessibleIdentity(
                            identifier: AccessibleIdentities.dialogAction(
                              'system-font-picker',
                              'clear-search',
                            ),
                            child: IconButton(
                              tooltip: l10n.tr('clearSearch'),
                              onPressed: () {
                                _searchController.clear();
                                setState(() => _query = '');
                              },
                              icon: const Icon(Icons.close_rounded, size: 17),
                            ),
                          ),
                  ),
                ),
              ),
            ),
            Expanded(
              child: FutureBuilder<List<String>>(
                future: widget.fontFamilies,
                builder: (context, snapshot) {
                  if (snapshot.connectionState != ConnectionState.done) {
                    return _FontPickerLoading(
                      label: l10n.tr('loadingInstalledFonts'),
                    );
                  }
                  if (snapshot.hasError) {
                    return _FontPickerEmpty(
                      icon: Icons.error_outline_rounded,
                      label: l10n.tr('unableToLoadSystemFonts'),
                      detail: l10n.tr(
                        'youCanCloseAndReopenThisPickerToTryAgain',
                      ),
                    );
                  }
                  return _buildLoadedContent(
                    context,
                    snapshot.data ?? const [],
                  );
                },
              ),
            ),
            Container(
              padding: const EdgeInsets.fromLTRB(20, 10, 20, 12),
              decoration: BoxDecoration(
                color: colors.surfaceContainerLow,
                border: Border(top: BorderSide(color: colors.outlineVariant)),
              ),
              child: Row(
                children: [
                  Expanded(
                    child: Text(
                      l10n.tr('changesApplyAfterSaving'),
                      style: TextStyle(
                        fontSize: 11,
                        color: colors.onSurfaceVariant,
                      ),
                    ),
                  ),
                  AccessibleIdentity(
                    identifier: AccessibleIdentities.dialogAction(
                      'system-font-picker',
                      'cancel',
                    ),
                    child: TextButton(
                      onPressed: () => Navigator.pop(context),
                      child: Text(l10n.tr('cancel2')),
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildLoadedContent(BuildContext context, List<String> installed) {
    final l10n = context.l10n;
    final colors = Theme.of(context).colorScheme;
    final query = _query.trim().toLowerCase();
    final results = installed
        .where(
          (font) =>
              !_bundledFamilies.contains(font.toLowerCase()) &&
              (query.isEmpty || font.toLowerCase().contains(query)),
        )
        .toList(growable: false);
    final selectedFamily = _selectedNamedFamily;
    final selectedInstalled =
        selectedFamily != null &&
        installed.any(
          (font) => font.toLowerCase() == selectedFamily.toLowerCase(),
        );
    final selectedVisible =
        selectedFamily != null &&
        results.any(
          (font) => font.toLowerCase() == selectedFamily.toLowerCase(),
        );
    final showCurrentSelectionNotice =
        selectedFamily != null && !_selectedFamilyIsBundled && !selectedVisible;
    final automaticSelected = selectedFamily == null;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(20, 12, 20, 8),
          child: Row(
            children: [
              Text(
                l10n.tr('optionsFound', {'count': results.length + 1}),
                style: TextStyle(fontSize: 11, color: colors.onSurfaceVariant),
              ),
              const Spacer(),
              if (_query.trim().isNotEmpty)
                Text(
                  l10n.tr('typeANameToFilter'),
                  style: TextStyle(
                    fontSize: 11,
                    color: colors.onSurfaceVariant,
                  ),
                ),
            ],
          ),
        ),
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 16),
          child: _FontChoiceRow(
            identifier: AccessibleIdentities.dialogAction(
              'system-font-picker',
              'automatic',
            ),
            icon: Icons.auto_mode_rounded,
            label: l10n.tr('systemDefaultAutomatic'),
            detail: l10n.tr('followTheOperatingSystemWithoutAFixedFamily'),
            selected: automaticSelected,
            onTap: () => Navigator.pop(
              context,
              const FontFamilySelection.systemDefault(),
            ),
          ),
        ),
        if (showCurrentSelectionNotice)
          Padding(
            padding: const EdgeInsets.fromLTRB(20, 10, 20, 0),
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 11, vertical: 8),
              decoration: BoxDecoration(
                color: colors.errorContainer.withValues(alpha: 0.55),
                borderRadius: BorderRadius.circular(8),
              ),
              child: Row(
                children: [
                  Icon(
                    Icons.warning_amber_rounded,
                    size: 16,
                    color: colors.onErrorContainer,
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      '${l10n.tr('currentSystemFont', {'family': selectedFamily})} '
                      '${l10n.tr(selectedInstalled ? 'clearTheSearchToShowTheCurrentSystemFont' : 'savedSystemFontUnavailable')}',
                      style: TextStyle(
                        fontSize: 11,
                        color: colors.onErrorContainer,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        const SizedBox(height: 8),
        Expanded(
          child: results.isEmpty
              ? _FontPickerEmpty(
                  icon: Icons.search_off_rounded,
                  label: l10n.tr('noSystemFontMatches'),
                  detail: l10n.tr('clearTheSearchToSeeEveryInstalledFont'),
                )
              : Scrollbar(
                  controller: _resultsController,
                  thumbVisibility: true,
                  child: ListView.builder(
                    controller: _resultsController,
                    padding: const EdgeInsets.fromLTRB(16, 0, 16, 12),
                    itemCount: results.length,
                    itemBuilder: (context, index) {
                      final family = results[index];
                      return Padding(
                        padding: const EdgeInsets.only(bottom: 4),
                        child: _FontChoiceRow(
                          identifier: AccessibleIdentities.dialogAction(
                            'system-font-picker',
                            'family:$family',
                          ),
                          icon: Icons.font_download_outlined,
                          label: family,
                          detail: l10n.tr('installedSystemFont'),
                          fontFamily: family,
                          selected:
                              selectedFamily?.toLowerCase() ==
                              family.toLowerCase(),
                          onTap: () => Navigator.pop(
                            context,
                            FontFamilySelection(family),
                          ),
                        ),
                      );
                    },
                  ),
                ),
        ),
      ],
    );
  }
}

class _FontChoiceRow extends StatelessWidget {
  const _FontChoiceRow({
    required this.identifier,
    required this.icon,
    required this.label,
    required this.detail,
    required this.selected,
    required this.onTap,
    this.fontFamily,
  });

  final String identifier;
  final IconData icon;
  final String label;
  final String detail;
  final bool selected;
  final VoidCallback onTap;
  final String? fontFamily;

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    return AccessibleIdentity(
      identifier: identifier,
      child: Semantics(
        key: ValueKey('font-choice-semantics:$identifier'),
        button: true,
        selected: selected,
        onTap: onTap,
        child: Material(
          color: selected
              ? colors.primary.withValues(alpha: 0.09)
              : colors.surfaceContainerLow.withValues(alpha: 0.6),
          borderRadius: BorderRadius.circular(9),
          child: InkWell(
            onTap: onTap,
            borderRadius: BorderRadius.circular(9),
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 11, vertical: 9),
              decoration: BoxDecoration(
                border: Border.all(
                  color: selected ? colors.primary : colors.outlineVariant,
                ),
                borderRadius: BorderRadius.circular(9),
              ),
              child: Row(
                children: [
                  Icon(icon, size: 18, color: colors.primary),
                  const SizedBox(width: 9),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          label,
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(
                            fontFamily: fontFamily,
                            fontSize: 12.5,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                        const SizedBox(height: 1),
                        Text(
                          detail,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(
                            fontSize: 10.5,
                            color: colors.onSurfaceVariant,
                          ),
                        ),
                      ],
                    ),
                  ),
                  if (selected)
                    Icon(
                      Icons.check_circle_rounded,
                      size: 18,
                      color: colors.primary,
                    ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _FontPickerLoading extends StatelessWidget {
  const _FontPickerLoading({required this.label});

  final String label;

  @override
  Widget build(BuildContext context) {
    return MergeSemantics(
      child: Semantics(
        key: const ValueKey('system-font-picker.loading'),
        liveRegion: true,
        child: Center(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const SizedBox(
                width: 22,
                height: 22,
                child: CircularProgressIndicator(strokeWidth: 2.4),
              ),
              const SizedBox(height: 12),
              Text(
                label,
                style: TextStyle(
                  fontSize: 12,
                  color: Theme.of(context).colorScheme.onSurfaceVariant,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _FontPickerEmpty extends StatelessWidget {
  const _FontPickerEmpty({
    required this.icon,
    required this.label,
    required this.detail,
  });

  final IconData icon;
  final String label;
  final String detail;

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    return MergeSemantics(
      child: Semantics(
        key: const ValueKey('system-font-picker.empty'),
        liveRegion: true,
        child: Center(
          child: Padding(
            padding: const EdgeInsets.all(24),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Icon(icon, size: 28, color: colors.onSurfaceVariant),
                const SizedBox(height: 9),
                Text(
                  label,
                  textAlign: TextAlign.center,
                  style: const TextStyle(
                    fontSize: 12.5,
                    fontWeight: FontWeight.w600,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  detail,
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    fontSize: 11,
                    color: colors.onSurfaceVariant,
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
