# The horde

This is about the old modes. The zombies of the game are units, made after these: [zombie-run.md](zombie-run.md).

Later rounds are harder because new kinds of zombie join, never because old ones get more health or damage. Every wave is 40 strong.

| Kind | From round | Weight | What it does | What answers it |
|---|---|---|---|---|
| Zombie (`basic`) | 1 | light | Walks up and bites | Anything |
| Slinger (`slinger`) | 1 | light | Throws hooks 6.5 tiles, at ground troops and flyers alike: the only one on the ground that can hit flyers. Wears the helmet | Reach, chargers |
| Runner (`runner`) | 2 | light | Very fast, frail, bites quickly | Splash, lines, a wall |
| Brute (`brute`) | 2 | heavy | Slow, armored, hits hard | Bonus against heavy |
| Bloater (`bloater`) | 3 | light | Bursts when it gets to someone or is killed, hurting all ground troops near | Kill it at range |
| Seer (`seer`) | 4 | light | Detects units with stealth within 5 tiles | Kill it first |
| Ghoul (`ghoul`) | 5 | light | Flies over walls and fighters to whoever shoots or heals, and at flyers. Blades on the ground cannot reach it, nor can ground-only weapons. After 12 s of biting it leaves for the hive | What can hit the air: Archers, Quillbacks, Bramble Striders, Rovers, flyers with guns |
| Gravecaller (`caller`) | 5 | light | Hangs back and raises two fallen light zombies every 7 s, once each | Reach, abduct, snipers |
| Hulk (`hulk`) | 6 | heavy | A giant whose fists hit everyone round the target | Everything against heavy |

Two more are left from the old missions and nobody sends them now (`"mission": true` in `BUGS`; `D.run_bugs()` leaves them out): the **Gravemaw**, which wears the look of the Crawler now, a boss that smashes like a Hulk and raises like a Gravecaller, and **the Bell**, which stands still and tolls. In a mission a Ghoul never leaves for the hive, there being none.

- `BUGS` in `sim/squad_defs.gd` has the names, the lines on their cards, the numbers and the trait keys; `sim/horde.gd` has what each trait does.
- `HORDE` there says how many of each kind a round's first and last wave hold; the waves between go evenly from one to the other, and plain zombies fill the rest. Kinds are spread through the wave.
- Hooks and bile are zones (`hook`, `bile`). Events for the view: `spat`, `smash`, `bile`, `risen`, `call`.
- Art: `tools/pixel/rich/zombies_new.py`, and `zombie_hulk.py`, `zombie_crawler.py`, `zombie_brute.py` and `zombie_small.py` (Bloater, Gravecaller) for the big ones; the slinger wears a plain zombie's sheet (`SAME` in `view/rich.gd`).

## Aggro

- A zombie turns on the nearest troop or turret it can walk straight up to within 5 tiles (`AGGRO`), the scan range of StarCraft II's Zealot, and lets go a tile farther out. Its prey stays its prey behind a wall in the same room: it walks round. Flyers only draw those that can hit them.
- Shot by a unit from farther away, with nobody nearer to fight, it goes after that one for 3 seconds a hit (`SORE`, `_provoke`), round a wall if they are in the same room. Turrets, abilities and zones do not provoke. Ghouls keep to their own prey.

## Walls

A zombie only turns on a troop it can walk straight up to (`_walks_to`), or already reaches; one that was behind a wall all along it passes by, on along its way. A taunt or a shot from the same room draws it round the wall (`_bug_way`). Flyers ignore walls.
