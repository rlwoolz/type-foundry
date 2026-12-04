# Word autobattler for two — design, setup and build plan (rev 5)

## 1. Context

Robert and his wife play pass-and-play games on her iPad. They like Paperback (word building + deck building) but find its card power levels unbalanced. Robert wants an **original** word game that borrows two autobattler ideas: (1) re-roll a shop, buy into an inventory, match 3 to level up; (2) attach items to units to make them stronger.

Decisions made with Robert:
- **Delivery:** Flutter **web app** added to the iPad Home Screen, hosted on GitHub Pages under his account `rlwoolz`. Android APK must stay possible later.
- **Win style:** HP duel with a shared showdown, about **12–14 rounds** per game.
- **Everything parameterized:** every number, every piece of content, every visual. Changes after simulation or play should be data edits, not code rewrites.
- **Coding will be done by Opus.** This plan is written to be self-contained for that.

Current state: `C:\Users\Robert\Desktop\Word Game` is empty and not a git repo. Flutter, Dart and Git are **not installed**. VS Code, winget and Edge are present. Windows 11, PowerShell 5.1.

Working title **Type Foundry** (placeholder; all names live in one strings file).

## 2. Working agreements (read first)

Robert's stated preferences:
- Simple rules, nothing to memorise. One line of text per item, shown on the tile.
- Matches should feel a little rare and exciting, not automatic.
- Avoid snowballing; the better speller should not also get richer.
- Ask before adding any new mechanic. Tune numbers freely in the tuning file.

**Considered and rejected. Do not re-add without asking:**
flop/community tiles · extra letters or alternate faces on upgraded tiles · item combining/crafting · per-letter innate abilities · "Partner owns 2" badge · buy-XP/levels · coins for word length · selling, merging or itemising starter tiles · an "Echo/retrigger" item · moving tiles from bag back to bench.

Originality: this is its own game. Do not use names, art, card text or layouts from Paperback, Teamfight Tactics or any other game.

Confirmations:
- Approving this plan approves the downloads listed in section 7. Any other download or new package: ask first.
- Never publish (push to GitHub, enable Pages) without Robert's explicit go-ahead at that moment. Robert signs in to GitHub himself; never handle his credentials.
- Do not set global git config. Ask Robert what name and email to use for commits (repo-local config) before the first commit. Commit at milestone ends when he says so.

## 3. Game rules (precise)

### 3.1 Tiles
| Kind | Source | Value | Sell | Merge | Item slots |
|---|---|---|---|---|---|
| **Starter** (A E I O R S T N, one each) | In bag at start | 1 | Never | Never | 0 |
| **Shop tile** | Shared pool via shop | By rarity × star | Yes | Yes | 1 / 2 / 3 by star |

A tile is always exactly one letter. Starters and shop tiles of the same letter are different things and never merge.

| Rarity | Letters | Cost | Value at 1 star | Pool copies per letter |
|---|---|---|---|---|
| Common | E A I O U N R T L S | 2 | 2 | 12 |
| Uncommon | D G B C M P H | 3 | 3 | 10 |
| Rare | F W Y V K | 4 | 5 | 9 |
| Epic | J X Q Z | 5 | 8 | 9 |

Stars (display names Lead / Silver / Gold): value ×1 / ×3 / ×9, slots 1 / 2 / 3. Three identical tiles of the same star fuse into one of the next star.

### 3.2 Zones (per player)
`bag` (ordered draw pile, top is next) · `discard` · `hand` · `bench` (5 slots) · `itemTray`. Shared: `pool` (finite tile supply), each player's own `shop` (5 slots).

### 3.3 Round
1. **Player A's private turn**, always in this order:
   - **Shop** – reroll, buy, put into play, sell, lock, attach items.
   - **Draw** – draw up to hand size (7). If the bag is empty, shuffle the discard into it. If both are empty the hand is short.
   - **Spell** – attach items, arrange tiles into a word, lock in. A player may pass (score 0).
   - Curtain screen: "Pass to B". Nothing of A's turn is visible.
