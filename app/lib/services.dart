import 'package:firebase_auth/firebase_auth.dart';

import 'data/feed_cache.dart';
import 'data/feed_repository.dart';
import 'data/preferences.dart';
import 'data/topics.dart';
import 'data/wp_api.dart';
import 'sources.dart';

/// Everything a screen needs, created once in main().
class Services {
  const Services({
    required this.api,
    required this.prefs,
    required this.topics,
    required this.sources,
    required this.feedCache,
    this.auth,
  });

  final WpApi api;
  final Prefs prefs;
  final TopicRepository topics;
  final List<Source> sources;
  final FeedCache feedCache;

  /// Null until the owner adds the Firebase config (docs/release.md section 7).
  final FirebaseAuth? auth;

  /// The sites the reader left on at onboarding.
  List<Source> get enabledSources =>
      [for (final s in sources) if (prefs.isSourceEnabled(s.id)) s];

  /// Only For You is kept for offline reading.
  FeedRepository feed(FeedQuery query) => FeedRepository(
        api,
        enabledSources,
        query,
        cache: query.isForYou ? feedCache : null,
      );
}
