import 'package:flutter/widgets.dart';

/// Adds a stable logical identity while preserving a control's own semantics.
///
/// Dialog actions keep their native label, enabled state, and semantic action.
/// Merging the wrapper and child creates one identifiable accessibility node.
class AccessibleIdentity extends StatelessWidget {
  const AccessibleIdentity({
    super.key,
    required this.identifier,
    required this.child,
  });

  final String identifier;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    return MergeSemantics(
      key: ValueKey(identifier),
      child: Semantics(identifier: identifier, child: child),
    );
  }
}
