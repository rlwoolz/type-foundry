# Type Foundry

A pass-and-play word duel for two, built with Flutter for the web (iPad Home Screen) and Android.

Each round both players secretly spell a word from their own bag of letter tiles, then reveal them in a showdown; the lower score loses HP. Between words you shop for new letters, match three to upgrade them, and attach items.

- Rules and design: [docs/DESIGN.md](docs/DESIGN.md)
- Original plan: [docs/PLAN.md](docs/PLAN.md)
- All numbers: `assets/config/tuning.json` · items: `assets/config/items.json` · look: `assets/themes/`

## Run

```
flutter test
flutter run -d web-server --web-port=8080
```