2. **Player B's private turn** – same. Who goes first alternates each round.
3. **Showdown** (shared screen) – both words revealed and scored step by step; damage; income.
4. **Draft** after rounds 3, 6, 9, 12 – 4 different random items face up. Lower HP picks first (tie: loser of the last round; else random), then the other player picks one of the remaining 3.

After spelling, every hand tile (used or not) goes to the discard. Game ends when a player's HP is 0 or less after a showdown.

Word rules: 3+ letters, in the dictionary, not already played by that player this game. Validity is shown live; no penalty for trying.

### 3.4 Shop
- At the start of each shop phase the shop refills free, unless the player locked it last turn.
- Each slot: roll a rarity from the odds-by-round table, then draw a random remaining copy of that rarity from the pool (weighted by remaining copies). If that rarity is empty, fall back to the next lower.
- Tiles shown in a shop are held out of the pool; unbought tiles return on reroll or refill.
- **Reroll: 2 coins.** A reroll never shows the same five tiles it just replaced (unless the pool is too small).
- **Buy:** pay cost; tile goes to the bench (needs a free slot, unless the purchase immediately completes a fuse).
- **Put into play:** bench → top of bag. One-way. So it is in the hand drawn this turn.
- **Fuse:** checked after every buy, across bench + bag + discard. If any copy was in the bag or discard, the fused tile goes on top of the bag; if all three were on the bench it stays on the bench. Items on the copies move to the fused tile in order; extras return to the item tray. Fuses can chain (three Silvers → Gold).
- **Sell:** from bench, refund the full price paid for the copies it represents (cost × 1 / 3 / 9). From bag or discard, half, rounded down. Its copies return to the pool; its items return to the tray.
- The shop highlights an offer that would complete the player's own fuse.

Starting odds by round (Common / Uncommon / Rare / Epic, percent):
rounds 1–2: 75/25/0/0 · 3–4: 60/30/10/0 · 5–6: 45/35/17/3 · 7–8: 35/35/22/8 · 9–10: 25/35/28/12 · 11+: 20/30/32/18.

### 3.5 Economy
- Start with 6 coins. Round 1 has a normal shop, so first hands differ.
- Income at each showdown: stipend by round (4,4,4,5,5,5,6,6,6,7 then 7) + interest (1 per 5 coins held, max 3) + 1 for the round's loser. No income for word length.

### 3.6 Scoring — adds first, multiplies after, at both levels
1. Each tile: (value + flat bonuses on it) × its own multipliers.
2. Word: (sum of tiles + flat word bonuses) × word multipliers.
3. Round the final score to the nearest integer.

Length multiplier: 3–4 letters ×1 · 5 ×1.25 · 6 ×1.5 · 7 ×2 · 8+ ×3 (8 is only reachable with Magnet).

### 3.7 Damage
- Loser takes damage by round: 2 (rounds 1–3), 3 (4–6), 4 (7–9), 5 (10–12), then +1 each round.
- Margin bonus: +1 if winner's score ≥ 1.5× loser's, +2 if ≥ 2×. Tie: no damage, no loser coin.
- Starting HP 26 is a placeholder, calibrated in M4 so the median even match ends in round 12–14.

### 3.8 Items
From drafts only. Attach during your own turn to any of your shop tiles with a free slot, in any zone. Locked once placed. No combining.

