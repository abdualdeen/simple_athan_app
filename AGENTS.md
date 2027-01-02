# AGENTS.md

Guidance for AI coding agents working in this repository. Keep this file
up to date when architecture or workflows change.

## What this project is

Simply Athan (`athan_app`) is a privacy-first Flutter app for Android that
shows daily prayer times, schedules athan notifications, and provides a Qibla
compass. There are no accounts, ads, analytics, or trackers; all user data
stays on the device. See `README.md` and `PRIVACY.md`.

- License: GPL-3.0 (`LICENSE`). Every Dart file in `lib/` and `test/` must
  carry the GPL header. Bundled athan recordings are public domain (`NOTICE`).
- Version: `version:` in `pubspec.yaml` (currently `0.8.5-beta+9`).
- Dart SDK: `^3.14.0`. CI pins Flutter `3.50.3` stable.
- Android application id: `com.waheddev.athan_app`; minimum API level 24.
- Android is the primary and fully supported target. The repo also contains
  iOS, macOS, Linux, Windows, and web host projects, but home-screen widgets
  and adhan sound previews are Android-specific.

## Tech stack

- Flutter / Dart, Material 3.
- `adhan_dart` — prayer-time and Qibla calculations.
- Android `LocationManager` (via a small native method channel) + `geocoding` — device location and place search. Do not add `geolocator` or other GMS-backed plugins; F-Droid rejects proprietary Google Play Services dependencies.
- `shared_preferences` — all persistence.
- `flutter_local_notifications` + `timezone` + `flutter_timezone` — scheduled
  athan reminders.
- `compassx` — Qibla compass heading.
- `package_info_plus`, `url_launcher` — about screen.
- Tests: `flutter_test`. Lints: `flutter_lints` via `analysis_options.yaml`.

## Architecture

The app uses plain Flutter with `ChangeNotifier` controllers and constructor
injection. There is no Provider, Riverpod, Bloc, or service locator.

```
lib/
  main.dart          Creates SettingsStore + controllers, runs AthanApp.
  app.dart           MaterialApp; merges ThemeController and
                     PrayerTimesController, then picks StartupView,
                     OnboardingScreen, or HomeScreen.
  controllers/       ChangeNotifier app state (prayer times, theme).
  models/            Immutable domain models (prayers, settings, locations,
                     sounds, schedules, notifications).
  screens/           Home, Qibla, Monthly prayer times, Islamic events,
                     Settings, Onboarding, Manual location, About.
  services/          Interfaces + platform implementations for location,
                     geocoding, notifications, compass, storage, home widget,
                     sound preview.
  theme/             AppPalette ThemeExtension, palettes, ThemeData cache.
  widgets/           Shared UI components and decorative theme scenes.
  utils/             Pure helpers (Qibla math, Hijri date, place names, etc.).
android/             Android host: manifest, Kotlin channels, widgets, icons.
fastlane/            F-Droid / Fastlane store metadata.
test/                Unit and widget tests using fake services.
scripts/             GPL header add/check scripts.
```

### State and data flow

- `main.dart` builds `SharedPreferencesSettingsStore`, then
  `PrayerTimesController` and `ThemeController`. The theme is loaded before
  the first frame to avoid a flash; the prayer controller initializes
  asynchronously.
- `PrayerTimesController` owns locations, prayer settings, notification
  settings, the current `PrayerDay`, and a 1-second ticker. It loads saved
  state, computes prayer times, schedules notifications, and pushes data to
  the Android home widget.
- `ThemeController` owns the selected `AppThemeChoice` and the auto-night
  theme flag. `app.dart` swaps to the dark/light counterpart when
  `controller.isNight` is true.
- Services are interfaces (`LocationService`, `SettingsStore`,
  `NotificationService`, `CompassService`, `LocationSearchService`,
  `HomeWidgetService`, `SoundPreviewService`) with production implementations
  and fakes in tests. New services should follow this pattern.
- `PrayerTimesController` accepts an optional `clock` function for tests.

### Persistence

`SharedPreferencesSettingsStore` is the only production `SettingsStore`.
Keys are private constants in `lib/services/settings_store.dart`. It stores:

- prayer method and Asr madhab
- up to two saved locations (`saved_location_0_*`, `saved_location_1_*`) and
  the active index, with legacy single-location keys read as a fallback
- notification enabled/muted/sound settings
- theme and auto-night-theme flag
- onboarding-complete flag
- automatic-location flag

### Native Android integration

- `MainActivity.kt` registers three method channels:
  - `athan_app/sound_preview` — play/stop adhan previews via `MediaPlayer`.
  - `athan_app/home_widget` — receives 7 days of prayer times.
  - `athan_app/location` — one-shot current location via Android
    `LocationManager` (no Google Play Services).
