import '../../data/models.dart';
import '../../data/topics.dart';

/// The page templates. `size` is how many articles a page holds; `pictures`
/// are the slots, by position, that only work with an image.
enum PageKind {
  /// One full-bleed story; opens the feed.
  cover(1, {0}),

  /// Two stories, each a picture above its title and excerpt.
  twoUp(2, {0, 1}),

  /// Five rows with a thumbnail; also takes any mix of articles.
  list(5, {}),

  /// A wide story above two side by side.
  leadAndPair(3, {0, 1, 2}),

  /// Three pictures filling the page, titles on them.
  overlays(3, {0, 1, 2}),

  /// A large story above three rows.
  leadAndList(4, {0}),

  /// One story with a large title and a long excerpt.
  spotlight(1, {0}),

  /// Two by two.
  grid(4, {0, 1, 2, 3}),

  /// Titles only, the first one large with its excerpt.
  headlines(6, {}),

  /// One full-height picture beside two smaller stories.
  mosaic(3, {0, 1, 2}),

  /// Three rows with a half-width picture that changes side.
  zigzag(3, {0, 1, 2}),

  /// Two side by side above a wide picture with its title on it.
  pairAndOverlay(3, {0, 1, 2}),

  /// Three rows above a large picture with its title on it.
  listAndOverlay(4, {3}),

  /// Topics the reader could follow.
  topics(0, {});

  const PageKind(this.size, this.pictures);

  final int size;
  final Set<int> pictures;

  bool fits(List<Article> queue) =>
      queue.length >= size && pictures.every((i) => queue[i].hasImage);
}

/// The order story pages take turns in; dense and visual pages alternate.
const pageRotation = [
  PageKind.twoUp,
  PageKind.list,
  PageKind.leadAndPair,
  PageKind.overlays,
  PageKind.leadAndList,
  PageKind.spotlight,
  PageKind.grid,
  PageKind.headlines,
  PageKind.mosaic,
  PageKind.zigzag,
  PageKind.listAndOverlay,
  PageKind.pairAndOverlay,
];

/// One flip page: a template with its articles, or topics the reader could
/// follow.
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
/// rule); the rest take the next template of [pageRotation] whose picture
/// slots the next articles can fill. [after] is the kind of the page an
/// appended batch follows, so the rotation carries on from there.
List<FeedPageLayout> packPages(
  List<Article> articles, {
  bool startWithCover = true,
  PageKind? after,
}) {
  if (articles.isEmpty) return const [];
  var queue = List<Article>.of(articles);
  final pages = <FeedPageLayout>[];
  if (startWithCover) {
    final coverIndex = queue.take(3).toList().indexWhere((a) => a.hasImage);
    final cover = queue.removeAt(coverIndex < 0 ? 0 : coverIndex);
    pages.add(FeedPageLayout(PageKind.cover, [cover]));
  }
  // A kind outside the rotation (none, or the cover) starts it from the top.
  var turn = after == null ? 0 : pageRotation.indexOf(after) + 1;
  while (queue.isNotEmpty) {
    var kind = [
      for (var i = 0; i < pageRotation.length; i++)
        pageRotation[(turn + i) % pageRotation.length],
    ].where((k) => k.fits(queue)).firstOrNull;
    // Only a short tail without images fits nothing.
    kind ??= queue.length <= 2 ? PageKind.twoUp : PageKind.list;
    pages.add(FeedPageLayout(kind, List.unmodifiable(queue.take(kind.size))));
    queue = queue.skip(kind.size).toList();
    turn = pageRotation.indexOf(kind) + 1;
  }
  return pages;
}
