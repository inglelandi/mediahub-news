import 'package:flutter/foundation.dart' show kDebugMode;
import 'package:material_ui/material_ui.dart';

import '../../data/feed_repository.dart';
import '../../data/models.dart';
import '../../data/topics.dart';
import '../../services.dart';
import '../following/topic_feed_screen.dart';
import '../onboarding/topic_picker_screen.dart';
import '../reader/reader_screen.dart';
import '../theme.dart';
import 'article_card.dart';
import 'card_stack_page_view.dart';
import 'page_packer.dart';

/// The "For You" feed: latest posts from every site, packed into flip pages.
class FeedScreen extends StatefulWidget {
  const FeedScreen({super.key, required this.services, required this.query});

  final Services services;
  final FeedQuery query;

  @override
  State<FeedScreen> createState() => _FeedScreenState();
}

class _FeedScreenState extends State<FeedScreen> {
  /// Flipboard asks for more when 10 pages remain.
  static const _prefetchPagesFromEnd = 10;

  final _controller = PageController();
  List<FeedPageLayout> _stories = const [];

  /// Popular topics the reader does not follow yet; For You shows a page of
  /// them after every eight story pages, like Flipboard's topic suggestions.
  List<MergedTopic> _suggestions = const [];
  bool _loading = true;
  bool _loadingMore = false;
  Object? _error;
  int _currentIndex = 0;

  late final FeedRepository _repo = widget.services.feed(widget.query);

  List<FeedPageLayout> get _pages => withTopicPages(_stories, _suggestions);

  @override
  void initState() {
    super.initState();
    _refresh();
    if (widget.query.isForYou) _loadSuggestions();
  }

