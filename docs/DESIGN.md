# Type Foundry — design rules (living document)

This file is the current source of truth for rules, preferences and parameterization. When it and `docs/PLAN.md` (the original approved plan) disagree, this file wins. Update it whenever a rule or decision changes.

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
- Installed and approved so far: Git for Windows, Flutter SDK (`C:\dev\flutter`), ENABLE word list, `shared_preferences`. Any other download or new package: ask first.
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
- Default theme `plain` uses drawn shapes only. Re-skinning later means adding a theme folder, listing it under `assets:` in `pubspec.yaml`, and setting `"theme"` in `assets/config/app.json`.
- Loading of all data files (app.json, tuning, items, theme, word list) is in `lib/ui/game_assets.dart`.
- Sizes come from one `GameLayout` helper based on screen size; no fixed pixel sizes in widgets.

### 4.4 Words: `lib/ui/strings.dart`
Game title, star names, item names and text, button labels, the How to play text (which reads its numbers from tuning). One place to rename anything.

### 4.5 Enforcement
- `test/engine/engine_purity_test.dart`: no Flutter, Material or IO imports in `lib/engine`.
- `test/ui_literals_test.dart`: no colours and no numbers other than 0, 1, 2 (or 0.0, 1.0) in `lib/ui/screens` and `lib/ui/widgets`, outside strings and comments.

## 5. Implementation notes (differences from docs/PLAN.md)

- **Engine mutates in place.** `GameEngine` actions check everything first and return a `Failure` without touching state if refused, or null after updating `state` in place. Simpler and faster for the simulator than returning new states.
- **Screens:** title menu (Continue / New game / How to play), new game (two names, remembered), curtain ("Pass to …"), turn, showdown, game over (round-by-round table, Rematch). `GameScreen` picks the screen from the phase.
- **Resume safety:** a game resumed in the middle of a turn shows the "Pass to …" curtain first, so the other player never sees a hand.
- **Tiles respond on touch-down** (`Listener.onPointerDown`), not on tap: instant, and fast tapping never drops a tile.
- **Saves** live in `shared_preferences` (browser storage on the web). The save includes the tuning the game started with; `GameState.saveVersion` drops incompatible saves.
- **Shop phase** exists in the engine but the controller skips straight to drawing until milestone 2.

