import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../core/accessibility/accessible_control_semantics.dart';
import '../../core/accessibility/accessible_identities.dart';
import '../../core/localization/app_localizations.dart';
import '../../core/models/workspace_diagnostic_snapshot.dart';

const Key diagnosticSnapshotDialogKey = ValueKey<String>('diagnostic-snapshot');
const Key diagnosticSnapshotPreviewKey = ValueKey<String>(
  'diagnostic-snapshot-preview',
);
const Key diagnosticSnapshotCopyKey = ValueKey<String>(
  'diagnostic-snapshot-copy',
);
const Key diagnosticSnapshotCopiedKey = ValueKey<String>(
  'diagnostic-snapshot-copied',
);

typedef DiagnosticClipboardWriter = Future<void> Function(String text);

Future<void> writeDiagnosticTextToClipboard(String text) {
  return Clipboard.setData(ClipboardData(text: text));
}

class DiagnosticSnapshotDialog extends StatefulWidget {
  const DiagnosticSnapshotDialog({
    super.key,
    required this.snapshot,
    required this.text,
    this.clipboardWriter = writeDiagnosticTextToClipboard,
    this.onCopied,
  });

  final WorkspaceDiagnosticSnapshot snapshot;
  final String text;
  final DiagnosticClipboardWriter clipboardWriter;
  final ValueChanged<int>? onCopied;

  @override
  State<DiagnosticSnapshotDialog> createState() =>
      _DiagnosticSnapshotDialogState();
}

class _DiagnosticSnapshotDialogState extends State<DiagnosticSnapshotDialog> {
  bool _isCopying = false;
  bool _copied = false;
  bool _copyFailed = false;
  String _copyFailureType = '';

  Future<void> _copy() async {
    if (_isCopying) return;
    setState(() {
      _isCopying = true;
      _copyFailed = false;
    });
    try {
      await widget.clipboardWriter(widget.text);
      if (!mounted) return;
      setState(() {
        _copyingComplete(copied: true);
      });
      widget.onCopied?.call(widget.text.length);
    } catch (error) {
      if (!mounted) return;
      setState(() {
        _copyFailureType = error.runtimeType.toString();
        _copyingComplete(copied: false);
      });
    }
  }

  void _copyingComplete({required bool copied}) {
    _isCopying = false;
    _copied = copied;
    _copyFailed = !copied;
  }

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    final l10n = context.l10n;
    final previewSemanticsLabel =
        '${l10n.tr('workspaceDiagnostics')}\n${widget.text}';
    return AlertDialog(
      key: diagnosticSnapshotDialogKey,
      icon: const Icon(Icons.monitor_heart_outlined),
      title: Text(l10n.tr('workspaceDiagnostics')),
      content: SizedBox(
        width: 760,
        height: 520,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(
              l10n.tr('diagnosticsPreviewDescription'),
              style: TextStyle(
                color: colors.onSurfaceVariant,
                fontSize: 12.5,
                height: 1.45,
              ),
            ),
            const SizedBox(height: 4),
            Text(
              l10n.tr('diagnosticsReadOnlyNotice'),
              style: TextStyle(
                color: colors.onSurfaceVariant,
                fontSize: 12,
                fontWeight: FontWeight.w600,
              ),
            ),
            const SizedBox(height: 12),
            Expanded(
              child: DecoratedBox(
                decoration: BoxDecoration(
                  color: colors.surfaceContainerLowest,
                  border: Border.all(color: colors.outlineVariant),
                  borderRadius: BorderRadius.circular(10),
                ),
                child: Scrollbar(
                  child: SingleChildScrollView(
                    padding: const EdgeInsets.all(16),
                    child: SelectableText(
                      widget.text,
                      key: diagnosticSnapshotPreviewKey,
                      semanticsLabel: previewSemanticsLabel,
                      style: TextStyle(
                        color: colors.onSurface,
                        fontFamily: 'monospace',
                        fontSize: 12,
                        height: 1.5,
                      ),
                    ),
                  ),
                ),
              ),
            ),
            if (_copied || _copyFailed) ...[
              const SizedBox(height: 10),
              Semantics(
                liveRegion: true,
                child: Text(
                  l10n.tr(
                    _copied ? 'diagnosticsCopied' : 'diagnosticsCopyFailed',
                    _copied ? const {} : {'error': _copyFailureType},
                  ),
                  key: _copied ? diagnosticSnapshotCopiedKey : null,
                  style: TextStyle(
                    color: _copied ? colors.primary : colors.error,
                    fontSize: 12.5,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
            ],
          ],
        ),
      ),
      actions: [
        AccessibleControlSemantics(
          identifier: AccessibleIdentities.dialogAction('diagnostics', 'close'),
          label: l10n.tr('close'),
          onTap: () => Navigator.pop(context),
          child: TextButton(
            onPressed: () => Navigator.pop(context),
            child: Text(l10n.tr('close')),
          ),
        ),
        AccessibleControlSemantics(
          identifier: AccessibleIdentities.dialogAction('diagnostics', 'copy'),
          label: l10n.tr('copyDiagnostics'),
          enabled: !_isCopying,
          hint: _copied ? l10n.tr('diagnosticsCopied') : null,
          onTap: _copy,
          child: FilledButton.icon(
            key: diagnosticSnapshotCopyKey,
            onPressed: _isCopying ? null : _copy,
            icon: Icon(
              _copied ? Icons.check_rounded : Icons.copy_all_rounded,
              size: 17,
            ),
            label: Text(l10n.tr('copyDiagnostics')),
          ),
        ),
      ],
    );
  }
}
