import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:mediahub_news/ui/feed/flip_page_view.dart';

void main() {
  testWidgets('a turn in flight draws the halves of both pages',
      (tester) async {
    final controller = PageController();
    addTearDown(controller.dispose);
    await tester.pumpWidget(
      MaterialApp(
        home: FlipPageView(
          controller: controller,
          itemCount: 3,
          itemBuilder: (_, i) => Center(child: Text('page $i')),
        ),
      ),
    );
    expect(find.text('page 0'), findsOneWidget);
    expect(find.text('page 1'), findsNothing);

    final height = tester.getSize(find.byType(FlipPageView)).height;
    // Lifting: this page's top half stays and its bottom half is the flap.
    controller.jumpTo(height * 0.3);
    await tester.pump();
    expect(tester.takeException(), isNull);
    expect(find.text('page 0'), findsNWidgets(2));
    expect(find.text('page 1'), findsOneWidget);

    // Past edge-on: the next page's top half comes down as the flap.
    controller.jumpTo(height * 0.7);
    await tester.pump();
    expect(tester.takeException(), isNull);
    expect(find.text('page 0'), findsOneWidget);
    expect(find.text('page 1'), findsNWidgets(2));

    controller.jumpTo(height);
    await tester.pump();
    expect(find.text('page 0'), findsNothing);
    expect(find.text('page 1'), findsOneWidget);
  });
}
