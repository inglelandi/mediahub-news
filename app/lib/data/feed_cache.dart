import 'dart:convert';

import 'package:shared_preferences/shared_preferences.dart';

import '../sources.dart';
import 'feed_repository.dart' show FeedSort;
import 'models.dart';

/// The last home feed that loaded in each order, kept on the device so the app still
/// opens with stories when no site can be reached.
class FeedCache {
  FeedCache(this._store, this._sources);

  static String _key(FeedSort sort) =>
      sort == FeedSort.relevant ? 'last_feed' : 'last_feed_${sort.name}';

  final SharedPreferences _store;
  final List<Source> _sources;

  List<Article> load([FeedSort sort = FeedSort.relevant]) {
    final raw = _store.getString(_key(sort));
    return raw == null ? [] : decodeArticles(jsonDecode(raw), _sources);
  }

  Future<void> save(
    List<Article> items, [
    FeedSort sort = FeedSort.relevant,
  ]) =>
      _store.setString(_key(sort), jsonEncode(encodeArticles(items)));
}
