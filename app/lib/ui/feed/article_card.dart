import 'dart:math' as math;

import 'package:cached_network_image/cached_network_image.dart';
import 'package:material_ui/material_ui.dart';

import '../../data/models.dart';
import '../source_mark.dart';
import '../theme.dart';

/// "2 ώ.", "5 ημ." or "18 Νοε", as Flipboard shows next to the publisher.
String timeAgo(DateTime date, {DateTime? now}) {
  final diff = (now ?? DateTime.now()).toUtc().difference(date.toUtc());
  if (diff.inMinutes < 1) return 'τώρα';
  if (diff.inMinutes < 60) return '${diff.inMinutes} λ.';
  if (diff.inHours < 24) return '${diff.inHours} ώ.';
  if (diff.inDays < 7) return '${diff.inDays} ημ.';
  const months = [
    'Ιαν', 'Φεβ', 'Μαρ', 'Απρ', 'Μαΐ', 'Ιουν',
    'Ιουλ', 'Αυγ', 'Σεπ', 'Οκτ', 'Νοε', 'Δεκ',
  ];
  final local = date.toLocal();
  return '${local.day} ${months[local.month - 1]}';
}

/// Full-bleed first page: image, scrim, title up to 3 lines, publisher.
class CoverCard extends StatelessWidget {
  const CoverCard({super.key, required this.article, required this.onTap});

  final Article article;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    return GestureDetector(
      onTap: onTap,
      child: Stack(
        fit: StackFit.expand,
        children: [
          if (article.hasImage)
            ArticleImage(article: article)
          else
            const ColoredBox(color: MhColors.darkSurface),
          const DecoratedBox(
            decoration: BoxDecoration(
              gradient: LinearGradient(
                begin: Alignment.center,
                end: Alignment.bottomCenter,
                colors: [Colors.transparent, Color(0xDD000000)],
              ),
            ),
          ),
          Align(
            alignment: Alignment.bottomLeft,
            child: Padding(
              padding: const EdgeInsets.fromLTRB(20, 0, 20, 28),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    article.title,
                    style: text.displayMedium,
                    maxLines: 3,
                    overflow: TextOverflow.ellipsis,
                  ),
                  const SizedBox(height: 10),
                  if (article.excerpt.isNotEmpty) ...[
                    Text(
                      article.excerpt,
                      style: text.bodyMedium?.copyWith(color: Colors.white70),
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                    ),
                    const SizedBox(height: 10),
                  ],
                  PublisherLine(article: article, onDark: true),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}

/// Title, publisher and excerpt, cut to the height the card gives them: the
/// title keeps up to [titleLines] lines, the excerpt takes what is left.
class StoryText extends StatelessWidget {
  const StoryText({
    super.key,
    required this.article,
    this.titleStyle,
    this.titleLines = 4,
    this.excerptLines = 0,
    this.onDark = false,
    this.padding = const EdgeInsets.fromLTRB(16, 12, 16, 12),
  });

  final Article article;

  /// Defaults to the 22 sp post title.
  final TextStyle? titleStyle;
  final int titleLines;
  final int excerptLines;
  final bool onDark;
  final EdgeInsets padding;

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    final scaler = MediaQuery.textScalerOf(context);
    final title = (titleStyle ?? text.headlineMedium!)
        .copyWith(color: onDark ? Colors.white : null);
    double lineHeight(TextStyle style) =>
        scaler.scale(style.fontSize!) * (style.height ?? 1.3);
    return Padding(
      padding: padding,
      child: LayoutBuilder(
        builder: (context, box) {
          final publisher = math.max(20.0, lineHeight(text.titleSmall!));
          var room = box.maxHeight;
          final showPublisher = room >= lineHeight(title) + 6 + publisher;
          if (showPublisher) room -= 6 + publisher;
          final lines =
              (room / lineHeight(title)).floor().clamp(1, titleLines);
          final painter = TextPainter(
            text: TextSpan(
              text: article.title,
              style: DefaultTextStyle.of(context).style.merge(title),
            ),
            maxLines: lines,
            textDirection: Directionality.of(context),
            textScaler: scaler,
          )..layout(maxWidth: box.maxWidth);
          room -= painter.height + 8;
          painter.dispose();
          final excerpt = showPublisher && article.excerpt.isNotEmpty
              ? (room / lineHeight(text.bodyMedium!))
                  .floor()
                  .clamp(0, excerptLines)
              : 0;
          return Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisSize: MainAxisSize.min,
            children: [
              // Flexible for the one case the count cannot solve: a card
              // lower than a single line of enlarged text.
              Flexible(
                child: Text(
                  article.title,
                  style: title,
                  maxLines: lines,
                  overflow: TextOverflow.ellipsis,
                ),
              ),
              if (showPublisher) ...[
                const SizedBox(height: 6),
                PublisherLine(article: article, onDark: onDark),
              ],
              if (excerpt > 0) ...[
                const SizedBox(height: 8),
                Text(
                  article.excerpt,
                  style: text.bodyMedium,
                  maxLines: excerpt,
                  overflow: TextOverflow.ellipsis,
                ),
              ],
            ],
          );
        },
      ),
    );
  }
}

/// Picture above the text; the text alone, centred, without a picture.
class PostCard extends StatelessWidget {
  const PostCard({
    super.key,
    required this.article,
    required this.onTap,
    this.titleStyle,
    this.excerptLines = 3,
  });

  final Article article;
  final VoidCallback onTap;
  final TextStyle? titleStyle;
  final int excerptLines;

  @override
  Widget build(BuildContext context) {
    final body = StoryText(
      article: article,
      titleStyle: titleStyle,
      excerptLines: excerptLines,
    );
    // Enlarged text takes room from the picture, so titles stay readable.
    final scale = MediaQuery.textScalerOf(context).scale(1);
    return InkWell(
      onTap: onTap,
      child: article.hasImage
          ? Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Expanded(flex: 50, child: ArticleImage(article: article)),
                Expanded(flex: (40 * scale).round(), child: body),
              ],
            )
          : Align(alignment: Alignment.centerLeft, child: body),
    );
  }
}

