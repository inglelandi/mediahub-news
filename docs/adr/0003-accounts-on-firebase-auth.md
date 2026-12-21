# ADR-0003: Accounts live in Firebase Authentication, not in WordPress

**Date**: 2026-12-21
**Status**: accepted
**Deciders**: project owner (chose Firebase over WordPress), Claude (laid out the options)

## Context

The Profile screen (milestone 7) needs create account, log out and delete account. The app has
no server of its own: its backend is the four sites' WordPress REST API plus the
`mediahub-bridge` plugin, and the PRD had left accounts out of scope because they need somewhere
to live. Followed topics, bookmarks and settings are stored on the device only. The privacy
policy and Play listing currently promise "no account, no personal data collected".

## Decision

Accounts are Firebase Authentication users, signed in with e-mail and password through the
`firebase_auth` package. The app initialises Firebase from the native config files
(`google-services.json`, `GoogleService-Info.plist`) that the owner adds; until they exist the
account rows show as unavailable and the rest of the app works as before. An account is only an
identity for now; what it syncs (bookmarks, followed topics) is a later decision.

## Alternatives Considered

### Alternative 1: WordPress users on one of the four sites via the bridge plugin
- **Pros**: no new vendor; the owner already administers the sites.
- **Cons**: one site becomes the identity provider for all four; WordPress has no mobile-friendly
  token auth without another plugin; account deletion and password reset would need custom
  endpoints in the bridge.
- **Why not**: the owner ruled it out; it also ties app accounts to editorial infrastructure.

### Alternative 2: Supabase or another hosted auth service
- **Pros**: comparable to Firebase; Postgres if sync is added later.
- **Cons**: another vendor to learn; smaller Flutter ecosystem for auth than Firebase.
- **Why not**: the owner chose Firebase.

### Alternative 3: No real accounts, only a placeholder row
- **Pros**: nothing to host, privacy policy unchanged.
- **Cons**: the owner's list for the screen includes create, log out and delete account.
- **Why not**: the owner wants working accounts.

## Consequences

### Positive
- Sign-in, password reset, account deletion and (later) Google or Apple sign-in come from the
  Firebase SDK; no bridge endpoints to write.
- Firestore is available later for syncing bookmarks and followed topics.

### Negative
- A Google dependency and a Firebase project the owner must create and maintain
  (`docs/release.md` section 7).
- The app now collects an e-mail address: `docs/store/privacy-policy.md`, the Play data-safety
  answers and the "no account" line in the listing must change before release.

### Risks
- Builds on this PC have no Firebase config, so the account flow is only verified once the
  owner adds `google-services.json`; the disabled state is what the emulator shows today. iOS
  does not degrade: the SDK aborts at launch until `GoogleService-Info.plist` is in place.
- Deleting a Firebase user needs a recent sign-in; the app asks the reader to sign in again
  when Firebase refuses.
