import 'models.dart';
import 'topics.dart';

/// The term whose feed supplies an article's related stories: its first
/// real category, else its first tag, else null.
(TopicKind, Topic)? relatedTopicOf(Article article) {
  for (final c in article.categories) {
    if (!isBlockedTopic(c.name)) return (TopicKind.category, c);
  }
  for (final t in article.tags) {
    if (!isBlockedTopic(t.name)) return (TopicKind.tag, t);
  }
  return null;
}

/// The first [max] stories of a topic feed other than the article itself.
List<Article> pickRelated(List<Article> feed, Article current, {int max = 3}) =>
    [
      for (final a in feed)
        if (a.key != current.key) a,
    ].take(max).toList();
