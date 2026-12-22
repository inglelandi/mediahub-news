import 'dart:math' as math;

import '../sources.dart';
import 'feed_cache.dart';
import 'models.dart';
import 'topics.dart';
import 'wp_api.dart';

/// What a feed shows: the personalised For You feed, one topic, or search
/// results.
class FeedQuery {
  const FeedQuery.forYou(this.followed)
      : topic = null,
        search = null;
  const FeedQuery.topic(MergedTopic this.topic)
      : followed = const [],
        search = null;
  const FeedQuery.search(String this.search)
      : followed = const [],
        topic = null;

  final List<MergedTopic> followed;
  final MergedTopic? topic;
  final String? search;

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
}

/// Merges posts from several sites into one list, batch by batch. Flipboard
/// fetches 10 items first and 20 per load after that; the same numbers are
/// used here per stream. For You ranks by recency x relevance to the followed
/// topics (docs/flipboard-reference.md section 10); a topic feed is newest
/// first.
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

  final List<Article> _items = [];
  final Set<String> _seenLinks = {};
  final Map<String, String> _errors = {};
  bool _loading = false;
  bool _fromCache = false;

  List<Article> get items => List.unmodifiable(_items);

  /// Last error per source id; empty when every site answered.
  Map<String, String> get errors => Map.unmodifiable(_errors);

  bool get hasMore => _streams.any((s) => !s.exhausted);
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
    _seenLinks.clear();
    _errors.clear();
    for (final s in _streams) {
      s.offset = 0;
      s.exhausted = false;
    }
    _fromCache = false;
    await _loadBatch(firstPageSize);
    final cache = _cache;
    if (cache == null) return;
    if (_items.isNotEmpty) {
      await cache.save(_items);
    } else if (_errors.isNotEmpty) {
      // Nothing came through: show what loaded last time, and let the end
      // page's refresh retry rather than paging into the same failures.
      _items.addAll(cache.load());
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
      );
      _errors.remove(stream.source.id);
      stream.offset += list.length;
      if (list.length < perPage) stream.exhausted = true;
      return list;
    } on WpApiException catch (e) {
      _errors[stream.source.id] = e.message;
      return const [];
    }
  }
}
