# ADR-0001: Build Mediahub News in Flutter for Android and iOS

**Date**: 2026-11-18
**Status**: accepted
**Deciders**: project owner (chose "Flutter, both"), Claude (proposed the options)

## Context

Mediahub News must look and behave as close as possible to Flipboard for Android, whose UI is a
hand-rolled page-flip pager over template-packed pages (see `docs/flipboard-reference.md`). The
owner wants Android and iOS. The backend is the four sites' WordPress REST API plus a one-file
bridge plugin, so there is no server code to share with the client. The development machine is a
Windows 11 PC with the Android SDK and an emulator but no Flutter, no Mac and no Xcode.

## Decision

We build one Flutter (Dart) app for Android and iOS. The flip is a custom widget on `PageView`
using 3D transforms; no platform views are needed for the core screens.

## Alternatives Considered

### Alternative 1: Kotlin + Jetpack Compose, Android first, Swift later
- **Pros**: closest to the reference app's platform; richest skill set in this project; simplest flip gesture handling.
- **Cons**: iOS means a second codebase and a second set of skills; doubles UI work for a design-heavy app.
- **Why not**: the owner wants both platforms from one effort.

### Alternative 2: React Native (Expo)
- **Pros**: one codebase, web skills reusable, Expo handles iOS builds in the cloud.
- **Cons**: 60 fps custom page-flip transforms and large image pages are harder to keep smooth than in Flutter's own renderer; more native-module friction.
- **Why not**: the signature interaction is a custom animation; Flutter renders it itself.

### Alternative 3: Kotlin Multiplatform + Compose Multiplatform
- **Pros**: Kotlin throughout, shared UI.
- **Cons**: iOS Compose is newer and less proven for custom gesture-heavy UIs; smaller ecosystem for HTML rendering and image caching.
- **Why not**: more risk for the same benefit as Flutter.

## Consequences

### Positive
- One codebase, one design system, one test suite for both stores.
- Flutter's renderer makes the vertical fold animation and full-bleed image pages straightforward.
- Dart has mature packages for every MVP need: HTTP, image caching, HTML rendering, preferences, sharing, deep links.

### Negative
- Flutter must be installed on the Windows PC before any app code runs (about 1 GB download).
- iOS builds need macOS: a Mac, or a CI service such as Codemagic or GitHub Actions macOS runners.
- Platform-native feel (iOS scroll physics, Material vs Cupertino) must be chosen screen by screen.

### Risks
- Flip animation performance on low-end Android: mitigate by rasterising pages (`RepaintBoundary`) and keeping at most one off-screen page, as Flipboard's `setOffscreenPageLimit` suggests.
- HTML rendering of WordPress content (embeds, galleries): mitigate with a native HTML widget plus "Open on site" fallback, mirroring Flipboard's Reader View / View on Web pair.
