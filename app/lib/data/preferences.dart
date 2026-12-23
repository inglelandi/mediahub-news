import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:material_ui/material_ui.dart' show ThemeMode;
import 'package:shared_preferences/shared_preferences.dart';

import '../sources.dart';
import 'feed_repository.dart' show FeedSort;
import 'models.dart';
import 'sections.dart';
import 'topics.dart';

/// What the reader follows, saves and prefers, kept on the device. Notifies
/// on every change so the For You feed, Following and Saved can rebuild.
class Prefs extends ChangeNotifier {
  Prefs._(this._store, this._followed, this._bookmarks);

  static const _followedKey = 'followed_topics';
  static const _onboardedKey = 'onboarded';
  static const _bookmarksKey = 'bookmarks';
  static const _themeKey = 'theme_mode';
  static const _textSizeKey = 'text_size';
  static const _roleKey = 'reader_role';
  static const _sourcesKey = 'enabled_sources';
  static const _notificationsKey = 'notifications';
  static const _sectionsAsBoxesKey = 'sections_as_boxes';
  static const _feedSortKey = 'feed_sort';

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
              _current(MergedTopic.fromJson(item as Map<String, dynamic>)),
          ];
    final saved = store.getString(_bookmarksKey);
    final bookmarks = saved == null
        ? <Article>[]
        : decodeArticles(jsonDecode(saved), sources);
    return Prefs._(store, followed, bookmarks);
  }

  /// A stored topic that is now a curated section takes the section's current
  /// term ids.
  static MergedTopic _current(MergedTopic stored) =>
      sections.where((s) => s.key == stored.key).firstOrNull ?? stored;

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
    // Notify before the write so a swiped-away row leaves the tree at once.
    notifyListeners();
    await _store.setString(
      _bookmarksKey,
      jsonEncode(encodeArticles(_bookmarks)),
    );
  }

  ThemeMode get themeMode =>
      ThemeMode.values.asNameMap()[_store.getString(_themeKey)] ??
      ThemeMode.system;

  Future<void> setThemeMode(ThemeMode mode) async {
    await _store.setString(_themeKey, mode.name);
    notifyListeners();
  }

  TextSize get textSize =>
      TextSize.values.asNameMap()[_store.getString(_textSizeKey)] ??
      TextSize.normal;

  Future<void> setTextSize(TextSize size) async {
    await _store.setString(_textSizeKey, size.name);
    notifyListeners();
  }

  /// The Sections tab shows boxes with photos instead of the list.
  bool get sectionsAsBoxes => _store.getBool(_sectionsAsBoxesKey) ?? false;

  Future<void> setSectionsAsBoxes(bool boxes) async {
    await _store.setBool(_sectionsAsBoxesKey, boxes);
    notifyListeners();
  }

  /// The order the home feed was last left in.
  FeedSort get feedSort =>
      FeedSort.values.asNameMap()[_store.getString(_feedSortKey)] ??
      FeedSort.relevant;

  Future<void> setFeedSort(FeedSort sort) async {
    await _store.setString(_feedSortKey, sort.name);
    notifyListeners();
  }

  /// What the reader said they are at onboarding; null when skipped.
  ReaderRole? get role =>
      ReaderRole.values.asNameMap()[_store.getString(_roleKey)];

  Future<void> setRole(ReaderRole? role) async {
    if (role == null) {
      await _store.remove(_roleKey);
    } else {
      await _store.setString(_roleKey, role.name);
    }
    notifyListeners();
  }

  /// Every site is on until the onboarding's sources step says otherwise.
  bool isSourceEnabled(String sourceId) =>
      _store.getStringList(_sourcesKey)?.contains(sourceId) ?? true;

  /// An empty set is ignored: the feeds need at least one site.
  Future<void> setEnabledSources(Set<String> sourceIds) async {
    if (sourceIds.isEmpty) return;
    await _store.setStringList(_sourcesKey, sourceIds.toList()..sort());
    notifyListeners();
  }

  /// Recorded only: the app sends no push notifications yet (PRD).
  NotificationChoice get notifications =>
      NotificationChoice.values.asNameMap()[_store.getString(_notificationsKey)] ??
      NotificationChoice.breaking;

  Future<void> setNotifications(NotificationChoice choice) async {
    await _store.setString(_notificationsKey, choice.name);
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

/// The onboarding's first step. Each role preselects the popular topics
/// whose names match its pattern; "general" preselects none.
enum ReaderRole {
  business(
    'Επιχειρηματίας',
    'Οικονομία, Επιχειρήσεις, Τράπεζες, Ενέργεια',
    r'οικονομ|επιχειρ|τραπεζ|ενεργεια|αγορ',
  ),
  founder(
    'Founder / Επενδυτής',
    'Startups, Deals, AI, FinTech',
    r'startup|deal|\bai\b|fintech|tech|καινοτομ|επενδ',
  ),
  sustainability(
    'ESG & Βιωσιμότητα',
    'Βιωσιμότητα, Ενέργεια, Κλίμα, Mobility',
    r'βιωσιμ|esg|ενεργεια|κλιμα|mobility|περιβαλλον|πρασιν',
  ),
  publicSector(
    'Δημόσιος τομέας',
    'Πολιτική & Κυβέρνηση, Αυτοδιοίκηση, Χρηστικά',
    r'πολιτικ|κυβερν|αυτοδιοικ|δημ|χρηστικ',
  ),
  general('Απλά ενημερώνομαι', 'Τα πιο σημαντικά από όλα τα θέματα', null);

  const ReaderRole(this.label, this.description, this._pattern);

  final String label;
  final String description;
  final String? _pattern;

  bool matches(String topicName) {
    final pattern = _pattern;
    if (pattern == null) return false;
    return RegExp(pattern).hasMatch(foldGreek(topicName));
  }
}

/// Lower case without Greek accents or final sigma, so "ΤΡΑΠΕΖΕΣ" and
/// "Τράπεζες" match the same unaccented text.
String foldGreek(String name) {
  const plain = {
    'ά': 'α', 'έ': 'ε', 'ή': 'η', 'ί': 'ι', 'ό': 'ο', 'ύ': 'υ', 'ώ': 'ω',
    'ϊ': 'ι', 'ΐ': 'ι', 'ϋ': 'υ', 'ΰ': 'υ', 'ς': 'σ',
  };
  return name.toLowerCase().split('').map((c) => plain[c] ?? c).join();
}

/// The onboarding's notification choice.
enum NotificationChoice {
  breaking('Μόνο έκτακτα', 'Το πολύ 3 τη μέρα'),
  following('Ό,τι ακολουθώ', 'Νέα άρθρα στα θέματά μου, σε σύνοψη'),
  none('Καμία', 'Τις ενεργοποιείς αργότερα από το Προφίλ');

  const NotificationChoice(this.label, this.description);

  final String label;
  final String description;
}

/// The reader's text size, multiplied with the system font-size setting.
enum TextSize {
  small(0.85, 'Μικρό'),
  normal(1.0, 'Κανονικό'),
  large(1.15, 'Μεγάλο'),
  larger(1.3, 'Πολύ μεγάλο');

  const TextSize(this.factor, this.label);

  final double factor;
  final String label;
}
