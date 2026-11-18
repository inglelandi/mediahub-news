# Plan: Mediahub News — Feed and reader

**Source PRD**: .claude/prds/mediahub-news.prd.md
**Selected Milestone**: 2 — Feed and reader (install the app, see latest news from the 4 sites, read an article)
**Complexity**: Medium

## Summary
Create the Flutter project and the thinnest vertical slice that proves the Flipboard feel: fetch
the newest posts from the four WordPress sites through the bridge field, merge them, pack them
into flip pages (cover, two-up, three-up), flip vertically, and open an article in a native
reader. Topics, personalisation, Explore and bookmarks are later milestones; the data layer is
shaped so they slot in without rework.

## Patterns to Mirror
| Category | Source | Pattern |
|---|---|---|
| Naming | none in repo yet | Standard Flutter layout: `lib/data`, `lib/ui`, `test/`; snake_case files, one widget per file |
| Feed numbers | `docs/flipboard-reference.md` §4 | first fetch 10 items per site, load 20 more, prefetch when 10 pages from the end, 45 s timeout |
| Page packing | `docs/flipboard-reference.md` §4 | first page is a cover; a page holds 1 to 3 items; no template repeats more than twice in a row |
| Type and colour | `docs/flipboard-reference.md` §7 | title 22 sp (4 lines), publisher 15 sp, excerpt 14 sp serif; text `#262626` / `#555555` / `#747474`; surfaces white / `#F7F7F7`; dark `#141414` |
| REST contract | `wordpress/mediahub-bridge/README.md` | `_fields=id,date,link,title,excerpt,categories,tags,mediahub`, 20 per page; article body via `posts/{id}` |
| Errors | none yet | Repository returns data or a typed failure the UI shows as "Couldn't load, pull to retry" |
| Tests | none yet | `flutter test`; pure-Dart tests for parsing, merging and page packing against JSON fixtures |

No existing Dart code exists in this repository, so conventions are set here, not copied.

## Files to Change
| File | Action | Why |
|---|---|---|
| `app/` (Flutter project `mediahub_news`) | CREATE | `flutter create --org <TBD> --platforms android,ios app` |
| `app/pubspec.yaml` | UPDATE | add `http`, `cached_network_image`, `flutter_widget_from_html_core`, `url_launcher`, `share_plus`, `google_fonts`, `intl`; dev `flutter_lints` |
| `app/lib/sources.dart` | CREATE | the four site entries (name, base URL, favicon); placeholders until the URLs are known |
| `app/lib/data/models.dart` | CREATE | `Article`, `Topic`, `Source` plain classes with hand-written `fromJson` |
| `app/lib/data/wp_api.dart` | CREATE | one class: `latest(page)`, `article(id)`; builds the URLs from the README contract; 45 s timeout |
| `app/lib/data/feed_repository.dart` | CREATE | fan-out to the 4 sites, merge newest-first, dedupe by link, paging state, in-memory cache |
| `app/lib/ui/theme.dart` | CREATE | colour and text tokens from §7; light and dark |
| `app/lib/ui/feed/page_packer.dart` | CREATE | pure function: list of articles → list of pages (cover, two-up, three-up) with the repeat rule |
| `app/lib/ui/feed/flip_page_view.dart` | CREATE | vertical `PageView` with a fold transform; one off-screen page; swipe-up hint on page 1 |
| `app/lib/ui/feed/article_card.dart` | CREATE | cover card and post card per §4 sizes; publisher line = site name + favicon + relative time |
| `app/lib/ui/feed/feed_screen.dart` | CREATE | pull to refresh, load more near the end, error and empty states |
| `app/lib/ui/reader/reader_screen.dart` | CREATE | hero image, title, source, author, date, HTML body, share, "Open on site" |
| `app/lib/main.dart` | UPDATE | theme, routes (feed, reader) |
| `app/test/fixtures/posts_page.json` | CREATE | one real `posts` page from a site with the plugin active (public data) |
| `app/test/models_test.dart` | CREATE | parsing of title/excerpt HTML entities, `mediahub.image == null`, missing tags |
| `app/test/feed_repository_test.dart` | CREATE | merge order, dedupe, failure of one site does not empty the feed |
| `app/test/page_packer_test.dart` | CREATE | first page is a cover, 1–3 items per page, repeat rule, leftover items |

