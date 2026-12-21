import 'package:material_ui/material_ui.dart';

import '../../services.dart';
import '../onboarding/topic_picker_screen.dart';
import 'topic_feed_screen.dart';

/// The topics the reader follows; each opens its own feed.
class FollowingScreen extends StatelessWidget {
  const FollowingScreen({super.key, required this.services});

  final Services services;

  void _addTopics(BuildContext context) {
    Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => TopicPickerScreen(services: services),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final prefs = services.prefs;
    return ListenableBuilder(
      listenable: prefs,
      builder: (context, _) {
        final followed = prefs.followed;
        return Scaffold(
          appBar: AppBar(
            title: const Text('Following'),
            backgroundColor: Theme.of(context).scaffoldBackgroundColor,
            actions: [
              TextButton.icon(
                onPressed: () => _addTopics(context),
                icon: const Icon(Icons.add),
                label: const Text('Add topics'),
              ),
            ],
          ),
          body: followed.isEmpty
              ? Center(
                  child: Padding(
                    padding: const EdgeInsets.all(32),
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Text(
                          'Personalize your feed by following topics',
                          style: Theme.of(context).textTheme.headlineSmall,
                          textAlign: TextAlign.center,
                        ),
                        const SizedBox(height: 16),
                        FilledButton(
                          onPressed: () => _addTopics(context),
                          child: const Text('Pick topics'),
                        ),
                      ],
                    ),
                  ),
                )
              : GridView.builder(
                  padding: const EdgeInsets.all(16),
                  gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                    crossAxisCount: 2,
                    mainAxisSpacing: 10,
                    crossAxisSpacing: 10,
                    childAspectRatio: 1.35,
                  ),
                  itemCount: followed.length,
                  itemBuilder: (context, i) => TopicTile(
                    topic: followed[i],
                    image: services.topics.latestImage(followed[i]),
                    onTap: () => Navigator.of(context).push(
                      MaterialPageRoute<void>(
                        builder: (_) => TopicFeedScreen(
                          services: services,
                          topic: followed[i],
                        ),
                      ),
                    ),
                  ),
                ),
        );
      },
    );
  }
}
