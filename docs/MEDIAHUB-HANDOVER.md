# Mediahub News — complete handover (as of 22 December 2026)

Everything a new Claude Code session or a new project folder needs to continue the Mediahub News app: what it is, how it is built, what is on `main`, every decision, the working rules, the toolchain on this PC, and what is still open. Written at the end of the session that ran from 2 December to 22 December 2026.

---

## 1. The product

**Mediahub News** is a Flipboard-style news reader for Android and iOS, one Flutter codebase. It merges the articles of four Greek WordPress sites into one personalised, latest-first feed with followable categories and tags.

- **Sites:** businessvoice.gr, startupper.gr, govnews.gr, greenbusiness.gr. Listed in `app/lib/sources.dart`.
- **Backend:** each site's WordPress REST API plus the `wordpress/mediahub-bridge` plugin (active on all four since 2026-11-18), which makes one request return a card-ready post (`mediahub` field with image, author, reading time). No own server. Accounts live in Firebase Authentication (e-mail + password, ADR 0003).
- **Readers:** mobile readers of the four sites who want one app instead of four websites.
- **Content language:** Greek. **UI language:** English for now; Greek / English / both is still undecided.
- **Application ID:** `com.mediahubnews.app` on both platforms. **Version:** `1.0.0+1` in `app/pubspec.yaml`.
- **Repo:** private GitHub `inglelandi/mediahub-news`. Local checkout: `C:\Users\User\Documents\app skill plugins` (git root; the Flutter app is under `app/`).
- **Design canvas:** the owner's Claude artifact `https://claude.ai/artifact/W5UPHwVZrHJNa64JMtx46L`. Every screen except the home feed follows it (see §5).

## 2. Screens, as on `main` today

| Tab / screen | What it does | Code |
|---|---|---|
| Onboarding (first launch) | 3 steps: role, topic picker (image tiles), sources + notifications preference | `app/lib/ui/onboarding/` (`role_step_screen.dart`, `topic_picker_screen.dart`, `sources_step_screen.dart`, `onboarding_header.dart`) |
| **Αρχική / For You** (home) | Card-stack pager of story pages ranked latest-first with followed topics boosted; a "Topics to follow" page after every eight story pages; offline cache of the last feed | `app/lib/ui/feed/` (`card_stack_page_view.dart`, `feed_screen.dart`, `page_packer.dart`, `article_card.dart`), `app/lib/data/feed_cache.dart` |
| Sections | Search field over ten curated topics (`app/lib/data/sections.dart`) with site favicons and Follow, then other followed topics, as a list or (switch, remembered) as boxes with photos; submitting a search also finds stories | `app/lib/ui/sections/`, topic feed in `app/lib/ui/following/` |
| Saved | Bookmarks on device, swipe to remove, "Offline" meta | `app/lib/ui/saved/` |
| Profile | Account rows (sign in / create account, log out, delete account) via Firebase Auth; Appearance System/Light/Dark; text size Small→Larger; Help | `app/lib/ui/profile/` (`profile_screen.dart`, `account_rows.dart`, `help_screen.dart`) |
| Reader | Hero image, title, source, author, date, body HTML, share, "Open on site", related stories with image captions | `app/lib/ui/reader/`, `app/lib/data/related.dart` |
| Bottom bar | 4 tabs: Αρχική, Sections, Saved, Profile; light bar, yellow mark over the active tab | `app/lib/ui/home/home_shell.dart` |

Shared UI kit: `app/lib/ui/kit.dart` (pill buttons, list rows, segmented control, search field, topic chip, topic tile). Theme and tokens: `app/lib/ui/theme.dart`. Data layer: `app/lib/data/` (models, WordPress client, feed repository with ranking, topics with `latestImage`, preferences). Services wiring: `app/lib/services.dart`. Tests: `app/test/` (account rows, card stack, feed repository, help screen, models, page packer, preferences, related, topics; 41+ tests, all green on `main`).

## 3. Repo layout

