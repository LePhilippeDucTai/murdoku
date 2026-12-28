# Murdoku

A French Murdoku web game: place every person on the house plan (one per row and per column),
then find the murderer, the only person alone with the victim in a room.

- `gen.mjs`: generates the 10 puzzles (4 easy, 3 medium, 3 hard) with a unique solution into `puzzles.js`. Run `node gen.mjs [seed]`.
- `verify.py`: independent brute-force check of uniqueness and of the murderer. Run `python3 verify.py`.
- `index.html`, `app.js`, `style.css`: the static game (progress kept in localStorage).

Served by the user unit `murdoku.service` (127.0.0.1:8771) behind
`tailscale serve --set-path /murdoku`: https://steam-machine.tail7c8eae.ts.net/murdoku/

## Mobile app (Tauri 2)

The same static game is wrapped in a native shell with [Tauri 2](https://tauri.app): the UI runs in the
system webview and `src-tauri/` holds the Rust shell. Nothing is rewritten; `scripts/copy-web.mjs`
copies `index.html`, `app.js`, `style.css` and `puzzles.js` into `dist/`, which Tauri embeds.

- `npm install`: installs the Tauri CLI.
- `npm run tauri dev`: desktop window, for a quick check.
- `npm run android:build`: Android APK. Needs the Android SDK and NDK (`ANDROID_HOME`, `NDK_HOME`),
  a JDK, and the Rust Android targets.
- iOS, later and on a Mac with Xcode only: `npm run tauri ios init` once (creates `src-tauri/gen/apple`),
  then `npm run ios:dev` or `npm run ios:build`. The Rust crate is already set up for it
  (`staticlib` output and the mobile entry point in `src-tauri/src/lib.rs`).

`assets/icon.svg` is the icon source; after rendering it to a 1024×1024 PNG, `npm run tauri icon <png>`
regenerates every size in `src-tauri/icons/`.
