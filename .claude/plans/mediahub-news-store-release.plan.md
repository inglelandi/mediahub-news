# Plan: Mediahub News — Store release

**Source PRD**: .claude/prds/mediahub-news.prd.md
**Selected Milestone**: 6 — Store release (signed build in the store(s) with listing assets)
**Complexity**: Medium

## Summary
Turn the milestone-5 app into something Google Play accepts: a final application ID, name
and version, a brand icon and splash, a release build signed with the owner's upload key, and
the listing material (texts, screenshots, feature graphic, privacy policy, data-safety answers).
iOS gets its icon set, launch screen and bundle ID prepared in the same pass, but archiving
and uploading need a Mac with Xcode and an Apple Developer account, so the iOS store step is
documented, not done. Nothing is uploaded to a store by Claude; the owner uploads.

## Decisions needed before Task 1 (hard to reverse)
| Decision | Why it matters | Proposal |
|---|---|---|
| Android application ID / iOS bundle ID | Permanent once the first build is uploaded to Play; the current `com.mediahubnews.mediahub_news` is the template placeholder and has an underscore iOS cannot use | `com.mediahubnews.app` on both platforms |
| Accent colour | Icon, splash, links, chips; the current `#D62828` is close to Flipboard's red, which the PRD lists as a brand-confusion risk | a non-red accent |
| Icon mark | One SVG source drives every icon size on both platforms | a simple geometric "M" mark; or the owner's logo file |
| Listing language | Play listing texts and screenshots; content is Greek, app UI is English | Greek default listing plus an English translation |

## Patterns to Mirror
| Category | Source | Pattern |
|---|---|---|
| Decisions | `docs/adr/0001-flutter-for-both-platforms.md` | one ADR per hard-to-reverse choice; ADR 0002 records the application ID and accent |
| Tokens | `app/lib/ui/theme.dart` `MhColors` | one place for colours; the accent replaces the `shortcut:` placeholder |
| Docs | `docs/flipboard-reference.md`, `wordpress/mediahub-bridge/README.md` | plain markdown with the exact commands and URLs the owner needs |
| Secrets | `app/android/.gitignore` | `key.properties`, `*.jks`, `*.keystore` are already ignored; the keystore never enters git |
| Tests | `app/test/*_test.dart` | no new Dart logic here; `flutter analyze` and `flutter test` stay green |

## Files to Change
| File | Action | Why |
|---|---|---|
| `app/pubspec.yaml` | UPDATE | `version: 1.0.0+1`, real description, `flutter_launcher_icons` dev dependency and its config |
| `app/assets/brand/icon.svg` | CREATE | the single icon source (not bundled in the app) |
| `app/assets/brand/icon-1024.png`, `icon-foreground.png`, `icon-monochrome.png` | CREATE | rendered from the SVG with headless Chrome; inputs for the icon generator |
| `app/android/app/src/main/res/mipmap-*`, `mipmap-anydpi-v26/`, `values/colors.xml` | UPDATE/CREATE | generated launcher icons: legacy, adaptive (background, foreground, monochrome) |
| `app/ios/Runner/Assets.xcassets/AppIcon.appiconset/*` | UPDATE | generated iOS icon set |
| `app/android/app/src/main/AndroidManifest.xml` | UPDATE | `android:label="Mediahub News"` |
| `app/android/app/build.gradle.kts` | UPDATE | final `applicationId`; release signing from `key.properties` when present, debug signing otherwise so local release builds still work |
| `app/android/key.properties.example` | CREATE | the four keys the owner fills in (the real file stays ignored) |
| `app/android/app/src/main/res/values/styles.xml`, `values-night/styles.xml`, `values-v31/styles.xml` | UPDATE/CREATE | splash background in the brand colour; Android 12+ shows the launcher icon on it automatically |
| `app/android/app/src/main/res/drawable/launch_background.xml`, `drawable-v21/` | UPDATE | brand background with the centred mark for Android below 12 |
| `app/ios/Runner/Base.lproj/LaunchScreen.storyboard`, `Assets.xcassets/LaunchImage.imageset/*` | UPDATE | same background and mark on iOS |
| `app/ios/Runner.xcodeproj/project.pbxproj` | UPDATE | bundle ID (Runner and RunnerTests) if the ID changes |
| `app/lib/ui/theme.dart` | UPDATE | the chosen accent; drop the `shortcut:` comment |
| `docs/adr/0002-application-id-and-brand-colour.md`, `docs/adr/README.md` | CREATE/UPDATE | record the two permanent choices |
| `docs/release.md` | CREATE | keystore command (owner runs it and picks the password), build commands, Play Console steps, iOS steps for a Mac |
| `docs/store/play-listing.md` | CREATE | title (max 30), short description (max 80), full description (max 4000), category, contact, data-safety answers, News-app declaration notes |
| `docs/store/privacy-policy.md` | CREATE | text for the owner to publish on one of the four sites; Play requires a URL |
| `docs/store/screenshots/*.png`, `docs/store/feature-graphic.png`, `docs/store/icon-512.png` | CREATE | phone screenshots from the emulator, 1024x500 feature graphic, 512 px icon |
| `.claude/prds/mediahub-news.prd.md` | UPDATE | milestone 6 row: in-progress now, complete after the first upload |