/// Text beside a square thumbnail.
class RowCard extends StatelessWidget {
  const RowCard({super.key, required this.article, required this.onTap});

  final Article article;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      child: Row(
        children: [
          Expanded(
            child: StoryText(
              article: article,
              titleStyle: Theme.of(context).textTheme.headlineSmall,
              titleLines: 3,
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
            ),
          ),
          if (article.hasImage)
            Padding(
              padding: const EdgeInsets.fromLTRB(0, 8, 16, 8),
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxHeight: 96),
                child: AspectRatio(
                  aspectRatio: 1,
                  child: ArticleImage(article: article),
                ),
              ),
            ),
        ],
      ),
    );
  }
}

/// Text beside a picture that fills half the row, edge to edge.
class SplitCard extends StatelessWidget {
  const SplitCard({
    super.key,
    required this.article,
    required this.onTap,
    required this.imageFirst,
    this.titleStyle,
  });

  final Article article;
  final VoidCallback onTap;
  final TextStyle? titleStyle;
  final bool imageFirst;

  @override
  Widget build(BuildContext context) {
    final halves = [
      Expanded(child: ArticleImage(article: article)),
      Expanded(
        child: Center(
          child: StoryText(
            article: article,
            titleStyle: titleStyle,
            titleLines: 5,
            excerptLines: 2,
          ),
        ),
      ),
    ];
    return InkWell(
      onTap: onTap,
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: imageFirst ? halves : halves.reversed.toList(),
      ),
    );
  }
}

/// Picture filling the card with the text on it.
class OverlayCard extends StatelessWidget {
  const OverlayCard({
    super.key,
    required this.article,
    required this.onTap,
    this.titleStyle,
  });

  final Article article;
  final VoidCallback onTap;
  final TextStyle? titleStyle;

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: Stack(
        fit: StackFit.expand,
        children: [
          ArticleImage(article: article),
          Align(
            alignment: Alignment.bottomCenter,
            // The scrim is as tall as the text plus its top padding, so white
            // titles read on a bright picture however many lines they take.
            child: Container(
              width: double.infinity,
              decoration: const BoxDecoration(
                gradient: LinearGradient(
                  begin: Alignment.topCenter,
                  end: Alignment.bottomCenter,
                  stops: [0, 0.35, 1],
                  colors: [
                    Colors.transparent,
                    Color(0xA6000000),
                    Color(0xDD000000),
                  ],
                ),
              ),
              child: StoryText(
                article: article,
                titleStyle: titleStyle,
                onDark: true,
                padding: const EdgeInsets.fromLTRB(16, 40, 16, 12),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

/// Cached, cover-fitted image with a quiet placeholder.
class ArticleImage extends StatelessWidget {
  const ArticleImage({super.key, required this.article});

  final Article article;

  @override
  Widget build(BuildContext context) {
    final url = article.imageUrl;
    // Light grey by day, the dark divider tone in dark mode.
    final blank = ColoredBox(color: Theme.of(context).dividerColor);
    if (url == null) return blank;
    return CachedNetworkImage(
      imageUrl: url.toString(),
      fit: BoxFit.cover,
      fadeInDuration: const Duration(milliseconds: 150),
      placeholder: (_, _) => blank,
      errorWidget: (_, _, _) => blank,
    );
  }
}

/// Favicon, site name and relative time.
class PublisherLine extends StatelessWidget {
  const PublisherLine({super.key, required this.article, this.onDark = false});

  final Article article;
  final bool onDark;

  @override
  Widget build(BuildContext context) {
    final style = Theme.of(context).textTheme.titleSmall?.copyWith(
          color: onDark ? Colors.white : null,
        );
    final source = article.source;
    return LayoutBuilder(
      builder: (context, box) => Row(
        children: [
          SourceMark(source, size: 18),
          const SizedBox(width: 6),
          Flexible(
            child: Text(
              source.name,
              style: style,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
            ),
          ),
          // The name gives way first; the time only when it cannot fit alone.
          ConstrainedBox(
            constraints: BoxConstraints(
              maxWidth: math.max(0, box.maxWidth - 24),
            ),
            child: Text(
              ' · ${timeAgo(article.date)}',
              style: style,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
            ),
          ),
        ],
      ),
    );
  }
}
