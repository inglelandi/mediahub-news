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
        final flat = (t < 0 && index == 0) ||
            (t > 0 && index == itemCount - 1) ||
            MediaQuery.disableAnimationsOf(context);
        // Progress as the card underneath, and as the card on top.
        final under = flat ? 0.0 : t.clamp(0.0, 1.0);
        final over = flat ? 0.0 : (-t).clamp(0.0, 1.0);
        final corners = BorderRadius.vertical(top: Radius.circular(20 * over));
        // Keep the same widgets in every state: swapping wrappers would
        // recreate the page mid-move and make its images blink.
        return Offstage(
          // Once the move is over the page left behind sits a screen or more
          // back; pinning it into view would paint it under the new top card.
          offstage: t >= 1,
          child: Transform.translate(
            // Cancel the pager's scroll so the card underneath stays put.
            offset: Offset(0, under * height),
            child: Transform.scale(
              scale: 1 - 0.06 * under,
              child: DecoratedBox(
                decoration: BoxDecoration(
                  // Pages paint no background of their own; the top card
                  // needs one until it lands, or the card underneath shows
                  // through in the last frames.
                  color: Theme.of(context).scaffoldBackgroundColor,
                  borderRadius: corners,
                  boxShadow: [
                    BoxShadow(
                      color: Colors.black.withValues(alpha: 0.35 * over),
                      blurRadius: 24,
                      offset: const Offset(0, -8),
                    ),
                  ],
                ),
                child: DecoratedBox(
                  position: DecorationPosition.foreground,
                  decoration: BoxDecoration(
                    color: Colors.black.withValues(alpha: 0.35 * under),
                  ),
                  child: ClipRRect(
                    borderRadius: corners,
                    // Tap ripples draw on the nearest Material; without one
                    // here the background above would cover them.
                    child: Material(
                      type: MaterialType.transparency,
                      child: child,
                    ),
                  ),
                ),
              ),
            ),
          ),
        );
      },
    );
  }
}
