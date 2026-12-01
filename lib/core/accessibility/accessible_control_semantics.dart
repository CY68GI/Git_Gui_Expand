import 'package:flutter/widgets.dart';

class AccessibleControlSemantics extends StatelessWidget {
  const AccessibleControlSemantics({
    super.key,
    required this.identifier,
    required this.label,
    required this.child,
    this.hint,
    this.enabled = true,
    this.selected,
    this.button = true,
    this.onTap,
  });

  final String identifier;
  final String label;
  final String? hint;
  final bool enabled;
  final bool? selected;
  final bool button;
  final VoidCallback? onTap;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      key: ValueKey(identifier),
      identifier: identifier,
      container: true,
      button: button,
      enabled: enabled,
      selected: selected,
      label: label,
      hint: hint,
      onTap: enabled ? onTap : null,
      excludeSemantics: true,
      child: child,
    );
  }
}
