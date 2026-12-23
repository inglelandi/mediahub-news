import '../sources.dart';

/// A WordPress category or tag.
class Topic {
  const Topic({
    required this.id,
    required this.name,
    required this.slug,
    this.count = 0,
  });

  final int id;
  final String name;
  final String slug;

  /// Posts in this term on its site; 0 when the response did not include it.
  final int count;

  factory Topic.fromJson(Map<String, dynamic> json) => Topic(
        id: (json['id'] as num?)?.toInt() ?? 0,
        name: stripHtml(json['name'] as String? ?? ''),
        slug: json['slug'] as String? ?? '',
        count: (json['count'] as num?)?.toInt() ?? 0,
      );

  Map<String, dynamic> toJson() =>
      {'id': id, 'name': name, 'slug': slug, 'count': count};
}

/// One post from one site, ready to draw as a card or read in full.
class Article {
  const Article({
    required this.id,
    required this.source,
    required this.date,
    required this.link,
    required this.title,
    required this.excerpt,
    this.imageUrl,
    this.imageWidth,
    this.imageHeight,
    this.authorName,
    this.categoryIds = const [],
    this.tagIds = const [],
    this.categories = const [],
    this.tags = const [],
    this.views = 0,
    this.bodyHtml,
  });

  final int id;
  final Source source;
  final DateTime date;
  final Uri link;
  final String title;
  final String excerpt;
  final Uri? imageUrl;
  final int? imageWidth;
  final int? imageHeight;
  final String? authorName;
  final List<int> categoryIds;
  final List<int> tagIds;
  final List<Topic> categories;
  final List<Topic> tags;

  /// Views on the site; 0 when the response did not include them.
  final int views;

  /// Full article HTML; null in feed lists, present after `WpApi.post`.
  final String? bodyHtml;

  String get key => '${source.id}:$id';
  bool get hasImage => imageUrl != null;

  double get imageAspect {
    final w = imageWidth;
    final h = imageHeight;
    if (w == null || h == null || h <= 0) return 16 / 9;
    return w / h;
  }

  factory Article.fromJson(Map<String, dynamic> json, Source source) {
    final bridge = json['mediahub'] as Map<String, dynamic>?;
    final image =
        bridge?['image'] as Map<String, dynamic>? ?? _embeddedImage(json);
    final imageUrl = image?['url'] as String?;
    final author = bridge?['author_name'] as String?;
    return Article(
      id: (json['id'] as num?)?.toInt() ?? 0,
      source: source,
      date: _parseDate(json),
      link: Uri.tryParse(json['link'] as String? ?? '') ?? source.baseUrl,
      title: stripHtml(_rendered(json['title'])),
      excerpt: stripHtml(_rendered(json['excerpt'])),
      imageUrl: imageUrl == null ? null : Uri.tryParse(imageUrl),
      imageWidth: (image?['width'] as num?)?.toInt(),
      imageHeight: (image?['height'] as num?)?.toInt(),
      authorName: (author == null || author.isEmpty) ? null : author,
      categoryIds: _ints(json['categories']),
      tagIds: _ints(json['tags']),
      categories: _topics(bridge?['categories']),
      tags: _topics(bridge?['tags']),
      views: (json['views'] as num?)?.toInt() ?? 0,
      bodyHtml: json['content'] == null ? null : _rendered(json['content']),
    );
  }

  /// The WordPress shape `fromJson` reads, with the site id added, so stored
  /// articles reload through the same path as live ones.
  Map<String, dynamic> toJson() => {
        'source': source.id,
        'id': id,
        'date_gmt': date.toUtc().toIso8601String().replaceFirst('Z', ''),
        'link': link.toString(),
        'title': {'rendered': title},
        'excerpt': {'rendered': excerpt},
        if (bodyHtml != null) 'content': {'rendered': bodyHtml},
        'categories': categoryIds,
        'tags': tagIds,
        'mediahub': {
          'image': imageUrl == null
              ? null
              : {
                  'url': imageUrl.toString(),
                  'width': imageWidth,
                  'height': imageHeight,
                },
          'author_name': authorName ?? '',
          'categories': [for (final c in categories) c.toJson()],
          'tags': [for (final t in tags) t.toJson()],
        },
      };

