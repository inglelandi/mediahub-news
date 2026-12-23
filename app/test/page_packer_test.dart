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

  test('every article lands on one page, in a slot that suits it', () {
    final input = [for (var i = 1; i <= 90; i++) article(i, image: i % 4 != 0)];
    final pages = packPages(input);
    for (final page in pages) {
      expect(page.items.length, page.kind.size);
      for (final slot in page.kind.pictures) {
        expect(page.items[slot].hasImage, isTrue, reason: '${page.kind}');
      }
    }
    expect(pages.expand(ids).toList(), [for (final a in input) a.id]);
  });

  test('all twelve templates take turns before one comes back', () {
    final pages = packPages([for (var i = 1; i <= 100; i++) article(i)]);
    final kinds = pages.map((p) => p.kind).toList();
    expect(pageRotation.toSet(), hasLength(12));
    expect(kinds.sublist(1, 13), pageRotation);
    expect(kinds.sublist(13, 25), pageRotation);
  });

  test('the list page holds five articles', () {
    final pages = packPages([for (var i = 1; i <= 20; i++) article(i)]);
    expect(pages[2].kind, PageKind.list);
    expect(ids(pages[2]), [4, 5, 6, 7, 8]);
  });

  test('text-only articles alternate between list and headlines', () {
    final pages = packPages([
      article(1),
      for (var i = 2; i <= 23; i++) article(i, image: false),
    ]);
    expect(pages.skip(1).map((p) => p.kind), [
      PageKind.list,
      PageKind.headlines,
      PageKind.list,
      PageKind.headlines,
    ]);
  });

  test('a short tail keeps every article, with or without images', () {
    for (final image in [true, false]) {
      for (var n = 1; n <= 12; n++) {
        final input = [for (var i = 1; i <= n; i++) article(i, image: image)];
        expect(packPages(input).expand(ids).toList(),
            [for (final a in input) a.id]);
      }
    }
  });

  test('an appended batch has no cover and carries the rotation on', () {
    final batch = [for (var i = 1; i <= 10; i++) article(i)];
    expect(packPages(batch, startWithCover: false).first.kind, PageKind.twoUp);
    expect(
      packPages(batch, startWithCover: false, after: PageKind.leadAndPair)
          .first
          .kind,
      PageKind.overlays,
    );
    expect(
      packPages(batch, startWithCover: false, after: pageRotation.last)
          .first
          .kind,
      pageRotation.first,
    );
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
