import '../../data/models.dart';
import '../../data/topics.dart';

enum PageKind { cover, twoUp, threeUp, topics }

/// One flip page: a cover (one item), two cards, three cards, or topics the
/// reader could follow.
class FeedPageLayout {
  const FeedPageLayout(this.kind, this.items, {this.topics = const []});

  final PageKind kind;
  final List<Article> items;
  final List<MergedTopic> topics;
}

/// Inserts a topics page after every [every] story pages, each showing the
/// next [perPage] of [suggestions], until they run out.
List<FeedPageLayout> withTopicPages(
  List<FeedPageLayout> pages,
  List<MergedTopic> suggestions, {
  int every = 8,
  int perPage = 6,
}) {
  if (suggestions.isEmpty) return pages;
  final out = <FeedPageLayout>[];
  var offset = 0;
  for (var i = 0; i < pages.length; i++) {
    out.add(pages[i]);
    if ((i + 1) % every != 0 || offset >= suggestions.length) continue;
    final end = (offset + perPage).clamp(0, suggestions.length);
    out.add(FeedPageLayout(
      PageKind.topics,
      const [],
      topics: suggestions.sublist(offset, end),
    ));
    offset = end;
  }
  return out;
}

/// Packs articles into flip pages in order. The first page is a cover built
/// from the first article with an image (Flipboard's `allowedAsFirstPage`
/// rule); runs with images become two-up pages, text-only runs three-up, and
/// no kind repeats more than twice in a row (`maxFrequency`). A leftover of
/// one article becomes a single full-bleed page.
List<FeedPageLayout> packPages(
  List<Article> articles, {
  bool startWithCover = true,
}) {
  if (articles.isEmpty) return const [];
  final queue = List<Article>.of(articles);
  final pages = <FeedPageLayout>[];
  if (startWithCover) {
    final coverIndex = queue.take(3).toList().indexWhere((a) => a.hasImage);
    final cover = queue.removeAt(coverIndex < 0 ? 0 : coverIndex);
    pages.add(FeedPageLayout(PageKind.cover, [cover]));
  }
  PageKind? last;
  var run = 0;
  while (queue.isNotEmpty) {
    var kind = queue.first.hasImage ? PageKind.twoUp : PageKind.threeUp;
    if (kind == last && run >= 2) {
      kind = kind == PageKind.twoUp ? PageKind.threeUp : PageKind.twoUp;
    }
    var size = kind == PageKind.twoUp ? 2 : 3;
    if (queue.length < size) {
      size = queue.length;
      kind = size == 1 ? PageKind.cover : PageKind.twoUp;
    }
    pages.add(FeedPageLayout(kind, List.unmodifiable(queue.sublist(0, size))));
    queue.removeRange(0, size);
    run = kind == last ? run + 1 : 1;
    last = kind;
  }
  return pages;
}