  static String _rendered(Object? field) =>
      (field as Map<String, dynamic>?)?['rendered'] as String? ?? '';

  static List<int> _ints(Object? list) =>
      list is List ? [for (final v in list) (v as num).toInt()] : const [];

  static List<Topic> _topics(Object? list) => list is List
      ? [for (final t in list) Topic.fromJson(t as Map<String, dynamic>)]
      : const [];

  /// WordPress gives `date_gmt` without an offset; `date` is site-local.
  static DateTime _parseDate(Map<String, dynamic> json) {
    final gmt = json['date_gmt'] as String?;
    if (gmt != null) {
      final parsed = DateTime.tryParse('${gmt}Z');
      if (parsed != null) return parsed;
    }
    return DateTime.tryParse(json['date'] as String? ?? '') ??
        DateTime.fromMillisecondsSinceEpoch(0, isUtc: true);
  }

  /// Featured image from `_embed=wp:featuredmedia`, used when a site has no
  /// bridge plugin. Prefers the 768 px `medium_large` size like the plugin.
  static Map<String, dynamic>? _embeddedImage(Map<String, dynamic> json) {
    final embedded = json['_embedded'] as Map<String, dynamic>?;
    final media = embedded?['wp:featuredmedia'];
    if (media is! List || media.isEmpty || media.first is! Map) return null;
    final first = media.first as Map<String, dynamic>;
    final details = first['media_details'] as Map<String, dynamic>?;
    final sizes = details?['sizes'] as Map<String, dynamic>?;
    final pick = sizes?['medium_large'] ?? sizes?['large'] ?? sizes?['full'];
    if (pick is Map<String, dynamic> && pick['source_url'] is String) {
      return {
        'url': pick['source_url'],
        'width': pick['width'],
        'height': pick['height'],
      };
    }
    final url = first['source_url'];
    return url is String ? {'url': url} : null;
  }
}

/// Articles as JSON and back. The site travels as its id, and articles from a
/// site the app no longer lists are dropped.
List<Map<String, dynamic>> encodeArticles(Iterable<Article> articles) =>
    [for (final a in articles) a.toJson()];

List<Article> decodeArticles(Object? json, List<Source> sources) {
  if (json is! List) return [];
  final bySite = {for (final s in sources) s.id: s};
  return [
    for (final item in json)
      if (item is Map<String, dynamic>)
        if (bySite[item['source']] case final source?)
          Article.fromJson(item, source),
  ];
}

final _tagPattern = RegExp(r'<[^>]+>');
final _entityPattern = RegExp(r'&(#x?[0-9a-fA-F]+|[a-zA-Z]+);');
final _spaces = RegExp(r'\s+');
const _namedEntities = <String, String>{
  'amp': '&',
  'lt': '<',
  'gt': '>',
  'quot': '"',
  'apos': "'",
  'nbsp': ' ',
  'hellip': '…',
  'ndash': '–',
  'mdash': '—',
  'lsquo': '‘',
  'rsquo': '’',
  'ldquo': '“',
  'rdquo': '”',
  'laquo': '«',
  'raquo': '»',
  'copy': '©',
  'reg': '®',
  'trade': '™',
  'euro': '€',
};

/// Turns WordPress `rendered` HTML into one line of plain text: tags removed,
/// entities decoded, the `[...]` excerpt marker reduced to an ellipsis.
String stripHtml(String html) {
  var text = html.replaceAll(_tagPattern, ' ');
  text = text.replaceAllMapped(_entityPattern, (m) {
    final entity = m[1]!;
    if (entity.startsWith('#x') || entity.startsWith('#X')) {
      final code = int.tryParse(entity.substring(2), radix: 16);
      return code == null ? m[0]! : String.fromCharCode(code);
    }
    if (entity.startsWith('#')) {
      final code = int.tryParse(entity.substring(1));
      return code == null ? m[0]! : String.fromCharCode(code);
    }
    return _namedEntities[entity] ?? m[0]!;
  });
  return text
      .replaceAll(_spaces, ' ')
      .replaceAll('[…]', '…')
      .replaceAll(' …', '…')
      .trim();
}
