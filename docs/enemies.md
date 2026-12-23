# The horde

Later rounds are harder because new kinds of zombie join, never because old ones get more health or damage. Every wave is 40 strong.

| Kind | From round | Weight | What it does | What answers it |
|---|---|---|---|---|
| Zombie (`basic`) | 1 | light | Walks up and bites | Anything |
| Slinger (`slinger`) | 1 | light | The only one on the ground that can hit flyers: throws hooks 6.5 tiles up. Bites ground troops. Wears the helmet | Ground troops in front of the flyers |
| Runner (`runner`) | 2 | light | Very fast, frail, bites quickly | Splash, lines, a wall |
| Brute (`brute`) | 2 | heavy | Slow, armored, hits hard | Bonus against heavy |
| Spitter (`spitter`) | 3 | light | Spits acid at ground troops from 4.5 tiles, over the front line | Reach, chargers |
| Bloater (`bloater`) | 4 | light | Bursts when it gets to someone or is killed, hurting all ground troops near | Kill it at range |
| Seer (`seer`) | 4 | light | Unseen and burrowed units within 5 tiles are seen by all | Kill it first |
| Ghoul (`ghoul`) | 5 | light | Flies over walls and fighters to whoever shoots or heals, and at flyers. Blades on the ground cannot reach it, nor can ground-only weapons. After 12 s of biting it leaves for the hive | What can hit the air: Archers, Quillbacks, Bramble Striders, Rovers, flyers with guns |
| Gravecaller (`caller`) | 5 | light | Hangs back and raises two fallen light zombies every 7 s, once each | Reach, abduct, snipers |
| Hulk (`hulk`) | 6 | heavy | A giant whose fists hit everyone round the target | Everything against heavy |

- `BUGS` in `sim/squad_defs.gd` has the names, the lines on their cards, the numbers and the trait keys; `sim/horde.gd` has what each trait does.
- `HORDE` there says how many of each kind a round's first and last wave hold; the waves between go evenly from one to the other, and plain zombies fill the rest. Kinds are spread through the wave.
- Hooks, spit and bile are zones (`hook`, `gob`, `bile`). Events for the view: `spat`, `smash`, `bile`, `risen`, `call`.
- Art: `tools/pixel/rich/zombies_big.py` and `zombies_new.py`; the slinger wears a plain zombie's sheet (`SAME` in `view/rich.gd`).

## Walls

A zombie only turns on a troop it can walk straight up to (`_walks_to`), or already reaches; one behind a wall it passes by, on along its way. A taunt from the same room draws it round the wall (`_bug_way`). Flyers ignore walls.
