# Sans Alibi

The mobile game: a Flutter app for Android and iOS (it also runs on the Linux desktop, which is
handy for development). Thirty cases, ten per level, all with a single solution.

## Playing

Each case is a house plan with a victim and a few suspects. Every row and every column of the
plan holds exactly one person, and the statements say where. Once everyone is placed, the
murderer is the only person who shares the victim's room.

- Tap a person, then a cell, or drag the person onto the plan. Drag them off the plan to take
  them back.
- Long-press a cell to cross it out. The "Croix" tool crosses out several cells in one stroke.
- Tap a statement to see the cells it allows on the plan; strike it out once it is used.
- "Vérifier" counts the people that are misplaced, "Indice" places one person.

Progress, crossed-out cells and the clock are saved on the device after every move.

## Building

Flutter 3.50 or later.

```sh
flutter pub get
flutter test                      # rules, game logic and whole-case widget tests
flutter run                       # on a connected phone, an emulator or the desktop
flutter build apk --release       # Android: build/app/outputs/flutter-apk/app-release.apk
flutter build ipa                 # iOS: on a Mac with Xcode, after choosing a signing team
```

Without a key of its own the Android release build is signed with the debug key, which is enough
to install the APK on your own phone. See "Signing the Android releases" below.

## Continuous integration and releases

`.github/workflows/app.yml` runs on every pull request and every push to `main` that touches
`app/`, and can be started by hand from the Actions tab. It analyses and tests the app, then
builds it twice and keeps the results as downloadable artifacts of the run:

- `sans-alibi-<version>-android.apk`: one release APK for 32-bit and 64-bit ARM devices.
- `sans-alibi-<version>-ios-unsigned.ipa`: built on a macOS runner without any Apple account.

Pushing a tag such as `v1.2.0` does the same with `1.2.0` as the app's version, then attaches
both files to the GitHub release of that tag, creating it if needed. Outside a tag the version
in the file names is `dev`.

The repository is public, so these runs are free. An iPhone refuses an app that is not signed:
the `.ipa` has to be signed before it can be installed. A free Apple ID can sign it for your own
iPhone, for seven days at a time and three apps at most; TestFlight and the App Store need the
paid Apple Developer Program.

### Signing the Android releases

Android installs an update over the previous version only when both carry the same signature.
Without a key of its own, each run signs the APK with the debug key of its runner, which is
different every time: the APK installs, but never as an update. To give every release the same
signature, create a key once and hand it to the workflow as two repository secrets
(Settings → Secrets and variables → Actions):

```sh
keytool -genkeypair -keystore sans-alibi.jks -alias sans-alibi \
  -keyalg RSA -keysize 2048 -validity 10000      # asks for a password
base64 -w0 sans-alibi.jks                        # the value of ANDROID_KEYSTORE_BASE64
```

- `ANDROID_KEYSTORE_BASE64`: the output of the second command.
- `ANDROID_KEYSTORE_PASSWORD`: the password given to the first.

Keep `sans-alibi.jks` and its password somewhere safe and out of the repository: losing them
means the next release cannot update the installed ones. To sign a local build with the same
key, copy the keystore to `android/release.jks` and write `android/key.properties` (both are
ignored by git) with `storeFile=release.jks`, `storePassword`, `keyAlias=sans-alibi` and
`keyPassword`.

## Layout

- `lib/model/`: a case (`puzzle.dart`), the rules (`rules.dart`), a player's progress.
- `lib/game/game_controller.dart`: every move of a game in progress, without any widget.
- `lib/data/store.dart`: the cases and what the device remembers (shared preferences).
- `lib/ui/`: the screens. The plan and its furniture are drawn in `plan_painter.dart`.
- `assets/puzzles.json`: the thirty cases, written by the generator at the root of the repository:
  `node gen.mjs --app app/assets/puzzles.json`, then `python3 verify.py app/assets/puzzles.json`.
- `assets/icon/`: the icon and launch images, rendered by `tool/make_icons.js`. After changing
  them: `dart run flutter_launcher_icons && dart run flutter_native_splash:create`.
- `test/screenshots_test.dart` renders the main screens to PNG files for review:
  `SHOTS_DIR=/some/folder flutter test test/screenshots_test.dart`.
- `tool/update_showcase.sh` takes those screenshots and renders the pictures of the repository's
  README from them (`docs/vitrine.png`, `docs/captures/`). Run it whenever the look of the app
  changes. It needs Node with Playwright.

The fonts, Inter and Playfair Display, are bundled under the SIL Open Font License
(`assets/fonts/OFL-*.txt`).
