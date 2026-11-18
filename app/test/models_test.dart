import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:mediahub_news/data/models.dart';
import 'package:mediahub_news/sources.dart';

void main() {
  final source = Source(
    id: 'a',
    name: 'Site A',
    baseUrl: Uri.parse('https://a.test'),
  );
  final fixture = jsonDecode(
    File('test/fixtures/posts_page.json').readAsStringSync(),
  ) as List;
  final articles = [
    for (final item in fixture)
      Article.fromJson(item as Map<String, dynamic>, source),
  ];

  test('decodes title entities and strips excerpt HTML', () {
    final a = articles[0];
    expect(a.title, 'Mediahub’s first story & more');
    expect(a.excerpt, 'First excerpt with tags…');
  });

  test('reads the bridge field: image, author, topic names', () {
    final a = articles[0];
    expect(a.imageUrl.toString(), contains('first-768x432.jpg'));
    expect(a.imageWidth, 768);
    expect(a.imageHeight, 432);
    expect(a.imageAspect, closeTo(16 / 9, 0.01));
    expect(a.authorName, 'Jane Doe');
    expect(a.categories.single.name, 'Politics');
    expect(a.tags.single.name, 'Elections & Votes');
    expect(a.categoryIds, [3]);
  });

  test('parses date_gmt as UTC', () {
    expect(articles[0].date, DateTime.utc(2026, 11, 18, 9, 30));
  });

  test('no featured image gives null image and null author', () {
    final a = articles[1];
    expect(a.hasImage, isFalse);
    expect(a.authorName, isNull);
    expect(a.imageAspect, 16 / 9);
  });

  test('falls back to embedded featured media without the bridge', () {
    final a = articles[2];
    expect(a.imageUrl.toString(), contains('third-768x512.jpg'));
    expect(a.imageHeight, 512);
    expect(a.categories, isEmpty);
    expect(a.categoryIds, [5]);
  });

  test('stripHtml handles numeric and hex entities', () {
    expect(stripHtml('A &#38; B &#x26; C &unknown; D'), 'A & B & C &unknown; D');
    expect(stripHtml('<p>  spaced   out </p>'), 'spaced out');
  });

  test('key combines source and id', () {
    expect(articles[0].key, 'a:101');
  });

  test('toJson round-trips through fromJson, carrying the site id', () {
    final withBody = Article.fromJson(
      {
        ...fixture[0] as Map<String, dynamic>,
        'content': {'rendered': '<p>Body</p>'},
      },
      source,
    );
    final back = decodeArticles(
      jsonDecode(jsonEncode(encodeArticles([withBody, articles[1]]))),
      [source],
    );
    expect(back.length, 2);
    final a = back[0];
    expect(a.key, withBody.key);
    expect(a.title, withBody.title);
    expect(a.excerpt, withBody.excerpt);
    expect(a.date, withBody.date);
    expect(a.link, withBody.link);
    expect(a.imageUrl, withBody.imageUrl);
    expect(a.imageHeight, 432);
    expect(a.authorName, 'Jane Doe');
    expect(a.categories.single.name, 'Politics');
    expect(a.tags.single.name, 'Elections & Votes');
    expect(a.categoryIds, [3]);
    expect(a.bodyHtml, '<p>Body</p>');
    expect(back[1].hasImage, isFalse);
    expect(back[1].authorName, isNull);
    expect(back[1].bodyHtml, isNull);
    expect(decodeArticles(encodeArticles(articles), const []), isEmpty,
        reason: 'articles from a site the app no longer lists are dropped');
  });
}