| Id | Name | Effect | Level |
|---|---|---|---|
| double_strike | Double Strike | This tile ×2 | tile multiplier |
| lucky | Lucky | 1-in-3 chance this tile ×3 (rolled at showdown) | tile multiplier |
| serif | Serif | Tiles on either side +2 | flat on neighbours |
| long_tail | Long Tail | +1 per letter beyond the 4th | flat on word |
| capital | Capital | If first letter: word ×1.5 | word multiplier |
| full_stop | Full Stop | If last letter: +3 coins | coins at showdown |
| gilded | Gilded | +1 coin when played | coins at showdown |
| spinner | Spinner | 1 free reroll in your next shop when played | next turn |
| chameleon | Chameleon | May be played as any vowel (choose when placing) | spelling |
| anchor | Anchor | If unused, stays in hand (counts toward next hand) | hand |
| blotter | Blotter | When played: next turn, after drawing, may discard 1 and draw 1 | next turn |
| magnet | Magnet | When played: next turn draw 1 extra (max +1 total) | next turn |

### 3.9 Tuning targets
- 3–5 Silvers per player per game; about one Gold per game across both players.
- Median game length 12–14 rounds between even players.
- No letter or item with a win-rate lift far above the rest.
- Watch item: the starters are the eight easiest letters, so 7-letter words may come too readily early. Hand size is tunable.

## 4. Parameterization

**Rule: no gameplay number, content list, colour, size, duration or user-facing string is a literal in logic or widget code.**

### 4.1 Gameplay: `assets/config/tuning.json` → `Tuning`
- `Tuning.fromJson` with a default for every key; the engine takes a `Tuning` object and does no file IO.
- App loads it with `rootBundle`; tools load it with `dart:io` and accept `--tuning <path>` and `--set key=value` overrides.
- Contains: hand size, bench size, shop size, min word length, no-repeat flag, starters, starting coins, reroll cost, stipend schedule, interest step and cap, loser bonus, starting HP, damage schedule, margin thresholds, length multipliers, max extra draw, sell refund rates, draft rounds and size, star table (value multiplier, slots, copies to fuse), rarity table (cost, base value, pool copies, letters), odds-by-round table.

### 4.2 Content: `assets/config/items.json`
Each item: `id`, `effect` (one of a fixed set of effect kinds implemented in code), `params` (its numbers), `enabled`. New items of an existing kind need only JSON; a new kind needs code plus one registry entry.

### 4.3 Look: `assets/themes/<name>/theme.json` → `GameTheme`
- `GameTheme` is a Flutter `ThemeExtension`: colours (table, tile by rarity and star, text, highlight), font family and sizes, corner radii, spacing, animation durations, optional image paths (tile face per star, table background, item icons) and optional sound paths.
- `TileView` is the only widget that draws a tile. It uses the theme image if present, otherwise drawn shapes. Same pattern for `ItemBadge`, `TableBackground`.
- Default theme `plain` uses drawn shapes only. Re-skinning later means adding a theme folder and changing one setting.
- Sizes come from one `GameLayout` helper based on screen size; no fixed pixel sizes in widgets.

### 4.4 Words: `lib/ui/strings.dart`
Game title, star names, item names and text, button labels. One place to rename anything.

## 5. Architecture

```
lib/
  engine/            pure Dart, no Flutter imports, no IO
    tuning.dart        Tuning + fromJson/toJson
    tile.dart          Tile(id, letter, kind, rarity, star, items)
    item.dart          ItemDef, EffectKind, effect registry
    pool.dart          shared supply; draw/return by rarity
    shop.dart          refill, reroll, lock, no-repeat guard
    merge.dart         fuse detection, placement, item carry-over
    economy.dart       income, interest, sell refund
    scoring.dart       scoreWord() -> ScoreBreakdown (ordered steps)
    dictionary.dart    Dictionary(Set<String>); anagram index for bots
    player_state.dart  zones, hp, coins, wordsPlayed, pending effects
    game_state.dart    GameState, Phase enum, toJson/fromJson
    game_engine.dart   actions (below)
    rng.dart           seeded RNG held in state
  ui/
    theme/ game_theme.dart, game_layout.dart, theme_loader.dart
    strings.dart
    game_controller.dart   one ChangeNotifier wrapping the engine
    screens/ home, curtain, turn (shop + spell), showdown, draft, game_over
    widgets/ tile_view, item_badge, shop_row, bench_row, word_row, hand_row, my_tiles_panel, hp_bar
  main.dart
tool/
  shop_odds.dart     Silver/Gold frequency for a tuning
  simulate.dart      bot vs bot full games, sweeps, CSV + console table
  deploy.ps1         build web and publish (run only with Robert's go-ahead)
assets/ config/, themes/plain/, words/enable.txt
test/                engine tests
docs/DESIGN.md       section 2–4 of this plan, kept current
CLAUDE.md            short: commands, the rule in 4, pointers to docs/DESIGN.md
```

