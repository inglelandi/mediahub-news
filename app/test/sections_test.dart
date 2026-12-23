import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:material_ui/material_ui.dart';
import 'package:mediahub_news/data/feed_cache.dart';
import 'package:mediahub_news/data/feed_repository.dart';
import 'package:mediahub_news/data/models.dart';
import 'package:mediahub_news/data/preferences.dart';
import 'package:mediahub_news/data/sections.dart';
import 'package:mediahub_news/data/topics.dart';
import 'package:mediahub_news/data/wp_api.dart';
import 'package:mediahub_news/services.dart';
import 'package:mediahub_news/sources.dart';
import 'package:mediahub_news/ui/kit.dart';
import 'package:mediahub_news/ui/sections/sections_screen.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  GoogleFonts.config.allowRuntimeFetching = false;

  final economy = sections.first;
  final requests = <Uri>[];

  /// Every site has one category, "Επιχειρήσεις", and one tag, "Τράπεζες".
  http.Client client() => MockClient((request) async {
        requests.add(request.url);
        final path = request.url.path;
        final body = path.endsWith('/categories')
            ? [
                {'id': 900, 'name': 'Επιχειρήσεις', 'slug': 'e', 'count': 5},
              ]
            : path.endsWith('/tags')
                ? [
                    {'id': 901, 'name': 'Τράπεζες', 'slug': 't', 'count': 3},
                  ]
                : <Object>[];
        return http.Response(jsonEncode(body), 200,
            headers: {'content-type': 'application/json; charset=utf-8'});
      });

  setUp(() {
    requests.clear();
    SharedPreferences.setMockInitialValues({});
  });

  test('every section names known sites and has a key of its own', () {
    final known = {for (final s in sources) s.id};
    expect(sections.length, 10);
    expect({for (final s in sections) s.key}.length, 10);
    for (final section in sections) {
      expect(section.termIds, isNotEmpty, reason: section.name);
      expect(known.containsAll(section.termIds.keys), isTrue);
      expect(section.termIds.values.every((ids) => ids.isNotEmpty), isTrue);
    }
  });

  test('popular topics start with the sections, which replace a category of '
      'the same name', () async {
    final popular =
        await TopicRepository(WpApi(client()), sources).popular();
    expect(popular.map((t) => t.name).take(10), sections.map((s) => s.name));
    expect(popular.skip(10).map((t) => t.name), ['Τράπεζες']);
  });

  test('a section feed asks each site for all of its categories', () async {
    await FeedRepository(WpApi(client()), sources, FeedQuery.topic(economy))
        .refresh();
    expect(
      {for (final u in requests) u.host: u.queryParameters['categories']},
      {'businessvoice.gr': '49957,6431,49958,28485', 'govnews.gr': '4'},
    );
  });

  test('a followed section lifts a post in any of its categories, once', () {
    Article post(List<Topic> categories) => Article(
          id: 1,
          source: sources.first,
          date: DateTime.utc(2026),
          link: Uri.parse('https://a.test/1'),
          title: '',
          excerpt: '',
          categories: categories,
        );
    const a = Topic(id: 49957, name: 'Οικονομία', slug: 'a');
    const b = Topic(id: 28485, name: 'Αγορές Χρήματος', slug: 'b');
    expect(FeedRepository.relevance(post([a, b]), [economy]), 2);
    expect(FeedRepository.relevance(post([]), [economy]), 1);
  });

  test('topics stored before 2026-12-22 still load; one that became a section '
      'takes its ids', () async {
    SharedPreferences.setMockInitialValues({
      'followed_topics': jsonEncode([
        {'kind': 'category', 'name': 'Διεθνή', 'termIds': {'govnews': 8}},
        {'kind': 'tag', 'name': 'AI', 'termIds': {'startupper': 77}},
      ]),
    });
    final followed = (await Prefs.load(sources)).followed;
    expect(followed.first.termIds.keys,
        ['businessvoice', 'govnews', 'startupper']);
    expect(followed.last.termIds, {'startupper': [77]});
  });

  group('Sections tab', () {
    Future<Services> pump(WidgetTester tester) async {
      tester.view.physicalSize = const Size(390, 1000);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.reset);
      final api = WpApi(client());
      final services = Services(
        api: api,
        prefs: await Prefs.load(sources),
        topics: TopicRepository(api, sources),
        sources: sources,
        feedCache: FeedCache(await SharedPreferences.getInstance(), sources),
      );
      await tester.pumpWidget(
        MaterialApp(home: SectionsScreen(services: services)),
      );
      await tester.pumpAndSettle();
      return services;
    }

    testWidgets('lists the ten sections with site icons and follows in place',
        (tester) async {
      final services = await pump(tester);
      expect(find.byType(TopicRow), findsNWidgets(10));
      expect(
        find.descendant(
          of: find.byType(TopicRow).first,
          matching: find.byType(SourceMark),
        ),
        findsNWidgets(2),
      );
      await tester.tap(find.text('Ακολούθησε').first);
      await tester.pumpAndSettle();
      expect(services.prefs.isFollowed(economy.key), isTrue);
      expect(find.text('✓ Ακολουθείς'), findsOneWidget);
    });

    testWidgets('typing filters all topics without accents; submitting '
        'searches stories', (tester) async {
      await pump(tester);
      await tester.enterText(find.byType(TextField), 'τραπεζ');
      await tester.pumpAndSettle();
      expect(find.byType(TopicRow), findsOneWidget);
      expect(find.text('#Τράπεζες'), findsOneWidget);
      requests.clear();
      await tester.tap(find.text('Αναζήτηση στα άρθρα'));
      await tester.pumpAndSettle();
      expect(requests.map((u) => u.queryParameters['search']).toSet(),
          {'τραπεζ'});
      expect(find.text('Κανένα άρθρο για «τραπεζ»'), findsOneWidget);
    });

    testWidgets('the switch shows boxes, with Follow, and is remembered',
        (tester) async {
      final services = await pump(tester);
      expect(find.byType(TopicBox), findsNothing);
      await tester.tap(find.byTooltip('Προβολή σε πλαίσια'));
      await tester.pumpAndSettle();
      expect(find.byType(TopicRow), findsNothing);
      expect(find.byType(TopicBox), findsNWidgets(10));
      await tester.tap(find.byTooltip('Ακολούθησε').first);
      await tester.pumpAndSettle();
      expect(services.prefs.isFollowed(economy.key), isTrue);
      expect(find.byTooltip('Ακολουθείς'), findsOneWidget);
      expect((await Prefs.load(sources)).sectionsAsBoxes, isTrue);

      // Filtering must not leave a photo behind on another topic's box.
      final box = tester.element(find.byType(TopicBox).first);
      await tester.enterText(find.byType(TextField), 'διεθνη');
      await tester.pumpAndSettle();
      expect(tester.element(find.byType(TopicBox)), isNot(same(box)));
      await tester.enterText(find.byType(TextField), '');
      await tester.pumpAndSettle();

      await tester.tap(find.byTooltip('Προβολή σε λίστα'));
      await tester.pumpAndSettle();
      expect(find.byType(TopicRow), findsNWidgets(10));
    });

    testWidgets('a section only on a disabled site is hidden', (tester) async {
      final services = await pump(tester);
      await services.prefs.setEnabledSources({'startupper'});
      await tester.pumpAndSettle();
      expect(find.text('Αυτοδιοίκηση'), findsNothing);
      expect(find.text('Startups & Καινοτομία'), findsOneWidget);
    });
  });
}
