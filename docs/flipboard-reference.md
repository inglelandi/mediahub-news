# Flipboard reference for Mediahub News

Evidence base: the real Flipboard for Android, package `flipboard.app` 4.3.68 (versionCode 5526),
APKMirror bundle of 2026-11-13 (`base.apk` 28.1 MB plus ABI, DPI and 12 language splits), unpacked
with `unzip` and read with `aapt2` and `dexdump` from Android SDK build-tools 36.0.0. Nothing was run.
Each statement below is marked **observed** (seen in manifest, resources, assets or class/field
names) or **inferred** (a conclusion drawn from several observations). Code logic inside obfuscated
classes was not decompiled; see section 10 for what that leaves unknown.

Note: the first file supplied, `uptodown-flipboard.app.apk`, was Uptodown's store installer
(package `com.uptodown` 7.45) with zero Flipboard references. It was discarded.

## 1. Identity and stack (observed)

| Fact | Value |
|---|---|
| Package / version | `flipboard.app` 4.3.68 (5526), minSdk 32 (Android 12L+), targetSdk 37 |
| Code | 4 dex files, 26,811 classes; about 1,100 obfuscated top-level packages; named `flipboard.*` and `com.flipboard.*` classes survive where JSON or the manifest needs them |
| UI toolkit | Classic Android Views: 497 layouts, custom `FL*` widgets (`FLTextView`, `FLMediaView`, `FLStaticTextView`), `ViewPager`, `RecyclerView`; a Jetpack Compose bridge (`ComposeBridgeActivity`, `$stable` fields) for newer screens |
| Native code | Only comScore, Adjust's signer, AndroidX graphics-path, DataStore. The page flip is not native. |
| Third parties | Firebase (FCM, Analytics), Google Mobile Ads / Ad Manager, Amazon APS, Meta Audience Network, IMA, Media3/ExoPlayer, comScore, Adjust, Branch, Helpshift, LiveRamp, SourcePoint consent, Facebook SDK, Credentials API |
| Backend | "Flap" JSON API at `https://fbprod.flipboard.com/v1/...` (routes such as `v1/social/follow/{uid}`, `v1/social/like/{uid}`, `v1/flipboard/userInfo/{uid}`, `v1/curator/magazines/{uid}`, `v1/flipboard/sectionContentGuide/{uid}`); usage events to `ue.flipboard.com/usage`; assets on `cdn.flipboard.com`; images through the resizing proxy `ic-cdn.flipboard.com/<origin>/<hash>/_small.jpeg` and `_large.jpeg` |
| Permissions (22) | Internet, network state, coarse location (local topics), media-playback foreground service, notifications, biometrics, ad identifiers, install referrer |
| Reader mode | Mozilla `Readability.js` injected into the article WebView by `reader-extract.js`, result (`ReaderDocument{method,payload}`) rendered in `reader.html`. Config: `ReaderEnabled=true` |

Inferred: the app is a Java/Kotlin View-based client of a server that does all ranking and layout
hints; the client's own intelligence is the page-layout engine and the flip gesture.

## 2. First launch (observed)

Flow from the manifest and layouts: `LaunchActivity` → `FirstLaunchCoverActivity` →
`FirstLaunchCategoryPickerActivity` → `HomeCarouselActivity`.

- Cover (`first_launch_cover_brand`, strings `first_launch_cover_*`): "Welcome to Flipboard" at
  55 dp, "You can see everything from here" / "Discover and share the stories that matter to you"
  at 32 dp, value prop "Personalized for any interest", buttons "Get started" and "Log In"
  ("Existing account?"). No account is required to continue.
- Category picker (`first_run_pick_categories`, `first_run_category_tile`, `SelectCategoriesGrid`):
  header "What interests you?" (22 dp) and "Pick some content to get started" (20 dp); a grid of
  photo tiles (full-bleed image, dark scrim, 14 dp label); "Choose at least %d to continue" with
  `RequiredNumberOfFirstLaunchTopicsPickedFull = 3`; hint "Swipe up to continue".
- Tile source: `assets/<locale>/firstLaunchSections.json`, 18 categories for English:
  News*, Technology*, Flipboard Picks*, Design, Photography, Business, Sports, Style, Travel,
  Politics, Food, Music, Film, Gaming, Auto, Science, Home, Celebrity (* preselected). Each has
  `remoteid`, `imageURL`, selected/unselected tile images and a `selectedBackgroundColor`.
