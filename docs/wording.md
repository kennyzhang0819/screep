# Wording

What players read follows StarCraft II's tooltips: say what it does and by how much, then stop. No story, no metaphors, no padding.

- **Numbers with a sign:** `+15% attack speed`, `-40% damage`. Never faster, harder, farther or slower.
- **Who, then what:** `Allies within 4 tiles: +20% damage.`
- **Fragments, one fact each:** `Armored melee. Regenerates 8 health/s.`
- **The condition as it is in the rules:** `after 1 s without moving`, not "dug in".
- **Say what a state does** the first time it is named: `digs underground: cannot move or attack`. Only "anchored" goes without. Stealth is always told in the same words: `Stealth: takes 50% less damage from attacks when undetected.` Only the Marksman, whose abilities have no room for one more square beside them on a phone, just names it: his status says the rest.
- **Not told on screen:** that spells deal their damage in full, whatever armor or stealth the target has. That is for players to find out ([rounds.md](rounds.md)).
- **When it happens:** `Below 50% health: leaps 6 tiles back.`
- **Hero rules are whole sentences**, as one would tell a friend: `Merging only requires 2 units of the same kind.` What a rule costs comes after a "but". Never clipped ones like "2 merge, not 3".
- **The few words on a card of Start** (`blurb`) fit in one line of 38 letters and may leave things out: `Armored units revive once.` The rule in the tooltip is the exact one.
- **No keys** in a unit's text (`Q:`, `E:`): units in rounds act by themselves.

**In the shop a unit is told by its role, without numbers** (`says` in `data/rounds/houses.json`): `Charges at enemies and stuns them briefly.` `Extra damage vs light.` The exact words with numbers (`desc` in the pack JSON, as above) are only in the tooltip of its ability square. `tests/rounds_check.gd` looks for digits and for a bonus that is not told.

One word for each thing:

| Say | Not |
|---|---|
| hero (who is picked for a run; `commander` in code, data and saves) | commander |
| unit | troop, soldier, fighter, body |
| enemy, ally | zombie, foe, friend |
| unit, also for what is bought, placed and merged | house, building, barracks |
| attack speed, move speed, range | fire rate, feet, reach |
| stealth, detects, detected, undetected | invisible, unseen, hidden, sees, reveals |
| armored (a unit's `weight` is still `heavy` in the data) | heavy |
| shield (its numbers are by the health, never in the text) | bark |
| health, regenerates (itself), heals (others) | life, mends, repairs |
| armor | takes N off every bite |
| splash N tiles, N damage within N tiles | bursts, hits all around |
| explodes, on death | bursts, when it falls |
| for good (what a unit keeps from round to round) | permanently, forever |
| placed (from the shop, on a free plot or on its kind) | built, summoned |
| slows by, stuns, roots, taunts, fears | drags its feet, holds, pulls onto itself |
| spawns N, units (`+100% units`) | sends, comes with |

Texts are in the pack JSON (`desc`, `text`), `view/words.gd`, `data/rounds/commanders.json` (`rule`) and the chips of `view/card.gd` and `view/extras/`. Numbers are always filled in from the stats.

Abilities keep names of our own, never StarCraft's (cloak, burrow, siege, stim): say stealth, underground, anchored, Battle Brew. `tests/squad_check.gd` looks for them.
