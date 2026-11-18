# Plan: Mediahub News — Topics and personalisation

**Source PRD**: .claude/prds/mediahub-news.prd.md
**Selected Milestone**: 3 — Topics and personalisation (pick topics at onboarding, For You reflects them, Following tab)
**Complexity**: Medium

## Summary
Turn the four sites' categories and tags into followable topics merged by name, let the reader
pick at least three at first launch (Flipboard's category picker), store the choice on the
device, boost followed topics in For You with the ranking rule from the reference doc, and add a
Following tab where each topic opens its own flip feed with Follow/Following.

## Patterns to Mirror
| Category | Source | Pattern |
|---|---|---|
| Picker | `docs/flipboard-reference.md` §2 | "What interests you?", tiles in a grid, at least 3 to continue |
| Ranking | `docs/flipboard-reference.md` §10 | score = recency × relevance; +1.0 per followed category, +0.5 per followed tag; newest story first; ≤2 consecutive per site |
| Topic feed | `docs/flipboard-reference.md` §4 | same FlipPageView, header with Follow button |
| Data | `app/lib/data/feed_repository.dart` | streams per site with their own offsets; per-site errors; dedupe by link |
| Tests | `app/test/feed_repository_test.dart` | MockClient fixtures, pure-function tests |

## Files to Change
| File | Action | Why |
|---|---|---|
| `app/lib/data/topics.dart` | CREATE | `MergedTopic`, `topicKey`, blocklist for layout-helper categories, `mergeTopics`, `TopicRepository` |
| `app/lib/data/preferences.dart` | CREATE | `Prefs` (ChangeNotifier) over `shared_preferences`: followed topics, onboarding flag |
| `app/lib/data/models.dart` | UPDATE | `Topic.count` |
| `app/lib/data/feed_repository.dart` | UPDATE | `FeedQuery` (For You or topic), one stream per site per filter, scoring |
| `app/lib/services.dart` | CREATE | one holder for api, prefs, topics, sources |
| `app/lib/ui/onboarding/topic_picker_screen.dart` | CREATE | grid of `TopicTile`s, minimum 3, Continue |
| `app/lib/ui/home/home_shell.dart` | CREATE | bottom bar Home / Following |
| `app/lib/ui/following/following_screen.dart` | CREATE | followed topics grid, Add topics |
| `app/lib/ui/following/topic_feed_screen.dart` | CREATE | topic feed with Follow / Following |
| `app/lib/ui/feed/feed_screen.dart` | UPDATE | takes a `FeedQuery`, owns its repository |
| `app/lib/ui/reader/reader_screen.dart` | UPDATE | category/tag chips open the topic feed |
| `app/lib/main.dart` | UPDATE | load prefs, show picker until onboarded |
| `app/test/topics_test.dart`, `app/test/preferences_test.dart` | CREATE | merge, blocklist, persistence |
| `app/test/feed_repository_test.dart` | UPDATE | scoring order, topic streams |

## Tasks
1. Data: topics, prefs, scoring, tests (`flutter test`).
2. Screens: picker, shell, following, topic feed, reader chips (`flutter analyze`).
3. Verify on the emulator: first launch shows the picker; after picking 3, For You shows
   boosted topics; Following lists them; a topic opens its feed; Follow/Following toggles.

## Validation
```bash
cd app && flutter analyze && flutter test && flutter build apk --debug
```

## Risks
| Risk | Likelihood | Mitigation |
|---|---|---|
| Top categories are layout helpers ("SLIDER", "Featured 1") | certain | regex blocklist now; editor-curated list via the plugin later |
| Same topic spelled differently across sites | medium | merge by lower-cased name; unmatched names stay single-site |
| 12+ requests per batch with followed topics | medium | per-stream exhaustion, small first page; measure |

## Acceptance
- [x] All tasks complete (2026-11-18)
- [x] Validation passes: `flutter analyze` clean, 30 unit tests green; on the emulator the first run shows the picker, three picks unlock Continue, For You loads 54 items across latest and followed streams, Following lists the three topics, a topic feed opens with Following/Follow toggling
- [x] Patterns mirrored, not reinvented

## Learned while building
- `Ink` paints on the nearest Material and ignores a scrolling grid's clip; tiles use `Material(color:)` instead.
- Categories are the sites' editorial sections, so the picker lists them before tags; a tag that shares a category's name is dropped.
- The topic list is fetched once per run (8 requests); followed topics are persisted with their per-site term ids, so For You works without refetching the list.
