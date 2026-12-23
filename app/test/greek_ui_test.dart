import 'package:flutter_test/flutter_test.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:material_ui/material_ui.dart';
import 'package:mediahub_news/data/feed_cache.dart';
import 'package:mediahub_news/data/preferences.dart';
import 'package:mediahub_news/data/topics.dart';
import 'package:mediahub_news/data/wp_api.dart';
import 'package:mediahub_news/main.dart';
import 'package:mediahub_news/services.dart';
import 'package:mediahub_news/sources.dart';
import 'package:mediahub_news/ui/feed/article_card.dart';
import 'package:mediahub_news/ui/kit.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  GoogleFonts.config.allowRuntimeFetching = false;

  testWidgets('the app is Greek on an English phone, Flutter\'s own texts too',
      (tester) async {
    tester.platformDispatcher.localesTestValue = const [Locale('en', 'US')];
    addTearDown(tester.platformDispatcher.clearLocalesTestValue);
    SharedPreferences.setMockInitialValues({});
    final api = WpApi(MockClient((_) async => http.Response('[]', 200)));
    await tester.pumpWidget(
      MediahubApp(
        services: Services(
          api: api,
          prefs: await Prefs.load(sources),
          topics: TopicRepository(api, sources),
          sources: sources,
          feedCache: FeedCache(await SharedPreferences.getInstance(), sources),
        ),
      ),
    );
    await tester.pumpAndSettle();
    final title = find.text('Τι σε περιγράφει καλύτερα;');
    expect(title, findsOneWidget);
    expect(
      MaterialLocalizations.of(tester.element(title)).pasteButtonLabel,
      'Επικόλληση',
    );
  });

  test('relative times are Greek', () {
    final now = DateTime.utc(2026, 12, 23, 12);
    String ago(Duration d) => timeAgo(now.subtract(d), now: now);
    expect(ago(const Duration(seconds: 5)), 'τώρα');
    expect(ago(const Duration(minutes: 5)), '5 λ.');
    expect(ago(const Duration(hours: 2)), '2 ώ.');
    expect(ago(const Duration(days: 5)), '5 ημ.');
    expect(ago(const Duration(days: 30)), '23 Νοε');
  });

  testWidgets('section labels are capitals without accents', (tester) async {
    await tester.pumpWidget(
      const MaterialApp(home: SectionLabel('Λογαριασμός')),
    );
    expect(find.text('ΛΟΓΑΡΙΑΣΜΟΣ'), findsOneWidget);
  });
}
