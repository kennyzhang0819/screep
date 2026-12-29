# Zealot Defense RE: the numbers, and how to carry them into Pixel Bonk

Purpose: give Pixel Bonk's squad mode the same *feel* as the original map: how many enemies come, how strong one enemy is next to one ally, how big a roll is. Sources are in this folder. `MapScript.galaxy:N` is a line in `source/MapScript.galaxy`; `GameData/X.xml:N` is a line under `source/GameData/`; `csv:N` is a row (file line) in `data/`.

Tags used on every number:

- **[map]**: read from the map's script or XML (cited).
- **[sc2]**: Blizzard default (the map leaves it blank), from standard LotV/co-op data.
- **[est]**: my estimate (no source in the map, default not certain).

## 0. Units of time and distance

- SC2 data is written at "Normal" speed. Arcade games run at **Faster = 1.4×**: 1 game-second = 0.714 real seconds, and a data speed of 2.25 is 3.15 distance/real-second. **All seconds below are real seconds** unless marked "game-s". Distances: 1 SC2 unit = 1 Pixel Bonk tile.
- The round's spawn timer runs on game time (`TriggerAddEventTimePeriodic(gt_timerRoundStart, 1.0, c_timeGame)`, MapScript.galaxy:21847). The preparation timer runs on real time (`c_timeReal`, MapScript.galaxy:23990).

## 1. Enemy waves

### 1.1 How spawning works [map]

- Each round has a quota of **spawn ticks**: `gv_enemy_wave_fix[type][difficulty][round]` (`data/enemy_waves.csv`), set in `cf_setEnemyWave` (MapScript.galaxy:23786).
- The quota scales with player count, rounded **up** (MapScript.galaxy:23838–23856): 1 player ×0.12, 2 ×0.30, 3 ×0.51, 4 ×0.72, 5 ×0.86, 6 ×1.0.
- The timer (`gt_timerRoundStartFunc`, MapScript.galaxy:21660) fires a tick when its countdown hits 0, resets it to `c_termEnemyWave = 8` (MapScript.galaxy:551) and counts down 1 per game-second. So ticks are **9 game-s apart ≈ 6.4 s real**. The README's "every 8 s" is slightly off. The first tick comes 1 game-s after the round starts.
- A tick is skipped (and the countdown still resets) while **≥ 380 enemies** are alive (`c_limitSpawnedEnemy`, MapScript.galaxy:553). Mind-controlled enemies don't count (MapScript.galaxy:21705–21713). The 6-lane map uses a cap of 300.
- One tick on the Lane map = one pack, spawned at one point (`cf_spawnEnemyByDifficultRoundZealot`, MapScript.galaxy:22188). Each enemy is teleported to `region_map_lane_spawn` and given an **attack-move to the LifeBuilding** (MapScript.galaxy:16897–16900). There is **one lane**, and it passes every player's zone in turn. That is the "string of rooms".
- The round ends when the quota is spent and no enemies are alive. Then **every unit the players own is killed**: everything except the `ControlNexus` (MapScript.galaxy:21803–21826). **Armies do not carry over between rounds.** Each round is a fresh roll. The same wipe runs on the round-1 restart (MapScript.galaxy:18148–18165).
- The base is one shared `LifeBuilding` with 1000 HP + 1000 shields, armor 2 and 10 shields/s regeneration after 10 s (GameData/UnitData.xml:13502–13514). The game is lost when it dies.

### 1.2 What a pack contains (Zealot enemy type) [map]

| Difficulty | Rounds 1–2 | Rounds 3–4 | Rounds 5–6 |
|---|---|---|---|
| Easy (22190) | 30 Zealot | 40 Zealot | 40 Zealot |
| **Normal** (22203) | **30 Zealot** | **38 Zealot + 2 Aiur** | **38 Zealot + 2 Aiur** |
| Hard (22217) | 27 Z + 3 Aiur | 35 Z + 5 Aiur | 35 Z + 5 Aiur, +1 Giant on every 3rd tick |
| Very Hard (22233) | 25 Z + 5 Aiur | 32 Z + 8 Aiur, +1 Giant per 3rd tick | 32 Z + 8 Aiur, +1 Giant per 2nd tick |
| Hell (22255) | 14 Z + 12 Aiur + 6 Purifier | 20/12/10 + 1 Giant, +1 Aiur Giant per 2nd tick | 18/12/12 + 1 Giant, + Aiur Giant per 2nd, + Giant per 3rd |

