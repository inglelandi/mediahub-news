import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart' show ThemeMode;
import 'package:mediahub_news/data/models.dart';
import 'package:mediahub_news/data/preferences.dart';
import 'package:mediahub_news/data/topics.dart';
import 'package:mediahub_news/sources.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  const politics = MergedTopic(
    kind: TopicKind.category,
    name: 'Πολιτική',
    termIds: {'a': [3], 'b': [5]},
    count: 150,
  );
  const startups = MergedTopic(
    kind: TopicKind.tag,
    name: 'Startups',
    termIds: {'c': [9]},
  );
  final sources = [
    Source(id: 'a', name: 'A', baseUrl: Uri.parse('https://a.test')),
  ];

  setUp(() => SharedPreferences.setMockInitialValues({}));

  test('starts empty and not onboarded', () async {
    final prefs = await Prefs.load(sources);
    expect(prefs.followed, isEmpty);
    expect(prefs.onboarded, isFalse);
  });

  test('follow, unfollow and onboarding persist across loads', () async {
    final prefs = await Prefs.load(sources);
    var notified = 0;
    prefs.addListener(() => notified++);

    await prefs.follow(politics);
    await prefs.follow(politics);
    await prefs.follow(startups);
    await prefs.finishOnboarding();
    expect(prefs.followed.map((t) => t.key), [politics.key, startups.key]);
    expect(notified, 3, reason: 'a repeated follow does not notify');

    final reloaded = await Prefs.load(sources);
    expect(reloaded.onboarded, isTrue);
    expect(reloaded.followed.map((t) => t.name), ['Πολιτική', 'Startups']);
    expect(reloaded.followed.first.termIds, {'a': [3], 'b': [5]});

    await reloaded.unfollow(politics.key);
    expect(reloaded.isFollowed(politics.key), isFalse);
    expect((await Prefs.load(sources)).followed.single.key, startups.key);
  });

  test('setFollowed replaces the list', () async {
    final prefs = await Prefs.load(sources);
    await prefs.follow(politics);
    await prefs.setFollowed([startups]);
    expect(prefs.followed.single.key, startups.key);
  });

  test('bookmarks toggle, keep the body and reload newest first', () async {
    Article story(int id, {String? body}) => Article(
          id: id,
          source: sources.single,
          date: DateTime.utc(2026, 11, 18, 12, id),
          link: Uri.parse('https://a.test/$id'),
          title: 'Story $id',
          excerpt: '',
          bodyHtml: body,
        );
    final prefs = await Prefs.load(sources);
    await prefs.toggleBookmark(story(1, body: '<p>Body</p>'));
    await prefs.toggleBookmark(story(2));
    expect(prefs.isBookmarked('a:1'), isTrue);

    final reloaded = await Prefs.load(sources);
    expect(reloaded.bookmarks.map((a) => a.id), [2, 1]);
    expect(reloaded.bookmarks.last.bodyHtml, '<p>Body</p>');
    expect(reloaded.bookmarks.first.bodyHtml, isNull);

    await reloaded.refreshBookmark(story(2, body: '<p>Late</p>'));
    await reloaded.refreshBookmark(story(9));
    expect(reloaded.bookmarks.first.bodyHtml, '<p>Late</p>');
    expect(reloaded.bookmarks.length, 2, reason: 'refresh never adds');

    await reloaded.toggleBookmark(story(1));
    expect((await Prefs.load(sources)).bookmarks.map((a) => a.id), [2]);
  });

  test('theme mode defaults to system and persists', () async {
    final prefs = await Prefs.load(sources);
    expect(prefs.themeMode, ThemeMode.system);
    await prefs.setThemeMode(ThemeMode.dark);
    expect((await Prefs.load(sources)).themeMode, ThemeMode.dark);
  });

  test('text size defaults to normal, persists and notifies', () async {
    final prefs = await Prefs.load(sources);
    expect(prefs.textSize, TextSize.normal);
    expect(TextSize.normal.factor, 1.0);
    var notified = 0;
    prefs.addListener(() => notified++);
    await prefs.setTextSize(TextSize.larger);
    expect(notified, 1);
    expect((await Prefs.load(sources)).textSize, TextSize.larger);
  });

  test('onboarding role, sources and notifications default and persist',
      () async {
    final prefs = await Prefs.load(sources);
    expect(prefs.role, isNull);
    expect(prefs.isSourceEnabled('a'), isTrue, reason: 'all sites on by default');
    expect(prefs.notifications, NotificationChoice.breaking);

    await prefs.setRole(ReaderRole.founder);
    await prefs.setEnabledSources({'b', 'a'});
    await prefs.setNotifications(NotificationChoice.none);
    await prefs.setEnabledSources({});

    final reloaded = await Prefs.load(sources);
    expect(reloaded.role, ReaderRole.founder);
    expect(reloaded.isSourceEnabled('a'), isTrue);
    expect(reloaded.isSourceEnabled('c'), isFalse);
    expect(reloaded.notifications, NotificationChoice.none,
        reason: 'an empty source set is ignored, the rest kept');

    await reloaded.setRole(null);
    expect((await Prefs.load(sources)).role, isNull);
  });

  test('a role preselects topics by name, general preselects none', () {
    expect(ReaderRole.business.matches('Οικονομία'), isTrue);
    expect(ReaderRole.business.matches('ΤΡΑΠΕΖΕΣ'), isTrue);
    expect(ReaderRole.business.matches('Startups'), isFalse);
    expect(ReaderRole.founder.matches('AI'), isTrue);
    expect(ReaderRole.founder.matches('Ναυτιλία'), isFalse);
    expect(ReaderRole.publicSector.matches('Αυτοδιοίκηση'), isTrue);
    expect(ReaderRole.general.matches('Οικονομία'), isFalse);
  });
}
