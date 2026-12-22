import 'package:material_ui/material_ui.dart';

import '../../services.dart';
import '../kit.dart';
import '../onboarding/topic_picker_screen.dart';
import 'topic_feed_screen.dart';

/// The topics the reader follows; each opens its own feed.
class FollowingScreen extends StatelessWidget {
  const FollowingScreen({
    super.key,
    required this.services,
    this.embedded = false,
  });

  final Services services;

  /// Inside the Sections tab, which has the title: the Add topics pill sits
  /// beside the helper line instead.
  final bool embedded;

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
    final text = Theme.of(context).textTheme;
    return ListenableBuilder(
      listenable: prefs,
      builder: (context, _) {
        final followed = prefs.followed;
        return Scaffold(
          body: SafeArea(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                if (!embedded)
                  Padding(
                    padding: const EdgeInsets.fromLTRB(20, 16, 20, 8),
                    child: ScreenTitle(
                      'Following',
                      trailing: PillButton(
                        label: 'Add topics',
                        icon: Icons.add,
                        onPressed: () => _addTopics(context),
                      ),
                    ),
                  ),
                Padding(
                  padding: EdgeInsets.fromLTRB(20, embedded ? 16 : 0, 20, 0),
                  child: Row(
                    children: [
                      Expanded(
                        child: Text(
                          'What you follow shapes your For You feed.',
                          style: text.bodySmall,
                        ),
                      ),
                      if (embedded)
                        PillButton(
                          label: 'Add topics',
                          icon: Icons.add,
                          onPressed: () => _addTopics(context),
                        ),
                    ],
                  ),
                ),
                Expanded(
                  child: followed.isEmpty
                      ? Center(
                          child: Padding(
                            padding: const EdgeInsets.all(32),
                            child: Column(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                Text(
                                  'Follow topics to personalise your feed',
                                  style: text.titleLarge,
                                  textAlign: TextAlign.center,
                                ),
                                const SizedBox(height: 16),
                                PrimaryButton(
                                  label: 'Pick topics',
                                  onPressed: () => _addTopics(context),
                                ),
                              ],
                            ),
                          ),
                        )
                      : GridView.builder(
                          padding: const EdgeInsets.fromLTRB(20, 16, 20, 20),
                          gridDelegate:
                              const SliverGridDelegateWithFixedCrossAxisCount(
                            crossAxisCount: 2,
                            mainAxisSpacing: 12,
                            crossAxisSpacing: 12,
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
                ),
              ],
            ),
          ),
        );
      },
    );
  }
}