Extreme and above drop plain Zealots for Purifiers, Tal'darim, Dark Templar and giants (MapScript.galaxy:22283–22400). "Every Nth tick" counts ticks from 1 within the round (`gv_enemy_wave_count_for_divide`, reset at MapScript.galaxy:23800, incremented at 22117).

### 1.3 Round-by-round totals

Ticks: Normal 16/18/22/24/28/30, Hard 19/21/26/28/33/35 (`enemy_waves.csv`).

**Solo, Normal** (ticks = ceil(t × 0.12)):

| Round | Ticks | Per tick | Total | Mix | Spawn spread |
|---|---|---|---|---|---|
| 1 | 2 | 30 | **60** | 60 Z | 0–6.4 s |
| 2 | 3 | 30 | **90** | 90 Z | 0–13 s |
| 3 | 3 | 40 | **120** | 114 Z + 6 Aiur | 0–13 s |
| 4 | 3 | 40 | **120** | 114 Z + 6 Aiur | 0–13 s |
| 5 | 4 | 40 | **160** | 152 Z + 8 Aiur, Charge | 0–19 s |
| 6 | 4 | 40 | **160** | 152 Z + 8 Aiur, Charge | 0–19 s |

Game total: 710. The alive cap (380) never binds when solo.

**Solo, Hard:** ticks 3/3/4/4/4/5. Totals: **90** (81 Z + 9 A), **90**, **160** (140 Z + 20 A), **160**, **161** (140 Z + 20 A + 1 Giant), **201** (175 Z + 25 A + 1 Giant).

**6 players, Normal:** ticks 16/18/22/24/28/30. Totals: **480, 540, 880** (836 Z + 44 A), **960, 1120** (1064 + 56), **1200** (1140 + 60). That is 80/90/147/160/187/200 per player. Round 6 spawns for 29 × 6.4 ≈ 186 s, and the 380 cap does bind when the lane is weak.

**6 players, Hard:** 570, 630, 1040, 1120, 1331 (11 Giants), 1411 (11 Giants).

