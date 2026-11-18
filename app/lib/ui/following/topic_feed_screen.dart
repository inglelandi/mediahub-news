import 'package:material_ui/material_ui.dart';

import '../../data/feed_repository.dart';
import '../../data/topics.dart';
import '../../services.dart';
import '../feed/feed_screen.dart';

/// One topic's flip feed with Follow / Following in the header, like
/// Flipboard's SectionActivity.
class TopicFeedScreen extends StatelessWidget {
  const TopicFeedScreen({super.key, required this.services, required this.topic});

  final Services services;
  final MergedTopic topic;

  @override
  Widget build(BuildContext context) {
    final prefs = services.prefs;
    return Scaffold(
      appBar: AppBar(
        title: Text(topic.label),
        backgroundColor: Theme.of(context).scaffoldBackgroundColor,
        actions: [
          ListenableBuilder(
            listenable: prefs,
            builder: (context, _) {
              final following = prefs.isFollowed(topic.key);
              return Padding(
                padding: const EdgeInsets.only(right: 12),
                child: following
                    ? OutlinedButton(
                        onPressed: () => prefs.unfollow(topic.key),
                        child: const Text('Following'),
                      )
                    : FilledButton(
                        onPressed: () => prefs.follow(topic),
                        child: const Text('Follow'),
                      ),
              );
            },
          ),
        ],
      ),
      body: FeedScreen(services: services, query: FeedQuery.topic(topic)),
    );
  }
}
