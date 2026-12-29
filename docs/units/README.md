# Unit tracker

Shared progress on squad-defense units, built up a few units at a time by many agents.

- `catalog.csv`: the tracker. One row per Zealot Defense unit in the teardown (`docs/zealot-defense/data/unit_guide.csv`, 480 rows), plus rows marked `Original` for Pixel Bonk units and paths with no source.
- `packs.md`: the plan. Each pack's rule, unlock order, base units with their paths, and its ability budget.
- `roles.md`: the job each unit takes from its source, light and heavy, and the traits behind it. Read it before changing a unit.
- `tools/units_status.gd`: counts and checks the catalog.

```
godot --headless --path . -s tools/units_status.gd            # counts per pack and status, errors, warnings
godot --headless --path . -s tools/units_status.gd -- --todo  # also lists priority 1 units still to build
```

It exits 1 on an error: a pack that isn't humans, beasts, plants or later, an emoji that isn't in `art/fluent/index.json`, a duplicate kind, a kind that clashes with a bug or turret, a bad status, a `path_of` that points nowhere, or a row marked implemented/in_progress that no pack JSON defines. Warnings cover emoji used twice and kinds whose emoji or pack differs between the pack JSON and the catalog. It reads only the CSV, the emoji index and the pack JSON files.

## Columns

| Column | Meaning |
|---|---|
| source_name, source_id | The Zealot Defense unit (its name and `unit_id`). Empty for `Original` rows. Reference only: never shown in game. |
| source_draw | Hero, Special, Support, General, Morph, or Original. |
| source_role | HP, shields, attack and first abilities of the source, for reference. |
| pack | Pixel Bonk pack: `humans`, `beasts` or `plants` (the files in `data/squad/packs/`), or `later` for rows no pack fits yet (and cut rows). Must match the pack JSON that defines the kind. |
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

1. Run the checker with `--todo`, or filter the CSV: `status = designed`, `priority = 1`. Humans, beasts and plants are being built; leave `later` rows until a pack takes them.
2. Take a base unit together with its paths, or a few paths of a unit that already exists. A batch of 3 to 6 kinds is a good size.
3. Set their status to `in_progress` and save the CSV before touching game code.
4. A path is the same unit with new gear: different armour, weapon, colours or a small change (knight to dark knight, paladin or spiked knight), never a different creature or a total redesign. Name it and draw it that way, and give it its base's emoji.
5. Keep the battle light: few in-wave actives per pack, one per hero. Prep-phase actions have no limit; prefer them, or passives, over in-wave buttons.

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

From `tools/units_status.gd` after the plants pack was added (Dec 2026): the Protoss-like rows moved from `later` to `plants` with plant names, the leftover swarm rows to `beasts`, and the hauler, brood nest and nurse bee were built for crossing rooms. 365 kinds; 179 source rows are merged or cut.

| Pack | implemented | in_progress | designed | idea | merged | cut | total |
|---|---|---|---|---|---|---|---|
| humans | 53 | - | 42 | 75 | 77 | - | 247 |
| beasts | 41 | - | 13 | 41 | 50 | - | 145 |
| plants | 23 | - | 8 | 66 | 24 | - | 121 |
| later | - | - | - | 3 | 6 | 22 | 31 |
| all | 117 | 0 | 63 | 185 | 157 | 22 | 544 |

Implemented: humans (the 5 militia and 5 builders with their 20 paths, warden, sage, tinkerer and night agent; the 4 vehicles with 8 paths, iron sergeant and war engine; the hauler with 2 paths), beasts (9 base units with 18 paths; pack alpha, eagle, gobbler, mole, dragon, titan; brood nest and nurse bee with 2 paths each) and plants (thornblade, bramble strider, bulb ward, ironbark, sporecaller and heartwood with 2 paths each; nightshade, pollen mother, copy vine, grave bloom and elder bloom). The rest of the swarm is designed under beasts but not built; only the hybrids are still `later`.
