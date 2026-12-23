import 'package:material_ui/material_ui.dart';

import '../../data/models.dart';
import '../../services.dart';
import '../feed/article_card.dart';
import '../kit.dart';
import '../reader/reader_screen.dart';
import '../theme.dart';

/// Stories the reader bookmarked, newest first, readable offline once their
/// body has loaded; swipe a row left to remove it.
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
    final text = Theme.of(context).textTheme;
    final line = Theme.of(context).colorScheme.outlineVariant;
    return ListenableBuilder(
      listenable: prefs,
      builder: (context, _) {
        final saved = prefs.bookmarks;
        return Scaffold(
          body: SafeArea(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Padding(
                  padding: const EdgeInsets.fromLTRB(20, 16, 20, 4),
                  child: ScreenTitle(
                    'Βιβλιοθήκη',
                    trailing: Text(
                      '${saved.length} ${saved.length == 1 ? 'αποθηκευμένο' : 'αποθηκευμένα'}',
                      style: text.bodySmall,
                    ),
                  ),
                ),
                Expanded(
                  child: saved.isEmpty
                      ? Center(
                          child: Padding(
                            padding: const EdgeInsets.all(32),
                            child: Text(
                              'Πάτα τον σελιδοδείκτη σε ένα άρθρο για να το κρατήσεις εδώ',
                              style: text.titleLarge,
                              textAlign: TextAlign.center,
                            ),
                          ),
                        )
                      : ListView(
                          padding: const EdgeInsets.fromLTRB(20, 4, 20, 16),
                          children: [
                            for (final article in saved)
                              Dismissible(
                                key: ValueKey(article.key),
                                direction: DismissDirection.endToStart,
                                background: const _RemoveBackground(),
                                onDismissed: (_) =>
                                    prefs.toggleBookmark(article),
                                child: Column(
                                  children: [
                                    StoryRow(
                                      article: article,
                                      leadingThumb: true,
                                      meta: _Meta(article: article),
                                      onTap: () => _open(context, article),
                                    ),
                                    Divider(height: 1, color: line),
                                  ],
                                ),
                              ),
                            Padding(
                              padding: const EdgeInsets.only(top: 16),
                              child: Row(
                                mainAxisAlignment: MainAxisAlignment.center,
                                children: [
                                  Icon(
                                    Icons.arrow_back,
                                    size: 16,
                                    color: text.bodySmall?.color,
                                  ),
                                  const SizedBox(width: 8),
                                  Flexible(
                                    child: Text(
                                      'Σύρε για αφαίρεση · διαθέσιμα εκτός '
                                      'σύνδεσης',
                                      style: text.bodySmall,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ],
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

/// "Εκτός σύνδεσης" once the body is cached, else the relative time.
class _Meta extends StatelessWidget {
  const _Meta({required this.article});

  final Article article;

  @override
  Widget build(BuildContext context) {
    final style = Theme.of(context).textTheme.labelMedium;
    final offline = article.bodyHtml != null;
    return Row(
      children: [
        Icon(
          offline ? Icons.download_done : Icons.schedule,
          size: 14,
          color: style?.color,
        ),
        const SizedBox(width: 6),
        Text(offline ? 'Εκτός σύνδεσης' : timeAgo(article.date), style: style),
      ],
    );
  }
}

class _RemoveBackground extends StatelessWidget {
  const _RemoveBackground();

  @override
  Widget build(BuildContext context) {
    return Container(
      color: MhColors.remove,
      alignment: Alignment.centerRight,
      padding: const EdgeInsets.symmetric(horizontal: 28),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          const Icon(Icons.delete_outline, color: Colors.white, size: 20),
          const SizedBox(height: 4),
          Text(
            'Αφαίρεση',
            style: Theme.of(context).textTheme.labelMedium?.copyWith(
                  color: Colors.white,
                  fontWeight: FontWeight.w500,
                ),
          ),
        ],
      ),
    );
  }
}
