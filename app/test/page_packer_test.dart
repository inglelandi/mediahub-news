import 'package:flutter_test/flutter_test.dart';
import 'package:mediahub_news/data/models.dart';
import 'package:mediahub_news/data/topics.dart';
import 'package:mediahub_news/sources.dart';
import 'package:mediahub_news/ui/feed/page_packer.dart';

void main() {
  final source = Source(id: 's', name: 'S', baseUrl: Uri.parse('https://s.test'));

  Article article(int id, {bool image = true}) => Article(
        id: id,
        source: source,
        date: DateTime.utc(2026, 11, 18, 0, id),
        link: Uri.parse('https://s.test/$id'),
        title: 'Title $id',
        excerpt: '',
        imageUrl: image ? Uri.parse('https://s.test/$id.jpg') : null,
      );

  List<int> ids(FeedPageLayout page) => [for (final a in page.items) a.id];

  test('empty input gives no pages', () {
    expect(packPages(const []), isEmpty);
  });

  test('first page is a cover using the first article with an image', () {
    final pages = packPages([
      article(1, image: false),
      article(2),
      article(3),
      article(4),
    ]);
    expect(pages.first.kind, PageKind.cover);
    expect(ids(pages.first), [2]);
    expect(pages.expand(ids).toList(), [2, 1, 3, 4],
        reason: 'the cover moves first, the rest keep their order');
  });

  test('pages hold one to three items and keep every article once', () {
    final input = [for (var i = 1; i <= 23; i++) article(i, image: i % 4 != 0)];
    final pages = packPages(input);
    for (final page in pages) {
      expect(page.items.length, inInclusiveRange(1, 3));
      expect(page.items.length, page.kind == PageKind.cover ? 1 : isNonZero);
    }
    expect(pages.expand(ids).toSet(), input.map((a) => a.id).toSet());
    expect(pages.expand(ids).length, input.length);
  });

  test('no kind repeats more than twice in a row before the last page', () {
    final pages = packPages([for (var i = 1; i <= 30; i++) article(i)]);
    final kinds = pages.map((p) => p.kind).toList()..removeLast();
    for (var i = 2; i < kinds.length; i++) {
      expect(kinds[i] == kinds[i - 1] && kinds[i] == kinds[i - 2], isFalse,
          reason: 'three ${kinds[i]} pages in a row at $i');
    }
  });

  test('text-only articles pack three to a page', () {
    final pages = packPages([
      article(1),
      for (var i = 2; i <= 7; i++) article(i, image: false),
    ]);
    expect(pages[1].kind, PageKind.threeUp);
    expect(ids(pages[1]), [2, 3, 4]);
  });

  test('a leftover of one becomes a single full-bleed page', () {
    final pages = packPages([article(1), article(2), article(3), article(4)]);
    expect(pages.map((p) => p.kind), [PageKind.cover, PageKind.twoUp, PageKind.cover]);
    expect(ids(pages.last), [4]);
  });

  test('startWithCover false packs appended batches without a cover', () {
    final pages = packPages([article(1), article(2)], startWithCover: false);
    expect(pages.single.kind, PageKind.twoUp);
    expect(ids(pages.single), [1, 2]);
  });

  test('withTopicPages inserts a topics page after every N story pages', () {
    final stories = [
      for (var i = 1; i <= 5; i++) FeedPageLayout(PageKind.cover, [article(i)]),
    ];
    final topics = [
      for (var i = 0; i < 5; i++)
        MergedTopic(kind: TopicKind.category, name: 'T$i', termIds: {'s': [i]}),
    ];

    expect(withTopicPages(stories, const []), same(stories));

    final pages = withTopicPages(stories, topics, every: 2, perPage: 3);
    expect(pages.map((p) => p.kind), [
      PageKind.cover,
      PageKind.cover,
      PageKind.topics,
      PageKind.cover,
      PageKind.cover,
      PageKind.topics,
      PageKind.cover,
    ]);
    expect(pages[2].topics.map((t) => t.name), ['T0', 'T1', 'T2']);
    expect(pages[5].topics.map((t) => t.name), ['T3', 'T4'],
        reason: 'the rest, then no more topic pages');
    expect(withTopicPages(stories, topics.take(3).toList(), every: 2)
        .where((p) => p.kind == PageKind.topics).length, 1);
  });
}
