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

The Android release build is signed with the debug key, which is enough to install the APK on
your own phone. Publishing on a store needs a real key: see `android/app/build.gradle.kts`.

## Continuous integration

`.github/workflows/app.yml` runs on every pull request and every push to `main` that touches
`app/`, and can be started by hand from the Actions tab. It analyses and tests the app, then
builds it twice and keeps the results as downloadable artifacts of the run:

- `sans-alibi-android`: the release APKs, one per processor architecture.
- `sans-alibi-ios-unsigned`: `sans-alibi-unsigned.ipa`, built on a macOS runner without any Apple
  account.

The repository is public, so these runs are free. An iPhone refuses an app that is not signed:
the `.ipa` has to be signed before it can be installed. A free Apple ID can sign it for your own
iPhone, for seven days at a time and three apps at most; TestFlight and the App Store need the
paid Apple Developer Program.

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

The fonts, Inter and Playfair Display, are bundled under the SIL Open Font License
(`assets/fonts/OFL-*.txt`).
