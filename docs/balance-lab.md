# The balance lab

`tools/lab/lab.py` plays rounds by the thousand and says who is too strong for his price, who too weak, how the game is best played, how fights and runs go, and what a change would do. It only looks: it never changes the game's numbers. It needs Python 3 and Godot, nothing else, and knows no unit, commander or price by name: all of that is read from the game each time.

```
python3 tools/lab/lab.py run --minutes 60                 # everything; the same command again goes on; ends with a report
python3 tools/lab/lab.py balance                          # packs, commanders, units and builds against the yardstick
python3 tools/lab/lab.py whatif change.json               # what a change would do
python3 tools/lab/lab.py sweep LEVEL_MULT 1.8,2.1,2.5,3   # one number of the rules at one value after another
python3 tools/lab/lab.py compare OLD NEW                  # two versions that have both been run
python3 tools/lab/lab.py same OLD NEW                     # whether two versions fight alike, to the bit
python3 tools/lab/lab.py check                            # whether the lab itself is to be trusted (5 minutes; --quick: half of one)
python3 tools/lab/lab.py rules                            # the rulesets there are
```

`run --only units --sure 1.2` stops when every unit is known to within a fifth. `--godot PATH` or `$GODOT` says where the console Godot is; else it is looked for on the path and where winget puts it. `--jobs` is how many fights run at a time (all cores), `--seed` another lot of fights. A version is `.` (the working copy), a git commit or branch, a folder with the game in it, or a ruleset's id or label.

Fights and build phases are played by the port in `rust/` where it is built and has been held against these rules, over a hundred times as fast, and else by Godot; the answers are the same ([rust.md](rust.md)). `--scripts` has Godot play them all.

Results are in `build/lab/`, which git ignores. Reports worth keeping are in [balance/](balance/), the newest first: `report --out docs/balance/NAME` writes one there.

## After a change to the game

1. **Just run it again.** Any change to `sim/` or `data/` is a new ruleset with results of its own; old ones are never mixed in. Comments and spacing do not count. `--ideas OLD` lets the search start from the plans that did well there, which saves it half its way; it takes over ideas, not results.
2. `compare OLD NEW` lists what moved for sure.
3. **A change that should only be faster or tidier:** `same HEAD .` plays 45 fights with every unit and commander on both and compares the state all along. With `--adopt` what is known of the old version counts for the new.
4. **New units, houses, commanders, prices, plots** need nothing: they are found in the data. A commander's new rule is measured as it is; see [limits](#limits) for what the search makes of it.
5. **How a fight goes may change altogether.** Of that the lab knows only that a `Clash` has two sides with units, and says when it is decided and for whom.
6. **When the rest of the rules changes shape** (another way to merge, a second yard) the lab stops and says what it missed: `Rounds.fair` turns down its towns, a constant is not there, or a script does not compile. What to change is then in `tools/lab/worker.gd` (what is read from the game), `fight.gd` (what is noted of a fight) and `player.gd` (how a run is played). `tests/lab_check.gd` tells on every change whether it still fits.

## The yardstick

