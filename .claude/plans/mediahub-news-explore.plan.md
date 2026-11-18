# Plan: Mediahub News — Explore and search

**Source PRD**: .claude/prds/mediahub-news.prd.md
**Selected Milestone**: 4 — Explore and search (popular categories/tags and cross-site search)
**Complexity**: Small

## Summary
Add an Explore tab: a search box that queries all four sites' `?search=` and merges the results
newest first, with matching topics as chips above the stories, and below the box the popular
topics (the same merged, filtered list as the picker) to browse and follow.

## Patterns to Mirror
| Category | Source | Pattern |
|---|---|---|
| Search | `docs/flipboard-reference.md` §3 | search box, results with topic matches first, then stories |
| Topics | `app/lib/ui/onboarding/topic_picker_screen.dart` | `TopicTile` grid, `TopicRepository.popular()` |
| Data | `app/lib/data/feed_repository.dart` | one stream per site; `FeedQuery` variants; dedupe; per-site errors |
| Cards | `app/lib/ui/feed/article_card.dart` | `PostCard(compact: true)` rows |

## Files to Change
| File | Action | Why |
|---|---|---|
| `app/lib/data/feed_repository.dart` | UPDATE | `FeedQuery.search(query)`; streams pass `search=` |
| `app/lib/ui/explore/explore_screen.dart` | CREATE | search field, popular topics grid, results list with "More results" |
| `app/lib/ui/home/home_shell.dart` | UPDATE | Explore destination between Home and Following |
| `app/test/feed_repository_test.dart` | UPDATE | search query fans out to every site with `search=` |

## Validation
```bash
cd app && flutter analyze && flutter test && flutter build apk --debug
```

## Risks
| Risk | Likelihood | Mitigation |
|---|---|---|
| WordPress search is slow on 160k-post tables | medium | first page only, 10 per site; "More results" on demand |
| Greek search needs accents to match | medium | WordPress handles its own collation; note for the plugin later |

## Acceptance
- [x] All tasks complete (2026-11-18)
- [x] Validation passes: `flutter analyze` clean, 31 unit tests green; on the emulator the Explore tab shows the search box and popular topics, and "Bitcoin" returns stories from Business Voice, Startupper and GovNews newest first
- [x] Patterns mirrored, not reinvented
