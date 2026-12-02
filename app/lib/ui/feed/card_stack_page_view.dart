import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';

/// Vertical pager that moves between pages like cards landing on a stack:
/// the next page slides up over the current one, which stays put, shrinks a
/// little and darkens underneath; swiping back slides the top card off
/// again. At rest only the top card is visible, full screen. The PageView
/// keeps its gestures and snapping; only the painting changes while a move
/// is in flight. One page is kept ready off screen.
class CardStackPageView extends StatelessWidget {
  const CardStackPageView({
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
          itemBuilder: (context, index) => _StackedPage(
            controller: controller,
            index: index,
            itemCount: itemCount,
            height: height,
            child: itemBuilder(context, index),
          ),
        );
      },
    );
  }
}

/// One pager item. While the pager has moved past it, it is the card
/// underneath: pinned in place, scaled down and dimmed by how far the move
/// has gone. While the pager is still before it, it is the card on top: it
/// slides with the pager and casts a shadow on the card below. The PageView
/// paints later pages over earlier ones, which puts the top card on top.
class _StackedPage extends StatelessWidget {
  const _StackedPage({
    required this.controller,
    required this.index,
    required this.itemCount,
    required this.height,
    required this.child,
  });

  final PageController controller;
  final int index;
  final int itemCount;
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
        // How far the pager has moved past this page towards the next one.
        final t = page - index;
        final resting = t.abs() < 0.002;
        final rubberBanding =
            (t < 0 && index == 0) || (t > 0 && index == itemCount - 1);
        if (resting ||
            rubberBanding ||
            MediaQuery.disableAnimationsOf(context)) {
          return child!;
        }
        // Once the move is over the page left behind sits a screen or more
        // back; pinning it into view would paint it under the new top card.
        if (t >= 1) return Offstage(child: child);
        if (t > 0) {
          final p = math.min(t, 1.0);
          return Transform.translate(
            // Cancel the pager's scroll so the card underneath stays put.
            offset: Offset(0, t * height),
            child: Transform.scale(
              scale: 1 - 0.06 * p,
              child: DecoratedBox(
                position: DecorationPosition.foreground,
                decoration: BoxDecoration(
                  color: Colors.black.withValues(alpha: 0.35 * p),
                ),
                child: child,
              ),
            ),
          );
        }
        final p = math.min(-t, 1.0);
        final corners = BorderRadius.vertical(top: Radius.circular(20 * p));
        return DecoratedBox(
          decoration: BoxDecoration(
            // Pages paint no background of their own; the top card needs
            // one to cover the card underneath.
            color: Theme.of(context).scaffoldBackgroundColor,
            borderRadius: corners,
            boxShadow: [
              BoxShadow(
                color: Colors.black.withValues(alpha: 0.35 * p),
                blurRadius: 24,
                offset: const Offset(0, -8),
              ),
            ],
          ),
          child: ClipRRect(borderRadius: corners, child: child),
        );
      },
    );
  }
}