- `CLAUDE.md` — project instructions, skill map, working rules (read first in every session)
- `docs/flipboard-reference.md` — evidence from the real Flipboard APK, what Mediahub keeps or drops, feed ranking rule
- `docs/adr/` — 0001 Flutter for both platforms; 0002 application ID and brand colour (amended 2026-12-22 with the yellow control accent); 0003 accounts in Firebase Auth; `README.md` index
- `docs/release.md` — §1 upload key, §2 build, §3 Play Console first release, §4 later releases, §5 iOS (needs a Mac), §6 regenerating icons and graphics, §7 Firebase (accounts), §8 GitHub Releases from CI
- `.github/workflows/release.yml` — after each merge to `main`, builds the release APK and AAB and publishes them on a GitHub Release (signing secrets described in `docs/release.md` §8)
- `docs/store/` — Play listing texts (Greek + English), privacy policy, icon, feature graphic, screenshots
- `.claude/prds/mediahub-news.prd.md` — requirements and the milestones table (see §4)
- `.claude/plans/` — one plan per milestone 2–6
- `wordpress/mediahub-bridge/` — the bridge plugin; its README lists the REST URLs the app calls (`/wp-json/wp/v2/posts?…&_fields=…,mediahub`, categories and tags by count, single post)
- `app/` — the Flutter app (see §2); `app/assets/brand/` holds the icon SVGs and rendered PNGs (not bundled)
- `docs/MEDIAHUB-HANDOVER.md` — this file

## 4. Milestones and state

| # | Milestone | State |
|---|---|---|
| 1 | Bridge plugin live on the 4 sites | complete 2026-11-18 |
| 2 | Feed and reader | complete 2026-11-18 |
| 3 | Topics and personalisation | complete 2026-11-18 |
| 4 | Explore and search | complete 2026-11-18 |
| 5 | Flipboard feel (page transition, cover story, offline cache, dark mode) | complete 2026-11-18; flip replaced by card stack 2026-12-02 |
| 6 | Store release | in progress: release build, icon, splash, signing wiring, listing texts done; **owner creates the upload key and uploads** (`docs/release.md`) |
| 7 | Profile screen | in progress: settings, Help and Firebase Auth account rows built; **owner creates the Firebase project and adds `google-services.json`** (`docs/release.md` §7) |
| 8 | Design restyle after the canvas | complete 2026-12-21/22 |
| 9 | Canvas screens left out of the restyle (onboarding, Sections tab, related stories) | built and merged 2026-12-22; PRD row still says "pull request pending", update it |

