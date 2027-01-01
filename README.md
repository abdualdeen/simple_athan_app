# Simply Athan

A simple, private, open-source prayer times and Qibla app for Android, built
with Flutter.

Simply Athan shows the daily prayer times for your location, reminds you with
an athan notification when each prayer is due, and points the way to the Qibla
with a compass. It has no accounts, no advertising, no analytics and no
trackers — everything it knows about you stays on your device. See
[PRIVACY.md](PRIVACY.md) for the full privacy policy.

## Features

- **Prayer times** — calculated on device with
  [adhan_dart](https://pub.dev/packages/adhan_dart), with a choice of
  calculation methods (Muslim World League, Moonsighting Committee, ISNA,
  Egyptian General Authority, Karachi, Umm al-Qura, Dubai, Qatar, Kuwait,
  Singapore, and more) and Standard or Hanafi Asr.
- **Athan reminders** — exact-scheduled notifications for each prayer, even
  after a device restart. Choose the system sound or a bundled athan
  (Makkah – Ali Mullah, Madina – Muhammad Qassas), and mute any prayers you
  don't want to hear.
- **Qibla compass** — the bearing to the Qibla from your current location.
- **Flexible locations** — use the device location automatically, or search
  for a place by name; up to two saved locations you can switch between.
- **Themes** — Emerald, Dark, Olive, Sakura and Night Sky (with dark variants).

<p float="left">
  <img src="assets/screenshots/emerlad.png" width="24%" />
  <img src="assets/screenshots/qibla.png" width="24%" />
  <img src="assets/screenshots/night_sky.png" width="24%" />
  <img src="assets/screenshots/sakura.png" width="24%" />
</p>

## Getting started

You need a recent stable [Flutter SDK](https://docs.flutter.dev/get-started/install)
(the project targets Dart `^3.14.0`) with the Android toolchain installed —
run `flutter doctor` to check your setup. Android is the primary target
(minimum API level 24).

```sh
git clone https://github.com/abdualdeen/simple_athan_app.git
cd simple_athan_app
flutter pub get
flutter run
```

## Development

```sh
flutter analyze   # static analysis (flutter_lints)
flutter test      # unit and widget tests
```

Source files carry a GPL license header; `scripts/check_license_headers.sh`
verifies them and `scripts/add_license_headers.sh` adds missing ones.

## Building a release

```sh
flutter build appbundle --release        # Android App Bundle for Google Play
flutter build apk --release --split-per-abi   # split APKs for sideloading / F-Droid
```

`--split-per-abi` produces one APK per ABI (`app-armeabi-v7a-release.apk`,
`app-arm64-v8a-release.apk`, `app-x86_64-release.apk`), the same three APKs
F-Droid builds. Flutter offsets the version code per ABI, so with a build
number of `+N` the APKs get version codes `1000 + N` (armeabi-v7a),
`2000 + N` (arm64-v8a), and `4000 + N` (x86_64) — for `+9`: 1009, 2009, 4009.
The GitHub release workflow tags releases with the version name
(`v<versionName>`, e.g. `v0.8.5-beta`) and uploads
`simple_athan-v<versionName>-<abi>.apk` for each ABI.

Release builds are signed with an upload keystore described by
`android/key.properties` when that file is present:

```properties
storePassword=...
keyPassword=...
keyAlias=upload
storeFile=path/to/upload-keystore.jks
```

Create the keystore with:

```sh
keytool -genkey -v -keystore upload-keystore.jks -keyalg RSA \
        -keysize 2048 -validity 10000 -alias upload
```

`key.properties` and any `*.jks`/`*.keystore` files are gitignored — never
commit them, and keep a backup of the keystore somewhere safe. When
`key.properties` is absent (for example on F-Droid's build server), release
builds fall back to the debug signing config and F-Droid re-signs the APK with
its own key. See the
[Flutter Android signing guide](https://docs.flutter.dev/deployment/android#signing-the-app)
for details.

Release builds enable R8 minification and resource shrinking. The notification
icon and bundled athan sounds are looked up by resource name at runtime, so
they are pinned in `android/app/src/main/res/raw/keep.xml` — if you add more
runtime-resolved resources, list them there.

## F-Droid

F-Droid store metadata lives in `fastlane/metadata/android/en-US/` (title,
short and full descriptions, icon, feature graphic, phone screenshots, and
per-version changelogs named after each split APK's version code, e.g.
`1009.txt`, `2009.txt`, `4009.txt` for `+9`). The app uses Android's platform `LocationManager` and
`Geocoder` APIs instead of Google Play Services, so the Android build has no
proprietary GMS dependencies. Release commits should be tagged with the
version name from `pubspec.yaml` (for example `v0.8.5-beta`, without the `+N`
build number) so F-Droid's update checker can find them.

## Project layout

```
lib/
  controllers/   app state (prayer times, theme)
  models/        prayers, settings, locations, sounds
  screens/       home, qibla, settings, onboarding, about
  services/      location, geocoding, notifications, compass, storage
  theme/         palettes and theming
  widgets/       shared UI components
android/         Android host project (manifest, icons, signing)
fastlane/        F-Droid / Fastlane store metadata
```

## License

Simply Athan is free software released under the
[GNU General Public License v3.0](LICENSE).

The bundled athan recordings are in the public domain; see [NOTICE](NOTICE).
