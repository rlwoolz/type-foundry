# Forgeword — design rules (living document)

This file is the current source of truth for rules, preferences and parameterization. When it and `docs/PLAN.md` (the original approved plan) disagree, this file wins. Update it whenever a rule or decision changes.

## 2. Working agreements (read first)

Robert's stated preferences:
- Simple rules, nothing to memorise. One line of text per item, shown on the tile.
- Matches should feel a little rare and exciting, not automatic.
- Avoid snowballing; the better speller should not also get richer.
- Ask before adding any new mechanic. Tune numbers freely in the tuning file.
- Plain wording in the game (December 2026; details in 4.4): clear, professional sentences that anyone understands on first reading.

**Considered and rejected. Do not re-add without asking:**
flop/community tiles · extra letters or alternate faces on upgraded tiles · item combining/crafting · per-letter innate abilities · "Partner owns 2" badge · buy-XP/levels · coins for word length · selling, merging or itemising starter tiles (exception, Robert, December 2026: removing one starter as the reward for making a Gold is fine, because it is rare and earned; see 3.14) · an "Echo/retrigger" item (Robert, December 2026: still no; "the tile to its right ×2" instead; Mirror, which copies a neighbour's value, he chose to test) · the bench (Robert removed it in December 2026: bought tiles go straight into the bag, 3.4; before that, "moving tiles from bag back to bench" was rejected) · a fourth player (Robert, 6 December 2026: too much for the screens; two or three players only, 3.33).

Originality: this is its own game. Do not use names, art, card text or layouts from Paperback, Teamfight Tactics or any other game.

Confirmations:
- Installed and approved so far: Git for Windows, Flutter SDK (`C:\dev\flutter`), ENABLE word list, `shared_preferences`, `audioplayers` and Kenney's CC0 sounds (M5), the SCOWL word lists (December 2026, to rank words by how common they are; only the ranking is kept, see 5). Any other download or new package: ask first.
- Never publish (push to GitHub, enable Pages) without Robert's explicit go-ahead at that moment. Robert signs in to GitHub himself; never handle his credentials.
- Do not set global git config. Ask Robert what name and email to use for commits (repo-local config) before the first commit. Commit at milestone ends when he says so.

## 3. Game rules (precise)

### 3.1 Tiles
| Kind | Source | Value | Sell | Merge | Item slots |
|---|---|---|---|---|---|
| **Starter** (8 tiles: A E I O, and 4 of D L N R S T picked at random for each game; both players start with the same 8) | In bag at start | 1 | Never | Never | 0 |
| **Shop tile** | Shared pool via shop | By rarity × star | Yes | Yes | 1 / 2 / 3 by star |

A tile is always exactly one letter. Starters and shop tiles of the same letter are different things and never merge.

| Rarity | Letters | Cost | Value at 1 star | Pool copies per letter |
|---|---|---|---|---|
| Common | E A I O D N R T L S | 2 | 2 | 11 |
| Uncommon | U G B C M P H | 3 | 3 | 10 |
| Rare | F W Y V K | 4 | 6 | 9 |
| Epic | J X Z | 5 | 10 | 8 |

Letters (Robert, 6 December 2026, 3.29; before: U at 2 coins and D at 3, 4-coin letters 5 points, 5-coin letters J X Q Z at 8 points): **Q is not in the game** (it was played in 4–5% of the rounds it was owned, 3.26), U and D swapped tiers, and the dear letters are worth more so that they are worth chasing. Every letter of a tier has the same points: Robert does not want per-letter points in the tuning for V alone, and accepts V as the one clearly weak letter of its tier.

Starting tiles (Robert, 6 December 2026, 3.29; before: always A E I O R S T N): the four vowels are the same every game; the four consonants are picked at random from the other 2-coin letters, so there are 15 different starts. For variety from game to game, not for balance.

Copies (Robert, 5 December 2026, 3.22; before: 12-10-9-9): with 11, two players cannot both forge a Gold of a common letter (6 copies each), so some games have a race for it; with 8, a 5-coin letter cannot reach Gold once the other player owns a Silver of it; and the counts step down evenly, 11-10-9-8.

Stars (display names Lead / Silver / Gold): value ×1 / ×3 / ×6 (Gold was ×9, then ×7 from December 2026, 3.13; ×6 since 5 December 2026, 3.22: Robert finds Silver ×3 intuitive, and a Gold still removes a starter and packs many points into one tile), slots 1 / 2 / 3. Three identical Leads fuse into a Silver; **two identical Silvers fuse into a Gold** (Robert, M2: Gold is not an insane spike, so 6 copies is fine). Tuning: `copiesToFuse: [3, 2]`. On screen, higher stars get a thicker border, one ★ per star above Lead, and a metal face (silver, gold) in place of the rarity colour (section 5, "Tile faces").

### 3.2 Zones (per player)
`bag` (ordered draw pile, top is next) · `discard` · `hand` · `itemTray`. No bench since December 2026 (3.4). The game calls bag, discard and hand together "your bag" (3.4, "The bag in plain sight"). Shared: `pool` (finite tile supply), each player's own `shop` (5 slots).

### 3.3 Round
1. **Player A's private turn**, always in this order:
   - **Shop** – reroll, buy, sell, lock, attach items.
   - **Draw** – draw up to hand size. If the bag is empty, shuffle the discard into it. If both are empty the hand is short.
   - **Spell** – attach items, arrange tiles into a word, lock in. A player may pass (score 0).
   - Curtain screen: "Pass to B". Nothing of A's turn is visible.
2. **Player B's private turn** – same. Who goes first alternates each round.
3. **Showdown** (shared screen) – both words revealed and scored step by step; damage; income.
4. **Draft** after rounds 3, 6, 9, 12 – 4 different random items face up. Lower HP picks first (tie: loser of the last round; else random), then the other player picks one of the remaining 3.

**With three players** (3.33) a round has three private turns, the first turn moves on by one seat each round, the showdown reveals three words, and in the draft the third picker chooses from the last 2.

**The tile draw grows** (Robert, December 2026): 5, plus 1 for each different letter the player owns at Silver or Gold, up to 10 (`handSize` 5, `handSizePerUpgradedLetter` 1, `maxHandSize` 10; up to 9 until 5 December 2026, 3.22). A second Silver of the same letter adds nothing; selling the tile takes the extra away again. While the limit was 9, Magnet's extra tile came on top, so a hand could hold 10; Magnet is switched off now that the tile draw reaches 10 by itself (Robert, 3.22). Robert chose this over "+1 for each new letter", which would reach 9 after the second shop. The Draw button says how many tiles ("Draw 7 tiles"). The forge reveal says "Your tile draw increases from 6 to 7 tiles" when it grows. Before: a fixed hand of 7. (While the game had a bench, a Silver on it did not count until it was put into play; with the bench gone every owned tile counts.)

After spelling, every hand tile (used or not) goes to the discard. Game ends when a player's HP is 0 or less after a showdown.

Word rules: 3+ letters, in the dictionary. Validity is shown live; no penalty for trying. A player may play the same word again (Robert, December 2026; `noRepeatWords` false). Until then a word could not be repeated by the same player in one game; the switch is still in tuning.json, and How to play mentions the rule only when it is on. Simulated (1000 games, quick run, seed 1) with the rule on and off: no real change, the median game still 13 rounds and the shop styles within sampling noise (balanced 55% → 59%, roller 36% → 31%, collector 38% → 43%, opportunist 68% → 66%, chaser 61% → 59%, about 330 games each). A game saved before the change keeps the old rule (a save carries its own tuning).

**Turn timer** (Robert, December 2026; optional, off by default). Settings offers Off, 30 seconds, 1 minute, 2 minutes and 5 minutes. With a limit set, the spelling screen shows "Time left: m:ss" under the "Spell a word" line; it turns red and pulses for the last 10 seconds. When the time runs out, the game plays the word in the word row if it is valid (the same check as the line under the word row), otherwise the turn is a pass. Any open dialog (Pass, play as, attach) closes first.
- The timer covers spelling only: the shop has no limit. Each player's spelling turn gets the full time. The time starts again if the spelling screen is reopened (after the menu, or a resumed game).
- No timer in the tutorial or for the computer.
- It is a UI rule, not an engine rule: the engine and the simulator know nothing of it, and it is not part of a saved game. `GameController.timeUp()` decides between the word and a pass; `TurnCountdown` (`lib/ui/widgets/turn_countdown.dart`) counts one-second ticks.
- Data: `"turnTimer"` in `assets/config/app.json` (`optionsSeconds`, with 0 = off; `defaultSeconds`; `warnAtSeconds`) → `TurnTimerConfig` in `lib/ui/game_assets.dart`. The choice is saved on the device (`type_foundry.turnTimer`, in seconds); a saved value that is no longer offered falls back to the default.

### 3.4 Shop
- At the start of each shop phase the shop refills free. If the player locked it last turn, the offers they did not buy stay in their slots and only the empty slots are filled, as is the item for sale if it was bought (Robert, December 2026: a lock keeps letters, not empty slots; simulated, no change in balance, as the bots seldom lock). A lock lasts one turn: the kept offers come back unlocked.
- Each slot: roll a rarity from the odds-by-round table, then draw a random remaining copy of that rarity from the pool (weighted by remaining copies). If that rarity is empty, fall back to the next lower.
- **Owned letters are favoured** (Robert, M2): within the rolled rarity, a letter the player owns as a shop tile weighs `ownedLetterWeight` (1.5; 2.0 until Robert lowered it in December 2026, 3.13) times as much. Rarity odds are unchanged. Starters do not count.
- **The favour starts next turn** (Robert, December 2026; `favourFromNextTurn`): only letters the player owned when their turn began count. A tile bought this turn counts from their next turn, so buying and then rerolling gains nothing. The letters are fixed at the start of the turn and saved with the game.
- **A Gold letter leaves your shop** (Robert, December 2026; `topStarLeavesShop`): once a player owns a tile of a letter at the top star, their own shop no longer offers that letter (new offers only: a locked offer stays). The other player's shop still can. Selling the Gold brings it back.
- **A Gold removes a starter** (Robert, December 2026; `topStarRemovesStarter`; chosen over Gold ×9 after 3.14): making a Gold lets the player remove one of their starting tiles from the game for good, in that shop phase. After the forge reveal the shop asks "Remove a starting tile?" with the player's starters: tap one, then Remove (it says which), or Keep them all. The question stays until answered (also after a resume); a chance not used by the end of the shop is lost. Never more chances than starters left. The computer always removes one (5).
- Tiles shown in a shop are held out of the pool; unbought tiles return on reroll or refill.
- **Said in the game** (Robert, December 2026: nothing told players the supply is shared and limited). How to play has a section "The shared supply of letters": the copies of each letter by its price (from `poolCopies`), that a Gold takes 6, that two players collecting the same letter may not both reach a Gold, that an exhausted letter stops appearing, and that selling returns copies. The tutorial has a `supply` step after the Gold step. The game calls the pool "the supply".
- **Reroll: 2 coins.** A reroll never shows the same five tiles it just replaced (unless the pool is too small).
- **No bench** (Robert, December 2026: he had never filled it, and it added a step to every purchase). Until then a bought tile went to a bench of 5 slots, and "Put into play" moved it to the top of the bag, one way. The bots never used the bench (they put every tile into play at once), so every balance number already described the game without it: the simulator's output is the same, line for line, before and after. What the bench was for is covered by Lock shop (save an offer for later) and the full refund below (change your mind this turn).
- **Buy:** pay cost; the tile goes on top of the bag, so it is in the hand drawn this turn ("You always draw the tiles you bought this turn"; if a player buys more tiles than their tile draw, the last ones bought come first and the rest stay on top for next turn). No limit on tiles owned.
- **Forge** (the game's word since December 2026; the code says fuse): checked after every buy, across hand, bag and discard. 3 copies of a bought letter are forged into a Silver, 2 Silvers into a Gold. The new tile goes on top of the bag (in the hand if a copy was in hand), so it is drawn this turn. **Every item on the copies moves to the new tile; if it has too few slots, the item attached last goes back to the item tray** (Robert, 6 December 2026; before, the copies' items were taken in the order hand, bag, discard, so which item went back depended on where the tiles lay). Each attach is stamped with a count (`GameState.attachCount`, `Tile.itemTimes`), and the forged tile takes the items oldest first (`fuseAll` in merge.dart). A repeat of an item the tile already holds also goes back (3.8). Forging can chain (the Silver that completes a pair of Silvers becomes a Gold at once). Only a Gold can be short of a slot: a Silver with 2 items, plus three Leads of which 2 have items; the Leads make a Silver with their 2 items, the two Silvers make a Gold with the 3 oldest of the 4 items, and the newest goes back to the tray. The message line names the item and the reason (`Strings.fused`): "A Gold tile holds 3 items, so Full Stop, the item you attached last, went back to your tray." or "Double Strike went back to your tray. A tile can't hold two of the same item." (before: "One item did not fit and went back to your tray." for both, which read as a missing slot when it was a repeat). A game saved before this has no attach times: its items count as attached at the same time and keep the old order.
- **Sell:** a tile bought this turn sells for the full price paid (`sellRefundSameTurn` 1.0) until the player draws; any other tile for half, rounded down (`sellRefund` 0.5), for the copies it represents (cost × 1 / 3 / 6). A Silver or Gold counts as bought this turn only if every copy in it was (`PlayerState.boughtThisTurn`, saved with the game, cleared at the draw). Its copies return to the pool; its items return to the tray. Sell asks for confirmation, and the question says which price applies.
- **Sell an item** (Robert, 6 December 2026: an item won in the draft that a player does not want, or has no letter for, should be worth coins for interest or rerolls). An item in the item tray can be sold in the shop, by the same rule as a tile: half the shop's price for an item, rounded down (7 × `sellRefund` = 3 coins; a drafted item counts as that price too), or the full 7 coins for an item bought from the shop this turn, until the player draws (`Tuning.itemSellValue`, `GameEngine.sellItem`, `PlayerState.itemsBoughtThisTurn`, saved with the game and cleared at the draw; a save without it loads). No new tuning number. Only from the tray and only in the shop: an item on a tile cannot be sold (selling the tile sends it back to the tray, where it can), and there is no selling while spelling. The sold item leaves the game; the shop does not offer it again that turn. With two of the same item in the tray, one of them bought this turn, the first one sold gets the full price. On screen: tap the item in the Items row (as for attaching), and the Sell button reads "Sell: 3 coins"; the message says "Tap a tile with a free slot to attach Brackets, or tap Sell to sell it."; Sell asks first ("Sell Brackets for 3 coins?"), and the question says which price applies. How to play has "Selling items" in the Items chapter (`Strings.sellItemRule`, numbers from the tuning). The tutorial does not teach it, and its attach steps do not light the Sell button. The computer never sells an item, so the simulator's output is unchanged. Not simulated: an item was measured as worth about 8 coins to its holder (a buyer breaks even at that price, 3.31), so selling one for 3 is a choice for a player who cannot use it, not a habit that wins.
- **The bag in plain sight** (Robert, December 2026: players could not tell what was left to draw). The shop shows every tile the player owns in two rows, each A to Z, with a thin line between them: the **Bag** row (tiles still to draw: the bag, and any kept in hand) and the **Drawn** row (tiles in the discard). No tile is dimmed. At first one Bag row showed all of them with the drawn ones dimmed; Robert, December 2026: that clashed with the highlight for tiles that can take an item (in the tutorial the Silver L to attach to was dimmed and the starters, which cannot take items, were bright), so the two groups are told apart by place, not by brightness. Under the Bag row's name: "6 of 11 tiles left". An empty row says so ("None yet." under Drawn; "Your bag is empty. The drawn tiles go back into it when you draw." under Bag). When the bag runs out during a draw, the discard is shuffled back in (a refill); the next shop's message line says "Your bag ran out last turn, so the tiles you had drawn went back into it" (`PlayerState.bagRefilled`, set by the draw, cleared by the next one). How to play has a "Your bag" section and the tutorial two steps (3.19). New tiles still go on top of the bag (kept on purpose: a purchase pays off at once), said by its result.
- The shop highlights an offer that would complete the player's own fuse.

Starting odds by round (Common / Uncommon / Rare / Epic, percent):
rounds 1–2: 73/25/2/0 · 3–4: 55/31/12/2 · 5–6: 41/33/18/8 · 7–8: 31/33/23/13 · 9–10: 24/32/27/17 · 11+: 20/30/30/20.
(Robert's table, 6 December 2026, 3.29: dear letters come earlier and more often. Before: 75/25/0/0 · 60/30/10/0 · 45/35/17/3 · 35/35/22/8 · 25/35/28/12 · 20/30/32/18.)

### 3.5 Economy
- Start with 6 coins. Round 1 has a normal shop, so first hands differ.
- Income at each showdown: stipend by round (4,4,4,5,5,5,6,6,6,7,7,7, then 8 from round 13: Robert, 6 December 2026; it was 7 from round 10 on. Simulated: no measurable change, since only a quarter of games reach a shop after round 13) + interest (1 per 5 coins held, max 5, so 25 coins kept earn the most; max 3 until Robert raised it in December 2026) + 2 for the round's loser (1 until Robert raised it in December 2026, 3.16). No income for word length.
- The next shop shows where it came from (Robert, December 2026), at the very top of the shop, above the message line (under it at first; Robert moved it up because its coin sat too close to the price coin on the first shop letter): the total on a coin, then "coins received after the last round: 6 for the round, 3 interest, 2 for losing, 2 from items" (`RoundResult.incomeParts`, `Strings.incomeLine`). Until the tester feedback of December 2026 it read "Last round +12: 6 per round, …", which did not say coins or show one.

### 3.6 Scoring — adds first, multiplies after, at both levels
1. Each tile: (value + flat bonuses on it) × its own multipliers.
2. Word: (sum of tiles + flat word bonuses) × word multipliers.
3. Round the final score to the nearest integer.

An item that adds points adds its number × the star multiplier of the tile the item is on (×1, Silver ×3, Gold ×6; `flatItemsScaleWithStar`, December 2026, 3.21).

Length multiplier (Robert, December 2026: a straight line, +0.25 per letter after 4, with a little extra for the longest words): 3–4 letters ×1 · 5 ×1.25 · 6 ×1.5 · 7 ×1.75 · 8 ×2 · 9 ×2.5 · 10 ×3 (Robert, December 2026; 10 letters was ×2.5 like 9. A 10-letter word needs a tile draw of 9 and a Magnet, or several Magnets; the simulator's bots never played one in 2000 games, so its output did not change). Before: 7 ×2, 8+ ×3 (8 was only reachable with Magnet).

**Saying it in the game** (Robert, December 2026: it was not clear whether Double Strike also doubles a Twin or Lucky bonus). How to play has a "How item bonuses combine" section built from the items that are on, naming the items at each step: a tile's + bonuses first (Serif), then every × on it (Double Strike, Lucky, Arrow, Twin, Bridge). The ×s multiply each other and the + bonuses too: Double Strike ×2 and Twin ×4 on one tile make ×8, and a Serif beside a Double Strike tile adds +2, not +1 (Serif adds 1 since December 2026, 3.21). Then the tiles are added, the word's + bonuses (Consonance), then the length bonus and every word × (Capital, Full Stop, Short Hand). Mirror adds only the number shown on its neighbour (it is named with Serif among the items that add to a tile). Before that section, "Items on Silver and Gold tiles" says which items add more on a stronger tile (3.21). Every item card ends with "The game adds points first, then multiplies the result." (`Strings.scoreRuleShort`), in a smaller text than the rest of the card (theme size `peekNote` 0.18; Robert: a player needs the reminder only in the first few games). Which step an effect acts at is `EffectKind.scoreLevel` (`lib/engine/item.dart`), so a new item lands in the right list.

**The score line while spelling** (Robert, December 2026, tester feedback: show the word multiplier where the game says the projected points). Under "SLATE scores 6" a smaller line says how: "5 tile points × 1.25 for 5 letters = 6.25, rounded to 6" (`Strings.scoreParts`, from the `ScoreBreakdown`). With word items: "(8 tile points + 5 Consonance) × 1.75 for 7 letters × 1.5 Capital = 34.13, rounded to 34". A word too short for the bonus says "3 tile points. Words of 5 or more letters earn a length bonus." The rounding part shows only when the product is not whole. "Tile points" is the sum of the tiles after their own items.

### 3.7 Damage
- Loser takes damage by round: **5 in round 1, then 1 more each round** (`damageByRound` [5], `damageGrowthAfterSchedule` 1; Robert, 6 December 2026: the stakes should feel as if they rise all the time, 3.31). Before: 6 (rounds 1–3), 9 (4–6), 12 (7–9), 15 (10–12), then +3 each round. Each three rounds cost the same as before (18, 27, 36, 45: 126 HP over 12 rounds), so games last as long.
- Margin bonus, three kinds of win: +3 if winner's score ≥ 2× loser's (a "big win"), +6 if ≥ 3× (a "huge win"), +9 if ≥ 5× (a "crushing win"; Robert, 6 December 2026: a third tier, with every bonus a multiple of 3, to give wide play back some of what the rarer big wins cost; 3.23). For these wins a pass counts as 3 points (next bullet but two). The first two thresholds: (Robert, 5 December 2026: at 1.5× and 2× big wins felt too commonplace and should feel more special; 3.23). Tie: no damage, no loser coin.
- **Three players** (3.33): the lowest score loses what the loser loses here; a score in between loses a third of it, rounded to the nearest whole number; the best word loses nothing; big wins are measured against the best word, for every loser. Starting HP is 100 as well.
- **Starting HP 100** (Robert, 5 December 2026: 35 felt random, 100 feels natural), with every damage number three times what it was at 35 HP (2 3 4 5 then +1, bonus +1 / +2), so games last as long: median 13 rounds (3.23). Earlier: 34 in M4, up from the placeholder 26; 35 in December 2026. The older sections of this document give damage and HP on the 35 scale.
- How to play has a "Losing HP" section with the rule, built from the tuning (`Strings.damageRule`; Robert, December 2026: testers asked what the rule is). Since the lookup tables (6 December 2026; section 5, "How to play") it gives the first round's loss, the last scheduled round's loss and the growth after it ("The loser loses 6 HP in round 1. The loss grows as the game goes on, to 15 HP in round 12. From round 13 on, the loss grows by 3 HP each round."), and the round table gives every round. With the loss growing every round (3.31) it says "The loser loses 5 HP in round 1. The loss grows by 1 HP each round." (`Strings.damageGrowth`, also the round table's note). The extra HP of a big win is the next section, "Big, huge and crushing wins" (`Strings.bigWinRule`).
- **"Big win", "Huge win", "Crushing win"** are the game's names for a win that earns the first, second and third margin bonus (`Strings.winNames`, by `Tuning.marginLevelFor`; "big win" is Robert's, 5 December 2026; he proposed big, huge and massive, and took "crushing" for the top because huge and massive mean the same). The showdown shows the extra damage apart from the round's damage (section 5, "Showdown cascade"). How to play says: "A win by many points costs the loser extra HP. A big win is a score at least 2 times the loser's score, and it costs 3 extra HP. A huge win is a score at least 3 times the loser's score, and it costs 6 extra HP. A crushing win is a score at least 5 times the loser's score, and it costs 9 extra HP. The loser loses this extra HP only if the two scores are at least 5 points apart. For these wins, a pass counts as 3 points." The tutorial's round 2 (17 points against 4) says "That includes 6 extra HP for a huge win." A saved game with two tiers shows them as big and huge.
- **For big wins a pass counts as 3 points** (`marginPassScore`, 0 = a pass counts as the 0 points it scores; Robert, 6 December 2026: in the first rounds a player often has to pass, and any word of 5 points was then a crushing win). A loser's score below 3 counts as 3 for the ratio and for the minimum lead (`Tuning.marginScoreOf`, used by `marginTierFor`), so against a pass a big win takes 8 points, a huge win 9 and a crushing win 15: exactly what they take against a word of 3 points. 3 is the lowest score a word can have (three starting tiles), so a pass is never punished more than the weakest word, and no word is punished more than a pass. The round's own HP loss is unchanged, and a pass still scores 0. The showdown says so when its result is tapped after a big win over a pass ("A pass counts as 3 points.", `Strings.passCounts`; until 7 December 2026 in a second result line, section 5 "One result line"). How to play: "For these wins, a pass counts as 3 points." Simulated (1000 games, casual spellers, before → after): two players: median 13 rounds both, crushing wins 12% → 9% of decided rounds, huge wins 13% → 14%, big wins 20% both, games over by round 10 8% → 7%; three players: median 12 rounds both, crushing 12% → 10% of HP losses, huge 15% → 17%. Shop styles and items within 2 points of before.
- **A minimum lead for the margin bonus: 5 points** (`marginMinDifference`, 0 = off; Robert chose 5 in December 2026; the HP figures in this bullet are on the old 35 scale). Robert: in round 1 a 3-point word against a 6-point word lost 2 + 2 HP, because 6 is twice 3; he suggested the bonus should need a raw difference of at least X points. The margin bonus applies only when the scores are at least 5 apart (`Tuning.marginBonusFor`), so that round now costs 2 HP, and a pass against a 3- or 4-point word too. The How to play rule says: "The loser loses this extra HP only if the two scores are at least 5 points apart." Simulated (600 games each, casual v casual, HP 35; share of decided rounds with each bonus):

| `marginMinDifference` | Median rounds | +1 HP | +2 HP |
|---|---|---|---|
| 0 (before) | 13 | 23% | 44% |
| 4 | 13 | 17% | 43% |
| **5 (chosen)** | 13 | 16% | 42% |
| 6 | 13 | 14% | 41% |
| 10 | 13 | 10% | 35% |

  Rounds 1 to 3 have an average score of 6.6 and an average margin of 3.3; rounds 4 to 6 an average margin of 8.6. So a minimum of 5 removes most early-round bonuses and leaves later rounds almost as they are.

### 3.8 Items
From drafts (and, if switched on, one item for sale in each shop: 3.15). Attach during your own turn to any of your shop tiles with a free slot, in any zone. Locked once placed. No combining.
- **One of each item per tile** (Robert, December 2026; `oneOfEachItemPerTile`): a tile can't hold two of the same item, so no ×4 from two Double Strikes. Attaching a repeat is refused with "That tile already has Horseshoe. A tile can't hold two of the same item." Forging keeps the copy attached first and sends a repeat back to the tray, and the message says why (3.4). The draft screen and How to play say so.
- **Draft screen, See my tiles** (Robert, December 2026): shows the picking player's tiles (a Bag row and a Drawn row with a line between them, as in the shop) over the draft screen, each with its slot marks; hover or hold a tile to read its items. On the shared screen the other player sees them too.

How each kind resolves (M3):
- Score items follow 3.6: Serif's bonus lands on each neighbour before that tile's own multipliers; Consonance adds to the word before the length multiplier; Capital multiplies the word after it.
- Arrow (December 2026, Robert's "the tile to its right ×2"; effect `nextTileMultiplier`): multiplies the next letter in the word, after that tile's own multipliers (Double Strike then Arrow: ×4 on that tile). On the last letter it does nothing. The showdown's tile explanation lists it on the tile it multiplied. The computer puts it on its cheapest tile, so a big tile can follow it; its word search tries tile orders, so it uses the Arrow when it can.
- Horseshoe (id `lucky`) is rolled at the showdown with the game's RNG. The spelling preview ignores it and says "LEARN scores 12, or more if Horseshoe brings luck"; a hit shows as "Lucky! K ×3" at the showdown.
- "When played" items resolve at the showdown (none is in play since Magnet was switched off, 3.22; the rules below still hold for it): Magnet's extra tile is drawn with the next hand. **Magnets add up** (Robert, December 2026): each Magnet played adds its own tile, and a player never draws more than 10 tiles in a turn (`maxDraw` 10, the length of the longest words in the list and the most tiles the hand row has room for; `maxExtraDraw` 5 is a second limit on the extra tiles alone, and 1 gives the old rule). Before, all Magnets together added 1 tile, so a second Magnet in the same word did nothing though its card said it would. Robert's other option, drawing more than 10 tiles and playing at most 10, was not taken: the tiles would not fit the row. When the limit costs a player tiles (a tile draw of 9 with two Magnets, or 8 with three: very rare), the showdown's note says "1 extra tile next turn (you can draw 10 tiles at most)" and the next shop's message line says "You can draw 10 tiles at most, so 1 extra tile from your items is lost"; How to play's Tile draw section says a player never draws more than 10 tiles. Simulated with 2000 games: Magnet stays at 48–49%, nothing else moves. Bookmark: a played Bookmark tile goes on top of the bag instead of the discard, so it is in the next hand (an unplayed one is discarded as usual).
- Items added in December 2026 (Robert's picks and ideas; 3.18 has the simulation). Robert then chose the 13 in the table below.
  - Twin looks at the letters as played: its tile ×4 when the word has the item's letter at least twice; a starter counts as the other copy. Two other forms of the same idea were tested and switched off: Pair (its tile +4) and Ditto (word ×1.5).
  - Bridge: its tile ×3 when the letters on both sides are vowels (`vowels` in tuning.json, AEIOU).
  - Short Hand: word ×1.5 for words of 4 letters or fewer.
  - Mirror (changed in December 2026, 3.21; effect `addBestNeighbour`): adds the more valuable neighbour's value before items to its own tile (a Double Strike on the neighbour is not added; one on its own tile multiplies the sum). Shown as a bonus on the tile. It does not grow with its own tile's star. The first form, "worth as much as the more valuable neighbour" (`copyBestNeighbour`), is switched off as `mirror_copy`.
  - Consonance: +1 to the word per consonant. Umlaut (+1 per vowel) and Long Tail (+1 per letter after the 3rd) were tested and switched off.
  - Full Stop now multiplies the word ×1.5 when last (the mirror of Capital); the coin version is switched off.
  - Word bonuses carry the index of the tile that holds the item, so the showdown's tile explanation credits the right tile.
  - The computer puts Mirror on its cheapest tile (like Arrow), Twin (and Pair, Ditto) on its best tile whose letter it owns twice, and Bridge on its best consonant. Its draft order (`draftOrder` in bots.json) follows the win rates in 3.18.
- Switched off in December 2026 (Robert): Chameleon, Spinner, Full Stop's coins (`full_stop_coins`), Blotter, Gilded and Anchor; after the simulation also Long Tail, Pair, Ditto and Umlaut; Magnet on 5 December 2026 (Robert, 3.22: the tile draw reaches 10 without it). Their entries stay in items.json with `"enabled": false`, and the engine still supports their effects, so any of them can come back by flipping the flag. A saved game holding one of them simply ignores it.
- Where to attach: in the shop (the Bag and Drawn rows, so any zone) and while spelling (hand and word tiles). Tap the item, then the tile; tiles that can take it light up; a Cancel / Attach dialog confirms. Selling returns items to the tray; forging carries them over.
- Item texts are built from the numbers in items.json (`Strings.itemText`), so changing a number there updates the text.
- **Item texts are full sentences** (Robert, December 2026: testers did not understand cards like "This tile ×2" or "+2", a sign without saying what it acts on). Each text says what the item does to what, with a verb: "multiplies this tile's points by 2", "adds 2 points to the tile on each side". No bare + or × (`test/strings_test.dart` checks). Conditions come first ("If this tile is the first letter of your word, …"; "When you play this tile, …"). "by" and its number, and "1 in 3", are joined by no-break spaces, so a number never starts a line alone. Robert approved these texts.

**Names** (Robert, 6 December 2026, 3.30): Serif is now **Brackets** (the name fits its picture `< >` and its effect on both sides), Twin is **Ampersand** (picture `&`; closer to the game's theme than "twin"), and Mirror is **Ligature** (two letters joined into one; picture `æ`. It was Ambidextrous for a day, with two hands as its picture; Robert preferred Ligature). Then, after a review of every name for wordplay on words or on metal (3.31): Lucky is **Horseshoe** (forged iron that brings luck; picture: a horseshoe with nail holes, open end up) and Short Hand is **Shorthand** (one word, the way of writing). Bridge was Rivet for an hour, with a drawn rivet through two plates; the picture looked odd at tile size, and Robert took Bridge and its picture back ("they are made of metal!"). The ids in items.json, the code, the tests and the older sections of this file keep the first names (`serif`, `twin`, `mirror`, `lucky`, `short_hand`), as "fuse" stayed for forge.

**Changed on 6 December 2026 (Robert, 3.30):** Elementary takes Arrow's place (Arrow is switched off; Robert liked it least, for its theme and its effect); Ligature adds the points of the tiles on both sides (it added the higher one's; that form is `mirror_best`, switched off); Lucky has a 1 in 2 chance (was 1 in 3). Ampersand stays at ×4: it was ×5 for an hour, then Robert took it back ("5 feels too high": the computer does not shop for a second copy of the Ampersand's letter on purpose, and a person would, so the item is worth more to a person than the simulation shows).
- Elementary (effect `perStarter`): adds 1 point to the word for each starting tile in it, and like Consonance 3 on a Silver tile and 6 on a Gold. Its picture is an apple (drawn in `item_glyphs.dart`; the icon font's apple is a company logo). It makes "Remove a starting tile" after a Gold a real choice for its holder.
- Ligature (effect `addNeighbours`): one score step with the sum of both neighbours' printed numbers; at the end of a word it has one neighbour. The computer still puts it on its cheapest tile.
- The computer's draft order (`draftOrder` in bots.json) follows the new strengths: Double Strike, Consonance, Bookmark, Shorthand, Capital, Horseshoe, Elementary, Full Stop, Bridge, Ampersand, Ligature, Brackets.

The 12 items in play (Robert, December 2026; 13 with Magnet until 5 December), with the text on each card:

| Id | Name | Text on the card | Level |
|---|---|---|---|
| double_strike | Double Strike | Multiplies this tile's points by 2. | tile multiplier |
| lucky | Horseshoe | Each time you play this tile, it has a 1 in 2 chance to multiply its points by 3. (rolled at showdown) | tile multiplier |
| serif | Brackets | Adds 1 point to the tile on each side of this tile. The bonus is 3 points on a Silver tile and 6 points on a Gold tile. (3.21: the card gives the number for the tile it is on) | flat on neighbours |
| elementary | Elementary | Adds 1 point to your word for each starting tile in it. The bonus is 3 points on a Silver tile and 6 points on a Gold tile. | flat on word |
| capital | Capital | If this tile is the first letter of your word, multiplies the word's score by 1.5. | word multiplier |
| full_stop | Full Stop | If this tile is the last letter of your word, multiplies the word's score by 1.5. | word multiplier |
| twin | Ampersand | If your word has this tile's letter at least twice, multiplies this tile's points by 4. | tile multiplier |
| bridge | Bridge | If the letters on both sides of this tile are vowels, multiplies this tile's points by 3. | tile multiplier |
| short_hand | Shorthand | If your word has 4 letters or fewer, multiplies the word's score by 1.5. | word multiplier |
| mirror | Ligature | Adds the points shown on the tiles on both sides of this tile to this tile. It adds only the numbers shown on those tiles, not the bonuses from their items. | flat on its tile |
| bookmark | Bookmark | When you play this tile, it goes back on top of your bag, so you draw it again next turn. | next turn |
| consonance | Consonance | Adds 1 point to your word for each consonant in it. The bonus is 3 points on a Silver tile and 6 points on a Gold tile. | flat on word |

Switched off on 6 December 2026: Arrow (multiplies the points of the next tile to the right by 2) and the second Mirror (`mirror_best`: adds the higher neighbour's number). Switched off (December 2026): the first Mirror (`mirror_copy`: this tile scores the same as the higher tile beside it), Long Tail (+1 per letter after the 3rd), Pair (if its letter is in the word twice: this tile +4), Ditto (the same: word ×1.5), Umlaut (+1 per vowel), Full Stop's coins (if last letter: +3 coins), Gilded (+1 coin when played), Spinner (1 free reroll next shop), Chameleon (may be played as any vowel), Anchor (stays in hand if unused), Blotter (next turn, swap 1 tile from your hand).

### 3.9 Tuning targets
- About 5–6 Silvers per player per game (Robert raised this from 3–5 in M2); about one Gold per game across both players.
- Median game length 12–14 rounds between even players.
- No letter or item with a win-rate lift far above the rest.
- Watch item: the starters are the eight easiest letters, so 7-letter words may come too readily early. Answered in December 2026 by the growing hand (3.3), which starts at 5.

### 3.10 Shop-odds results (M2, `dart run tool/shop_odds.dart`)
Bots shop only (they pass every word), 13 rounds, 1000 games per matchup. Policies: **saver** keeps max interest; **balanced** keeps one interest step and rerolls up to twice a turn; **roller** spends everything; **opportunist** is balanced until it owns a Silver + 1 more of a letter, then goes all in on it; **chaser** picks one letter from the start. Two more since December 2026 (3.20; not in the tables of this section): **focused** is balanced but collects at most 4 letters at once; **patient** collects 3 cheap letters (2 or 3 coins), each started from a pair in the shop, and rerolls and buys items only with coins above full interest. "Silvers" counts every Silver made, including ones later fused into a Gold.

Current tuning (2 Silvers → Gold, `ownedLetterWeight` 1.5, favour from next turn, Gold leaves the shop, interest cap 5; 2000 games per matchup, December 2026). The saver now keeps 25 coins for full interest, so its first Silver comes later.

| Matchup | Silvers / player | Golds / game | Games with a Gold | First Silver |
|---|---|---|---|---|
| saver | 5.7 | 1.33 | 79% | round 7 |
| balanced | 4.8 | 0.49 | 40% | round 4 |
| roller | 3.9 | 0.28 | 26% | round 4 |
| opportunist | 4.3 | 1.38 | 85% | round 4 |
| chaser | 2.6 | 1.92 | 97% | round 3 |
| mixed (random pairs) | 4.2 | 1.06 | 72% | round 4 |

Before that change (weight 2.0, interest cap 3, same rules otherwise): saver 6.1 Silvers / 1.23 Golds, balanced 5.1 / 0.69, roller 4.2 / 0.39, opportunist 4.6 / 1.78, chaser 3.1 / 2.43, mixed 4.6 / 1.28.

Owned-letter weight sweep (M2 rules, 2 Silvers → Gold throughout; Golds per game for balanced / mixed): 1.0 → 0.27 / 0.63; 1.5 → 0.54 / 1.01; **2.0 → 0.74 / 1.36**; 3.0 → 1.08 / 1.81; 4.0 → 1.49 / 2.22. Silvers rise about 0.4 per player per step.

History: with the original rules (3 Silvers → Gold, no favour) Silvers were 3.5–4.3 per player but Golds only about 2% of games (a Gold needed 9 copies; one look at a given letter costs about 10 coins of rerolls). Cheaper rerolls, a 6-letter shop, more pool copies and more concentrated rarity odds were all tried and moved Golds far less.

### 3.11 Whole-game simulation (M4, `dart run tool/simulate.dart`)
Bots shop (a random one of the five policies above each, plus collector since December 2026, see 5), attach every item to their most valuable tile with room, spell the best word they can see, use Blotter swaps on tiles their best word leaves out, and draft at random. Spelling skill = share of the word list known (fixed per bot) and a per-turn chance of spotting longer words: **casual** knows 50% and spots a word one letter over the minimum 70% of the time (49% two over, …); **perfect** finds the best word every time. Games are played with endless HP and the end worked out afterwards, so one run gives the exact HP sweep (bots never look at HP). 1000 games, casual v casual. The bullets after the first are for the tuning before December 2026 (HP 34, Gold ×9, weight 2.0, interest cap 3) unless they say HP 26 (the placeholder before M4).

- **Current rules** (growing hand 5–9, straight-line length bonus, a Gold removes a starter, computer vocabulary ranked by commonness, a sixth shop style "collector"; HP 35, Gold ×7; December 2026, 4000 games, details in 3.14): median 13 rounds (middle half 12–14; perfect spellers 13 too; median 12–14 needs HP 30–42). 4.2 Silvers per player, 0.91 Golds per game. Win rate by policy in a field of six: opportunist 64%, chaser 55%, balanced 54%, collector 44%, roller 42%, saver 42%. Skill gaps: strong beats casual 63%, casual beats weak 63%, perfect beats casual 71%. From the same rules without the starter removal (the first run; removal moves these little): items Chameleon 57%, Double Strike 56%, Capital 53%, then 52% down to Long Tail 45%. Letters within +3 / −6 points (Z −6, Q and J −5: epic letters bought late). Margin bonus +2 in 42% of decided rounds (was about 35%): scores spread more late in the game.
- **Tuning before the growing hand** (HP 35, Gold ×7, `ownedLetterWeight` 1.5, interest cap 5; December 2026): median 13 rounds (middle half 12–14; perfect spellers the same). 4.4 Silvers per player, 1.18 Golds per game. Win rate by policy in a mixed field: chaser 72%, opportunist 59%, balanced 48%, saver 37%, roller 35% (4000 games: 72 / 60 / 49 / 36 / 34). Skill gaps: strong beats casual 67%, casual beats weak 66%, perfect beats casual 82%. Items: Double Strike and Chameleon 59%, Magnet 55%, then 52% down to Full Stop 43%. Letters: all within +5 / −4 points (E +5, U −4).
- **Length:** HP 26 gave a median of 11 rounds (middle half 10–12). Median 12–14 needs HP 30–42. **HP 34 (chosen in M4) → 13 (middle half 12–14), 7% of games over by round 10, 1% past round 15, none past 16.** Perfect spellers give the same curve.
- **Margins:** 6% of rounds tie; of the rest, 25% give +1 and 36% give +2 margin damage. The alternative Robert passed over: only "+1 at 2×" (no 1.5× tier) with HP 28 → median 13.
- **Skill gaps:** strong beats casual 65%, casual beats weak 68%, perfect beats casual 78% (at HP 26: 67%, 70%, 81%).
- **Shop:** 4.7 Silvers per player and 1.4 Golds per game (3.7 and 1.0 at HP 26). Win rate by policy in a mixed field: chaser 77%, opportunist 59%, saver 45%, balanced 41%, roller 28%. With the December 2026 shop rules (3.4): 4.6 Silvers, 1.35 Golds; chaser 74%, opportunist 56%, saver 46%, balanced 38%, roller 35%; skill gaps 65%, 69%, 77% (1000 games; 3.13 has larger runs). Concentrating on one letter wins: the Gold scored ×9 (now ×7) and every bought tile goes into the draw pile, so spreading out dilutes the hand.
- **Letters:** every letter within ±4 points of its buyer's policy win rate (best S +4, E +3; worst Q −4, B −3). No outlier.
- **Items** (random drafts, so no pick bias; n ≈ 600 each, ±2 points): Double Strike 59%, Chameleon 56%, Capital 51%, Blotter 51%, Magnet 50%, Serif 50%, Gilded 49%, Lucky 49%, Long Tail 47%, Spinner 47%, Full Stop 47%, Anchor 45%. Bots use items simply (everything on the best tile, Anchor never planned for), so treat the bottom of the list as a hint.
- **Words:** casual spellers average 5.7 letters in rounds 1–3 and 13% of those words have 7+ letters; perfect spellers 6.4 letters and 50% (the eight starters anagram easily). Later rounds average about 5 letters as bought consonants join the hand.

### 3.12 Computer opponent (Robert, after M5)
One person can play against the computer at a chosen difficulty, 1 (easy) to 5 (expert, close to perfect play). **The levels were renumbered on 6 December 2026 (3.32); the table below is the new one, and the ratings under it up to 3.29 use the old numbers** (old 2, 3, 4, 5 are now 1, 2, 3, 5; old 1 is gone; 4 is new). It plays by the same rules as a person and sees only its own tiles; its word is revealed at the showdown. It is named "Bot " plus a random first name (never the person's; "AI " until December 2026, 4.2). Levels live in `assets/config/bots.json`: per level, the share of the word list it knows (`vocabulary`), how readily it spots longer words (`sight`, see 3.11), the shop styles it picks from (one per game, see 3.10) and how it drafts (`random`, or `best` by the `draftOrder` list, which follows the item win rates in 3.11).

| Level | Knows (most common first, see 5) | Sight | Shop styles | Draft |
|---|---|---|---|---|
| 1 Easy | 30% (everyday words) | 0.6 | saver, collector | random |
| 2 Medium (default) | 40% | 0.65 | balanced, opportunist | random |
| 3 Hard | 63% (all but word-game words) | 0.85 | opportunist, focused | random |
| 4 Very hard (new) | 63% | 0.85 | patient | random |
| 5 Expert | all | 1.0 (always the best word) | patient | best |

The level removed on 6 December 2026 was "Very easy": 20% (some everyday words), sight 0.5, roller or saver, random drafts.

Levels 3 to 5 changed in December 2026 (3.20): Robert had never lost to level 5, because every style the computer had bought too many different letters. Level 5 now shops his way (patient), level 4 half the time with the focused style, and level 3 swapped the collector for the opportunist to keep the steps even. The new level 5 beats the old one in 88% of games.

Win rate of each level against reference bots with a random shop style (`dart run tool/simulate.dart --levels`, 300 games per cell, current rules, December 2026). The reference bots now pick from all eight styles, so in a quarter of their games they shop well (focused or patient); that is why levels 1 to 3 score lower here than in the table before it (kept below).

| Level | v weak | v casual | v strong | v perfect speller | v next level |
|---|---|---|---|---|---|
| 1 | 23% | 19% | 14% | 9% | 37% |
| 2 | 34% | 22% | 15% | 13% | 26% |
| 3 | 55% | 41% | 32% | 26% | 27% |
| 4 | 80% | 70% | 61% | 55% | 17% |
| 5 | 95% | 91% | 88% | 84% | – |

Rated again after the item changes of 3.21 (Serif 1, the new Mirror, items at 7 coins, Consonance 2nd in the draft order; 300 games per cell, about ±5): level 1 27% / 19% / 14% / 8%, next 37%; level 2 37% / 24% / 15% / 12%, next 27%; level 3 59% / 42% / 33% / 22%, next 24%; level 4 77% / 76% / 62% / 58%, next 20%; level 5 97% / 90% / 87% / 85%. No level moved by more than the noise, so nothing was recalibrated.

Rated again after the letter table of 3.29 (1,000 games per cell, about ±1.5): level 1 27% / 21% / 13% / 8%, next 35%; level 2 37% / 30% / 20% / 16%, next 32%; level 3 58% / 43% / 32% / 27%, next 24%; level 4 77% / 72% / 61% / 52%, next 21%; level 5 93% / 90% / 85% / 81%. Nothing recalibrated.

Against a person who shops Robert's way (the patient style, drafting the best items), level 5 wins 66% if they spell strongly and 72% if casually (3.20).

Before that change (levels 3 to 5: collector/balanced, balanced/opportunist, opportunist; reference bots from the first six styles): level 1 29% / 19% / 10% / 7%, next 30%; level 2 43% / 34% / 20% / 15%, next 31%; level 3 53% / 50% / 35% / 22%, next 22%; level 4 80% / 66% / 59% / 49%, next 19%; level 5 93% / 91% / 82% / 72%.

(300 games per cell moves a cell by about 3 points; the older table is with the Gold's starter removal on, which moved no cell by more than 5. Recalibrated in December 2026 after the growing hand and the commonness ranking: with the old levels, level 1 won 36% against casual spellers and level 5 84%, because every bot now knows the most useful, everyday words first and the gaps between spellers narrowed (3.14). Before that: 25% / 40% / 50% / 65% / all, sights 0.55 / 0.65 / 0.75 / 0.8 / 1.0; level 5 chased one letter, which is no longer the strongest style.) A casual player should beat 1 and 2 most of the time and find 3 an even match; 5 wins most games even against a perfect speller, because it also shops the strongest way and drafts the best items. To make a level easier or harder, edit its numbers in bots.json and rerun `--levels`.

### 3.13 Softening the one-letter chaser (December 2026)
Robert asked how to soften the chaser (3.10: it picks one letter and spends everything on it) and whether saving can pay. Win rate of each shop style in a field of all five (3.11), casual spellers, 4000 games per line, HP 34; a different seed moves a line by 2–3 points. Every line is the rules of that time (weight 2.0, Gold ×9, interest cap 3) plus the change named. Median length stayed 13 rounds throughout.

| Change | Chaser | Golds / game | Silvers / player | Notes |
|---|---|---|---|---|
| Rules before December 2026 | 77% | 1.35 | 4.7 | opportunist 60%, saver 43% |
| **Current rules** (Gold leaves shop, favour next turn) | 75–78% | 1.32 | 4.7 | the Gold rule alone changes nothing for bots (they never chase a second Gold of a letter) |
| `ownedLetterWeight` 1.5 | 71% | 1.04 | 4.4 | |
| `ownedLetterWeight` 1.0 (no favour) | 64% | 0.68 | 3.9 | |
| Gold ×6 / ×7 (instead of ×9) | 71% / 73% | 1.35 | 4.7 | |
| **Weight 1.5 + Gold ×7** (adopted, see below) | 70% | 1.05 | 4.4 | 72% with perfect spellers (77% now) |
| Reroll 3 coins | 73% | 1.08 | 4.4 | with weight 1.5: 65%, Golds 0.79 |
| Reroll price +1 per reroll in a turn | 75% | 1.29 | 4.7 | no effect |
| Gold item slots 2 | 76% | 1.32 | 4.7 | no effect |
| Smaller pool (9 / 8 / 7 / 7 copies) | 71% | 1.12 | 4.6 | |
| 9 copies for a Gold (3 Silvers) | 58% | 0.20 | 4.5 | opportunist 56%; a Gold in about 1 game in 5 |
| 9 copies + weight 3.0 / 4.0 | 65% / 68% | 0.38 / 0.51 | 4.9 / 5.2 | |
| Drafts every 2 rounds | 79% | 1.34 | 4.7 | more items all go on the chaser's Gold |
| An item for a letter's first Silver | 73–75% | 1.39 | 4.7 | with the proposed tuning: 64–67% |
| Interest cap 4 / 5 | 75% / 76% | | | the plain saver drops to 41% / 36% (it holds more coins idle) |

Saving: a test style that keeps full interest until round 6, then goes all in on one letter ("banker"), wins 69% in a field of seven (chaser 71%); with interest cap 4, 73% (chaser 71%); with 1 per 4 coins and cap 5, 74% (chaser 67%). So saving already pays when the savings are spent at the right moment; the plain saver loses because it never spends them.

Why chasing wins: a Gold is one tile worth 9 Leads (7 now), and the chaser's bag stays small (8 starters and one or two big tiles), so the Gold is in hand nearly every turn and carries every item. The bots already put every bought tile into play at once, so forcing the bench into the bag at the end of the shop would change nothing for them.

**Applied (Robert, December 2026):** `ownedLetterWeight` 1.5, Gold ×7, interest cap 5, and starting HP 35 (a rounder number than 34). Together: chaser 72%, opportunist 60%, balanced 49%, saver 36%, roller 34% (4000 games), median still 13 rounds; full results in 3.11. Not adopted: 9 copies, drafts every 2 rounds, the first-Silver item (a new mechanic) and the rising reroll price. The test styles (banker) and those experiments live only in the simulator runs, not in the code. The growing hand (3.14) later did what these could not: chaser 49%.

### 3.14 Variety: the growing hand, and options for Golds (December 2026)
Robert found games bland: the eight starters make most words, nothing rewards buying different letters, and every round feels alike. Adopted: the growing hand (3.3), the straight-line length bonus (3.6), the computer's words ranked by commonness (5), and the reveal of a forged tile (5). Then the options for Golds were simulated, as he asked. Win rate of each shop style in a field of six (3.10 plus collector, 5), casual spellers, HP 35, random drafts, 4000 games per line; the current line with seed 2 in brackets (a seed moves a line by 1–3 points).

| Rules | Opportunist | Balanced | Chaser | Collector | Roller | Saver | Silvers / player | Golds / game |
|---|---|---|---|---|---|---|---|---|
| Old rules (hand 7, old length bonus) | 62% | 50% | 73% | 38% | 37% | 40% | 4.5 | 1.02 |
| **New rules, Gold ×7** (current) | 62% (63) | 57% (59) | 49% (48) | 47% (50) | 44% (41) | 41% (39) | 4.2 | 0.91 |
| Gold ×9 | 63% | 56% | 54% | 44% | 42% | 41% | 4.2 | 0.90 |
| Gold ×7 + remove a starter | 64% | 54% | 55% | 44% | 42% | 42% | 4.2 | 0.91 |
| Gold ×9 + remove a starter | 65% | 53% | 58% | 42% | 41% | 41% | 4.2 | 0.90 |

"Remove a starter" (`topStarRemovesStarter`): making a Gold lets the player remove one starter from the game in that shop phase (3.4). A bot always removes the starter whose letter it has most tiles of, consonants first. About 0.45 Golds per player per game, so it is rare.

How games change from the old rules to the new (rounds 1–3 / 4–6 / 7–9 / 10–12 / 13+):
- Average score: 11 / 16 / 22 / 26 / 29 → 7 / 12 / 20 / 31 / 39. Scores now grow all game instead of levelling off.
- Average word: 5.7 / 5.3 / 5.0 / 4.7 / 4.6 letters → 4.2 / 4.4 / 4.8 / 5.2 / 5.3; words of 7+ letters: 14% / 8% / 6% / 4% / 3% → 0% / 1% / 5% / 12% / 14%. Long words come late, as a reward, not from the starters in round 1.
- Hand: 7 throughout → 5.1 / 5.8 / 6.7 / 7.8 / 8.5.
- Starters' share of letters played: 82% / 58% / 45% / 39% / 35% → 78% / 56% / 44% / 39% / 35%, about the same.
- Median game 13 rounds in every line, so HP 35 stays.
- Skill gaps narrow: strong beats casual 62% (was 67%), casual beats weak 61% (66%), perfect beats casual 70% (82%).

Reading: no single style dominates any more. The best is the opportunist, which spreads early and goes all in on one letter once it has a Silver and one more copy, so the strongest play now uses both ideas. Gold ×9 and removing a starter each make Golds pay more by about the same amount (chaser +5 or +6 points); together +9.

**Adopted (Robert, December 2026): Gold ×7 + remove a starter** (3.4): the same strength as ×9, but it adds a choice at a rare, earned moment. With it on, a 1000-game run with skill gaps: median 13 rounds; strong beats casual 63%, casual beats weak 63%, perfect beats casual 71%.

### 3.15 Items for sale in the shop (December 2026)
Robert asked for items to buy in the shop. Built as one extra slot after the five letters: from round `shopItemFromRound` each shop also offers one random item (any enabled item, all equally likely) for `shopItemCost` coins, with its price sticker like a letter's. Tapping it opens a dialog that says what it does (Cancel / Buy); a bought item goes to the tray and leaves an empty slot. A reroll shows a different item; a locked shop keeps its item, or offers a new one if it was bought. `shopItemFromRound` 0 means no item for sale. **Adopted (Robert, December 2026): from round 3, 6 coins** (7 coins since the items that add points grew stronger, 3.21): the item arrives with the first draft and costs more than any letter. Before that round the shop uses no extra randomness, so early games are unchanged.

Computer players buy the item when that still leaves their coin reserve and some tile has a free slot for it (counting items waiting in the tray). They buy it before rerolling, because a reroll would change it. A bot chasing one letter buys it only with what is left after rerolling.

Simulation (4000 games per line, casual v casual, all six shop styles; Arrow and one of each item per tile in every line; win %):

| Item for sale | Bought per player | Saver | Balanced | Roller | Opportunist | Chaser | Collector | Silvers per player | Golds per game |
|---|---|---|---|---|---|---|---|---|---|
| none | 0 | 40 | 54 | 42 | 64 | 53 | 47 | 4.2 | 0.88 |
| from round 3, 5 coins | 1.1 | 46 | 55 | 40 | 62 | 52 | 45 | 4.0 | 0.71 |
| from round 3, 6 coins | 0.8 | 45 | 55 | 41 | 63 | 52 | 45 | 3.9 | 0.73 |
| from round 3, 8 coins | 0.5 | 39 | 57 | 40 | 65 | 52 | 46 | 4.0 | 0.76 |
| from round 1, 6 coins | 0.8 | 45 | 54 | 40 | 63 | 53 | 45 | 3.9 | 0.75 |
| from round 5, 6 coins | 0.8 | 42 | 57 | 40 | 61 | 53 | 47 | 4.0 | 0.74 |

- Median game 13 rounds in every line; scores by stage within 1 point of each other.
- Coins spent on items come out of Golds (0.88 → about 0.73 per game) and a little out of Silvers.
- The saver gains most (40 → 45): it is the style with coins to spare.
- Against the line before these item changes (3.14, ×7 + remove): one of each item per tile and Arrow moved the chaser from 55% to 53% (no more stacking repeats on its Gold) and the collector from 44% to 47%.
- Item win rates (drafted or bought): Chameleon and Double Strike still lead (54-58%); Arrow sits mid-table (47-51%); Anchor is last (43-45%).
- The computer buys few items: it only spends what is above its interest reserve. People will likely buy more, so these lines show the direction, not the size, of the effect.

### 3.16 More coins? (December 2026)
Robert asked whether to add coins now that items compete with Golds for them. Three options, each against the current rules (item for sale from round 3 at 6 coins). `interestPerStep` (coins per interest step, default 1) was added for the third. 4000 games per line, casual v casual, all six shop styles; win %. "Comebacks" is how often the player behind on HP after round 8 still wins; "Strong v casual" is the stronger speller's win rate.

| Option | Golds per game | Silvers per player | Items bought | Saver | Balanced | Roller | Opportunist | Chaser | Collector | Comebacks | Strong v casual |
|---|---|---|---|---|---|---|---|---|---|---|---|
| current | 0.73 | 3.9 | 0.8 | 45 | 55 | 41 | 63 | 52 | 45 | 29% | 63% |
| stipend +1 every round | 0.98 | 4.6 | 1.1 | 41 | 55 | 40 | 64 | 56 | 42 | 26% | 64% |
| loser gets 2 (was 1) | 0.84 | 4.3 | 1.0 | 46 | 55 | 40 | 63 | 52 | 44 | 30% | 64% |
| interest 2 per step | 0.99 | 4.6 | 1.8 | 69 | 54 | 30 | 62 | 42 | 44 | 31% | 63% |

- Median game 13 rounds in every line. More coins mean higher scores late (rounds 13+: 41 now, 45-47 with the stipend or interest options, 44 with the loser bonus).
- Stipend +1 puts Golds back on the target (about 1 a game), but the chaser rises again (52 → 56%) and comebacks fall a little.
- Two coins for losing is the mildest: Golds 0.84, style win rates almost unchanged, and it can only help the player who is behind.
- Interest 2 per step makes saving the one right answer (saver 69%, roller 30%). Not recommended.
- **Adopted (Robert, December 2026): 2 coins for losing.**

### 3.17 Should the shop odds change by round? (December 2026)
Robert asked whether rarer letters should get more common as the game goes on (3.4). In autobattlers the odds rise because rarer units are simply stronger and players choose when to level up. Here a rarer letter scores more but is harder to fit into a word, and nobody chooses the odds. The worry: buy a rare letter early and rarely see another.

Chance that one shop (5 letters) offers at least one more copy of a letter you own, by round (owned letters weigh 1.5; before copies run low):

| Letter you own | Rounds 1-2 | 3-4 | 5-6 | 7-8 | 9-10 | 11+ | Same odds all game (44/26/17/13) |
|---|---|---|---|---|---|---|---|
| T (common) | 43% | 36% | 28% | 23% | 17% | 13% | 28% |
| D (uncommon) | 23% | 27% | 30% | 30% | 30% | 27% | 23% |
| K (rare) | 0% | 13% | 21% | 27% | 33% | 37% | 21% |
| Z (epic) | 0% | 0% | 5% | 13% | 19% | 27% | 20% |

So an early K is hard to match at first, but its copies keep getting easier to find, and over the rest of the game the rising odds offer more copies than flat odds would.

Simulation (4000 games per line, casual v casual, current coins; "reaches Silver" counts letters first bought by round 6; Q is its win-rate lift in points; win % by shop style):

| Shop odds | Rare reaches Silver | Epic reaches Silver | Passes, rounds 4-6 | Score, rounds 4-6 | Golds per game | Q | Saver | Balanced | Roller | Opportunist | Chaser | Collector | Strong v casual |
|---|---|---|---|---|---|---|---|---|---|---|---|---|---|
| current (rising) | 49% | 23% | 3% | 12.0 | 0.73 | -7 | 45 | 55 | 41 | 63 | 52 | 45 | 63% |
| same all game, as the pool (44/26/17/13) | 37% | 28% | 6% | 10.3 | 0.70 | -10 | 51 | 53 | 37 | 62 | 48 | 49 | 64% |
| same all game, current average (42/32/19/7) | 42% | 13% | 5% | 10.6 | 0.78 | -13 | 51 | 54 | 37 | 63 | 52 | 44 | 62% |
| gentler rise (55/30/12/3, 42/32/19/7 from round 5, 32/32/24/12 from 9) | 44% | 18% | 4% | 11.2 | 0.76 | -8 | 45 | 54 | 39 | 63 | 55 | 44 | 61% |

- Median game 13 rounds in every line; comebacks 29-30%; the skill gaps barely move.
- Flat odds make the worry worse, not better: more players buy rare letters early, and fewer copies come later to complete them (rare reaching Silver 49% → 37-42%).
- They also put hard letters into small early hands: more passes in rounds 4-6 and lower mid-game scores, and an early Q becomes a trap (-10 to -13).
- Why rising odds suit this game: the hand grows from 5 to about 8.5 tiles over the game, and harder letters need bigger hands. The rise matches letter difficulty to hand size rather than gating power.
- The same four odds with 2 coins for losing gave the same picture (Golds 0.84-0.88 in every line).
- Ranking letters into tiers by how easy they are to use (Robert's alternative) would add a second ladder beside value; the letter win rates suggest value already prices difficulty fairly, except that the four epic letters (J Q X Z, -4 to -7) lag a little.
- **Kept (Robert, December 2026): the rising odds.** How to play now says "Rarer letters appear more often as the game goes on" (only while `Tuning.rarerLettersRise`, i.e. the last odds row has a bigger share of non-common letters than the first), so an early rare letter reads as an investment.

### 3.18 New items, round two (December 2026)
Robert switched off Chameleon, Spinner, Full Stop's coins, Blotter, Gilded and Anchor, moved Long Tail to count from the 3rd letter, and asked to test Twin, Bridge, Short Hand, Mirror, Bookmark, Umlaut (+1 per vowel), Consonance (+1 per consonant), Full Stop as word ×1.5 when last, and a bonus for a letter that is in the word twice in three forms (Twin: tile ×3, Pair: tile +4, Ditto: word ×1.5). Then cut back to about 13.

The simulator now prints, per item, the points it added per word it was played in (score with it minus without it, other items in place; Lucky counts its expected share) and how often it added any. Magnet and Bookmark add no points themselves; a Bookmark tile was played about 1.6 times as often as other item tiles. `--items <file>` runs a different item list.

All 17 candidates (two samples of 4000 games, casual v casual, averaged; win % of players who had the item):

| Item | Win % | Points per play | Adds something |
|---|---|---|---|
| Short Hand (≤4 letters: word ×2) | 56 | 22.8 | 94% |
| Double Strike | 53 | 14.2 | 100% |
| Bookmark | 51.5 | - | - |
| Bridge (×3) | 50 | 11.8 | 42% |
| Capital | 49 | 9.1 | 68% |
| Magnet | 49 | - | - |
| Serif | 48.5 | 4.7 | 100% |
| Lucky | 48.5 | 10.2 | 100% |
| Arrow | 48 | 6.6 | 92% |
| Consonance | 48 | 4.3 | 100% |
| Full Stop (word ×1.5) | 47.5 | 8.0 | 61% |
| Twin (tile ×3) | 47.5 | 5.0 | 26% |
| Umlaut | 46.5 | 2.6 | 99% |
| Long Tail (after the 3rd) | 46.5 | 2.7 | 89% |
| Mirror | 45 | 4.2 | 47% |
| Ditto (word ×1.5) | 45 | 3.4 | 25% |
| Pair (tile +4) | 43 | 1.4 | 21% |

The old 13 in the same conditions: Chameleon 56, Double Strike 55, Magnet 51, Lucky, Blotter, Capital and Serif 49, Arrow 48, Full Stop (coins) 47, Spinner, Gilded and Long Tail (after the 4th) 46, Anchor 43.

- Of the three pair forms, Twin (tile ×3) does best; a doubled letter turns up in only about a quarter of the words played.
- Short Hand at ×2 is the strongest item: the computer gladly plays short words to double them.
- A proposed 13 (the 17 less Pair, Ditto, Umlaut and Long Tail), as is and with Short Hand ×1.5 and Twin ×4 (4000 games; the tuned line averaged over two samples):

| Item set | Golds per game | Silvers per player | Score, rounds 13+ | 7+ letter words, rounds 13+ | Chaser | Collector | Comebacks | Item win % range |
|---|---|---|---|---|---|---|---|---|
| old 13 | 0.84 | 4.3 | 43.5 | 16% | 52 | 44 | 30% | 43-56 |
| 17 candidates | 0.79 | 4.2 | 44.7 | 10% | 52-55 | 41-44 | 28-29% | 43-56 |
| proposed 13 | 0.79 | 4.2 | 48.2 | 10% | 57 | 40 | 28% | 45-57 |
| proposed 13, Short Hand ×1.5, Twin ×4 | 0.80 | 4.2 | 46.1 | 10% | 56-57 | 40-43 | 29-30% | 45.5-53.5 |

- With the tweaks: Short Hand 50% (9.7 points per play), Twin 47.5% (7.4). Every item then sits between Mirror (45.5) and Double Strike (53.5), a tighter spread than the old set's.
- Median game 13 rounds in every line; the skill gaps did not move (strong v casual 63-64%).
- Long words are rarer late (7+ letters in 10% of words after round 12, was 16%): Chameleon helped long words, and Short Hand rewards short ones.
- Watch: the one-letter chaser rises to 56-57% with the proposed 13 (52% before); a Bookmark or Short Hand on its Gold likely helps it.

**Adopted (Robert, December 2026):** the proposed 13 with Short Hand ×1.5 and Twin ×4. Long Tail, Pair, Ditto and Umlaut are switched off. The computer's draft order follows the tuned win rates: Double Strike, Bookmark, Short Hand, Full Stop, Magnet, Capital, Serif, Arrow, Bridge, Twin, Consonance, Lucky, Mirror. Open watch items: the chaser (56-57%) and fewer 7+ letter words late.

### 3.19 Tutorial (December 2026)
Robert: How to play is a lot to read; a short, set-up game against the computer that points at each part of the screen and waits for the player to do it. "Play the tutorial" is on the How to play screen (at the top, always in view), not on the title.
- Four rounds against the computer (level 1), the person first. Rounds 1 to 3 are scripted: the person's shop (and its item for sale, and what a reroll brings), the letters they draw and the word they are asked for, the computer's whole turn, the draft's items and the computer's pick. In round 4 the computer plays for itself and the person spells what they like.
- Round 1: HP; the shop and its prices; coins; buy an L; the Bag row (all your tiles, the new L among them; you always draw what you bought this turn); draw; spell LEARN; Clear, Shuffle and Pass; the score preview (the tiles' sum × the length bonus, and the rounding); the showdown; tap a tile to see how it scored; the result and damage (LEARN 8 loses to PARTS 9); income.
- Round 2 (the computer goes first): last round's income; the Bag and Drawn rows (the Drawn row holds the tiles drawn last turn, 4 of 9 are left in the bag, the drawn tiles come back when the bag runs out); a second L (the ✓ mark; 3 copies forge a stronger tile); the highlighted third L forges a Silver and the reveal plays (the tutorial waits, hidden, until the player taps it away); the Silver (worth ×3, 2 item slots, on top of the bag); the tile draw grows to 6; Golds in words only, in three steps (2 Silvers of a letter, so 6 copies, worth ×7, 3 items; then the shared, limited supply of each letter; then removing a starter); interest (keep the 6 coins). TONSIL beats the computer's NOTE.
- Round 3: income with interest; reroll, which brings the K and Double Strike for sale; buy it and attach it to the Silver L; lock the shop (the K costs 4, the player has 2 after paying 7 for the item); RETAIL; tap the L to see Double Strike's ×2; the draft, where the computer picks first because it has less HP and takes Full Stop. A step then points at Serif, still on offer (`draftAdds`, December 2026, 3.21): "Most items multiply points. Serif adds points instead. It adds more on a stronger tile: 1 point on a plain tile, 3 points on a Silver tile and 7 points on a Gold tile. Its card shows the number." The text is kept no longer than the step before it, because its box stands in the same place and must keep off the line under the items (the computer's name is random, and a short one moves that line up).
- Round 4: the locked shop kept its letters, so the K is affordable; buy it (it is on top of the bag), attach the drafted item; Sell in words (full price this turn, half after); a word of the player's own from K, L, I, N, O, S; the result. Then Title screen, or Keep playing to finish the game against the same computer. If a game is already saved, Keep playing first asks whether to replace it; the tutorial hides while that question is open (`TutorialDirector.asking`), and comes back at its last step after Cancel. Until December 2026 the question opened under the tutorial's dimming, centred behind its text box, so Keep playing seemed to do nothing for anyone with a saved game (Robert found it; the walk-through test only covered no saved game, and now runs both ways).
- **Every scripted draw keeps the rules** (December 2026, with the Bag row): the row shows which tiles are left, so a script can no longer deal tiles from the discard. `GameEngine.stageDraw` moves the scripted letters that are in the bag to its top, and brings the others to the top right after the refill that the draw itself causes. The words were chosen to fit: round 1 draws L, E, A, R, N and leaves I, O, S, T; round 2 draws those four with the Silver L, then N after the refill; round 3 draws E, A, R, then L, I, T after the refill; round 4 draws K, O, S, N, then L, I. The computer's draws keep the rules too. `test/engine/tutorial_script_test.dart` checks each draw (bag first, then the refill).
- End tutorial leaves at any step. The tutorial's game is not saved unless the player keeps playing; if that would replace a saved game, it asks first.
- The text box (Robert, December 2026: the boxes covered what a step asked the player to read, such as what a draft item does). The text is a little smaller than body text (`tutorialText` 0.23, was body text 0.28) and the box narrower (`tutorialBubbleWidth` 5.0, was 5.6). End tutorial is no longer in every box: it is a small button fixed in the lower-left corner, shown at every step but the last, also while the computer plays. The box holds only Next (small) when the step waits for it, and no buttons when the step waits for an action. The box keeps off the lit-up parts, an open dialog and End tutorial. In the draft, the lit-up part includes the line saying what the chosen item does. The widget test checks at every step that the box covers neither End tutorial nor that line.
- After the player taps a showdown tile (rounds 1 and 3), a step (`tileScore`, `tileScore3`) lights up the line saying how the tile scored and waits for Next (Robert: the tutorial moved on at once, so the score was easy to miss). In round 3 its text walks through the Silver L: the letter's points, ×3 for Silver, ×2 for Double Strike.
- Item cards (press and hold, or hover) are drawn above the tutorial's dimming. Before, they were drawn under it, and showed only where they crossed a lit-up part (Robert saw part of a card over the In play row during the attach step).
- Content: `assets/config/tutorial.json` holds the script (seed, computer level, rounds) and the steps (id, the parts they point at, what ends them). Each step's text is `Strings.tutorialText(id, …)`, with numbers from the tuning and the game so far. `test/engine/tutorial_script_test.dart` plays the script in the engine and checks every number the texts rely on (scores, HP, coins, the Silver, the hand size, the locked K); a widget test plays the whole tutorial through the screens.
- Tester feedback (Robert, December 2026): the HP step says "Health Points (HP)"; a new `coins` step after the shop step lights up the coin count ("You have 6 coins to spend now. You receive more coins after every round. Coins you do not spend stay with you for later rounds."); the bench step of the time started "You bought the L, so it is now on your bench." (now the bag step: "You bought the L, so it is now in your bag."); the tile-draw step says "You now draw 6 tiles instead of 5."; the attach steps say that the small squares in a tile's corner are its item slots; the three Play word steps light up the score and its line (3.6) as well as the button, so the box does not cover them.

### 3.20 Few letters win: Robert's shop strategy and the computer (December 2026)
Robert had never lost to level 5 and found his own strategy too dominant: buy a letter only when the shop shows two of an easy one, or one he already owns; otherwise buy nothing and let interest grow; reroll only when falling behind or with 25 coins or more ("spending down all at once gets forged upgrades without them clogging your hand"). He ends games with 2 or 3 Golds.

Modelled as a shop style and played head to head (300 games per matchup, so about ±5 points; seats swapped every other game; "best" drafts by the draft order, others at random):

- **It is dominant.** A strong speller playing it beat the old level 5 (perfect speller, opportunist, best drafts) in 77% of games, scoring about 76 points a round from round 10 against 51. At equal (casual) spelling it beat the six older styles 77% (opportunist), 78% (chaser), 88% (balanced), 91% (collector, saver), 93% (roller).
- **What does the work is the number of different letters.** Each line is the style with one part changed, strong speller v old level 5: as modelled 77%; never buys items 74%; keeps 5 coins instead of 25, 75%; spends every coin 63%; no pair needed but at most 3 letters at once 78%; at most 2 letters 80%; no pair needed and no limit 33%; letters of any price 65%; 2-coin letters only 66%. The older styles buy 8 to 15 different letters a game, and most stay single 2-point tiles in the bag. Just limiting the balanced style to 4 letters at once makes it beat plain balanced in 85% of games.
- **Among careful styles, deep still leads, by less.** Against "deep" (3 cheap letters to Gold, saving 25) at equal spelling: wide (a Silver of many letters before any Gold, saving 25) 32%; wide keeping 5 coins 43%; deep with letters of any price 44%; deep keeping 5 coins 44%; deep with no limit on letters 42%.
- **Rule numbers tried for wide v deep** (wide saving 25 / wide keeping 5; now 32% / 43%): Gold ×6 38 / 45; Gold ×5 41 / 45; Gold 2 item slots 33 / 45; no starter removal 33 / 47; Silver ×4 38 / 47; no owned-letter favour 38 / 43; interest cap 3, 31 / 35; items at 10 coins 38 / 43; Gold ×5 with 2 slots 39 / 53; 9 copies for a Gold 62 / 66 (overshoots, and Golds become rare). Median game 13 rounds in every line. Nothing adopted: to be looked at again once the computer shops well.

**Adopted (Robert, December 2026): fix the computer first.** Two shop styles were added (`focused`, `patient`, 3.10) and levels 3 to 5 changed (3.12). The patient style is the model above with at most 3 letters. `ShopPolicy` gained `pairsOnly`, `newMaxRarity`, `maxLetters`, `rerollReserve` and `itemReserve` for them. The simulator's field is now eight styles: focused wins 75% and patient 79% in it (opportunist 53%, chaser 51%, balanced 44%, saver 36%, collector 34%, roller 29%; 2000 games, casual spellers); median game still 13 rounds, 4.2 Silvers per player, 1.08 Golds per game. The study's other styles (wide, the variants) lived in a temporary script and are not in the code. Not modelled: Robert's rerolling when he falls behind.

**After playing it (Robert):** level 5 is "MUCH harder", "an impressively tough challenge"; he beats level 4 handily. Two things he raised, with what the simulator says (nothing changed yet):
- Removing a starter after a Gold feels like it hurts (starters are so useful for spelling). Simulated, it helps: two patient bots, one removing a starter per Gold (the one whose letter it owns most tiles of, 3.4) and one keeping them all: the remover wins 58% (casual spellers, 1500 games), 56% (strong), 56% (perfect, 800 games). So the reward is real but does not feel like one.
- He never takes items that add a fixed number of points: they matter little late, when the damage is high. Points added per word an item was played in (2000 games, casual, eight styles): Double Strike 16.6, Bridge 15.7, Lucky 12.3, Short Hand 12.0, Capital 11.2, Twin 10.7, Full Stop 9.4, Arrow 9.2, then Serif 5.3, Mirror 4.7, Consonance 4.6 (the three that add a fixed amount or copy a printed number).

**More questions from Robert, simulated (nothing changed but the level texts):**
- Level texts (adopted): level 4 "Knows most words and shops well.", level 5 "Always finds the best word and shops like an expert. Very hard to beat." (the second sentence was dropped on 6 December 2026, when level 4 was named Very hard; section 5, "Name boxes")
- Weaker starters, to make removal feel better. Adding C and G (10 starters): the remover still wins 57%; passes in rounds 1–6 double (3% → 6%) and scores fall about 10% all game. Replacing T and N with C and G: the remover wins 54%; passes 4%, words of 7+ letters late fall from 13% to 8%. Median 13 rounds in both. So weaker starters do not make removal worth more; they make early hands harder. Robert: if removal really helps, leave it as it is.
- Points per coin (patient v patient, strong spellers, best drafts, 600 games). A player's 590 points a game are 88 from the starters alone, 198 from bought letters' values and 304 from items (items include what they multiply). Coins: 41 on letters, 23 on rerolls, 34 on items (5.6 bought; 3.6 drafted free). Points over the game per coin: letters 4.9 (3.1 counting the rerolls that found them), items 5.5 with every item counted at 6 coins. By item, per coin at 6: Double Strike 13.4, Bridge 13.3, Capital 10.6, Short Hand 10.0, Twin 9.9, Full Stop 8.9, Arrow 8.9, Lucky 8.0, Serif 3.8, Mirror 3.5, Consonance 2.9 (Magnet and Bookmark add no points directly). Items add nothing in rounds 1–3, 3 points a round in 4–6, then 16, 51 and 98; letters 2, 7, 16, 28, 41. Letters also grow the tile draw, which this does not count.
- A draft of 3 items (or 2) as a stronger comeback: no measurable effect. The player behind after round 8 won 35% with 4 items, 37% with 3, 36% with 2 (about ±3.5); the strong speller beat the casual one 60% / 62% / 65%. With fewer items on offer both picks get worse by about the same amount, and most items are bought, not drafted.

### 3.21 Items that add points grow with the tile (December 2026)
Robert never took the items that add a fixed number of points (3.20): they matter little late. He liked "option A": such an item adds its number times the star multiplier of the tile the item is on, as long as the cards can explain it.

**Built (Robert: "Yes, build it"):**
- Rule (`flatItemsScaleWithStar` in tuning.json, true; false gives the old rule): an item that adds points (`EffectKind.addsPoints`: Serif, Consonance, and Pair, Long Tail and Umlaut if switched on) adds its `amount` × the star's `valueMultiplier` of its own tile: ×1 on a first-star tile, ×3 on Silver, ×7 on Gold (`flatAmount` in `lib/engine/scoring.dart`). For Serif the tile that counts is the Serif's own, not the neighbour that gets the points. Mirror is unchanged (it copies a printed number, which already has the star in it).
- Saying it. The card gives the numbers, so nobody has to work them out:
  - not on a tile yet (tray, draft, the item for sale and its Buy question) or on a first-star tile: "Adds 2 points to the tile on each side of this tile. The bonus is 6 points on a Silver tile and 14 points on a Gold tile."
  - on a Silver or Gold tile: "Adds 6 points to the tile on each side of this tile. That is 2 points multiplied by 3, because this is a Silver tile."
  - `Strings.itemText(d, t:, star:)`; `ItemPeekCard.star` comes from the `TileView`, the tuning from `ItemBook.tuningOf`. Items that multiply say nothing about stars.
  - How to play has its own section, "Items on Silver and Gold tiles" (`Strings.strongerTileRule`, built from the items and the stars): "Serif and Consonance add a set number of points. They add more when they are on a stronger tile: 3 times as many points on a Silver tile and 7 times as many on a Gold tile. For example, the bonus from Serif is 1 point on a plain tile, 3 points on a Silver tile and 7 points on a Gold tile. Each item's card shows the number for the tile it is on. Items that multiply do not change with the tile." (At first it was one sentence at the end of "How item bonuses combine"; Robert asked for the rules to be updated.)
  - The showdown's tile explanation and the spelling score line show the real amounts ("Serif +14", "+ 14 Consonance") with no extra code: they read the score steps.
- The computer already puts these items on its most valuable tile.

**Item strengths, measured** with `dart run tool/item_value.dart` (new; two patient bots, strong spellers, best drafts, 600 games; "points" = what the item added over the whole game per player who held it, including what it multiplies; Magnet and Bookmark add none directly):

| Item | Old rule | New rule, Serif 2 | New rule, Serif 1 | Serif 1, items at 8 coins |
|---|---|---|---|---|
| Double Strike | 80 | 81 | 80 | 81 |
| Bridge | 80 | 75 | 78 | 79 |
| Consonance (1) | 17 | 77 | 77 | 90 |
| Capital | 63 | 71 | 70 | 66 |
| Short Hand | 60 | 69 | 67 | 58 |
| Twin | 59 | 61 | 58 | 61 |
| Full Stop | 54 | 61 | 58 | 54 |
| Arrow | 53 | 56 | 54 | 46 |
| Serif | 23 | **102** | 51 | 48 |
| Lucky | 48 | 50 | 50 | 51 |
| Mirror | 21 | 21 | 21 | 21 |

- With the new rule Serif at 2 becomes the best item by far (its holders win 60% in these games and 58% in the field of eight styles, where the others are 49–56%): it pays twice, once per neighbour, and each payment is then multiplied by the neighbour's own items. Serif at 1 (1 / 3 / 7 points a side) lands at 51, among Arrow, Lucky and Full Stop, and its holders win 52–53%. Consonance at 1 (1 / 3 / 7 points per consonant) lands at 77 with the leaders. So the items span 50–80 where they spanned 17–80, but for Mirror.
- Mirror stays at 21. Two forms tried in a temporary change to the scoring (not in the code): copying the highest tile anywhere in the word 34; adding the higher neighbour's printed number on top of its own tile's (instead of replacing it) 50.
- In the field of eight styles (casual, 1000 games, random drafts) points added per word an item was played in: Serif 5.2 → 20.7 (at 2) or 10.2 (at 1); Consonance 4.6 → 18.0; Double Strike 17. Holders' win rates with Serif 1: all 13 items between 49% and 56%. Median game 13 rounds in every run; the styles' win rates do not move (patient 81–83%, focused 73–76%).
- Deep against wide (3.20; patient against the wide styles, strong spellers, 600 games): wide wins 34% / 33% with the old rule, 33% / 32% with the new one, 31% / 30% with Serif 1 (±4). The new rule does not help wide; if anything it favours a Gold a little more.

**Price of the item for sale** (patient v patient as above, new rule, Serif 1). Points over the game per coin: letters 4.9 (3.1 counting rerolls). Items at 6 coins 6.4 (5.5 with the old rule); at 8 coins 4.7, level with letters. At 8 a patient player buys 4.4 items a game instead of 5.5 and spends about the same coins on them (35); in the field of eight styles 1.2 instead of 1.9. Game length, comebacks (29–30%) and the styles' win rates do not change.

**Adopted (Robert, December 2026): Serif 1, Mirror adds the higher neighbour's number, the item for sale at 7 coins** (he chose 7, between the two prices tested). Measured again with all three (same runs as above):

| Item | Points per holder | Holders win, field of eight |
|---|---|---|
| Double Strike | 83 | 55% |
| Bridge | 78 | 53% |
| Consonance | 77 | 56% |
| Twin | 71 | 51% |
| Capital | 63 | 53% |
| Short Hand | 62 | 49% |
| Full Stop | 57 | 50% |
| Lucky | 55 | 55% |
| Serif | 55 | 52% |
| Arrow | 52 | 50% |
| Mirror | 49 | 50% |

- So the scoring items span 49–83 points (17–80 before) and 49–56% (Magnet 54%, Bookmark 52%). Points per word played in, field of eight: Consonance 18.0, Double Strike 17.1, Bridge 15.5, Lucky 12.3, Short Hand 12.0, Capital 11.9, Twin 10.7, Serif 10.3, Mirror 10.0, Full Stop 9.5, Arrow 9.4.
- Per coin at 7: items 5.7, letters 4.9 (3.2 counting rerolls). A patient player buys 4.9 items a game (34 coins); in the field 1.5.
- Median game 13 rounds; comebacks 30%; 4.2 Silvers per player, 1.08 Golds per game; styles: patient 79%, focused 73%, chaser 55%, opportunist 54%.
- The tutorial: its item costs 7 too (the player then has 2 coins, still too few for the K), the computer takes Full Stop in the draft so that Serif stays on offer, and one new step explains it there (3.19). Recommended against a longer walk-through: round 4 is the player's own word, and the card gives the numbers.
- The computer: Consonance moved from 11th to 2nd in its draft order (`draftOrder` in bots.json); levels re-rated in 3.12.

### 3.22 Wide against deep: which rules move it (December 2026)
Robert wants more than one shop strategy to be viable; "deep" (few letters, each to Gold: his own way and the patient style) is too dominant (3.20). He listed levers: copies per letter, reroll cost, letter prices, letter points, the strength of Silver and Gold, income, an explicit bonus for different letters, and HP and damage.

**Method.** Deep = the patient style. Wide = the same care (pairs only, cheap letters) but a Silver of four different letters before any Gold, in two forms (saving 25 coins, or keeping 5). Three matchups per rule change, 300 games each, seats swapped: wide v deep with strong spellers, wide-keeping-5 v deep with strong spellers, wide v deep with casual spellers; both draft by the draft order. The figure is wide's share of all 900 games (about ±2; the three matchups agree within a few points). The script was temporary (`tool/_study.dart`, not in the code); the explicit bonuses were temporary changes to the scoring and the income.

**Now: wide wins 31%** (2100 games). Why:
- A deep player gets most of wide's reward anyway. Its three letters become Silvers on the way to Gold, so its last tile draw is 8.2 against wide's 8.6. Wide ends with 4.0 upgraded letters and 0.2 Golds, deep with 3.2 and 1.3.
- Copy for copy a Gold is worth more than a Silver (×7 for 6 copies against ×3 for 3), in one tile that takes one place in the hand, holds 3 items and removes a starter.
- The tile draw stops at 9, so a fifth different letter pays nothing.

**One change at a time** (wide's share; median 13 rounds unless given):

| Lever | Result |
|---|---|
| Copies of each common letter (12) | 14: 31 · 10: 32 · 9: 36 · 8: 38 · every letter 8: 39 |
| Reroll cost (2) | 1: 24 · 3: 37 · 4: 40 |
| Letter prices | commons 3 coins: 38 · every letter +1: 38 · every letter 2 coins: 33 |
| Letter points | commons 3: 32 · commons 1: 35 · rare 7 and epic 12: 32 (neither style buys them) |
| Silver and Gold | Gold ×6: 35 · Gold ×5: 39 · Silver ×4: 39 · Silver ×4 with Gold ×6: 42 · Silver ×4 with Gold ×5: 46 · Gold 2 item slots: 37 · no starter removal: 36 · Gold needs 3 Silvers: 63 (Golds all but vanish: 0.1 a game) |
| Income | +1 a round: 29 · +2: 24 · −1: 37 · interest cap 3: 33 · cap 8: 36 · no interest: 38 |
| Bonus for different letters | tile draw up to 10: 37 · word +10% per different Silver or Gold letter in it: 35 · +20%: 36 · +5 points per: 34 · +10 points per: 36 · +1 coin a round per such letter owned: 27 (after the first two: 32) |
| HP (35) | 25: 45 (median 10 rounds) · 30: 41 (12) · 42: 26 (14) · 50: 22 (16) |
| Damage | +1 every round: 42 (11) · flat 4: 37 (12) · low early, high late: 31 · no margin bonus: 25 (15) · margin bonus doubled: 42 (11) |
| Other | no owned-letter favour: 40 · long words pay more: 34, much more: 39 · shop shows 6 letters: 25 · tile draw starts at 6: 31 |

- **No single number gets wide past 42% without breaking something** (short games, or Golds that never happen).
- **Plenty helps deep, scarcity helps wide.** More income, cheaper rerolls, more letters on show, more HP and longer games all let the deep player finish its Golds. Dearer letters and rerolls, fewer copies, less income and shorter games help wide, but they also mean fewer Silvers and Golds for everyone.
- **A bonus for different letters hardly helps**, in points or in coins, because the deep player owns about three upgraded letters too; a coin bonus even pays for its Golds.
- Two changes help wide without making anything scarce: a stronger Silver, and a tile draw that keeps growing (up to 10).

**Combinations** (wide's share; median 13 rounds unless given):

| Change | Wide | Notes |
|---|---|---|
| Silver ×4, Gold ×6 | 42 | |
| Silver ×4, tile draw up to 10 | 44 | |
| **A: Silver ×4, Gold ×6, tile draw up to 10** | **48** (2100 games) | field of eight: median 13, Golds 1.05 a game (now 1.08), Silvers 4.2 (4.2); patient 75%, focused 77%, chaser 40% (now 79 / 73 / 55) |
| **C: Silver ×4, tile draw up to 10, owned-letter favour 1.25** (Gold stays ×7) | **49** (2100 games) | field: median 13, Golds 0.83 a game, Silvers 3.9; patient 78%, focused 71%, chaser 42%. Levels: 1 27/19/16/10, 2 39/23/21/15, 3 56/44/34/31, 4 77/66/61/54, 5 96/91/87/82 (no real change) |
| Silver ×4, draw 10, Gold 2 item slots | 50 | Gold keeps ×7 |
| Silver ×4, draw 10, no starter removal | 51 | Gold keeps ×7 |
| Silver ×4, draw 10, no owned-letter favour | 51 | Golds 0.63 a game in the field (A with it: 55) |
| Silver ×4, Gold ×6, draw 10, reroll 3 | 51 | |
| Silver ×4, Gold ×6, draw 10, Gold 2 slots | 54 | |
| Silver ×4, Gold ×6, HP 30 | 47 | median 12 |
| Silver ×4, Gold ×6, every letter 8 copies | 49 | |
| Silver ×4, Gold ×8, draw 10, no favour | 48 | |
| Tile draw 10, no favour (Silver ×3) | 46 | |
| Tile draw 10, no favour, HP 30 | 51 | median 12 |

- With Silver ×4, two Silvers show more points (8 × the letter) than the Gold they forge (6 or 7 ×). The Gold still takes one place in the hand instead of two, holds 3 items and removes a starter, and the deep bot still wins about half its games.
- Silver ×4 raises scores by about a tenth from round 7; the game stays at a median of 13 rounds. Items that add points give 4 on a Silver (3.21).
- Limits: both styles are bots; a person may find a better wide (or deep) line. Not tested: styles that buy rare letters.

Recommended at first: A (three numbers, forging stays as common as now); C if Gold should stay ×7. Robert then chose his own combination:

**Robert's combination** (5 December). Robert keeps Silver at ×3 (it is intuitive) and asked for: Gold ×6, tile draw up to 10, no Magnet (the draw now reaches 10 without it), 11 copies of each common letter (two players cannot both forge a Gold of it) and 8 of each 5-coin letter (no Gold of it once the other player has a Silver; the counts run 11-10-9-8). If that is not enough: 1 coin less base income each round. He does not need 50/50, only a smaller gap. 2100 games per line (about ±2):

| Change | Wide | Notes |
|---|---|---|
| Now | 31 | deep ends with no Gold in 15% of games |
| Gold ×6 | 34 | |
| Gold ×6, tile draw up to 10 | 40 | |
| … and no Magnet | 40 | Magnet itself: no effect (31 alone) |
| **… and copies 11 / 8 (the combination)** | **40** | copies alone 33; with Magnet kept 42. Field of eight: as now (median 13, Silvers 4.2, Golds 1.06 a game, late scores 66; patient 79%, focused 72%, chaser 50%). Levels: 1 25/16/10/5, 2 42/29/20/12, 3 58/43/30/29, 4 78/71/57/51, 5 95/94/88/82 |
| **Combination, income −1 every round** (3,3,3,4,4,4,5,5,5,6) | **48** | deep ends with no Gold in 27%. Field: median 13, Silvers 3.6, Golds 0.75 a game, late scores 56, items bought 1.1 (1.5); patient 80%, focused 75%, collector 41% (32), chaser 42%. Levels: 1 27/15/15/11, 2 38/32/20/17, 3 53/46/36/31, 4 77/71/61/52, 5 93/91/85/82. Items give 4.9 points per coin (5.7), letters 4.3 |
| Combination, income −1 in rounds 1–6 only | 43 | |
| Combination, income −1 from round 4 | 42 | |
| Combination, reroll 3 | 42 | |
| Combination, owned-letter favour 1.25 | 43 | |
| Income −1 alone | 38 | |

- The copy counts do not move this matchup: the bots do not watch each other's letters, so they do not race. Their effect is on how the game feels between people.
- The income cut is the strong half. It works as in the table above: scarcity helps wide, and everyone forges less.

**Adopted (Robert, 5 December 2026): the combination alone**; the income cut is held back for now. In the code: `stars` Gold ×6, `maxHandSize` 10, `poolCopies` 11 and 8, Magnet `"enabled": false` (and out of the computer's draft order). How to play's Tile draw section mentions extra tiles from an item only when an item in play adds them. Item cards, How to play and the tutorial take the new numbers from the tuning.


### 3.23 100 HP, and damage as a lever (December 2026)
Robert: starting at 35 HP feels random, 100 feels natural. Scale the damage so games last as long as before; and, while there, test two more levers for wide against deep (3.22): how fast damage grows over the game, and the thresholds and amounts of the bonus damage.

**Method.** 1600 field games (casual spellers, a random shop style each) and the 2100 wide-against-deep games of 3.22 were played once under the adopted rules with HP that never runs out, recording each round's loser and scores. Every damage rule below was then applied to those same games, so two rules differ only by the rule (not by luck). Only the draft's pick order, which follows HP, is not replayed. The adopted rule was then confirmed by full simulation. The scripts were temporary.

**Scaling to 100 HP** (bonus = extra damage at 1.5 times / 2 times the loser's score):

| Rule | Mean rounds | Median [middle half] | Over by round 10 | Wide |
|---|---|---|---|---|
| Before: 35 HP, 2 3 4 5 then +1 a round, bonus 1 / 2 | 12.73 | 13 [12–14] | 8% | 40 |
| The same × 100/35, rounded: 6 9 11 14 then +3, bonus 3 / 6 | 12.72 | 13 [12–14] | 8% | 40 |
| **Everything × 3: 6 9 12 15 then +3, bonus 3 / 6 (adopted)** | 12.50 | 13 [11–14] | 10% | 42 |
| 6 9 12 15 then +3, bonus 2 / 5 | 12.75 | 13 [12–14] | 7% | 40 |
| 6 8 11 14 then +3, bonus 3 / 6 | 12.87 | 13 [12–14] | 7% | 40 |
| 5 8 11 14 then +3, bonus 3 / 6 | 12.92 | 13 [12–14] | 6% | 39 |
| 4 + the round number (5, 6, 7 …), bonus 3 / 6 | 12.44 | 13 [11–14] | 11% | 42 |
| 5 + the round number, bonus 3 / 6 | 11.87 | 12 [11–13] | 19% | 45 |
| 5 10 10 15 then +5, bonus 5 at 2 times only | 12.94 | 13 [12–14] | 4% | 40 |

**How fast damage grows** (100 HP, bonus 3 / 6; the level of each shape set so the mean length stays 12.7):

| Shape (damage in rounds 1, 4, 7, 10, 13) | Wide | Over by round 10 | Past round 15 | Player behind after round 8 wins |
|---|---|---|---|---|
| Flat: 11 every round | 42 | 19% | 8% | 27% |
| High early, then flat: 14, then 10 | 40 | 19% | 11% | 27% |
| Gentle: 8 9 11 12 13 | 40 | 12% | 6% | 28% |
| Steps as now: 6 9 11 14 17 | 40 | 8% | 1% | 29% |
| Straight line, steeper: 4 7 10 14 17 | 41 | 7% | 2% | 29% |
| Straight line, much steeper: 2 6 10 14 19 | 40 | 6% | 1% | 29% |
| Doubles every 3 rounds: 2 5 9 19 38 | 40 | 1% | 0% | 32% |
| Low until round 6, then steep: 2 2 6 17 29 | 40 | 0% | 0% | 33% |

**Bonus damage** (100 HP, steps as now; the base level reset each time so the mean length stays 12.7):

| Bonus | Base it leaves (rounds 1, 4, 7, 10) | Wide | Over by round 10 | Past round 15 |
|---|---|---|---|---|
| None | 7 11 15 19 | 41 | 5% | 0% |
| +3 at 1.5 times, +6 at 2 times (as now) | 6 9 11 14 | 40 | 8% | 1% |
| +6 / +12 | 4 6 8 9 | 40 | 14% | 8% |
| +10 / +20 | 2 2 3 4 | 40 | 20% | 15% |
| +3 at 1.25 times, +6 at 1.5 times | 5 8 11 13 | 41 | 9% | 1% |
| +3 at 2 times, +6 at 3 times | 6 9 13 16 | 42 | 7% | 0% |
| +3 / +6 / +9 at 1.5, 2 and 3 times | 5 8 11 13 | 42 | 11% | 2% |
| +5 at 2 times only | 6 9 13 16 | 41 | 8% | 0% |
| +10 at 2 times only | 5 7 10 12 | 40 | 12% | 4% |
| A share of the round's damage: +25% / +50% | 6 9 11 14 | 39 | 7% | 1% |
| A share of the round's damage: +50% / +100% | 5 7 9 12 | 39 | 7% | 2% |

**Length alone** (100 HP, the steps as now × k, bonus scaled with them): × 2.4 (5 7 10 12): median 14 rounds, wide 34 · × 2.86: 13, 40 · × 3.3 (7 10 13 17): 12, 46 · × 3.8 (8 11 15 19): 11, 50 · × 4.5 (9 14 18 23): 9–10, 53.

- **Neither lever moves wide against deep.** With the game length held the same, every growth shape and every bonus gives wide 39–42%.
- **Only the length moves it**: about 5 points for wide for each round the median game is shorter (as in 3.22: Golds come late).
- What the two levers do change is the spread of game lengths. Steeper growth bunches games together (few end by round 10, few run past 15) and lets the player behind come back a little more often; flat damage or a big bonus spreads them out (more blowouts by round 10 and more long games).

**Adopted (Robert asked for 100 HP at the same length): 100 HP with every damage number × 3**: 6 HP in rounds 1–3, 9 in 4–6, 12 in 7–9, 15 in 10–12, then 3 more each round; bonus +3 at 1.5 times and +6 at 2 times, still only with a lead of 5 points. Every old number times three is easy to remember, and it is 100 HP against an exact 105, so games are about a fifth of a round shorter (and wide gains 2 points). If the length should be exactly as before: rounds 7–9 at 11 and rounds 10–12 at 14.
- Full simulation (1000 games, casual): median 13 rounds, middle half 11–14 (before 12–14), 10%–90% 11–14; strong spellers the same median. Bonus +3 in 14% of decided rounds, +6 in 45%. Silvers 4.1 per player, Golds 1.02 a game; patient 78%, focused 71%, opportunist 52%, chaser 51%. Median 12–14 rounds for any starting HP from 90 to 125.
- Computer levels (300 games per cell; v weak / casual / strong / perfect, then v next): 1 26/17/11/6, 37 · 2 40/30/21/12, 28 · 3 59/42/30/29, 25 · 4 77/70/56/50, 17 · 5 94/93/87/81. No recalibration.
- Wide against deep by full simulation (2100 games): 42% (43 / 40 / 42), median 13 rounds. Before the changes of 3.22 and this section: 31%.
- A game saved before the change keeps the rules it started with (the tuning is saved with the game).
- The simulator's HP sweep now runs 60–140 in steps of 5 (`--hp`), and its margin-bonus line reads the bonus amounts from the tuning.

**Big wins made rarer (Robert, the same day):** the bonus felt too commonplace, so +3 now needs 2 times the loser's score (was 1.5) and +6 needs 3 times (was 2); the minimum lead of 5 points stays. Full simulation (1000 games, casual):

| | +3 | +6 | Any bonus | Median [middle half], 10%–90% | Games reaching round 15 | Wide |
|---|---|---|---|---|---|---|
| At 1.5 and 2 times | 14% of decided rounds | 45% | 59% | 13 [11–14], 11–14 | 6% | 42 |
| **At 2 and 3 times (adopted)** | 20% | 23% | 43% | 13 [12–14], 11–15 | 17% | 39 |
| At 2 and 3 times, with rounds 7–9 at 13 HP and rounds 10–12 at 16 HP | 20% | 23% | 43% | 13 [12–14], 11–14 | 9% | about 42 (recorded games) |

- Fewer bonuses mean less damage, so games are about half a round longer and wide loses the 3 points it had gained from the shorter game. Raising rounds 7–9 to 13 and rounds 10–12 to 16 would give the old length back; not adopted (Robert asked only for the thresholds), offered to him.
- Silvers 4.4 per player, Golds 1.13 a game; patient 80%, focused 73%, chaser 50%. Levels: 1 28/17/9/6, 36 · 2 41/27/19/12, 30 · 3 58/43/29/28, 23 · 4 77/71/59/52, 15 · 5 96/95/90/82. No recalibration.
- The tutorial's round 2 (17 points against 4) is still a big win of the higher kind, so its texts hold; the walkthrough test now checks them.


**A third tier (Robert's idea; adopted 6 December 2026 as "+ 5× +9", named Big win, Huge win, Crushing win):** +9 HP when the winner scored at least 5 times as many points, on top of +3 at 2 times and +6 at 3 times, so every bonus stays a multiple of 3. The same 3700 games under each rule (a paired comparison, so small differences count):

| Bonus tiers | Wide | Field: mean length, median [middle half] | Share of decided rounds: +3, +6, top |
|---|---|---|---|
| 2× +3, 3× +6 (now) | 38.8% | 13.08, 13 [12–14] | 20%, 23% |
| **+ 5× +9 (Robert)** | 40.3% | 12.88, 13 [12–14] | 20%, 13%, 11% |
| + 4× +9 | 40.7% | 12.82, 13 [12–14] | 20%, 8%, 15% |
| + 6× +9 | 40.1% | 12.93, 13 [12–14] | 20%, 15%, 8% |
| + 5× +12 | 41.1% | 12.69, 13 [12–14] | 20%, 13%, 11% |
| + 5× +9, but a 0 score only counts as the first tier | 39.1% | 13.04, 13 [12–14] | 25%, 13%, 6% |
| 1.5× +3, 2× +6 (before) | 42.0% | 12.50, 13 [11–14] | 16%, 43% |

- The third tier gives wide back 1.5 of the 3 points the rarer big wins cost, by making games 0.2 rounds shorter; the median stays 13. Who earns the top tier is even (wide wins 52% of them against deep).
- It turns up in about 1 decided round in 10 (rounds 1–4: 8%, later: 12%). Nearly half of those are against a score of 0 (a pass, or no word found; casual computer spellers, people pass less): a 0 score meets every tier, as it does today, so a pass against 5 points or more would cost 9 extra HP. Without that, the tier does little (39.1%).
- The tutorial's big win (17 points against 4) stays in the middle tier, now called a huge win.
- Full simulation after building it (1000 games, casual): median 13 [12–14], 10%–90% 11–15, 15% of games reach round 15 (17% before); +3 in 20% of decided rounds, +6 in 13%, +9 in 10%; Silvers 4.3 per player, Golds 1.10 a game; patient 78%, focused 73%, chaser 49%. Levels (against weak / casual / strong / perfect spellers): 1 28/18/11/8 · 2 36/29/19/14 · 3 55/43/30/29 · 4 76/72/61/57 · 5 95/92/88/83 (before: 2 41/27/19/12 · 3 58/43/29/28 · 4 77/71/59/52 · 5 96/95/90/82). No recalibration.

### 3.24 Item ideas after Magnet (Robert, December 2026; nothing built)
Robert's ideas for the place Magnet left:
1. **An offensive item:** when played in your word it deals HP damage to the opponent whatever the showdown's result, doubled on a Silver and tripled on a Gold. A wide player who wants a shorter game could draft or buy it.
2. **Single-use items**, in a colour of their own (not the items' purple) to show they do not stay: remove a starting tile; make a plain copy of the (non-Gold) letter it is used on; raise a letter tile's base points; make the letter it is used on appear more often in the shop.

**The offensive item, simulated.** A placeholder item with no effect on the score was drafted, attached (to the most valuable tile, like most items) and played by the bots; each round's record says who played it and on which star, so any damage amount can be worked out afterwards on the same games (the scripts were temporary). Damage is dealt after the round's own damage; if both players reach 0, the one with more HP left wins. The bots do not choose words so as to play the item, so a person gets a little more from it.

Deep against deep, strong spellers, 1400 games (±2.6): one player puts the item first in the draft order, the other never wants it. 50% means it is worth as much as the best item it displaces (with no effect at all: 41%).

| Damage on a plain tile | Same on every tile | ×2 Silver, ×3 Gold (Robert) | ×3 Silver, ×6 Gold (as items that add points) |
|---|---|---|---|
| 1 | 44% | 47% | 50% (13 HP a game) |
| 2 | 46% | **53%** (15 HP a game; casual 50%) | 58% |
| 3 | 49% | 58% | 63% |
| 4 | 52% (14 HP a game) | 61% | 67% |
| 5 | 55% | 64% (median 11–12 rounds) | 71% |

- **A fair number: 2 HP on a plain tile, 4 on a Silver, 6 on a Gold** (Robert's scaling). It deals about 15 HP a game, is played in about 5 rounds, ends about 1 game in 8 with its own damage, and leaves the median at 13 rounds.
- **It does not favour wide by itself.** Wide against deep (2100 games; 39% with no such item): if only wide wants it, wide gets 45% at 2 / 4 / 6; if both want it, wide's share hardly moves (44% with no effect, 45% at 2 / 4 / 6). The deep player gets it more often (it is behind early, so it picks first: 64% of games against 53%) and plays it on a Gold a third of the time, where it counts triple; wide plays it on a Silver 90% of the time.
- So a version that should help wide must not grow with the star: the same on every tile (fair at 3–4 HP), or growing with the number of different Silver or Gold letters in the word (not simulated).
- Open if built: a rule for both players reaching 0 HP; a third kind of damage for the showdown to show; the computer should value playing the tile.

**The single-use items, not simulated.** They are a new kind of thing (used once, then gone), so they need their own rule, look and "use" step.
- Remove a starting tile: the simplest. The rule, the dialog and the computer's choice exist (the Gold's reward, 3.4), and its worth is known (3.14, 3.20). It gives a wide player the thinner bag that only a Gold gives now.
- A plain copy of a letter: worth a letter's price (2 to 5 coins) unless it completes a forge; best for whoever is finishing a Gold. It must say whether the copy comes out of the shared supply (3.4: with 11 and 8 copies the supply is meant to run short).
- More base points on a tile: an added number that stays, like an adding item that needs no slot; strongest on a Gold.
- A letter more often in the shop: the hardest to see working; close to what owning a letter already does (`ownedLetterWeight`).

**Robert's decision on the offensive item:** dropped. It adds too much (a rule for both players reaching 0 HP, and the computer could not use it well).

### 3.25 Two candidates for Magnet's place (Robert, December 2026; simulated, nothing built)
Robert's two ideas, both items that stay (no single-use rule needed):
1. **Starter upgrade:** goes only on a starting tile, which becomes a plain shop tile of its letter (2 points, counts toward forging, can hold items). The item stays on the tile and fills its one slot. A cross between removing a starter and copying a letter.
2. **Different letters:** adds points to its tile for each different letter the player has bought (starters do not count). Meant to help wide play.

**How it was simulated** (temporary code; copies in the scratchpad). Each candidate was added as a 13th item. Measures, as in 3.24:
- *Worth:* one player puts the item first in the draft order and buys it in the shop, the other never takes it. 50% means it is worth as much as the best item it displaces; an item with no effect gives 36% (deep v deep) and 41% (wide v wide). 700 games a cell (±1.9).
- *Wide against deep:* 2100 games (±1.1; 39% with no new item), with both wanting it, only wide, or only deep. With an item that does nothing: 43% / 29% / 52%.
- The computer's use: the upgrade goes on the starter whose letter the player owns most copies of (a wide player: a letter not yet Silver); with no such letter it waits two rounds. The different-letters item goes on the most valuable tile. Deep ("patient") owns 3.4 different letters by round 12, wide 4.7.

| Item | Worth, deep v deep | Worth, wide v wide | Wide v deep: both want it | only wide | only deep |
|---|---|---|---|---|---|
| No effect | 36% | 41% | 43% | 29% | 52% |
| Starter upgrade (item stays) | 50% | 51% | 38% | 39% | 37% |
| Starter upgrade (item used up) | 51% | 53% | 39% | 41% | 36% |
| Different letters, 1 point each, same on every tile | 43% | 51% | 43% | 37% | 45% |
| 2 points each, same on every tile | 47% | 59% | 43% | 45% | 38% |
| 3 points each, same on every tile | 53% | 67% | 44% | 53% | 33% |
| 5 points each, same on every tile | 61% | 78% | 45% | 62% | 26% |
| 1 point each, ×3 on Silver, ×6 on Gold | 57% | 66% | 42% | 52% | 31% |
| 2 points each, ×3 on Silver, ×6 on Gold | 69% | 78% | 41% | 64% | 21% |

**Starter upgrade.**
- **Its strength is right as it is:** worth as much as the best item (50%, 51%; casual spellers 47%). A holder gets 1.6 of them a game (the item can be drafted more than once) and 0.6 of the upgrades forge a tile at once. Game length does not change.
- **Keeping the item on the tile costs little:** 1–2 points of win share against an item that is used up (within the noise). So Robert's form (no single-use rule) is fine.
- **It does not help wide against deep:** 38% when both want it (39% without it). It is worth about 10 points to wide (39% against 29%) and about 15 to deep (37% against 52%): a free copy and one starter fewer suit the player who needs six copies of one letter.
- **Rules it needs if built:**
  - *Selling.* Today a sold tile's items go back to the Items row (3.4). Upgrade, sell for 1 coin, upgrade the next: every starter gone in one shop turn. The tile must not be sellable while it holds the item, or the item must be lost with the tile.
  - *Forging.* The forged tile keeps the item in one of its slots (it does nothing there). If the slots are full the item goes back to the Items row, like any item, and can upgrade another starter; rare in the simulation.
  - *Supply.* Simulated with the copy taken from the shared supply (and no upgrade when none is left), so 11 copies stay 11.
  - New in the code and on screen: an item that goes on starters only, a tile that changes kind, the tutorial and How to play texts, the computer's choice.

**Different letters.**
- **It should not grow with the star.** With the usual ×3 and ×6 even 1 point a letter is too strong (57%, 66%): on a Gold that is 6 points for each letter. The same on every tile (as Mirror is) gives usable numbers: **2 points a letter** is fair for deep (47%) and strong for wide (59%); 1 point is weak for deep (43%) and fair for wide (51%). It adds 8 points to the tile for deep and 10 for wide at 2 points a letter, played in 5 rounds a game.
- **It leans wide, but only a little.** In the worth columns the same item gives a wide player more than a deep one (59% against 47% at 2 points; an item with no effect gives 41% against 36%). Wide against deep with both wanting it: 43–45%, which is what an item with no effect gives (43%); if only wide takes it, 45% at 2 points and 53% at 3. The reason: the wide style owns only 1.3 letters more than the deep style (4.7 against 3.4), so the two get almost the same bonus.
- **Buying letters only for the count does not pay.** A player who buys one more cheap letter each turn (7.5 letters by round 12) does worse than one who does not: 39% against 47% (deep) and 47% against 59% (wide) at 2 points; buying every cheap letter in sight is worse still (25%, 33%). Each letter costs 2 coins and fills the bag, so the item's own tile is drawn less often. So there is no "one of everything" trick at these numbers, and also no new way to play: the item rewards what a player owns anyway.
- Simple to build: one new effect that adds to its tile, and the count of different bought letters given to the scoring. Its card should show the current count.

**Reading.** Neither item closes the gap between wide and deep (3.22: only shorter games, fewer Golds or lower income do). The starter upgrade is the more interesting one to play and is fair as designed, but leans deep and needs the selling rule. The different-letters item is the simple one, fair at 2 points a letter on every tile, and leans wide slightly.

### 3.26 Passes, wild starting tiles, random starting tiles and the 5-coin letters (Robert, 6 December 2026; simulated, nothing built)
Robert: having to pass feels terrible, though good shopping avoids much of it (a tile bought goes on top of the bag, so a player who sees an all-vowel or all-consonant draw coming can buy the other kind). Three ideas, and a question:
1. **Two wild starting tiles:** worth 0 points, played as any letter. Meant to cut passes, to help wide play use its larger tile draw sooner, and to help Q, which needs a U.
2. **Random starting tiles:** 8 of the 10 two-coin letters, always 4 vowels and 4 consonants (so a U sometimes).
3. **Are the 5-coin letters worth their price,** and should they be made stronger?

**How it was simulated** (temporary code; copies in the scratchpad folder `start`). A wild is a starting tile the computer may play as any letter (it scores 0, cannot hold an item, and the computer never removes it after a Gold). Per variant: 1000 games of the eight shop styles with casual spellers, 500 with strong and 300 with perfect spellers; wide against deep as in 3.22 (2100 games, about ±1.1); skill gaps (500 games each, about ±2.2). The median game is 13 rounds in every variant, and big wins stay at 43–44% of decided rounds.

**Passes today.** A player passes 0.32 times a game (casual; strong 0.29, perfect 0.28): 3.5% of turns in rounds 1–3, 1.4% in rounds 10–12. 27% of players pass at least once in a game.
- **Most passes are hands without a vowel:** 65% of them for casual spellers, 77% for strong, 84% for perfect. Hands of only vowels are 8–13%. These come from the shop: the eight starting tiles alone always give a word (5 tiles of 4 vowels and 4 consonants), and the computer buys consonants without looking at what it will draw. A player who plans the draw avoids most of them.
- Hands with both kinds that the speller found no word for: 24% of passes (casual), 10% (strong), 8% (perfect).

**Wild and random starting tiles.**

| Starting tiles | Passes per player per game (casual / strong) | Average score, rounds 10–12 | Words of 7+ letters, rounds 10–12 (casual / strong) | Wide v deep | Strong v casual | Perfect v casual |
|---|---|---|---|---|---|---|
| Today: A E I O R S T N | 0.32 / 0.29 | 46 | 11% / 23% | 40% | 60% | 67% |
| A E I R S T + 2 wilds | 0.12 / 0.12 | 62 | 34% / 45% | 40% | 59% | 60% |
| A E O R T N + 2 wilds | 0.12 / 0.11 | 59 | 30% / 41% | 40% | 54% | 64% |
| All 8 + 2 wilds (10 tiles) | 0.16 / 0.13 | 54 | 32% / 43% | 40% | 59% | 63% |
| A E I O R S T + 1 wild | 0.19 / 0.16 | 54 | 24% / 34% | 40% | 55% | 63% |
| Random 4 vowels + 4 consonants | 0.39 / 0.30 | 43 | 8% / 17% | 38% | 60% | 68% |
| Random 3 + 3, and 2 wilds | 0.15 / 0.14 | 59 | 29% / 40% | 40% | 57% | 62% |

- **Two wilds cut passes by about 60%** (0.32 to 0.12 a game). A hand with a wild in it never passed. What is left are no-vowel hands without a wild.
- **Words get much longer:** 7 letters or more in 34% of words in rounds 10–12 (11% today), so the length bonus comes far more often and scores rise by a quarter to a third from round 4 on (rounds 10–12: 46 to 62). Both players gain, so the game is as long as before. A wild is in two of every three words (78% in rounds 1–3); both wilds in one word in one of five.
- **Wide against deep does not move** (40%): both styles hold the same two wilds, and the deep style's few strong tiles gain as much from a longer word as the wide style's many.
- **The better speller gains no more than today:** strong against casual 54–59% (60% today), perfect against casual 60–64% (67%).
- **Q:** played in 4–5% of the rounds its owner holds it today (J 21%, X 24%, Z 18%). With two wilds 10% (casual) and 17% (strong). Still the least played letter.
- **Random starting tiles change little and help nothing:** slightly more passes (0.39) and lower scores (U and L make fewer words than the letters they replace), wide 38%. They are fair: a player lacking any one letter wins 47–53% (within the noise). Q is played in 8–9% of rounds owned.
- **What wilds need if built** (a new mechanic): a way to choose the letter each time a wild is played (in two of three words; a letter picker on the iPad, the typed letter on a keyboard); the word row and the showdown showing the chosen letter on a tile worth 0; a faster word search for the computer (with the present search, simulated games ran about 20 times slower once wilds were in the hands; the study's method checks every word against the hand instead, and scores only the 200 best-looking ones in full); How to play, the tutorial's script and its texts; the computer levels rated again (scores and word lengths change for every level). Which two starting letters go is open: the two sets tried behave alike.

**The 5-coin letters.** Points a letter adds to its owner's words over the game, per coin spent on it (casual / strong spellers, field of eight styles):

| Variant | 2-coin | 3-coin | 4-coin | 5-coin | Played, share of rounds owned |
|---|---|---|---|---|---|
| Today (8 points) | 3.4 | 2.5 | 2.1 / 2.4 | **1.0 / 1.1** | 17% (Q 4%) |
| 10 points | 3.3 | 2.5 | 2.1 | 1.5 | 20% |
| 12 points | 3.3 | 2.5 | 2.1 / 2.4 | 2.0 / 2.3 | 22% |
| Price 4 coins | 3.3 | 2.5 | 2.0 | 1.3 | 17% |
| In the shop from round 3, and more often | 3.3 | 2.5 | 2.2 | 1.3 | 18% |
| 12 points, and from round 3 | 3.3 | 2.4 | 2.1 / 2.3 | 2.4 / 2.6 | 23% |
| No Q (J, X, Z only) | 3.3 | 2.5 | 2.1 / 2.4 | 1.4 / 1.6 | 22% |
| No Q, 12 points | 3.3 | 2.5 | 2.1 / 2.4 | 2.7 / 3.1 | 29% |
| No Q, 12 points, from round 3 | 3.3 | 2.5 | 2.1 / 2.3 | 3.1 / 3.7 | 29% |
| Two wilds (8 points) | 3.9 | 3.1 | 2.5 | 1.4 | 20% (Q 10%) |
| Two wilds, 12 points | 3.9 | 3.0 | 2.5 / 2.8 | 2.9 / 3.5 | 27% (Q 15–22%) |

("From round 3, and more often": 2% of shop letters in rounds 3–4, 6% in 5–6, 12% in 7–8, 16% in 9–10, 20% from round 11; today 0, 3, 8, 12, 18.)

- **Today they are the worst buy by far:** about 1 point per coin, a third of what a 2-coin letter gives and half of a 4-coin letter. A player buys 0.9 of them a game, plays one in 17% of the rounds they own it (a 2-coin letter: 49%), and almost never forges one (0.07 Silvers per player). They arrive late, so there are few rounds left to play them.
- **Buying them hardly costs games, because so few are bought:** a careful style that buys any letter wins 47–48% against the same style without 5-coin letters. So they are a weak choice, not a trap that loses games.
- **Price and timing do little; points do the work.** At 12 points they give 2.0–2.3 points per coin, level with the 4-coin letters. Game length, Silvers, Golds and wide against deep do not change (so few are in play). A Gold of one would be 72 points, but needs 6 of the 8 copies.
- **Q is the weak one among them** (played in 4–5% of rounds owned, against 18–24%). Without Q, the other three at 12 points give 2.7–3.1 per coin; two wilds lift Q to 15–22% at 12 points.

**Reading.**
- Wilds do what Robert wants for passes and partly for Q, but not for wide play. They are a large change to how the game feels: most words would hold a wild, and long words become common. One wild is half the dose (passes 0.19, long words 24%).
- Random starting tiles are harmless variety with no gain.
- The 5-coin letters deserve more points: 12 is the single number that brings them level with the 4-coin letters.
- Nothing is adopted; Robert decides. New mechanics and tuning: ask before building.

**Robert's decisions (6 December 2026).**
- **No wilds.** Passes come from how the computer shops (it buys consonants without looking at its draw), not from the rules. Do not re-add wilds to fix passes.
- **Random starting tiles: on hold.** He likes them for freshness between games, not for balance. (Adopted later the same day in his own form: the four vowels fixed, the four consonants random; 3.29.)
- **Q leaves the game.** To be done together with a rebalance of every letter's points, price tier and shop odds, which is to be explored first. Letters of one price tier may have different points (the shop shows a letter's points).
- **First figures for that rebalance.** In the game's own word list (3 to 8 letters), U is in 22% of words: level with C (22%) and G (20%), below D (27%), and far below the other 2-coin letters (31–62%). The simulator's win rate by letter bought is too coarse to rank letters (within ±5 points, noise about ±3); a per-letter measure is needed first.

### 3.27 Letter by letter: the measure and today's figures (Robert, 6 December 2026)

**Robert's goal.** Not every letter equal, but closer together. Dearer letters are expensive and rare, so they must pay off: something worth chasing when one comes up.

**The measure.** `dart run tool/item_value.dart --letters` (kept in the project; options in 5). 3,000 games of the simulator's field (every shop style at random, random drafts), which buys every letter of a tier alike, so the letters can be compared.
- **Played:** of the turns a tile of the letter was in the hand, the share in which it was in the word.
- **Points:** what the tile added to the word, without items: the word's score minus the same word with a starting tile in its place. Per play, per draw (one tile in the hand for one turn: the payoff of a place in the hand) and per coin paid for the letter (this also depends on how many rounds are left when the letter can be bought).

**Today, by price tier (casual / strong spellers).**

| Tier | Points | First bought (round) | Copies per buyer | Made a Silver | Played when drawn | Points per play | Points per draw | Points per coin |
|---|---|---|---|---|---|---|---|---|
| 2-coin | 2 | 5.3 | 2.7 | 52% | 77% / 82% | 3.8 / 4.1 | 3.0 / 3.3 | 3.2 / 3.6 |
| 3-coin | 3 | 7.0 | 2.6 | 50% | 67% / 71% | 6.0 / 6.4 | 4.1 / 4.5 | 2.5 / 2.8 |
| 4-coin | 5 | 8.7 | 2.1 | 35% | 60% / 62% | 8.9 / 9.4 | 5.3 / 5.8 | 2.1 / 2.3 |
| 5-coin | 8 | 10.3 | 1.4 | 12% | 29% / 34% | 11.2 / 11.9 | 3.2 / 4.0 | 1.0 / 1.3 |

**Today, by letter (played when drawn · points per draw; casual, strong in brackets where it differs in rank).**

| Tier | Letters, best to worst by points per draw |
|---|---|
| 2-coin | E 88% · 3.3, S 86% · 3.1, T 79% · 3.1, A 81% · 3.0, R 76% · 3.0, O 78% · 3.0, N 73% · 2.9, I 73% · 2.9, L 74% · 2.8, **U 62% · 2.5** |
| 3-coin | **D 73% · 4.5**, P 69% · 4.1, M 66% · 4.1, C 65% · 4.1, G 66% · 4.0, H 66% · 4.0, B 65% · 3.9 |
| 4-coin | **Y 69% · 5.9**, F 61% · 5.4, K 60% · 5.3, W 61% · 5.2, **V 47% · 4.5** |
| 5-coin | X 41% · 4.5, J 37% · 4.1, Z 31% · 3.6 (strong 41% · 4.8), **Q 7% · 0.8** (strong 11% · 1.5) |

**Reading.**
- **The payoff of a place in the hand rises from 2 to 4 coins, then falls.** A 5-coin letter pays less per draw than a 3-coin letter: it is played in a third of its draws, and almost never forged (1.4 copies per buyer, 12% Silver). That is the opposite of worth chasing.
- **Per coin, every step up in price is a step down** (3.2, 2.5, 2.1, 1.0). Part of that is timing: a dearer letter is first bought later (round 5, 7, 9, 10 on average) and has fewer rounds left.
- **Within a tier the letters are close, with a few outliers:** U is the weakest 2-coin letter (played 62%; the others 73–88%), D the strongest 3-coin letter (73%, level with N and I), Y the strongest 4-coin letter and V the weakest (47%). Q is far below everything.
- **The computer does not pick letters by worth** (every letter of a tier is bought by the same share of players), so these figures are not bent by choice. For the same reason the win rate by letter says little.
**The round matters (Robert's question, 6 December 2026).** Later rounds have larger hands, longer words and more Silver and Gold tiles, and dear letters are only owned late. The report has two more tables for this: "By rounds" (each tier, stage by stage) and "Same rounds" (each letter from round 7, with every stage of the game counted in the same proportion for every letter, for plain tiles alone and for every tile). Points are counted without items in every table.

By rounds, casual spellers: played when drawn / points per draw of a plain tile (of every tile, forged ones too, in brackets).

| Tier | Rounds 1–3 | 4–6 | 7–9 | 10–12 | 13+ |
|---|---|---|---|---|---|
| 2-coin | 79% / 0.9 (1.7) | 75% / 0.9 (2.3) | 69% / 0.9 (3.1) | 63% / 0.8 (3.5) | 60% / 0.8 (3.7) |
| 3-coin | 89% / 1.9 (2.3) | 77% / 1.7 (3.0) | 60% / 1.5 (3.9) | 48% / 1.3 (4.6) | 39% / 1.1 (5.0) |
| 4-coin | 90% / 3.8 (3.8) | 79% / 3.5 (3.8) | 61% / 2.8 (4.4) | 46% / 2.3 (5.5) | 36% / 1.9 (6.4) |
| 5-coin | – | 49% / 3.6 (3.6) | 37% / 2.8 (3.1) | 25% / 2.0 (3.2) | 17% / 1.4 (3.4) |

Same rounds (from round 7), casual / strong spellers:

| Tier | Plain tile: played | Plain: points per play | Plain: points per draw | Every tile: points per draw |
|---|---|---|---|---|
| 2-coin | 64% / 71% | 1.3 / 1.4 | 0.85 / 1.01 | 3.4 / 3.8 |
| 3-coin | 50% / 55% | 2.6 / 2.8 | 1.31 / 1.54 | 4.5 / 5.0 |
| 4-coin | 49% / 52% | 4.9 / 5.3 | 2.40 / 2.71 | 5.3 / 5.9 |
| 5-coin | 28% / 33% | 8.1 / 8.7 | 2.19 / 2.81 | 3.2 / 4.0 |

- **A plain tile is played less and less as the game goes on** (a 4-coin one: 90% of draws in rounds 1–3, 36% from round 13). Silver and Gold tiles fill the word and the plain tile is left out. So "played when drawn" says as much about the rest of the hand as about the letter, and must be compared in the same rounds and for the same star.
- **In the same rounds, a plain 5-coin tile pays about as much per draw as a plain 4-coin tile** (2.2 against 2.4; strong spellers 2.8 against 2.7), and far more than a plain 2-coin tile (0.85). The whole-game figures made it look worse than it is.
- **What holds the 5-coin letters back is forging.** With forged tiles counted, the 2- to 4-coin letters rise to 3.4, 4.5 and 5.3 per draw and the 5-coin letters stay at 3.2: they are almost never forged (12% of buyers make a Silver). And the plain tile is played in only 28% of its draws (J, X and Z are hard to place; Q 7%).
- **A plain 2-coin tile adds about 1 point to a word** (a starting tile is worth 1, the bought one 2). The cheap letters are strong only because they are easy to forge.
- **Within a tier the outliers stay the same** in the same rounds (plain tiles, played): U 47% (the other 2-coin letters 56–80%), D 59% (the other 3-coin letters 46–51%), Y 59% and V 36% (the other 4-coin letters 50–51%), Q 7%.
- **For the tables:** compare letters by the same-rounds figures; the 5-coin letters need points (for the plain tile) and a way to more copies (shop odds, arriving earlier or copies in the supply), not points alone.
- **Not controlled:** the computer picks its word with items in mind, so a tile that holds an item is played more often; games that reach round 13 are the long ones.

- **Next (agreed method, nothing changed yet):** Robert chooses the payoff a dearer letter should give; the tool works out points per letter from how often each is played, and repeats until they settle; then whole tables are compared, all without Q: (a) today's tiers with points per letter, (b) letters moved between tiers by how much they are played, (c) both, each with today's shop odds and with the 5-coin letters earlier. Each table is judged by a picky computer player (buys only the best few letters) against one that buys any letter, and by the usual checks (game length, big wins, wide against deep, skill gap, Silvers and Golds).

### 3.28 Letter tables compared (Robert, 6 December 2026; simulated, nothing adopted)

**Method** (the script was temporary; the measure is 3.27's). All tables are without Q.
- **Target** (Robert agreed): points per draw in the same rounds, every tile, of 3.4, 4.5, 6 and 7.5 for the four tiers, kept as multiples of the 2-coin tier (×1.32, ×1.76, ×2.21); letters within about 10% of their tier.
- **Working out the points:** play 3,000 games (casual and strong spellers), set each letter's points to 1 + (points − 1) × target ÷ measured, in whole points, and play again until nothing changes. Done per letter and per tier, for today's tiers and for U and D swapped, with today's shop odds and with the 5-coin letters earlier (2% of shop letters in rounds 3–4, 6% in 5–6, 12% in 7–8, 16% in 9–10, 20% from round 11; today 0, 3, 8, 12, 18).
- **Judging a table:** 3,000 field games for the letter figures and the usual checks; wide against deep (1,500 games); strong against casual (600); and buyers, 1,000 games a pair, the same games for every table: a careful buyer (at most 4 letters at once, keeps 5 coins) who may collect any letter, against the same buyer limited to some letters.

**What the points came out as.**
- **2- and 3-coin letters keep their points.** One point more or less is too large a step there (a 2-coin tile adds 1 point above a starting tile; 3 points would double that). U is 10–11% below its tier, L 9% below, B 8% below, D 8% above, E 10% above: points cannot fix these, only a tier can.
- **V needs 6 points** (5 today). The other 4-coin letters sit between 5 (88% of the target) and 6 (110%); Y is 10–15% above its tier at either.
- **J, X and Z need 10 to 11 points** (8 today): 11 with today's shop odds (X fits 10), 10 if they arrive earlier.
- **U and D swapped fit their new tiers:** U is 103% of the 3-coin tier, D 94% of the 2-coin tier.

**The tables** (per draw: same rounds, every tile, as a multiple of the 2-coin tier; the buyers' columns give the win rate of the buyer who leaves letters out).

| Table | 4-coin points | 5-coin points | Shop odds | Per draw: 3-coin / 4-coin / 5-coin | Per coin, best ÷ worst letter | Only 2- and 3-coin letters v any | No 5-coin letters v any | Only 2-coin letters v any | Strong v casual |
|---|---|---|---|---|---|---|---|---|---|
| Target | | | | ×1.32 / ×1.76 / ×2.21 | | 50% or less | 50% or less | | |
| Today (with Q) | 5 | 8 | today | ×1.31 / ×1.56 / ×0.93 | 11.4 | 55% | 54% | 45% | 61% |
| Q out only | 5 | 8 | today | ×1.31 / ×1.56 / ×1.31 | 2.8 | 55% | 54% | 45% | 60% |
| A: 5-coin 11 | 5 | 11 | today | ×1.31 / ×1.55 / ×2.20 | 2.0 | 54% | 53% | 45% | 62% |
| B: A with V 6, X 10 | 5 (V 6) | 11 (X 10) | today | ×1.30 / ×1.62 / ×2.09 | 1.7 | 53% | 53% | 45% | 63% |
| C: B with U and D swapped | 5 (V 6) | 11 (X 10) | today | ×1.29 / ×1.57 / ×2.06 | 1.8 | 56% | 53% | 50% | 60% |
| D: earlier, 10 | 5 (V 6) | 10 | earlier | ×1.28 / ×1.60 / ×2.35 | 1.8 | 53% | 50% | 44% | 59% |
| E: 4-coin 6, 5-coin 11 | 6 (V 7) | 11 | today | ×1.31 / ×2.07 / ×2.20 | 1.7 | 52% | 51% | 42% | 64% |
| F: 4-coin 6, 5-coin 10, earlier | 6 (V 7) | 10 | earlier | ×1.28 / ×2.06 / ×2.30 | 1.6 | 51% | 49% | 44% | 60% |
| G: E with U and D swapped | 6 (V 7) | 11 | today | ×1.28 / ×2.03 / ×2.17 | 1.7 | 54% | 53% | 48% | 61% |
| 4-coin 6, 5-coin 12 | 6 (V 7) | 12 | today | ×1.30 / ×2.08 / ×2.50 | 1.5 | 52% | 51% | 42% | 64% |
| 4-coin 7, 5-coin 14 | 7 (V 8) | 14 | today | ×1.29 / ×2.50 / ×3.07 | 1.6 | 50% | 49% | 40% | 63% |
| U alone to 3 coins (B's points) | 5 (V 6) | 11 (X 10) | today | ×1.08 / ×1.49 / ×1.92 | 1.7 | 49% | 49% | 56% | 60% |

Also measured, the same in every table: median game 13 rounds (middle half 12–14), big wins 43% of decided rounds, wide against deep 39–41%, passes 0.31–0.35 per player (casual), Silvers 4.2–4.4 per player, Golds 1.04–1.14 a game. Earlier 5-coin letters: 25% of their buyers make a Silver (17% with today's odds, 11% today with Q), and everyone makes slightly fewer Silvers (4.2–4.3 against 4.4). Average scores in rounds 10–12 rise by 1–5% (most with 4-coin letters at 6).

**Reading.**
- **Nothing here moves the game's length, the big wins or wide against deep.** Letter points are a safe lever.
- **Taking Q out does most of the evening-out by itself** (best ÷ worst per coin from 11.4 to 2.8). Each of J, X and Z then turns up a third more often.
- **5-coin letters: 10 to 12 points.** 11 with today's odds or 10 with earlier odds hit the target. At 14 (with 4-coin letters at 7) a best set of dear letters appears: a buyer limited to the best 8 letters per coin (A E K S V W X Y) wins 62% against one who buys any letter. That is the upper bound.
- **At the target, skipping the dear letters is still a slightly winning habit** (53%): a dear letter costs more per copy, so it is forged less. It becomes even when the 4-coin letters are worth 6 (52%, 51%) or the 5-coin letters arrive earlier (50%), and with both (table F: 51%, 49%). That is the point where dear letters are worth buying for a careful player, which is Robert's goal.
- **U and D swapped:** each fits its new tier, but the 2-coin tier as a whole gets stronger (D is a better letter than U): "only 2-coin letters" rises from 42–45% to 48–50%, and "only 2- and 3-coin letters" by 2–3 points. So the swap makes the letters inside each tier more alike and the cheap pool a little more attractive. Passes do not change.
- **U alone down to 3 coins is out:** nine 2-coin letters each turn up more often and forge more easily; buying only 2-coin letters then wins 56%.
- **Different points inside a tier are needed for V only** (and X could be 1 below J and Z). Everything else is within about 10% of its tier or cannot be fixed with whole points.
- **Skill:** strong against casual stays at 58–64% (today 60–61%; 600 games, so ±2). It is highest where dear letters are worth most with today's odds (63–64%) and lowest with earlier odds (58–60%).
- **A buyer who starts every dear letter it sees, whatever else it is collecting, loses in every table** (33–42% for 5-coin letters, 17–32% for 4- and 5-coin letters). Collecting few letters still matters more than which letters; the tables do not change that (3.20).
- **Limits:** the computer finds words by search; people find J, X and Z harder than it does, so their worth to a person is likely below these figures. The buyers' columns are from 1,000 games a pair (about ±1.5 points), but on the same games for every table, so differences between tables are firmer than that.

**Recommendation to Robert (not adopted):** table F: Q out; F, W, Y and K 6 points and V 7; J, X and Z 10 points; 5-coin letters in the shop from round 3 and more often; U and D stay where they are. Table B is the smaller step (only V 6, J and Z 11, X 10). If adopted: per-letter points need a place in the tuning (V), the How to play letters table shows points per letter, and the computer levels are rated again. **Robert chose his own table instead: 3.29.**

### 3.29 The letter table Robert chose (6 December 2026)
Robert's decisions after 3.28. It is table F with three differences: U and D swap, V stays at its tier's points, and his own shop odds. Random starting tiles come with it.
- **Q stays out of the game.** 25 letters; the 5-coin letters are J, X and Z.
- **U and D swap tiers.** 2 coins: E A I O D N R T L S. 3 coins: U G B C M P H.
- **4-coin letters are worth 6 points (was 5), all five.** No per-letter points for V alone.
- **5-coin letters are worth 10 points (was 8).**
- **Shop odds, his table** (2 / 3 / 4 / 5 coins, percent): rounds 1–2 73/25/2/0 · 3–4 55/31/12/2 · 5–6 41/33/18/8 · 7–8 31/33/23/13 · 9–10 24/32/27/17 · 11+ 20/30/30/20. A 4-coin letter can turn up in round 1; a 5-coin letter from round 3.
- **Starting tiles: A, E, I and O every game, and 4 consonants picked at random from the other 2-coin letters (D, L, N, R, S, T).** 6 choose 4 = 15 different starts. Both players start with the same eight tiles (how "15 different base game versions" was read; a start of one's own for each player would be a different rule).
- **The round table in How to play has one row for each round** (rounds that shared numbers had shared a row; Robert: harder to follow).

**How it is built.** `starters` in the tuning is now the fixed tiles and `randomStarters` how many more are picked; the pool is the cheapest tier's letters that are not fixed starters (`Tuning.randomStarterPool`, so it follows the letter table), and `GameEngine.startersFor` picks from the game's seed, once for both players. `Tuning.starterCount` is the number a player starts with. A scripted game names its own starting tiles (`GameEngine.newGame(starters:)`; `"starters"` in `tutorial.json` is A E I O R S T N, so the tutorial's draws LEARN, TONSIL and RETAIL still hold). After a Gold the computer still removes a consonant starter first. How to play has a "Starting tiles" section in Basics and the same facts under the letters table (`Strings.startingLetters`). In the title, R and D became the same colour side by side, so the D is a white starting tile like the O's (`Strings.titleStarterLetters`).

**Simulated** with the measures of 3.27 and 3.28 (the field of all eight shop styles, 1,500 games a skill; buyers 500 games a skill; the study code was temporary, copies in the scratchpad folder `adopt`).

| | Before (with Q) | Robert's table |
|---|---|---|
| Median game | 13 rounds (12–14) | 13 rounds (12–14) |
| Big wins, of decided rounds | 43% | 44% |
| Silvers per player / Golds a game | 4.3–4.4 / 1.10 | 4.1–4.2 / 0.99 |
| Passes per player (casual / strong) | 0.32 / 0.29 | 0.39 / 0.33 |
| Per draw, same rounds: 3- / 4- / 5-coin as multiples of 2-coin (target ×1.32 / ×1.76 / ×2.21) | ×1.31 / ×1.56 / ×0.93 | ×1.30 / ×2.08 / ×2.41 |
| Points per coin, whole game, casual: 2- / 3- / 4- / 5-coin | 3.2 / 2.5 / 2.1 / 1.0 | 3.0 / 2.3 / 2.7 / 2.3 |
| Best ÷ worst letter per coin | 11.4 | 1.5 |
| Buyers of a 5-coin letter who make a Silver of it | 12% | 26% |
| Only 2-coin letters v any letter | 45% | 47% |
| Only 2- and 3-coin letters v any letter | 55% | 50% |
| No 5-coin letters v any letter | 54% | 53% |
| Wide v deep | 39–41% | 38% |
| Strong v casual | 60–61% | 61% |

- **The goal is met for the 4-coin letters and nearly for the 5-coin ones.** Skipping the 4- and 5-coin letters was a winning habit (55%) and is now even (50%). Skipping only the 5-coin letters is still slightly ahead (53%, noise about ±2): a 5-coin letter is forged less (26% of its buyers make a Silver, against 35% for 4-coin and 50% for 2-coin letters).
- **Letters inside a tier** (per draw in the same rounds, as a share of the tier): 2-coin 92–108% (D 92%, N 94%, E 108%); 3-coin 95–104% (U 103%); 4-coin F, W and K 100%, Y 114%, **V 84%** (accepted); 5-coin X 108%, J 98%, Z 94%.
- **U and D:** each fits its new tier. As 3.28 found for the swap, buying only 2-coin letters gains a little (45% → 47%), still below even.
- **Passes rise a little** (0.32 → 0.39 a player for casual spellers). With the same table and the old fixed starting tiles they are 0.37 / 0.31, so most of the rise comes from the letters and odds (dear consonants are bought earlier and more often), little from the random starting tiles.
- **Random starting tiles by themselves change nothing measurable:** against the same table with A E I O R S T N fixed, the game length, big wins, Silvers and Golds are the same, average scores in rounds 10–12 are 45.3 against 46.5, and wide v deep is 38% against 40% (noise ±2.5). They are for variety.
- **Slightly fewer Silvers and Golds** (4.1–4.2 and 0.99, were 4.3–4.4 and 1.10): more of the shop is dear letters, which cost more per copy.
- **An eager buyer of dear letters still loses** (always starts a 5-coin letter v never buys one: 38%; always starts a 4- or 5-coin letter v only 2- and 3-coin: 27%). Few letters still beats many (3.20).
- **Shop styles and items:** patient 80% and focused 72% in the field (78% and 73% before); every item's holders win 52–59% (47–58% before). Nothing to act on.
- **Limit, as in 3.28:** the computer finds words by search; people find J, X and Z harder, so to a person they are worth less than these figures.

**Computer levels rated again** (`--levels`, 1,000 games per cell, about ±1.5; against weak / casual / strong / perfect spellers, then the next level): level 1 27% / 21% / 13% / 8%, next 35%; level 2 37% / 30% / 20% / 16%, next 32%; level 3 58% / 43% / 32% / 27%, next 24%; level 4 77% / 72% / 61% / 52%, next 21%; level 5 93% / 90% / 85% / 81%. The steps are as before (3.12; level 2 a little stronger against casual spellers, levels 4 and 5 a little weaker against perfect ones), so nothing was recalibrated.

### 3.30 Item names, two candidates for Arrow's place, and item strengths again (Robert, 6 December 2026)
**Built:** 8 coins from round 13 (3.5) and the three names (3.8). Pictures: `TextGlyph` (a character in the game's font, for `&`) and `MirroredPairGlyph` (an icon and its mirror image, for the two hands) in `lib/ui/theme/item_glyphs.dart`. "A Serif beside a Double Strike tile" in How to play reads "Brackets beside a Double Strike tile".

**Simulated, nothing built** (temporary effects in the scoring; copies and results in the scratchpad folder `items2`). Robert likes Arrow least, for its theme and its effect, and asked how two replacements would fare, and for every item's strength to be measured again after the letter table (3.29). Measure as in 3.21: `tool/item_value.dart`, two patient players, strong spellers, best drafts, 1,500 games; "points" = what the item added over a game per player who held it, including what it multiplies. "Field" = holders' win rate among all eight shop styles with random drafts (casual, 1,000 games; about ±1.7).

Item strengths now, and with the letter table of before 3.29 (same code, old letters, odds, starting tiles and coins):

| Item | Points now | Old letter table | Field now |
|---|---|---|---|
| Consonance | 73 | 82 | 57% |
| Double Strike | 68 | 72 | 57% |
| Short Hand | 65 | 62 | 54% |
| Bridge | 63 | 64 | 53% |
| Capital | 61 | 66 | 51% |
| Full Stop | 51 | 54 | 52% |
| Ampersand (Twin) | 48 | 49 | 53% |
| Lucky | 44 | 46 | 53% |
| Brackets (Serif) | 44 | 49 | 55% |
| Arrow | 43 | 45 | 52% |
| Ambidextrous (Mirror) | 38 | 43 | 52% |

- **The letter table hardly moved the items.** The order is the same and each item is a few points lower (patient players make slightly fewer Silvers and Golds, 3.29). Short Hand gained a little.
- **Two groups, as before:** five items at 61–73 and five at 38–48, with Full Stop between. (The figures in 3.21 were higher, 49–83, mostly because a Gold was ×7 then.)

**Candidates for Arrow's place** (each put in Arrow's place, same draft rank):

| Candidate | Points | Field |
|---|---|---|
| Arrow today | 43 | 52% |
| "Elementary": adds 1 point to the word for each starting tile in it (3 on a Silver tile, 6 on a Gold, like Consonance) | 57 | 54% |
| The same, 2 points | 117 | 57% |
| The same, 3 points | 171 | – |
| The word counts as 1 letter longer for the length bonus (10 at most) | 46 | 51% |
| The same, 2 letters longer | 101 | 56% |

- **Elementary at 1 point is fair:** mid-table, a little above Arrow. At 2 it is the best item by far (as Serif was at 2, 3.21). It rewards keeping starting tiles, so it pulls against "Remove a starting tile" after a Gold: a real choice for its holder. The computer always removes, so a person may get a little more from it than these figures.
- **One letter longer is about as strong as Arrow** (46). What it does by length: nothing on 3 letters (3 and 4 letters both have no bonus), ×1.25 on 4, ×1.2 on 5, ×1.17 on 6, ×1.14 on 7, ×1.25 on 8, ×1.2 on 9, nothing on 10. So it is a word multiplier of about 1.2 against 1.5 for Capital, Full Stop and Short Hand, but without a condition. Two letters longer is too strong for one item; two of the item on two tiles would add up to that, at the price of two items. Assumed: it changes only the length bonus (not Short Hand's "4 letters or fewer").
- Game length, Silvers and Golds do not move with either.

**Raising the weak items** (one change at a time):

| Change | Item's points | Field |
|---|---|---|
| Lucky: 1 in 2 chance of ×3 (now 1 in 3) | 44 → 65 | 53% → 55% |
| Lucky: 1 in 3 chance of ×4 (now ×3) | 44 → 65 | – |
| Ampersand: ×5 (now ×4) | 48 → 66 | 53% → 55% |
| Ampersand: ×6 | 48 → 83 | – |
| Ambidextrous: adds the points of the tiles on both sides (now the higher one) | 38 → 49 | 52% → 53% |

- "Both sides" also fits the name Ambidextrous.
- Brackets has no step between 1 point (44) and 2 points (about 100, 3.21).
- **All four together** (Elementary at 1 in Arrow's place, Lucky 1 in 2, Ampersand ×5, Ambidextrous both sides): Consonance 72, Capital 62, Double Strike 62, Short Hand 59, Ampersand 59, Lucky 59, Elementary 57, Bridge 55, Full Stop 52, Ambidextrous 44, Brackets 42. Nine of eleven within 52–72 (today six within 51–73); in the field every item's holders win 52–57%; median game 13 rounds.

**Adopted (Robert, 6 December 2026): three of the four**, and the name Ligature in place of Ambidextrous: Elementary at 1 point in Arrow's place, Lucky 1 in 2, Ligature adding both sides (details in 3.8). **Ampersand stays at ×4:** Robert first took ×5, then took it back, because the simulation undervalues the item (the computer does not shop for the pair on purpose; a person would). Measured again with the real code and the computer's new draft order (same runs as above):

| Item | Points | Field |
|---|---|---|
| Consonance | 70 | 56% |
| Lucky | 64 | 56% |
| Double Strike | 60 | 57% |
| Capital | 60 | 52% |
| Elementary | 59 | 53% |
| Short Hand | 54 | 53% |
| Bridge | 53 | 53% |
| Full Stop | 51 | 52% |
| Ligature | 41 | 53% |
| Ampersand | 40 | 54% |
| Brackets | 37 | 53% |

Eight of the eleven scoring items are at 51–70 points (six at 51–73 before); every item's holders win 52–57% in the field (Bookmark 53%); median game 13 rounds, Silvers 4.1 per player, Golds 0.95 a game. Ligature, Ampersand and Brackets are the weakest by points for the computer, though not by win rate; Ampersand is the one a person can make much better than the computer does.

**Computer levels rated again** (500 games per cell, about ±2.2; run while Ampersand was ×5, which matters only to level 5's drafts): level 1 27% / 18% / 11% / 8%, next 35%; level 2 34% / 29% / 21% / 15%, next 33%; level 3 54% / 44% / 35% / 25%, next 20%; level 4 77% / 71% / 60% / 56%, next 19%; level 5 94% / 88% / 84% / 80%. As after 3.29: nothing recalibrated.

### 3.31 Two more names, HP loss that grows every round, and the item price again (Robert, 6 December 2026)

**Names.** After the review of every item name for wordplay on words or on metal, Robert took three: Lucky → **Horseshoe**, Bridge → Rivet, Short Hand → **Shorthand** (pictures and ids in 3.8). He then took Rivet back: its picture looked odd, and a bridge is made of metal too, so Bridge keeps its name and picture. Also proposed and not taken: Bookmark → Recast. The other names stay.

**HP loss: 5 in round 1, then 1 more each round** (was 6, 6, 6, 9, 9, 9, 12, 12, 12, 15, 15, 15, then 3 more each round). Robert: the same sums, but the stakes feel as if they rise all the time. Every three rounds cost exactly what they did (18, 27, 36, 45), and round 13 costs 17 (was 18). Simulated (field of eight styles, casual, 1,000 games, same seeds): median 13 rounds (middle half 12–14) before and after; games over by round 10: 7% → 8%; comebacks 30% → 31%; nothing else moves. The big-win bonuses (3, 6, 9) are unchanged.

**The item for sale: 7 coins looked at again**, now that the letter table (3.29) and the items (3.30) have changed. Three measures, prices 5 to 10.

*Two patient players, strong spellers, best drafts (1,500 games):*

| Price | Items bought | Coins on items | Points per coin, items | Points per coin, letters (with rerolls) | Points a game | Of them from items |
|---|---|---|---|---|---|---|
| 5 | 6.2 | 31 | 8.3 | 4.1 (2.5) | 660 | 62% |
| 6 | 5.6 | 34 | 6.8 | 4.2 (2.5) | 629 | 60% |
| **7** | 5.0 | 35 | 5.9 | 4.2 (2.6) | 607 | 59% |
| 8 | 4.6 | 37 | 5.2 | 4.3 (2.7) | 597 | 58% |
| 9 | 4.1 | 37 | 4.7 | 4.4 (2.7) | 580 | 56% |
| 10 | 3.6 | 36 | 4.3 | 4.4 (2.8) | 573 | 55% |

"Points per coin, items" counts every item held, drafted ones too, at the price. An item is worth about 41–44 points a game at every price; the extra item a cheaper price brings is worth less (about 27–36 points), because it goes on a weaker tile.

*A player who buys the item for sale against the same player who never buys one (800 games a cell, about ±1.8; a temporary script, `itemReserve` set out of reach for the second player):*

| Price | Patient, strong | Patient, casual | Focused, casual | Items bought (patient / focused) |
|---|---|---|---|---|
| 5 | 59% | 62% | 57% | 6.2 / 5.5 |
| 6 | 56% | 55% | 53% | 5.6 / 4.7 |
| **7** | 54% | 56% | 51% | 5.1 / 3.7 |
| 8 | 50% | 50% | 50% | 4.7 / 3.0 |
| 9 | 47% | 49% | 52% | 4.2 / 2.2 |
| 10 | 44% | 45% | 51% | 3.7 / 1.5 |

The opportunist and balanced styles buy almost no items at 7 or more (0.2 a game), so their rows say nothing (49–51%). A patient player who buys whenever it has the coins, giving up interest, loses to the usual patient player at every price (31–38%): interest first, items after.

*Field of eight styles, casual, 1,000 games:* median 13 rounds and comebacks 30–32% at every price. Items bought per player 2.3 / 1.8 / 1.5 / 1.2 / 1.0 / 0.8 from 5 to 10 coins; Golds per game 0.89 / 0.95 / 0.96 / 0.99 / 1.06 / 1.11 (coins not spent on items go to letters); the patient style, the heaviest buyer, wins 80–83% up to 7 coins, 79% at 8 and 73% at 9 and 10.

**Reading:**
- The picture is the one of 3.21, when Robert chose 7: by points per coin an item at 7 beats letters (5.9 against 4.2), and the two meet near 10 coins.
- By win rate the break-even is 8 coins for a player who buys every item it can afford above full interest (the computer does not choose which item to buy). At 7 such a player wins 54–56% against one who never buys; at 6 or less buying is clearly right; at 9 or more it costs games.
- A person chooses the item and the tile, so a person's break-even is somewhat higher than the computer's.
- The price changes neither game length nor comebacks.

So 7 makes buying a mildly good deal and 8 makes it a real choice. Recommended to Robert: keep 7 (nothing moved since he chose it), or 8 if buying an item should not be the default. **Robert keeps 7 coins.**

### 3.32 Computer levels renumbered, a new level 4, and items when forging (Robert, 6 December 2026)

**Robert's play test** after the publish of 3.31: he beat level 5 at the second try, with 3 Golds and enough starting tiles removed to hold 8 tiles and spell the same word every turn ("pretty lucky"). Golds of 2-coin letters are hard to finish late in the game with the new shop odds (3.29); 3-coin letters look like the best ones to take to Gold. Level 5 is very hard, level 4 no challenge.

**Levels** (his plan): the old level 1 is gone ("pointlessly easy"); the old 2, 3 and 4 are now 1, 2 and 3; level 5 stays; level 4 is new, between the old 4 and 5. Names: Easy, Medium, Hard, Very hard, Expert. Medium is still offered first (`defaultLevel` 2: the same opponent as before). The last chosen level is saved under a new key (`type_foundry.botLevel2`), so a number saved before is not read as another opponent; a game in progress against the old level 3 or 4 continues against the new one of that number.

*Candidates for level 4* (a temporary script; 400 games a cell, about ±2.5; each column is the candidate's win rate). "Your way" is a player who shops with the patient style and drafts the best items; old 4 is half opportunist, half focused.

| Candidate (shop style, word list, sight, draft) | v your way, strong speller | v your way, casual | v old level 4 | v level 5 |
|---|---|---|---|---|
| old 4's opportunist half, 63%, 0.85, random | 13% | 22% | 41% | 9% |
| old 4's focused half, 63%, 0.85, random | 36% | 44% | 63% | 28% |
| patient, 50%, 0.7, random | 34% | 42% | 63% | 27% |
| focused, 63%, 0.85, best | 34% | 47% | 69% | 25% |
| patient, 50%, 0.7, best | 37% | 53% | 68% | 34% |
| focused, 80%, 0.9, best | 39% | 53% | 71% | 32% |
| **patient, 63%, 0.85, random (chosen)** | 42% | 55% | 73% | 35% |
| focused, all, 1.0, best | 45% | 56% | 78% | 42% |
| patient, 80%, 0.9, random | 48% | 60% | 71% | 43% |
| patient, 63%, 0.85, best | 49% | 58% | 72% | 43% |
| level 5 itself (3.20) | 66% | 72% | – | – |

- The shop style matters most: the patient style with level 3's spelling beats the old level 4 in 73% of games.
- Chosen: **level 3's spelling, level 5's shopping, random drafts.** It sits in the middle (it beats level 3 about two games in three and loses to level 5 about two in three), and it is easy to describe: level 3 to 4 is better shopping, level 4 to 5 is better spelling and drafting.

*Rated* (`tool/simulate.dart --levels`, 500 games a cell, about ±2.2; reference bots pick one of the eight shop styles at random):

| Level | v weak | v casual | v strong | v perfect speller | v next level |
|---|---|---|---|---|---|
| 1 Easy | 38% | 26% | 18% | 18% | 29% |
| 2 Medium | 55% | 45% | 35% | 29% | 22% |
| 3 Hard | 78% | 73% | 58% | 51% | 32% |
| 4 Very hard | 89% | 83% | 75% | 72% | 34% |
| 5 Expert | 95% | 88% | 85% | 80% | – |

The widest step is now from Medium to Hard (Hard wins 78%); the others are 66–71%.

**Items when forging** (details in 3.4): every item on the copies moves to the forged tile, and when a Gold has no room for the fourth, the item attached last goes back to the tray (before: whichever lay last in the order hand, bag, discard). Robert had seen a Lead's item go back when he forged it with a Silver that held 2 items, where all 3 should fit. That could not be reproduced with three different items (tests: all three stay). The one rule that sends an item back while a slot is free is "one of each item per tile" (the Lead's item was the same as one on the Silver), and the message then said "One item did not fit", which reads as a missing slot. The message now names the item and gives the reason.

### 3.33 Three players (Robert, 6 December 2026; built on the branch `three-players`; merged into `main` and published on his go-ahead the same day)

**Why:** Robert and his wife like a word game best as two people plus a computer player; it feels less confrontational than one against one. **His decisions:** two or three players in any mix of people and computer players, never a fourth (too much for the screens); everyone but the best word loses HP, and second place loses less than last place, so that scoring as high as possible always pays; the first knockout ends the game and the most HP left wins, so nobody sits out; the draft stays at 4 items; he leans towards the same shared supply as today; the last-word lines may leave the top bar. Today's game is kept as the tag `two-players`; the work is on the branch `three-players`.

**Rules as built** (each gives today's game with two players; `lib/engine`, tests in `test/engine/three_players_test.dart`):
- Turn order: the first player moves on by one seat each round; the others follow in seat order (`GameState.orderThisRound`).
- HP loss: the lowest score loses the round's full HP loss, the same as the loser of a two-player game (5 in round 1, 1 more each round). A score between the best and the lowest loses a share of it: a third (`secondPlaceDamageShare` 0.3333), rounded to the nearest whole number as scores are (`damageShareRounding` `nearest`; also `up`, `down`), which is 2 HP in rounds 1–3, 3 HP in rounds 4–6, 4 HP in rounds 7–9, 5 HP in rounds 10–12. Only higher scores count: two tied for the best word are both safe, two tied behind it both lose the smaller share, and when all scores are equal nobody loses HP. A pass scores 0. One function has the rule, `Tuning.roundLosses` (with `damageShareForRound`), used by the engine and by the tools. (First built as "half of the loss for each player who scored more", rounded up; Robert's numbers, below, replaced it.)
- Big, huge and crushing wins are measured against the best word (`marginBonusAppliesTo`: `all`, every player beaten by that much, or `last`, only the lowest score).
- Every player who lost HP gets the coins for losing.
- The game ends after the showdown in which any player is at 0 HP or less. The most HP left wins; equal HP shares the win (`GameState.winners`).
- Draft: 4 items; the lowest HP picks first, then the next lowest; equal HP: who lost more HP in the last round, then a coin toss. The third picker chooses from 2.
- Starting HP and the shared supply can differ for three players (`startingHpByPlayers`, `poolScaleByPlayers`; `maxPlayers` 3).
- A two-player game saved before this version is still read (`saveVersion` 3 reads 2).

**Two players are unchanged:** the 190 tests from before pass as they were, and `tool/simulate.dart` gives the same output as before on the same seeds (300 games, and the level table).

**Simulated** (`tool/simulate.dart --players 3`, and a temporary script; 800 games a line, about ±2 points, unless said). Bots pick one of the eight shop styles at random, as in 3.11.

*Starting HP* (three casual spellers, the same supply as today, big wins for every loser; second place loses half, as first built):

| Starting HP | 95 | 100 | 105 | 110 | 115 | 120 | 125 | 130 |
|---|---|---|---|---|---|---|---|---|
| Median rounds [middle half] | 11 [10–12] | 12 [11–13] | 12 [11–13] | 12 [12–13] | 13 [12–14] | 13 [12–14] | 14 [13–15] | 14 [13–15] |

Strong spellers give the same row but for 13 [13–15] at 125. Two players at 100 HP: 13 [12–14]. So **115 or 120 HP** keeps the length of today's game.

*The shared supply* (three players; the two-player game beside it):

| | Two players, today | Three, same copies (11/10/9/8) | Three, ×1.25 (14/13/11/10) | Three, ×1.5 (17/15/14/12) |
|---|---|---|---|---|
| Silver letters per player | 3.7 | 3.3 | 3.4 | 3.4 |
| Gold letters per player | 0.50 | 0.40 | 0.45 | 0.49 |
| Letters owned by more than one player, at the end | 2.5 | 5.5 | 5.5 | 5.5 |
| Of a player's letters below Gold: another player owns it too | 31% | 51% | 51% | 51% |
| ... and it can no longer reach its next star (too few copies left) | 1% | 1–2% | 0% | 0% |
| Letters sold out at the end (of 25) | 0.0 | 0.0 | 0.0 | 0.0 |
| Median rounds at 100 HP | 13 | 12 | 12 | 12 |
| Patient style: Gold letters per player (strong spellers, best drafts) | – | 1.29 | 1.47 | 1.50 |
| One "wide" player among two patient ones wins (even: 33.3%; 700 games) | – | 27.1% | 25.8% | 23.8% |
| Two "wide" players and one patient one: a wide player wins | – | 30.0% | 29.5% | 30.1% |

- The supply hardly ever runs dry, even with today's copies and three buyers: no letter is sold out at the end of an average game, and 1–2% of the letters a player is collecting can no longer be finished. The game is over before the copies are.
- What the smaller supply does change: Golds are rarer (0.40 a player against 0.49 with ×1.5; among careful players 1.29 against 1.50), and half of a player's letters are also being collected by someone else (a third with two players). That is Robert's "fierce competition", and it is there with every supply size, because it comes from three players sharing 25 letters.
- The same copies are also the best of the three for a wide player among deep ones (27% against 24%), since Golds are what the deep player wins with (3.22).
- Game length and the win rates of the shop styles do not move with the supply.
- **Recommended: the same copies as today** (`poolScaleByPlayers` 1), as Robert leaned.

*Big wins: for every loser, or for last place only* (three players):

| | Every loser (`all`) | Last place only (`last`) |
|---|---|---|
| An HP loss that carries a big-win bonus | 50% | 37% |
| Second place carries one | 30% | 5% (tied for last) |
| Median rounds at 110 / 115 / 120 HP | 12 / 13 / 13 | 13 / 13 / 14 |
| One strong speller among two casual wins (even: 33%) | 47% | 47% |
| ... and is the one knocked out | 25% | 24% |
| Last on HP after round 8 goes on to win | 14% | 12% |
| First on HP after round 8 goes on to win | 65% | 65% |

- The choice changes little: about half a round of game length, and nothing in who wins. With two players 46% of HP losses carry a bonus, so `all` is the closer match (50%).
- **Recommended: `all`**, the simpler rule to say ("a big win is measured against the best word") and the one that keeps Robert's point that every place has a reason to score more. With `last`, 110 HP would do.

*What the game is like* (three players, 115 HP, `all`): two players lose HP in 93% of rounds, one in 6% (two tied for the best word), none in 1–2%. A shared win ends 1–2% of games. The better speller wins more but is not safe: 47% for one strong speller among two casual ones, and that player is still the one knocked out in a quarter of the games.

**Frank note on comebacks:** because the game ends at the first knockout, the player in front after round 8 wins 60–65% of the games and the player in last place 12–14% (with two players the one behind wins 31%; an even chance would be 50% there and 33% here). A third player makes a lead safer. It follows from "the game ends" and "everyone but the best word loses HP", not from a number.

*The computer levels in a three-player game* (two people of one skill and one computer player, 115 HP and second place losing half, as first built; 400 games a cell, about ±2.5; an even game is 33% each; not run again with Robert's numbers, since the levels are to be rated for three players later):

| People | Level | Computer wins | Each person wins | Computer is the one knocked out | Computer alone has the best word (both people lose HP) |
|---|---|---|---|---|---|
| casual | 1 Easy | 12% | 44% | 64% | 21% of rounds |
| casual | 2 Medium | 30% | 35% | 37% | 30% |
| casual | 3 Hard | 55% | 23% | 16% | 39% |
| casual | 4 Very hard | 68% | 16% | 8% | 43% |
| casual | 5 Expert | 79% | 11% | 4% | 46% |
| strong | 2 Medium | 16% | 42% | 53% | 24% |
| strong | 3 Hard | 43% | 29% | 24% | 34% |
| strong | 4 Very hard | 58% | 21% | 13% | 39% |
| strong | 5 Expert | 68% | 16% | 8% | 42% |
| weak | 1 Easy | 18% | 41% | 47% | 24% |
| weak | 2 Medium | 39% | 31% | 30% | 32% |
| weak | 3 Hard | 66% | 17% | 10% | 42% |

- The levels keep their order and need no change. Medium is an even three-way game for casual spellers; Hard is the computer as favourite (55%); for strong spellers Hard is the nearest to even.
- At Expert the computer alone has the best word in nearly half the rounds, and both people lose HP together in each of them.

**Robert's numbers (6 December 2026):** the same supply; big wins for every loser; and starting HP stays **100**, with the length of the game kept by second place losing less: "I like keeping 3rd place player taking the same amount of damage as the 2 player game so that there's more consistency between the game mode." So the lowest score loses exactly what the loser of a two-player game loses, and only second place's share was left to find.

*Second place's share at 100 HP* (1000 games a row; mean rounds for casual / strong spellers; two players: 12.86 / 12.82, median 13, middle half 12–14):

| Share of the round's loss | Rounded up | Rounded down |
|---|---|---|
| 0.5 | 11.68 / 11.72 (median 12) | 11.82 / 11.85 |
| 0.4 | 11.92 / 11.97 | 12.13 / 12.19 |
| 0.34 | 12.03 / 12.08 | 12.32 / 12.36 |
| 0.3 | 12.18 / 12.24 | 12.46 / 12.50 |
| 0.25 | 12.36 / 12.39 | 12.58 / 12.64 (median 13 [12–14]) |
| **0.2** | 12.52 / 12.56 | **12.74 / 12.79, median 13 [12–14] (set)** |
| 0.1 | 12.82 / 12.87 (median 13 [12–14]) | 13.10 / 13.15 |
| 0 (second place is safe) | 13.30 / 13.35 [12–15] | 13.30 / 13.35 |

- **A fifth, rounded down** is the nearest to the two-player game's length with a rule that is easy to say: second place loses 1 HP in rounds 1–5, 2 HP in rounds 6–10, 3 HP from round 11 (3.3 HP a time on average with its big-win bonuses). A quarter, rounded down, is the alternative: the same median, games about 0.2 rounds shorter. `tool/simulate.dart --players 3` now gives a median of 13 rounds (middle half 12–14, 10%–90% 11–15).
- Comebacks hardly move with the share: last on HP after round 8 goes on to win 11%, first 63–67%.
- **Then a third, rounded to the nearest whole number** (Robert, 6 December 2026, after seeing the screens: "1/3rd, rounded normally based on decimal like the rest of the game behaves"). It replaces the fifth: 2 HP in rounds 1–3, 3 HP in rounds 4–6, 4 HP in rounds 7–9, 5 HP in rounds 10–12, and so on. The cost is game length: `tool/simulate.dart --players 3 --games 1000` at 100 HP gives a **median of 12 rounds** (middle half 11–13, 10%–90% 10–14; strong spellers the same), one round shorter than two players (13, 12–14). With this share 105 or 110 HP gives 13 (12–14) again, 115 HP 13 (12–15), 95 HP 12 (11–13). **Robert keeps 100 HP** (6 December 2026, with these figures in front of him): a three-player game is a round shorter than a two-player game, by choice. One strong speller among two casual ones wins 46% (47% before). Two players: the simulator's output is the same as before.
- `tuning.json`: `startingHpByPlayers` {"3": 100}, `poolScaleByPlayers` {"3": 1}, `secondPlaceDamageShare` 0.3333, `damageShareRounding` `nearest`, `marginBonusAppliesTo` `all`, `maxPlayers` 3.

**Screens and texts** are in section 5, "Three players' screens". Robert skipped the trial copy: the three-player game replaced the main game on `main` and on the site (6 December 2026). The two-player game stays as the tag `two-players`. **Still to do:** rating the computer levels for three players.

## 4. Parameterization

**Rule: no gameplay number, content list, colour, size, duration or user-facing string is a literal in logic or widget code.**

### 4.1 Gameplay: `assets/config/tuning.json` → `Tuning`
- `Tuning.fromJson` with a default for every key; the engine takes a `Tuning` object and does no file IO.
- App loads it with `rootBundle`; tools load it with `dart:io` and accept `--tuning <path>` and `--set key=value` overrides.
- Contains: hand size (starting size, growth per Silver letter, maximum), shop size, min word length, no-repeat flag, starters (the fixed ones, and how many more are picked at random: `randomStarters`), starting coins, reroll cost, stipend schedule, interest step, cap and coins per step (`interestPerStep`), loser bonus, starting HP, damage schedule, margin thresholds and their minimum lead in points (`marginMinDifference`, 3.7), length multipliers, max extra draw, the two sell refund rates (`sellRefundSameTurn`, `sellRefund`; 3.4), draft rounds and size, star table (value multiplier, slots), copies to fuse per star, rarity table (cost, base value, pool copies, letters), odds-by-round table, owned-letter weight, two shop switches: `favourFromNextTurn` and `topStarLeavesShop` (3.4), and `topStarRemovesStarter` (3.4, 3.14); `oneOfEachItemPerTile` (3.8); the item for sale, `shopItemFromRound` (0 = none) and `shopItemCost` (3.15); `vowels`, the letters items count as vowels (3.8).

### 4.2 Content: `assets/config/items.json`
Each item: `id`, `effect` (one of a fixed set of effect kinds implemented in code), `params` (its numbers), `enabled`. New items of an existing kind need only JSON; a new kind needs code plus one registry entry.

Tutorial: `assets/config/tutorial.json` → `Tutorial` (`lib/ui/tutorial/tutorial.dart`) and its game script, `TutorialScript` (`lib/engine/game_script.dart`); see 3.19.

App choices: `assets/config/app.json` (`lib/ui/game_assets.dart`): the default theme, the list of themes, and the turn timer's choices, default and warning time (3.3).

Computer opponent: `assets/config/bots.json` → `BotConfig` (`lib/engine/bot.dart`): the difficulty levels (3.12), the default level and the draft preference order. The level names and one-line notes shown on the New game screen are in `Strings.botLevelNames` / `botLevelNotes` (one per level), the computer's names in `Strings.aiNames`, shown as "Bot Kai" (`Strings.aiName`; "AI Kai" until December 2026, when testers read "AI" as the name "Al". Robert offered "Kai (AI)" or "Bot"; "Bot" was taken because "(AI)" can be misread the same way). The names are common American first names, short and of at most two syllables, one for each first letter that has such a name (23: Amy, Ben, Chris, … Will, Zoe; Robert, 6 December 2026: names such as Wren, Uma and Kai read as odd; different first letters are a nice touch, not a rule).

### 4.3 Look: `assets/themes/<name>/theme.json` → `GameTheme`
- `GameTheme` is a Flutter `ThemeExtension`: colours (table, tile by rarity and star, text, highlight), font family and sizes, corner radii, spacing, animation durations, optional image paths (tile face per star, table background, item icons) and optional sound paths.
- `TileView` is the only widget that draws a letter tile. It uses the theme image if present, otherwise drawn shapes. Items: `ItemIcon` uses `images.items.<id>` from the theme if set, otherwise the default picture in `lib/ui/theme/item_glyphs.dart` (Material icons; characters in the game's font for Ampersand and Ligature; drawn shapes for Horseshoe, Elementary's apple and the magnet; their proportions are artwork, like an icon font, so that file is outside the literal check).
- Themes (M5): `plain` (green table, the default; shown in Settings as "Standard", Robert, 6 December 2026: it was "Plain"; the folder and the saved setting keep `plain`) and `night` (navy table, softly glowing tiles, pill buttons, gold highlights). Both use drawn shapes only. A new theme is a folder with a theme.json, listed under `assets:` in `pubspec.yaml` and in `"themes"` in `assets/config/app.json` (`"theme"` is the default). Players pick one in Settings; it applies at once. A theme must define every key the default theme does (`test/theme_sound_data_test.dart` checks).
- Starter tiles are white (`starterTile`) with a light edge (`starterEdge`) in both themes (Robert, December 2026: the old grey was too close to the Silver border). Night's common colour was warmed to cream (#EDE5D2, was #F2EFE7) so a white starter and a common Lead tile still differ by fill, as in Plain.
- **Tile faces: Silver and Gold are metal** (Robert, December 2026: Silvers blended in with plain tiles, most of all in Night, where a cream face with a pale border sat next to white starters; a bolder border was not enough). A Silver or Gold tile no longer shows its rarity colour: its face is a gradient from the theme (`colors.starFace`, one list of colours per star, top-left to bottom-right; `null` for Lead, which keeps the rarity colour), steel grey for Silver and gold for Gold, with a darker edge of the same metal (`starBorder`) and dark pips (`starPip`). The value in the corner still tells a Silver K from a Silver L. `test/theme_sound_data_test.dart` checks in every theme that these faces are darker than every plain face.
- **Highlight ring** (December 2026, with the metal faces): a highlighted tile (can take the picked item, picked to sell, would forge) has its border in the highlight colour and a ring of the same colour around it (`highlightRing` 0.05 of the tile), so the highlight also shows on a gold face and on the small tiles of the Bag and Drawn rows. The showdown's tiles have no ring (`TileView.ring: false`): there a whole word is lit at once and the rings of neighbours would run together.
- Optional per-theme extras: `tileGlow` (size and colour; 0 = none), animation amounts in `sizes` (`appearScale`, `bumpScale`, `shakeAmount`, `shakeWaves`, `fuseScale`, `fuseGlow`, `floatRise`) and durations (`appear`, `appearStagger`, `deal`, `bump`, `floatUp`, `fuse`, `curtain`, `scoreStep`, `showdownPause`, `hpBar`). A duration of 0 turns that animation off. `botThink` and `botPick` are how long the computer opponent seems to think over its turn and its draft pick.
- Sounds: `assets/sounds/sounds.json` maps each effect (`Sfx` in `lib/ui/sound/sounds.dart`) to a file there and a volume, with a master volume. A theme's `"sounds"` map can replace any effect with a file in its own folder.
- Loading of all data files (app.json, tuning, items, themes, sounds.json, word list) is in `lib/ui/game_assets.dart`.
- Sizes come from one `GameLayout` helper based on screen size; no fixed pixel sizes in widgets.

### 4.4 Words: `lib/ui/strings.dart`
Game title, star names, item names and text, button labels, the How to play text (which reads its numbers from tuning). One place to rename anything. How to play is five chapters of short sections, each section with a heading (`Strings.howToPlayChapters`; section 5, "How to play").

**Writing style** (Robert, December 2026: the first texts were "not very human"; examples he gave: "you will try everything once", and "The lower score each round loses some", where the score, not the player, lost HP). Rules for every text in the game:
- The player (or the game) is the subject of the sentence and does the action: "the player whose word scores less loses HP".
- One idea per sentence. No chains of colons and semicolons, no "Done shopping?" fragments, no idioms ("pays off", "for good", "plays the shop hard").
- Name the thing: "loses HP", not "loses some"; "2 extra coins", not "2 more".
- One word per thing, everywhere: tiles are **forged** into a Silver or a Gold (Robert, December 2026; not "match 3", "combine" or "fuse": "match" also means a contest), a player's tiles are in their **bag** (not "in play", "deck" or "discard"; a tile in the Drawn row was "drawn" and is out of the bag until it "runs out"), a player **loses N HP** (not "takes damage"), coins are **saved** and players **receive** them, a letter **scores** points, players **pick** in the draft, the number of tiles drawn each turn is the **tile draw** (not "hand size" or "word length"; Robert, December 2026).
- Say what to tap last, with the button's exact name ("then tap Sell").
- A tutorial box holds at most about four short sentences; split a longer step in two (the widget test fails if a box does not fit the screen).
- No sign without its meaning (tester feedback, December 2026): never a bare "+2" or "×2". Say what is added to or multiplied, and say "coins" where a number is coins. Item texts are full sentences (3.8).
- **Titles have capitals like a book title** (Robert, 6 December 2026: "Item Draft", just like "Round 3 Showdown"): the title at the top of a screen (New Game, How to Play, Settings, Item Draft, Round N Showdown), of a lookup table (All Letters, Round by Round, All Items) and of the tiles panel ("Ann's Tiles"). Short words such as "to" and "by" stay small. Buttons ("New game", "How to play"), section headings inside How to play and the questions in dialogs stay sentences.
- **Running text ends with a full stop** (Robert, 6 December 2026: "Emma, pick one" had none, next to texts that did). Every hint, message, note and explanation is a sentence and ends with a full stop, a question mark or an exclamation mark, also when it is one short line ("Ann, tap a letter to buy it.", "Tap anywhere to continue.", "You do not have enough coins."). No full stop after a title, a button, a link, a row or column name, a name with its value ("Time left: 1:05", "Coins: Ann +4, Bob +6", "3 of 9 tiles left") or a sum ("5 tile points × 1.25 for 5 letters = 6.25, rounded to 6"). Every line starts with a capital.
- The same check (6 December 2026) settled these words: **cannot** and **do not**, never "can't" or "don't" (only the "Pass to" button speaks as the player: "I'm Ann, show my tiles"); the **item tray**, never just "tray"; items and tiles **go back** (to the item tray, into the bag, to the supply), never "return"; a **Silver tile** and a **Gold tile** in a sentence, not "a Silver" (a named tile is "a Silver L"); a tile is **forged**, never "made"; a number of points says **points** the first time ("LEARN scores 6 points.", "0 points"); a number of coins says **coins**, also on the Sell button ("Sell: 3 coins", like "Reroll: 2 coins"); **less HP** (two players) and **least HP** (three), not "lower"; a line to a player starts with the name and a comma ("Ann, spell a word.", "Ann, pick one."). The web page's description is the title screen's line.
- Spell out a short form the first time: "Health Points (HP)" (`Strings.hpLong`) in How to play and the tutorial, HP after that. When a number changes, give both: "from 5 to 6 tiles", "6 tiles instead of 5".

**Name:** Forgeword (Robert, December 2026: words forged like metal, and a play on "foreword"; it matches "forge", the game's word for making a Silver or Gold). It was Type Foundry, then LexiCast (lexicon + casting metal type), which Robert never loved. The Dart package (`type_foundry`), the repo, the web address (`rlwoolz.github.io/type-foundry/`) and the saved-game and settings keys (`flutter.type_foundry.*`) keep the old name, so Home Screen links, saved games and settings carry over. The name appears in `Strings.gameTitle` (also the title tiles), `web/index.html`, `web/manifest.json` and the Android label. The title tiles show the two O's and the D as white starting tiles (`Strings.titleStarterLetters`), so no two tiles of one colour sit side by side: F and W blue (rare), R and E beige (common), G green (uncommon). (The D was green until it became a 2-coin letter next to the R, 6 December 2026, 3.29.) The Home Screen icon and favicon are an F tile in the rare colour with its value 5, drawn by `tool/make_icons.ps1` (letter, value and colour are parameters; run it again after a rename).

### 4.5 Enforcement
- `test/engine/engine_purity_test.dart`: no Flutter, Material or IO imports in `lib/engine`.
- `test/ui_literals_test.dart`: no colours and no numbers other than 0, 1, 2 (or 0.0, 1.0) in `lib/ui/screens` and `lib/ui/widgets`, outside strings and comments.
- `test/theme_sound_data_test.dart`: every theme has every key of the default theme and is listed in pubspec; sounds.json covers every effect and its files exist; bots.json names real shop styles and items, and every level has a name and a note in strings.

## 5. Implementation notes (differences from docs/PLAN.md)

- **Engine mutates in place.** `GameEngine` actions check everything first and return a `Failure` without touching state if refused, or null after updating `state` in place. Simpler and faster for the simulator than returning new states.
- **Screens:** title menu (Continue / New game / How to play / Settings), new game (how many players and whether the computer is one of them, a name for each person, and with the computer a difficulty 1–5 with its one-line note; all remembered; see "Three players' screens"), settings, curtain ("Pass to …"), turn, the computer's turn, showdown, game over (round-by-round table, Rematch). `GameScreen` picks the screen from the phase.
- **Computer opponent** (3.12): `PlayerState.botLevel` marks the computer's player (null for a person) and `botSeed` fixes its shop style and known words, so a saved game resumes against the same opponent (older saves load as two people). `GameController` plays it: on its turn the screen shows "Bot …'s turn" with a bar that fills over the theme duration `botThink`, then `playBotTurn` runs its shop, draw and spell in one go and the game moves on (to the person's shop or the showdown). In a draft it picks after `botPick`, with the offers in view; if it picks last, the next screen says what it took. With only one person there is no "Pass to …" screen: the person's turn starts at once, also on resume. Rematch keeps the opponent and level. The computer spells with an anagram index of the word list (`WordFinder`), built in slices when the game starts so the screen keeps moving (about a second on a desktop browser).
- **Tutorial** (3.19). Engine: a `GameScript` (`lib/engine/game_script.dart`) is told when the shop opens, before the draw, after a reroll and when a draft is shown, and may play the computer's turn and draft pick; it sets things up with `GameEngine.stageShop`, `stageDraw`, `stageDraft` and `submitLetters`, which take tiles from the pool or the player's own and never create any. `GameController.tutorial` starts the game with the person first and unsaved (`saves: false`; `keepGame()` saves it from then on). UI: `TutorialLayer` sits in `MaterialApp.builder`, above the navigator, so it can point into dialogs too. It holds the running `TutorialDirector`, which moves through the steps as the game changes (and on the showdown's `showdownDone` and `tileExplained` events). Screens mark the parts a step can point at with `TutorialTarget(id)` (ids in `TutorialIds`). `TutorialOverlay` dims the rest, rings the targets and lets taps reach them (unless the step waits for its Next button; taps elsewhere stop), and puts the text box next to them, or where it covers least of them. It measures again after each frame the app draws anyway, so it draws no frames of its own. While a dialog is open the dialog dims the screen itself: the overlay only rings its buttons and keeps the text box off it. **No ring through a text** (Robert, 6 December 2026: in the showdown the ring round the words ran through the result line under them, and the ring round a tile's score through the coins line above it). A lit part gets `tutorialHolePad` of room on every side, with the ring at the edge of that room; where something stands close on a side, the ring ran through it. A `TutorialTarget` can now name such a side with the room it gets instead (`room`): `TutorialTarget.tight` (`tutorialHolePadTight` 0: the ring keeps to the part's own edge; the showdown's words below, a tile's score above) or `TutorialTarget.close` (`tutorialHolePadClose` 0.04, room for the ring only; a shop letter or the row of letters on the right, where the next price coin sticks out, which the ring used to cut in half). The ring's whole width is drawn inside the lit part, so it never reaches over what lies outside. The text box is still placed as if every side had the general room, so it keeps clear of the line the ring now leaves out. The tutorial's walk in `test/widget_test.dart` fails if a ring's top or bottom runs through a line of text, or its side through a single number, at any step. Not changed: the text box is a solid panel put next to the lit part, and it can cover part of a dimmed line behind it (the HP names in the showdown, for one). Theme keys: sizes `tutorialBubbleWidth`, `tutorialText`, `tutorialHolePad`, `tutorialHolePadTight`, `tutorialHolePadClose`, `tutorialRing`, `tutorialRadius`, `tutorialGap`, `tutorialMargin`; colours `tutorialScrim`, `tutorialRing`.
- **Settings** (M5): the look (each theme shown as a small sample of itself), sound On / Off, and the turn timer (3.3; December 2026). Saved on the device (`shared_preferences` keys `type_foundry.theme`, `type_foundry.soundOn`, `type_foundry.turnTimer`) and applied at once. `Settings` (a ChangeNotifier) and the sound player reach every screen through `AppScope` (`lib/ui/settings.dart`).
- **Scrolling screens** (December 2026): Settings and How to play use `ScrollArea` (`lib/ui/widgets/scroll_area.dart`). The content scrolls by finger, by mouse wheel and by dragging with the mouse (Flutter leaves mouse dragging off by default), and a scrollbar shows while there is more to see. The scrolling area fills the whole screen, so the wheel and a drag work anywhere on it, not only over the text.
- **How to play** (Robert, 6 December 2026: lookup tables in How to play, and a review of its structure, layout, simplicity and clarity). The rules are five chapters (`HelpChapter` in `lib/ui/strings.dart`): Basics, Shop, Silver and Gold, Words and HP, Items. A row of buttons under the heading picks one, and only its sections show, so no page is long; a new chapter starts at its top. The heading, Play the tutorial, the chapter buttons and Back stay in place while the chapter scrolls. Changes to the text in the review: a new section "A round" (the order of a round in a few sentences) right after "The game"; the long forging section split into "Forging Silver and Gold tiles", "Letters you own" and "Removing a starting tile"; the big-win rule in its own section; "Spelling your word" says what Pass does; the supply section gives the range of copies ("8 to 11 copies of each letter") in place of a list by price, and the Losing HP section three numbers in place of a list by round, because the tables now hold the lists.
  - **Lookup tables** (`lib/ui/widgets/help_tables.dart`): a section may name tables (`HelpSection.tables`, `HelpTable.letters`, `.rounds`, `.items`), each shown under its text as an underlined link in the highlight colour ("See all letters", "See the round table", "See all items"). A link opens a `GameDialog` as wide as the tile panels with one Close button; its content scrolls on a short screen. Every number comes from the tuning and every item from items.json (only enabled items), so the tables follow any change.
    - *All letters*: one row per price, with the letters as small tiles (size `helpTile`) in their rarity colours, the price, the points and the copies of each in the shared supply. Notes: what "copies of each" means, the starting tiles (1 point, not for sale, not in the supply), and what a Silver and a Gold multiply by. Linked from "Buying letters" and "The shared supply of letters".
    - *Round by round* (`roundsRows`): the round, the coins each player receives after it, the HP its loser loses, and the share of shop letters of each price in percent (`Tuning.shopPercentForRound`). One row for each round (Robert, 6 December 2026: rounds with the same numbers had shared a row, "1 to 2", which was more compact but harder to follow); the last row is the first round after every schedule has run out, "13 and later", with "from 17" HP while the loss keeps growing. Notes: interest and the loser's coins are extra; big wins cost extra HP; what the percent columns mean. Linked from "Reroll and Lock shop", "Losing HP" and "Coins".
    - *All items*: each item's picture, name and full text (`Strings.itemText`, the same sentences as the item card), A to Z by name (`itemsByName`; Robert, 6 December 2026), so a player can find an item by its name. Linked from "Getting items".
    - The tables are a `Table` in the dialogs' text size with a muted header row and a thin `divider` line between rows; the round table's first column is as wide as its longest label and the numbers share the rest.
- **Portrait:** the game is landscape only. In portrait, `OrientationGate` (`lib/ui/widgets/orientation_gate.dart`) covers the game with "Turn your device sideways to play". The game stays in place under the message (hidden, laid out at the landscape size, taking no taps, animations paused), so turning to portrait and back loses nothing: the tutorial, the screen in view, a word being spelled and an open dialog stay as they were. The turn timer keeps counting meanwhile. Before December 2026 the message replaced the game, so a turn to portrait restarted the app at the title screen and lost the tutorial (Robert found this on the iPad).
- **Draft screen: nothing moves when an item is chosen** (Robert, 6 December 2026: when an item's text took two lines, the screen shifted and the buttons went off the page, also in the tutorial). The screen was a centred column that just fitted a phone with a one-line text, so a second line pushed everything up and the buttons down. Now the line that says what the chosen item does has room for the longest text among the items on offer from the start (measured with `textHeightOf` at the screen's width; the items already taken count too, so the room is the same for every pick); the two small notes are one text (`Strings.draftNotes`), so they wrap like a paragraph with an ordinary space between them; the texts keep a margin at each side; and if the screen is still too short, the whole draft shrinks to fit (`FittedBox`), so it never scrolls and the buttons never leave the screen. The buttons still move sideways as Take gets the item's name. Checked at 740 × 360 (the text wraps), 930 × 327 and 1024 × 768; tests "draft: choosing an item moves nothing…" and, at its draft, the tutorial's walk. The tutorial test now asks only that the tutorial's box keeps off the text of a chosen item, not off the hint before one is chosen.
- **Depth: pieces on a table** (Robert, 6 December 2026: the screens looked flat; he liked a mock-up with edges and shadows, and wants no loss of cleanliness, clarity or legibility; built on the branch `depth`). Nothing here uses a picture file, changes a layout or touches a text: every part is an edge, a short shadow or a light-to-dark shade, with its amount in the theme (0 switches a part off), and both themes have their own colours.
  - *Tiles* (`TileView`, `ItemTile`, shared `tileDepth`): a lower edge in a darker shade of the tile's border (`tileEdge`, `tileEdgeShade`) and a short shadow on the table (`tileShadowDrop`, `tileShadowBlur`, colour `tileShadow`); a plain face is lit from above (`tileFaceTop`, `tileFaceBottom`; item tiles `itemFaceTop`, `itemFaceBottom`). The light on the face is kept small (0.1) so that beige, green and blue tiles stay easy to tell from white starting tiles: 0.35 washed them out. Metal faces keep their own sheen. The edge and shadow are painted outside the tile's box.
  - *Empty places* (`TileSlot`: the word row, a bought shop letter): sunken, darker at the top (`slotTop`, `slotBottom`).
  - *Buttons* (`GameButton`): a face lit from above and a lower edge (`buttonEdge`, `buttonEdgeShade`, `buttonFaceTop`, `buttonFaceBottom`); while pressed the face moves down onto the edge; a disabled button is flat.
  - *Table* (`TableBackground`, behind every screen's content): lighter in the middle and darker towards the corners (`tableGlow`, `tableEdge`, `tableGlowRadius`, `tableGlowY`), as an oval as wide as the screen so a phone is not dark at both ends.
  - *Top bar*: lit from above with a lower edge (`topBarFaceTop`, `topBarFaceBottom`, `topBarEdge`, `topBarEdgeShade`). *HP bars*: round ends, a sunken track and a lit fill (`hpBarRadius`, `hpTrackTop`, `hpFaceTop`, `hpFaceBottom`); the colour by HP is unchanged.
  - *Dialogs, item cards and the tutorial box*: a soft shadow (`dialogElevation` and `dialogShadow` for `GameDialog`; `panelShadowBlur`, `panelShadowDrop` and `shadow` for the others).
  - `GameTheme.shade` and `GameTheme.face` derive the lit top, shaded bottom and edge from one colour. Checked in both themes at 1024 × 768 and 930 × 430: title, New Game, shop, a dialog, spelling, showdown for three, draft, How to play. Not done (groups 2 and 3 of the review, for later if Robert wants them): tiles that travel, a draining HP bar, sparks for the winner, a glint on metal, a title entrance, a display typeface.
- **Typeface** (Robert, 6 December 2026; on the branch `depth`). The game ships its own fonts, so it looks the same in a browser, on the iPad and in an Android app. Before, it had none: the web game fetched Roboto Regular from Google's font server and thickened it for bold, and an Android app would have used the device's font.
  - *Two fonts,* chosen by Robert from seven versions tried in the real game (Zilla Slab, Bitter, Atkinson Hyperlegible and Fredoka; alone, or on tiles and titles only): **Bitter**, a slab serif, for tile letters, tile values and titles, so that tiles look like printed type; **Roboto** for everything else (running text, buttons, labels, scores), which stays as clear as before and now has a drawn bold.
  - *In the theme:* `fontFamily` (the text font), `displayFontFamily` (the second font; null = none) and `displayText` (the text size keys drawn in it: `titleText`, `headingText`, `dialogTitleText`, `tileLetter`, `tileValue`). `GameTheme.fontFor(sizeKey)` picks the font; a theme can name other fonts. The families are declared in `pubspec.yaml`; the files are in `assets/fonts/<family>/`, each with its licence (Bitter: SIL Open Font License, from the Google Fonts repository; Roboto: Apache 2.0, the files that come with Flutter). A test checks that every font a theme names ships with the game and has its licence beside it.
  - *One file for every weight:* Bitter is a variable font, so every text style also names its weight on the font's weight axis (`GameTheme.weightAxis`); Roboto's two files ignore that.
  - *Numbers that count up stay in Roboto* (the showdown's running score, coins): its digits all have one width, Bitter's do not unless asked.
  - *Rejected:* Zilla Slab (digits that hang below the line, small letters), Atkinson Hyperlegible (a slashed zero in "HP 100"), Fredoka (reads as a children's game), Bitter for all text (small text gets dense). The trial is the local branch `typeface-trial`.
  - *The star and the check mark are pictures, not text* (Robert, 6 December 2026). Neither font has ★ or ✓, and the web game fetched a symbols font from Google's font server (374 KB) the first time one was shown. The star pips on Silver and Gold tiles and the check mark on a shop letter you own are now icons from the Material Icons font, which ships with the game (`lib/ui/theme/marks.dart`; theme size `badgeIcon`). Texts say "a check mark" in words: the shop's hint is "A check mark shows a letter you already own.", and How to play and the tutorial follow. A test (`test/font_coverage_test.dart`) reads the text font's character list and fails if any text of the game uses a character the font does not have.
  - *The letter sits lower on its tile* (Robert, 6 December 2026: a Gold T's second star touched the top of the T, and the check mark clipped the top of an N). Bitter's capitals are wide at the top, and the letter stood above the middle of the tile, close to the star pips, with spare room above the value. `tileLetterLift` is now -0.03 (was 0.06; a negative lift moves the letter below the middle), which leaves about the same gap above the letter as below it. The check mark is a little smaller and closer to the tile's corner (`ownedBadge` 0.26, was 0.3; `ownedBadgeInset` 0.05, was 0.1), still clear of the next letter's price. Checked with T, W, M, N, J and I as Silver and Gold tiles at Bag size and hand size.
  - *Still from Google on the web:* only the drawing engine (CanvasKit). A player's name in a script neither font has (Roboto and Bitter cover Latin, Greek and Cyrillic) would still fetch a font for it.
- **Name length** (Robert, 6 December 2026: a very long name broke the screens). A player's name has at most 12 characters (`maxNameLength` in `assets/config/app.json`, `GameAssets.maxNameLength`; 0 = no limit): the New Game screen's name boxes stop taking letters at the limit, and a longer name saved before is cut when the screen opens and when the game starts. Twelve fits a long first name ("Christopher") and every place that shows a name: the top bar, "Pass to", the showdown's name column, the draft's lines and the game-over table. A game already in progress keeps its names.
- **Resume safety:** a game resumed in the middle of a turn shows the "Pass to …" curtain first, so the other player never sees a hand.
- **Three players' screens** (Robert, 6 December 2026; rules in 3.33; on the branch `three-players`). A two-player game looks as it did, apart from the New game screen and a few neutral words in How to play.
  - *New Game:* two choices side by side, "Players 2 3" (from 2 to `maxPlayers`; keys `players-N`) and "Computer players 0 1 2" (from 0 to one fewer than the players, so at least one is a person; keys `computers-N`), in place of the two long buttons "Two players" and "Against the computer". One name box for each person, side by side (label "Your name" for one person alone, else "Player 1", "Player 2", "Player 3"); the difficulty row shows when the computer plays. **Two computer players** (Robert, 6 December 2026: "would it be possible to play against 2 bots?") share the one difficulty and have different names and shop styles (`NewGameScreen.computerNames`); a level for each would need a second row. The computer's players take the last seats. The choices are saved under `type_foundry.players` and `type_foundry.computers` (an older save says only whether the computer played: that is one). The whole screen fits a phone with every choice open. The bar that fills while the computer "thinks" starts again for each computer player in a row, on its turn and in the draft (a key on `BotThinking`).
  - *"Pass to …":* shown before a person's turn whenever more than one person plays (`GameController.passesDevice`), so also with two people and the computer. With one person there is still none.
  - *Top bar:* three names and HP bars. The last-word lines show only with two players (Robert: "I never look at that"; three bars leave no room on an iPad).
  - *Showdown:* one row for each word in the order played, on smaller tiles with smaller scores and closer rows (theme `showdownTileThree` 0.6, `bigNumberThree` 0.42, `showdownRowGapThree` 0.1: the score's line sets a row's height), so that three words, the result, a big-win line, the HP bars and the button fit a phone (930 × 327). Every player with the best word is highlighted. The result says who has the best word and what each of the others loses: "Emma has the best word. Robert loses 5 HP and Bot Kai loses 1 HP." (`Strings.roundResult`; "Emma and Sam have the best word. Robert loses 5 HP."; all scores equal: "Tie. Nobody loses HP."). Each loser's bar drops by that player's own damage with its own "−N", all at once with one sound. Then the big wins, all at once: a label on each bar that has one, and one line. One big win has the line of the two-player game ("Crushing win: at least 5 times as many points. Robert loses 9 extra HP."); two have a short sentence each on the same line ("Crushing win: Robert loses 9 extra HP. Big win: Bot Kai loses 3 extra HP.", `Strings.bigWinShort`) and labels of the smallest size, or the labels of bars side by side would run into each other. The pause before them is the biggest win's. A bar without a big win shakes once only.
  - *Draft:* the first line names the order, "Kai picks first (least HP), then Ann, then Bob." (`Strings.draftFirst` with `then`); after a pick, "Kai took Double Strike. Ann, pick one." names whoever picked last.
  - *Game over:* "Emma wins!", or "Ann and Bob share the win!" for equal HP (`Strings.shareWin`); with three players a line under it gives what everyone has left, the most first ("HP left: Emma 20, Bot Kai 11, Robert 0"); the table highlights each round's best word or words.
  - *How to play:* "A round", "Starting tiles", "Coins" and "The shared supply of letters" say "every player" or "all players" in place of "both players"; "Players" and "Computer players" replace "Two players" and "Playing alone"; "Three players" (Basics) says how the game ends, "Losing HP with three players" (Words and HP; `Strings.threePlayersHpRule`) who loses how much, with every number from the tuning, and "Getting items" who picks first; the round table has a note for second place. With `maxPlayers` 2 none of this shows. The title's line is "A battle of words and mettle" (Robert, 6 December 2026: battle is a better word than duel for three, and he wanted a play on mettle and metal, which fits tiles forged into Silver and Gold; he chose it from five ideas, among them "Forge your words. Test your mettle." It was "A word duel for two", which the two-player game on `main` still has). How to play's first sentence says "a word battle for two or three players".
  - Checked in the browser pane at 930 × 327 and 1024 × 768 with planted games: New game with every choice, a showdown with two losers and a crushing win over each, one with two players tied for the best word (nine-letter words), "Pass to" with three bars, the draft after the computer's pick, a knockout and the game-over screen. A game of one person against two computer players was played in the pane: each computer player's turn shows in order, then the showdown. Tests: five in `test/widget_test.dart` ("three players…", "showdown for three…", "draft for three…") and the group "three players" in `test/strings_test.dart`.
- **Dialogs** (Robert, December 2026: the Sell question, and the Put into play question of the time, covered almost the whole screen): every question the game asks (Sell, Buy an item, Attach, Pass, Keep playing, and which letter to play a tile as) is a `GameDialog` (`widgets/confirm_dialog.dart`), sized like the tutorial's text box: theme sizes `dialogWidth` 5.0, `dialogTitleText` 0.28 (bold) and `dialogText` 0.23, with its buttons on the right. The panels shown over a dimmed screen are `GameDialog`s too: Remove a starting tile (`StarterPicker`, wider when the row of starters needs it) and See my tiles on the draft screen (`TilesPanel`); both use the `panelTile` tile size. **Item cards** (hover or hold; `ItemPeekCard`) follow the dialogs since December 2026 (Robert: check their padding, text size and overall size against the rest): the dialogs' padding (`padding`), corners (`panelRadius`), text size (`dialogText` for the item's name and text, `dialogTitleText` for a tile's name) and greatest width (`dialogWidth`; a card with little text is narrower). Before, the card had its own smaller sizes (width 3.6, padding 0.15, text 0.22), and Mirror's text took six lines; it now takes four. Only the purple edge and the smaller rule line (`peekNote`, 3.6) are the card's own.
- **Name boxes on the New game screen** (Robert, 6 December 2026): the text box used the toolkit's own padding, which is in fixed pixels, so on a large PC window the name sat close to the box's left edge, and on a phone the box was twice as high as a button and pushed Start off the screen. Its padding is now in tile units (theme sizes `textFieldPadX` 0.28 and `textFieldPadY` 0.16, with `isDense`), which makes the box about as high as a button at every screen size. The level's note under the difficulty buttons is no wider than the text column (`contentWidth`), and level 5's note lost its second sentence ("Always finds the best word and shops like an expert."), so every note fits one line. Checked at 930 × 327 (Robert's phone, with a game in progress: everything down to Start is in view) and at 1280 × 800 in both looks.
- **Buttons** (Robert, December 2026: first the shop's buttons in proportion with the row labels (Shop, Bag and Items now), then that look for every button and dialog): every `GameButton` is one size, theme sizes `buttonHeight` 0.55 (was 0.7), `buttonPadding` 0.2 (was 0.35) and `buttonText` 0.24 (was 0.28; the same as the row labels). Widths: the shop's column `shopButtonWidth` 2.7 (was 3.2), the title menu `menuButtonWidth` 3.0 (was 3.6); other buttons fit their label. The separate small (tutorial and dialogs) and shop sizes are gone.
- **Tiles respond on touch-down** (`Listener.onPointerDown`), not on tap: instant, and fast tapping never drops a tile.
- **Saves** live in `shared_preferences` (browser storage on the web). The save includes the tuning the game started with; `GameState.saveVersion` drops incompatible saves. A save from before the bench was removed still loads: its bench tiles go on top of the bag (`PlayerState.fromJson`).
- **Tiles:** starters are light grey with a darker edge (Robert, M3: easy to tell from bought tiles). Each mark has its own corner (Robert, after M3: less crowding): star pips top-left, the letter a little above centre, item slots bottom-left as small squares (the item's picture, or an outline for a free slot), value bottom-right. Showdown tiles hide the slot squares (wide boosted values need the room). Shop offers show their slot square since December 2026 (Robert: testers saw slots only after buying), and the ✓ owned badge moved to the top-right corner to make room. A tile with items shows a card listing them (picture, name, text) on mouse hover, or while pressed and held on a touch screen. On touch, a tile with items acts when the finger lifts (so a hold can peek without tapping); other tiles still act on touch-down (`widgets/peek.dart`). Hold time: theme `peekHold`. Item definitions reach widgets through `ItemBook` (an InheritedWidget set in `main.dart`).
- **Items as tiles** (Robert, after M3): an unattached item is a small purple square with a white picture, no text (`widgets/item_tile.dart`). Hover or hold shows its name and effect. An item in the Items row shows its card below it (else beside it, else above), so the card does not cover the tiles above the row that the item can be attached to (December 2026). All item cards go in an `Overlay` above the tutorial layer (`main.dart`), so the tutorial's dimming never covers them. Item tray: an Items row in the shop (with a "None yet" note before the first draft) and under the hand while spelling (only when not empty).
- **Draft screen** (shared, after the showdown): item tiles face up, each with its name underneath; tapping one chooses it and shows what it does, then Take. Says who picks first and why, then what the first player took.
- **My Tiles panel** (plan, M3): covered by the shop's Bag row plus the Items row, which together show every owned tile and item; no separate panel.
- **Shop screen:** tap a shop letter to buy it (price sticker on its top-left corner; a green ✓ inside the top-right corner if you already own a shop tile of that letter (bottom-left until the item slot was shown there); dimmed if unaffordable; highlighted if it would forge a Silver). Four rows: Shop, Bag, Drawn, Items. The Bag and Drawn rows together show every tile you own (starters included, each row A–Z): Bag the tiles still to draw, with "N of M tiles left" under its name, Drawn the tiles already drawn; a thin line (`divider`, `dividerLine`, `dividerGap`) parts them, and none is dimmed (3.4; tile size `bagTile`); starters there don't respond to taps. Tap one of your own tiles in either row to select it (the message line says whether it sells for full or half price), then Sell (the button shows the refund), which asks Cancel / confirm first (`widgets/confirm_dialog.dart`, also used by Pass). Buttons: Reroll, Lock shop, Sell, Draw, `tileGap` 0.12 apart; the coin total stands `shopCoinsGap` 0.25 above Reroll and Draw `shopDrawGap` 0.55 below Sell (were `tileGap` 0.12 and `sectionGap` 0.3; Robert, December 2026: set them apart a little, there is room on the right). One message line at the top explains the last action or gives a hint (under last round's income line, 3.5). Below it, a gap of `shopMessageGap` 0.5 (was the general `padding` 0.25; Robert, December 2026: the line sat too close to the price coins, which stick out above the shop's letters). The coin total and the buttons on the right start level with the tops of the price coins, not of the letters (Robert, December 2026: more balanced). The Bag row's count ("8 of 8 tiles left") sits `rowNoteGap` 0.1 below the row's name, its two lines at `rowNoteLineHeight` 1.05 (a multiple of the text size; Robert, December 2026: the name and the count looked too close, the count's own lines too far apart). The text of an empty row uses the same close lines (Robert, December 2026: the empty Bag row's two lines were too far apart). Draw tiles (under the right-hand buttons since M3, to save height) ends the shop. **Row names are centred on the row's first line** (Robert, December 2026: "None yet." sat a little below Drawn, and the Items row's "None yet. You pick one after rounds …" a good bit above Items): each row's name is centred on the middle of the row's first line, a line of tiles or the text of an empty row (`widgets/labelled_row.dart`: `LabelledRow`, `EmptyRowText`). Before, the names of the Bag, Drawn and Items rows sat at the top of the row, so they were above the middle of their tiles too (about 6 points for Bag and Drawn, 14 for Items on an iPad). An empty Drawn or Items row is as high as a line of Bag tiles (`bagTile`), so the Drawn row keeps its place when the first tile arrives; the Items row grows to an item's height when one arrives (it was an item's height while empty for a day, but that made a full shop too tall).
- **A gap under the top bar** (Robert, December 2026: a full shop, with an empty bag, two lines of drawn tiles and the income line, touched the top bar on a wide, short screen): the shop, spelling and draft screens keep `padding` (0.25) between the top bar and their first line. Their content is centred in the space below the bar and scrolls when taller; before, it started right at the bar when it filled the space. `test/widget_test.dart` checks a full shop at 937 × 520. See my tiles lines its rows up the same way.
- **HP bars** (Robert, December 2026): green, then yellow at half the starting HP or less, then red at a quarter or less (theme colours `hp`, `hpWarn`, `hpDanger`; thresholds `hpWarnAt`, `hpDangerAt` as fractions of the starting HP). The colour follows the bar. Lost HP stays pale for a moment, then drains ("Moments", below).
- **Spelling screen:** the word row has one place for each tile in the hand (Robert, December 2026: it had one more than the tile draw since M1, left from when a Magnet could add a tile, so 6 places for 5 tiles). A Swap a tile button appears when Blotter gave swaps; tap it, then a hand tile. Under a valid word's score, a smaller line says how the score is worked out (3.6); the line keeps its place when empty, so the hand does not move. **Typing** (Robert, December 2026: for players on a computer; only because Flutter supports it directly): with a keyboard, a letter key adds the first tile in the hand, left to right, that shows the letter (else one an item lets play as it), and Backspace takes back the word's last tile (held down, it repeats). Enter plays the word if it is valid, as Play word does (Robert, December 2026); it does nothing otherwise, and nothing on the next screen. A `Focus` round the screen gets the keys (`TurnScreen._onKey`, `GameController.typeLetter`, `takeBackLast` and `playIfValid`). Keys with Ctrl, Alt or Cmd are left to the browser; letters and Backspace do nothing while swapping a tile or attaching an item, and no key acts while a question is open. In the tutorial a key acts only where a tap would: letters and Backspace while the step points at the tiles (`spell.area`), Enter while it points at Play word (`spell.play` or `spell.buttons`), never while a step waits for Next; any key during a hidden step. **Enter on the showdown** (Robert, December 2026) does what Next round (or See result) does, once that button shows; while the words are still being scored it does nothing, so the Enter that played a word cannot skip the reveal. Shared helpers: `widgets/keys.dart` (`modifierHeld`, `isEnterPress`) and `TutorialLayer.keyAllowed`. Touch is unchanged, and no on-screen keyboard opens on the iPad. How to play's "Spelling your word" says so in one line.
- **Rearranging the hand** (Robert, 6 December 2026: to put an "ER" at the end of the hand while looking for a word; Shuffle alone could not do it). A hand tile can be dragged along the hand to another place (`widgets/hand_row.dart`, `HandRow`): it follows the finger or mouse along the row, a little larger and over the other tiles (theme `dragScale` 1.08), never leaving the row; the tiles it passes move one place over to make room (`handShift` 120 ms), and it settles into the place it is over when let go. Empty places (tiles now in the word) move like tiles. Only the hand's order changes (`GameController.moveHandTile`, the same `handOrder` Shuffle changes; not saved with the game, and the word row cannot be rearranged). Typing takes tiles in the hand's new order. No dragging while a tap means something else: with an item picked for attaching, or while swapping a tile.
  - **Taps stay instant** (Robert's condition for the tiles that travel: nothing may hold up fast tapping or typing). A hand tile used to act the moment a finger touched it; a tile that can be dragged cannot, because the touch may be the start of a drag. So a hand tile now acts when the finger or mouse button lifts, or sooner: the moment another finger touches the screen anywhere, so two fingers tapping in turn keep their order (`PeekTouch` with a `TileDrag`; a global pointer route sees the other finger). No tap is ever dropped or delayed by a timer. A press becomes a drag only once it has moved more than `dragSlop` (0.3 of a tile), so a finger that slips a little still taps. Word tiles, shop tiles and items act as before. A tile with an item: a short tap plays it, holding still shows its card (and then neither taps nor drags), moving before that drags it.
  - Tests: the drag, the room made, both directions and both ends; two fingers, a slipping finger, a finger held while another taps; a tile typed into the word in the middle of its drag; a tile with an item. Checked in the browser pane with a mouse; not on the iPad.
  - How to play ("Spelling your word") and the tutorial's Shuffle step each say it in one sentence.
- **Showdown** shows each player's income under the result. Tiles show the letter played and, once lit, the value they scored with items; the column after the word shows word bonuses and multipliers ("+2 ×1.5"); a line under the word says what the items did (Lucky hits, coins, next-turn effects). Tile-level item steps are in the breakdown but are not revealed one by one: the tile lights with its final value. It waits for Next round. **After the reveal, tapping a tile explains it** (Robert, December 2026), under the result: "Silver E scored 12" / "letter 2 × 3 for Silver = 6, Double Strike ×2, = 12", plus what its items did to the word ("Capital: word ×1.5") and a Lucky that missed. Only the tapped tile stays highlighted; hover or hold still shows the item card.
- **Animations** (M5, `lib/ui/widgets/motion.dart`): `Appear` (flip, pop or fade in once, optionally staggered), `Bump` (swell or shake when a value changes), `Burst` (the flare of a forged tile), `FloatUp` (rising "+points"), `AfterFirstFrame` (skip entrances for what is already there when a screen opens). Where they are used:
  - Title: the title tiles drop in one by one (they turned over until "Moments", below). Some are white starting tiles (in Forgeword the two O's and the D; in LexiCast they were E, A and T. Robert, December 2026: more variety, and no two tiles of one colour side by side; `Strings.titleStarterLetters`, kept next to the title so a rename changes both; `test/strings_test.dart` checks the neighbours). The others show their letter's rarity colour and value.
  - Every screen change in a game fades in from the table. Only the new screen is drawn, so the next player never glimpses the last one's tiles.
  - Shop: offers turn over left to right on every refill and reroll. A bought tile flies from the shop to the Bag row ("Moments", below; it popped in before), a forged tile flares (gold glow and swell), and the coin count bumps.
  - Spelling: the hand is dealt in one by one; Shuffle deals it again; a tile placed in the word or returned flies there ("Moments", below; it popped before).
  - Showdown cascade: each tile swells as it lights and its points float up off it; bonuses and multipliers bump in; the running total bumps (it keeps to one line of fixed height: a long one, such as a half point like 106.5 before the total rounds it, shrinks to fit the score column instead of wrapping and pushing the screen down); a pause separates the two words and the result; the loser's HP bar shakes while "−damage" floats up and the bar drains. **The round's damage and a big win's extra damage show apart** (Robert, 5 December 2026: it should be obvious which damage is the round's and which is the bonus). First the result says "Player 2 wins the round. Player 1 loses 6 HP." and the bar drops by the round's damage with "−6" rising off its right end. After a pause (`bonusDamagePause` in the theme, long enough for the first drop to finish) a second line appears under the result in the danger colour, "Big win: at least 3 times as many points. Player 1 loses 6 extra HP.", and the bar shakes and drops again with "Big win −3" rising from above it and the damage sound a second time. The line's room is kept from the start, so nothing moves. Next round (and Enter, and tapping a tile) wait for the second drop. Without a big win there is one drop, as before. After a skip both labels rise at once and both lines show. The tier named is `Tuning.marginTierFor`. **The bigger the win, the bigger the second hit** (Robert, 6 December 2026): the label and the line name the win ("Huge win −6", "Crushing win −9"), and by its level (`Tuning.marginLevelFor`: 1 big, 2 huge, 3 crushing) the pause before it is longer (`bonusDamagePause`, `bonusDamagePause2`, `bonusDamagePause3`: 1, 1.2, 1.5 s), the label is larger (`bigWinLabelScale…`: 1, 1.25, 1.5 times the body text) and the bar's shake and the line's swell are stronger (`bigWinForce…`: 1, 1.5, 2.2; `Bump.strength`). A theme gives a number per level under the key with the level added (`GameTheme.levelSize`, `levelDuration`; a level without a number uses the one below). The label starts above the bar and centred on it, since a large one is wider than the bar; the round's "−6" still rises off the bar's right end. Tap still skips to the end. A tile tapped afterwards bumps.
  - **One result line** (Robert, 7 December 2026: the second line was awkward, "a lot of words to communicate what happened"; he chose this from four ideas). The big win no longer has a line of its own under the result. With the bar's second drop the result's line itself changes, in the same colour, with a swell by the win's level: "Ann wins the round. Bob loses 7 HP." becomes "Crushing win for Ann. Bob loses 7 + 9 HP." (`Strings.roundBigWin`); with three players "Ann has the best word. Bob loses 2 + 6 HP and Kai loses 5 HP." (`Strings.roundResult` with `extras`; the labels on the bars name each win). The sum matches the bar's two drops. Both lines keep their room (a `Stack`), so nothing moves if long names need a second row. **The reason is behind a tap:** each sum is underlined as a link is (`Strings.hpSum`), and a tap anywhere on the line shows, where a tapped tile's score shows: "Crushing win: Bob loses 9 extra HP." and under it "A crushing win is a score at least 5 times the loser's score." (`bigWinShort`, `bigWinReason`), with "A pass counts as 3 points." when the loser passed; two different wins in one round have a reason line each. A tap on a tile shows that tile again. The label that rises off the HP bar ("Crushing win −9") is unchanged; it fades, so it cannot be the thing to tap. How to play's "Big, huge and crushing wins" ends "After the showdown, tap the result of such a win to see why." Not chosen: a second line with the reason only, and a mark beside the winner's score.
  - **"Nice" at 69 points** (Robert, 7 December 2026). When a word ends on exactly 69 points, the word "Nice" rises and fades once beside its score, as the big win's label does off an HP bar (`FloatUp`; bold body text in the big win label's red, theme `danger`: Robert, 7 December 2026, so that it stands out; it was the gold of the tile points for an hour). Only for the final score, not for a running total that passes 69. The score and its word are `Strings.scoreCheers` (a map, so another score can have a word). It starts on the left of the score, a small gap away (theme size `scoreCheerGap` 0.15), where the score column is empty: straight above the score it rose through the score of the row above (tried first). It changes no layout and has no sound.
  - Draft: the chosen item bumps. Game over: the winner's line pops in, with a burst of sparks ("Moments", below).
  - **Remove a starter** (Robert, December 2026; `widgets/starter_picker.dart`): after a Gold's reveal, a panel over the dimmed shop: "Remove a starting tile?", a line on why, the player's starters A–Z, then Keep them all and Remove (disabled until a starter is picked; then "Remove E"). The shop's message line then says "Starting tile E is out of the game." Panel width: theme size `starterPickerWidth` (room for all eight starters in a row).
  - **Forge reveal** (Robert, December 2026; `widgets/upgrade_reveal.dart`): when a person's buy makes a Silver or Gold, the screen dims and a large copy of the tile appears in the middle, turns over into its new star with a glow and a swell, under "Forged!" ("Match 3!" until the wording change) and its name ("Silver A"), with "Your tile draw increases from 6 to 7 tiles" when it does. A Lead → Silver → Gold chain shows both steps. The tile fades in, turns and glows (theme durations `upgradeFade`, `upgradeTurn`, `upgradeHold`: about a second and a half per step), then the reveal **stays until a tap anywhere**, with "Tap anywhere to continue" at its foot; a tap while the tile is still turning shows the end at once, and the next tap closes it (Robert, December 2026: it used to fade by itself after about a second and a half per step, too soon to read that the tile draw grows). On a short screen it shrinks to fit (it overflowed a 937 × 520 browser by a few points). Under a Gold, the line says "Next, you may remove one of your starting tiles" (Robert, December 2026), as the shop then asks which (3.4). A Gold never grows the tile draw (its letter counted from its first Silver). In a chain the line shows only under the Gold. The computer's forged tiles are not shown (its turn is private).
  - The wrappers keep one widget structure for their whole life, so the animated widget is never rebuilt from scratch (that once restarted the showdown).
- **Moments** (Robert, 6 December 2026: "the last set of UI enhancements I'd like to explore"; on the branch `depth`). Six small effects for the game's moments. Each plays once and ends (nothing repeats), changes no layout and no text, and has every amount, colour and duration in the theme, in both looks (a duration of 0 switches an effect off). Code: `lib/ui/widgets/effects.dart` (`Glint`, `Sparks`), `travel.dart` (`TravelScope`, `Travel`), `Entrance.drop` in `motion.dart`, `ForgeGlow` in `table_background.dart`, `hp_bar.dart`.
  - **Lost HP drains.** When HP is lost, the number and the bar's fill drop at once, and the lost part stays behind in a pale colour (`hpLost`) for a moment (`hpLostHold` 350 ms), then drains away (`hpBar` 500 ms, was 700 for the whole drop), so the size of a hit is easy to see. Both are over before a big win's second drop (`bonusDamagePause`, 1 s or more); a second hit while the first still shows makes one pale part for both.
  - **Sparks** behind the winner's name on the game-over screen: `sparkCount` 18 short streaks in the highlight colour and a paler one (`spark`) fly out from the name's edge, sink a little and fade (`sparks` 900 ms; sizes `sparkDistance`, `sparkFall`, `sparkSize`, `sparkLength`).
  - **A shine along the winning word** in the showdown, when the result shows: a band of light (`glint`, a white at 60% so the letter stays readable under it; `glintWidth`) crosses each tile, one after another (`glint` 450 ms, `glintStagger` 70 ms). Not on a tie.
  - **A glint on Silver and Gold tiles** as the hand is dealt on the spelling screen: the same band, once, after the tile has turned over. Not when a tile comes back from the word, not on Shuffle, and not in the shop's rows (it would play again on every visit).
  - **The title tiles drop in** one by one (`Entrance.drop`: a fall from `dropHeight` 0.6 that speeds up, then one small rebound of `dropBounce` 0.12 of that height; `drop` 420 ms, `dropLandAt` 0.6 of it), over **a warm glow** low on the screen that suggests a forge (`ForgeGlow`: colour `forgeGlow`, sizes `forgeGlowRadius`, `forgeGlowY`; it does not move, and it is strongest at the bottom edge and faint by the height of the buttons, whose texts stay clear).
  - **Tiles that travel** (Robert's worry: "the animation could easily get in the way if someone is clicking fast or typing on a keyboard very fast. If this does create a problem, let's not implement that specific suggestion"). A tile tapped or typed flies between the hand and the word, and a bought letter flies from the shop to the Bag row (`travel` 150 ms, quick off the mark). **It cannot hold up input, by how it is built:** the game changes at once, as before, and the tile is in its new place and can be tapped there from the first frame; what flies is a picture of it, drawn on top of the screen, that takes no taps. Until the picture lands the real tile is unseen, and on the spelling screen its place shows as an empty place. A tile sent back while its picture is still in the air turns round from where the picture is; a picture follows its place if the row shifts. `TravelScope` (one per screen, new each turn) remembers where each tile id was last seen and in which row; `Travel` wraps a tile, names its row, and falls back to the old entrance when the tile was not seen in another row (the deal, Shuffle, a forged tile). Checked: tests that send three keys before a single frame is drawn, Backspace and a letter one frame apart, Enter while pictures are in the air, and a tap on a tile's place mid-flight; and in the browser with the flight slowed to 4 seconds, four keys in one instant (the score line updated at once) and Backspace mid-flight. If Robert finds it distracting on the iPad, `"travel": 0` in the theme switches it off (tiles pop as before), and the commit can be reverted on its own.
  - Not checked on the real iPad yet. To see an effect in the browser pane, lengthen its duration in the theme for the check (and put it back).
- **Sound** (M5, `lib/ui/sound/`): the `audioplayers` package (Robert, M5), one player per effect, loaded at start and kept after playing. Browsers allow sound only after a tap, so every tap primes any effect not yet played (silently), which lets the showdown's timed sounds play on iPad Safari. Effects: tile pick and drop, shuffle and draw, turn start, buy, sell, reroll, lock, forge, attach, refusal, lock in, pass, tile score tick, word bonus chime, damage, draft pick, game over. All but the showdown's are played by `GameController` with the action. Files: Kenney's CC0 packs "Casino Audio" and "Interface Sounds" (Robert approved the download, M5), converted to 16-bit mono WAV (OGG does not play in older iPad Safari). The forge sound is a hammer on metal (Robert, 6 December 2026: a blacksmith's sound in place of the chime): `forge-hammer.wav`, one bright strike played twice, half a second from the start of the first to the start of the second, 0.8 s in all. Robert chose it by ear from six mixes and then three spacings (0.5, 0.7, 0.9 s); strikes 0.16–0.22 s apart sounded too close together to be real, and deeper, bell-like strikes were not wanted. Each strike is `impactMetal_light_003` with `impactMetal_medium_003` at 0.6 of its loudness, from Kenney's CC0 pack "Impact Sounds" (Robert approved the download). The pack is OGG and this PC has no audio converter: the files were decoded and mixed in the browser pane (Web Audio) by a temporary local page, not kept in the code. Credits in `assets/sounds/CREDITS.txt`. Not yet heard on the real iPad.
- **Bots** live in `lib/engine/bot.dart` (pure Dart, shared by both tools and the tests) with the anagram index in `lib/engine/word_finder.dart`. The damage formula is `Tuning.damage`, so the simulator replays games at any HP with the same rule as the engine. Shop styles since December 2026 also include **collector**: balanced, but while its hand can still grow it buys more copies only of letters it owns that are not Silver yet, and up to 2 new letters a turn. When a bot may remove a starter (3.14) it removes the one whose letter it has the most tiles of, then the one listed last in `starters` (a consonant).
- **Word list** (December 2026): `assets/words/words.txt` holds the ENABLE words of 3 to 10 letters (public domain, from norvig.com/ngrams/enable1.txt; 125,445 words), grouped by `#tier N` lines from most to least common using the SCOWL size of each word (SCOWL 2020.12.07, `english-words.N` and `american-words.N`; tier 100 = not in SCOWL). Share of the list by tier: 10–35 everyday words 27%, up to 50 40%, up to 60 47%, up to 70 63%, 80 (mostly words only word games use, like "zax" or "trioses") 97%, 100 the rest. `tool/word_tiers.dart` rebuilds it from the two downloads; SCOWL's copyright notice is kept in `assets/words/SCOWL-Copyright.txt`. Every word in the file is accepted when spelling. A computer player's `vocabulary` is the share of the list it knows, most common first: 0.4 knows every everyday word and none of the word-game-only ones. Within a tier, which words it knows is fixed per player (a hash of the word and its seed).
- **Whole-game simulator:** `dart run tool/simulate.dart [--games N] [--seed S] [--skill casual|strong|perfect|weak|v,s] [--hp 60-140] [--quick] [--tuning path] [--set key=value]`. About 2 minutes for the default run (bigger hands since December 2026; `dart compile exe` first for repeated runs). Prints game length, the HP sweep, margins, words by stage (with the starters' share of letters played), Silvers and Golds, different letters bought, hand size by stage, win rates by policy, letter and item, and skill gaps. `--levels [file]` instead plays each computer-opponent level (bots.json or the file given) against weak, casual, strong and perfect reference bots and the next level up (`--games` per cell; 300 takes about 5 minutes).
- **Publishing** (Robert's go-ahead, after the computer opponent): GitHub Pages from the `gh-pages` branch of `rlwoolz/type-foundry`, at https://rlwoolz.github.io/type-foundry/. `tool/deploy.ps1` builds the web app for that sub-path and force-pushes the build as the branch's only commit (refuses with uncommitted changes). The source is on `main`. Home Screen icons (`web/icons/`, `web/favicon.png`) are an "L" tile on the green table in the Plain theme's colours (a "T" until the rename).
- **Item values:** `dart run tool/item_value.dart [--games N] [--seed S] [--skill …] [--tuning path] [--set key=value] [--items path] [--item id.param=value]` (December 2026). Two patient bots with the best drafts; prints coins spent on letters, rerolls and items, the points each brought, points per coin, and per item its points per holder, per coin and per play. `--item serif.amount=1` changes one item's number for the run. Results in 3.21. About 1 minute. `--letters` reports each shop letter instead (the simulator's field of every shop style, random drafts): who bought it, copies, Silvers and Golds, how often it was played when drawn, and its points per play, per draw and per coin, with one line per price tier; then the same figures in the same rounds for every letter (from round 7, plain tiles and every tile) and each tier stage by stage. Results in 3.27. About 1 minute for 1,000 games.
- **Shop simulator:** `dart run tool/shop_odds.dart [--games N] [--rounds R] [--seed S] [--tuning path] [--set key=value]`. `--set` takes a dotted path into tuning.json and a JSON value (e.g. `--set rarities.0.poolCopies=10`). In PowerShell, pass list or object values through a `--tuning` file instead: PowerShell 5.1 strips the inner quotes.

