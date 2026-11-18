import '../../data/models.dart';

enum PageKind { cover, twoUp, threeUp }

/// One flip page: a cover (one item), two cards or three cards.
class FeedPageLayout {
  const FeedPageLayout(this.kind, this.items);

  final PageKind kind;
  final List<Article> items;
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
