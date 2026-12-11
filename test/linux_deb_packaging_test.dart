import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

void main() {
  test('Linux DEB packaging keeps the expected install and data layout', () {
    final script = _read('tool/package_linux_deb.sh');
    final wrapper = _read('packaging/linux/deb/git-gui-expand');
    final desktop = _read('packaging/linux/deb/git-gui-expand.desktop');

    expect(script, contains('/usr/lib/git-gui-expand'));
    expect(script, contains('/usr/bin/git-gui-expand'));
    expect(script, contains(r'git-gui-expand_${version}-1_amd64.deb'));
    expect(script, contains('--root-owner-group'));
    expect(script, contains('libgtk-3-0t64 | libgtk-3-0'));
    expect(script, isNot(contains('PortableGit')));

    expect(wrapper, contains('GIT_GUI_EXPAND_DATA_ROOT'));
    expect(wrapper, contains('XDG_DATA_HOME'));
    expect(wrapper, contains('/.local/share'));
    expect(wrapper, contains('exec /usr/lib/git-gui-expand/git_gui_expand'));

    expect(desktop, contains('Name=Git GUI Expand'));
    expect(desktop, contains('Exec=/usr/bin/git-gui-expand %F'));
    expect(desktop, contains('Icon=git_gui_expand'));
    expect(desktop, contains('Categories=Development;RevisionControl;'));
  });
}

String _read(String relativePath) {
  return File(
    [
      Directory.current.path,
      ...relativePath.split('/'),
    ].join(Platform.pathSeparator),
  ).readAsStringSync();
}
