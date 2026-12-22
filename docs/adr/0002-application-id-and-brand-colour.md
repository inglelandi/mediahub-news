# ADR-0002: Application ID `com.mediahubnews.app` and petrol-teal brand colour

**Date**: 2026-11-19
**Status**: accepted, amended 2026-12-22 (control accent)
**Deciders**: project owner (chose both from the options offered), Claude (proposed the options)

## Context

Google Play fixes an app's application ID at the first upload and App Store Connect fixes the
bundle ID when it is registered; neither can be changed later without a new listing. The Flutter
template had left two different placeholders, `com.mediahubnews.mediahub_news` on Android and
`com.mediahubnews.mediahubNews` on iOS, the first with an underscore that iOS does not allow.
The accent colour drives the icon, the splash and every tinted control; the placeholder `#D62828`
sat next to Flipboard's `#F52828`, which the PRD lists as a brand-confusion risk.

## Decision

Both platforms use `com.mediahubnews.app`. The brand colour is petrol teal `#0E7C86` with white
for the mark. The icon is an M built from four bars, one per site, kept as one SVG in
`app/assets/brand/icon.svg`; every icon size, the splash mark and the store graphics derive from it.

**Amendment, 2026-12-22**: the owner's design canvas (the artifact the restyle of 2026-12-21 follows)
uses yellow `#FFCC00` for the active tab, switches and selected states. The owner chose to adopt it.
Teal stays the brand colour for the icon, the splash and the feed's source initial, so the home feed
is unchanged; yellow (`MhColors.highlight`, the theme's `primary`) marks controls on every other
screen, with ink text on it.

## Alternatives Considered

### Alternative 1: Keep the template IDs
- **Pros**: no change.
- **Cons**: two IDs for one app; the Play URL would show `mediahub_news`.
- **Why not**: the choice is permanent, so the placeholder should not become the identity.

### Alternative 2: An ID derived from a domain the owner controls (for example `gr.mediahub.news`)
- **Pros**: the usual reverse-domain convention.
- **Cons**: the owner has not named such a domain; an application ID does not need to resolve.
- **Why not**: nothing to base it on today; `com.mediahubnews.app` is unique and readable.

### Alternative 3: Keep the red, or take blue `#1F4E9A` or orange `#C8501B`
- **Pros**: red matched the current build; blue is the familiar business-news colour; orange stands out.
- **Cons**: red is closest to Flipboard; blue is the least distinctive on a home screen.
- **Why not**: the owner chose teal as the calmest editorial option that stays far from Flipboard red and reads on both light and dark surfaces.

## Consequences

### Positive
- One ID everywhere, so store URLs and share links read cleanly.
- One colour token (`MhColors.accent`) and one SVG source feed the app, both icon sets and the splash.

### Negative
- Changing the ID after the first Play upload means a new store listing; changing the colour means regenerating icons and screenshots.

### Risks
- The Android `namespace` (the Kotlin package `com.mediahubnews.mediahub_news`) stays as it is; it is internal and independent of the application ID, but readers may mistake it for the ID.
