import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:material_ui/material_ui.dart' show ThemeMode;
import 'package:shared_preferences/shared_preferences.dart';

import '../sources.dart';
import 'models.dart';
import 'topics.dart';

/// What the reader follows, saves and prefers, kept on the device. Notifies
/// on every change so the For You feed, Following and Saved can rebuild.
class Prefs extends ChangeNotifier {
  Prefs._(this._store, this._followed, this._bookmarks);

  static const _followedKey = 'followed_topics';
  static const _onboardedKey = 'onboarded';
  static const _bookmarksKey = 'bookmarks';
  static const _themeKey = 'theme_mode';

  final SharedPreferences _store;
  final List<MergedTopic> _followed;
  final List<Article> _bookmarks;

  static Future<Prefs> load(List<Source> sources) async {
    final store = await SharedPreferences.getInstance();
    final raw = store.getString(_followedKey);
    final followed = raw == null
        ? <MergedTopic>[]
        : [
            for (final item in jsonDecode(raw) as List)
              MergedTopic.fromJson(item as Map<String, dynamic>),
          ];
    final saved = store.getString(_bookmarksKey);
    final bookmarks = saved == null
        ? <Article>[]
        : decodeArticles(jsonDecode(saved), sources);
    return Prefs._(store, followed, bookmarks);
  }

  List<MergedTopic> get followed => List.unmodifiable(_followed);
  bool get onboarded => _store.getBool(_onboardedKey) ?? false;
  bool isFollowed(String key) => _followed.any((t) => t.key == key);

  Future<void> follow(MergedTopic topic) {
    if (isFollowed(topic.key)) return Future.value();
    _followed.add(topic);
    return _save();
  }

  Future<void> unfollow(String key) {
    _followed.removeWhere((t) => t.key == key);
    return _save();
  }

  Future<void> setFollowed(List<MergedTopic> topics) {
    _followed
      ..clear()
      ..addAll(topics);
    return _save();
  }

  Future<void> finishOnboarding() async {
    await _store.setBool(_onboardedKey, true);
    notifyListeners();
  }

  /// Saved stories, newest save first, with the body when it had loaded.
  List<Article> get bookmarks => List.unmodifiable(_bookmarks);
  bool isBookmarked(String key) => _bookmarks.any((a) => a.key == key);

  Future<void> toggleBookmark(Article article) async {
    if (isBookmarked(article.key)) {
      _bookmarks.removeWhere((a) => a.key == article.key);
    } else {
      _bookmarks.insert(0, article);
    }
    return _saveBookmarks();
  }

  /// Replaces a saved copy, for a story bookmarked before its body loaded.
  Future<void> refreshBookmark(Article article) {
    final i = _bookmarks.indexWhere((a) => a.key == article.key);
    if (i < 0) return Future.value();
    _bookmarks[i] = article;
    return _saveBookmarks();
  }

  Future<void> _saveBookmarks() async {
    await _store.setString(
      _bookmarksKey,
      jsonEncode(encodeArticles(_bookmarks)),
    );
    notifyListeners();
  }

  ThemeMode get themeMode =>
      ThemeMode.values.asNameMap()[_store.getString(_themeKey)] ??
      ThemeMode.system;

  Future<void> setThemeMode(ThemeMode mode) async {
    await _store.setString(_themeKey, mode.name);
    notifyListeners();
  }

  Future<void> _save() async {
    await _store.setString(
      _followedKey,
      jsonEncode([for (final t in _followed) t.toJson()]),
    );
    notifyListeners();
  }
}