- Reminder notification if setup is abandoned: "You're nearly there! Finish setting up your
  personal magazine." (`FirstRunNotification*` config keys).

## 3. Home and navigation (observed)

- `HomeCarouselActivity` with layout `home_carousel`: a horizontal `HomeCarouselViewPager` of
  sections under a 32 dp `SlidingTitleLayout` title bar (17 dp sliding titles with an underline).
  Each page is one Section feed. Config caps the number of magazines/topics in Home
  ("You've reached the maximum number of magazines in your Home", `MaxFavoritesCount`).
- `bottom_nav_ui`: a `ViewFlipper` for the tab contents over a bottom bar coloured `#141414`.
  Copy names the tabs: Home ("home"), Following ("manage your local topics in the Following tab"),
  Explore ("search for more in the Explore tab", `explore_page_name = explore`), Notifications
  (`notifications_*` layouts) and Profile (`profile_*` layouts).
- Content guide / drawer (`content_drawer_*`, `SectionContentGuideHeaderView`): grouped lists of
  topics and magazines with "bricks" (image tiles) and a guide switcher.
- Search (`SearchPhoneActivity`, `search_*` layouts): auto-suggest, then tabbed results
  (topic, magazine, story, general) with "Explore more topics" and "Explore more interests".

## 4. The section feed (observed, the part Mediahub copies)

Activity `SectionActivity`; layouts `section_main`, `section_with_scrubber`, `section_scrubber`,
`section_cover`, `section_header_topic|profile|magazine`, `pull_to_refresh`, `pull_to_load_more`.

**Flip engine.** `flipboard.flip.FlipView` extends `FrameLayout` and exposes
`setOrientation`, `setOffscreenPageLimit`, `setAdapter`/`setFlipAdapter`, `getCurrentPageIndex`,
`setFlipState`, `canScrollVertically`, `getChildDrawingOrder`, `onInterceptTouchEvent`. Inferred:
a hand-rolled pager that draws two child pages and folds the outgoing one about the horizontal
centre line; vertical orientation in phone feeds. Companion `FLFlippableVideoView` keeps video
playing through a flip. `section_swipe_up_for_more_content = "Swipe up for more stories."`

**Pages are groups.** `flipboard.gui.section.Group` holds `items`, a `template`
(`SectionPageTemplate`), `score`, `pageType`, `pagebox`, `firstItemDisplayNumber`, `hideHeader`
and the heuristics `shouldFullBleedForPhone`, `MINIMUM_PROMINENCE_TO_CONSIDER_IMAGE`,
`MINIMUM_PROMINENCE_TO_CONSIDER_CAPTION`, `HEURISTIC_FACTOR_CHARACTER_HEIGHT_TO_WIDTH_RATIO`.
`SectionPageTemplate` has `name`, `areas`, `areasLandscape`, `types`, `minWidthDp/maxWidthDp`,
`minHeightDp/maxHeightDp`, `maxFrequency`, `allowedAsFirstPage`, `allowOverlayLogo`. Inferred:
the client packs the next few items into the best-scoring template (one, two or three areas),
limits how often a template repeats, and treats the first page specially.

**Cover page** (`section_cover`): full-bleed `FLMediaView`, four 48 dp icon buttons and a
`FollowButton` over the image, title up to 3 lines, description up to 8 lines, a face pile of
contributors, "Photo: %s" attribution. Cover title size `section_item_cover_title = 36 dp`.

**Item views** (`flipboard.gui.section.item.*`):
- `item_post_phone`: `FLMediaViewGroup` image, pinned tag, `TopicTagView`, a 12 dp caption pill on
  the image (`#99111111`), title `FLStaticTextView` up to 4 lines, `AttributionPublisher` one
  line, excerpt, 10 dp meta. Phone title sizes: large 29 sp, normal 22 sp, small 19 sp, tiny 16 sp;
  excerpt 14 sp (18 sp large); attribution 15 sp.
- `item_post_cover_phone`: full-bleed media, title up to 4 lines, `AttributionSmall`.
- `item_image_phone`, `item_status`, `item_autoplay_video`, `item_album`, `item_round_up`,
  `item_storyboard`, `item_rate_me`, `item_ad`, `similar_story`, `section_link_item_core`.
- Pageboxes (`item_pagebox_grid|list|paginated_carousel`): in-feed recommendation modules of
  topics or magazines, 3-line titles on image tiles.