## Tasks
### Task 0: Toolchain
- **Action**: install Flutter stable on this PC (needs the owner's go-ahead for the download), `flutter doctor`, accept Android licences, confirm emulator `Medium_Phone_API_37.0` boots.
- **Mirror**: n/a
- **Validate**: `flutter doctor -v` shows Flutter and Android toolchain green; iOS toolchain stays red on Windows.

### Task 1: Project and data layer
- **Action**: `flutter create`, add packages, write `sources.dart`, `models.dart`, `wp_api.dart`, `feed_repository.dart` and their tests from a fixture.
- **Mirror**: README contract; §4 fetch numbers.
- **Validate**: `flutter test` green; a debug print of the first 10 merged titles from the real sites.

### Task 2: Theme, page packing, cards
- **Action**: `theme.dart`, `page_packer.dart` with tests, `article_card.dart` (cover + post variants).
- **Mirror**: §7 tokens, §4 card anatomy.
- **Validate**: `flutter test`; visual check on the emulator at 390 px width.

### Task 3: Flip feed screen
- **Action**: `flip_page_view.dart` (fold about the horizontal centre, 300 ms, snap), `feed_screen.dart` with refresh, load-more, error state.
- **Mirror**: Flipboard's one off-screen page, swipe-up hint, pull to refresh.
- **Validate**: 60 fps in the emulator's performance overlay while flipping 20 pages; no jank warnings in the console.

### Task 4: Reader
- **Action**: `reader_screen.dart`; open from any card; share and "Open on site".
- **Mirror**: §5 (reader first, web fallback).
- **Validate**: three articles from different sites render body, images and links; a post without a featured image renders without a hero.

## Validation
```bash
cd app && flutter analyze && flutter test
flutter run -d emulator-5554
```

## Risks
| Risk | Likelihood | Mitigation |
|---|---|---|
| Site URLs unknown at build time | high | placeholder entries in `sources.dart`; the app runs against any WordPress site with the plugin; swap URLs when known |
| One site slow or down | medium | per-site timeout and independent failure; feed shows what arrived |
| `excerpt.rendered` contains `[&hellip;]` or shortcodes | high | strip tags and entities in `Article.fromJson`; tested |
| Fold animation janky on low-end phones | medium | `RepaintBoundary` per page, cached images, one off-screen page |
| WordPress HTML with embeds/galleries | medium | core HTML widget renders text, images, links; everything else falls back to "Open on site" |

## Acceptance
- [x] All tasks complete (2026-11-18; Flutter 3.50 installed, project under `app/`)
- [x] Validation passes: `flutter analyze` clean, 19 unit tests green, debug APK runs on `Medium_Phone_API_37.0` against the four real sites (40 items, no errors; cover, two-up, three-up pages and the reader verified by screenshot)
- [x] Patterns mirrored, not reinvented

## Learned while building
- Flutter 3.50 deprecates `package:flutter/material.dart`; import `package:material_ui/material_ui.dart` (and `flutter/foundation.dart` for `kDebugMode`).
- WordPress fills `_embedded` only when `_fields` also lists `_links`; the bridge plugin makes this moot on the real sites.
- Favicons are `.ico`, which Flutter cannot decode; publishers show a lettered badge until PNG logos exist.
- Barlow has no Greek glyphs; Fira Sans Condensed does, so it is the headline face.
- Pure newest-first lets the busiest site fill the first pages; `FeedRepository.spreadSources` caps a site at two consecutive slots.
