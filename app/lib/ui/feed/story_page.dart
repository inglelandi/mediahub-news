import 'package:material_ui/material_ui.dart';

import '../../data/models.dart';
import 'article_card.dart';
import 'page_packer.dart';

/// Draws the articles of one flip page in its template.
class StoryPage extends StatelessWidget {
  const StoryPage({super.key, required this.layout, required this.onOpen});

  final FeedPageLayout layout;
  final ValueChanged<Article> onOpen;

  @override
  Widget build(BuildContext context) {
    final items = layout.items;
    final text = Theme.of(context).textTheme;
    // Side-by-side cards are half as wide, so their titles are smaller.
    final narrow = text.headlineSmall?.copyWith(fontSize: 17);

    Widget post(int i) =>
        PostCard(article: items[i], onTap: () => onOpen(items[i]));
    Widget half(int i) => PostCard(
          article: items[i],
          onTap: () => onOpen(items[i]),
          titleStyle: narrow,
          excerptLines: 0,
        );
    Widget row(int i) =>
        RowCard(article: items[i], onTap: () => onOpen(items[i]));
    Widget overlay(int i, {TextStyle? titleStyle}) => OverlayCard(
          article: items[i],
          onTap: () => onOpen(items[i]),
          titleStyle: titleStyle,
        );
    Widget headline(int i) => InkWell(
          onTap: () => onOpen(items[i]),
          child: Align(
            alignment: Alignment.centerLeft,
            child: StoryText(
              article: items[i],
              titleStyle: i == 0 ? text.headlineLarge : text.headlineSmall,
              titleLines: i == 0 ? 4 : 2,
              excerptLines: i == 0 ? 2 : 0,
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 6),
            ),
          ),
        );

    return switch (layout.kind) {
      PageKind.cover =>
        CoverCard(article: items.first, onTap: () => onOpen(items.first)),
      PageKind.twoUp =>
        _Split([for (var i = 0; i < items.length; i++) post(i)]),
      PageKind.list => _Split([for (var i = 0; i < items.length; i++) row(i)]),
      PageKind.leadAndPair => _Split(
          [post(0), _Split([half(1), half(2)], axis: Axis.horizontal)],
        ),
      PageKind.overlays => _Split([overlay(0), overlay(1), overlay(2)]),
      PageKind.leadAndList =>
        _Split([post(0), row(1), row(2), row(3)], flex: const [3, 1, 1, 1]),
      PageKind.spotlight => PostCard(
          article: items.first,
          onTap: () => onOpen(items.first),
          titleStyle: text.headlineLarge,
          excerptLines: 10,
        ),
      PageKind.grid => _Split([
          _Split([half(0), half(1)], axis: Axis.horizontal),
          _Split([half(2), half(3)], axis: Axis.horizontal),
        ]),
      PageKind.headlines => _Split(
          [for (var i = 0; i < items.length; i++) headline(i)],
          flex: const [2, 1, 1, 1, 1, 1],
        ),
      PageKind.mosaic => _Split([
          overlay(0, titleStyle: text.headlineSmall),
          _Split([half(1), half(2)]),
        ], axis: Axis.horizontal),
      PageKind.zigzag => _Split([
          for (var i = 0; i < items.length; i++)
            SplitCard(
              article: items[i],
              onTap: () => onOpen(items[i]),
              imageFirst: i.isEven,
              titleStyle: narrow,
            ),
        ]),
      PageKind.listAndOverlay =>
        _Split([row(0), row(1), row(2), overlay(3)], flex: const [1, 1, 1, 3]),
      PageKind.pairAndOverlay => _Split(
          [_Split([half(0), half(1)], axis: Axis.horizontal), overlay(2)],
        ),
      PageKind.topics => const SizedBox.shrink(),
    };
  }
}

/// Children sharing the space by [flex] (equally by default), with a hairline
/// between them.
class _Split extends StatelessWidget {
  const _Split(this.children, {this.axis = Axis.vertical, this.flex});

  final List<Widget> children;
  final Axis axis;
  final List<int>? flex;

  @override
  Widget build(BuildContext context) {
    return Flex(
      direction: axis,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        for (var i = 0; i < children.length; i++) ...[
          if (i > 0)
            axis == Axis.vertical
                ? const Divider(height: 1)
                : const VerticalDivider(width: 1),
          Expanded(flex: flex?[i] ?? 1, child: children[i]),
        ],
      ],
    );
  }
}
