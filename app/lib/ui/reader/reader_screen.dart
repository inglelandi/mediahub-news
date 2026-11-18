import 'package:flutter_widget_from_html_core/flutter_widget_from_html_core.dart';
import 'package:material_ui/material_ui.dart';
import 'package:share_plus/share_plus.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../data/models.dart';
import '../../data/topics.dart';
import '../../services.dart';
import '../feed/article_card.dart';
import '../following/topic_feed_screen.dart';

/// The article: hero image, title, publisher and author, topic chips, then
/// the WordPress body rendered natively, with share and "Open on site" as
/// the fallback.
class ReaderScreen extends StatefulWidget {
  const ReaderScreen({super.key, required this.article, required this.services});

  final Article article;
  final Services services;

  @override
  State<ReaderScreen> createState() => _ReaderScreenState();
}

class _ReaderScreenState extends State<ReaderScreen> {
  /// The article with its body once that has loaded; what a bookmark keeps.
  late Article _article = widget.article;
  late final Future<Article> _full = _load();

  Future<Article> _load() async {
    if (widget.article.bodyHtml != null) return widget.article;
    final article = widget.article;
    _article = await widget.services.api.post(article.source, article.id);
    await widget.services.prefs.refreshBookmark(_article);
    return _article;
  }

  Future<void> _openOnSite() =>
      launchUrl(widget.article.link, mode: LaunchMode.externalApplication);

  Future<void> _share() => SharePlus.instance.share(
        ShareParams(uri: widget.article.link, title: widget.article.title),
      );

  Future<void> _openTopic(TopicKind kind, Topic topic) async {
    // Load the popular topics first (cached after the first call) so the chip
    // resolves to the merged, all-sites topic rather than a single-site one.
    await widget.services.topics.popular();
    if (!mounted) return;
    final merged =
        widget.services.topics.resolve(kind, topic, widget.article.source);
    Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => TopicFeedScreen(services: widget.services, topic: merged),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final article = widget.article;
    final text = Theme.of(context).textTheme;
    final chips = [
      for (final c in article.categories)
        if (!isBlockedTopic(c.name)) (TopicKind.category, c),
      for (final t in article.tags)
        if (!isBlockedTopic(t.name)) (TopicKind.tag, t),
    ].take(6).toList();
    return Scaffold(
      appBar: AppBar(
        backgroundColor: Theme.of(context).scaffoldBackgroundColor,
        actions: [
          ListenableBuilder(
            listenable: widget.services.prefs,
            builder: (context, _) {
              final prefs = widget.services.prefs;
              final saved = prefs.isBookmarked(article.key);
              return IconButton(
                tooltip: saved ? 'Remove bookmark' : 'Bookmark',
                icon: Icon(saved ? Icons.bookmark : Icons.bookmark_outline),
                onPressed: () => prefs.toggleBookmark(_article),
              );
            },
          ),
          IconButton(
            tooltip: 'Share',
            icon: const Icon(Icons.share_outlined),
            onPressed: _share,
          ),
          IconButton(
            tooltip: 'Open on site',
            icon: const Icon(Icons.open_in_browser),
            onPressed: _openOnSite,
          ),
        ],
      ),
      body: FutureBuilder<Article>(
        future: _full,
        builder: (context, snapshot) {
          final full = snapshot.data;
          return ListView(
            padding: const EdgeInsets.only(bottom: 32),
            children: [
              if (article.hasImage)
                AspectRatio(
                  aspectRatio: article.imageAspect.clamp(0.75, 2.0),
                  child: ArticleImage(article: article),
                ),
              Padding(
                padding: const EdgeInsets.fromLTRB(20, 20, 20, 0),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      article.title,
                      style: text.headlineMedium?.copyWith(fontSize: 29),
                    ),
                    const SizedBox(height: 12),
                    PublisherLine(article: article),
                    if (article.authorName != null) ...[
                      const SizedBox(height: 4),
                      Text('By ${article.authorName}', style: text.labelSmall),
                    ],
                    if (chips.isNotEmpty)
                      Padding(
                        padding: const EdgeInsets.only(top: 12),
                        child: Wrap(
                          spacing: 8,
                          runSpacing: 4,
                          children: [
                            for (final (kind, topic) in chips)
                              ActionChip(
                                label: Text(kind == TopicKind.tag
                                    ? '#${topic.name}'
                                    : topic.name),
                                onPressed: () => _openTopic(kind, topic),
                              ),
                          ],
                        ),
                      ),
                    const Divider(height: 32),
                    if (full != null)
                      HtmlWidget(
                        full.bodyHtml ?? '',
                        textStyle: text.bodyLarge,
                        onTapUrl: (url) async {
                          final uri = Uri.tryParse(url);
                          if (uri == null) return false;
                          return launchUrl(
                            uri,
                            mode: LaunchMode.externalApplication,
                          );
                        },
                      )
                    else if (snapshot.hasError)
                      _Fallback(
                        message: 'Couldn’t load the article here.',
                        onOpen: _openOnSite,
                      )
                    else
                      const Padding(
                        padding: EdgeInsets.symmetric(vertical: 48),
                        child: Center(child: CircularProgressIndicator()),
                      ),
                    if (full != null) ...[
                      const SizedBox(height: 24),
                      OutlinedButton.icon(
                        onPressed: _openOnSite,
                        icon: const Icon(Icons.open_in_new),
                        label: Text('Open on ${article.source.name}'),
                      ),
                    ],
                  ],
                ),
              ),
            ],
          );
        },
      ),
    );
  }
}

class _Fallback extends StatelessWidget {
  const _Fallback({required this.message, required this.onOpen});

  final String message;
  final Future<void> Function() onOpen;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(message, style: Theme.of(context).textTheme.bodyMedium),
        const SizedBox(height: 12),
        FilledButton.icon(
          onPressed: onOpen,
          icon: const Icon(Icons.open_in_new),
          label: const Text('Open on site'),
        ),
      ],
    );
  }
}
