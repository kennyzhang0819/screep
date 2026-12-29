# Teardown: the reference game's numbers

> Written for the classic tower defense mode, which has been removed. Kept for reference; the files it names are gone.

Measured from two 50-wave Survival runs and one 20-wave first campaign level of The Creeps! recorded at X2 (1 frame/s HUD transcription, every purchase and payout matched to a frame). Raw per-second `sec,money,score,wave,paused` logs are in `docs/teardown/`. **read** = seen on screen; **inf** = inferred from money/score deltas.

These are reference numbers for balance and pacing. Pixel Bonk's towers, monsters, rooms and art are our own.

| Run | Map | Difficulty | Start money | Lives | Leaks | Final score |
|---|---|---|---|---|---|---|
| A "Boss Room Blitz" | beach, 12×8 tiles, 38-tile double-S path | normal | 500 | 10 | 0 | 1,272,665 |
| B "A Sticky Situation" | swamp, ~12×7.5 tiles, ~24-tile path, 2 U-loops | hard | 300 | 10 | 0 | 763,410 |
| C "Spooky Specters" (level 1, 20 waves, X1, tutorial) | graveyard, ~13×8 tiles | easy (inf) | 500 | 10 | 1 | 123,070 |

Run C confirmed the flat 12/kill, 10 per wave, no clear bonus, 80% sell, all four prop payouts and the 100/180 build and 200/270 upgrade costs. It disagreed on two things that turn out to be **per level / per difficulty**: boss cadence and HP slope (below).

## Economy (the important part)

- **Kill reward is flat: 12 coins per creep, every wave 1–50** (read). It never scales with wave.
- **Normal wave = 10 creeps = 120 coins** (inf from deltas, both runs).
- **No wave-clear bonus** (read). Next wave starts ~1 s after the last kill; waves never overlap.
- **Props are the early-game income.** Each pays coins + score once, and the tile becomes buildable (leaves a crater decal).
- **Sell = 80% of total spent** on that tower (read, 12 menus).
- Upgrades cost 2–7 waves of kill income, so money sits near 0 after every buy. Tight on purpose.
- Totals, run A: kills 8,784 (55%), bank sale 5,000 (31%), props 2,045 (13%); spent 16,095. Run B: kills ~5,700, props 2,535, optional boss 576; spent 8,870.

### Prop payouts (read)

| Size | Coins | Score | Examples |
|---|---|---|---|
| small 1×1 | 15 | 800 | starfish, gravestone |
| medium 1×1 | 45 | 1,200 | shell, small stone |
| large 1×1 (in path pockets) | 150 | 2,400–2,500 | fishhook, big rock |
| huge 2×2 / 1×2 | 400 | 15,000 | coral, big shell, tree, boulder |

Run A had 6 / 9 / 5 / 2 of those (2,045 coins); run B 7 / 4 / 3 / 3 (2,535). Props are placed so the big ones sit inside path loops, prime tower spots once cleared.

### Bank tower (run A, read)
No attack. Pays compounding interest **into itself** at each wave start, not into your coins: L1 ~2.5%, L2 ~5%, L3 7%/wave. Value is capped at **5,000** ("MAX"); selling cashes it out (sold at wave 31 for 5,000, which funded the whole late-game build). Upgrade costs: L2 400 (inf), L3 600.

## Towers

Build costs from the level-select / build menu (read). Range is radius in tiles (±0.3).

| Role (reference look) | Build | → L2 | → L3 | Range L1 → L2 | Notes |
|---|---|---|---|---|---|
| Cheap single-target jet | 100 | 200 | 335 | 2.3 → 2.8 | from L2 hits splash ~1.5 tiles (run B) |
| Slow / freeze | 180 | 270 | 275 | 1.75 | smallest range, frost splashes |
| Piercing long shots (star) | 300 | 550 | 750 | 2.5 | projectiles fly off-map |
| Returning boomerang | 300 | 550 | 750 | 3.5 → 4.0 | longest range, 1→3→4 blades |
| Chain beam (flashlight) | 600 | 700 | 900 | 2.5 → 3.0 | forks to a 2nd target; late-game carry |
| Oil can | 750 | ? | ? | ? | never built |
| Bank | (free/perk?) | 400 | 600 | — | see above |

Max level seen: L3 for all. Fire rates not measurable at 1 fps.
**Focus fire:** tapping a creep or prop marks it (red arrow); towers in range prioritize it. Used constantly on props.

