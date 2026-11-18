import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:mediahub_news/data/feed_cache.dart';
import 'package:mediahub_news/data/feed_repository.dart';
import 'package:mediahub_news/data/models.dart';
import 'package:mediahub_news/data/topics.dart';
import 'package:mediahub_news/data/wp_api.dart';
import 'package:mediahub_news/sources.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  final fixture = File('test/fixtures/posts_page.json').readAsStringSync();
  final sources = [
    Source(id: 'a', name: 'A', baseUrl: Uri.parse('https://a.test')),
    Source(id: 'b', name: 'B', baseUrl: Uri.parse('https://b.test')),
    Source(
      id: 'c',
      name: 'C',
      baseUrl: Uri.parse('https://c.test/news'),
      hasBridge: false,
    ),
  ];
  final requests = <Uri>[];

  /// a.test answers with the fixture (3 posts), b.test fails, c.test returns
  /// one post whose link duplicates a post from a.test.
  http.Client client() => MockClient((request) async {
        requests.add(request.url);
        switch (request.url.host) {
          case 'a.test':
            return http.Response(fixture, 200, headers: _json);
          case 'b.test':
            return http.Response('boom', 500);
          default:
            final posts = (jsonDecode(fixture) as List).sublist(0, 1);
            return http.Response(jsonEncode(posts), 200, headers: _json);
        }
      });

  setUp(requests.clear);
  spreadTests();
  rankingTests();

  test('refresh merges sites newest first, dedupes links, keeps errors', () async {
    final repo = FeedRepository(
      WpApi(client()),
      sources,
      const FeedQuery.forYou([]),
      firstPageSize: 10,
    );
    await repo.refresh();

    expect(repo.items.map((a) => a.id), [101, 102, 103]);
    expect(repo.items.first.source.id, 'a');
    expect(repo.errors.keys, ['b']);
    expect(repo.errors['b'], contains('HTTP 500'));
    expect(repo.hasMore, isTrue, reason: 'b failed, so it is not exhausted');
  });

  test('builds the documented URLs, with _embed only for bridgeless sites',
      () async {
    final repo = FeedRepository(
      WpApi(client()),
      sources,
      const FeedQuery.forYou([]),
      firstPageSize: 10,
    );
    await repo.refresh();

    final a = requests.singleWhere((u) => u.host == 'a.test');
    expect(a.path, '/wp-json/wp/v2/posts');
    expect(a.queryParameters['per_page'], '10');
    expect(a.queryParameters['offset'], '0');
    expect(
      a.queryParameters['_fields'],
      'id,date_gmt,link,title,excerpt,categories,tags,mediahub',
    );
    expect(a.queryParameters.containsKey('_embed'), isFalse);

    final c = requests.singleWhere((u) => u.host == 'c.test');
    expect(c.path, '/news/wp-json/wp/v2/posts');
    expect(c.queryParameters['_embed'], 'wp:featuredmedia');
    expect(c.queryParameters['_fields'], endsWith(',_embedded'));
  });

  test('loadMore continues from the offset of what each site returned',
      () async {
    final repo = FeedRepository(
      WpApi(client()),
      sources,
      const FeedQuery.forYou([]),
      firstPageSize: 3,
      pageSize: 20,
    );
    await repo.refresh();
    expect(repo.hasMore, isTrue);
    requests.clear();

    final added = await repo.loadMore();

    final a = requests.singleWhere((u) => u.host == 'a.test');
    expect(a.queryParameters['offset'], '3');
    expect(a.queryParameters['per_page'], '20');
    expect(requests.any((u) => u.host == 'c.test'), isFalse,
        reason: 'c returned fewer than asked and is exhausted');
    expect(added, isEmpty, reason: 'every link was already seen');
  });

  test('For You keeps the loaded feed and serves it when every site fails',
      () async {
    SharedPreferences.setMockInitialValues({});
    final cache = FeedCache(await SharedPreferences.getInstance(), sources);
    final online = FeedRepository(
      WpApi(client()),
      sources,
      const FeedQuery.forYou([]),
      cache: cache,
    );
    await online.refresh();
    expect(online.fromCache, isFalse);
    expect(cache.load().map((a) => a.id), [101, 102, 103]);

    final down = MockClient((_) async => http.Response('down', 503));
    final offline = FeedRepository(
      WpApi(down),
      sources,
      const FeedQuery.forYou([]),
      cache: cache,
    );
    await offline.refresh();
    expect(offline.fromCache, isTrue);
    expect(offline.items.map((a) => a.id), [101, 102, 103]);
    expect(offline.items.first.source.name, 'A');
    expect(offline.errors.keys, containsAll(['a', 'b', 'c']));
    expect(offline.hasMore, isFalse,
        reason: 'the end page offers a refresh instead of paging');
  });
}

