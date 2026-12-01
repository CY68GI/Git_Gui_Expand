/// Stable, namespaced logical identities for accessible workspace controls.
///
/// Identities are deliberately independent of localized text, theme, color,
/// font, and responsive layout. Paths are treated as opaque data so a logical
/// path is never normalized differently by the identity scheme.
abstract final class AccessibleIdentities {
  static String explorerPanel(String side) {
    return 'explorer.${_segment(side, 'side')}.panel';
  }

  static String explorerRow(String side, String relativePath) {
    return 'explorer.${_segment(side, 'side')}.row:$relativePath';
  }

  static String command(String commandId) {
    return 'command:${_segment(commandId, 'commandId')}';
  }

  static String reviewScope(String scope) {
    return 'review.scope:${_segment(scope, 'scope')}';
  }

  static String dialogAction(String dialogId, String actionId) {
    return 'dialog:${_segment(dialogId, 'dialogId')}.${_segment(actionId, 'actionId')}';
  }

  static String operationPlanAction(String actionId) {
    return 'operation-plan.action:${_segment(actionId, 'actionId')}';
  }

  static String _segment(String value, String name) {
    if (value.isEmpty) {
      throw ArgumentError.value(value, name, 'must not be empty');
    }
    return value;
  }
}