Engine actions (each validates the phase and returns a new state or a typed failure):
`newGame(tuning, items, seed, names)` · `reroll` · `buy(slot)` · `putIntoPlay(benchIndex)` · `sell(tileId)` · `toggleLock` · `attachItem(itemId, tileId)` · `endShop` (draws the hand, applies Blotter/Magnet/Anchor) · `blotterSwap(tileId)` · `submitWord(tileIds in order, chameleonChoices)` or `pass` · `resolveShowdown` (returns both `ScoreBreakdown`s, damage, income) · `draftPick(index)`.

Phases: `shopA, spellA, curtain, shopB, spellB, showdown, draft, gameOver` (A/B swap by round).

Engine requirements:
- Deterministic from the seed; all randomness (shuffles, shop, Lucky, drafts) uses the RNG in state.
- `ScoreBreakdown` lists every step in order (tile value, each bonus, each multiplier, running total). The showdown animation and the tests both read it.
- Full state serialises to JSON for save/resume (`shared_preferences`, saved after every action).

UI requirements:
- **Landscape only.** iPad first; must also fit a phone held sideways (about 640 × 360) for the later APK. No portrait layout.
  - Web cannot force orientation in iPad Safari: set `"orientation": "landscape"` in the web manifest, and show a simple "rotate your device" screen whenever height exceeds width.
  - Android: lock to landscape in the manifest / `SystemChrome.setPreferredOrientations`.
- Tap to move tiles (tap hand tile → word row, tap again → back) as the main input, drag as an extra. Tap is more reliable in iPad Safari.
- "My tiles" panel shows every owned tile by zone, for attaching items and planning.
- Always visible: both HP bars, own coins, round number, opponent's last word.
- `web/index.html`: disable text selection, pull-to-refresh, double-tap zoom (`touch-action`, `overscroll-behavior`). Web manifest: standalone display, name, icons.
- No web-only APIs (`dart:html`, `dart:js`); only packages that support web and Android.

Bots (for `tool/simulate.dart`):
- Word choice: enumerate hand subsets, look up the anagram index, score candidates, pick the best. A `skill` setting (0–1) limits the bot to a random share of the dictionary, to model human spellers and unequal pairs.
- Shop policies to compare: roll-heavy, save-for-interest, rare-chaser, balanced. Simple item-placement heuristic.
- Output per run: win rates by policy and skill gap, game-length distribution, Silvers and Golds per player, win-rate lift per letter and per item.

## 6. Environment notes for the coding session

- Shell is Windows PowerShell 5.1: no `&&`; chain with `;` and `if ($?)`.
- After installing Git and Flutter the tool shell's PATH is stale. Call by full path (`C:\dev\flutter\bin\flutter.bat`, `C:\Program Files\Git\cmd\git.exe`) or rebuild `$env:Path` from the registry at the start of each command.
- The first `flutter` command downloads the Dart SDK and can take several minutes: use a long timeout or run in the background.
- Run `flutter --disable-analytics` and `dart --disable-analytics` once.
- Dev server: start through the browser-pane preview tool with a `.claude/launch.json` entry (`runtimeExecutable` = full path to `flutter.bat`, args `run -d web-server --web-port=<port>`), not from the shell.
- Flutter web paints to a canvas, so page-text tools see little. Verify with screenshots; consider turning on Flutter semantics in debug builds so elements are readable and clickable by reference.
- Flutter changes between releases. Check current docs for: PWA/offline behaviour of web builds, `--base-href` for GitHub Pages, and `ThemeExtension` usage, rather than relying on memory.
- GitHub Pages serves from a sub-path: build with `flutter build web --base-href "/<repo>/"`.