What counts as balanced, for a game in which one may play any commander with any pack, as Start had it until version 20. Now every hero has a pack of his own, for which there is [a look of its own](#every-hero-with-his-own-pack).

| | Fair | Why so much |
|---|---|---|
| A pack, over all commanders | 45 to 55% of rounds, 40 to 60% early (1 to 4), in the middle (5 to 8) and late (9 to 14, the last a run can have) | One meets it all the time, and it is a third of the game. Blizzard saw no sign of imbalance in StarCraft II between 45 and 55%, and began to worry past 60 to 40 ([David Kim](https://news.blizzard.com/en-us/article/5202424/talking-balance-with-david-kim), [Balance Snapshot](https://news.blizzard.com/en-us/starcraft2/3551858/starcraft-ii-balance-snapshot)) |
| A commander, over all packs | 42 to 58%, and no stage below 35% | There are ten, so one meets each less often, and a rule should be felt. At 42% he still wins 3.6 rounds of a run, at 58% 6.3 |
| A pair of the two | 35 to 65%, none for sure below 30% or above 70% | A few good and a few poor ones are the fun of picking. At 35% a run still wins 2.7 rounds; past 70% everybody would play it |
| A unit, by the copper, within its tier of its pack | x0.80 to x1.25 of the average, up to x1.4 for one that ends a build | The shop offers by chance: a gap of a quarter is what a better plan can make up for |
| Units in winning towns | none of tiers 2 to 5 in more than 80%, none in fewer than 5% | A must is no choice, and neither is one nobody makes |
| A build against its answers | loses at least 60% of rounds | Else there is no answer |

What a round is worth in a run, by the arithmetic: at 35, 42, 45, 50, 55, 58 and 65% of rounds one in 160, 40, 23, 11, 6, 4 and 2 runs comes to ten wins. So a band of 45 to 55% is already four to one in finished runs, and 35 to 65% seventy to one. In the game it is less, since one meets towns with a record like one's own.

**Read it with its margins.** A look at normal effort knows a pack to 5 points, a commander to 7, a pair to 11, a stage to 9 or 12, a unit to a quarter in tiers 1 and 3 and to two fifths in the others, and another crowd of players moves things by about as much again. So only what is off by more than that is worth an edit, and nothing is ever tuned to the point: four times the fights only halve this.

```
python3 tools/lab/lab.py --jobs 4 balance                             # --effort 0.5 for half as many fights, --seed 2 for other players
python3 tools/lab/lab.py balance --change change.json --ideas build/lab/balance/ID-1.belief.json
```

It plays some 24,000 fights, about 13 minutes on three cores that others use too. From known players (`--ideas`) with `--effort 0.7` it is 5. It needs numpy, and a port that is up to date. The table is kept in `build/lab/balance/`, and beside it what the players have learned (`.belief.json`), from which the next look can start.

**Who plays:** nobody is told how a commander or a pack is played. Every pair begins with random plans, their towns fight those of all others, and a fit says which units, sorts of unit (light, armored, flying, close, far, many) and habits (scouts, rerolls, how picky, and how picky while rerolls are free, how keen on merging) won; the next crowd is drawn from that, as unsure as it is. What is learned of a unit counts for all commanders, what is learned of a commander for all packs, and a little is special to the pair. They may think otherwise from round 5 and from round 9 on, or they would still buy for the first rounds in the last. Six lessons, then ten good players of every pair meet, and they still differ as people would.

- **Where a poor pair may be a poor player:** each pair is also played by the plans of a commander without a rule (`nobody`). Whoever does better by those is named.
- **How much of a pair is special to it:** what is left of the pairs' spread once each commander's and each pack's average is taken out, without what is chance.
- **What a tier is worth on a plot** (`PLOT` in `balance.py`, the habit `high`): a grid has room for twelve, so late in a run a copy of tier 5 is worth more than its copper. How much of that a player sees is learned as his other habits are; who sees none of it loses 70% of late rounds to who sees all.
- **Units** are weighed in good players' towns with most of their kinds changed at random for others of their tier, and more of the late tiers than they had. What is not known well is taken to be average, so a unit is rather further off than it says.
- **To try a rule beside another** without a run for each, a change may add a commander: `{"commanders": {"monk2": {"like": "grease_monk", "income": 2}}}` lets both play in one look.
- **Builds and their answers** are named by hand in `tools/lab/builds.json`.
- **Checked:** a town against itself wins 51% of 198 fights on the left, and with the sides changed over the same town wins 107 of 120. Two looks with other players and other fights gave the packs within 2 points of each other and the commanders within 7. A Longneck with half as much health and damage again went from x1.25 to x1.37 and a Bomber with 0.6 of both from x1.11 to x0.93; played side by side in the very same fights the change was worth +0.37 and -0.30, so the look sees such a change, but too small and hardly beyond its margin. **So a unit is judged by more than one look,** and a change to one by the same fights before and after.

### Every hero with his own pack

What the game offers (docs/rounds.md, "Heroes and their packs"), and so the look to take first:

```
python3 tools/lab/lab.py --jobs 4 --seed 7 balance --heroes --parts units,rule
```

All heroes, each with his list, against each other: 45 to 55% is fair for each, 42 to 58 for one who is meant to have his moments. `units` says what a copper of each unit is worth among those of its tier in that very pack, `rule` lets somebody without a rule play every pack, so one sees what is the hero and what are his units; `--parts none` has neither and takes half as long. Without `--ideas` the players begin knowing nothing. A look knows a hero to 7 or 8 points and another crowd of players moves him by as much, so take the mean of two or more seeds, which may run side by side with `--jobs 2`. A change can carry a list, for him or for one more hero to be tried beside him: `{"commanders": {"stoker2": {"like": "stoker", "shop": ["wolf", "..."]}}}`. The look at any pair of the two, as above, is `balance` without `--heroes`; a hero has all of the pack there if it is not his own.

## Towns

```
python3 tools/lab/towns.py --effort 0.35 --seed 7 [--change change.json] [--ideas build/lab/towns/NAME.belief.json]
```

A minute on what the build phase makes of players, with players of its own as `balance` has: how full, how merged and how big their towns are from round to round, of which tiers the winning ones are, and **the duel**: the same plan out of the same shop, once keen on merging and once avoiding it. Commanders and packs come along with it, to about 10 points at that effort, and a change may add commanders to be tried beside the others.

## The zombie run

`python3 tools/lab/zombies.py` plays whole runs against the armies of the [zombie run](zombie-run.md#how-hard-it-is) and says how hard they are.

## What-if

A change is a file. Units are changed by kind, houses by the kind they send, packs, commanders and the rest by the names in the game's files; dictionaries merge, `null` takes a key out, `"*1.2"` multiplies what is there. A list of `abilities` is changed by their names: `{"units": {"sporecap": {"abilities": {"leash": {"time": 6}}}}}`. Constants are those of `sim/rounds_defs.gd`, or `file.NAME`; a string is GDScript as it stands.

```json
{"units": {"cruiser": {"hp": "*0.8", "ability": {"dmg": 600}}},
 "houses": {"wolf": {"tier": 2}},
 "commanders": {"brood_matron": {"brood": {"hp": 0.6}}},
 "rules": {"LEVEL_MULT": 2.2, "squad_defs.ALLY_POWER": "*1.1"}}
```

`whatif` plays fights the old rules have already seen once more under the new ones, so that nothing differs but the change: those with the changed units, those with the changed commanders, and those of good players' towns. So `run` comes first. `sweep` does the same for one number of the rules at several values, with the fights of `merging` or `yard` (or of `health`, once there are towns of good players).

Changed code can be tried as well: `whatif VERSION --units sporecaller` plays the fights under a commit, a branch or a folder with the game in it.

`run --change change.json --minutes 60` puts a change through everything, the search for new ways to play included, and `compare` sets it against the old.

## How it works

**A fight is the same every time.** The same two towns end the same way, whatever the seed (80 of 80) and whoever stands left (30 of 30); only with both yards upside down, which should mean nothing, it is another one who wins one time in five. So nothing is ever played twice: every fight is another pair of towns, and an answer once known is kept for good (`build/lab/results/<ruleset>/answers.jsonl`). What there is to be unsure about is less luck than which towns happened to meet.

**How a fight went says more than who won it.** The lead is what part of its army's health the winner had left, squared: an army a little stronger than the other has a good deal left, and by the square it goes along with how much stronger it was. Strengths fitted to it foretell the winners of other fights better than strengths fitted to who won, out of as many fights.

**Strength.** A house is worth its copper times what a copper of its kind is worth (`tools/lab/model.py`), and that may grow or fade as the armies get bigger: rain on a crowd is worth more than on three units. A town is the sum of its houses; a hero adds copper of his own, a commander's rule multiplies the houses it is for. All of it is fitted together to all fights between whole towns, so a unit is not blamed for its price, how many a house sends, merging, neighbours, its column or its company. A unit nobody has seen much of is taken to be average until fights say otherwise, which is also why an interval may be read as it stands, however many units there are.

**The trials** take turns by their share of the work, not by the clock, so that a seed always gives the same row of fights:

| Trial | Asks | How |
|---|---|---|
| `units` | what is a copper of each worth? | towns of random houses from the first rounds to the last, no commander, matched to be about even; whoever is least known comes most |
| `duels` | who counters whom? | one kind on each side, same copper, nobody next to his own |
| `tiny` | do the smallest fights end? | one house of the first tier on each side |
| `commanders` | what does he add in a fight? | the same houses on both sides, one side with him and the other with more copper; rule and hero apart |
| `merging` | three houses, or the one they merge into? | the same town both ways, well laid out, with room in the yard and without |
| `yard` | does it matter where houses stand? | the same town with everybody in his own column and with front and back changed over; laid out for neighbours and without any |
| `meta` | how is it best played? | see below |
| `table` | who beats whom, played well? | the best plan of every commander against every other, at one round after another |
| `equals` | is it the commander or his plan? | everybody against everybody once more, all by the same plan |
| `swaps` | is a unit worth as much in a real town? | good players' towns with all houses of one kind changed for another of its price, against themselves as they were |
| `runs` | does one come back after a lost round? | whole runs of good players side by side, who meet others of about their record, until ten wins or five losses |
| `rivals` | how fast do towns overtake each other? | the same two players against each other in every round |
| `rematch` | how much is luck? | fights of rivals once more, sides changed over and yards upside down |
| `health` | what does the yard matter, and is the game sound? | good players' towns against themselves: as they are, laid out anyhow, without neighbours, front and back changed over; and against the game's own scripted player |
| `economy` | which choices matter? | the best plans with one habit changed, and every commander with another's plan, against themselves as they were out of the same shop |
| `styles` | is there another way to play? | the best plans bent to one sort of unit: a faction, flyers, houses that send many |

**The search.** A plan says what a player likes, how many scouts he keeps, how much he rerolls, whether he goes for pairs or for one faction, and how he lays out the yard (`tools/lab/player.gd`). It is played through the real shop, so every town is one that could have been bought. Each generation breeds some six hundred plans for all commanders against a field of one good player for each, judged by what the model says their towns are worth. The best new plan of every commander then fights for real, the model learns from it, and those that do best stay. What hangs on how well players play (everything from `table` down but `swaps` and `rematch`) is reported from the last third of the search only.

## Reading the report

- **Round 3, 6, 10:** what a copper of a unit is worth in armies as big as they are then, over the average of its tier and level, the best and the worst of them left out. x1.50 is as good as half as much copper again. Brackets are 95% intervals.
- **Overpowered, underpowered:** at least a quarter off, 95% sure. **Strong, weak:** at least a tenth. **Fair:** within a quarter for sure. **Unclear:** run it longer.
- **Each doubling:** what that is multiplied by each time the armies double, where it grows or fades for sure.
- **Swapped into good players' towns:** the same by those fights alone. Where it is far from the rest, look at the unit yourself.
- **Hero, in copper:** as good as houses for so much. **Round 2, 5, 8, 11:** rule and hero together, as if the town had so many times its copper.
- **Wins against the others:** the chance to win a round against the best plans of the other commanders, all rounds alike. **Wins in a run** follows from it.
- **The same plan for everybody:** a commander who does much better by it than by his own has not been understood by the search yet; one who does much worse needs a plan of his own.
- **Copper in the yard:** what a rule that saves or steals copper comes to, a merged house counted as what others pay for it.
- **In the mix nothing beats:** how often each would be played if everybody knew all this and nobody could do better by changing over. One commander alone means he dominates; several mean they check each other.
- **From round to round:** a comeback means that whoever lost a round has a fair chance in the next. After a loss one meets others who lost, so even odds there are the game's doing; the rivals, who never meet anybody else, show how much of it is the towns.
- **Spikes:** how far a town moves against all others from one round to the next, by the model.
- **To try** multiplies all a unit fights with by one over what it is worth. It is a first guess for `whatif`, not a verdict on how to change it.

## How far to trust it

`lab.py check` puts the lab to tests with known answers: strengths planted in made-up fights are found again; a town against itself comes out even; the copy fights as the game does; a trial that is cut off comes to the same end; two halves of a trial differ by no more than their error bars say; a unit made better or worse in secret is found out. Every trial, the report and the what-if are also gone through once with made-up fights, so that a change to the game that breaks one of them shows at once.

An hour on three slow cores plays 9,000 fights. Then most units are known to 15% in the middle of a run, and a commander to 12 points. Intervals halve with four times the fights.

### Limits

- **Real people** may find what the search did not. It knows no more than its plans can say: it does not plan a merge rounds ahead or read the foe. What a house gains for good it reckons with when it buys (it feeds and trains where that is worth more than another unit), but it never buys a trainer only to sell it again. The yardstick is the game's own scripted player, which it should beat clearly.
- **Growth is a straight line** in the model: so many percent each time the armies double. A unit that turns good all at once, when there are enough of something, is blurred.
- **Who counters whom** is not in the strengths. The report says how much of it is left in mixed towns; if that ever becomes a lot, the search will miss plans that live on it.
- **A commander's rule** is known to the search by weight, column, range and full lines (`SIDES` in `model.py`). A rule that hangs on something else counts the same for every house until that is added.
- **Every round counts alike** in the search, and the foe is one of the best players, not one with the same record.
- Different processors may round differently, and a result is only kept for the engine it was made with.

## Code

| | |
|---|---|
| `tools/lab/lab.py` | the commands |
| `rules.py` | versions of the game, changes laid over them, fingerprints |
| `pool.py` | several Godots at work, and the answers on disk |
| `fast.py` | whether the port in `rust/` may play the fights |
| `bench.py` | the trials in turn, and the journal by which they go on |
| `trials.py`, `meta.py` | what is tried |
| `model.py`, `stats.py` | strengths and the arithmetic |
| `analysis.py`, `report.py`, `versus.py` | what it all says, on paper, and against another version |
| `balance.py`, `builds.json` | the look at packs, commanders and pairs, with players of its own |
| `towns.py` | what towns look like, and whether merging pays |
| `check.py` | the lab's tests of itself |
| `worker.gd`, `fight.gd`, `player.gd` | the part that runs in the game |
| `tests/lab_check.gd` | whether all this still fits the game: under a minute |
