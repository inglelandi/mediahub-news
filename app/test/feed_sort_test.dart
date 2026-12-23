import 'package:flutter_test/flutter_test.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:material_ui/material_ui.dart';
import 'package:mediahub_news/data/feed_cache.dart';
import 'package:mediahub_news/data/feed_repository.dart';
import 'package:mediahub_news/data/preferences.dart';
import 'package:mediahub_news/data/topics.dart';
import 'package:mediahub_news/data/wp_api.dart';
import 'package:mediahub_news/services.dart';
import 'package:mediahub_news/sources.dart';
import 'package:mediahub_news/ui/home/home_shell.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  GoogleFonts.config.allowRuntimeFetching = false;

  testWidgets('the switch above the feed reloads it and is remembered',
      (tester) async {
    SharedPreferences.setMockInitialValues({});
    final requests = <Uri>[];
    final api = WpApi(MockClient((request) async {
      requests.add(request.url);
      return http.Response('[]', 200);
    }));
    final prefs = await Prefs.load(sources);
    await tester.pumpWidget(
      MaterialApp(
        home: HomeShell(
          services: Services(
            api: api,
            prefs: prefs,
            topics: TopicRepository(api, sources),
            sources: sources,
            feedCache: FeedCache(await SharedPreferences.getInstance(), sources),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();
    expect(prefs.feedSort, FeedSort.relevant);
    requests.clear();

    await tester.tap(find.text('Δημοφιλή'));
    await tester.pumpAndSettle();

    final posts = requests.where(
      (u) => u.queryParameters['mediahub_sort'] == 'views',
    );
    expect(posts.map((u) => u.host).toSet().length, sources.length);
    expect((await Prefs.load(sources)).feedSort, FeedSort.popular);
  });
}
