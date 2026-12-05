# LexiCast

A two-player pass-and-play word autobattler in Flutter, for an iPad (web app on the Home Screen) and later Android.

## Read first
- `docs/DESIGN.md` — current rules, Robert's preferences, rejected ideas, parameterization rule. Wins over the plan.
- `docs/PLAN.md` — original approved plan: architecture (section 5), environment notes (6), milestones (8), verification (9).

## The one rule
No gameplay number, content list, colour, size, duration or user-facing string as a literal in logic or widget code.
- Numbers → `assets/config/tuning.json` (`lib/engine/tuning.dart`)
- Items → `assets/config/items.json` (`lib/engine/item.dart`)
- Computer opponent levels → `assets/config/bots.json` (`BotConfig` in `lib/engine/bot.dart`)
- Tutorial script and steps → `assets/config/tutorial.json` (`lib/ui/tutorial/`, `TutorialScript` in `lib/engine/game_script.dart`); step texts in `Strings.tutorialText`
- Look → `assets/themes/<name>/theme.json` (`lib/ui/theme/`), sizes in tile units via `GameLayout`; animation amounts and durations too (`lib/ui/widgets/motion.dart`)
- Sounds → `assets/sounds/sounds.json` (`lib/ui/sound/`)
- App choices (themes, turn timer options) → `assets/config/app.json` (`lib/ui/game_assets.dart`)
- Text → `lib/ui/strings.dart`

`lib/engine/` is pure Dart: no Flutter, Material, or IO imports (enforced by `test/engine/engine_purity_test.dart`).

