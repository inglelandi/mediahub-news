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
}
