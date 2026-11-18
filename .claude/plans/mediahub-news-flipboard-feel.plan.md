# Plan: Mediahub News — Flipboard feel

**Source PRD**: .claude/prds/mediahub-news.prd.md
**Selected Milestone**: 5 — Flipboard feel (bookmarks, offline cache, dark mode, page-fold polish)
**Complexity**: Medium

## Summary
Make the app feel like Flipboard rather than a list of its parts: the page turn becomes
FlipView's centre-hinged fold, stories can be bookmarked from the reader and read later from a
Saved tab (with their body, so they work offline), the last loaded For You feed is kept on the
device and shown when no site answers, and the reader can pick light, dark or system appearance.
The cover story and the flip pager already exist (milestone 2).

## Patterns to Mirror
| Category | Source | Pattern |
|---|---|---|
| Fold | `docs/flipboard-reference.md` §2, `app/lib/ui/feed/flip_page_view.dart` | PageView keeps gestures; a page repaints itself while a turn is in flight |
| Device storage | `app/lib/data/preferences.dart` | `ChangeNotifier` over `SharedPreferences`, JSON string per key, `load()` factory |
| Serialisation | `app/lib/data/models.dart` `Article.fromJson` | WordPress shape with the `mediahub` field; cache writes the same shape back |
| Per-query data | `app/lib/data/feed_repository.dart` | per-site streams, `errors`, `hasMore` |
| List of stories | `app/lib/ui/explore/explore_screen.dart` `_SearchResults` | compact `PostCard` rows with dividers |
| Header actions | `app/lib/ui/following/following_screen.dart` | AppBar on `scaffoldBackgroundColor`, `ListenableBuilder` on prefs |

## Files to Change
| File | Action | Why |
|---|---|---|
| `app/lib/data/models.dart` | UPDATE | `Article.toJson`, `Topic.toJson`, `encodeArticles` / `decodeArticles` |
| `app/lib/data/preferences.dart` | UPDATE | bookmarks (newest first, with body) and `ThemeMode`; `load(sources)` |
| `app/lib/data/feed_cache.dart` | CREATE | last For You feed in `SharedPreferences` |
| `app/lib/data/feed_repository.dart` | UPDATE | optional cache: save after a good refresh, serve it when every site fails; `fromCache` |
| `app/lib/services.dart` | UPDATE | `feedCache`, passed only for the For You query |
| `app/lib/main.dart` | UPDATE | build the cache, `themeMode` from prefs |
| `app/lib/ui/feed/flip_page_view.dart` | UPDATE | centre-hinged fold: static halves, lifting flap, shading |
| `app/lib/ui/feed/feed_screen.dart` | UPDATE | "Offline" banner when the feed comes from the cache |
| `app/lib/ui/feed/article_card.dart` | UPDATE | image placeholder follows the theme in dark mode |
| `app/lib/ui/reader/reader_screen.dart` | UPDATE | bookmark toggle in the header; stores the loaded body |
| `app/lib/ui/saved/saved_screen.dart` | CREATE | Saved tab: bookmarks list, appearance menu |
| `app/lib/ui/home/home_shell.dart` | UPDATE | fourth destination, Saved |
| `app/test/models_test.dart`, `preferences_test.dart`, `feed_repository_test.dart` | UPDATE | round trip, bookmarks + theme, cache fallback |
| `app/test/flip_page_view_test.dart` | CREATE | a half-way fold lays out both pages without errors |

## Tasks
### Task 1: Serialise articles
- **Action**: `Article.toJson` in the WordPress shape `fromJson` reads (`source` id added); helpers to encode and decode lists against the known sources
- **Validate**: models test round-trips title, image, author, topics, body

### Task 2: Bookmarks and appearance in `Prefs`
- **Action**: `bookmarks`, `isBookmarked`, `toggleBookmark(article)`; `themeMode`, `setThemeMode`
- **Validate**: preferences test persists both across `load`

### Task 3: Feed cache
- **Action**: `FeedCache.save/load`; `FeedRepository.refresh` saves when it has items and falls back when it has none but errors, marking streams exhausted so the end page offers a retry
- **Validate**: repository test with a failing client returns the cached items with `fromCache`

### Task 4: UI
- **Action**: Saved tab with appearance menu, bookmark icon in the reader, offline banner, `themeMode` on `MaterialApp`, theme-aware image placeholder
- **Validate**: emulator — bookmark a story, see it in Saved, switch to Dark, airplane mode shows the banner

### Task 5: Fold
- **Action**: rewrite `FlipPageView` painting: outgoing top half and incoming bottom half static, the bottom half lifting about the centre line until edge-on, then the incoming top half coming down; shade the flap and the halves under it
- **Validate**: widget test; emulator swipe at a slow pace shows the hinge at the centre

## Validation
```bash
cd app && flutter analyze && flutter test && flutter build apk --debug
```

## Risks
| Risk | Likelihood | Mitigation |
|---|---|---|
| SharedPreferences grows with bookmark bodies | low | bodies are ~20 KB; move to a file store if readers save hundreds |
| Fold rebuilds page copies during a turn | medium | images come from the memory cache; copies are built only while a turn is in flight |
| Offline test impossible on the emulator | medium | try airplane mode; unit test covers the fallback |

## Acceptance
- [x] All tasks complete (2026-11-18)
- [x] Validation passes: `flutter analyze` clean, 36 tests green; on the emulator the centre-hinged fold shows mid-swipe, a bookmarked story appears in Saved, Dark applies everywhere and survives a restart, and a cold start in airplane mode shows the cached feed with the Offline banner
- [x] Patterns mirrored, not reinvented
