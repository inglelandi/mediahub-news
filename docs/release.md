# Releasing Mediahub News

Everything the owner needs to put the app in the stores. Claude never uploads anything; the
steps that touch a store account or a password are yours.

## 1. One-time: the upload key (Android)

Google Play signs the app that users install (Play App Signing). You only need an *upload key*
that proves a bundle came from you. Create it once, on this PC, in PowerShell:

```powershell
& "C:\Program Files\Android\Android Studio\jbr\bin\keytool.exe" -genkey -v -keystore "$env:USERPROFILE\mediahub-upload-keystore.jks" -storetype JKS -keyalg RSA -keysize 2048 -validity 10000 -alias upload
```

It asks for a keystore password (choose one and store it in your password manager), your name
and organisation, and a key password (press Enter to reuse the keystore password).

Then copy `app/android/key.properties.example` to `app/android/key.properties` and fill it in:

```
storeFile=C:/Users/<you>/mediahub-upload-keystore.jks
storePassword=<keystore password>
keyAlias=upload
keyPassword=<key password>
```

`key.properties`, `*.jks` and `*.keystore` are ignored by git. Back the keystore file up outside
this PC. If it is ever lost, Play Console lets you request an upload-key reset under
*Test and release → App integrity → App signing*; the app itself is unaffected because Google
holds the real signing key.

## 2. Build

From the `app` folder:

```powershell
C:\Users\User\flutter\bin\flutter build appbundle --release
```

Output: `app/build/app/outputs/bundle/release/app-release.aab`. That is the file Play wants.

To install a release build on a phone or the emulator instead:

```powershell
C:\Users\User\flutter\bin\flutter build apk --release
```

```powershell
adb install -r build/app/outputs/flutter-apk/app-release.apk
```

Without `key.properties` both commands still work but sign with the debug key; Play rejects such
a bundle, so create the key first for a real upload. To confirm your certificate is on the bundle:

```powershell
& "C:\Program Files\Android\Android Studio\jbr\bin\jarsigner.exe" -verify -verbose -certs build\app\outputs\bundle\release\app-release.aab | Select-String "CN="
```

## 3. Google Play Console, first release

1. A Play Console developer account (one-off fee, identity verification) at play.google.com/console.
2. *Create app*: name **Mediahub News**, default language **Greek (el-GR)**, type App, Free.
3. *Set up your app* (the dashboard checklist). Answers are in `docs/store/play-listing.md`:
   privacy policy URL (publish `docs/store/privacy-policy.md` on one of the four sites first),
   app access (no login), ads (none), content rating questionnaire (news), target audience
   (18 and over), news app declaration (yes, own content), data safety (no data collected or
   shared), government / financial / health features (none).
4. *Main store listing*: texts from `docs/store/play-listing.md` (Greek, then add English under
   *Manage translations*), `docs/store/icon-512.png`, `docs/store/feature-graphic.png`, the
   phone screenshots in `docs/store/screenshots/`.
5. *Testing → Internal testing → Create new release*: accept Play App Signing (default), upload
   `app-release.aab`, add your own Google account as a tester, roll out, install from the test
   link and check the app once more on a real phone.
6. *Production → Create new release* with the same bundle, then *Send for review*. First reviews
   take from a few hours to a week.

## 4. Later releases

Bump `version` in `app/pubspec.yaml`: the part before `+` is what users see, the number after
`+` must grow with every upload (`1.0.1+2`, `1.1.0+3`, ...). Rebuild the bundle and upload it to
Internal testing, then promote to Production.

## 5. iOS (needs a Mac)

Prepared in this repo: bundle ID `com.mediahubnews.app`, display name, icon set, launch screen,
`ITSAppUsesNonExemptEncryption = NO` (the app uses only HTTPS). What is left needs macOS:

1. A Mac with Xcode, and an Apple Developer Program membership (yearly fee).
2. `flutter pub get`, then `open ios/Runner.xcworkspace`; in *Signing & Capabilities* pick your
   Team with automatic signing. Xcode registers the bundle ID.