- Follow discovery is injected at page index 5 (7 in Cover Stories):
  `FollowDiscoveryInjectAtPageIndex`.

**Second feed style ("NGL").** Layouts `package_item_generic_small|medium_or_large|full_page`,
`package_item_home_carousel_cover`, `package_header`, `package_see_more`, config `NGLFeedConfigs`,
`ForceNglForTopicSpaces`, `AdPacingNGL`. Inferred: a vertical scrolling card list (titles 13, 17
and 18 sp) used for some sections instead of the flip; the home cover page reuses it.

**Item action bar** (`item_action_bar`): caption up to 4 lines, comment decoration, attribution,
40 dp overflow button, `CoreActionsBar`. Actions in strings: Like, Comment, "Flip into Magazine",
Save, Share, "Show less like this", "Mute site" / "Mute %s", Block, Report, "View on Web".

**Fetching behaviour** (Android-phone values from `assets/config/config.json`, `idioms.aphone`):

| Key | Value |
|---|---|
| FeedFetchInitialItemCount | 10 |
| FeedFetchLoadMoreItemCount | 20 |
| FeedFetchLoadMorePagesFromEndCount | 10 (prefetch when 10 pages from the end) |
| FeedFetchTimeoutInterval | 45 s |
| InactiveAutomaticReloadInterval | 60 s |
| RefetchSectionsAndConfigJSONBackgroundDuration | 3600 s |
| MarkLastPageReadDelay | 0.5 s |
| MaxSavedItemCount | 30 |
| HistoryMaxItemCount | 400 |
| CoverStoriesFeedIdentifier | `auth/flipboard/coverstories` |
| EnablePersonalizeForYou | true |

## 5. Article view (observed)

`DetailActivity` with `detail_container`, `detail_container_hide_on_scroll`, `detail_item_image`,
`reader_view_bottomsheet`. The story opens in a WebView; a "Reader View" toggle runs Readability
and renders clean text ("Seeing intrusive ads or pop-ups? Tap here to remove them."). "View on Web"
is in the overflow. `similar_story` rows follow the article. `ViewHistoryActivity` keeps the last
400 read items in a Room database ("See the stories you've read on this device").

## 6. Data model (observed field names)

- `FeedItem` (extends `ItemFromServer`): sponsorship fields, `positionInFeed`, `itemInsertIndex`,
  `parentGroup`, `strippedTitle`, `strippedExcerptText`, `plainText`, `commentary`.
- `Image`: `smallURL/mediumURL/largeURL/xlargeURL` with widths and heights, `originalURL`,
  `original_width/height`, `focus`, `dominantColors`, `attribution`, `canSaveImage`, `videoURL`.
- `FeedSection`: `remoteid`, `title`, `description`, `feedType`, `image`, `tileImage`, author
  fields, `followers`, `itemCount`, `subsections`, `sourceURL`, `enumerated`, `brick`,
  `noContentDisplayStyle`, `magazineVisibility`, `canShare`.
- `FeedSectionLink`: `remoteid`, `title`, `type`, `feedType`, `image`, `topicTag`, `username`.
- `TocSection`, `Magazine`, `Author`, `TopicInfo` (`followers`, `followersFormatted`, `children`,
  `tileImage`), `SearchResultItem` (`category`, `categoryWeight`, `isFavicon`, `metricsDisplay`).
- `UserState.Data`: `mutedAuthors`, `mutedSourceDomains`, `hiddenURLStrings`, `tocSections`,
  `pushNotificationSettings`, `rateMeReply`. Inferred: personalisation negatives are a small
  per-user state object, not a server-side black box.

## 7. Visual tokens (observed)

| Token | Value |
|---|---|
| Brand red | `#F52828` (`brand_red`; dark `#9B1616`; selected `#A12828`; app icon background) |
| Text | primary `#262626`, secondary `#555555`, tertiary `#747474`, attribution grey `#AAAAAA`, link `#23CCFC` |
| Surfaces | primary `#FFFFFF`, secondary `#F7F7F7`, tertiary `#EEEEEE`; dark `#333333`, emphasis `#141414` (bottom bar) |
| Greys | 30 `#4C4C4C`, 40 `#666666`, 45 `#747474`, medium `#999999`, light `#CCCCCC`, lighter `#DDDDDD`, lightest `#EEEEEE` |
| Fonts | Fakt Flipboard (light, normal, medium, semibold, condensed bold, condensed black, semi-condensed medium), Tiempos Text (medium, semibold), Roboto Medium numbers. `section_excerpt_fontweight = normalSerif` |
| Type sizes | cover title 36 dp; post titles 29 / 22 / 19 / 16 sp; excerpt 14 sp; attribution 15 sp; action-bar attribution 12 sp; card-list titles 18 / 17 / 13 sp; headers 24 / 18 / 16 / 14 dp |
| Chrome | 48 dp icon buttons on covers, 40 dp overflow, 32 dp home title bar, 10 dp comment decoration |

