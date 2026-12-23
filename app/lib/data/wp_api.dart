import 'dart:convert';

import 'package:http/http.dart' as http;

import '../sources.dart';
import 'models.dart';

/// A request to one site failed; the feed keeps going with the other sites.
class WpApiException implements Exception {
  WpApiException(this.source, this.message, [this.cause]);

  final Source source;

  /// Shown to the reader, so in Greek.
  final String message;

  /// Technical detail for the log.
  final Object? cause;

  @override
  String toString() => 'WpApiException(${source.id}): $message ${cause ?? ''}';
}

/// The WordPress REST calls the app makes, as documented in
/// wordpress/mediahub-bridge/README.md.
class WpApi {
  WpApi(this._client, {this.timeout = const Duration(seconds: 45)});

  final http.Client _client;
  final Duration timeout;

  static const _listFields =
      'id,date_gmt,link,title,excerpt,categories,tags,mediahub';
  static const _postFields =
      'id,date_gmt,link,title,excerpt,content,categories,tags,mediahub';

  /// Newest posts first. `offset` rather than `page` so the first, smaller
  /// fetch and the later, larger ones never skip or repeat a post. With
  /// [mostViewedSince], the most viewed posts published since then come first;
  /// a site whose bridge is older than 0.2.0 still answers newest first.
  Future<List<Article>> posts(
    Source source, {
    int offset = 0,
    int perPage = 20,
    List<int> categories = const [],
    List<int> tags = const [],
    String? search,
    DateTime? mostViewedSince,
  }) async {
    final query = <String, String>{
      'per_page': '$perPage',
      'offset': '$offset',
      '_fields': _fields(
        source,
        mostViewedSince == null ? _listFields : '$_listFields,views',
      ),
    };
    if (mostViewedSince != null) {
      query['mediahub_sort'] = 'views';
      query['after'] = mostViewedSince.toUtc().toIso8601String();
    }
    if (categories.isNotEmpty) query['categories'] = categories.join(',');
    if (tags.isNotEmpty) query['tags'] = tags.join(',');
    if (search != null && search.isNotEmpty) query['search'] = search;
    if (!source.hasBridge) query['_embed'] = 'wp:featuredmedia';
    final body = await _get(source, 'posts', query);
    if (body is! List) {
      throw WpApiException(
        source,
        _unreadable(source),
        'Expected a list of posts',
      );
    }
    return [
      for (final item in body)
        Article.fromJson(item as Map<String, dynamic>, source),
    ];
  }

  /// One post with its full HTML body.
  Future<Article> post(Source source, int id) async {
    final query = <String, String>{'_fields': _fields(source, _postFields)};
    if (!source.hasBridge) query['_embed'] = 'wp:featuredmedia';
    final body = await _get(source, 'posts/$id', query);
    if (body is! Map<String, dynamic>) {
      throw WpApiException(source, 'Το άρθρο δεν βρέθηκε.', 'Post $id');
    }
    return Article.fromJson(body, source);
  }

  /// Categories or tags with the most posts first.
  Future<List<Topic>> terms(
    Source source, {
    required bool tags,
    int perPage = 30,
  }) async {
    final body = await _get(source, tags ? 'tags' : 'categories', {
      'orderby': 'count',
      'order': 'desc',
      'per_page': '$perPage',
      '_fields': 'id,name,slug,count',
    });
    if (body is! List) {
      throw WpApiException(
        source,
        _unreadable(source),
        'Expected a list of terms',
      );
    }
    return [for (final t in body) Topic.fromJson(t as Map<String, dynamic>)];
  }

  // WordPress only fills `_embedded` when `_links` is also requested.
  String _fields(Source source, String fields) =>
      source.hasBridge ? fields : '$fields,_links,_embedded';

  static String _unreadable(Source source) =>
      'Το ${source.name} έστειλε απάντηση που δεν διαβάζεται.';

  Future<Object?> _get(
    Source source,
    String path,
    Map<String, String> query,
  ) async {
    final uri = source.baseUrl.replace(
      path: '${source.baseUrl.path}/wp-json/wp/v2/$path',
      queryParameters: query,
    );
    final http.Response response;
    try {
      response = await _client
          .get(uri, headers: const {'Accept': 'application/json'})
          .timeout(timeout);
    } catch (e) {
      throw WpApiException(
        source,
        'Δεν έγινε σύνδεση με το ${source.name}. Έλεγξε το internet και '
        'δοκίμασε ξανά.',
        e,
      );
    }
    if (response.statusCode != 200) {
      throw WpApiException(
        source,
        'Το ${source.name} απάντησε με σφάλμα (HTTP ${response.statusCode}).',
        path,
      );
    }
    try {
      return jsonDecode(utf8.decode(response.bodyBytes));
    } on FormatException {
      throw WpApiException(source, _unreadable(source), 'Bad JSON for $path');
    }
  }
}
