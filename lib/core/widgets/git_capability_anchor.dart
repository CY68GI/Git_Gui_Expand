import 'package:flutter/widgets.dart';

import '../models/git_capability_contract.dart';

class GitCapabilityAnchor extends StatelessWidget {
  const GitCapabilityAnchor({
    super.key,
    required this.capabilityId,
    required this.child,
  });

  final String capabilityId;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    final capability = gitCapabilityById(capabilityId);
    return Semantics(
      key: ValueKey(capability.visibleEntryKey),
      container: true,
      child: child,
    );
  }
}
