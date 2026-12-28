# Murdoku

A French Murdoku web game: place every person on the house plan (one per row and per column),
then find the murderer, the only person alone with the victim in a room.

- `gen.mjs`: generates the 10 puzzles (4 easy, 3 medium, 3 hard) with a unique solution into `puzzles.js`. Run `node gen.mjs [seed]`.
  With `--app <file> [seed]` it writes the 30 cases of the mobile app as JSON instead.
- `verify.py`: independent brute-force check of uniqueness and of the murderer. Run `python3 verify.py [file]`.
- `index.html`, `app.js`, `style.css`: the static game (progress kept in localStorage).

Served by the user unit `murdoku.service` (127.0.0.1:8771) behind
`tailscale serve --set-path /murdoku`: https://steam-machine.tail7c8eae.ts.net/murdoku/

## Mobile app

`app/` holds *Sans Alibi*, the same game rebuilt as a Flutter app for Android and iOS, with its
own thirty cases. See [app/README.md](app/README.md).
