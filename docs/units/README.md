# Unit tracker

Shared progress on squad-defense units, built up a few units at a time by many agents.

- `catalog.csv`: the tracker. One row per Zealot Defense unit in the teardown (`docs/zealot-defense/data/unit_guide.csv`, 480 rows), plus rows marked `Original` for Screep units and paths with no source.
- `packs.md`: the plan. Each pack's rule, unlock order, base units with their paths, and its ability budget.
- `tools/units_status.gd`: counts and checks the catalog.

```
godot --headless --path . -s tools/units_status.gd            # counts per pack and status, errors, warnings
godot --headless --path . -s tools/units_status.gd -- --todo  # also lists priority 1 units still to build
```

It exits 1 on an error: an emoji that isn't in `art/fluent/index.json`, a duplicate kind, a kind that clashes with a bug or turret, a bad status, a `path_of` that points nowhere, or a row marked implemented/in_progress that no pack JSON defines. Warnings cover emoji used twice and kinds whose pack JSON differs from the catalog. It reads only the CSV, the emoji index and the pack JSON files.

## Columns

| Column | Meaning |
|---|---|
| source_name, source_id | The Zealot Defense unit (its name and `unit_id`). Empty for `Original` rows. Reference only: never shown in game. |
| source_draw | Hero, Special, Support, General, Morph, or Original. |
| source_role | HP, shields, attack and first abilities of the source, for reference. |
| pack | Screep pack: militia, builders, machines, beasts, outlaws, skyfleet, mystics, constructs, swarm, void, champions. |
| screep_kind | The id in `data/squad/packs/<pack>.json`. Unique across units, variants, bugs and turrets. Empty for merged and cut rows. |
| screep_name, emoji | What the player sees. The emoji must be a key of `art/fluent/index.json`. |
| role | melee, ranged, lob, cone, beam, heal, support, builder, summon or trap. |
| ability_kind | none, passive, mode (set once in prep), auto (fires by itself) or active (Q). |
| ability_idea | One line of design. |
| path_of | For a path: its base kind (a `variants` entry with `"from"`). For a merged row: the kind it folds into. |
| priority | 1 build soon, 2 next, 3 later. |
| status | See below. |
| note | Tier and theme for champions, flyer, open questions. |

## Status

| Status | Meaning |
|---|---|
| implemented | In a pack JSON, drawn, in a bundle or the shop, and tested. |
| in_progress | Someone is building it now. Set this before you start so two agents don't build the same unit. |
| designed | Has a name, emoji, role and ability line; ready to build. |
| idea | A placeholder; the design may change. |
| merged | A near-duplicate source unit folded into another kind (`path_of`). Nothing to build. |
| cut | No place in squad defense (production buildings, workers, transports). |

## Picking the next units

1. Run the checker with `--todo`, or filter the CSV: `status = designed`, `priority = 1`. Packs are built in unlock order (`packs.md`), so prefer the earliest pack.
2. Take a base unit together with its paths, or a few paths of a unit that already exists. A batch of 3 to 6 kinds is a good size.
3. Set their status to `in_progress` and save the CSV before touching game code.
4. Keep the battle light: few in-wave actives per pack, one per champion. Prep-phase actions have no limit; prefer them, or passives, over in-wave buttons.

## What "implemented" requires

- The unit (or path, as a `variants` entry with `from`) is in `data/squad/packs/<pack>.json` with its stats, `name`, `emoji` (and `"faces": "left"` if the emoji points left), and appears in at least one bundle or has a `shop` price.
- Its emoji matches the catalog, and it draws in game (`view/sprites.gd` reads the `emoji` field).
- Any new rule it needs (regen, bounty, shields, hiding, a mode) is in `sim/squad.gd`, deterministic.
- A quick test in `tests/squad_check.gd` spawns it and checks its rule does what the row says. The quick suites in CLAUDE.md pass; the 20-minute full run is not needed unless balance changed.
- `tools/units_status.gd` reports no errors. Then set the row to `implemented`.

## Adding or changing ideas

- Edit the row; keep `screep_kind` unique and snake_case. Never use a StarCraft name for a kind or a name shown in game.
- A new idea with no source gets a row with `source_draw = Original`.
- If you change a pack's units, update its table in `packs.md` too.

## Summary

From `tools/units_status.gd` when the tracker was created (Dec 2026). 116 base kinds and 238 paths (354 kinds in all); 181 source rows are merged or cut.

| Pack | implemented | in_progress | designed | idea | merged | cut | total |
|---|---|---|---|---|---|---|---|
| militia | 5 | 10 | 9 | 3 | 18 | - | 45 |
| builders | 5 | 10 | 7 | 8 | 11 | - | 41 |
| machines | - | 12 | 6 | 6 | 23 | - | 47 |
| beasts | - | - | 26 | 11 | 22 | - | 59 |
| outlaws | - | - | 6 | 18 | 4 | - | 28 |
| skyfleet | - | - | 4 | 20 | 14 | - | 38 |
| mystics | - | - | 6 | 19 | 7 | - | 32 |
| constructs | - | - | 5 | 19 | 6 | - | 30 |
| swarm | - | - | 5 | 26 | 13 | - | 44 |
| void | - | - | 3 | 21 | 5 | - | 29 |
| champions | 4 | - | 21 | 59 | 35 | - | 119 |
| (cut) | - | - | - | - | - | 23 | 23 |
| all | 14 | 32 | 98 | 210 | 158 | 23 | 535 |

Implemented: the 5 militia, 5 builders and 4 champions that shipped first. In progress: their 20 paths and the machines pack (howitzer, walker, buggy, rover and their 8 paths).