Inferred: headlines in a condensed grotesque, excerpts in a serif, almost no borders, images do
the work.

## 8. Analytics vocabulary (observed enums)

Event categories: `firstlaunch`, `toc`, `section`, `item`, `magazine`, `search`, `social`,
`profile`, `personalize_for_you`, `push_message`, `widget`, `ad`. Actions include `enter`, `exit`,
`viewed`, `display_item`, `tap`, `swipe`, `flip`, `like`, `follow`, `unfollow`, `mute`, `show_less`,
`save_image`, `share`, `end_of_feed`, `reload`, `pagebox_display`, `pagebox_tap`. Useful as the
event list for Mediahub's own analytics later.

## 9. What Mediahub News keeps, changes, drops (Flutter, Android + iOS)

| Flipboard (observed) | Mediahub News MVP |
|---|---|
| 18 photo-tile categories, pick at least 3, swipe up to continue | Same screen, tiles = popular categories and tags from the 4 sites (merged by slug), pick at least 3 |
| Home carousel of followed sections with sliding titles | Home = "For You" page plus one page per followed topic, swipe sideways between them |
| Bottom tabs Home, Following, Explore, Notifications, Profile | Home, Explore, Following, Saved, Profile; since 2026-12-21 a light bar with a hairline above and a 3 dp accent mark over the active tab, after the owner's design canvas, instead of Flipboard's `#141414` bar |
| FlipView vertical page flip, pages packed by template with scores | Vertical `PageView` with a card-stack transition (the 3D fold was replaced on 2026-12-02: the next page slides up over the current one, which shrinks and dims underneath); templates: cover (1 item), then twelve that take turns, one to six stories each (`pageRotation` in `app/lib/ui/feed/page_packer.dart`, since 2026-12-23); same "first page is a cover" rule |
| Cover page 36 dp title on full-bleed image | Same |
| Post card: image, 22 sp title (4 lines), 15 sp publisher, excerpt | Same, publisher = site name + favicon, excerpt from `excerpt.rendered` |
| Fetch 10, load 20 more, prefetch 10 pages before the end | Same numbers, per site, merged |
| Action bar: like, comment, flip, share, show less, mute, view on web | Bookmark, share, "Show fewer from this topic", "Hide this site", "Open on site" |
| Reader View via Readability in a WebView | Native rendering of WordPress `content.rendered`; "Open on site" fallback |
| Read history (400), saved items (30) | Bookmarks only (device), reading history later |
| Magazines, comments, likes, accounts, ads, TV, widgets, local topics | Dropped for MVP |
| Fakt + Tiempos Text (licensed) | Free stand-ins with Greek glyphs: Fira Sans Condensed (headlines), Source Serif 4 (excerpts) |
| Brand red `#F52828` | Own accent colour (TBD) to avoid brand confusion; keep the grey and surface scale |

## 10. Feed ranking (first version, Mediahub's own; Flipboard ranks server-side)

score = recency x relevance, where recency = 1 / (1 + ageHours / 12) and
relevance = 1 + 1.0 per followed category on the post + 0.5 per followed tag.
Sort by score, then enforce: no more than 2 consecutive items from the same site, and the newest
post overall is always on page 1. Good enough until there is usage data.

## 11. Not analysed / unknown

- The flip animation maths and the template-scoring code live in obfuscated classes; only
  class, field and method names were read. A decompiler (jadx) would recover the logic if the
  fold ever needs to match pixel for pixel.
- The Compose-based screens (`ComposeBridgeActivity`) have no layout XML to read.
- Server-side ranking, A/B flags and the page templates JSON (fetched from the CDN) were not seen.
- iOS Flipboard was not analysed; the `idioms.ios` config block shows it shares the same settings.
