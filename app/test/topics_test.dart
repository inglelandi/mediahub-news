import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:mediahub_news/data/models.dart';
import 'package:mediahub_news/data/topics.dart';
import 'package:mediahub_news/data/wp_api.dart';
import 'package:mediahub_news/sources.dart';

void main() {
  Topic t(int id, String name, int count) =>
      Topic(id: id, name: name, slug: '$id', count: count);

  test('merges the same name across sites case-insensitively and sums counts',
      () {
    final merged = mergeTopics({
      'a': {
        TopicKind.category: [t(3, 'Πολιτική', 100), t(4, 'Οικονομία', 40)],
        TopicKind.tag: [],
      },
      'b': {
        TopicKind.category: [t(5, 'πολιτική', 50)],
        TopicKind.tag: [t(12, 'Ελλάδα', 10)],
      },
    });
    final politics = merged.firstWhere((m) => m.key == 'category:πολιτική');
    expect(politics.termIds, {'a': [3], 'b': [5]});
    expect(politics.count, 150);
    expect(politics.siteCount, 2);
    expect(merged.map((m) => m.key).toList(),
        ['category:πολιτική', 'category:οικονομία', 'tag:ελλάδα'],
        reason: 'categories first, then more sites, then count');
  });

  test('drops layout-helper categories and empty names', () {
    final merged = mergeTopics({
      'a': {
        TopicKind.category: [
          t(1, 'SLIDER', 999),
          t(2, 'Featured 1', 500),
          t(3, 'homepage slider', 400),
          t(4, 'Νέα', 300),
          t(5, 'NEWS', 300),
          t(6, 'Επιλογή συντακτών', 200),
          t(7, '', 50),
          t(8, 'Ελλάδα', 10),
        ],
        TopicKind.tag: [t(9, 'Newsroom', 5)],
      },
    });
    expect(merged.map((m) => m.name), ['Ελλάδα', 'Newsroom']);
  });

  test('a tag with the same name as a category is dropped', () {
    final merged = mergeTopics({
      'a': {
        TopicKind.category: [t(1, 'Ελλάδα', 100)],
        TopicKind.tag: [t(2, 'ελλάδα', 500), t(3, 'Startups', 5)],
      },
    });
    expect(merged.map((m) => m.key), ['category:ελλάδα', 'tag:startups']);
  });

  test('label prefixes tags with # and json round-trips', () {
    const topic = MergedTopic(
      kind: TopicKind.tag,
      name: 'Startups',
      termIds: {'a': [1], 'c': [9]},
      count: 12,
    );
    expect(topic.label, '#Startups');
    final back = MergedTopic.fromJson(
      jsonDecode(jsonEncode(topic.toJson())) as Map<String, dynamic>,
    );
    expect(back.key, topic.key);
    expect(back.termIds, topic.termIds);
    expect(back.count, 12);
  });

  test('TopicRepository loads, merges and resolves', () async {
    final sources = [
      Source(id: 'a', name: 'A', baseUrl: Uri.parse('https://a.test')),
      Source(id: 'b', name: 'B', baseUrl: Uri.parse('https://b.test')),
    ];
    final client = MockClient((request) async {
      final path = request.url.path;
      final host = request.url.host;
      List<Map<String, Object>> body = const [];
      if (path.endsWith('/categories')) {
        body = host == 'a.test'
            ? [
                {'id': 3, 'name': 'Πολιτική', 'slug': 'politiki', 'count': 100},
                {'id': 9, 'name': 'SLIDER', 'slug': 'slider', 'count': 999},
              ]
            : [
                {'id': 5, 'name': 'πολιτική', 'slug': 'p', 'count': 50},
              ];
      } else if (path.endsWith('/tags') && host == 'b.test') {
        body = [
          {'id': 12, 'name': 'Ελλάδα', 'slug': 'ellada', 'count': 10},
        ];
      }
      expect(request.url.queryParameters['orderby'], 'count');
      return http.Response(jsonEncode(body), 200,
          headers: {'content-type': 'application/json'});
    });
    final repo = TopicRepository(WpApi(client), sources);
    final popular = await repo.popular();
    expect(popular.map((m) => m.key), ['category:πολιτική', 'tag:ελλάδα']);

    final known = repo.resolve(
      TopicKind.category,
      const Topic(id: 5, name: 'Πολιτική', slug: 'p'),
      sources[1],
    );
    expect(known.termIds, {'a': [3], 'b': [5]});

    final single = repo.resolve(
      TopicKind.tag,
      const Topic(id: 77, name: 'Rare', slug: 'rare'),
      sources[0],
    );
    expect(single.termIds, {'a': [77]});
  });

  test('latestImage takes the newest post with an image, once per topic',
      () async {
    final sources = [
      Source(id: 'a', name: 'A', baseUrl: Uri.parse('https://a.test')),
      Source(id: 'b', name: 'B', baseUrl: Uri.parse('https://b.test')),
    ];
    final requests = <Uri>[];
    final client = MockClient((request) async {
      requests.add(request.url);
      // a.test fails, b.test has one tagged post with an image.
      if (request.url.host == 'a.test') return http.Response('down', 500);
      return http.Response(
        jsonEncode([
          {
            'id': 1,
            'title': {'rendered': 'x'},
            'mediahub': {
              'image': {'url': 'https://b.test/x.jpg', 'width': 1, 'height': 1},
            },
          },
        ]),
        200,
        headers: {'content-type': 'application/json'},
      );
    });
    final repo = TopicRepository(WpApi(client), sources);
    const topic = MergedTopic(
      kind: TopicKind.tag,
      name: 'Ελλάδα',
      termIds: {'a': [7], 'b': [12]},
    );

    expect(await repo.latestImage(topic), Uri.parse('https://b.test/x.jpg'));
    expect(requests.map((u) => u.host), ['a.test', 'b.test']);
    final b = requests.last.queryParameters;
    expect(b['tags'], '12');
    expect(b['per_page'], '1');
    expect(b.containsKey('categories'), isFalse);

    await repo.latestImage(topic);
    expect(requests.length, 2, reason: 'memoised per topic');

    const none = MergedTopic(
      kind: TopicKind.category,
      name: 'Down',
      termIds: {'a': [1]},
    );
    expect(await repo.latestImage(none), isNull);
  });
}
