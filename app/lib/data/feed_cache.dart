import 'dart:convert';

import 'package:shared_preferences/shared_preferences.dart';

import '../sources.dart';
import 'models.dart';

/// The last For You feed that loaded, kept on the device so the app still
/// opens with stories when no site can be reached.
class FeedCache {
  FeedCache(this._store, this._sources);

  static const _key = 'last_feed';

  final SharedPreferences _store;
  final List<Source> _sources;

  List<Article> load() {
    final raw = _store.getString(_key);
    return raw == null ? [] : decodeArticles(jsonDecode(raw), _sources);
  }

  Future<void> save(List<Article> items) =>
      _store.setString(_key, jsonEncode(encodeArticles(items)));
}
