# Forgeword

A word duel for two, built with Flutter for the web (iPad Home Screen) and Android. Play pass-and-play on one device, or alone against the computer at five difficulty levels.

**Play:** https://rlwoolz.github.io/type-foundry/ (on an iPad, open it in Safari and choose Share → Add to Home Screen).

Each round both players secretly spell a word from their own bag of letter tiles, then reveal them in a showdown; the lower score loses HP. Between words you shop for new letters, forge three copies into a stronger tile, and attach items.

- Rules and design: [docs/DESIGN.md](docs/DESIGN.md)
- Original plan: [docs/PLAN.md](docs/PLAN.md)
- All numbers: `assets/config/tuning.json` · items: `assets/config/items.json` · computer opponent: `assets/config/bots.json` · look: `assets/themes/`

## Run

```
flutter test
flutter run -d web-server --web-port=8080
```

Publish to GitHub Pages: `powershell -NoProfile -ExecutionPolicy Bypass -File tool\deploy.ps1` (builds the web app and pushes it to the `gh-pages` branch).

## Credits

- Word list: ENABLE (public domain), ranked from common to rare with Kevin Atkinson's SCOWL word lists (copyright notice in `assets/words/SCOWL-Copyright.txt`).
- Sounds: Kenney's "Interface Sounds" and "Casino Audio" (CC0), see `assets/sounds/CREDITS.txt`.
