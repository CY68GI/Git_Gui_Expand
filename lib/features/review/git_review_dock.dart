import 'package:flutter/material.dart';

class GitReviewDock extends StatefulWidget {
  const GitReviewDock({
    super.key,
    required this.child,
    required this.initialHeight,
    required this.minHeight,
    required this.maxHeight,
  });

  final Widget child;
  final double initialHeight;
  final double minHeight;
  final double maxHeight;

  @override
  State<GitReviewDock> createState() => _GitReviewDockState();
}

class _GitReviewDockState extends State<GitReviewDock> {
  late double _height;

  @override
  void initState() {
    super.initState();
    _height = _clamp(widget.initialHeight);
  }

  @override
  void didUpdateWidget(GitReviewDock oldWidget) {
    super.didUpdateWidget(oldWidget);
    _height = _clamp(_height);
  }

  double _clamp(double value) {
    return value.clamp(widget.minHeight, widget.maxHeight).toDouble();
  }

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    return SizedBox(
      key: const Key('git-review-dock'),
      height: _height,
      child: Column(
        children: [
          MouseRegion(
            cursor: SystemMouseCursors.resizeUpDown,
            child: GestureDetector(
              key: const Key('git-review-resize-handle'),
              behavior: HitTestBehavior.opaque,
              onVerticalDragUpdate: (details) {
                setState(() {
                  _height = _clamp(_height - details.delta.dy);
                });
              },
              onDoubleTap: () {
                setState(() => _height = _clamp(widget.minHeight));
              },
              child: SizedBox(
                height: 11,
                child: Center(
                  child: Container(
                    width: 42,
                    height: 4,
                    decoration: BoxDecoration(
                      color: colors.outline,
                      borderRadius: BorderRadius.circular(999),
                    ),
                  ),
                ),
              ),
            ),
          ),
          Expanded(child: widget.child),
        ],
      ),
    );
  }
}
