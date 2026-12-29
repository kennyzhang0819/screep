# Packs for later

Ideas that wait for a pack of their own. Nothing here is in the game.

## Zombies: the Mega Beast

**The idea:** every unit that dies leaves points, by its tier. Once the whole army is dead, one huge monster rises where it fell, as strong as the points are many. As the Golden Retriever does for a pack of Super Auto Pets.

**Tried with Beasts and taken out again** (rules version 17, for an hour on 2026-12-29). It worked by the numbers and did not feel good when played: it was put on top of a pack that was not made for it. A pack for it should be drawn up from nothing round that one end.

What a pack for it needs:

- **Units that want to die**, and do something as they fall: burst, infect whoever killed them, leave a grave, hand on their strength. Then losing an army is the plan and not a comfort.
- **Ways to feed it**: units that give more points, that eat their own, that raise the dead once more for the same points.
- **A monster that is made of what was in the army**: arms, wings or poison by the units that fell, so that two towns get two different ones. It was the same beast in three sizes before.
- **A choice between two plans**: win with the horde, or lose it fast for a big monster while the enemy is still hurt.
- **The look** can start from the zombies of the older modes (`art/rich/`: brute, ghoul and the others).

What was learned:

- 3 to 7 points a copy by tier, 25 health and 2.5 damage a point: it won 19% of the fights it came in, 70% of those with under a tenth of the enemy left and 1% of those with over 60% left. That is a fair measure: close losses turn, clear ones do not.
- Points belong to copies, not to bodies, or swarms are worth the most.
- Whoever is there only for a while (young, doubles) must give nothing and hold nothing up.
- The clock has to leave it 20 seconds, or it comes for nothing.
- Nothing may stun or take it over, and it throws back whoever stands on it, or it dies as it rises.

All of it is in the history: rules, Rust, tests, art (`beast_mega.py`) and the screen as of commit `f96a621`. `git show f96a621:docs/rounds.md` tells how it worked, to the last odd case.
