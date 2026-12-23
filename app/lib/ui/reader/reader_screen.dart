import 'package:flutter_widget_from_html_core/flutter_widget_from_html_core.dart';
import 'package:material_ui/material_ui.dart';
import 'package:share_plus/share_plus.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../data/feed_repository.dart';
import '../../data/models.dart';
import '../../data/preferences.dart';
import '../../data/related.dart';
import '../../data/topics.dart';
import '../../services.dart';
import '../feed/article_card.dart';
import '../following/topic_feed_screen.dart';
import '../kit.dart';

/// The article: source line, title, byline, image, the WordPress body
/// rendered natively, topic chips, "Open on site" as the fallback, then
/// related stories from the article's own category or tag.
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
  late final Future<List<Article>> _related = _loadRelated();

  Future<Article> _load() async {
    if (widget.article.bodyHtml != null) return widget.article;
    final article = widget.article;
    _article = await widget.services.api.post(article.source, article.id);
    await widget.services.prefs.refreshBookmark(_article);
    return _article;
  }

  /// Newest stories in the article's first category (else tag) across the
  /// sites, minus the article itself; empty when it has no real topic or
  /// no site answered.
  Future<List<Article>> _loadRelated() async {
    final pick = relatedTopicOf(widget.article);
    if (pick == null) return const [];
    final topics = widget.services.topics;
    await topics.popular();
    final merged = topics.resolve(pick.$1, pick.$2, widget.article.source);
    final repository = widget.services.feed(FeedQuery.topic(merged));
    await repository.refresh();
    return pickRelated(repository.items, widget.article);
  }

  void _openRelated(Article article) {
    Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) =>
            ReaderScreen(article: article, services: widget.services),
      ),
    );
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

  static const _months = [
    'Ιανουαρίου', 'Φεβρουαρίου', 'Μαρτίου', 'Απριλίου', 'Μαΐου', 'Ιουνίου',
    'Ιουλίου', 'Αυγούστου', 'Σεπτεμβρίου', 'Οκτωβρίου', 'Νοεμβρίου',
    'Δεκεμβρίου',
  ];

  /// "21 Δεκεμβρίου 2026, 09:40" in local time.
  static String _date(DateTime date) {
    final d = date.toLocal();
    String two(int n) => n.toString().padLeft(2, '0');
    return '${d.day} ${_months[d.month - 1]} ${d.year}, '
        '${two(d.hour)}:${two(d.minute)}';
  }

  @override
  Widget build(BuildContext context) {
    final article = widget.article;
    final prefs = widget.services.prefs;
    final text = Theme.of(context).textTheme;
    final chips = [
      for (final c in article.categories)
        if (!isBlockedTopic(c.name)) (TopicKind.category, c),
      for (final t in article.tags)
        if (!isBlockedTopic(t.name)) (TopicKind.tag, t),
    ].take(6).toList();
    final category = chips.firstOrNull?.$2.name;
    return Scaffold(
      body: SafeArea(
        child: Column(
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(10, 4, 8, 4),
              child: Row(
                children: [
                  const BackChevron(),
                  const Spacer(),
                  PopupMenuButton<TextSize>(
                    tooltip: 'Μέγεθος κειμένου',
                    onSelected: prefs.setTextSize,
                    itemBuilder: (_) => [
                      for (final size in TextSize.values)
                        CheckedPopupMenuItem(
                          value: size,
                          checked: prefs.textSize == size,
                          child: Text(size.label),
                        ),
                    ],
                    child: SizedBox(
                      width: 44,
                      height: 44,
                      child: Center(
                        child: Text(
                          'Αα',
                          style: text.bodyLarge?.copyWith(height: 1),
                        ),
                      ),
                    ),
                  ),
                  ListenableBuilder(
                    listenable: prefs,
                    builder: (context, _) {
                      final saved = prefs.isBookmarked(article.key);
                      return IconButton(
                        tooltip: saved ? 'Αφαίρεση από τα αποθηκευμένα' : 'Αποθήκευση',
                        icon: Icon(
                          saved ? Icons.bookmark : Icons.bookmark_outline,
                        ),
                        onPressed: () => prefs.toggleBookmark(_article),
                      );
                    },
                  ),
                  IconButton(
                    tooltip: 'Κοινοποίηση',
                    icon: const Icon(Icons.ios_share),
                    onPressed: _share,
                  ),
                ],
              ),
            ),
            Expanded(
              child: FutureBuilder<Article>(
                future: _full,
                builder: (context, snapshot) {
                  final full = snapshot.data;
                  return ListView(
                    padding: const EdgeInsets.fromLTRB(20, 8, 20, 32),
                    children: [
                      Row(
                        children: [
                          SourceMark(article.source),
                          const SizedBox(width: 6),
                          Text(
                            article.source.name,
                            style: text.labelMedium?.copyWith(
                              fontWeight: FontWeight.w500,
                              color: text.titleMedium?.color,
                            ),
                          ),
                          if (category != null)
                            Flexible(
                              child: Text(
                                ' · $category',
                                style: text.labelMedium,
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                              ),
                            ),
                        ],
                      ),
                      const SizedBox(height: 14),
                      Text(article.title, style: text.headlineLarge),
                      const SizedBox(height: 14),
                      if (article.authorName != null)
                        Text(
                          article.authorName!,
                          style: text.bodySmall?.copyWith(
                            fontWeight: FontWeight.w600,
                            color: text.titleMedium?.color,
                          ),
                        ),
                      Text(_date(article.date), style: text.bodySmall),
                      if (article.hasImage) ...[
                        const SizedBox(height: 14),
                        ClipRRect(
                          borderRadius: BorderRadius.circular(12),
                          child: AspectRatio(
                            aspectRatio: article.imageAspect.clamp(0.75, 2.0),
                            child: ArticleImage(article: article),
                          ),
                        ),
                      ],
                      const SizedBox(height: 14),
                      if (full != null)
                        HtmlWidget(
                          full.bodyHtml ?? '',
                          textStyle: text.bodyLarge,
                          // Image captions: small and muted under the figure.
                          customStylesBuilder: (element) =>
                              element.localName == 'figcaption'
                                  ? {
                                      'font-size': '13px',
                                      'line-height': '1.4',
                                      'margin-top': '6px',
                                      'color': _hex(
                                        text.labelMedium?.color ??
                                            text.bodySmall?.color ??
                                            Colors.grey,
                                      ),
                                    }
                                  : null,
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
                          message: 'Το άρθρο δεν φορτώθηκε εδώ.',
                          onOpen: _openOnSite,
                        )
                      else
                        const Padding(
                          padding: EdgeInsets.symmetric(vertical: 48),
                          child: Center(child: CircularProgressIndicator()),
                        ),
                      if (chips.isNotEmpty) ...[
                        const SectionLabel(
                          'Θέματα',
                          padding: EdgeInsets.fromLTRB(0, 24, 0, 10),
                        ),
                        Wrap(
                          spacing: 8,
                          runSpacing: 8,
                          children: [
                            for (final (kind, topic) in chips)
                              TopicChip(
                                label: kind == TopicKind.tag
                                    ? '#${topic.name}'
                                    : topic.name,
                                onPressed: () => _openTopic(kind, topic),
                              ),
                          ],
                        ),
                      ],
                      // Also while the body loads; the error branch has its own.
                      if (!snapshot.hasError) ...[
                        const SizedBox(height: 24),
                        Align(
                          alignment: Alignment.centerLeft,
                          child: PillButton(
                            label: 'Άνοιγμα στο ${article.source.name}',
                            icon: Icons.open_in_new,
                            height: 40,
                            onPressed: _openOnSite,
                          ),
                        ),
                      ],
                      FutureBuilder<List<Article>>(
                        future: _related,
                        builder: (context, related) {
                          final stories = related.data ?? const <Article>[];
                          if (stories.isEmpty) return const SizedBox.shrink();
                          final line = Theme.of(context).colorScheme.outlineVariant;
                          return Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              const SectionLabel(
                                'Σχετικά άρθρα',
                                padding: EdgeInsets.fromLTRB(0, 28, 0, 4),
                              ),
                              for (final story in stories) ...[
                                Divider(height: 1, color: line),
                                StoryRow(
                                  article: story,
                                  onTap: () => _openRelated(story),
                                ),
                              ],
                            ],
                          );
                        },
                      ),
                    ],
                  );
                },
              ),
            ),
          ],
        ),
      ),
    );
  }

  /// "#rrggbb" for the HTML renderer's inline CSS.
  static String _hex(Color color) =>
      '#${color.toARGB32().toRadixString(16).padLeft(8, '0').substring(2)}';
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
        Text(message, style: Theme.of(context).textTheme.bodySmall),
        const SizedBox(height: 12),
        PillButton(
          label: 'Άνοιγμα στο site',
          icon: Icons.open_in_new,
          filled: true,
          height: 40,
          onPressed: onOpen,
        ),
      ],
    );
  }
}
