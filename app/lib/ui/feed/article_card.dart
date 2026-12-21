import 'package:cached_network_image/cached_network_image.dart';
import 'package:material_ui/material_ui.dart';

import '../../data/models.dart';
import '../theme.dart';

/// "2h", "5d" or "18 Nov", as Flipboard shows next to the publisher.
String timeAgo(DateTime date, {DateTime? now}) {
  final diff = (now ?? DateTime.now()).toUtc().difference(date.toUtc());
  if (diff.inMinutes < 1) return 'now';
  if (diff.inMinutes < 60) return '${diff.inMinutes}m';
  if (diff.inHours < 24) return '${diff.inHours}h';
  if (diff.inDays < 7) return '${diff.inDays}d';
  const months = [
    'Jan', 'Feb', 'Mar', 'Apr', 'May', 'Jun',
    'Jul', 'Aug', 'Sep', 'Oct', 'Nov', 'Dec',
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

/// A story card. Full size shows the image above the title; `compact` puts a
/// thumbnail beside the title for three-up pages.
class PostCard extends StatelessWidget {
  const PostCard({
    super.key,
    required this.article,
    required this.onTap,
    this.compact = false,
  });

  final Article article;
  final VoidCallback onTap;
  final bool compact;

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    // Fewer title lines as the text grows, so a two-up card's body still
    // fits its share of the page at the Larger text size.
    final scale = MediaQuery.textScalerOf(context).scale(1);
    final title = Text(
      article.title,
      style: compact ? text.headlineSmall : text.headlineMedium,
      maxLines: ((compact ? 3 : 4) / scale).floor().clamp(2, 4),
      overflow: TextOverflow.ellipsis,
    );
    final body = Padding(
      padding: const EdgeInsets.fromLTRB(16, 12, 16, 12),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisSize: MainAxisSize.min,
        children: [
          title,
          const SizedBox(height: 6),
          PublisherLine(article: article),
          if (!compact && article.excerpt.isNotEmpty) ...[
            const SizedBox(height: 8),
            Flexible(
              child: Text(
                article.excerpt,
                style: text.bodyMedium,
                maxLines: 3,
                overflow: TextOverflow.ellipsis,
              ),
            ),
          ],
        ],
      ),
    );
    final Widget content;
    if (compact) {
      content = Row(
        crossAxisAlignment: CrossAxisAlignment.center,
        children: [
          Expanded(child: body),
          if (article.hasImage)
            Padding(
              padding: const EdgeInsets.only(right: 16),
              child: SizedBox(
                width: 96,
                height: 96,
                child: ArticleImage(article: article),
              ),
            ),
        ],
      );
    } else if (article.hasImage) {
      content = Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Expanded(flex: 5, child: ArticleImage(article: article)),
          Flexible(flex: 4, child: body),
        ],
      );
    } else {
      content = Center(child: body);
    }
    return InkWell(onTap: onTap, child: content);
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
    return Row(
      children: [
        // shortcut: WordPress favicons are .ico files, which Flutter cannot
        // decode; show an initial until the real sites supply PNG logos.
        CircleAvatar(
          radius: 8,
          backgroundColor: MhColors.accent,
          child: Text(
            source.name.isEmpty ? '?' : source.name[0],
            style: const TextStyle(
              color: Colors.white,
              fontSize: 10,
              fontWeight: FontWeight.w700,
            ),
          ),
        ),
        const SizedBox(width: 6),
        Flexible(
          child: Text(
            source.name,
            style: style,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
          ),
        ),
        Text(' · ${timeAgo(article.date)}', style: style),
      ],
    );
  }
}
