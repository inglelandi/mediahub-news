import 'package:material_ui/material_ui.dart';

import '../../data/models.dart';
import '../../services.dart';
import '../feed/article_card.dart';
import '../reader/reader_screen.dart';

/// Stories the reader bookmarked, newest first, readable offline once their
/// body has loaded. The appearance setting lives in its header, as the
/// nearest thing to Flipboard's profile settings in an app without accounts.
class SavedScreen extends StatelessWidget {
  const SavedScreen({super.key, required this.services});

  final Services services;

  void _open(BuildContext context, Article article) {
    Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => ReaderScreen(article: article, services: services),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final prefs = services.prefs;
    return ListenableBuilder(
      listenable: prefs,
      builder: (context, _) {
        final saved = prefs.bookmarks;
        return Scaffold(
          appBar: AppBar(
            title: const Text('Saved'),
            backgroundColor: Theme.of(context).scaffoldBackgroundColor,
            actions: [
              PopupMenuButton<ThemeMode>(
                tooltip: 'Appearance',
                icon: const Icon(Icons.brightness_6_outlined),
                initialValue: prefs.themeMode,
                onSelected: prefs.setThemeMode,
                itemBuilder: (_) => const [
                  PopupMenuItem(
                    value: ThemeMode.system,
                    child: Text('Match system'),
                  ),
                  PopupMenuItem(value: ThemeMode.light, child: Text('Light')),
                  PopupMenuItem(value: ThemeMode.dark, child: Text('Dark')),
                ],
              ),
            ],
          ),
          body: saved.isEmpty
              ? Center(
                  child: Padding(
                    padding: const EdgeInsets.all(32),
                    child: Text(
                      'Tap the bookmark on a story to keep it here',
                      style: Theme.of(context).textTheme.headlineSmall,
                      textAlign: TextAlign.center,
                    ),
                  ),
                )
              : ListView.separated(
                  itemCount: saved.length,
                  separatorBuilder: (_, _) => const Divider(height: 1),
                  itemBuilder: (context, i) => PostCard(
                    article: saved[i],
                    compact: true,
                    onTap: () => _open(context, saved[i]),
                  ),
                ),
        );
      },
    );
  }
}