## Enemies and waves

- **Leaks:** one creep = −1 life, boss = more (run C, read). A leak pays nothing and zeroes the "Defeated all creeps" and "Perfect" end bonuses.
- **Count:** normal waves 10 creeps. Boss cadence is set per level: run C (20 waves) had no boss at wave 10, only in the final wave (5 creeps + 1 boss, 84 coins). In the 50-wave runs: boss waves 10/20/30: 5 creeps + 1 boss. Wave 40: 8 + 1 big boss. Waves 45–49: 16 creeps + 4 bosses. Wave 50: ~6 bosses.
- **Rewards:** boss 84 coins, big boss 120.
- **Types:** ~5 regular creep types per map (re-skinned per theme), rotated so each wave is mostly one type; one tanky type (~2× HP), one fast (~2 tiles/s at X2), one flyer that still follows the path (run B). No splitters seen.
- **HP growth (inf from score per kill, score ∝ HP):** roughly linear in every run, but the slope is set per level/difficulty: **~7.5 × wave** on run C (easy, level 1), **~20 × wave** in the 50-wave runs (w1 ≈ 22–27, w10 ≈ 170–190, w20 ≈ 400, w30 ≈ 600, w40 ≈ 850, w49 ≈ 1,000–1,370). ≈50× from wave 1 to 50 while income stays flat, so towers must out-scale through upgrades and the bank.
- **Bosses:** score per boss 6.4k (w10), 10.7k (w20), 21k (w30), 24k (w40), 20–58k in the 45–50 rush.
- **Optional boss (run B):** a web prop holds a spider. The player presses "!" to wake it whenever they like; it roams off-path, pays 84–120 when driven off, and doesn't need to die to win. The web itself cashes for 600.
- **Pacing:** ~10–13 real seconds per wave at X2 (≈20–26 game seconds); boss waves 20–45 s. A 50-wave run is ~11–13 minutes at X2.

## Scoring

Score per kill ≈ 20 × wave (with a small per-kill combo, +3–5% each), plus fixed prop scores. End screen (run B, read): Base score + Cash bonus (10 × coins left) + Wave bonus (66,500) + Defeated all creeps (53,200) + Destroyed all obstacles (79,800) + Perfect / no leaks (150,000). End bonuses look scaled by difficulty: run C's obstacle bonus (39,600) is exactly half of run B's (79,800), wave bonus 660/wave vs 1,330/wave. Meta currency (cookies): +10 about every 5 waves (+30 pickups in run B).

## Campaign structure (run C, read)

- Level packs: "Classic" with W 0/90 and P 0/90 counters (likely 30 levels × 3 difficulties; W = wins, P = perfects), an 18-level bonus pack, locked paid packs, a shop.
- Levels unlock one by one ("New level unlocked!"). Each level lists its **available defenses**, so towers unlock across the campaign (level 1 has only the two cheapest).
- Easy / Normal / Hard per level; badges on the end screen for difficulty, all obstacles cleared, and win.
- Level 1 is a scripted tutorial: build, auto-fire, tap the big tree to clear it, upgrade, "now get strategizing".

## Maps

- Small grids (~12×8), one fixed path, spawn door and goal bed both inside the map (not at the edges).
- Very few free tiles at start (~14 on run A); ~30–40 open up as props are cleared, so **clearing order is the build order**.
- Both players clustered every tower in the middle, inside the path loops, where everything is in range.

## What this means for Pixel Bonk

1. Copy the *shape* of the economy: flat kill reward, ~linear HP growth, props as early income, 80% sell, a capped compounding bank tower. That combination is what makes it a puzzle.
2. Use our own numbers but start from these: 10 creeps/wave, 12/kill, start 300–500, tower tiers ~100/180/300/600/750, upgrades ~2× then ~1.5×.
3. Per-level knobs: wave count, HP slope, boss waves, which towers are available. Long survival levels: boss every 10, rush at the end; short early levels: boss only on the last wave. Plus an optional wake-on-demand boss as a risk/reward prop.
4. Score is for leaderboards; it can mirror this structure.
5. Campaign: unlock towers gradually, three difficulties per room that scale HP slope and score bonuses, a first room that teaches build → clear clutter → upgrade.
6. Unknowns to tune by feel: fire rates, projectile speeds, exact HP, slow strength.
