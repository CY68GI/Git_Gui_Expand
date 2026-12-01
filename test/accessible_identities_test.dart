import 'package:flutter_test/flutter_test.dart';
import 'package:git_gui_expand/core/accessibility/accessible_identities.dart';

void main() {
  group('AccessibleIdentities', () {
    test('uses deterministic namespaced identities', () {
      expect(AccessibleIdentities.explorerPanel('left'), 'explorer.left.panel');
      expect(
        AccessibleIdentities.explorerRow('left', 'lib/main.dart'),
        'explorer.left.row:lib/main.dart',
      );
      expect(
        AccessibleIdentities.command('explorer.copy-selection'),
        'command:explorer.copy-selection',
      );
      expect(
        AccessibleIdentities.reviewScope('working-tree'),
        'review.scope:working-tree',
      );
      expect(
        AccessibleIdentities.dialogAction('settings', 'confirm'),
        'dialog:settings.confirm',
      );
      expect(
        AccessibleIdentities.operationPlanAction('push'),
        'operation-plan.action:push',
      );
    });

    test('left and right explorer identities never collide', () {
      const path = 'lib/shared.dart';

      final leftPanel = AccessibleIdentities.explorerPanel('left');
      final rightPanel = AccessibleIdentities.explorerPanel('right');
      final leftRow = AccessibleIdentities.explorerRow('left', path);
      final rightRow = AccessibleIdentities.explorerRow('right', path);

      expect(leftPanel, isNot(rightPanel));
      expect(leftRow, isNot(rightRow));
      expect(leftRow, contains('left'));
      expect(rightRow, contains('right'));
    });

    test('treats relative paths as opaque stable data', () {
      const path = ' folder with spaces /a:b\\c.md ';

      expect(
        AccessibleIdentities.explorerRow('right', path),
        'explorer.right.row:$path',
      );
    });

    test('rejects empty identity segments', () {
      expect(() => AccessibleIdentities.explorerPanel(''), throwsArgumentError);
      expect(
        () => AccessibleIdentities.dialogAction('settings', ''),
        throwsArgumentError,
      );
    });
  });
}