## 7. Setup steps (downloads approved with this plan)

1. **Git for Windows**: `winget install Git.Git` (about 65 MB, official release).
2. **Flutter SDK, stable**: `git clone -b stable https://github.com/flutter/flutter.git C:\dev\flutter` (roughly 1–2 GB with the Dart SDK it fetches from Google on first run).
3. Add `C:\dev\flutter\bin` to the **user** PATH; run `flutter doctor`. Web only for now: Android Studio, Visual Studio and Xcode warnings are expected and fine.
4. `flutter create --platforms=web,android .` in `C:\Users\Robert\Desktop\Word Game` (use a valid package name such as `type_foundry`), then `git init`.
5. **Word list**: ENABLE (`enable1.txt`, public domain, about 173k words, about 1.7 MB). Confirm the source and licence at download time; keep words of length 3 to 8.
6. Packages: `shared_preferences` now; an audio package at M5 (ask then).

**Android later (not installed now):** needs the Android SDK and a JDK (several GB), then `flutter build apk`. Works from this PC.

**Publishing:** at the end of M0, with Robert's go-ahead. He creates the repo under `rlwoolz` and signs in when Git prompts. Free-plan Pages sites and their repos are public.

## 8. Milestones and acceptance

- **M0 – Pipeline.** Tooling installed; project created; `CLAUDE.md` and `docs/DESIGN.md` written; `Tuning`, `GameTheme` and strings skeletons in place; a hello screen that reads one value from `tuning.json` and one colour from the theme. Done when it runs in the browser pane and, after Robert's go-ahead, opens from the iPad Home Screen.
- **M1 – Core duel.** Starters, draw, spell with live validation, no-repeat rule, curtain, showdown from `ScoreBreakdown`, damage, HP, game over, save/resume. Done when two people can play a full (shopless) game on one device.
- **M2 – Shop.** `tool/shop_odds.dart` first, to choose starting numbers against the targets in 3.9 and report them to Robert. Then pool, shop, reroll, lock, bench, put into play, fuse, sell, economy.
- **M3 – Items.** Item tray, drafts, attach, all 12 items, My Tiles panel.
- **M4 – Balance.** Bots and `tool/simulate.dart`; calibrate HP for 12–14 rounds; report findings and proposed tuning changes to Robert before applying.
- **M5 – Feel.** Shop roll and fuse animations, showdown score cascade, sound, second theme as proof the skin swaps cleanly.
- **M6 – Android (optional).** Toolchain, APK, landscape lock, phone-landscape layout check.

Each milestone ends with something Robert and his wife can play, and their notes feed the next one.

## 9. Verification

- `flutter analyze` clean; `flutter test` green after every milestone.
- Engine tests must cover: scoring order (Serif next to Double Strike; Capital and length together); every item; fuse placement (bench-only vs any copy in play), chained fuse, item overflow to tray; shop no-repeat reroll, lock, pool conservation (tiles never created or lost); sell refunds by zone and star; draw with empty bag; Anchor, Blotter, Magnet next-turn effects and the +1 cap; income and interest; damage schedule and margin; draft pick order; save/load round trip; same seed gives same game.
- A test that fails if `lib/engine` imports Flutter, and a grep check for stray colour or number literals in `lib/ui/widgets`.
- `dart run tool/shop_odds.dart` and `dart run tool/simulate.dart` against the targets in 3.9.
- Manual: play in the browser pane at iPad-landscape and phone-landscape sizes with screenshots; check the rotate screen appears in portrait; then on the real iPad.