  Future<void> _loadSuggestions() async {
    final List<MergedTopic> popular;
    try {
      popular = await widget.services.topics.popular();
    } catch (_) {
      return; // The feed reads fine without suggestions.
    }
    if (!mounted) return;
    final followed = {for (final t in widget.query.followed) t.key};
    // Inserting pages shifts the indices; keep the page being read in view.
    final current =
        _currentIndex < _stories.length ? _stories[_currentIndex] : null;
    setState(() {
      _suggestions = [
        for (final t in popular)
          if (!followed.contains(t.key)) t,
      ];
    });
    if (current == null || !_controller.hasClients) return;
    final shifted = _pages.indexOf(current);
    if (shifted != _currentIndex) _controller.jumpToPage(shifted);
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  Future<void> _refresh() async {
    setState(() {
      _loading = _pages.isEmpty;
      _error = null;
    });
    try {
      await _repo.refresh();
      if (kDebugMode) {
        debugPrint('feed: refreshed ${_repo.items.length} items, '
            'errors ${_repo.errors}');
      }
      if (!mounted) return;
      setState(() {
        _stories = packPages(_repo.items);
        _currentIndex = 0;
      });
      if (_controller.hasClients) _controller.jumpToPage(0);
    } catch (e) {
      if (kDebugMode) debugPrint('feed: refresh failed: $e');
      // The repository has already reset, so stale pages would desync.
      if (mounted) {
        setState(() {
          _error = e;
          _stories = const [];
        });
      }
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  Future<void> _onPageChanged(int index) async {
    if (kDebugMode) debugPrint('feed: page $index of ${_pages.length}');
    setState(() => _currentIndex = index);
    if (_loadingMore ||
        !_repo.hasMore ||
        index < _pages.length - _prefetchPagesFromEnd) {
      return;
    }
    _loadingMore = true;
    try {
      final added = await _repo.loadMore();
      if (!mounted) return;
      if (added.isNotEmpty) {
        setState(() {
          _stories = [..._stories, ...packPages(added, startWithCover: false)];
        });
      }
    } finally {
      _loadingMore = false;
    }
  }

  void _open(Article article) {
    Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) =>
            ReaderScreen(article: article, services: widget.services),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final Widget body;
    if (_loading) {
      body = const Center(child: CircularProgressIndicator());
    } else if (_pages.isEmpty) {
      final failure = _repo.errors.values.firstOrNull ??
          (_error == null ? null : 'Κάτι πήγε στραβά. Δοκίμασε ξανά.');
      body = _Message(
        title: failure == null ? 'Δεν υπάρχουν άρθρα ακόμη' : 'Η φόρτωση απέτυχε',
        detail: failure ?? 'Κανένα από τα sites δεν έστειλε άρθρα.',
        onRetry: _refresh,
      );
    } else {
      final endPage = _repo.hasMore ? 0 : 1;
      body = RefreshIndicator(
        onRefresh: _refresh,
        child: CardStackPageView(
          controller: _controller,
          itemCount: _pages.length + endPage,
          onPageChanged: _onPageChanged,
          itemBuilder: (context, index) => index < _pages.length
              ? _FeedPage(
                  layout: _pages[index],
                  services: widget.services,
                  onOpen: _open,
                )
              : _Message(
                  title: 'Τα διάβασες όλα',
                  detail: 'Τράβα προς τα κάτω για νέα άρθρα.',
                  onRetry: _refresh,
                ),
        ),
      );
    }
    return Scaffold(
      body: SafeArea(
        child: Stack(
          children: [
            body,
            if (!_loading && _repo.fromCache)
              Positioned(
                left: 0,
                right: 0,
                top: 0,
                child: Material(
                  color: MhColors.dark.withValues(alpha: 0.85),
                  child: Padding(
                    padding: const EdgeInsets.symmetric(vertical: 6),
                    child: Text(
                      'Εκτός σύνδεσης · τα τελευταία άρθρα που φορτώθηκαν',
                      textAlign: TextAlign.center,
                      style: Theme.of(context)
                          .textTheme
                          .labelSmall
                          ?.copyWith(color: Colors.white),
                    ),
                  ),
                ),
              ),
            if (!_loading && _pages.isNotEmpty)
              Positioned(
                left: 0,
                right: 0,
                bottom: 8,
                child: IgnorePointer(
                  child: AnimatedOpacity(
                    opacity: _currentIndex == 0 ? 1 : 0,
                    duration: const Duration(milliseconds: 300),
                    child: Center(
                      child: Text(
                        'Σύρε προς τα πάνω για περισσότερα',
                        style: Theme.of(context)
                            .textTheme
                            .labelSmall
                            ?.copyWith(color: Colors.white70),
                      ),
                    ),
                  ),
                ),
              ),
          ],
        ),
      ),
    );
  }
}

class _FeedPage extends StatelessWidget {
  const _FeedPage({
    required this.layout,
    required this.services,
    required this.onOpen,
  });

  final FeedPageLayout layout;
  final Services services;
  final ValueChanged<Article> onOpen;

  @override
  Widget build(BuildContext context) {
    final items = layout.items;
    switch (layout.kind) {
      case PageKind.topics:
        return _TopicSuggestions(topics: layout.topics, services: services);
      case PageKind.cover:
        return CoverCard(article: items.first, onTap: () => onOpen(items.first));
      case PageKind.twoUp:
      case PageKind.threeUp:
        final compact = layout.kind == PageKind.threeUp;
        return Column(
          children: [
            for (var i = 0; i < items.length; i++) ...[
              if (i > 0) const Divider(height: 1),
              Expanded(
                child: PostCard(
                  article: items[i],
                  compact: compact,
                  onTap: () => onOpen(items[i]),
                ),
              ),
            ],
          ],
        );
    }
  }
}

/// Popular topics the reader does not follow yet. A tile opens the topic's
/// feed, where Follow lives; following in place would rebuild For You from
/// the top (see HomeShell's key).
class _TopicSuggestions extends StatelessWidget {
  const _TopicSuggestions({required this.topics, required this.services});

  final List<MergedTopic> topics;
  final Services services;

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 24, 16, 16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text('Θέματα να ακολουθήσεις', style: text.headlineMedium),
          const SizedBox(height: 4),
          Text(
            'Όταν ακολουθείς ένα θέμα, τα άρθρα του μπαίνουν στη ροή σου.',
            style: text.bodyMedium,
          ),
          const SizedBox(height: 16),
          GridView.count(
            crossAxisCount: 2,
            mainAxisSpacing: 10,
            crossAxisSpacing: 10,
            childAspectRatio: 1.35,
            shrinkWrap: true,
            physics: const NeverScrollableScrollPhysics(),
            children: [
              for (final topic in topics)
                TopicTile(
                  topic: topic,
                  image: services.topics.latestImage(topic),
                  onTap: () => Navigator.of(context).push(
                    MaterialPageRoute<void>(
                      builder: (_) =>
                          TopicFeedScreen(services: services, topic: topic),
                    ),
                  ),
                ),
            ],
          ),
          const Spacer(),
          Center(
            child: TextButton(
              onPressed: () => Navigator.of(context).push(
                MaterialPageRoute<void>(
                  builder: (_) => TopicPickerScreen(services: services),
                ),
              ),
              child: const Text('Όλα τα θέματα'),
            ),
          ),
        ],
      ),
    );
  }
}

class _Message extends StatelessWidget {
  const _Message({
    required this.title,
    required this.detail,
    required this.onRetry,
  });

  final String title;
  final String detail;
  final VoidCallback onRetry;

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(32),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(title, style: text.headlineMedium, textAlign: TextAlign.center),
            const SizedBox(height: 8),
            Text(detail, style: text.bodyMedium, textAlign: TextAlign.center),
            const SizedBox(height: 16),
            FilledButton(onPressed: onRetry, child: const Text('Ανανέωση')),
          ],
        ),
      ),
    );
  }
}