3. App Store Connect: *My Apps → +*, bundle ID `com.mediahubnews.app`, name Mediahub News,
   primary language Greek; category News; privacy labels "Data not collected"; privacy policy URL
   as on Play.
4. `flutter build ipa` and upload the archive from Xcode's Organizer (or the Transporter app),
   test through TestFlight, then submit for review. Screenshots for the 6.9" and 6.5" iPhone
   sizes are required; take them from the iOS Simulator.

## 6. Regenerating icons and graphics

The brand source is `app/assets/brand/icon.svg` (plus `icon-foreground.svg` for the adaptive
layer and `mark.svg` for the mark alone). After a change, render the PNGs with headless Chrome
(window size = pixel size; add `--default-background-color=00000000` for transparent ones), for
example from the `app` folder:

```powershell
& "C:\Program Files\Google\Chrome\Application\chrome.exe" --headless=new --disable-gpu --hide-scrollbars --force-device-scale-factor=1 --user-data-dir="$env:TEMP\chrome-render" --window-size=1024,1024 --screenshot="$PWD\assets\brand\icon-1024.png" "file:///$($PWD -replace '\\','/' -replace ' ','%20')/assets/brand/icon.svg"
```

then:

```powershell
C:\Users\User\flutter\bin\dart run flutter_launcher_icons
```

which rewrites the Android `mipmap-*` and `drawable-*` icon folders, `values/colors.xml` and the
iOS `AppIcon.appiconset`.

## 7. Firebase (accounts)

The Profile screen signs readers in with Firebase Authentication (`docs/adr/0003`). On Android,
until the config below exists the account rows show "Not available yet" and everything else
works. On iOS the Firebase SDK aborts at launch without its plist, so add step 3 before the
first iOS build.

1. In the Firebase console create a project, then add an Android app with package name
   `com.mediahubnews.app` and an iOS app with the same bundle ID.
2. Under Authentication, enable the **Email/Password** sign-in method.
3. Download `google-services.json` into `app/android/app/` and `GoogleService-Info.plist` into
   `app/ios/Runner/` (add it to the Runner target in Xcode). Both files hold the project's API
   key; keep them out of git if the repository ever becomes public.
4. In `app/android/settings.gradle.kts` add
   `id("com.google.gms.google-services") version "4.4.4" apply false` to the `plugins` block, and
   in `app/android/app/build.gradle.kts` add `id("com.google.gms.google-services")` after
   `id("com.android.application")`.
5. Rebuild. Sign in or create account, log out and delete account then work on the device.
6. Before release, update `docs/store/privacy-policy.md`, the Play data-safety answers and the
   "No account" line of the listing: the app now stores the reader's e-mail address in Firebase.

## 8. GitHub Releases from CI

`.github/workflows/release.yml` runs after every merge to `main` (and from the Actions tab's
"Run workflow" button). It builds the release APK and AAB and publishes both as downloadable
files on a GitHub Release tagged `v<pubspec version>-<run number>`, for example `v1.0.0-12`,
with notes generated from the merged pull requests. The run number also becomes the build's
version code, so every release can be uploaded to Play without editing `pubspec.yaml`.

Without secrets the files are signed with the debug key: good for installing on a phone, not
for Play. To sign with your upload key, add four repository secrets under *Settings → Secrets
and variables → Actions*:

| Secret | Value |
|---|---|
| `ANDROID_KEYSTORE_BASE64` | the keystore file as one base64 line (command below) |
| `ANDROID_KEYSTORE_PASSWORD` | its keystore password |
| `ANDROID_KEY_ALIAS` | `upload` |
| `ANDROID_KEY_PASSWORD` | the key password |

The base64 line, in PowerShell (it lands on the clipboard; paste it into the secret):

```powershell
[Convert]::ToBase64String([IO.File]::ReadAllBytes("$env:USERPROFILE\mediahub-upload-keystore.jks")) | Set-Clipboard
```

The workflow writes the keystore and `key.properties` only inside the runner and deletes them
at the end of the job; nothing is committed.