## Commands (PowerShell 5.1; no `&&`)
Refresh PATH first in a fresh tool shell:
`$env:Path = [Environment]::GetEnvironmentVariable('Path','Machine') + ';' + [Environment]::GetEnvironmentVariable('Path','User')`
- `flutter analyze` and `flutter test` — both must be clean after every change.
- Dev server: browser-pane preview `flutter-web` from `.claude/launch.json` (port 8080).
- Shop simulator: `dart run tool/shop_odds.dart` (options in its header and DESIGN.md 5).
- Whole-game simulator: `dart run tool/simulate.dart` (bots in `lib/engine/bot.dart`; options in its header; results in DESIGN.md 3.11). `--levels` rates the computer-opponent levels (DESIGN.md 3.12).
- Publish: `powershell -NoProfile -ExecutionPolicy Bypass -File tool\deploy.ps1` builds and pushes to the `gh-pages` branch (only with Robert's go-ahead; push `main` too). The tool shell cannot sign in to GitHub (prompts are off there), and Robert's own shell cannot see the tool shell's pub cache (sandboxed), so: build in the tool shell (`flutter build web --release --base-href /type-foundry/`), then push from Robert's Terminal panel: `git push` and `deploy.ps1 -SkipBuild`. His GitHub sign-in is stored there.
- Flutter 3.50: Material is `package:material_ui/material_ui.dart`, not `package:flutter/material.dart`.

## Confirmations
Never push or publish without Robert's go-ahead at that moment. No global git config. Ask before adding mechanics or packages.

## Testing in the browser pane
Flutter web draws to a canvas: drive it with screenshots and coordinates. The dev server does not hot-reload from here; restart the `flutter-web` preview after code changes, then reload the tab (navigate to the URL) or it keeps showing the old build. Saved games are in localStorage under `flutter.type_foundry.savedGame` (a JSON string inside a JSON string), handy for jumping to a late-game state or planting tiles (e.g. two copies in a player's `bag` or `discard` plus a locked shop offering the third, to test forging; tiles in `bag` show in the shop's Bag row, tiles in `discard` in its Drawn row). Settings are `flutter.type_foundry.theme`, `flutter.type_foundry.soundOn` and `flutter.type_foundry.turnTimer` (seconds, 0 = off); the last New game choice is `flutter.type_foundry.vsComputer` and `flutter.type_foundry.botLevel`. Remove the keys you changed after such tests. The tutorial (How to play → Play the tutorial) saves nothing until Keep playing at its end; in the pane, wait a few seconds between taps (the pane sometimes draws slowly). Animations are mostly too quick for screenshots; the showdown cascade (300 ms steps) can be caught right after Play word. The pane cannot play sound to you: sound is checked by tests (a recording `Sounds`) and by ear on a device.

## Status
- M0 pipeline: done. Published: source on `main` of the public repo `rlwoolz/type-foundry`, site on `gh-pages` at https://rlwoolz.github.io/type-foundry/ (first published from `72079a2`).
- M1 core duel + title menu: done (`83d8fe9`).
- M2 shop: done (engine, simulator, shop screen, showdown income, 2 Silvers → Gold, owned letters favoured, confirm dialogs). Results in DESIGN.md 3.10.
- M3 items: done (all 12 items, attach, drafts, item tray, slot dots, item card on hover / press-and-hold, grey starters). Details in DESIGN.md 3.8 and 5.
- After M3: items drawn as icon tiles (hover/hold for name and effect); letter tiles decluttered (one mark per corner).
- M4: bots and `tool/simulate.dart` done; findings in DESIGN.md 3.11. Robert chose starting HP 34 (median 13 rounds), then 35 in December 2026. Open watch items: Double Strike and Chameleon lead the items (the chaser and early 7-letter words were answered by the growing hand, DESIGN.md 3.14). Ask Robert before changing tuning for these.
- M5 feel: done (animations in `widgets/motion.dart`, showdown cascade, sound via `audioplayers` with Kenney CC0 sounds as WAV, Night theme, Settings screen for look and sound). Details in DESIGN.md 4.3 and 5. Sound and the Night theme still need a check on the real iPad.
- After M5: single player against the computer, levels 1–5 (DESIGN.md 3.12 and 5).
- December 2026: a Gold letter leaves its owner's shop; the owned-letter favour starts next turn (DESIGN.md 3.4); the shop shows last round's income by part; tapping a showdown tile explains its score; the match message says when items went back to the tray. Chaser study in DESIGN.md 3.13 (simulator experiments are not in the code); Robert then chose owned-letter weight 1.5, Gold ×7, interest cap 5 and HP 35 (chaser 77% → 72%, median still 13 rounds).
- December 2026, later: the hand grows with Silver or Gold letters (5 up to 9), straight-line length bonus (9+ letters ×2.5), the word list ranked by commonness with SCOWL so the computer knows everyday words first (`assets/words/words.txt`), a centre-screen match-3 reveal, a "collector" shop style, computer levels recalibrated. The chaser fell from 73% to 49%; the opportunist leads at 62% (DESIGN.md 3.14). Gold options simulated; Robert chose Gold ×7 + remove a starter: after a Gold's reveal the shop asks which starting tile to remove, or Keep them all (`topStarRemovesStarter`, DESIGN.md 3.4).
- December 2026, items: one of each item per tile (the draft screen says so), See my tiles on the draft screen, the Arrow item (the tile to its right ×2), and an item for sale in the shop (Robert chose from round 3 at 6 coins; simulated in DESIGN.md 3.15).
- December 2026, economy and look: 2 coins for losing (coin options in DESIGN.md 3.16); the rising shop odds kept after a study (3.17), with a How to play line saying rarer letters turn up more later; white starter tiles in both themes.
- December 2026, items round two: six old items switched off (`"enabled": false`, effects kept), 17 candidates simulated (DESIGN.md 3.18); Robert chose 13: Double Strike, Lucky, Serif, Arrow, Capital, Full Stop (word ×1.5 when last), Magnet, Twin (×4), Bridge, Short Hand (×1.5), Mirror, Bookmark, Consonance. Watch: the chaser (56-57%).
- December 2026, wording and tutorial: How to play and every item card say how scores add up (+ first, then all × multiply each other; DESIGN.md 3.6); Mirror says it copies only the printed number. "Play the tutorial" on How to play: a 4-round scripted game against the computer with spotlights, covering buying, the bench, putting into play, match 3, interest, reroll, the item for sale, attaching, locking, the draft and selling; Gold explained as 2 Silvers = 6 copies (DESIGN.md 3.19). Published from `9bd15e0`.
- December 2026, after the tutorial: HP bars turn yellow at half HP and red at a quarter (theme `hpWarn`, `hpDanger`, `hpWarnAt`, `hpDangerAt`); a locked shop keeps its unbought letters and refills bought slots and a bought item (DESIGN.md 3.4).
- December 2026: renamed LexiCast (Robert; DESIGN.md 4.4). The package, repo, web address and saved-game keys keep `type_foundry` / `type-foundry`. Published (with the HP colours and lock refill) from `8099d52`.
- December 2026, wording: every text rewritten in plain language (Robert; the rules are DESIGN.md 4.4 "Writing style", follow them for any new text). How to play is sections with headings; the tutorial's Gold step is two steps. Published from `43e0ece`.
- December 2026, the shared supply: How to play and the tutorial now say that both players buy from one limited supply of each letter and compete for copies (Robert; DESIGN.md 3.4). Published with the turn timer.
- December 2026, turn timer: Settings has a turn timer (Off, 30 seconds, 1, 2 or 5 minutes; off by default) for the spelling screen. When the time runs out the game plays a valid word as it stands, otherwise the turn is a pass (Robert; DESIGN.md 3.3). Settings and How to play scroll by finger, wheel and mouse drag (`ScrollArea`). Published from `1f0e043`.
- December 2026, tutorial fixes (Robert): turning the device to portrait and back no longer resets the game or the tutorial; the tutorial box is smaller, with one End tutorial button in the lower-left corner; item cards show above the tutorial's dimming, and an Items row card opens below or beside the item; after tapping a showdown tile, the tutorial explains its score lines and waits for Next (DESIGN.md 3.19 and 5). Published from `ad6d4b4`.
- December 2026, sizes (Robert): every question the game asks is a small `GameDialog` sized like the tutorial box; the shop's buttons are narrower and lower, in proportion with the row labels (DESIGN.md 5, "Dialogs" and "Buttons"). Published from `866a3fc`.
- December 2026, later (Robert): only Silver or Gold letters in play grow the tile draw, not ones on the bench ("tile draw" is the word for it, DESIGN.md 3.3 and 4.4); every button is the shop's size, and Remove a starting tile and See my tiles are `GameDialog`s (DESIGN.md 5, "Buttons"). Published from `2bb5892`.
- December 2026, tester feedback (Robert): the computer is "Bot Kai" (not "AI Kai"); "Health Points (HP)"; a coins step in the tutorial; the shop's income line names coins, shows one and sits at the very top of the shop; tile draw "from 5 to 6"; item slots on shop letters (✓ top-right); a "Losing HP" section in How to play (`Strings.damageRule`); a line under the spelling score saying how it is worked out (`Strings.scoreParts`); every item text a full sentence, no bare + or × (Robert approved them); item cards use the dialogs' width, padding, corners and text size, with the scoring reminder in smaller text (DESIGN.md 3.6, 3.8, 4.4, 5 "Dialogs"). The margin bonus needs a lead of at least 5 points (`marginMinDifference`, Robert's choice; DESIGN.md 3.7). Then more room under the shop's message line (`shopMessageGap`) and white starter tiles E, A and T in the title. Published from `4552b5d`.
- December 2026, the bag (Robert): no bench. A bought tile goes on top of the bag and is drawn that turn; a tile bought this turn sells for full price until the draw, any other for half (`sellRefundSameTurn`, `sellRefund`). The shop's Bag row shows every owned tile, the ones already drawn dimmed, with "N of M tiles left", and says when the bag was refilled. "Forge" replaces "match 3" and "combine" in every text (the code still says fuse). The tutorial's script was rewritten so that every draw keeps the rules (LEARN, TONSIL, RETAIL). The simulator's output did not change (the bots never used the bench). DESIGN.md 3.4, 3.19, 4.4, 5. Then the shop's coins and buttons start level with the price coins, and the Bag row's count sits apart from its name. Published.
- December 2026, Drawn row and metal faces (Robert): the shop and See my tiles show a Bag row (tiles still to draw) and a Drawn row (tiles already drawn) with a line between them, nothing dimmed, so the highlight for tiles that can take an item is clear; Silver and Gold tiles have a metal face from the theme (`starFace`, `starPip`) in place of their rarity colour; a highlighted tile has a ring (`highlightRing`; not in the showdown). DESIGN.md 3.4 and 5 ("Tile faces", "Highlight ring", "Shop screen"). Then (Robert): the showdown's title is "Round N Showdown"; a 10-letter word multiplies by 3 (9 letters stay at 2.5); Magnets add up, and a player never draws more than 10 tiles in a turn (`maxDraw`; the showdown note and the shop say so when the limit costs tiles; DESIGN.md 3.6 and 3.8). Published. Then each shop row's name is centred on the row's first line of tiles or text (`LabelledRow`; DESIGN.md 5, "Shop screen"). Published.
- Next: M6 Android (optional).
- Git identity is repo-local: name `rlwoolz`, email = Robert's GitHub noreply address. Robert does not want his Gmail public: never commit with it.
