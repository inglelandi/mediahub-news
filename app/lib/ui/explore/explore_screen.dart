import 'package:material_ui/material_ui.dart';

import '../../data/feed_repository.dart';
import '../../data/models.dart';
import '../../data/topics.dart';
import '../../services.dart';
import '../following/topic_feed_screen.dart';
import '../kit.dart';
import '../onboarding/topic_picker_screen.dart';
import '../reader/reader_screen.dart';

/// Explore: search stories across the four sites, or browse the popular
/// topics, like Flipboard's Explore tab.
class ExploreScreen extends StatefulWidget {
  const ExploreScreen({
    super.key,
    required this.services,
    this.embedded = false,
  });

  final Services services;

  /// Inside the Sections tab, which has the title.
  final bool embedded;

  @override
  State<ExploreScreen> createState() => _ExploreScreenState();
}

class _ExploreScreenState extends State<ExploreScreen> {
  final _controller = TextEditingController();
  late final Future<List<MergedTopic>> _popular =
      widget.services.topics.popular();
  String _query = '';
  FeedRepository? _results;
  Future<void>? _loading;

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  void _search(String raw) {
    final query = raw.trim();
    setState(() {
      _query = query;
      if (query.isEmpty) {
        _results = null;
        _loading = null;
        return;
      }
      final repository = widget.services.feed(FeedQuery.search(query));
      _results = repository;
      _loading = repository.refresh();
    });
  }

  void _openTopic(MergedTopic topic) {
    Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => TopicFeedScreen(services: widget.services, topic: topic),
      ),
    );
  }

  void _openArticle(Article article) {
    Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) =>
            ReaderScreen(article: article, services: widget.services),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final results = _results;
    final loading = _loading;
    return Scaffold(
      body: SafeArea(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(20, 16, 20, 0),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  if (!widget.embedded) ...[
                    const ScreenTitle('Explore'),
                    const SizedBox(height: 14),
                  ],
                  SearchField(
                    controller: _controller,
                    hint: 'Search stories and topics',
                    onSubmitted: _search,
                    onClear: _query.isEmpty
                        ? null
                        : () {
                            _controller.clear();
                            _search('');
                          },
                  ),
                ],
              ),
            ),
            Expanded(
              child: results == null || loading == null
                  ? _PopularTopics(
                      popular: _popular,
                      latestImage: widget.services.topics.latestImage,
                      onOpen: _openTopic,
                    )
                  : _SearchResults(
                      key: ValueKey(_query),
                      query: _query,
                      repository: results,
                      loading: loading,
                      popular: _popular,
                      onOpenTopic: _openTopic,
                      onOpenArticle: _openArticle,
                    ),
            ),
          ],
        ),
      ),
    );
  }
}

class _PopularTopics extends StatelessWidget {
  const _PopularTopics({
    required this.popular,
    required this.latestImage,
    required this.onOpen,
  });

  final Future<List<MergedTopic>> popular;
  final Future<Uri?> Function(MergedTopic) latestImage;
  final ValueChanged<MergedTopic> onOpen;

  @override
  Widget build(BuildContext context) {
    return FutureBuilder<List<MergedTopic>>(
      future: popular,
      builder: (context, snapshot) {
        final topics = snapshot.data;
        if (topics == null) {
          return Center(
            child: snapshot.hasError
                ? Text('Couldn’t load topics: ${snapshot.error}')
                : const CircularProgressIndicator(),
          );
        }
        return Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const SectionLabel(
              'Popular topics',
              padding: EdgeInsets.fromLTRB(20, 22, 20, 4),
            ),
            Expanded(
              child: GridView.builder(
                padding: const EdgeInsets.fromLTRB(20, 8, 20, 20),
                gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                  crossAxisCount: 2,
                  mainAxisSpacing: 12,
                  crossAxisSpacing: 12,
                  childAspectRatio: 1.35,
                ),
                itemCount: topics.length,
                itemBuilder: (context, i) => TopicTile(
                  topic: topics[i],
                  image: latestImage(topics[i]),
                  onTap: () => onOpen(topics[i]),
                ),
              ),
            ),
          ],
        );
      },
    );
  }
}

class _SearchResults extends StatefulWidget {
  const _SearchResults({
    super.key,
    required this.query,
    required this.repository,
    required this.loading,
    required this.popular,
    required this.onOpenTopic,
    required this.onOpenArticle,
  });

  final String query;
  final FeedRepository repository;
  final Future<void> loading;
  final Future<List<MergedTopic>> popular;
  final ValueChanged<MergedTopic> onOpenTopic;
  final ValueChanged<Article> onOpenArticle;

  @override
  State<_SearchResults> createState() => _SearchResultsState();
}

class _SearchResultsState extends State<_SearchResults> {
  var _loadingMore = false;

  Future<void> _more() async {
    setState(() => _loadingMore = true);
    await widget.repository.loadMore();
    if (mounted) setState(() => _loadingMore = false);
  }

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    final line = Theme.of(context).colorScheme.outlineVariant;
    final needle = widget.query.toLowerCase();
    return FutureBuilder<void>(
      future: widget.loading,
      builder: (context, snapshot) {
        if (snapshot.connectionState != ConnectionState.done) {
          return const Center(child: CircularProgressIndicator());
        }
        final repo = widget.repository;
        final stories = repo.items;
        return FutureBuilder<List<MergedTopic>>(
          future: widget.popular,
          builder: (context, topicsSnapshot) {
            final topics = [
              for (final t in topicsSnapshot.data ?? const <MergedTopic>[])
                if (t.name.toLowerCase().contains(needle)) t,
            ].take(8).toList();
            return ListView(
              padding: const EdgeInsets.symmetric(horizontal: 20),
              children: [
                if (topics.isNotEmpty)
                  Padding(
                    padding: const EdgeInsets.fromLTRB(0, 16, 0, 8),
                    child: Wrap(
                      spacing: 8,
                      runSpacing: 8,
                      children: [
                        for (final t in topics)
                          TopicChip(
                            label: t.label,
                            onPressed: () => widget.onOpenTopic(t),
                          ),
                      ],
                    ),
                  ),
                if (stories.isEmpty)
                  Padding(
                    padding: const EdgeInsets.symmetric(vertical: 24),
                    child: Text(
                      repo.errors.isNotEmpty
                          ? 'Couldn’t search: ${repo.errors.values.first}'
                          : 'No stories for “${widget.query}”',
                      style: text.bodySmall,
                    ),
                  ),
                for (final article in stories) ...[
                  Divider(height: 1, color: line),
                  StoryRow(
                    article: article,
                    onTap: () => widget.onOpenArticle(article),
                  ),
                ],
                if (repo.hasMore && stories.isNotEmpty)
                  Padding(
                    padding: const EdgeInsets.all(16),
                    child: Center(
                      child: _loadingMore
                          ? const CircularProgressIndicator()
                          : PillButton(label: 'More results', onPressed: _more),
                    ),
                  ),
              ],
            );
          },
        );
      },
    );
  }
}