`main` is at `a081aef` (Merge pull request #8). All nine pull requests are merged:

| PR | Title | Merged |
|---|---|---|
| 1 | feat(feed): card-stack page transition instead of the flip | 2026-12-02 |
| 2 | fix(feed): hide the page left behind once a card-stack move ends | 2026-12-02 |
| 3 | feat(profile): Profile tab with appearance, text size and help | 2026-12-21 |
| 4 | feat(profile): accounts on Firebase Authentication (ADR 0003) | 2026-12-21 |
| 5 | feat(topics): featured images on topic tiles and "Topics to follow" pages | 2026-12-21 |
| 6 | feat(ui): restyle every screen but the For You feed after the design canvas | 2026-12-22 |
| 7 | feat(ui): yellow control accent from the design canvas (ADR 0002 amended) | 2026-12-22 |
| 8 | docs: commit and open pull requests without asking; the owner merges | 2026-12-22 |
| 9 | feat: onboarding steps, Sections tab and related stories (stacked on #7, reached `main` through it) | 2026-12-22 |

Feature branches were left in place on GitHub; none is needed any more.

## 5. Design decisions

- **Brand colour** petrol teal `#0E7C86` (`MhColors.accent`): app icon, splash. Source marks are the sites' favicons (`app/assets/sources/`) since 2026-12-22. Icon: an M built from four bars, source `app/assets/brand/icon.svg`.
- **Control accent** yellow `#FFCC00` (`MhColors.highlight`, the theme's `primary`, ink text on it): active tab mark, text-size slider, picker selection and selected states outside the feed. Decided 2026-12-22 from the canvas; ADR 0002 amended.
- **Fonts** (must cover Greek): Fira Sans Condensed for headlines, Source Serif 4 for excerpts and article body (18 sp), Fira Sans for UI text outside the feed (added 2026-12-21; a third family fetched at first launch, so an offline first launch shows the platform font until it arrives). Literata from the canvas was not adopted.
- **Home feed stays as it is.** The owner's instruction for the restyle: everything like the canvas except Αρχική. Card stack: the outgoing page stays pinned, shrinks 6 % and darkens; the incoming page slides over it with 20 dp top corners and a shadow.
- **Topic tiles**: image of the topic's newest post, 14 dp corners, 12 dp gaps, condensed 17 sp title, "N sites" line. One shared tile everywhere, including the feed's "Topics to follow" page (owner's choice 2026-12-22).
- **Canvas parts deliberately not built:** a Collections tab; Profile toggles for Sources, Notifications, Language and Terms. Canvas parts built: 3-step onboarding, merged Sections tab (4-tab bar), related stories with image captions.
- Flipboard tokens and layouts kept or dropped are listed in `docs/flipboard-reference.md`.

## 6. Architecture and process decisions

| Date | Decision | Record |
|---|---|---|
| 2026-11-18 | Flutter for Android and iOS from one codebase | ADR 0001 |
| 2026-11-19 | Application ID `com.mediahubnews.app`; brand colour teal | ADR 0002 |
| 2026-12-02 | Card-stack transition instead of the page flip | `docs/flipboard-reference.md`, PRD |
| 2026-12-02 | `main` changes only by merging a pull request; the owner reviews and merges | `CLAUDE.md` rule 6 |
| 2026-12-21 | Accounts in Firebase Authentication (e-mail + password); an account is an identity only, sync is a later decision | ADR 0003 |
| 2026-12-21 | Release APK/AAB published on a GitHub Release after each merge to `main` | `.github/workflows/release.yml` |
| 2026-12-22 | Yellow control accent; Fira Sans UI font; shared topic tile | ADR 0002 amendment, PRs 6–7 |
| 2026-12-22 | **Claude commits, pushes and opens pull requests without asking.** The owner merges. Claude merges only when the owner types "merge the pull request" (then `gh pr merge --merge`, branches left in place). Still ask before force-pushes, branch deletion, store uploads or anything else destructive or outward-facing | `CLAUDE.md` rule 6, PR #8 |

## 7. Working rules (from `CLAUDE.md`)

1. Load the skills in the skill map before non-trivial work and name them in the reply. Flutter: `ecc:dart-flutter-patterns`, `ecc:flutter-build`, `ecc:flutter-test`. Workflows: new feature `ecc:orch-add-feature`, bug `ecc:orch-fix-defect`, change behaviour `ecc:orch-change-feature`, refactor `ecc:orch-refine-code`.
2. Ponytail mode: the smallest complete change, no unrequested features; end each reply with what was skipped and the risk.
3. Tests for new logic, `/code-review` on the diff, `/security-review` when touching auth, user data or APIs.
4. Work on a branch off a freshly fetched `main`; commit, push and open the PR without asking; never merge unasked.
5. Record hard-to-reverse decisions as ADRs (`ecc:architecture-decision-records`, next number 0004).
6. Credentials: never handle passwords, API keys, tokens or keystore passwords; the owner enters them. GitHub auth via `gh` device flow only. The owner's e-mail is private, used only for git authorship.
7. The owner often follows over Remote Control: closing messages must carry the full question and the choices.

## 8. Toolchain on this PC

- **Flutter 3.50 stable** at `C:\Users\User\flutter\bin\flutter` (not on PATH). Import `package:material_ui/material_ui.dart` everywhere, never `package:flutter/material.dart` (Flutter 3.50 deprecates it and `google_fonts` then returns an incompatible `TextTheme`).
- **Android SDK 36** at `%LOCALAPPDATA%\Android\Sdk`, licences accepted, no `cmdline-tools`. `adb` in `platform-tools`. Emulator `Medium_Phone_API_37.0` (emulator-5554, 1080×2400). No Mac, so no iOS builds here.
- **Commands** (run in `app/`): `flutter analyze`, `flutter test`, `flutter build apk --debug`, then

  ```powershell
  & "$env:LOCALAPPDATA\Android\Sdk\platform-tools\adb.exe" install -r build\app\outputs\flutter-apk\app-debug.apk
  ```

- **Check every debug build for "√ Built".** A failed build leaves the previous APK installed; two builds once failed silently behind `| tail`. Cause then: a stale Gradle debug resource cache ("resource drawable/launch_background not found"); fix: delete `app/build/app/intermediates/incremental/debug` and `app/build/app/intermediates/merged_res/debug` and rebuild.
- **Emulator:** launch detached with PowerShell `Start-Process` (a Bash background launch dies with its shell). `-gpu swiftshader_indirect -no-snapshot` gives reliable screengrabs; the default GPU path garbles mid-animation frames. The quick-boot snapshot restores whatever app was installed when the emulator was last closed cleanly, so after an install close it with its window X, or check `adb shell dumpsys package com.mediahubnews.app | grep lastUpdateTime`. If the app sits on the launch screen after an install: `adb shell am force-stop com.mediahubnews.app` and relaunch. From Git Bash, prefix `adb` calls with `MSYS_NO_PATHCONV=1`; `adb exec-out screencap -p > file` for frames; `input motionevent DOWN/MOVE/UP` for held drags.
- **gh CLI:** `%LOCALAPPDATA%\Microsoft\WinGet\Packages\GitHub.cli_Microsoft.Winget.Source_8wekyb3d8bbwe\bin\gh.exe`. No CI checks run on pull requests; the release workflow runs on merges to `main`.
- **Widget tests:** `find.text` skips pages outside the visible region of a `PageView`; use `skipOffstage: false` to find `Offstage` widgets. `matchesGoldenFile` with `--update-goldens` renders a frame offline when the emulator is unreliable.
- Git warns "LF will be replaced by CRLF" on touched files; harmless. Several sessions may share this checkout: check `git branch --show-current` and `git status` before editing, and use a temporary `git worktree` for a change on another branch.

## 9. History in brief

- **18–19 Nov 2026:** milestones 1–6 built (bridge plugin, feed and reader, topics, explore, Flipboard feel, store-release prep). Flutter chosen (ADR 0001), ID and brand colour (ADR 0002).
- **2 Dec:** page flip replaced by the card-stack transition (PR #1); overlap-after-settle bug fixed with `Offstage` (PR #2); pull-request workflow adopted; emulator quick-boot and detached-launch lessons learned.
- **21 Dec:** Profile tab with appearance, text size and Help (PR #3); Firebase Auth accounts (ADR 0003, PR #4); release workflow added; featured images on topic tiles and "Topics to follow" pages (PR #5); every screen but the home feed restyled after the canvas, with three review-found bugs fixed on the way (PR #6).
- **22 Dec:** owner decided yellow accent, Fira Sans, shared tile (PR #7); commit-without-asking rule (PR #8); onboarding steps, Sections tab and related stories (PR #9, merged via #7). All merged; `main` at `a081aef`.

## 10. Open items and next steps

**Owner actions**
- Create the Android upload key and upload the first release (`docs/release.md` §1–3). iOS needs a Mac or a macOS CI runner (§5).
- Create the Firebase project and add `google-services.json` so accounts work on a device (`docs/release.md` §7).
- Name the support e-mail and publish the privacy policy. `app/lib/ui/profile/help_screen.dart` still has placeholders (the privacy URL currently guesses `https://businessvoice.gr/mediahub-news-privacy/`), and `docs/store/privacy-policy.md` and `play-listing.md` still say "[publisher e-mail address]".
- Decide the UI language (English, Greek or both).

**Code follow-ups**
- Topic lists still offer topics of a site the reader disabled in onboarding, which then open an empty feed (flagged by the PR #9 session).
- Not re-checked on the emulator: the yellow accent (PR #7) and the feed's late-arrival fix for suggestion pages (PR #5).
- No widget tests for the new UI kit (`kit.dart`) or the new onboarding screens; no test for the two-up card overflow fix (needs network images).
- PRD milestone 9 row still says "pull request pending"; set it to complete. Consider a `docs/release.md` note that the Fira Sans download happens at first launch.
- Topic picker still uses raw `orderby=count`, so helper categories such as "Νέα", "SLIDER", "Featured 1" and "homepage slider" can appear; a blocklist or an editor-curated list is still wanted (search results already filter them).
- Hero image caption in the reader needs a bridge field that does not exist yet; "Skip" on the picker step and sources toggles in Profile were left out of milestone 9.

**Risks noted**
- Yellow slider track on the light soft background has less contrast than the old ink one; darken the inactive track if it looks weak on a device.
- Changing the application ID after the first Play upload means a new listing; changing the brand colour means regenerating icons and screenshots (`docs/release.md` §6).

## 11. How to start the next session

1. Open the checkout, read `CLAUDE.md`, then this file.
2. `git fetch origin && git checkout main && git pull`, confirm `main` is at or after `a081aef`.
3. Run `flutter analyze` and `flutter test` in `app/` to confirm the baseline (41+ tests green).
4. Pick an item from §10, branch off `main`, build, verify on the emulator, open the PR, report the link. The owner merges.
