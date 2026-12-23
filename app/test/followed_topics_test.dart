import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:mediahub_news/data/topics.dart';
import 'package:mediahub_news/ui/profile/profile_screen.dart';

void main() {
  Future<void> pump(WidgetTester tester, int count) => tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: FollowedTopics(
              topics: [
                for (var i = 1; i <= count; i++)
                  MergedTopic(
                    kind: TopicKind.category,
                    name: 'Θέμα $i',
                    termIds: const {},
                  ),
              ],
            ),
          ),
        ),
      );

  testWidgets('a long list shows five topics and opens from the +N chip',
      (tester) async {
    await pump(tester, 26);
    expect(find.textContaining('Θέμα'), findsNWidgets(5));

    await tester.tap(find.text('+21'));
    await tester.pump();
    expect(find.textContaining('Θέμα'), findsNWidgets(26));
    expect(find.text('+21'), findsNothing);

    await tester.tap(find.text('Λιγότερα'));
    await tester.pump();
    expect(find.textContaining('Θέμα'), findsNWidgets(5));
  });

  testWidgets('five topics or fewer show no extra chip', (tester) async {
    await pump(tester, 5);
    expect(find.textContaining('Θέμα'), findsNWidgets(5));
    expect(find.textContaining('+'), findsNothing);
    expect(find.text('Λιγότερα'), findsNothing);
  });
}
