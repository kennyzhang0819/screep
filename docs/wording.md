# Wording

What players read follows StarCraft II's tooltips: say what it does and by how much, then stop. No story, no metaphors, no padding.

- **Numbers with a sign:** `+15% attack speed`, `-40% damage`. Never faster, harder, farther or slower.
- **Who, then what:** `Allies within 4 tiles: +20% damage.`
- **Fragments, one fact each:** `Heavy melee. Regenerates 8 health/s.`
- **The condition as it is in the rules:** `after 1 s without moving`, not "dug in".
- **No keys** in a unit's text (`Q:`, `E:`): units in rounds act by themselves.

One word for each thing:

| Say | Not |
|---|---|
| unit | troop, soldier, fighter, body |
| enemy, ally | zombie, foe, friend |
| house | building, barracks |
| base | crystal, core |
| attack speed, move speed, range | fire rate, feet, reach |
| health, regenerates (itself), heals (others) | life, mends, repairs |
| armor | takes N off every bite |
| splash N tiles, N damage within N tiles | bursts, hits all around |
| explodes, on death | bursts, when it falls |
| slows by, stuns, roots, taunts, fears | drags its feet, holds, pulls onto itself |
| units (`+25% units`), each wave | spawn speed, clock, comes more often |

Texts are in the pack JSON (`desc`, `text`), `view/words.gd`, `data/rounds/commanders.json` (`rule`) and the chips of `view/card.gd` and `view/extras/`. Numbers are always filled in from the stats.

Abilities keep names of our own, never StarCraft's (cloak, burrow, siege, stim): say invisible, underground, anchored, Battle Brew. `tests/squad_check.gd` looks for them.
