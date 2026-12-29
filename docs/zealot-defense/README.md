# Teardown: Zealot Defense RE (StarCraft II Arcade)

Read from the map's own files, pulled out of the local Battle.net cache (`C:\ProgramData\Blizzard Entertainment\Battle.net\Cache\b7\6e\b76e10a2…s2ma`, the most recent "Zealot Defense RE" version, patch notes up to 2026-02-27). This is not a decompile: the author wrote the whole game as hand-written Galaxy script, so `source/MapScript.galaxy` is effectively their source, with Korean comments. Line numbers below refer to that file.

These are reference notes for design and balance. Pixel Bonk's units, rules and art are our own.

- `data/`: tables exported from the map (CSV, opens in Excel). Tracked in git.
- `source/`: the author's script, game data XML and English strings. **Git-ignored** (it's someone else's map), so it only exists on this machine. Regenerate it from the extracted map in `Documents\StarCraft II\Maps\Extracted\ZealotDefenseRE_latest.SC2Map`.

## The game in one paragraph

Co-op defense for up to 6 players, **6 rounds**. Each player holds a lane in front of a shared "LifeBuilding"; lose it and the game is lost. Every round starts with a **preparation phase** (120/120/140/140/160/160 s) in which you get a fixed budget and spend it on **random draws** that drop a bundle of units onto your lane. Then the round runs: Zealots (or another chosen enemy type) pour down the lanes in spawn ticks until the round's quota is spent and the board is clear. Survive round 6 and you win. There's no in-round building economy: **power comes entirely from what you draw and where you place it.**

## Round loop (`cf_setRoundPreparation` 27226, `cf_setRoundStart` 27465)

1. Preparation: round += 1 (or += 2 in the "3 Round" add-mode). If round > 6, win (`gv_target_game_round = 6`, line 1056).
2. Enemy upgrades are set for the round (`cf_setEnemyUpgradeByRoundDifficult` 27977): from round 5 on, Zealots get **Charge** (announced with a warning), plus `EnemyRound56Upgrade`; Impossible+ gives giants Charge too; Extreme+ gives Zealots `ZealotResearchReconstruction`.
3. Resources are handed out (`cf_setResournceToPlayer` 27611), then the lane is assigned (random, chosen or chosen-once). Players draw and place units until the timer ends (15 s total in "Fast" add-mode).
4. Round start: **minerals, gas and supply are reset to 0.** Anything unspent is lost. Use it or lose it.
5. Spawning (`gt_timerRoundStartFunc` 21660): every **8 s** (7 for Banelings) one spawn tick fires, unless **380+ enemies are alive** (300 on the 6-lane map), in which case it waits. The round ends when the quota of ticks has fired and the enemies are dead.
6. Losing round 1 restarts the game once with the same settings (patch 2023-05-23, ~line 18160).

## Economy

| Round | Gas per player (random in range) | Minerals |
|---|---|---|
| 1 | 225–300 | 1 |
| 2 | 250–325 | 1 |
| 3 | 575–675 | 1 |
| 4 | 600–700 | 1 |
| 5 | 1125–1200 | 1 |
| 6 | 1150–1225 | 1 |

Minerals are 2 per round against Infested Abominations. The "Gas Up" add-mode gives +50% gas (+25% on Hell and above).

Draw prices (from the AFK auto-spender, ~line 23910):

| Draw | Price | Pool |
|---|---|---|
| General random | 1 mineral (so one per round) | 278 bundles, 271 enabled (195 Normal, 83 Hard); 3–31 units, median 10 |
| Hero random | 500 gas | 77 single heroes, 61 enabled (Nova, Tosh, Tassadar, …) |
| Special random | 1000 gas | 82 single special units, 57 enabled (Gehenna Cruiser, Tychus variants, Hyperion, …) |
| Support random | not found in the map's data (likely in the DCS_Mode dependency mod) | 53 bundles, 51 enabled; 1–12 support units (4 Medics, 2 Science Vessels, …) |

So each round is **one free-ish General bundle plus a gas decision**: two Heroes or one Special, roughly, by round 5–6. Unit gas costs in `data/unit_costs.csv` (679 units) are used by the "Gas Random" mode and the reinforcement menu, where you buy specific units by race.

## Random draws (`cf_spawnUnitGroup` 24690)

A bundle is a string like `01Lurker!01Impaler!02SiegeTank!01WarHound!01Thor!01Spectre`: 2-digit count + unit id, `!`-separated. The full list is in `data/bundles.csv`, built at map load by `cf_addUnitGroupToList` (3494) with `(enabled, group type, index, difficulty tag, string)`.

How a draw is picked, in order (each failed check rerolls):

