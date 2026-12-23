import 'dart:math' as math;

import '../sources.dart';
import 'feed_cache.dart';
import 'models.dart';
import 'topics.dart';
import 'wp_api.dart';

/// The orders the home feed offers, with the label of each.
enum FeedSort {
  /// Recency x relevance to the followed topics.
  relevant('Για σένα'),

  /// Most viewed on the sites over the last [FeedRepository.popularWindow].
  popular('Δημοφιλή'),
  newest('Νεότερα');

  const FeedSort(this.label);

  final String label;
}

/// What a feed shows: the personalised For You feed, one topic, or search
/// results.
class FeedQuery {
  const FeedQuery.forYou(this.followed, {this.sort = FeedSort.relevant})
      : topic = null,
        search = null;
  const FeedQuery.topic(MergedTopic this.topic)
      : followed = const [],
        sort = FeedSort.relevant,
        search = null;
  const FeedQuery.search(String this.search)
      : followed = const [],
        sort = FeedSort.relevant,
        topic = null;

  final List<MergedTopic> followed;
  final MergedTopic? topic;
  final String? search;
  final FeedSort sort;

  bool get isForYou => topic == null && search == null;
}

/// One paged request shape against one site.
class _Stream {
  _Stream(
    this.source, {
    this.categories = const [],
    this.tags = const [],
    this.search,
  });

  final Source source;
  final List<int> categories;
  final List<int> tags;
  final String? search;
  int offset = 0;
  bool exhausted = false;

  /// The article that ranks last in the latest batch, when the feed has a
  /// strict order; null when the last request failed.
  Article? last;
}

/// Merges posts from several sites into one list, batch by batch. Flipboard
/// fetches 10 items first and 20 per load after that; the same numbers are
/// used here per stream. For You ranks by recency x relevance to the followed
/// topics (docs/flipboard-reference.md section 10); a topic feed is newest
/// first. The other two [FeedSort]s keep a strict order across the sites.
class FeedRepository {
  FeedRepository(
    this._api,
    List<Source> sources,
    this.query, {
    this.firstPageSize = 10,
    this.pageSize = 20,
    DateTime Function()? clock,
    this._cache,
  })  : _clock = clock ?? DateTime.now,
        _streams = _buildStreams(sources, query);

  final WpApi _api;
  final FeedQuery query;
  final int firstPageSize;
  final int pageSize;
  final DateTime Function() _clock;
  final List<_Stream> _streams;
  final FeedCache? _cache;

  /// Older stories would otherwise fill the most-viewed feed for good.
  static const popularWindow = Duration(days: 7);

  final List<Article> _items = [];

  /// Loaded, but a site may still have something that ranks above them.
  final List<Article> _held = [];
  DateTime? _popularSince;
  final Set<String> _seenLinks = {};
  final Map<String, String> _errors = {};
  bool _loading = false;
  bool _fromCache = false;

  List<Article> get items => List.unmodifiable(_items);

  /// Last error per source id; empty when every site answered.
  Map<String, String> get errors => Map.unmodifiable(_errors);

  bool get hasMore => _held.isNotEmpty || _streams.any((s) => !s.exhausted);
  bool get isLoading => _loading;

  /// True when the items are the stored feed because no site answered.
  bool get fromCache => _fromCache;

  static List<_Stream> _buildStreams(List<Source> sources, FeedQuery query) {
    final search = query.search;
    if (search != null) {
      return [for (final source in sources) _Stream(source, search: search)];
    }
    final topic = query.topic;
    final streams = <_Stream>[];
    for (final source in sources) {
      if (topic != null) {
        final ids = topic.termIds[source.id];
        if (ids == null) continue;
        streams.add(topic.kind == TopicKind.category
            ? _Stream(source, categories: ids)
            : _Stream(source, tags: ids));
        continue;
      }
      streams.add(_Stream(source));
      // The other orders ignore what is followed, and this stream has it all.
      if (query.sort != FeedSort.relevant) continue;
      final categories = <int>{};
      final tags = <int>{};
      for (final followed in query.followed) {
        final ids = followed.termIds[source.id];
        if (ids == null) continue;
        (followed.kind == TopicKind.category ? categories : tags).addAll(ids);
      }
      if (categories.isNotEmpty) {
        streams.add(_Stream(source, categories: categories.toList()));
      }
      if (tags.isNotEmpty) streams.add(_Stream(source, tags: tags.toList()));
    }
    return streams;
  }

  /// Starts over: clears everything and loads the first batch.
  Future<void> refresh() async {
    _items.clear();
    _held.clear();
    _seenLinks.clear();
    _errors.clear();
    for (final s in _streams) {
      s.offset = 0;
      s.exhausted = false;
      s.last = null;
    }
    if (query.sort == FeedSort.popular) {
      // On the hour, so readers share the sites' cached responses, and fixed
      // until the next refresh, so the offsets stay valid.
      final since = _clock().toUtc().subtract(popularWindow);
      _popularSince =
          DateTime.utc(since.year, since.month, since.day, since.hour);
    }
    _fromCache = false;
    await _loadBatch(firstPageSize);
    final cache = _cache;
    if (cache == null) return;
    if (_items.isNotEmpty) {
      await cache.save(_items, query.sort);
    } else if (_errors.isNotEmpty) {
      // Nothing came through: show what loaded last time, and let the end
      // page's refresh retry rather than paging into the same failures.
      _items.addAll(cache.load(query.sort));
      _fromCache = _items.isNotEmpty;
      for (final s in _streams) {
        s.exhausted = true;
      }
    }
  }

