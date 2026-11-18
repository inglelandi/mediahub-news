import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';

/// Vertical pager that turns pages like Flipboard's FlipView. The screen is
/// hinged along its horizontal centre line: the bottom half of the current
/// page lifts towards the reader and folds over, showing the top half of the
/// next page on its back, while the next page's bottom half waits underneath.
/// The PageView keeps its gestures and snapping; only the painting changes
/// while a turn is in flight. One page is kept ready off screen, like
/// FlipView's offscreen page limit of 1.
class FlipPageView extends StatelessWidget {
  const FlipPageView({
    super.key,
    required this.controller,
    required this.itemCount,
    required this.itemBuilder,
    this.onPageChanged,
  });

  final PageController controller;
  final int itemCount;
  final IndexedWidgetBuilder itemBuilder;
  final ValueChanged<int>? onPageChanged;

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, constraints) {
        final height = constraints.maxHeight;
        return PageView.builder(
          controller: controller,
          scrollDirection: Axis.vertical,
          itemCount: itemCount,
          onPageChanged: onPageChanged,
          allowImplicitScrolling: true,
          itemBuilder: (context, index) => _FoldingPage(
            controller: controller,
            index: index,
            itemCount: itemCount,
            itemBuilder: itemBuilder,
            height: height,
            child: itemBuilder(context, index),
          ),
        );
      },
    );
  }
}

/// One pager item. At rest it is its page; while the pager moves from this
/// page to the next it paints the whole turn, and the next item paints
/// nothing until the turn completes.
class _FoldingPage extends StatelessWidget {
  const _FoldingPage({
    required this.controller,
    required this.index,
    required this.itemCount,
    required this.itemBuilder,
    required this.height,
    required this.child,
  });

  final PageController controller;
  final int index;
  final int itemCount;
  final IndexedWidgetBuilder itemBuilder;
  final double height;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: controller,
      child: RepaintBoundary(child: child),
      builder: (context, child) {
        final page = controller.hasClients && controller.position.haveDimensions
            ? controller.page ?? index.toDouble()
            : controller.initialPage.toDouble();
        // How far this page has turned towards the next one.
        final t = page - index;
        final resting = t.abs() < 0.002;
        final rubberBanding =
            (t < 0 && index == 0) || (t > 0 && index == itemCount - 1);
        if (resting || rubberBanding) return child!;
        // The page before this one paints the turn that reveals it.
        if (t < 0 || t >= 1) return Offstage(child: child);
        return Transform.translate(
          // Cancel the pager's scroll so the fold fills the viewport.
          offset: Offset(0, t * height),
          child: _Fold(
            progress: t,
            height: height,
            front: child!,
            frontCopy: itemBuilder(context, index),
            back: itemBuilder(context, index + 1),
            backCopy: itemBuilder(context, index + 1),
          ),
        );
      },
    );
  }
}

/// The turn itself. `front` is the outgoing page (its top half stays put),
/// `back` the incoming one (its bottom half waits underneath); the copies are
/// the two faces of the flap that swings about the centre line.
class _Fold extends StatelessWidget {
  const _Fold({
    required this.progress,
    required this.height,
    required this.front,
    required this.frontCopy,
    required this.back,
    required this.backCopy,
  });

  final double progress;
  final double height;
  final Widget front;
  final Widget frontCopy;
  final Widget back;
  final Widget backCopy;

  @override
  Widget build(BuildContext context) {
    final half = height / 2;
    final angle = progress * math.pi;
    final lifting = angle < math.pi / 2;
    final cos = math.cos(angle);
    // A face tilted away from the light darkens; the half under the flap sits
    // in its shadow, deepest when the flap is nearly flat on it.
    final flapShade = 0.6 * (1 - cos.abs());
    Matrix4 hinge(double rotation) => Matrix4.identity()
      ..setEntry(3, 2, 0.001)
      ..rotateX(rotation);
    return Stack(
      children: [
        Positioned(
          top: 0,
          left: 0,
          right: 0,
          height: half,
          child: _Shaded(
            alpha: 0.35 * math.max(0.0, -cos),
            child: _Half(top: true, height: height, child: front),
          ),
        ),
        Positioned(
          top: half,
          left: 0,
          right: 0,
          height: half,
          child: _Shaded(
            alpha: 0.35 * math.max(0.0, cos),
            child: _Half(top: false, height: height, child: back),
          ),
        ),
        // Until edge-on, the flap is this page's bottom half lifting off its
        // hinge; after that it is the next page's top half coming down.
        Positioned(
          top: half,
          left: 0,
          right: 0,
          height: half,
          child: Offstage(
            offstage: !lifting,
            child: Transform(
              alignment: Alignment.topCenter,
              transform: hinge(-angle),
              child: _Shaded(
                alpha: flapShade,
                child: _Half(top: false, height: height, child: frontCopy),
              ),
            ),
          ),
        ),
        Positioned(
          top: 0,
          left: 0,
          right: 0,
          height: half,
          child: Offstage(
            offstage: lifting,
            child: Transform(
              alignment: Alignment.bottomCenter,
              transform: hinge(math.pi - angle),
              child: _Shaded(
                alpha: flapShade,
                child: _Half(top: true, height: height, child: backCopy),
              ),
            ),
          ),
        ),
      ],
    );
  }
}

/// The top or bottom half of a full-height page.
class _Half extends StatelessWidget {
  const _Half({required this.top, required this.height, required this.child});

  final bool top;
  final double height;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    return ClipRect(
      child: OverflowBox(
        alignment: top ? Alignment.topCenter : Alignment.bottomCenter,
        minHeight: height,
        maxHeight: height,
        child: child,
      ),
    );
  }
}

/// A translucent black wash over its child.
class _Shaded extends StatelessWidget {
  const _Shaded({required this.alpha, required this.child});

  final double alpha;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    return Stack(
      fit: StackFit.expand,
      children: [
        child,
        IgnorePointer(
          child: ColoredBox(color: Colors.black.withValues(alpha: alpha)),
        ),
      ],
    );
  }
}