void spreadTests() {
  Article at(String site, int minute) => Article(
        id: minute,
        source: Source(id: site, name: site, baseUrl: Uri.parse('https://$site')),
        date: DateTime.utc(2026, 11, 18, 12, minute),
        link: Uri.parse('https://$site/$minute'),
        title: '$site $minute',
        excerpt: '',
      );

  test('spreadSources allows at most two consecutive items per site', () {
    final ordered = [
      at('a', 9), at('a', 8), at('a', 7), at('a', 6), at('b', 5), at('c', 4),
    ];
    final spread = FeedRepository.spreadSources(ordered);
    expect(spread.map((x) => '${x.source.id}${x.id}'),
        ['a9', 'a8', 'b5', 'a7', 'a6', 'c4']);
  });

  test('spreadSources leaves a single-site list unchanged', () {
    final ordered = [at('a', 3), at('a', 2), at('a', 1)];
    expect(FeedRepository.spreadSources(ordered).map((x) => x.id), [3, 2, 1]);
  });
}

void rankingTests() {
  final a = Source(id: 'a', name: 'A', baseUrl: Uri.parse('https://a.test'));
  final b = Source(id: 'b', name: 'B', baseUrl: Uri.parse('https://b.test'));
  const politics = MergedTopic(
    kind: TopicKind.category,
    name: 'Πολιτική',
    termIds: {'a': 7},
  );
  String post(int id, String time, {String? category}) => jsonEncode({
        'id': id,
        'date_gmt': time,
        'link': 'https://a.test/$id',
        'title': {'rendered': 'T$id'},
        'excerpt': {'rendered': ''},
        'categories': <int>[],
        'tags': <int>[],
        'mediahub': {
          'image': null,
          'author_name': '',
          'categories': category == null
              ? <Object>[]
              : [
                  {'id': 7, 'name': category, 'slug': 'p'},
                ],
          'tags': <Object>[],
        },
      });
  // Newest first by date: 1 (unrelated), 2 (followed), 3 (unrelated).
  final page = '[${post(1, '2026-11-18T12:00:00')},'
      '${post(2, '2026-11-18T11:00:00', category: 'Πολιτική')},'
      '${post(3, '2026-11-18T10:00:00', category: 'Αθλητικά')}]';
  final requests = <Uri>[];
  http.Client client() => MockClient((request) async {
        requests.add(request.url);
        return http.Response(
            request.url.host == 'a.test' ? page : '[]', 200,
            headers: _json);
      });
  DateTime clock() => DateTime.utc(2026, 11, 18, 12, 30);

  setUp(requests.clear);

  test('score ranks a followed hour-old post above a fresh unrelated one', () {
    Article at(int minutesAgo, {List<Topic> categories = const []}) => Article(
          id: minutesAgo,
          source: a,
          date: clock().subtract(Duration(minutes: minutesAgo)),
          link: Uri.parse('https://a.test/$minutesAgo'),
          title: '',
          excerpt: '',
          categories: categories,
        );
    final followed = {politics.key};
    const tagged = Topic(id: 7, name: 'Πολιτική', slug: 'p');
    expect(FeedRepository.relevance(at(0, categories: [tagged]), followed), 2);
    expect(FeedRepository.relevance(at(0), followed), 1);
    expect(
      FeedRepository.score(at(60, categories: [tagged]), followed, clock()),
      greaterThan(FeedRepository.score(at(5), followed, clock())),
    );
  });

  test('For You adds a followed-topic stream and keeps the newest story first',
      () async {
    final repo = FeedRepository(
      WpApi(client()),
      [a, b],
      const FeedQuery.forYou([politics]),
      clock: clock,
    );
    await repo.refresh();
    expect(repo.items.map((x) => x.id), [1, 2, 3]);
    final toA = requests.where((u) => u.host == 'a.test').toList();
    expect(toA.length, 2, reason: 'latest plus followed categories');
    expect(toA.any((u) => u.queryParameters['categories'] == '7'), isTrue);
    expect(requests.where((u) => u.host == 'b.test').length, 1,
        reason: 'b has no followed term, so only its latest stream');
  });

  test('a search asks every site with search= and merges newest first',
      () async {
    final repo = FeedRepository(
      WpApi(client()),
      [a, b],
      const FeedQuery.search('bitcoin'),
    );
    await repo.refresh();
    expect(requests.map((u) => u.host).toSet(), {'a.test', 'b.test'});
    expect(requests.every((u) => u.queryParameters['search'] == 'bitcoin'),
        isTrue);
    expect(requests.every((u) => !u.queryParameters.containsKey('categories')),
        isTrue);
    expect(repo.items.map((x) => x.id), [1, 2, 3]);
  });

  test('a topic feed asks only the sites that have the term, newest first',
      () async {
    final repo = FeedRepository(
      WpApi(client()),
      [a, b],
      const FeedQuery.topic(politics),
    );
    await repo.refresh();
    expect(requests.map((u) => u.host).toSet(), {'a.test'});
    expect(requests.single.queryParameters['categories'], '7');
    expect(repo.items.map((x) => x.id), [1, 2, 3]);
  });
}

const _json = {'content-type': 'application/json; charset=utf-8'};
