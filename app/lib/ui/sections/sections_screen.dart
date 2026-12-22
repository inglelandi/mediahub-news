import 'package:material_ui/material_ui.dart';

import '../../data/feed_repository.dart';
import '../../data/models.dart';
import '../../data/preferences.dart';
import '../../data/sections.dart';
import '../../data/topics.dart';
import '../../services.dart';
import '../following/topic_feed_screen.dart';
import '../kit.dart';
import '../reader/reader_screen.dart';

/// The canvas's "Ενότητες" tab: a search field over the ten sections, each
/// with the icons of its sites and a Follow button, then whatever else the
/// reader follows. Typing filters all topics; submitting also searches the
/// stories of the sites.
class SectionsScreen extends StatefulWidget {
  const SectionsScreen({super.key, required this.services});

  final Services services;

  @override
  State<SectionsScreen> createState() => _SectionsScreenState();
}

class _SectionsScreenState extends State<SectionsScreen> {
  final _controller = TextEditingController();

  /// The sections until the sites' own topics have loaded.
  List<MergedTopic> _topics = sections;
  String _query = '';
  FeedRepository? _results;
  Future<void>? _loading;

  @override
  void initState() {
    super.initState();
    _loadTopics();
  }

  Future<void> _loadTopics() async {
    final topics = await widget.services.topics.popular();
    if (mounted) setState(() => _topics = topics);
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  void _onChanged(String raw) => setState(() {
        _query = raw.trim();
        _results = null;
        _loading = null;
      });

  void _search(String raw) {
    _onChanged(raw);
    if (_query.isEmpty) return;
    final repository = widget.services.feed(FeedQuery.search(_query));
    setState(() {
      _results = repository;
      _loading = repository.refresh();
    });
  }

  /// Sections and other followed topics, or every topic matching the query;
  /// only those on a site the reader left on.
  List<MergedTopic> _visible() {
    final prefs = widget.services.prefs;
    final all = <String, MergedTopic>{
      for (final t in _query.isEmpty ? sections : _topics) t.key: t,
      for (final t in prefs.followed) t.key: t,
    };
    final needle = foldGreek(_query);
    return [
      for (final t in all.values)
        if (foldGreek(t.name).contains(needle) &&
            t.termIds.keys.any(prefs.isSourceEnabled))
          t,
    ];
  }

  @override
  Widget build(BuildContext context) {
    final results = _results;
    final loading = _loading;
    final text = Theme.of(context).textTheme;
    return Scaffold(
      body: SafeArea(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(20, 16, 20, 8),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  const ScreenTitle('Sections'),
                  const SizedBox(height: 14),
                  SearchField(
                    controller: _controller,
                    hint: 'Search topics and stories',
                    onChanged: _onChanged,
                    onSubmitted: _search,
                    onClear: _query.isEmpty
                        ? null
                        : () {
                            _controller.clear();
                            _onChanged('');
                          },
                  ),
                ],
              ),
            ),
            Expanded(
              child: ListenableBuilder(
                listenable: widget.services.prefs,
                builder: (context, _) {
                  final topics = _visible();
                  return ListView(
                    padding: const EdgeInsets.fromLTRB(20, 4, 20, 20),
                    children: [
                      if (_query.isEmpty)
                        Padding(
                          padding: const EdgeInsets.only(bottom: 8),
                          child: Text(
                            'What you follow shapes your For You feed.',
                            style: text.bodySmall,
                          ),
                        ),
                      for (final topic in topics)
                        TopicRow(services: widget.services, topic: topic),
                      if (results != null && loading != null)
                        _StoryResults(
                          key: ObjectKey(results),
                          query: _query,
                          repository: results,
                          loading: loading,
                          services: widget.services,
                        )
                      else if (_query.isNotEmpty)
                        Padding(
                          padding: const EdgeInsets.symmetric(vertical: 20),
                          child: Center(
                            child: PillButton(
                              label: 'Search stories',
                              icon: Icons.search,
                              onPressed: () {
                                FocusScope.of(context).unfocus();
                                _search(_controller.text);
                              },
                            ),
                          ),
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
}

/// A topic in the Sections list: name, the icons of its sites, and Follow or
/// Following. The row opens the topic's feed.
class TopicRow extends StatelessWidget {
  const TopicRow({super.key, required this.services, required this.topic});

  final Services services;
  final MergedTopic topic;

  @override
  Widget build(BuildContext context) {
    final prefs = services.prefs;
    final following = prefs.isFollowed(topic.key);
    final sites = {for (final s in services.enabledSources) s.id: s};
    return InkWell(
      onTap: () => Navigator.of(context).push(
        MaterialPageRoute<void>(
          builder: (_) => TopicFeedScreen(services: services, topic: topic),
        ),
      ),
      child: Container(
        constraints: const BoxConstraints(minHeight: 64),
        padding: const EdgeInsets.symmetric(vertical: 8),
        decoration: BoxDecoration(
          border: Border(
            bottom: BorderSide(
              color: Theme.of(context).colorScheme.outlineVariant,
            ),
          ),
        ),
        child: Row(
          children: [
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    topic.label,
                    style: Theme.of(context)
                        .textTheme
                        .titleMedium
                        ?.copyWith(fontSize: 16),
                  ),
                  const SizedBox(height: 6),
                  Row(
                    children: [
                      for (final id in topic.termIds.keys)
                        if (sites[id] case final source?)
                          Padding(
                            padding: const EdgeInsets.only(right: 4),
                            child: Semantics(
                              label: source.name,
                              child: SourceMark(source, size: 18),
                            ),
                          ),
                    ],
                  ),
                ],
              ),
            ),
            const SizedBox(width: 12),
            PillButton(
              label: following ? '✓ Following' : 'Follow',
              filled: !following,
              onPressed: () => following
                  ? prefs.unfollow(topic.key)
                  : prefs.follow(topic),
            ),
          ],
        ),
      ),
    );
  }
}

/// The stories a submitted search found, under the matching topics.
class _StoryResults extends StatefulWidget {
  const _StoryResults({
    super.key,
    required this.query,
    required this.repository,
    required this.loading,
    required this.services,
  });

  final String query;
  final FeedRepository repository;
  final Future<void> loading;
  final Services services;

  @override
  State<_StoryResults> createState() => _StoryResultsState();
}

class _StoryResultsState extends State<_StoryResults> {
  var _loadingMore = false;

  Future<void> _more() async {
    setState(() => _loadingMore = true);
    await widget.repository.loadMore();
    if (mounted) setState(() => _loadingMore = false);
  }

  void _open(Article article) => Navigator.of(context).push(
        MaterialPageRoute<void>(
          builder: (_) =>
              ReaderScreen(article: article, services: widget.services),
        ),
      );

  @override
  Widget build(BuildContext context) {
    return FutureBuilder<void>(
      future: widget.loading,
      builder: (context, snapshot) {
        if (snapshot.connectionState != ConnectionState.done) {
          return const Padding(
            padding: EdgeInsets.all(32),
            child: Center(child: CircularProgressIndicator()),
          );
        }
        final repo = widget.repository;
        final stories = repo.items;
        return Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            const SectionLabel(
              'Stories',
              padding: EdgeInsets.fromLTRB(0, 22, 0, 8),
            ),
            if (stories.isEmpty)
              Padding(
                padding: const EdgeInsets.symmetric(vertical: 8),
                child: Text(
                  repo.errors.isNotEmpty
                      ? 'Couldn’t search: ${repo.errors.values.first}'
                      : 'No stories for “${widget.query}”',
                  style: Theme.of(context).textTheme.bodySmall,
                ),
              ),
            for (final article in stories) ...[
              Divider(
                height: 1,
                color: Theme.of(context).colorScheme.outlineVariant,
              ),
              StoryRow(article: article, onTap: () => _open(article)),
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
  }
}
