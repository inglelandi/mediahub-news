import 'package:flutter/foundation.dart' show kDebugMode;
import 'package:material_ui/material_ui.dart';

import '../../data/feed_repository.dart';
import '../../data/models.dart';
import '../../services.dart';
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
  List<FeedPageLayout> _pages = const [];
  bool _loading = true;
  bool _loadingMore = false;
  Object? _error;
  int _currentIndex = 0;

  late final FeedRepository _repo = widget.services.feed(widget.query);

  @override
  void initState() {
    super.initState();
    _refresh();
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
        _pages = packPages(_repo.items);
        _currentIndex = 0;
      });
      if (_controller.hasClients) _controller.jumpToPage(0);
    } catch (e) {
      // The repository has already reset, so stale pages would desync.
      if (mounted) {
        setState(() {
          _error = e;
          _pages = const [];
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
          _pages = [..._pages, ...packPages(added, startWithCover: false)];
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
      final failure = _repo.errors.values.firstOrNull ?? _error?.toString();
      body = _Message(
        title: failure == null ? 'Nothing to read yet' : 'Couldn’t load',
        detail: failure ?? 'None of the sites returned posts.',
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
              ? _FeedPage(layout: _pages[index], onOpen: _open)
              : _Message(
                  title: 'You’re all caught up',
                  detail: 'Pull down to check for new stories.',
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
                      'Offline · showing the last loaded stories',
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
                        'Swipe up for more stories',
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
  const _FeedPage({required this.layout, required this.onOpen});

  final FeedPageLayout layout;
  final ValueChanged<Article> onOpen;

  @override
  Widget build(BuildContext context) {
    final items = layout.items;
    switch (layout.kind) {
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
            FilledButton(onPressed: onRetry, child: const Text('Refresh')),
          ],
        ),
      ),
    );
  }
}
