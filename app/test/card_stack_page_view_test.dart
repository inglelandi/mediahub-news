import 'dart:ui' as ui;

import 'package:flutter/rendering.dart' show RenderRepaintBoundary;
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:mediahub_news/ui/feed/card_stack_page_view.dart';

void main() {
  testWidgets('a move in flight keeps the outgoing page under the incoming one',
      (tester) async {
    final controller = PageController();
    addTearDown(controller.dispose);
    await tester.pumpWidget(
      MaterialApp(
        home: CardStackPageView(
          controller: controller,
          itemCount: 3,
          itemBuilder: (_, i) => Center(child: Text('page $i')),
        ),
      ),
    );
    final pager = tester.getRect(find.byType(CardStackPageView));
    expect(find.text('page 0'), findsOneWidget);
    expect(find.text('page 1'), findsNothing);
    expect(tester.getCenter(find.text('page 0')), pager.center);
    // The page's opaque background would hide ripples drawn behind it.
    expect(
      find.ancestor(
        of: find.text('page 0'),
        matching: find.descendant(
          of: find.byType(CardStackPageView),
          matching: find.byType(Material),
        ),
      ),
      findsOneWidget,
    );

    // Mid-move: page 0 stays put underneath while page 1 slides up over it.
    controller.jumpTo(pager.height * 0.3);
    await tester.pump();
    expect(tester.takeException(), isNull);
    expect(tester.getCenter(find.text('page 0')).dy,
        moreOrLessEquals(pager.center.dy, epsilon: 0.5));
    expect(tester.getCenter(find.text('page 1')).dy,
        moreOrLessEquals(pager.center.dy + pager.height * 0.7, epsilon: 0.5));

    // Landed: only the top card is left, full screen.
    controller.jumpTo(pager.height);
    await tester.pump();
    expect(find.text('page 0'), findsNothing);
    expect(find.text('page 1'), findsOneWidget);
    expect(tester.getCenter(find.text('page 1')), pager.center);
    // The page left behind is kept alive one screen back but must not be
    // painted under the new top card.
    expect(
      find.ancestor(
        of: find.text('page 0', skipOffstage: false),
        matching: find.byWidgetPredicate((w) => w is Offstage && w.offstage,
            skipOffstage: false),
      ),
      findsOneWidget,
    );
  });

  testWidgets('the page left behind never shows through as a move ends',
      (tester) async {
    final controller = PageController();
    addTearDown(controller.dispose);
    final boundary = GlobalKey();
    // Page 1 paints no background, like the feed's story pages.
    await tester.pumpWidget(
      MaterialApp(
        home: RepaintBoundary(
          key: boundary,
          child: CardStackPageView(
            controller: controller,
            itemCount: 2,
            itemBuilder: (_, i) => i == 0
                ? const ColoredBox(color: Color(0xFFFF0000))
                : const SizedBox.expand(),
          ),
        ),
      ),
    );
    final size = tester.getSize(find.byType(CardStackPageView));
    final background =
        Theme.of(boundary.currentContext!).scaffoldBackgroundColor;

    for (final progress in [0.99, 0.9985, 0.9999, 1.0]) {
      controller.jumpTo(size.height * progress);
      await tester.pump();
      final center = await tester.runAsync(() async {
        final image = await (boundary.currentContext!.findRenderObject()!
                as RenderRepaintBoundary)
            .toImage();
        final bytes =
            (await image.toByteData(format: ui.ImageByteFormat.rawRgba))!;
        final at =
            (image.height ~/ 2 * image.width + image.width ~/ 2) * 4;
        image.dispose();
        return Color.fromARGB(bytes.getUint8(at + 3), bytes.getUint8(at),
            bytes.getUint8(at + 1), bytes.getUint8(at + 2));
      });
      expect(center, isSameColorAs(background), reason: 'at $progress');
    }
  });

  testWidgets('pages keep their state through a move', (tester) async {
    final controller = PageController();
    addTearDown(controller.dispose);
    final created = <int>[];
    await tester.pumpWidget(
      MaterialApp(
        home: CardStackPageView(
          controller: controller,
          itemCount: 2,
          itemBuilder: (_, i) => _Probe(onCreated: () => created.add(i)),
        ),
      ),
    );
    // Recreating a page mid-move reloads its images, which blink.
    for (final page in [1, 0]) {
      controller.animateToPage(page,
          duration: const Duration(milliseconds: 300), curve: Curves.easeOut);
      await tester.pumpAndSettle();
    }
    expect(created, [0, 1]);
  });
}

class _Probe extends StatefulWidget {
  const _Probe({required this.onCreated});

  final VoidCallback onCreated;

  @override
  State<_Probe> createState() => _ProbeState();
}

class _ProbeState extends State<_Probe> {
  @override
  void initState() {
    super.initState();
    widget.onCreated();
  }

  @override
  Widget build(BuildContext context) => const SizedBox.expand();
}
