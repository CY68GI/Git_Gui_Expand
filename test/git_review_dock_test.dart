import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:git_gui_expand/features/review/git_review_dock.dart';

void main() {
  testWidgets('review dock resizes between limits and collapses', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(1000, 800);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    await tester.pumpWidget(
      const MaterialApp(
        home: Scaffold(
          body: Align(
            alignment: Alignment.bottomCenter,
            child: SizedBox(
              width: 1000,
              child: GitReviewDock(
                initialHeight: 360,
                minHeight: 240,
                maxHeight: 560,
                child: ColoredBox(
                  color: Colors.white,
                  child: Center(child: Text('review')),
                ),
              ),
            ),
          ),
        ),
      ),
    );

    final dock = find.byKey(const Key('git-review-dock'));
    final handle = find.byKey(const Key('git-review-resize-handle'));
    expect(tester.getSize(dock).height, 360);

    await tester.drag(handle, const Offset(0, -120));
    await tester.pump();
    final expandedHeight = tester.getSize(dock).height;
    expect(expandedHeight, greaterThan(360));
    expect(expandedHeight, lessThanOrEqualTo(560));

    await tester.drag(handle, const Offset(0, 300));
    await tester.pump();
    expect(tester.getSize(dock).height, 240);

    await tester.drag(handle, const Offset(0, -160));
    await tester.pump();
    await tester.tap(handle);
    await tester.pump(const Duration(milliseconds: 80));
    await tester.tap(handle);
    await tester.pumpAndSettle();
    expect(tester.getSize(dock).height, 240);
  });
}
