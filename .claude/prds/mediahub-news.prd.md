# Mediahub News

## Problem
Readers of four related WordPress news sites (hundreds of thousands of articles) have to
visit four websites to follow the subjects they care about, and the sites have no mobile
reading experience comparable to Flipboard. Left unsolved, readers scatter and return less.

## Evidence
- Assumption — needs validation via the four sites' analytics (mobile share, return visits)
  and a short survey of existing readers.

## Users
- **Primary**: a regular reader of one or more of the four sites, on a phone, who wants the
  latest news plus the categories and tags they follow in one place, with no sign-up.
- **Not for**: editors (publishing stays in WordPress), advertisers, desktop readers.

## Hypothesis
We believe **a Flipboard-style app that merges the four sites into one personalised,
latest-first feed** will **make following these sites easier than visiting them** for
**their existing mobile readers**.
We'll know we're right when **TBD — e.g. 30-day retention and articles read per session,
to be set once the sites' current mobile metrics are known**.

## Success Metrics
| Metric | Target | How measured |
|---|---|---|
| Articles opened per session | TBD | app analytics |
| 30-day retention | TBD | app analytics |
| Feed page load (20 items, 4 sites) | under 2 s on 4G | field timing |

## Scope
**MVP**
- Onboarding in three steps (design canvas): role (preselects topics), pick at least 3 categories or tags (popular ones, merged across the 4 sites), then sources (which of the 4 sites to read) and a notification choice that is only recorded.
- Home feed order: a switch above the feed with Για σένα (the ranked For You feed, default), Δημοφιλή (most viewed on the sites over the last 7 days) and Νεότερα (strictly newest); the choice is remembered (2026-12-23).
- For You feed: cover story plus card pages in twelve layouts that take turns (2026-12-23), vertical card-stack page transition, pull to refresh, infinite paging.
- Sections tab (design canvas screen 05, 2026-12-22): one list of ten curated topics that each span several categories of the sites, with the sites' favicons and Follow/Following in place, then anything else the reader follows. A switch shows them as boxes with photos instead, and the choice is kept on the device. The search field filters all topics and, on submit, searches the stories of the sites.
- Article reader: hero image, title, source, author, date, body HTML with image captions, share, "open on site", then up to three related stories from the article's first category or tag.
- Bookmarks stored on the device; last loaded feed readable offline.
- WordPress bridge plugin installed on each site so one request returns a complete card.
- Topic tiles (Explore, Following, picker) show the featured image of the topic's newest post. For You inserts a "Topics to follow" page after every eight story pages with popular topics the reader does not follow yet.
- Profile tab: light/dark/system appearance, text size (small to larger, applied to cards and reader), Help (version, sources, contact, privacy policy). Account rows (sign in or create account, log out, delete account) on Firebase Authentication with e-mail and password (ADR 0003); an account is an identity only, sync is a later decision.

**Out of scope**
- Accounts, sync, likes, comments, user magazines — needs a backend; revisit after MVP.
- Push notifications, ads, analytics beyond basic screen views — not asked for. The onboarding records a notification preference for later; nothing is sent.
- Second platform (iOS or Android, whichever is not first) and web — after the first ships.
- Editorial tools in the app — publishing stays in WordPress.

## Delivery Milestones
| # | Milestone | Outcome | Status | Plan |
|---|---|---|---|---|
| 1 | Bridge plugin live on the 4 sites | Each site's REST API returns card-ready posts | complete (2026-11-18) | — |
| 2 | Feed and reader | Install app, see latest news from 4 sites, read an article | complete (2026-11-18, verified on the Android emulator) | .claude/plans/mediahub-news-feed-and-reader.plan.md |
| 3 | Topics and personalisation | Pick topics at onboarding, For You reflects them, Following tab | complete (2026-11-18, verified on the emulator) | .claude/plans/mediahub-news-topics.plan.md |
| 4 | Explore and search | Popular categories/tags and cross-site search | complete (2026-11-18, verified on the emulator) | .claude/plans/mediahub-news-explore.plan.md |
| 5 | Flipboard feel | Page flip animation, cover story, offline cache, dark mode | complete (2026-11-18, verified on the emulator) | .claude/plans/mediahub-news-flipboard-feel.plan.md |
| 6 | Store release | Signed build in the store(s) with listing assets | in-progress (release build, icon, splash, signing wiring and listing material done 2026-11-19 and verified on the emulator; the owner creates the upload key and uploads, see docs/release.md) | .claude/plans/mediahub-news-store-release.plan.md |
| 7 | Profile screen | Profile tab with appearance, text size and help; account rows after ADR 0003 | in-progress (settings, help and Firebase Auth account rows built 2026-12-21; the owner creates the Firebase project and adds its config, docs/release.md section 7) | — |
| 8 | Design restyle | Every screen but the For You feed follows the owner's design canvas (light bottom bar, 32 sp titles, pill buttons, list rows, settings cards); topic tiles keep their images in the canvas's 14 dp card | complete (built 2026-12-21, merged as PR #6; yellow control accent decided 2026-12-22, ADR 0002 amended) | — |
| 9 | Canvas screens left out of the restyle | 3-step onboarding (role, topics, sources and notifications), a 4-tab bar with Following and Explore merged into one Sections tab, related stories and image captions in the reader | in-progress (built 2026-12-22, verified on the emulator; pull request pending) | — |

## Open Questions
- [x] The four site URLs: businessvoice.gr, startupper.gr, govnews.gr, greenbusiness.gr (2026-11-18). They share some names ("Νέα", "Ελλάδα", "Επιχειρήσεις") but their top categories are mostly layout helpers ("SLIDER", "Featured 1", "homepage slider"), so the topic picker needs curation, not raw counts.
- [x] Platform: decided 2026-11-18 — Flutter for Android and iOS (docs/adr/0001-flutter-for-both-platforms.md).
- [x] App language(s): Greek only, no English option (decided 2026-12-23).
- [ ] Should "popular" ever mean most-read (needs view tracking) rather than most posts?
- [ ] Brand: logo, accent colour, app icon for "Mediahub News".
- [x] Accounts: Firebase Authentication, e-mail and password (decided 2026-12-21, docs/adr/0003). What an account syncs is still open.

## Risks
| Risk | Likelihood | Impact | Mitigation |
|---|---|---|---|
| WordPress REST API slow on tables with hundreds of thousands of posts | medium | feed feels slow | measure first; then add `no_found_rows` for app requests, server caching |
| Old posts lack the `medium_large` image size | medium | heavy images, slow cards | plugin falls back to what exists; regenerate thumbnails if needed |
| Security/caching plugins on a site block or cache the REST API wrongly | medium | empty or stale feed | test each site's `/wp-json/wp/v2/posts` before building |
| Flipboard look copied too closely (logo, name, red) | low | brand confusion | own name, colour and icon; copy interaction, not identity |

---
*Status: DRAFT — requirements only. Implementation planning pending via /plan.*
