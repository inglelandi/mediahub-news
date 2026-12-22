import 'package:flutter_test/flutter_test.dart';
import 'package:mediahub_news/data/models.dart';
import 'package:mediahub_news/data/related.dart';
import 'package:mediahub_news/data/topics.dart';
import 'package:mediahub_news/sources.dart';

void main() {
  final site = Source(id: 'a', name: 'A', baseUrl: Uri.parse('https://a.test'));
  Topic term(int id, String name) => Topic(id: id, name: name, slug: '$id');
  Article story(
    int id, {
    List<Topic> categories = const [],
    List<Topic> tags = const [],
  }) =>
      Article(
        id: id,
        source: site,
        date: DateTime.utc(2026, 12, 22, 9, id),
        link: Uri.parse('https://a.test/$id'),
        title: 'Story $id',
        excerpt: '',
        categories: categories,
        tags: tags,
      );

  test('related topic is the first real category, else the first tag', () {
    final slider = term(1, 'SLIDER');
    final banks = term(2, 'Τράπεζες');
    final greece = term(3, 'Ελλάδα');
    expect(
      relatedTopicOf(story(1, categories: [slider, banks], tags: [greece])),
      (TopicKind.category, banks),
    );
    expect(
      relatedTopicOf(story(2, categories: [slider], tags: [greece])),
      (TopicKind.tag, greece),
    );
    expect(relatedTopicOf(story(3, categories: [slider])), isNull);
  });

  test('related stories skip the article itself and stop at three', () {
    final current = story(2);
    final feed = [story(1), current, story(3), story(4), story(5)];
    expect(pickRelated(feed, current).map((a) => a.id), [1, 3, 4]);
    expect(pickRelated([current], current), isEmpty);
  });
}
