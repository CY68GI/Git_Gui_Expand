import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

const windowsOnlyTag = 'windows-only';
const linuxOnlyTag = 'linux-only';
const goldenWindowsTag = 'golden-windows';
const goldenLinuxTag = 'golden-linux';

void windowsOnlyTest(
  String description,
  dynamic Function() body, {
  Timeout? timeout,
}) {
  test(
    description,
    body,
    tags: const [windowsOnlyTag],
    timeout: timeout,
    skip: Platform.isWindows ? false : 'Requires Windows.',
  );
}

void linuxOnlyTest(
  String description,
  dynamic Function() body, {
  Timeout? timeout,
}) {
  test(
    description,
    body,
    tags: const [linuxOnlyTag],
    timeout: timeout,
    skip: Platform.isLinux ? false : 'Requires Linux.',
  );
}

void windowsOnlyWidgetTest(String description, WidgetTesterCallback body) {
  testWidgets(
    description,
    body,
    tags: const [windowsOnlyTag],
    skip: !Platform.isWindows,
  );
}

void windowsGoldenWidgetTest(String description, WidgetTesterCallback body) {
  testWidgets(
    description,
    body,
    tags: const [goldenWindowsTag],
    skip: !Platform.isWindows,
  );
}

void linuxGoldenWidgetTest(String description, WidgetTesterCallback body) {
  testWidgets(
    description,
    body,
    tags: const [goldenLinuxTag],
    skip: !Platform.isLinux,
  );
}