## Tasks
### Task 1: Identity
- **Action**: version `1.0.0+1`, description, Android label, application ID on Android and iOS, accent in `theme.dart`; ADR 0002
- **Validate**: `flutter analyze`; after install, `adb shell dumpsys package <id>` shows versionName 1.0.0 and the new ID

### Task 2: Icon
- **Action**: design the mark as SVG; render 1024 px PNGs with headless Chrome; `dart run flutter_launcher_icons` writes the Android legacy, adaptive and monochrome icons and the iOS set
- **Mirror**: Flipboard uses a flat mark on its brand colour (`docs/flipboard-reference.md` section 7); ours uses our own colour and shape
- **Validate**: the launcher on the emulator shows the icon in light, dark and themed mode; `docs/store/icon-512.png` exported

### Task 3: Splash
- **Action**: brand background colour in `LaunchTheme` (light and night) and the `values-v31` splash background; centred mark drawable for older Android; iOS LaunchScreen background and image
- **Validate**: a cold start on the emulator shows the brand splash with no white flash before the first frame

### Task 4: Signing
- **Action**: `build.gradle.kts` reads `key.properties` (storeFile, storePassword, keyAlias, keyPassword) and signs `release` with it when the file exists; `key.properties.example`; `docs/release.md` gives the owner the one `keytool` command that creates `upload-keystore.jks` with a password only they know, and recommends Play App Signing
- **Validate**: `flutter build appbundle --release` succeeds with and without `key.properties`; with the owner's keystore, `jarsigner -verify -verbose` on the bundle names their certificate

### Task 5: Release build check
- **Action**: `flutter build apk --release`, install on the emulator, smoke test: onboarding, For You, reader, share, open on site, Explore search, Saved, dark mode, airplane-mode offline banner
- **Validate**: no crash in `adb logcat` during the run; `flutter test` green

### Task 6: Listing material
- **Action**: Play texts in the chosen language(s); privacy policy text (device-only preferences, no accounts, no analytics, network calls to the four sites and to Google Fonts); data-safety answers; 4 to 6 phone screenshots via `adb exec-out screencap`; feature graphic 1024x500 rendered from HTML; Play "News app" declaration notes (publisher website, ownership)
- **Validate**: character limits checked with a one-line script; every listed file exists; screenshots are 9:16 PNG within Play's size limits

### Task 7: Hand-over
- **Action**: `docs/release.md` Play Console checklist (create the app, upload the bundle to Internal testing first, store listing, content rating, target audience, data safety, News declaration, privacy policy URL); iOS section: Mac with Xcode, Apple Developer Program, register the bundle ID, archive, TestFlight
- **Validate**: the owner can follow it without Claude; PRD row 6 becomes complete once the first upload exists

## Validation
```bash
C:\Users\User\flutter\bin\flutter analyze
C:\Users\User\flutter\bin\flutter test
C:\Users\User\flutter\bin\flutter build apk --release
C:\Users\User\flutter\bin\flutter build appbundle --release
adb install -r build/app/outputs/flutter-apk/app-release.apk
```

## Risks
| Risk | Likelihood | Mitigation |
|---|---|---|
| Application ID uploaded to Play before it is final | low | the decision table is answered first; ADR 0002 records it |
| Upload keystore lost or its password forgotten | medium | Play App Signing (Google keeps the app signing key); the owner backs up the upload key; `docs/release.md` says how an upload key is reset |
| Play News policy: news apps must give publisher website, ownership and contact details | medium | the listing doc carries the declaration answers; the four sites belong to the publisher |
| Privacy policy URL missing at submission | medium | policy text drafted; the owner publishes it on one site and pastes the URL |
| The R8-minified release build behaves differently from debug | low | full smoke test of the release APK on the emulator |
| Fonts load from Google Fonts on first launch, so a fresh install made offline shows fallback fonts | low | not in this milestone; bundling the two families as assets is a follow-up (needs a font download) |
| iOS cannot be built or uploaded on this PC | certain | assets and IDs prepared; steps documented for a Mac |

## Acceptance
- [x] All tasks complete (Task 4 verified without a keystore: the fallback path builds; the upload-key path is for the owner)
- [x] Validation passes (analyze, 36 tests, release APK and bundle, emulator smoke test 2026-11-19)
- [x] Patterns mirrored, not reinvented
- [x] `docs/release.md` is enough for the owner to upload to Play without Claude