- `PrayerTimesWidgetProvider` and `VibrantPrayerTimesWidgetProvider` render
  the home-screen widgets. The native side stores days under local epoch-day
  keys so it can pick the right day after midnight without the app running.
- `flutter_local_notifications` receivers restore scheduled reminders after
  reboot and package updates.

## Important behaviors and gotchas

- **Adhan uses UTC.** `PrayerTimesService` passes `DateTime.utc(y, m, d)` to
  `adhan.PrayerTimes` and converts every returned time with `.toLocal()`.
  Do not pass a local midnight; it shifts solar calculations by the UTC
  offset.
- **Notifications are a rolling 7-day window.** `PrayerNotificationBuilder`
  schedules 7 days × 5 prayers (35 notifications, under iOS's 64 limit).
  They are rebuilt on launch, location change, settings change, and date
  rollover. There are no repeating notifications because prayer times change
  daily.
- **One notification channel per sound.** Android locks a channel's sound
  after creation, so `LocalNotificationService` uses
  `athan_prayers_<sound>` channel ids.
- **Exact alarms are optional.** The app requests
  `SCHEDULE_EXACT_ALARM`; if unavailable it falls back to inexact scheduling.
  The onboarding flow skips the exact-alarm step when already allowed.
- **Home widget is Android-only.** `HomeWidgetService` no-ops on other
  platforms. It is pushed even when reminders are disabled.
- **Location is Android-only.** `DeviceLocationService` calls the
  `athan_app/location` channel, which uses `LocationManager` and requests
  runtime location permission from `MainActivity`. It falls back to the best
  last-known fix after a 30-second timeout. Non-Android hosts do not implement
  the channel.
- **F-Droid metadata.** Store metadata lives in
  `fastlane/metadata/android/en-US/`. Release commits need a version tag
  matching the version name in `pubspec.yaml` (for example `v0.8.5-beta`,
  without the `+N` build number). F-Droid builds three
  split APKs (`--split-per-abi`), so Flutter adds `1000 * ABI_VERSION` to the
  build number: armeabi-v7a is `1000 + N`, arm64-v8a is `2000 + N`, x86_64 is
  `4000 + N` (for `+9`: 1009, 2009, 4009). Changelog files are named after
  those versionCodes (`changelogs/<versionCode>.txt`, max 500 chars), so a
  release needs one for each split (F-Droid reads `4009.txt` for the app's
  current "what's new" and the per-build files for each version).
  The Android build must stay free of GMS/proprietary dependencies; release
  builds fall back to debug signing when `android/key.properties` is absent so
  F-Droid can build and re-sign the APK. The fdroiddata metadata pins the
  upload key with `AllowedAPKSigningKeys` (SHA-256 fingerprint of the release
  APK signing certificate, from `apksigner verify --print-certs`).
- **R8/resource shrinking.** Release builds enable minification and resource
  shrinking. Resources resolved by name at runtime (notification icon, adhan
  raw sounds) must be listed in `android/app/src/main/res/raw/keep.xml`.
- **Gradle memory.** `android/gradle.properties` keeps the Gradle heap and
  metaspace within F-Droid's build server (2 GB default VM). R8 needs enough
  metaspace; do not lower `MaxMetaspaceSize` below 640M. Do not raise the heap
  to 8 GB without checking F-Droid compatibility.
- **ThemeData is cached.** `AppTheme.forChoice` caches one `ThemeData` per
  choice because the controller notifies every second; creating a new
  `ThemeData` each tick would rebuild the whole tree.
- **The cached day rolls over at the next prayer.** `refreshClock` clears
  `_day` when `now` reaches `day.next.time`, so the countdown card and the
  highlighted prayer update without waiting for midnight. The 1-second ticker
  calls it, and `HomeScreen` calls it on resume because the ticker may be
  paused in the background.
- **Auto night theme** flips at sunrise and Maghrib using
  `PrayerTimesController.isNight`.
- **Islamic events use the tabular Hijri calendar.** `HijriDate` converts both
  ways (`fromDateTime` and `toDateTime`). `lib/utils/islamic_events.dart`
  resolves the fixed-month/day occasions (Eid, Ramadan, Ashura, etc.) for a
  Hijri or Gregorian year; the screen is reachable from the app drawer. Dates
  can differ from local moon-sighting by a day, which the screen notes.
- **Two locations max.** `fromDevice` distinguishes a device-found location
  from a manually chosen one. Automatic refresh only updates the device slot,
  never a manual pick.
- **Notification permission is requested on user action**, not at launch.
  `_prepareNotifications` only requests it when onboarding is complete and
  reminders are enabled.
- **Onboarding gating.** `isOnboardingComplete` is true if a location was
  already saved or the flag is set. The intro sets location, notifications,
  sound, and theme, then ends with a visual hint showing that the Qibla screen
  is reached from the menu button and the "Qibla Direction" drawer item.
- **Analyzer scope.** `analysis_options.yaml` excludes `build/` and all
  platform host directories; only Dart under `lib/` and `test/` is analyzed.
- **GPL headers.** Run `scripts/check_license_headers.sh` before finishing;
  `scripts/add_license_headers.sh` adds missing headers. New Dart files in
  `lib/` or `test/` need the header.

## Commands

```sh
flutter pub get                 # install dependencies
flutter analyze                 # static analysis
flutter test                    # all unit/widget tests
flutter test test/qibla_test.dart   # one test file
flutter run -d <device-id>      # run on a device
flutter build apk --release     # sideload/F-Droid style APK
flutter build appbundle --release   # Google Play bundle
scripts/check_license_headers.sh
scripts/add_license_headers.sh
./generate_icons.sh             # requires rsvg-convert + ImageMagick
```

## Testing

**Prefer a physical connected Android device. If no physical device is
available, use an available emulator.**

1. Check what is connected:

   ```sh
   flutter devices
   ```

2. If a physical Android device is listed, run on it:

   ```sh
   flutter run -d <physical-device-id>
   ```

3. If no physical device is listed, list and launch an emulator:

   ```sh
   flutter emulators
   flutter emulators --launch <emulator-id>
   flutter run -d <emulator-id>
   ```

   The running emulator usually appears as `emulator-5554` (or similar) in
   `flutter devices`.

Notes:

- `flutter test` and `flutter analyze` do not need a device or emulator.
- Widget tests use fake implementations of `LocationService`,
  `SettingsStore`, `NotificationService`, `CompassService`,
  `LocationSearchService`, `HomeWidgetService`, and `SoundPreviewService`
  (see `test/widget_test.dart`). Follow that pattern; do not hit real
  platform channels in tests.
- Manual verification of notifications, exact alarms, the home-screen
  widget, compass, sound preview, and the native location permission flow
  needs a real Android runtime. A physical device is preferred because
  emulators often lack a compass, a geocoder backend, and realistic
  notification behavior.
- Use `flutter test test/<name>_test.dart` for a focused run while iterating.

## Release

- `.github/workflows/release.yml` runs on pushes to `master` and on manual
  dispatch. It extracts the version from `pubspec.yaml`, skips if the tag
  already exists, restores signing secrets, runs `flutter test`, builds the
  same three split APKs F-Droid builds (`flutter build apk --release
--split-per-abi`), renames them to
  `simple_athan-v<versionName>-<abi>.apk`, and creates a GitHub release tagged
  `v<versionName>` (for example `v0.8.5-beta`) with all three. Because the tag
  is the version name, bump the version name for each release; changing only
  the `+N` build number is skipped as an existing tag.
- F-Droid builds from a tagged commit using `flutter build apk --release
--split-per-abi` (one build entry per ABI) and re-signs the APKs. Keep
  `pubspec.lock` committed and up to date, and keep the Fastlane metadata in
  the tagged release commit.
- Each split build entry in the fdroiddata metadata has a per-build `binary:`
  URL pointing at the matching GitHub release asset, using `%v` for the
  version name (for example
  `.../releases/download/v%v/simple_athan-v%v-armeabi-v7a.apk`). Do not use
  `%c` for the tag: fdroidserver expands `%c` to the build's `versionCode`
  (1009/2009/4009), not the pubspec build number.
- Before tagging a release, check whether `version:` in `pubspec.yaml` has
  changed. If the version or build number changed, add or update the
  changelog files for all three split APKs in
  `fastlane/metadata/android/en-US/changelogs/`: `1000+N.txt`, `2000+N.txt`,
  and `4000+N.txt` (for `+9`: `1009.txt`, `2009.txt`, `4009.txt`; max 500
  chars each) and include them in the tagged commit.
- Local release builds need `android/key.properties` with `storePassword`,
  `keyPassword`, `keyAlias`, and `storeFile`. Never commit it, `*.jks`, or
  `*.keystore` files.
- Without `key.properties`, release signing fails. For local release testing,
  temporarily use the debug signing config in `android/app/build.gradle.kts`.

## Conventions

- Keep changes minimal and consistent with the existing style. The codebase
  uses explicit types in many places and `const` where possible.
- Prefer constructor injection and interfaces for new services so they remain
  testable.
- Add or update tests for pure logic and controller behavior.
- Do not add analytics, tracking, advertising, or unnecessary network calls;
  privacy is a core product constraint.
- Do not commit build artifacts, generated files, keystores, or
  `android/key.properties`.