**5 players, Normal** (×0.86; the closest match to Pixel Bonk's 5-room chain, see section 6): ticks 14/16/19/21/25/26. Totals **420, 480, 760, 840, 1000, 1040**.

### 1.4 Round timing and upgrades

- Preparation: 120/120/140/140/160/160 s **real** (MapScript.galaxy:1420–1425). Minerals, gas and supply are zeroed at round start.
- Every round the enemy gets `CentrificalHooks`, which does nothing to Zealots: it only speeds two Zerg units (GameData/UpgradeData.xml:3).
- **From round 5** (`cf_setEnemyUpgradeByRoundDifficult`, MapScript.galaxy:27977), the enemy gets:
  - `Charge`. The map **zeroes Charge's passive speed bonus** (GameData/UpgradeData.xml:8–18), so it only enables the charge ability.
  - `EnemyRound56Upgrade`: **+0.5 data speed** to every Zealot type (GameData/UpgradeData.xml:1032–1059), so 2.75 data = 3.85 real.
  - A warning message is shown in round 5.
- Dark Templar run 0.5625 data slower in rounds 1–4 (GameData/UpgradeData.xml:1060).
- **No per-round HP or damage growth.** Pressure grows only through count (30→40 per pack, more ticks) and, in rounds 5–6, through speed and Charge.

## 2. Enemy unit stats

Real-time values. Data speed is in brackets. Armor 1 means each hit is reduced by 1 (on HP, not shields).

| Unit | HP / Shields | Armor | Damage | Cooldown | Range | Speed | Radius | Notes |
|---|---|---|---|---|---|---|---|---|
| **Zealot** | 100 / 50 [sc2] | 1 [sc2] | 8 × 2 [sc2; `PsiBlades`] | 0.86 s (1.2 data) [sc2] | 0.1 melee [sc2] | **3.15** (2.25) [map csv:592, UnitData.xml:12300]; R5+: 3.85 [map] | 0.5 [sc2] | Ground-only weapon [sc2]. ~18.6 DPS on 0 armor, 16.3 on armor 1. Kill points: 1. |
| Aiur Zealot | 100 / 50 [sc2] | 1 [sc2] | 18 per hit [map, `ZealotAiurWeapon`, EffectData.xml:12382] | ~0.86 s [est] | 0.1 | 3.15 (2.25) [map csv:1356] | 0.5 | Kill points 3 (`enemy_types.csv`). ~21 DPS [est]. |
| Giant Zealot | 160 / 100 [map csv:1355] | 1 [map] | 8 × 2 [map, `PsiBladesGiant`, EffectData.xml:9863–9878] | 0.86 s (1.2) [map, weapons csv:186] | 0.1 | 3.15 (2.25) [map] | 0.375 [map, UnitData.xml:24474+] (drawn large) | Has `Charge2`. Kill points 4. |
| Giant Aiur Zealot | 160 / 100 [map csv:1354] | 1 | 23 × 1 [map, weapons csv:215] | 0.86 s (1.2) [map] | 0.1 | 3.15 | 0.375 [est] | Kill points 3. |
| Purifier (Sentinel) | 100 / 50 [sc2] | 1 | 8 × 2 [sc2] | 0.86 s | 0.1 | 3.15 [map csv:1357] | 0.5 | On death becomes an **undamageable husk** with 50 shields for up to 15 s and rebuilds itself (`ZealotPurifierRevive`, BehaviorData.xml:2408, 6850) [map; exact revive delay est]. Hell+ only. |
| Tal'darim Zealot | 100 / 50 [map csv:593] | 1 | 8, **50% lifesteal** [map, EffectData.xml:6615] | 0.86 s (1.2) | 0.1 | 3.15 | 0.5 | Elite+ only. |
| Dark Templar | 40 / 80 [sc2] | 1 | 45 [sc2] | 1.21 s [sc2] | 0.1 | 3.15 in R1–4, 3.94 in R5+ [map/sc2] | 0.375 | Cloaked. Extreme+ only. |

Charge (rounds 5–6) [est, LotV co-op behaviour]: once within ~4 range of a target, the Zealot leaps or dashes onto it at roughly double speed for about 1 s, then waits a ~7–10 s cooldown. The practical effect: a 6-range ally that had ~1.9 s of free fire on an approaching Zealot gets ~1 s.

## 3. Economy

| Round | Gas per player [map, MapScript.galaxy:27648–27665] | Minerals [map, 27627–27632] |
|---|---|---|
| 1 | 225–300 | 1 |
| 2 | 250–325 | 1 |
| 3 | 575–675 | 1 |
| 4 | 600–700 | 1 |
| 5 | 1125–1200 | 1 |
| 6 | 1150–1225 | 1 |

- 2 minerals per round against Infested Abominations. "Gas Up" gives +50% gas (+25% on Hell and up; MapScript.galaxy:27671).
- Draw prices, from the `SpawnUnit` research ability (GameData/AbilData.xml:9876–9930) [map]:

| Draw | Price | What you get |
|---|---|---|
| General | 1 mineral | 1 bundle, 3–31 units (section 4) |
| Hero | 500 gas | 1 hero (61 enabled) |
| Support | 500 gas | 1–12 support units (51 enabled, mean 2.5 units) |
| Small Support | 250 gas | smaller support roll |
| Special | 1000 gas | 1 elite unit (57 enabled) |

- **"Gas Random" mode** (MapScript.galaxy:19988–20010): the mineral buys **800–1300 gas** (uniform) instead of units, and opens the reinforcement shop of one random race (Terran/Zerg/Protoss). There you buy specific units at their `unit_costs.csv` gas price: Marine 25, Hydralisk 40, Roach/Marauder 60, Reaper 70, Hellion 100, Medic 175, Thor 230, Siege Tank 325, and so on.
- Rerolls (README, `cf_spawnUnitGroup` MapScript.galaxy:24690). There is no paid reroll. A draw silently rerolls past disabled bundles, the player's bans (3 slots), Hard bundles when "Easy random" is on, and rank-gated bundles. With "Prefer variety" on, it rerolls bundles already drawn (80% after 1 draw, 92% after 2, 99% after 3). What you get is never shown in advance and there is no pick-one-of-three.
- AFK players are auto-spent: mineral → General, then Special while gas ≥ 1000, then Hero while gas ≥ 500 (MapScript.galaxy:23908–23922). This is the designer's own "default spend": **R1–2 General only, R3–4 General + 1 Hero, R5–6 General + 1 Special.**
- **What things are worth.** Pricing each General bundle at reinforcement-shop prices (`unit_costs.csv`; 249 bundles fully priced) gives a mean of **1,633 gas** (median 1,440). One General draw is worth about **3 Heroes, or 1.5 Specials, or 5–6× the round-1 gas**. The mineral draw is the backbone of a round's power. Gas adds roughly **+18% (R1–2), +40% (R3–4), +75% (R5–6)** on top.

## 4. The ally side

### 4.1 General bundles (271 enabled) [map, `bundles.csv`]

- Units per bundle: **mean 10.35, median 9, quartiles 7 / 9 / 13**, min 3, max 31. Normal-tagged bundles average 10.9 units (190 bundles), Hard-tagged 9.0 (81).
- Size histogram: 5–8 units: 113 bundles; 9–13: 103; 14–19: 42; 21+: 10.
- 217 distinct unit types, 2,806 units in total.
- Role share by unit count (my classification of the ~110 most common types; the long tail went into "other"):
  - **ranged single-target 33%**
  - **melee 17%**
  - **splash 17%**: tanks, colossi, lurkers, hellions, firebats, storms, mines
  - **support 15%**: medics, queens, sentries, infestors, scientists
  - other/odd 17%: transports, civilians, crystals, uprooted buildings, summoners
  - air 1%
- Estimated real-time power of an **average bundle**, from the per-unit numbers below: **EHP ≈ 1,500** (median 1,470, quartiles 1,100–1,800). **Single-target DPS ≈ 138**. **Effective DPS ≈ 200** with splash counted at ×2–3 (quartiles 123–256). Normal bundles: 1,616 EHP / 220 eff DPS. Hard: 1,234 / 147.
- All co-op unit upgrades and commander level 15 are granted to every player at map start (`cf_initUnitUpgradeForSkill`, MapScript.galaxy:1763ff). Real allies are therefore somewhat stronger than the base stats used here, by perhaps +20–40% [est].
- Support bundles: mean 2.5 units (4 Medics, 2 Science Vessels, 2 Oracles, 1 Arbiter, …).

### 4.2 The 30 most common bundle units

Real-time, base SC2 stats [sc2] unless a map override is noted (overrides from `unit_stats_map_overrides.csv` / `weapons_map_overrides.csv`, row in brackets). "×N" = count across all General bundles.

| Unit (×N) | HP/Sh | Arm | Damage | CD s | Range | Speed | Radius | Attr | Map overrides |
|---|---|---|---|---|---|---|---|---|---|
| Reaper ×136 | 60 | 0 | 4×2 | 0.79 | 5 | 5.25 | 0.375 | Light Bio | +Stimpack, regen (1408) |
| Siege Tank ×104 | 175 | 1 | 15 (+10 arm); sieged 40 (+30 arm), splash 0.47/0.78/1.25 | 0.74; sieged 2.14 | 7; sieged 13 | 3.15 | 0.875 | Armored Mech | – |
| Medic ×102 | 60 | 1 | heals ~12.6 HP/s | – | 4 | 3.15 | 0.375 | Bio | – |
| Marine ×90 | 45 | 0 | 6 | 0.61 | 5 | 3.15 | 0.375 | Light Bio | sight 5 (320) |
| Hydralisk ×85 | 90 | 0 | 12 | 0.59 | 5 | 3.15 | 0.625 | Light Bio | – |
| Roach ×79 | 145 | 1 | 16 | 1.43 | 4 | 3.15 | 0.625 | Armored Bio | – |
| Predator ×78 | **200** | 1 | ~15 melee splash [est] | 0.71 [map 1.0 data, w:222] | 0.1 | 3.15 | 0.625 | Mech | life 200 (1157) |
| Thor ×77 | 400 | 1 | 30×2 | 0.91 | 7 | 2.62 | 1.25 | Armored Mech Massive | – |
| Zergling ×74 | **25** | 0 | 5 | 0.50 | 0.1 | 4.13 | 0.375 | Light Bio | life 25 (1383) |
| Zealot ×65 | 100/50 | 1 | 8×2 | 0.86 | 0.1 | 3.15 | 0.5 | Light Bio | speed 2.25 (592) |
| Hellion ×60 | 90 | 0 | 8 (+6 light), line splash | 1.79 | 5 | 5.95 | 0.625 | Light Mech | – |
| Colossus ×52 | 200/150 | 1 | 10 (+5 light)×2, line splash | 1.07 | 7 | 3.15 | 1.0 | Armored Mech Massive | – |
| Marauder ×51 | 125 | 1 | 10 (+10 arm) | 1.07 | 6 | 3.15 | 0.5625 | Armored Bio | – |
| Ultralisk ×49 | 500 | 2 | 35, cleave | 0.61 | 1 | 4.13 | 1.0 | Armored Bio Massive | – |
| Infestor ×46 | **150** | 0 | fungal 30 AoE + root; spawns infested terrans | – | 9 | 3.15 | 0.75 | Armored Bio | life 150 (1346) |
| High Templar ×45 | 40/40 | 0 | storm 80 over 2.85 s, r 1.5 | energy | 9 | 2.62 | 0.375 | Light Bio Psionic | – |
| Queen (co-op) ×43 | 175 | 1 | 4×2 ground; transfuse heal | 0.71 | 5 | 3.15 | 0.875 | Bio Psionic | speed 2.25 (1351) |
| Scientist ×43 | **60** | 0 | none; places a turret, nano-repair | – | – | 3.15 | 0.375 [est] | Bio | life 60 (1399) |
| Widow Mine ×42 | 90 | 0 | 125 splash r 1.75 | **40 data** [map w:212] | **6** [map] | 3.15 | 0.5 | Light Mech | weapon (w:212) |
| Firebat ×40 | **145** | 1 | 8×2 cone [est WoL] | 1.07 [est] | 2 | 3.15 | 0.375 | Bio | life 145 (1393) |
| Archon ×38 | 10/350 | 0 | 25 (+10 bio), splash r 1 | 1.25 | 3 | 3.94 | 1.0 | Psionic Massive | – |
| Spectre ×37 | ~120 [est] | 1 | ~12 [est] | ~1.07 | 6 | 3.15 | 0.375 | Bio | pulse, obliterate (1221) |
| Lurker ×37 | 200 | 1 | 20 (+10 arm), line splash | 1.43 | 8 | (burrowed) | 0.9375 | Armored Bio | – |
| Infested Abomination ×37 | ~325 [est] | **2** | ~20 [est] | ~1.0 | 1 | 3.15 | 0.75 | Armored Bio | armor 2, banelings on death (551) |
| Ravasaur ×31 | ~100 [est] | 0 | ~12 [est] | ~1.07 | 6 | 4.13 | 0.5 | Light Bio | – |
| Immortal ×30 | 200/100 | 1 | 20 (+30 arm) | 1.04 | 6 | 3.15 | 0.625 | Armored Mech | – |
| Warhound ×29 | **280** | **4** | ~23 [est] | **0.93** [map 1.3 data] | **7** [map] | 3.15 | 0.75 | Armored Mech | life/armor (1311), weapon (w:97) |
| Void Sentry ×28 | **60/60** | 1 | 6; force push, chrono aura | 0.71 | 5 | 3.15 | 0.5 | Mech Psionic | (1368) |
| Sentry ×28 | 40/40 | 1 | 6; guardian shield | 0.71 | 5 | 3.15 | 0.5 | Mech Psionic | (764) |
| Dark Templar ×28 | 40/80 | 1 | 45 | 1.21 | 0.1 | 3.94 | 0.375 | Light Bio Psionic | – |

Also common: Purifier Sentry (shields **160**, csv:935), Goliath (**175** HP, csv:1020), Cyclone, Ghost (speed **3.25** data, csv:1397), Swarm Host, Dragoon, Diamondback, Vulture.

### 4.3 Heroes (500 gas): 10 representative

HP is [map] where cited, otherwise [est]. DPS is [est] for the co-op version.

| Hero | HP/Sh/Armor | DPS · range | Signature |
|---|---|---|---|
| Nova (1137) | ~250 / – / 0 | ~30 · 6 | Cloak; arm nuke (big delayed AoE) [map abilities] |
| Tosh (1252) | ~250 / – / 0 | ~25 · 6 | Elite cloaking drone [map]; psi abilities |
| Raynor Commando (1182) | **300** | ~25 · 6 | rifle hero |
| Raynor Sniper (1183) | **300** | ~20 · 9 | **Snipe** [map] |
| Swann (1233) | ~500 / 1 | ~25 · 2–4 | places a turret (`DutchPlaceTurret2`) [map] |
| Stetmann (1228) | **200** | low | **healer** (`UgentHeal`), out-of-combat energy regen [map] |
| Tassadar (956) | ~200 / 400 | ~30 · 6 | energy-ball weapon, **Vortex**, Feedback [map] |
| Fenix Arbiter (727) | **250 / 250** | low, **air** | Recall, detection, cloak field [map] |
| Kerrigan (Char) (1090) | **500** | ~45 melee | force shield, detection [map] |
| Hive Tyrant (252) | **500 / – / 3** | ~40 | big Zerg monster [map] |

Typical hero: **≈ 300–700 EHP, 25–45 DPS, one AoE or utility ability** (≈ 150–400 damage or a heal every 10–20 s) [est]. That is about 3–5 Zealot-equivalents, or ⅓–½ of a General bundle. The prices agree: 500 gas against a ~1,500-gas bundle.

### 4.4 Specials (1000 gas): 10 representative

| Special | HP/Sh/Armor | Notes |
|---|---|---|
| Gehenna Cruiser (737) | **1500**, speed **1.75** (1.25 data), **air** | missile pods, Gorgon weapon add-on [map] |
| Sgt. Hammer (488) | **750 / – / 2**, sight 11 | 90 mm cannons, siege mode (~13 range [est]), spider mines, overdrive [map] |
| Tychus (co-op) (1414) | **650** | piercing rounds, rage and implosion grenades, Band of Brothers [map] |
| Tychus Odin (1272) | **1000** | Annihilate, dash attack, CC immunity, Frenzy [map] |
| Hyperion (650) | ~1500+ [est], **air** | banshee airstrike, lightning storm [map] |
| Void Thrasher (1308) | **1000 / 250** | beam walker [map] |
| Artanis Mothership (670) | speed 3.85 (2.75 data), **air** | warps in 2 Zealots + 2 Stalkers, graviton bomb, orbital strike, planet cracker [map] |
| Leviathan (814) | **1000**, **air** | spawns Scourge [map] |
| Primal Dehaka (612) | **650 / – / 2** | essence growth [map] |
| Void Kerrigan (804) | **400** | psi strike, primal slash, spawns banelings, heal, drop pods [map] |

Also Maar (**500/500**, death beam) and Stank (**1500 / armor 3**).

Typical special: **≈ 650–1,500 EHP, 60–150 DPS, a large-AoE ability** [est]. That is 8–15 Zealot-equivalents. Several are **air, which Zealots cannot hit at all** (Zealot weapons are ground-only).

## 5. Power ratio, with the arithmetic shown

Per-enemy constants (Normal; Aiur Zealots are 5% of the pack and ignored):
- Zealot EHP = 100 + 50 = **150**.
- Zealot DPS ≈ **17** (18.6 on 0 armor, 16.3 on armor 1).

Ally per round, using the designer's own spend from section 3:

| | R1 (solo) | R3 (solo) | R6 (solo) |
|---|---|---|---|
| Purchases | General + ~260 gas of shop units (≈ +18% of a bundle) | General + 1 Hero + ~125 gas (+9%) | General + 1 Special + ~190 gas (+13%) |
| Ally EHP | 1,500 × 1.18 = **1,770** | 1,500 + 450 + 135 = **2,085** | 1,500 + 1,200 + 195 = **2,895** |
| Ally eff DPS | 200 × 1.18 = **236** | 200 + 75 + 18 = **293** | 200 + 200 + 26 = **426** |
| Ally units on field | ~12 | ~12.5 | ~12.5 |
| Enemies | 60 | 120 | 160 (+Charge, 3.85 speed) |
| Enemy EHP | 60 × 150 = **9,000** | 120 × 150 = **18,000** | 160 × 150 = **24,000** |
| Enemy DPS (if all engaged) | 60 × 17 = **1,020** | **2,064** | **2,750** |
| **Enemies per ally unit** | **5 : 1** | **10 : 1** | **13 : 1** |
| Seconds of ally fire to kill everything (enemy EHP ÷ ally DPS) | 9,000 / 236 = **38 s** | 18,000 / 293 = **61 s** | 24,000 / 426 = **56 s** |
| Seconds for one pack to kill the army if fully engaged (ally EHP ÷ pack DPS) | 1,770 / 510 = **3.5 s** | 2,085 / 680 = **3.1 s** | 2,895 / 680 = **4.3 s** |
| Lanchester strength of one pack vs the army ((DPS×EHP)_pack ÷ (DPS×EHP)_ally) | (510×4,500)/(236×1,770) = **5.5×** | (680×6,000)/(293×2,085) = **6.7×** | (680×6,000)/(426×2,895) = **3.3×** |

6 players, per player: 80 / 147 / 200 enemies in R1 / R3 / R6. That is 1.25–1.33× the solo load, but neighbours help.

Reading the table:
1. On raw stats **the enemy outweighs one player's roll by 3–7× per pack**. One Zealot ≈ one average ally unit (150 EHP and ~17 DPS against ~145 EHP and ~20 eff DPS), and the player is outnumbered 5–13 to 1. The original is not an even fight. It is a flood that only **range time, splash on a clumped column, terrain, the 2,000-EHP regenerating base absorbing leaks, and hero/special abilities** turn around. A weak roll leaks, and the round still ends once the quota is dead.
2. **R3–4 is the relative spike**: packs go from 30 to 40 while the gas only buys one hero. R5–6 gas (a Special) nearly doubles the army, but Charge and +0.5 speed take back the range advantage. That is the feel: easy start, a squeeze in the middle, a desperate end.
3. Splash is what makes this winnable. A sieged tank hits ~5–8 clumped Zealots per shell, not 3. Counting splash at "blob" values (×5 for tanks, storms and lurkers) puts the average bundle near **~300 eff DPS**, and the R1 kill time near **25–30 s**, which is about how long the 2 packs take to walk in and die.

## 6. Translation for Pixel Bonk

### 6.1 Invariants to keep

- **One ally unit ≈ one basic bug** in EHP and DPS. Allies win through range, splash, abilities and numbers on the chokes, not through bigger stats.
- **Enemies per ally unit per room: about 5 (R1–2), 10 (R3–4), 13 (R5–6).**
- **A roll is about 10 units** (median 9, spread 3–31). A hero is worth about ⅓ of a roll, and a special about ⅔ of a roll plus a big AoE.
- **About 1 in 6 rolled units is splash.**
- **Bugs never get tougher per round.** Rounds get harder only through count (packs of 30, then 40), and from round 5 through speed and a lunge. Suggest `HP_GROWTH := 0`.
- **Unspent currency is wiped**, and so are armies (in the original). If Pixel Bonk keeps carrying armies over, enemy counts must grow faster than below.
- Units are not shown before they land, and there is no pick-one-of-three (already Pixel Bonk's rule).

### 6.2 Recommended stats (tiles, seconds)

DPS is dmg × rate. These replace the values in `sim/squad_defs.gd` on an absolute scale (Pixel Bonk's guard is 420 HP today, against a basic bug of 70). If the owner prefers the current HP scale, multiply every HP and dmg by the same factor and keep the ratios.

| Pixel Bonk kind | Analog (role, not name) | hp | dmg | rate /s | range | speed | r | Notes |
|---|---|---|---|---|---|---|---|---|
| **basic bug** | Zealot | **150** | **16** | **1.17** | 0.1 (melee) | **3.15**; R5+: **3.85** | **0.5** | Hits ground only. From R5: lunge when within 4 tiles, ~2× speed for 1 s, cooldown 8 s [est]. |
| guard | Zealot/Predator/Ultralisk mix (melee avg ~190 EHP, ~20 DPS), tank role | 300 | 20 | 1.0 | 0.3 | 3.15 | 0.5 | ≈ 2 bugs of EHP |
| archer | Marine/Hydralisk/Reaper/Marauder (ranged avg ~95 EHP, ~11.5 DPS) | 100 | 12 | 1.0 | 5.5 | 3.15 | 0.375 | |
| flamer | Firebat (145 HP, map) / Hellion | 145 | 14 dps per target | cone | 2.0, 60° | 3.15 | 0.4 | ~35 eff DPS into a clump |
| medic | Medic | 60 | 0 (no attack) | heal 12.6 hp/s | 4 | 3.15 | 0.375 | One target at a time; the real Medic has no weapon |
| sapper | Siege Tank (sieged) / Lurker | 175 | 40 splash (100% ≤ 0.47, 50% ≤ 0.78, 25% ≤ 1.25) | 0.47 | 7 (13 if it gets a deploy stance), min 2 | 3.15 | 0.6 | The most common heavy unit in the original |
| warden (hero tier) | Kerrigan Char / Primal Dehaka / Hive Tyrant | 650 | 35, cleave 1.0 | 1.2 | 0.5 | 3.15 | 0.75 | ~42 DPS |
| sage (hero tier) | Tassadar / Nova / Raynor | 300 | 25 | 1.0 | 6 | 3.15 | 0.5 | Storm-like ability: 80 over 3 s, r 1.5, every ~12 s |
| dragon (special, air) | Gehenna Cruiser / Leviathan / Hyperion | 1500 | 20 | 3.0 (60 DPS) | 6 | 1.75 | 1.25 | **Bugs cannot hit it.** Its value is pure damage, so cap its DPS here and keep big hits on long cooldowns (meteor 900 every 16 s is ≈ 56 DPS on a crowd: fine) |
| titan (special, ground) | Stank / Tychus Odin / Sgt. Hammer | 1500 | 60, splash 1.0 | 1.0 | 0.6 | 2.6 | 1.0 | Quake-type AoE every ~14 s |

Turrets (stand-ins for the "other" building units in the original bundles: Perdition turret, Lab turret, uprooted spines). Aim for each ≈ 1.5–2 average units [est]:

| Turret | hp | Attack | Notes |
|---|---|---|---|
| glue | 300 | 8 dmg × 1.0/s, range 6 | slow 50% for 2 s |
| flame | 350 | 18 dps per target | cone range 3 |
| mortar | 300 | 40 splash r 1.25 × 0.4/s | range 8, min 2 |
| lightning | 300 | 30 × 0.6/s | chains to 3 |
| laser | 300 | 20 × 1.0/s | line, range 7 |

### 6.3 Enemies per round for Pixel Bonk solo

Pixel Bonk's map is **a chain of 5 rooms**, and one basic roll drops a bundle into **every** room. That is the original's 5-player lane: one stream of enemies passes every zone, and each zone holds one roll. So use the original's 5-player numbers (×0.86):

| Round | Packs | Bugs per pack | **Total bugs** | Per room | Pack gap | Notes |
|---|---|---|---|---|---|---|
| 1 | 14 | 30 | **420** | 84 | 6.4 s | |
| 2 | 16 | 30 | **480** | 96 | 6.4 s | |
| 3 | 19 | 40 | **760** | 152 | 6.4 s | |
| 4 | 21 | 40 | **840** | 168 | 6.4 s | |
| 5 | 25 | 40 | **1000** | 200 | 6.4 s | +speed, lunge |
| 6 | 26 | 40 | **1040** | 208 | 6.4 s | +speed, lunge |

- Alive cap **380**. A blocked pack retries after one full gap.
- Spawn a pack as one clump (`SPAWN_GAP` ≈ 0).
- Suggested constants: `PACK` 30 → 40 from round 3, `PACK_GAP` 6.4.
- For an "Easy" setting use the original Easy ticks ×0.86: 13/14/16/18/20/22 packs, all of 30/30/40/40/40/40.
- If a level has fewer rooms, scale by the original's player factors (1 room 0.12, 2 rooms 0.30, 3 rooms 0.51, 4 rooms 0.72, 5 rooms 0.86, 6 rooms 1.0) and round packs up. One room gives 60/90/120/120/160/160.

These counts only reproduce the original's ratios if each room gets **~10 units per round**: about one roll of ~10 units (today's Pixel Bonk bundles are 2–12 units, mostly ~5), plus about one hero's worth of chips from round 3 and one special's worth from round 5. Make bundles ~10 on average, or halve the counts above for 5-unit bundles.

### 6.4 Economy translation

The original per player per round is 1 mineral (one General) + gas of 250 / 300 / 625 / 650 / 1160 / 1190. Hero 500, Support 500, Small Support 250, Special 1000. "Gas Random" turns the mineral into 800–1300 gas.

Pixel Bonk today: 2 coins per round, a coin exchanges for 500–1500 chips, hero 500 / great hero 1000, shop 120–350. Closest match:

- **1 coin per round** plus a **chip stipend of 250 / 300 / 625 / 650 / 1160 / 1190**. Or keep 2 coins, but then round 1 is as strong as the original's round 5 and early enemy counts need roughly ×1.5.
- **Exchange 800–1300** (the original's Gas Random range).
- Hero roll **500**, great hero roll **1000**, both already matching.
- Unspent chips and coins **wiped** at round start (original rule; Pixel Bonk currently carries them over).
- Shop prices: the original's average unit is worth ~158 gas (1,633 per bundle ÷ 10.35 units), and singles go for 25–325. Suggest archer ~60, guard ~80, flamer ~120, medic ~150, sapper ~250, turrets 150–300. Today's 120–350 is about 2× the original's ratio to a hero.
- If a hero lands in only one room while rolls land in all five, each room sees ⅕ of the original's hero density. Either drop a hero per room, or raise the per-room counts in 6.3 only after a hero test.

### 6.5 Base

The original base is 2,000 EHP with 10/s shield regen. About 10 leaked Zealots kill it in ~12 s. Pixel Bonk removes a bug that reaches the hive and spends one life. `LIVES` ≈ **20** feels closest [est]: a leak of half a pack is survivable, a whole leaked pack is not.
