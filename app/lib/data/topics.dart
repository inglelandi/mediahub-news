import '../sources.dart';
import 'models.dart';
import 'sections.dart';
import 'wp_api.dart';

enum TopicKind { category, tag }

/// Key under which the same category or tag name on different sites merges.
String topicKey(TopicKind kind, String name) =>
    '${kind.name}:${name.trim().toLowerCase()}';

// shortcut: the four sites use categories as layout helpers (sliders,
// featured blocks, "news"); hide those by name until the plugin grows an
// editor-set "show as topic" flag.
final _blockedNames = RegExp(
  r'slider|featured|homepage|must.?read|vipnews|special|uncategori|'
  r'κάτω από|επιλογή συντακτών|all connected|^news$|^νέα$',
  caseSensitive: false,
);

bool isBlockedTopic(String name) => _blockedNames.hasMatch(name.trim());

/// A category or tag as the app sees it: one name, present on one or more
/// sites, each with its own term id.
class MergedTopic {
  const MergedTopic({
    required this.kind,
    required this.name,
    required this.termIds,
    this.count = 0,
  });

  final TopicKind kind;
  final String name;

  /// Site id to the term ids on that site: one for a merged name, several for
  /// a curated section (sections.dart).
  final Map<String, List<int>> termIds;

  /// Total posts across the sites that have it.
  final int count;

  String get key => topicKey(kind, name);
  int get siteCount => termIds.length;
  String get label => kind == TopicKind.tag ? '#$name' : name;

  Map<String, dynamic> toJson() => {
        'kind': kind.name,
        'name': name,
        'termIds': termIds,
        'count': count,
      };

  factory MergedTopic.fromJson(Map<String, dynamic> json) => MergedTopic(
        kind: TopicKind.values.byName(json['kind'] as String),
        name: json['name'] as String,
        termIds: {
          for (final e in (json['termIds'] as Map).entries)
            // One number per site until 2026-12-22, a list since.
            e.key as String: switch (e.value) {
              final List<dynamic> ids => [
                  for (final id in ids) (id as num).toInt(),
                ],
              final id => [(id as num).toInt()],
            },
        },
        count: (json['count'] as num?)?.toInt() ?? 0,
      );
}

/// Merges per-site term lists by name, drops layout helpers, and orders
/// categories first, then topics shared by more sites, then by post count.
List<MergedTopic> mergeTopics(Map<String, Map<TopicKind, List<Topic>>> perSite) {
  final ids = <String, Map<String, List<int>>>{};
  final counts = <String, int>{};
  final names = <String, String>{};
  final kinds = <String, TopicKind>{};
  for (final site in perSite.entries) {
    for (final kind in site.value.entries) {
      for (final topic in kind.value) {
        if (topic.name.isEmpty || isBlockedTopic(topic.name)) continue;
        final key = topicKey(kind.key, topic.name);
        ids.putIfAbsent(key, () => {})[site.key] = [topic.id];
        counts[key] = (counts[key] ?? 0) + topic.count;
        names.putIfAbsent(key, () => topic.name);
        kinds[key] = kind.key;
      }
    }
  }
  // A tag that shares its name with a category would show twice; keep the
  // category.
  final categoryNames = {
    for (final key in ids.keys)
      if (kinds[key] == TopicKind.category) names[key]!.trim().toLowerCase(),
  };
  final merged = [
    for (final key in ids.keys)
      if (kinds[key] == TopicKind.category ||
          !categoryNames.contains(names[key]!.trim().toLowerCase()))
        MergedTopic(
          kind: kinds[key]!,
          name: names[key]!,
          termIds: ids[key]!,
          count: counts[key]!,
        ),
  ]..sort((a, b) {
      // Categories are the sites' sections, so they lead; then topics shared
      // by more sites; then the busiest.
      final byKind = a.kind.index.compareTo(b.kind.index);
      if (byKind != 0) return byKind;
      final bySites = b.siteCount.compareTo(a.siteCount);
      return bySites != 0 ? bySites : b.count.compareTo(a.count);
    });
  return merged;
}

/// The curated sections first, then the popular topics of all sites, loaded
/// once per app run.
class TopicRepository {
  TopicRepository(this._api, this._sources);

  final WpApi _api;
  final List<Source> _sources;
  List<MergedTopic>? _cache;
  final _images = <String, Future<Uri?>>{};

  Future<List<MergedTopic>> popular({bool refresh = false}) async {
    final cached = _cache;
    if (cached != null && !refresh) return cached;
    final perSite = <String, Map<TopicKind, List<Topic>>>{};
    await Future.wait(_sources.map((source) async {
      perSite[source.id] = {
        TopicKind.category:
            await _orEmpty(() => _api.terms(source, tags: false)),
        TopicKind.tag:
            await _orEmpty(() => _api.terms(source, tags: true, perPage: 50)),
      };
    }));
    final siteIds = {for (final s in _sources) s.id};
    final curated = [
      for (final s in sections)
        if (s.termIds.keys.any(siteIds.contains)) s,
    ];
    final keys = {for (final s in curated) s.key};
    return _cache = [
      ...curated,
      // A section replaces the plain category of the same name.
      for (final t in mergeTopics(perSite))
        if (!keys.contains(t.key)) t,
    ];
  }

  /// The merged topic for a card's category or tag when it is among the
  /// popular ones; otherwise a topic that exists on that one site only.
  MergedTopic resolve(TopicKind kind, Topic topic, Source source) {
    final key = topicKey(kind, topic.name);
    for (final t in _cache ?? const <MergedTopic>[]) {
      if (t.key == key) return t;
    }
    return MergedTopic(kind: kind, name: topic.name, termIds: {
      source.id: [topic.id],
    });
  }

  /// The featured image of the topic's newest post, for its tile; null when
  /// no site has one. Fetched once per topic per app run.
  Future<Uri?> latestImage(MergedTopic topic) =>
      _images.putIfAbsent(topic.key, () => _loadImage(topic));

  Future<Uri?> _loadImage(MergedTopic topic) async {
    for (final source in _sources) {
      final ids = topic.termIds[source.id];
      if (ids == null) continue;
      try {
        final posts = await _api.posts(
          source,
          perPage: 1,
          categories: topic.kind == TopicKind.category ? ids : const [],
          tags: topic.kind == TopicKind.tag ? ids : const [],
        );
        final url = posts.firstOrNull?.imageUrl;
        if (url != null) return url;
      } on WpApiException {
        // Try the next site.
      }
    }
    return null;
  }

  Future<List<Topic>> _orEmpty(Future<List<Topic>> Function() load) async {
    try {
      return await load();
    } on WpApiException {
      return const [];
    }
  }
}
