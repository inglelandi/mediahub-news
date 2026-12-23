import 'package:material_ui/material_ui.dart';

import '../../data/feed_repository.dart';
import '../../data/topics.dart';
import '../../services.dart';
import '../feed/feed_screen.dart';
import '../kit.dart';

/// One topic's flip feed under a header with the topic name, Follow /
/// Following and the sites it draws from.
class TopicFeedScreen extends StatelessWidget {
  const TopicFeedScreen({super.key, required this.services, required this.topic});

  final Services services;
  final MergedTopic topic;

  /// "Business Voice", "Business Voice και GovNews", "A, B και C".
  String get _sites {
    final names = [
      for (final s in services.sources)
        if (topic.termIds.containsKey(s.id)) s.name,
    ];
    if (names.length <= 1) return names.join();
    return '${names.sublist(0, names.length - 1).join(', ')} και ${names.last}';
  }

  @override
  Widget build(BuildContext context) {
    final prefs = services.prefs;
    final text = Theme.of(context).textTheme;
    return Scaffold(
      body: SafeArea(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(10, 4, 20, 12),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const BackChevron(),
                  Padding(
                    padding: const EdgeInsets.only(left: 10),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          crossAxisAlignment: CrossAxisAlignment.end,
                          children: [
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    topic.kind == TopicKind.tag
                                        ? 'Ετικέτα'
                                        : 'Κατηγορία',
                                    style: text.bodySmall,
                                  ),
                                  const SizedBox(height: 4),
                                  Text(topic.label, style: text.displaySmall),
                                ],
                              ),
                            ),
                            const SizedBox(width: 12),
                            ListenableBuilder(
                              listenable: prefs,
                              builder: (context, _) {
                                final following = prefs.isFollowed(topic.key);
                                return PillButton(
                                  label: following ? '✓ Ακολουθείς' : 'Ακολούθησε',
                                  filled: !following,
                                  height: 40,
                                  onPressed: () => following
                                      ? prefs.unfollow(topic.key)
                                      : prefs.follow(topic),
                                );
                              },
                            ),
                          ],
                        ),
                        const SizedBox(height: 10),
                        Text('Από $_sites', style: text.labelMedium),
                      ],
                    ),
                  ),
                ],
              ),
            ),
            Expanded(
              child: FeedScreen(services: services, query: FeedQuery.topic(topic)),
            ),
          ],
        ),
      ),
    );
  }
}