1. Burn N random numbers first, where N = game seconds % 10 (to vary the RNG sequence).
2. Skip empty or disabled bundles.
3. Skip bundles the player **banned**. Each player has 3 ban slots, up to 30 General, 12 Hero, 10 Support or 11 Special bans, saved across games.
4. If the player turned on **"Easy random"**, skip bundles tagged **Hard**.
5. Skip bundles with Fenix Arbiter or Purifier Phoenix unless the player has reached Platinum rank.
6. If **"Prefer variety"** is on, the player has a persistent per-bundle draw count. A bundle drawn once rerolls 80% of the time, twice 92%, three times 99%. Once 95% of bundles have been drawn at least once, all counts reset.

The "Best Friend" add-mode gives every player the same draw. Versus mode gives both teams a fixed, mirrored sequence.

Other modes swap the draw: **All Random** builds a bundle from 10 typed pools (`data/all_random_pool.csv`: Basic, Upgrade, Advanced, Air tiers, Support, Building, Worker, Special). **Hit-and-Miss** (복불복) fires one of many scripted gamble outcomes (`cf_spawnUnitGroupHitAndMiss*`, 25104–26727): a super General, heroes, buildings, or even spawning enemies on you. **Gas Random** gives 800–1300 gas instead of units and opens a random race's reinforcement menu. **Mix** gives each player a random mode.

## Enemies and difficulty

- Enemy types: Zealot (default), Infested Abomination, Baneling, Zergling, Turkey (seasonal). `data/enemy_types.csv` has the Zealot variants and kill points (Aiur 3, Giant 4, Purifier 3, …).
- 9 difficulties: Easy, Normal, Hard, Very Hard, Hell, Extreme, Elite, Impossible, Void.
- `data/enemy_waves.csv` has the number of **spawn ticks** per enemy type × difficulty × round (6 players). Zealot Normal: 16/18/22/24/28/30.
- **Each tick is a pack of 30–40 units** (`cf_spawnEnemyByDifficultRoundZealot` 22188). On Normal that's 30 Zealots in rounds 1–2, then 38 Zealots + 2 Aiur Zealots. Harder difficulties swap more of the pack for elite variants and add a Giant every 3rd tick from round 5.
- Player-count scaling (`cf_setEnemyWave` 23786): ticks × 0.12 / 0.30 / 0.51 / 0.72 / 0.86 / 1.0 for 1–6 players, rounded up. A solo Normal round 1 is ceil(16 × 0.12) = 2 ticks, about 60 Zealots.

So the pressure curve is: gas roughly doubles at rounds 3 and 5 while the tick count grows ~15% per round, Charge arrives at round 5, and the alive-enemy cap (380) turns a weak lane into a slow leak rather than an instant flood.

## Units

Almost everything is a stock Blizzard campaign or co-op unit (Mengsk, Stetmann, Tal'darim, Nova and the like), with some map-specific ones (Mini Sentry, special skins, enemy variants). `data/unit_stats_map_overrides.csv` and `data/weapons_map_overrides.csv` hold only the fields **this map changes**. A blank cell means "Blizzard's default", which lives in the base game data, not in this map. Many units have per-unit script hooks: kill counters, death-spawns (transports drop units on death, 2193), primal Zerg evolution (18651), and so on.

**[unit-guide.md](unit-guide.md)** covers all 480 obtainable units: role description, attack (damage, bonus, cooldown, range), every ability with its tooltip, and what each unit can **morph into**. Morphing is a core mechanic: most stock units carry `FDTrainUnitForMorph*` buttons that turn them into variants (a Medic into a Mengsk, Mercenary or Infested Medic; a Zealot into Aiur, Purifier, Giant, Shakuras and other versions). The text is the game's own tooltips, read from the StarCraft II install and layered under the map's changes. `tools/` holds the extractor scripts (a minimal CASC reader for the install, and the guide builder).

## Meta-progression (worth noting for retention)

Across games, Battle.net "bank" files save EXP and rank (Bronze → …, 73 rank icons), a few hundred achievements, unit skins, auras and titles, ban lists, and per-player settings. Rank gates some rare bundles. EXP scales with difficulty and round reached. These systems make up a large share of the script.

## Data files

| File | Rows | What |
|---|---|---|
| `bundles.csv` | 491 | every random bundle: group, index, Normal/Hard tag, contents |
| `all_random_pool.csv` | 318 | All-Random mode pools |
| `unit_costs.csv` | 679 | mineral / gas / terrazine / supply per unit, and lift-off form |
| `enemy_waves.csv` | 36 | spawn ticks per enemy type × difficulty × round |
| `enemy_types.csv` | 12 | enemy variants and kill points |
| `random_value_units.csv` | 96 | Hit-and-Miss "random count" spawns (min, max, unit) |
| `unit_stats_map_overrides.csv` | 1432 | HP, armor, shields, speed, weapons, abilities, behaviors set by the map |
| `weapons_map_overrides.csv` | 338 | range, cooldown, damage set by the map |
| `unit_guide.csv` | 480 | spreadsheet form of unit-guide.md: HP, shields, armor, attributes, description, attacks, abilities, morphs |
