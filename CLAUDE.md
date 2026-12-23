# Project instructions

## The app (fill this in before the first build session)

- **Name:** Mediahub News
- **What it does, in one sentence:** A Flipboard-style news reader that merges the articles of four WordPress sites into one personalised, latest-first feed with followable categories and tags.
- **Who it is for:** Mobile readers of the four sites who want one app instead of four websites.
- **Platform:** Android and iOS from one Flutter codebase (decided 2026-11-18, `docs/adr/0001-flutter-for-both-platforms.md`)
- **Stack:** Flutter 3.50 stable (Dart 3), `material_ui` with own tokens (Flutter 3.50 deprecates `package:flutter/material.dart`; import `package:material_ui/material_ui.dart` everywhere, or `google_fonts` returns an incompatible `TextTheme`); `http`, `cached_network_image`, `flutter_widget_from_html_core`, `url_launcher`, `share_plus`, `google_fonts`, `firebase_core` + `firebase_auth` (accounts, decided 2026-12-21, `docs/adr/0003`; needs the owner's `google-services.json`, see `docs/release.md` section 7); backend is the four sites' WordPress REST API plus `wordpress/mediahub-bridge`; no own server
- **Toolchain on this PC:** Flutter SDK at `C:\Users\User\flutter` (not on PATH: run `C:\Users\User\flutter\bin\flutter` or add the folder to the user PATH); Android SDK 36 at `%LOCALAPPDATA%\Android\Sdk` with licences accepted but no `cmdline-tools`; emulator `Medium_Phone_API_37.0`; no Mac, so no iOS builds here. Commands: `flutter analyze`, `flutter test`, `flutter build apk --debug`, `adb install -r build/app/outputs/flutter-apk/app-debug.apk`; release builds and store steps in `docs/release.md`
- **Sources:** businessvoice.gr, startupper.gr, govnews.gr, greenbusiness.gr (bridge plugin active on all four since 2026-11-18; listed in `app/lib/sources.dart`)
- **Languages:** Greek only, content and UI, with no language option (owner's decision, 2026-12-23). Write UI strings in Greek, informal singular, with the wording of the design canvas; `main.dart` fixes the locale to `el`. Fonts must cover Greek: Fira Sans Condensed + Source Serif 4
- **Design references:** Flipboard for Android 4.3.68, analysed in `docs/flipboard-reference.md` (observed layouts, tokens, fetch numbers)

Decided 2026-11-19 (`docs/adr/0002`): application ID `com.mediahubnews.app` on both platforms, brand colour petrol teal `#0E7C86` (icon, splash), icon an M built from four bars, source `app/assets/brand/icon.svg`; amended 2026-12-22: control accent yellow `#FFCC00` (`MhColors.highlight`) on the active tab and selected states outside the feed. The sites' most-used categories include layout helpers such as "Νέα", "SLIDER", "Featured 1" and "homepage slider"; `app/lib/data/sections.dart` groups the real ones into ten curated topics by term id, so a category added on a site must be added there by hand. iOS builds need a Mac or a macOS CI runner.

## Repo layout

- `docs/flipboard-reference.md` — evidence from the real Flipboard APK, what Mediahub keeps or drops, feed ranking rule
- `docs/adr/` — architecture decisions (0001: Flutter for both platforms; 0002: application ID and brand colour; 0003: accounts in Firebase Auth)
- `docs/release.md` — upload key, release builds, Play Console and iOS steps for the owner
- `.github/workflows/release.yml` — after each merge to `main`, builds the release APK and AAB and publishes them on a GitHub Release (signing secrets in `docs/release.md` section 8)
- `docs/store/` — Play listing texts (Greek + English), privacy policy, icon, feature graphic, screenshots
- `.claude/prds/mediahub-news.prd.md` — requirements and milestones
- `.claude/plans/` — one plan per milestone; the current one is `mediahub-news-store-release.plan.md`
- `wordpress/mediahub-bridge/` — the bridge plugin for the four sites; its README lists the REST URLs the app calls
- `app/` — the Flutter app: `lib/data` (models, WordPress client, feed repository with ranking, topics, prefs), `lib/ui/feed` (card-stack pager; `page_packer.dart` picks one of twelve page layouts in turn, `story_page.dart` draws it, `article_card.dart` holds the cards), `lib/ui/reader` (article, related stories), `lib/ui/onboarding` (role step, topic picker, sources and notifications step), `lib/ui/home` (4-tab bottom bar), `lib/ui/sections` (Sections tab: search and the ten curated topics of `lib/data/sections.dart` with Follow), `lib/ui/following` (topic feed), `lib/ui/saved` (bookmarks), `lib/ui/profile` (account rows via Firebase Auth, appearance, text size, help), `lib/data/feed_cache.dart` (offline For You), `lib/services.dart`; `assets/brand/` (icon SVGs and the rendered PNGs the icon generator reads; only the `logo*.png` wordmarks are bundled), `assets/sources/` (the sites' favicons, `<source id>.png`); tests in `app/test`. Milestones 1–6 done on the Android side; the owner creates the upload key and uploads (`docs/release.md`); iOS needs a Mac

## How to work in this project

1. **Use skills first.** Before any non-trivial task, look up the phase in the skill map below and load the matching skill(s) with the Skill tool, then follow them. Name the skill(s) you used in your reply.
2. **Always load the platform's baseline skill** with any code task (see "Build"). For example `android-skills:android-dev` for every Android task.
3. **Pick the workflow by task type:** new feature `ecc:orch-add-feature`, bug `ecc:orch-fix-defect`, change existing behaviour `ecc:orch-change-feature`, refactor `ecc:orch-refine-code`, first version from a spec `ecc:orch-build-mvp`.
4. **Keep it small.** Ponytail mode is on: the smallest complete change, no unrequested features. `ponytail:ponytail-review` checks a diff for bloat.
5. **Test and review before calling work done:** tests for new logic, `/code-review` on the diff, `/security-review` when touching auth, payments, user data or APIs.
6. **Work on a branch, then commit, push and open a pull request without asking** (owner's instruction, 2026-12-22). `main` changes only by merging a pull request, and only the owner merges (decided 2026-12-02). Still ask before anything destructive or outward-facing beyond the PR: force-pushes, deleting branches, store uploads.
7. **Record decisions** that are hard to reverse with `ecc:architecture-decision-records`.

## Skill map

### 1. Idea, product and plan
| Need | Skill / agent |
|---|---|
| Validate the idea, go/no-go | `ecc:product-lens` |
| Market and competitors | `ecc:market-research`, `marketing:competitive-brief` |
| Requirements document | `ecc:plan-prd`, then `ecc:plan` |
| Acceptance criteria for vague asks | `ecc:intent-driven-development` |
| Multi-session build plan | `ecc:blueprint` |
| Hard trade-off decision | `ecc:council` |
| User research, interviews, synthesis | `design:user-research`, `design:research-synthesis` |
| Architecture | agents `ecc:planner`, `ecc:architect` |

### 2. Brand, design system and UI design
| Need | Skill |
|---|---|
| Design system from scratch (tokens, DESIGN.md) | `opendesigner:opendesigner` |
| Learn a look from a reference site or screenshot | `opendesigner:opendesigner-extract`, `panos-skills:extract-design-system` |
| Change the system later (dark mode, new component) | `opendesigner:opendesigner-extend` |
| Export tokens to CSS, Tailwind, Swift, Compose, Figma | `opendesigner:opendesigner-export` |
| Logo, app icon, favicon | `logo-design:logo-design`, iOS icon sets `ecc:ios-icon-gen` |
| Brand kit | `panos-skills:brandkit`, `ui-ux-pro-max:brand` |
| Screen and UI design quality | `impeccable:impeccable`, `ui-ux-pro-max:ui-ux-pro-max`, `taste-skill:taste-skill`, `anthropic-skills:frontend-design` |
| Premium / minimal / brutalist directions | `taste-skill:soft-skill`, `taste-skill:minimalist-skill`, `taste-skill:brutalist-skill` |
| Mobile screen mockups as images | `taste-skill:imagegen-frontend-mobile` |
| Screenshot or mockup to code | `taste-skill:image-to-code-skill` |
| Native-feeling mobile UI | `panos-skills:mobile-native`, iOS `panos-skills:apple-design`, Android `mobile-android-design`, `android-skills:android-ux` |
| Pick a UI component library | `panos-skills:pick-ui-library` |
| Clickable prototype | `panos-skills:prototype` |
| Design details that feel polished | `panos-skills:emil-design-eng`, `ecc:make-interfaces-feel-better` |
| Illustrations, icons, empty states | `opendesigner:opendesigner-illustrate`; original art `opendesigner:opendesigner-paint` |
| Themes for decks and docs | `theme-factory` |
| Adobe XD files | `adobe-xd`; Figma files: the Figma MCP tools |
| Design critique | `design:design-critique`, `panos-skills:break-ui` |
| Handoff spec for developers | `design:design-handoff`, `design:design-system` |

### 3. UX decisions and copy
| Need | Skill |
|---|---|
| Decide a flow, screen or offer from user psychology | `perception-first-design:solve` |
| Score an existing screen or page | `perception-first-design:evaluate` |
| "What happens if we…" | `perception-first-design:analyze` |
| Button labels, errors, empty states, onboarding text | `design:ux-copy` |
| Any copy that must not sound like AI | `unslop:unslop` (run as a final pass), `anthropic-skills:humanizer` |
| Translations and locale files | `ecc:i18n-sync` |

### 4. Build: load the block for the chosen platform

**Android (Kotlin, Compose)**
- Always: `android-skills:android-dev`
- New app: `android-development`; one feature: `android-feature`; migrations (Room 3, Nav3, targetSdk): `android-ninja`
- UI: `android-skills:compose`, `android-skills:coil-compose`, `android-skills:paging`
- Async: `android-skills:kotlin-coroutines`, `android-skills:kotlin-flows`
- Data: `android-skills:android-data-layer`, `android-skills:datastore`, `android-skills:android-retrofit` or `android-skills:kmp-ktor`
- DI: `android-skills:koin` (or Hilt via `android-skills:android-dev`)
- Structure: `android-skills:modularization`, `android-skills:android-gradle-logic`, `ecc:android-clean-architecture`
- Kotlin Multiplatform: `android-skills:kmp-boundaries`, `ecc:compose-multiplatform-patterns`
- Tests and bugs: `android-skills:android-testing`, `android-skills:android-debugging`; slow builds `android-skills:gradle-build-performance`; build errors `ecc:gradle-build`
- Review: agent `ecc:kotlin-reviewer`

**iOS (Swift, SwiftUI)**
- Always: `panos-skills:write-swift`
- UI: `ecc:swiftui-patterns`, `panos-skills:apple-design`, `ecc:liquid-glass-design`
- Concurrency and data: `ecc:swift-concurrency-6-2`, `ecc:swift-actor-persistence`, `ecc:swift-protocol-di-testing`
- On-device AI: `ecc:foundation-models-on-device`
- Review and build errors: agents `ecc:swift-reviewer`, `ecc:swift-build-resolver`

**React Native / Expo**
- `ecc:react-native-patterns`, motion `panos-skills:animate-expo`, plus the React skills below

**Flutter**
- `ecc:dart-flutter-patterns`, `ecc:flutter-dart-code-review`, `ecc:flutter-build`, `ecc:flutter-test`

**Web app**
- React / Next.js: `ecc:react-patterns`, `ecc:react-performance`, `ecc:nextjs-turbopack`, `ecc:frontend-patterns`; Vite `ecc:vite-patterns`; TypeScript `ecc:typescript-patterns`
- Vue / Nuxt / Angular: `ecc:vue-patterns`, `ecc:nuxt4-patterns`, `ecc:angular-developer`
- Components: the shadcn MCP tools; big single-file demos `web-artifacts-builder`
- Web guidelines: `panos-skills:web-design-guidelines`

**Backend and data (any platform)**
- `ecc:api-design`, `ecc:backend-patterns`, `ecc:error-handling`, `ecc:contract-first`
- Database: `ecc:postgres-patterns` (also Supabase), `ecc:database-migrations`, `ecc:prisma-patterns`, `ecc:redis-patterns`
- Python / PHP / Node frameworks: `ecc:fastapi-patterns`, `ecc:django-patterns`, `ecc:laravel-patterns`, `ecc:nestjs-patterns`
- Deploy: `ecc:deployment-patterns`, `ecc:docker-patterns`
- WordPress as the backend or admin: `wp-dev-skills:*` (start with `wp-dev-skills:wp-plugin-audit` or `wp-dev-skills:wp-database`)
- Claude / AI features inside the app: `claude-api`; writing the prompts: `prompt-master`

### 5. Motion and animation
| Need | Skill |
|---|---|
| Decide what should move and how | `design-motion-principles:design-motion-principles`, `panos-skills:animate` |
| Find where motion would help | `panos-skills:find-animation-opportunities` |
| Improve or review existing motion | `panos-skills:improve-animations`, `panos-skills:review-animations` |
| Naming an effect precisely | `panos-skills:animation-vocabulary` |
| React (motion/react) | `ecc:motion-foundations`, `ecc:motion-patterns`, `ecc:motion-advanced` |
| Web libraries | `gsap-skills:gsap-core`, `gsap-skills:gsap-scrolltrigger`, `gsap-skills:gsap-timeline`, `gsap-skills:gsap-react`, `anthropic-skills:animejs`, `bang-motion:bang-motion` |
| Expo / React Native | `panos-skills:animate-expo` |
| Toasts | `panos-skills:ask-sonner` |

### 6. Test, review, security, performance
| Need | Skill / agent |
|---|---|
| Test-first development | `ecc:tdd-workflow`, agent `ecc:tdd-guide` |
| End-to-end tests | `ecc:e2e-testing`, agent `ecc:e2e-runner` |
| Check the running app in a browser | `run`, `ecc:browser-qa` |
| UI review at every size and state | `opendesigner:opendesigner-review` |
| Accessibility | `ecc:accessibility`, `design:accessibility-review`, agent `ecc:a11y-architect` |
| Code review | `/code-review`, `ecc:orch-review`, platform reviewer agents |
| Security | `/security-review`, `ecc:security-review`, agent `ecc:security-reviewer` |
| Speed | `ecc:benchmark`, agent `ecc:performance-optimizer` |
| Build is broken | agent `ecc:build-error-resolver` (or the platform resolver) |
| Before release | `ecc:production-audit`, `ecc:quality-gate`, `opendesigner:opendesigner-preflight` |

### 7. Launch: store, website and marketing
| Need | Skill |
|---|---|
| Store screenshots | `app-store-screenshots` |
| Landing page for the app | `anthropic-skills:landing-page-design`, copy `anthropic-skills:copywriting` |
| Landing page checks | `sitelemetry:pre-launch-check`, then `sitelemetry:website-audit`, `sitelemetry:fix-and-retest` |
| Found by Google and AI answers | `opendesigner:opendesigner-search`, `sitelemetry:ai-visibility`, `ecc:seo` |
| Launch campaign | `marketing:campaign-plan`, `ecc:marketing-campaign`, `marketing:email-sequence`, `marketing:content-creation` |
| Brand consistency check | `marketing:brand-review` |
| Pitch deck | `anthropic-skills:pptx` or `ui-ux-pro-max:slides` |
| Landing site in WordPress / Elementor | agents `elementor-lean:elementor-designer`, `elementor-lean:elementor-builder` |

### 8. Day-to-day
| Need | Skill |
|---|---|
| Commits and PRs | `ecc:git-workflow`, `ecc:prp-commit`, `ecc:pr` |
| Save or resume a long session | `ecc:save-session`, `ecc:resume-session` |
| Keep docs current | `ecc:update-docs` |
| Onboard a new teammate | `ecc:codebase-onboarding` |
| Repo hook for cloud sessions | `session-start-hook` |
| Turn a repeated workflow into a plugin | `cowork-plugin-management:create-cowork-plugin` |

All other installed skills are still available. Claude sees their descriptions automatically and can load any of them when a task fits.
