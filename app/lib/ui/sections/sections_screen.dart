import 'package:material_ui/material_ui.dart';

import '../../data/feed_repository.dart';
import '../../data/models.dart';
import '../../data/preferences.dart';
import '../../data/sections.dart';
import '../../data/topics.dart';
import '../../services.dart';
import '../../sources.dart';
import '../following/topic_feed_screen.dart';
import '../kit.dart';
import '../onboarding/topic_picker_screen.dart';
import '../reader/reader_screen.dart';

/// The canvas's "Ενότητες" tab: a search field over the ten sections, each
/// with the icons of its sites and a Follow button, then whatever else the
/// reader follows, as a list or as boxes with photos. Typing filters all topics; submitting also searches the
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
                  ScreenTitle(
                    'Ενότητες',
                    trailing: _ViewSwitch(prefs: widget.services.prefs),
                  ),
                  const SizedBox(height: 14),
                  SearchField(
                    controller: _controller,
                    hint: 'Αναζήτηση θέματος ή άρθρου',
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
                  // Slivers, so only the boxes near the screen load a photo.
                  return CustomScrollView(
                    slivers: [
                      if (_query.isEmpty)
                        SliverPadding(
                          padding: const EdgeInsets.fromLTRB(20, 4, 20, 8),
                          sliver: SliverToBoxAdapter(
                            child: Text(
                              'Ό,τι ακολουθείς διαμορφώνει τη ροή στην Αρχική.',
                              style: text.bodySmall,
                            ),
                          ),
                        ),
                      SliverPadding(
                        padding: const EdgeInsets.symmetric(horizontal: 20),
                        sliver: widget.services.prefs.sectionsAsBoxes
                            ? SliverGrid.builder(
                                gridDelegate:
                                    const SliverGridDelegateWithFixedCrossAxisCount(
                                  crossAxisCount: 2,
                                  mainAxisSpacing: 12,
                                  crossAxisSpacing: 12,
                                  childAspectRatio: 1.35,
                                ),
                                itemCount: topics.length,
                                itemBuilder: (context, i) => TopicBox(
                                  key: ValueKey(topics[i].key),
                                  services: widget.services,
                                  topic: topics[i],
                                ),
                              )
                            : SliverList.builder(
                                itemCount: topics.length,
                                itemBuilder: (context, i) => TopicRow(
                                  key: ValueKey(topics[i].key),
                                  services: widget.services,
                                  topic: topics[i],
                                ),
                              ),
                      ),
                      SliverPadding(
                        padding: const EdgeInsets.fromLTRB(20, 0, 20, 20),
                        sliver: SliverToBoxAdapter(
                          child: results != null && loading != null
                              ? _StoryResults(
                                  key: ObjectKey(results),
                                  query: _query,
                                  repository: results,
                                  loading: loading,
                                  services: widget.services,
                                )
                              : _query.isEmpty
                                  ? null
                                  : Padding(
                                      padding: const EdgeInsets.symmetric(
                                        vertical: 20,
                                      ),
                                      child: Center(
                                        child: PillButton(
                                          label: 'Αναζήτηση στα άρθρα',
                                          icon: Icons.search,
                                          onPressed: () {
                                            FocusScope.of(context).unfocus();
                                            _search(_controller.text);
                                          },
                                        ),
                                      ),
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

/// List or boxes: two icons on the soft fill, the chosen one raised.
class _ViewSwitch extends StatelessWidget {
  const _ViewSwitch({required this.prefs});

  final Prefs prefs;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return ListenableBuilder(
      listenable: prefs,
      builder: (context, _) => Container(
        padding: const EdgeInsets.symmetric(horizontal: 4),
        decoration: BoxDecoration(
          color: scheme.surfaceContainer,
          borderRadius: BorderRadius.circular(12),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            for (final (boxes, icon, label) in const [
              (false, Icons.view_list, 'Προβολή σε λίστα'),
              (true, Icons.grid_view, 'Προβολή σε πλαίσια'),
            ])
              IconButton(
                tooltip: label,
                isSelected: prefs.sectionsAsBoxes == boxes,
                icon: Icon(icon, size: 20),
                style: IconButton.styleFrom(
                  foregroundColor: prefs.sectionsAsBoxes == boxes
                      ? scheme.onSurface
                      : scheme.outline,
                  backgroundColor: prefs.sectionsAsBoxes == boxes
                      ? scheme.surfaceContainerHighest
                      : Colors.transparent,
                  fixedSize: const Size(40, 36),
                  minimumSize: const Size(40, 36),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(9),
                  ),
                ),
                onPressed: () => prefs.setSectionsAsBoxes(boxes),
              ),
          ],
        ),
      ),
    );
  }
}

void _openTopic(BuildContext context, Services services, MergedTopic topic) =>
    Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => TopicFeedScreen(services: services, topic: topic),
      ),
    );

/// The topic's sites that the reader left on, in the topic's own order.
List<Source> _sitesOf(MergedTopic topic, Services services) {
  final on = {for (final s in services.enabledSources) s.id: s};
  return [for (final id in topic.termIds.keys) ?on[id]];
}

Future<void> _toggleFollow(Prefs prefs, MergedTopic topic) =>
    prefs.isFollowed(topic.key)
        ? prefs.unfollow(topic.key)
        : prefs.follow(topic);

/// A topic as a box: its newest photo, name, favicons and a Follow button.
class TopicBox extends StatelessWidget {
  const TopicBox({super.key, required this.services, required this.topic});

  final Services services;
  final MergedTopic topic;

  @override
  Widget build(BuildContext context) {
    return TopicTile(
      topic: topic,
      image: services.topics.latestImage(topic),
      sources: _sitesOf(topic, services),
      selected: services.prefs.isFollowed(topic.key),
      onFollow: () => _toggleFollow(services.prefs, topic),
      onTap: () => _openTopic(context, services, topic),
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
    return InkWell(
      onTap: () => _openTopic(context, services, topic),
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
                  SourceMarks(_sitesOf(topic, services)),
                ],
              ),
            ),
            const SizedBox(width: 12),
            PillButton(
              label: following ? '✓ Ακολουθείς' : 'Ακολούθησε',
              filled: !following,
              onPressed: () => _toggleFollow(prefs, topic),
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
              'Άρθρα',
              padding: EdgeInsets.fromLTRB(0, 22, 0, 8),
            ),
            if (stories.isEmpty)
              Padding(
                padding: const EdgeInsets.symmetric(vertical: 8),
                child: Text(
                  repo.errors.isNotEmpty
                      ? 'Η αναζήτηση απέτυχε. ${repo.errors.values.first}'
                      : 'Κανένα άρθρο για «${widget.query}»',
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
                      : PillButton(label: 'Περισσότερα', onPressed: _more),
                ),
              ),
          ],
        );
      },
    );
  }
}