  /// Loads the next batch from every stream that still has posts. Returns
  /// the articles that were added.
  Future<List<Article>> loadMore() => _loadBatch(pageSize);

  Future<List<Article>> _loadBatch(int perPage) async {
    if (_loading) return const [];
    _loading = true;
    try {
      if (query.sort != FeedSort.relevant) return await _loadInOrder(perPage);
      final pending = _streams.where((s) => !s.exhausted).toList();
      final results = await Future.wait(pending.map((s) => _fetch(s, perPage)));
      final batch = [
        for (final list in results)
          for (final article in list)
            if (_seenLinks.add(article.link.toString())) article,
      ];
      final followed = query.followed;
      if (followed.isEmpty) {
        batch.sort((a, b) => b.date.compareTo(a.date));
      } else {
        final now = _clock();
        batch.sort((a, b) => score(b, followed, now)
            .compareTo(score(a, followed, now)));
        if (_items.isEmpty && batch.isNotEmpty) {
          // The newest story always opens the feed.
          var newest = 0;
          for (var i = 1; i < batch.length; i++) {
            if (batch[i].date.isAfter(batch[newest].date)) newest = i;
          }
          batch.insert(0, batch.removeAt(newest));
        }
      }
      final spread = spreadSources(batch);
      _items.addAll(spread);
      return spread;
    } finally {
      _loading = false;
    }
  }

  /// Shows an article only once no site can still send one that ranks above
  /// it, so the order holds from page to page although one site posts eighty
  /// stories a day and another one.
  Future<List<Article>> _loadInOrder(int perPage) async {
    // A site with articles on hold has nothing to add before those are shown.
    final pending = _streams
        .where((s) => !s.exhausted && !_held.contains(s.last))
        .toList();
    final results = await Future.wait(pending.map((s) => _fetch(s, perPage)));
    for (var i = 0; i < pending.length; i++) {
      final list = results[i]..sort(_compare);
      pending[i].last = list.lastOrNull;
      _held.addAll(list.where((a) => _seenLinks.add(a.link.toString())));
    }
    _held.sort(_compare);
    final limits = [
      for (final s in _streams)
        if (!s.exhausted) ?s.last,
    ];
    final ready = _held
        .takeWhile((a) => limits.every((limit) => _compare(a, limit) <= 0))
        .toList();
    _held.removeRange(0, ready.length);
    _items.addAll(ready);
    return ready;
  }

  /// Most viewed or newest first; equal views fall back to newest.
  int _compare(Article a, Article b) {
    final byViews =
        query.sort == FeedSort.popular ? b.views.compareTo(a.views) : 0;
    return byViews != 0 ? byViews : b.date.compareTo(a.date);
  }

  /// recency x relevance: recency = 1 / (1 + ageHours / 12).
  static double score(
    Article a,
    List<MergedTopic> followed,
    DateTime now,
  ) {
    final ageHours = math.max(0, now.difference(a.date).inMinutes) / 60;
    return relevance(a, followed) / (1 + ageHours / 12);
  }

  /// 1, plus 1.0 per followed category or section and 0.5 per followed tag on
  /// the post, matched by term id or, on a site the topic has no id for, name.
  static double relevance(Article a, List<MergedTopic> followed) {
    var r = 1.0;
    for (final topic in followed) {
      final isCategory = topic.kind == TopicKind.category;
      final ids = topic.termIds[a.source.id] ?? const <int>[];
      final onPost = (isCategory ? a.categories : a.tags).any((t) =>
          ids.contains(t.id) || topicKey(topic.kind, t.name) == topic.key);
      if (onPost) r += isCategory ? 1 : 0.5;
    }
    return r;
  }

  /// Keeps the given order but lets no site take more than two consecutive
  /// slots, so the busiest site cannot fill the first pages on its own.
  static List<Article> spreadSources(List<Article> ordered) {
    final out = <Article>[];
    final pending = List<Article>.of(ordered);
    while (pending.isNotEmpty) {
      var pick = 0;
      if (out.length >= 2 &&
          out[out.length - 1].source.id == out[out.length - 2].source.id) {
        final repeated = out.last.source.id;
        final other = pending.indexWhere((a) => a.source.id != repeated);
        if (other >= 0) pick = other;
      }
      out.add(pending.removeAt(pick));
    }
    return out;
  }

  Future<List<Article>> _fetch(_Stream stream, int perPage) async {
    try {
      final list = await _api.posts(
        stream.source,
        offset: stream.offset,
        perPage: perPage,
        categories: stream.categories,
        tags: stream.tags,
        search: stream.search,
        mostViewedSince: _popularSince,
      );
      _errors.remove(stream.source.id);
      stream.offset += list.length;
      if (list.length < perPage) stream.exhausted = true;
      return list;
    } on WpApiException catch (e) {
      _errors[stream.source.id] = e.message;
      return [];
    }
  }
}
