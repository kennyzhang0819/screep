# Rounds: your town against everybody else's

Versus on the title page. Start is [the zombie run](zombie-run.md), the same rules against fifteen armies one sees, in three acts. Symmetric PvP that needs nobody online, in the way of Super Auto Pets, with the shop of an auto-battler and houses that send units down a lane ([missions/design.md](missions/design.md)). Pick a hero, build a town without a clock, lock it in, and it fights the town somebody else had locked in at the same round. Numbers are in `sim/rounds_defs.gd` and `data/rounds/`; how far they are balanced, and what counts as that, is in [balance/2026-12-29.md](balance/2026-12-29.md), for twelve plots in [balance/2026-12-29-twelve.md](balance/2026-12-29-twelve.md), and for the packs of the heroes in [balance/2026-12-29-heroes.md](balance/2026-12-29-heroes.md).

**Start, the campaign, is the main mode:** a hero, a unit or a rule has to work and be fun there first, Versus comes second.

## A run

- **Ten wins** end it well, five losses end it. After the tenth one may go on (**endless**) with the same town and the lives that are left, to see how far it goes; the most wins with each hero are kept (`view/best.gd`). Past the rounds the pool has, scripted towns stand in, whose houses gain levels at the pace at which copper comes in (`Bot.town_of`), so it gets harder until everybody has nothing but the highest level.
- **Build:** as in Super Auto Pets, every round brings 10 copper and every house costs 3, whatever its tier. What is left is gone in the next round. The shop has five houses, drawn up to your tier from the some 26 of your hero's [pack](#heroes-and-their-packs). Buy or reroll.
- **Tiers:** there are five, four to six units of your pack in each, by what a copper of them is worth in a fight. **A new one opens every 3 rounds**, in rounds 3, 6, 9 and 12 (`TIER_OPENS`), by itself and for nothing. Every **scout** one buys (Watchpod, Gazer: `scout` in `data/rounds/houses.json`) brings the next one nearer by a quarter of a round (`TIER_ROUND`, `TIER_SCOUT`), so 4 of them bring tier 5 in round 11 and 8 in round 10, and what it opens is on offer from the next reroll. Scouts cannot attack and sell for less than they cost, so whoever hurries is weaker for it now. They counted as long as they stood in the town at first: two of them for the whole run were worth so much more than their price that nobody did well without (54% of runs won against 8% with one and none with none). The box beside Reroll shows how far it is to the next tier, a box for each round, bright for what has come in and dark for what comes with the next round.
- **Why every 3 rounds:** they opened in rounds 3, 5, 7 and 9, which was found too fast. The last tier is now the finish of a run that goes well, and the price is that fewer see it: a run ends after ten wins or five losses. By the lab's players, for whoever wins half of his rounds and for whoever wins 65% (as good ones do against the towns that ship):

  | Tiers 2 to 5 open in rounds | See tier 5 | Fight twice or more with it | Of those with ten wins, see it |
  |---|---|---|---|
  | 3, 5, 7, 9 (before) | 60%, 87% | 48%, 80% | 100% |
  | 3, 5, 8, 11 | 35%, 70% | 28%, 58% | 97%, 93% |
  | **3, 6, 9, 12** | 25%, 57% | 20%, 43% | 90%, 80% |
  | 4, 7, 10, 13 | 16%, 39% | 13%, 27% | 71%, 57% |

  A round more of shopping still wins 70% of fights in rounds 10 to 12 and 67% in 13 to 15 (75 and 66% before), so nothing stands still. Tier 5 is worth some 10 to 20 points of victories in the very round it opens, and over 20 after that, however late it comes: one copy of it is as good as a level 2 of tier 2 or 3 on the same plot, and six beat a level 3 of either in 98% of fights.
- **Who ends a build:** four units of the last tier lift everybody of their sort in the whole army (`aura` with `army` and `for` in the pack JSON): Canopy Ark the flyers (attack speed), Brood Nest the light units (attack speed; in the shared shop only, since the Brood Hive took its place among the Beasts), Elder Bloom the plants (damage), Mammoth those who fight up close (damage taken). They are a finish for a town that leans one way, not a set to collect. So that they decide nothing alone: two of one add nothing, neither does it lift itself, and it ends the moment the unit dies. Whom one lifts wears a chevron in its colour beside his bars, and the unit itself three of them and a ring (`view/extras/finishers.gd`). The bonus reached 5 tiles and was half as big at first, which was worth two points of victories; now a town with half of its copper in flyers or plants is worth finishing. One of light units or melee is stronger with it by 4 to 14 points and still wins less than half. How much each does was set by such towns against good mixed ones in rounds 10 to 14 ([balance/2026-12-28.md](balance/2026-12-28.md)).
- **Counters:** a good mixed town that gives four or five of its plots to the right answers still beats each of them.
- **In the hand** (`taken` in `view/rounds_view.gd`) is what is dragged, or else the one unit that is selected, by a click or a tap. What it is held over is `target`: a plot, Freeze or Sell. Mouse and finger do the same, and everything can be done either by dragging or by two taps, one on the unit and one where it goes.
- **Buying** is letting go of a unit from the shop over a free plot, or over one it merges with or that eats it; or a click on it and then on that plot. A click on it alone, or letting go anywhere else, buys nothing. **Feeding by clicks takes two on whoever eats it:** the first only points the arrow at him and says what he would gain, the second feeds him; so nobody is fed by who only wants to look (`_feeding`). A plot also counts when one just misses it (`plot_near`), by more for a finger.
- **Moving and merging** go the same way from plot to plot. Dragged onto one it does not merge with, both change places; a click on such a one selects that instead.
- **Freeze and Sell** are one place beside the shop (`pad_rect` in `view/rounds_hud.gd`), there while something is in the hand: Freeze, or Unfreeze if it is frozen, for a unit from the shop, and Sell with what it brings for one from the land. Click it, or drop the unit on it. The shop stays as it is meanwhile: a unit of the land let go over it goes back to its plot.
- **The arrow** (`view/arrow.gd`) goes from what is in the hand to what it is held over, in a colour for what would happen: [motion.md](motion.md#touch-and-the-arrow).
- **Buying at once:** a click with Shift, Ctrl or Cmd on a slot, a free one too, buys it and merges it with one of its kind that takes one more, the furthest merged first (`takers`). Without one it goes to the free plot nearest the front: the right column from the top down, then the next; on a full board it then does nothing. macOS sends a Ctrl click as a right click with Ctrl, so that does the same (`_buy_in_front` in `view/rounds_view.gd`).
- **Freezing** (the place above, or a right click on the slot) covers it in ice and keeps its house through rerolls and into the next rounds, until it is bought or unfrozen the same way. So can what comes after the shop's slots, stolen or for a new level: without it that is gone with the round.
- **Plots:** nine, three columns deep and three rows high, squares of five tiles laid on our side of the battlefield (`plot_at` in `sim/rounds_defs.gd`), the right column in front. There were twelve of four tiles until version 21, and sixteen until version 19: with so much room a good player had no reason to merge ([balance/2026-12-29-twelve.md](balance/2026-12-29-twelve.md)). A house's units stand on its plot while one builds, and that is where they start from. A plot has the colour of its house's tier (grey, green, blue, violet, orange), as in the shop. Drag any unit to move its whole house. Who stands next to whom means nothing.
- **Order matters by itself:** walls in front, short guns behind them, healers and long guns at the back. No rule says so and no plot gives a bonus for it; it follows from what the units are, and `check_order` in the tests keeps it so. What makes it, each found by trying (an army in order against the same one back to front, even before):
  - Those who fight up close are **walls**: much health, little damage, slow. When they hit as hard as guns do, losing the front cost as much as losing the archers behind it, and a quick one placed at the back was in front again in two seconds.
  - Those who shoot are **frail and hit hard**, so whoever is met first had better not be them.
  - **Reach** goes in two steps: 3 to 5 tiles for the middle, 7 and more for long guns, against five tiles from column to column (`PLOT`), which close up once the first have met somebody. From the back a long gun fires over everybody, a short one has to walk.
  - **Whoever fires blocks the way** and a unit stays with whom it began on: see [Bodies and targets](#bodies-and-targets).
  - The plots lie **near the middle** (`EDGE`): 8 tiles are between the armies, as with any grid before. Three columns of five tiles take 15 where three of four took 12, and the land did not grow, so the plots begin 2 tiles from our edge and not 5. With 6 or 8 the order is worth the same (an army in order wins 70 and 69% against itself back to front), with 14 little (20 of 36): walls walk under fire while those behind trail out of reach.
- Measured with everything of the pool, 3 walls, 3 guns, a support and 2 long guns: in order an army wins 64 of 90 against itself back to front. Tier for tier it beats walls alone (20 of 30) and is even with guns alone (15 of 30). Whether healers or long guns are the very last hardly matters.
- **The march:** both armies start on their plots and walk straight ahead to the middle at the pace of their slowest, until the first has somebody in reach, is hurt or is there (`marching` in `sim/clash_side.gd`). So what one laid out is what meets the enemy, a second or two in. Healers stay behind the first by 2.2 tiles for every column they were put back (`DEEP`). Only Old Mole's back column does not march: it comes up behind the enemy's plots.
- **Room to come round:** the land is 42 by 27 tiles, with two tiles behind the plots on either side (it was 56 until version 19: nothing happened back there), and six tiles of open ground above and below the plots (`MIDDLE`). Space alone changed nothing: everybody walked straight at the nearest enemy and queued behind his own front. Now they come round and meet the enemy's flank: see the next point. What that did to fights: [balance/2026-12-28-land.md](balance/2026-12-28-land.md).
- **Nobody stands about:** as long as there is somebody he can hit, anywhere, whoever has a weapon fights him, goes to a place from which he can, or does his own job. Somebody undetected counts like anybody, he is only hit for less. Who can hit nobody that is left (ground-only units under flyers) goes after the nearest of them. How:
  - Who has nobody in sight makes for whoever is nearest *now*, looked up every third of a second (`_go_on` in `sim/mission_auto.gd`), not for where somebody was. Nobody gathers at home first, whoever gets up in the middle of a fight neither.
  - Whose way is shut for the next 5 tiles by those of his own who stand and fight looks for the shortest free way to the nearest free place from which he can hit **anybody** (`sim/clash_paths.gd`: cells of half a tile, which both sides know for 8 ticks). Flyers and giants do so among their like. No two go for the same place. He keeps to it while it is free and still leads to somebody, and takes whomever he gets in reach on it.
  - Who is held up leans over his own, a shooter half a tile farther than his reach, a fighter a fifth (`LEAN`, `CRANE`; a flamer not at all).
  - Who finds no way within 8 tiles of the straight one twice, about two seconds, slips through between his own, and out of what they have built round him, never through the enemy. Where there is no free place to hit from either, he waits close behind and looks again every second.
  - Who runs in fear is no wall, and does not shove the others home.
  - It is measured with `python3 tools/lab/idle.py`, over a thousand fights with who, when and why, and held by `tests/rounds_idle.gd`. Before (2 January 2027) those with a weapon stood about for 6% of the time they had somebody to hit, in some fights half the army for a minute; now 0.7 to 0.9%, and nobody for more than about 14 s on nine plots ([the worst fight before and after, still on twelve](images/nobody-stands-about.png)). What is left is long ways round, and places in the second row where there is no room.
- **Merging** is as in Super Auto Pets and never happens by itself: drop a unit, from the shop or from its plot, on another of its kind, **whatever the level of either**. What was bought is one copy; the copies of both add up on the plot it was dropped on. Three are level 2, three more, dragged on one by one or together, are level 3: six in all (`MERGE`; two and four for the Duplicator, whose levels send the units of two and of four).

  | On the plot | Copies | Sends |
  |---|---|---|
  | level 1 | 1, 2 | the units of each copy |
  | level 2 | 3, and 4 or 5 with one or two **charges** | the units of its three copies, each with 10% more health and damage, and beside them the level 1 units of each charge |
  | level 3 | 6 | the units of all six, each with 20% more |

  - **The Duplicator** needs 2, and 4 for level 3. His level 2 sends the units of its two copies, but **his level 3 is a level 3 like any other, the units of six** (`R.level_units`). When it sent four, he paid less for less: at the full price for the unit of a new level he won 22% in Versus and 20% of zombie runs.

  - **A unit for a new level:** one that reaches a new level brings another to the shop, at the full price (`_offer_next`). It is of the tier above the one the shop has open, but of the last only once the shop has that too (`GIFT`, `GIFT_FROM`, `GIFT_LAST`: [which tier](#which-tier-a-new-level-offers)), out of the pack he plays. It has a slot of its own after those of the shop, with a rim of gold, through all rerolls, for this round or for as long as it is frozen: so whoever merged with his last copper freezes it and buys it next round. It flies there from the plot that earned it (`fly` in `view/rounds_hud.gd`). A charge brings none, nor does a level 2 put on a level 1. Until version 20 it was a tier above its own unit's and free; a choice of two was tried and may come back.
  - **A house keeps** its `level` and its `parts`: 1 as it reaches the level, and one more for each copy put on it since (`R.copies`, `R.stage` turns it back). So a charge is worth all it cost at once, and goes into the next level when that is full. No copy ever makes a town weaker (`check_worth` in the tests).
  - **Level 3 is full:** what is dropped on it, or it on another, changes places as any two do, and the shop does not sell onto it.
  - **What is over** stays on the plot it came from, as a house of so many copies: 5 on 5 is a level 3 and 4 copies, a level 2 with one charge. It keeps its growth, and its part of what was paid.
  - **The label** of a house is on the lower edge of its plot, over the units, the same size on all of them: `Lv. 2` and a box for each copy the next level takes, full for those that are there, as in Super Auto Pets. So one from the shop has one box of three full, and a fresh level 2 none; level 3 is the last, in gold and with no boxes (`label_of` and `_draw_label` in `view/rounds_view.gd`). With something in the hand, every plot it merges on has a thick frame, and the label of the one under the pointer is as it would be (`would_be`): a box that would fill blinks, and a new level makes the whole label blink gold. A box that was just filled is bigger for a moment, and a label with a new level lights up and hops. The label of a house in the hand goes with it. The card says the same in words: `Lv. 2`, `1/3 to Lv. 3`. The dots over units of level 2 and 3 are only there in a fight, where nothing has a label.
  - The variants of the packs are not in rounds, to keep the start simple.
- **Fight:** one clash, nobody commands. The camera glides from the town to the armies (`GLIDE`): it shows 52 by 22 tiles at least (`_look`), and the rims of the land, where few ever go, may lie under the clock, so that units are drawn no smaller than on a small land, then it says Ready... and FIGHT!, under a second (`READY`, `OPENED` in `view/rounds_view.gd`). Undetected units with stealth are drawn half transparent, on both sides, and whole as soon as the enemy detects them. All units of both towns are there from the first tick, and nobody comes later: a house sends `units` of them (`data/rounds/houses.json`). On the land is nothing but the two armies. **Whoever has nobody left loses.** Everything counts: supports, units that are there only for a while, the guns and walls they set down, shells of the Stoker about to get up, and a unit that is led astray by the enemy; only mirages do not. So a bar at the top is empty exactly when its side has lost. Once a side has nobody with a weapon left, those of it who hide are seen, those who fly can be hit by everybody (`routed`), and the clock stands still until they are cleared away, for `CLEARING` seconds at most.
- **The clock:** after 60 seconds whoever has the larger part of his army's health left wins (`army_share` in `sim/clash_side.gd`, only what he came with); it is a draw if they are equal. It is there for flyers over an army that cannot shoot up. If neither side can hurt anything of the other, it is over at once, the same way.
- **Pausing:** the button beside the speeds, Space or P stops a fight and starts it again, its opening too, for whoever wants to look closely: units can be selected, the camera moved and the speed changed meanwhile. It does nothing outside a fight; Enter is Ready and Next.
- **Comebacks** are to come between rounds, from a better formation, not within a fight. There were waves, bases, a tower and a middle to hold once; whoever won the first clash won the rest, so they went.
- **Looking:** what a unit is for is told in the box at the bottom, in a few words without numbers (`says` in `data/rounds/texts.json`, the one place for all texts of units: [wording.md](wording.md)), and beside its name how many of it the house sends.
  - **Its numbers** are under the squares of the box and nowhere else in it (`numbers` in `view/card.gd`): what it was bought with, at its level, and in a bracket all that has come to it or gone since, raw and never in percent, green when it is better for it and red when it is worse: `Damage 20 (+6)`, `Armor 3 (-2)`. Growth, the hero, auras, finishers, Blood Scent, spells that take armor off, slows and blindness are all in it, live, for as long as they last. Without a change there is no bracket. Who gives it is the last line of the tooltip (`From: Elder Bloom, Growth`), unless a status says so.
  - **Squares:** attack, defense, and ability where it has one (`squares_of`). A click opens one, and it stays open and lit, its numbers up to date, until it is clicked again, or another one, or anything else (`press` in `view/card.gd`); a mouse that rests on one shows it too. Attack has damage, attack speed, range and what goes with them, Defense health, shield, armor and move speed. Pictures: [computer](images/box-numbers-computer.png), [phone](images/box-numbers-phone.png). Its name has the colour of its tier. Its statuses are icons there, one for each (`STATUS` in `view/card.gd`, drawn by `tools/pixel/status.py`), with a tooltip; what a bracket says is no status. The same icons stand small over the heads of units, at most `MOST` of them, if the setting Status icons is on (it is off at first, as are Energy bars; Health bars show over damaged units only). One opacity for all of them is set there too, with a sample under it. A new status needs its icon. Under the picture are its health, shield and energy as numbers.
  - **Selecting:** pointing at the shop shows what is on offer there; anywhere else only a click fills the box. Units are selected the same way while building and in a fight: a click, a box, Shift+click to add or take away one, a double click or Ctrl (Cmd) + click for all of a kind in view. **Theirs are selected just as ours are**, units and structures, in a fight and in the shop where they are seen (`_pick_theirs`, `watching` in `view/rounds_view.gd`): red rings, and a tile for each in the box. Never both sides at once: a box over both takes ours, and structures only come along where a box holds no units. While building, a click on a plot shows its unit, and a click in the shop shows what is on offer. So do the keys 1 to 9, for the slots from the top down, what is stolen or for a new level after the shop's; the same key again puts it away, and the slot has a light frame meanwhile. A click on the floor or Escape puts the box away. The speed is at the top, under the clock. A click takes whoever is drawn in front there, of either side, else the nearest within reach (`_under` in `view/rounds_view.gd`). What units set up on the land has the same box, with its texts under `structures` in `data/rounds/texts.json`; a mine, which is no body, is known by its place (`mine_looked`).
- **The shop** is a column down the left side, next to the land one drags to. On a phone it is the same column, closer together, and the speeds of a fight go down the right side ([motion.md](motion.md#touch-and-the-arrow)). At its top are the hero's picture, with the sign of the pack he plays and both their rules in a tooltip, and the copper with the tier right under it. At its bottom Reroll and Ready have a row each. Between them the slots are scrolled if there are more than fit. There is no banner: the round and the score float over the land at the top, and so do the clock and both armies' health in a fight. The menu button is in the top right corner. Houses are shown as the unit they send; the buildings are not drawn for now.
- **No fight pays anything.** So a lead does not feed itself, and a town can be checked from what was bought, without playing a fight.

### Which tier a new level offers

At the full price a unit of an old tier would be no reward for whoever merges late, so it goes by the shop's tier and not by the unit's own. Looked at three ways on 29 December 2026 by the lab's players, with copper that does not carry over (`tools/lab/towns.py --effort 0.6`, 720 fights a number, give or take 4 points; a hero 8). They freeze what they want and cannot pay:

| | Whoever merges beats whoever spreads, rounds 6, 9, 12 | Of runs that win half (65%) of their rounds, see tier 5 before round 12 |
|---|---|---|
| Until version 19: free, a tier above its own, copper carried over | 80, 76, 64% | as the shop has it |
| A tier above the shop's (`GIFT_LAST` 5) | 59, 66, 63% | 54% (81%) |
| **The same, but tier 5 only once the shop has it** (`GIFT_LAST` 4) | 59, 63, 63% | 5% (9%), by scouts |
| A tier above its own, never above the shop's (`GIFT_FROM` 2) | 55, 63, 58% | 7% (14%), by scouts |

With stealth in place of invisibility merging wins 56, 58 and 58% by the rule as it is. So tier 5 stays the finish of a run that goes well. Without that limit it was on offer from round 9 on, and three in four had bought one by round 10. The Iron Sergeant, who pays nothing for it, wins 38 and 39%; with 1 more copper a round (`income`) he won 51%.

## Big armies

**A town sends 120 units at most** (`LIMIT` in `sim/rounds_defs.gd`), whoever its hero is. Past it houses send fewer and stronger ones: nobody sends more than so many, so the biggest crowds shrink first and who comes in ones and twos stays (`muster`). Never less than one. A unit that stands for several has the health and damage of all of them together (`bulk` on the unit, part of `rank_power`), and heals, shields and casts so too, but it is one body: one stun holds it, one blow that is too big is wasted on it, and armor counts once against its harder blows. Its young are as much stronger (`_add_like`). A caster weighs it for what it stands for (`stake`). Whatever comes up in the fight is not under the limit: the young, guns, mirages and what comes out of an egg; each has a limit of its own.

A good player's town has some 40 units in round 3, 72 in round 6, 89 in round 9 and 93 in round 12, about as many as on sixteen plots. Two things make it so without making anybody stronger:

- **More and smaller:** a house sends more units than it once did, each with only a part of the health and damage of its kind (`units` and `might` in `data/rounds/houses.json`). An army is worth about its health times its damage times the square of its number, so `n` times the units with `1/n` of both are as strong as before. The light ones became many; the giants stayed one or two, to stand out. When every copy came to keep its units (version 19), all houses of three and more went down by a third (12 to 8, 10 to 7, 8 to 5, 6 to 4, 4 to 3, 3 to 2), and their `might` up by as much.
- **Every copy keeps its units,** for every kind alike: a level 3 of Titans is six Titans. So nobody is worse off for a merge, not even those who count by the head (a Dart Wasp is one blow, a Marksman has an ability each), who needed an exception while level 3 was three times the units. What a level adds is quality: 10% and 20% (`LEVEL_MULT`, `TOP_MULT`), which is worth 1.1 and 1.2 times its copies. With 25 and 50% whoever merges won 75, 71 and 66% against whoever does not in rounds 6, 9 and 12, with 10 and 20% 67, 67 and 58, most of that through the unit a new level brought for nothing until version 20.

Health and shields are rounded to multiples of 5 after that (`R.even`), and costs of energy are written so.

`might` goes through `rank_power` (`sim/squad.gd`), so it also counts for what a unit heals, shields and casts. Regeneration, armor, stuns and slows are not scaled: kinds that live on them need a lower `might` (Snapper). Changing `units` means setting `might` anew: let the kind fight a few others beside the same small army, before and after.

A fight of 75 to 100 a side takes about 10 ms a tick, as much as a full match, and drawing it takes longer than that ([performance.md](performance.md)). Go no higher without making that faster.

## Bodies and targets

As in StarCraft II, from Liquipedia's page on automatic targeting and Blizzard's answers about pushing:

- **Only the idle are pushed.** Whoever attacks or heals stands as if on Hold (`plants` in `sim/squad.gd`): neither his own side nor the enemy moves him. Those behind walk round, for as long as it takes, which is how a surround forms and why melee units behind guns come too late. Before, wolves round a guard shoved one another and the guard's friends shoved him, up to three tiles in twelve seconds.
- **Whom a unit fights** (`_unit_target` in `sim/clash_side.gd`): with somebody in reach it stays with him until he is dead or gone, unless somebody more dangerous comes in reach. Without, it takes of all within 5 tiles, or its reach if that is more (`SCAN`), the most dangerous, and of those the nearest.
- **Danger** (`danger`): first who can hurt this unit or casts what hurts, then those who are only there for a while, last healers, scouts and who cannot reach it. A guard does not fear a unit that shoots only at flyers.
- **Stealth** (`hidden`, `undetected` and `STEALTH` in `sim/squad_defs.gd`): an undetected unit is picked and attacked like any other, but takes 50% less damage from attacks, after armor and before shields. Detected, it takes all of it. **Only those detect whose job it is**: Spotter, Watchpod, Gazer and its spy, and the zombies' Seer, whoever is in their radius (`sight`), and a Spotlight for as long as it lasts. Nothing else ends it: not an enemy beside it, nor its own attacks, spells or leaps, nor being hit, stunned or dragged, nor being the last of its side. So what one sees is what is true: half transparent it takes half, drawn whole it takes all, on both sides and in the shop phase too. Who has stealth only underground (Croc, Snap Mine) or for a time (Chopper, whoever is near a Canopy Ark) looks like any other the rest of the time.
- **What counts as an attack** is what armor counts against, and nothing else is asked: shots with their splash, sweeps, lines, rays, flames and bounces, drones and stings, thorns, a charge, a blast on death and the ground it leaves burning, mines somebody lays, and all guns and walls that are set down. Auras do no damage of their own. **Spells** are all abilities, the Snap Mine's missile, the bomb of a Raider, and the fire of an ability on the ground.
- **Spells** are dealt in full: armor and whatever else takes a share off a blow and stealth do not count, and whatever else a spell does (slows, stuns, roots, pulls, mind control) works on undetected units as on others. Shields still take it first ([units/kits.md](units/kits.md#spells)).
- **Not taken over:** the Colossus, the Immortal and the Siege Tank pick the next one near the last; which of two weapons fits; priorities of single units (all of ours are alike but for the above).

- **The Pollen Mother** is the Carrier: she goes on until an enemy is within 8 tiles, launches all drones at him, and stands. They stay with him until he is dead or 12 tiles off, whatever comes, then turn to the next within 8 (`_drone_prey` in `sim/kit_plants.gd`). She counts as a fighter, not as a support that follows the others.
- **Nobody runs home:** a support with nobody left to follow goes on toward the enemy.

## The pool of units

Every fighting unit of StarCraft II's ladder has its like in the shared shop ([units/parity.md](units/parity.md)), 49 of the 55. What those did there by hand, they do by themselves here: the Gunship hides when it meets somebody, the Snapvine lays its trap under a crowd, the Gazer sends its decoy, and the Seed Gate, whom nobody loads, spawns Thornblades. The casters have up to three abilities on one energy bar and cast what is worth most ([units/kits.md](units/kits.md#abilities-and-moving-them-between-units)): Sporecap, Marksman, Sporecaller, Bloodsucker, Hacker, Bulb Ward and Snapvine. `might` of the 25 newest was set so that two houses of one are even with two of the average of its tier in a small army.

## What a house gains for good

As in Super Auto Pets, a cheap unit can be built up over a run until one does not want to sell it. A house carries two numbers, in percent of its health and of its damage: `grown` and `honed` (`gain` in `sim/rounds.gd`). Every unit it sends has them. They are added to what a hero's rule gives, not multiplied.

- **Kept** in the run and in a saved town, where a missing one is 0. Moving is free. Merging keeps the higher of the two, of health and of damage each. What is left over after a merge keeps its own. **Selling loses it.**
- **At most +100%** (`FULL`), and +300% for one cheap unit of the Beasts and the Plants (`most`): Snapper, Twinbud. Humans gain 45%, their three ranks. These are the units to build a run on. Their box says `Can gain more than others.`
- **No percentages in the box, and nothing on the board:** the box shows what came to it raw and in brackets, `Health 640 (+635)`, with `From: Growth`. A unit is a little bigger for it (19% at +100, 41% at +300). A house that gains hops. While a unit from the shop is in the hand, whoever would gain by it has a green frame, and once the arrow points where it would happen, `+30%` on it says how much (`gains`); over one that eats it the arrow is pink (`gainers` in `view/rounds_view.gd`).

| Pack | How | Who |
|---|---|---|
| Beasts **eat** (`feeds`) | A unit from the shop that is dropped on them is eaten: +30% health and damage. It costs what it costs, a free one nothing. One of their own kind merges as ever; from a plot nobody is eaten, the two change places. Needs no free plot | Snapper (1), Glaive Bat (3), Gobbler, Devourer (4) |
| Humans **rise in rank** (`ranks` of the pack) | A house gains a rank for a fight that one of its units survives, and one house for a lost fight; three at most, +15% health and damage each | all of them, see [Ranks](#ranks) |
| Plants **grow** (`grows`) | each round they are kept: +10% health and damage, the Twinbud +15% | [six cheap ones](#the-plants-pack) |

- **Buying a Tinkerer, placing it and selling it again** promotes its neighbours for 2 copper. That is a way to spend copper, as food is there, and ends with the third rank.
- **Copies are young:** what Night Agent steals, what the Copy Vine offers again, what a new level offers. **In a fight**, whoever stands in for a unit or comes from it (a mirage, a double, what gets up again, who hatches, a mothling, the Archers in a Battle Bus) has what that unit had; only the Thornblades of a Seed Gate have nothing.
- **Only his own pack's:** a unit that Night Agent stole out of another pack, or from an enemy of Start, neither eats nor grows, and has no rank. One of his own faction does all of it.
- **The ladder of tiers is flatter for it:** in round 12 one fresh unit of tier 5 did on a plot what seven copies of tier 1 do, so nothing could be built up against it. Tiers 1 to 3 have 40, 20 and 5% more `might` since. What it comes to is in [balance/2026-12-29-growth.md](balance/2026-12-29-growth.md).

## Heroes

A hero is one rule that bends one part of the game: shop, money, grid, merging, army, fighting or death. He has no troops of his own; everybody rolls from the pack he plays. The page on which one is picked is told of [below](#picking-a-hero). Every face is a bust of 32 art pixels, drawn at that size and not shrunk to it, from `tools/pixel/rich/portraits.py`, so all have one scale; a new hero needs one. There are eight so far, in `data/rounds/commanders.json`. **Nobody has a champion of his own for now:** they were worth from half a copper to 38, which decided more than the player did ([balance/2026-12-27.md](balance/2026-12-27.md)). The Dragon and the Shepherd, who are nothing without theirs, wait in `shelved.json`, which only the tests read; `hero` still works. So do **Old Mole** and **Iron Sergeant**, until a small set of heroes is balanced: their rules, art and tests are kept (`unshelve` in `tests/rounds_check.gd`), a town or a best result of theirs on disk is passed over.

A rule has a name (`trait`) and should fit in a short sentence (`rule`, worded as [wording.md](wording.md) says), change what one buys from the same shop.

**A new one** is an entry in the file. The words the code knows: `steals`, `repeats` (shop), `free_rolls`, `income`, `hoard` (money), `line`, `digs`, `plots` (grid), `merge`, `level_price` (merging), `brood` (army), `dig_in`, `web`, `roots`, `husks` (fighting and death, from `sim/mission_knacks.gd`), and `hero`. Some are numbers:

| Word | Value |
|---|---|
| `repeats` | what the unit bought last costs in the last slot, once a round. It was there for the full price after that: with a free unit for every level that made him a machine (89% of rounds) |
| `free_rolls` | how many rerolls of a round cost nothing. They were free for as long as nothing was bought once: whoever can roll for ever finds whatever he wants, and there is nothing left to decide |
| `line` | the damage a full row or column adds; whoever is in both has it twice |
| `income` | copper a round brings him beyond `INCOME` |
| `steals` | how many units he is offered for nothing after a fight he has won, all of one kind that stood in the army he beat: of the one that is the furthest merged of those he has, else a random one, and one he has at the highest level only if there is no other (`_steal` in `sim/rounds.gd`, `R.spoils`). One rule for both modes; in Start he has orcs, zombies and dragons by it ([zombie-run.md](zombie-run.md#what-night-agent-steals)), in Versus units of the other town. As many as make a level 2, so each theft is a whole house. Nothing for a lost fight or a draw |
| `digs` | how much more health and damage those behind the enemy have for every round of the run |
| `level_price` | what the unit offered for a new level costs, the price of any unit for everybody else |
| `brood` | when light units spawn a second time (`after`, seconds) and with what part of their health (`hp`). They count under the limit of 120, half of each house now and half later, and lie on their plots meanwhile, as the Stoker's shells do (`wave` in `husks`): nobody can hit them, and she has not lost while they are to come |

Anything else needs a few lines in `sim/rounds.gd` (building) or `sim/clash_side.gd` (fighting), and a test in `tests/rounds_check.gd`.

**A new house** is a line in `data/rounds/houses.json`: who it sends, which building stands for it, its tier in the shared shop, how many units it sends and their `might`; and its texts in `texts.json`. One without a tier is in no shop but those of the packs that name it. Buildings are shared between kinds (they are not drawn for now).

### Heroes and their packs

Every hero has the whole pack of his [faction](#packs), the same as every other hero of it; what sets them apart is their rule. For two days each had a list of some 26 units of his own, with guests from other factions ([packs-plan.md](packs-plan.md#8-a-pack-for-every-hero)); the owner took that back on 29 December 2026.

- **Nobody buys a unit of another faction.** Only Night Agent has some, whom he steals from whom he has beaten.
- **Never without an answer:** `tests/rounds_heroes.gd` holds every pack to one scout, a healer (but Plants have none), guns against flyers early and late, three answers each to many small ones, armored ones and long guns, somebody to build up and somebody to end with.
- **Any hero with any pack:** `R.who(hero, pack)` with another pack than his own has all of that, and a town may say so. The game just never asks for it.

### Picking a hero

One page for every mode (`view/rounds_brief.gd`), after StarCraft II's co-op menu. Start on the title page opens it for a run against zombies (`zombies`), Versus for one against saved towns (`versus`, in `MODES` of `view/app.gd`); another mode opens it with `show_heroes(mode)`, and it hands mode and hero on to the run.

- **All eight faces** are on the left, three in a row, with the last one played picked (`user://last.cfg`; whoever is not in the game any more is passed over). On the right is the picked one, big, over his name, one plain line of what he does and the name of his pack with its sign (nothing about what a pack does: that is told of each unit): no box, no names for the rules, no sign on the faces. A click or the arrow keys pick; Start or Enter begins.
- **Again:** Restart in the menu and Play again at the end begin a new run with the same hero at once. Leave goes back to the page.
- A town in `user://towns.json` has the `mode` of its run (`start` or `freeplay` in older ones). Nothing reads it: all of them can be met.

There were two modes, Freeplay with this page and Start, which offered three heroes at random. An `offer.cfg` from then is not read.

## Packs

A pack is what a hero stands on: 38 to 41 houses, six to eleven in a tier, in `data/rounds/packs.json`, each with its tier in this pack, and what only it has. **A hero shops from all of it** ([above](#heroes-and-their-packs)). `R.who(hero, pack)` is he as he plays, made once as a run or a fight begins, and all that asks for his shop or what his pack brings asks him (`pool`, `stock`). The shared shop of 55 that was there before (`tier` in `houses.json`) is only for the balance lab's plain commander and the tests now. The plan is in [packs-plan.md](packs-plan.md).

| Pack | Whose it is | What only it has |
|---|---|---|
| Beasts | Brood Matron, The Stoker | Blood Scent, and the Titan who ends it; the Brood Hive and its eggs |
| Plants | Copy Vine, The Architect, Duplicator | [Growth](#what-a-house-gains-for-good) from round to round, and the Elder Bloom who lifts those who grow ([below](#the-plants-pack)) |
| Humans | Night Agent, Grease Monk, The Marshal | Builders, at most 12 guns and 6 other structures, the War Engine that ends them, the Battle Bus, oil |

All goes by `pool` of the hero, kind -> tier: what is on offer, in the shop and for a new level, scripted players, the colour of a tier, and whether a saved town is fair. `R.tier_of(who, kind)` is the tier to draw. Only Night Agent has units of another pack: what he steals is any unit of the town he has beaten (`R.spoils`; a scout only where there is nobody else). It can be merged with others of its kind and saved, is as strong as it is out of the shared shop, and is on offer to him only then. An entry may have a `might` of its own: the Snapper is in tier 1 of Beasts, with a `might` of 0.75 instead of the 0.88 it has in tier 2 of the shared shop, so with 325 health instead of 380, and as much less damage. Everything a card says goes by it.

What belongs to a pack is a key of its entry (`scent`), and which units it is for is said at their houses (`"scent": true`), so any unit can have it. `trait` is what the box of a unit calls it, and `icon` the sign of the pack.

### Blood Scent

`+20% attack speed for every tenth of your units that is gone, max +100%`: Dire Wolf, Quillback, Longneck, Rhino, Devourer, Pack Alpha and Titan, who all hit hard, and only for whoever plays the pack. The same wolf out of the shared shop has none. At first it was 8% up to 40, for Brute Bear and Glaive Bat among others, and worth one point of victories; now it is worth nine ([balance/2026-12-29.md](balance/2026-12-29.md)). It adds to an aura's attack speed, it does not multiply (`_passives` in `sim/clash_side.gd`).

Who counts (`_count_lost`), so that nobody can make it out of nothing:

| | |
|---|---|
| Units the town sent | yes, each as one, a sleeping Titan and one past the limit too |
| Those that burst or sting themselves to death | gone, as anybody: a swarm in front is what it is for |
| Young, mirages, whoever is there for a while | never, neither as part of the army nor when they go |
| Led astray by the enemy | still there; gone if he falls over there |
| The Stoker's dead | gone while they are shells, back when they get up: the scent falls again |
| What comes out of an egg | takes the egg's place in the army: ten wolves are ten units of it |

**On the screen:** each of them turns redder with every step, a ring of blood lies under him and a drop beside his bars grows; at a new step all flare up at once. How much it is stands in the unit's own box, with how many are gone (`view/extras/scent.gd`). There is no counter for the army.

### Sleepers

The Titan (`wakes` {at, later}, a trait anybody may have) stands on his plot while one builds, goes under as the fight begins, and comes up behind the enemy when half of the army is gone; every further one a tenth later. His face stands under the army's bar until he comes, broken earth lies over him, and before he comes the ground shakes and cracks for `RISE` seconds.

- **Asleep** he is in no list anybody looks for a unit in: he cannot be hit, aimed at, healed, led astray or seen, no aura reaches him, and nobody marches at his pace.
- **He counts** as somebody who is left, with all his health, so a side with only sleepers has not lost, and by the clock he counts as any unit that is not hurt.
- **He does not wait for ever:** if nobody else is left who can fight, all of them come up at once; if neither side can hurt the other, they come up before anybody counts (`_judge` in `sim/clash.gd`).
- **Where:** two tiles behind the last of the enemy, as they stand just then, but at most `STRAY` tiles from their middle, so one straggler does not lead him astray. It is settled when the ground begins to shake. Several come up side by side.
- **Old Mole's** back column gives him the health and damage as anybody, and he sleeps there too.

### The three that needed mending

- **Brood Egg:** in a match it hatches 15 s into the fight, into as many beasts as a house of them sends, of the egg's level, any of the hero's pack up to the tier his town has reached, but no egg, Titan or Gazer. What the egg was given (Old Mole's bonus) they have too. It is armored, or Brood Matron would have two houses of giants for one egg. At 4 s it was the best buy in the game: a tier 1 unit whose young are of any tier.
- **Flesh Tailor:** she gathers from her own dead within 7 tiles, 1 for a light and 4 for an armored one, never from who was there for a while.
- **Devourer:** who is eaten is gone from his own side at once, without a blast, a shell for the Stoker or a scrap for a Flesh Tailor. It copies nothing: only the zombies of the squad run have tricks to copy.

**Dart Wasps** dive at flyers and armored units; once the enemy has none left they take anybody, or a fight with wolves would last until the clock.

### The later Beasts

Seven more, and the Brood Nest back (tier 5), so that both heroes can buy from Beasts alone ([more-units.md](more-units.md)). Their rules are traits anybody may have (`sim/kit_beasts_wild.gd`, drawn by `view/extras/beasts_wild.gd`).

| Unit | Trait | What happens |
|---|---|---|
| Carrion Rat, 1 | `feasts` {radius, heal, dmg, most} | Each unit that dies within 3 tiles, of either side, feeds the nearest rat: half of its health and +25% damage, four times at most |
| Clutch Spider, 2 | `lays` with `walks` | A Hive's eggs, but laid behind it as it goes, without end, and always with 3 spiderlings in them |
| Pangolin, 2 | `taunt`, `thorns` | Whoever bites it is hurt for 8, more by its house's strength (`barbs`) |
| Mind Leech, 3 | the ability `leash` with `spent` | Takes an enemy over for 10 s and is gone at once: nobody can stun or kill the captor to free him. The leech counts as lost |
| Blowfly, 3 | `breeds` {kind, n, radius, life} | 2 maggots come out of each of yours that dies within 6 tiles, but out of no young |
| Antlion, 4 | `drags` {radius, pull, heavy} | While it fights, all enemies on the ground within 5 tiles slide toward it, armored ones half as fast. Not whoever is anchored, underground or cannot move, and two pull no harder than one |
| Locust, 4 | `stalks` (tiles) | Sees 16 tiles far and goes for whoever reaches 6 tiles or more (`FAR`) or has no weapon, before all others |

- **Who has died** is known to both sides for one tick (`dead` in `sim/clash_side.gd`): mirages and whoever was eaten leave nothing.
- **Who eats** what is dropped on it from the shop (`feeds`) is lifted by a Dragon, wherever he stands: +50% damage (`lifts: "feeds"`, as an Elder Bloom's `lifts: "grows"`). The Pangolin eats too, +30% a meal, and a Brood Egg counts as two (`food`).
- **Nest and Hive:** the Hive lays strong beasts by chance and ends with its fifth egg; the Nest hatches weak young without end and is there for all the light units that attack faster by it.
- **On the land:** sand runs to an Antlion's jaws, and a leech sits on the head of whomever it has taken, in place of the Sporecap's ring and thread.

### The later Humans

Six new, and the Prowler and the Harpooner off the shelf (`data/squad/packs/humans.fort.json`, `sim/kit_humans_fort.gd`, drawn by `view/looks/humans_fort.gd` and `view/extras/humans_fort.gd`).

| Unit | Trait | What happens |
|---|---|---|
| Guard Tower, 1 | `building`, no speed | Shoots from its plot and never moves |
| Rigger, 2 | `heals: heavy`, `repairs` | Heals armored units only, and when nobody of them is hurt, guns, barricades and posts |
| Saboteur, 2 | the ability `fuse_bomb` | Sticks a bomb to the toughest enemy near, one at a time on each. It goes off with a part of all he has taken meanwhile |
| Sergeant, 2 | `drills` in the pack | Each round, one house beside its own gains a rank, see [Ranks](#ranks) |
| Prowler, 2 | `jolt` | A shock to all on the ground round it, see [Blood price](#blood-price) |
| Harpooner, 3 | the ability `harpoon` | Flies on his cable into a crowd and stuns it |
| Minelayer, 3 | `mine` with `ahead` and `reach` | Throws its mines a little short of the nearest enemy, no two on a spot |
| Walking Keep, 5 | `building`, `shelter` | While it lives, whoever stands within 4 tiles of any building of its side, itself included, takes 30% less. Two shelter no better than one |

- **Healers have a weight:** the Medic heals light units only, the Rigger armored ones, the Ambulance all.
- **A Walker** makes all other armored units attack 30% faster, wherever they stand. Its paths do not.
- **On the land** plates lie on the floor where a Keep shelters, for as long as it does.

### The later Plants

Seven new (`data/squad/packs/plants.bonds.json`, `sim/kit_plants_bonds.gd`, drawn by `view/looks/plants_bonds.gd` and `view/extras/plants_bonds.gd`), and a Dew Lens that gains by shields. The Bindweed is under [Poison](#poison).

| Unit | Trait | What happens |
|---|---|---|
| Sapling, 1 | `grows`, `turns` in the pack | A small fighter, an Oldwood after four rounds: great, slow, and it hits several |
| Dewcup, 1 | `dew` {radius, soak, time, every} | Every 3 s it shields the ally near it with the least left, of those hit in the last 1.5 s and without such a shield |
| Snaptrap, 2 | `grows`, `turns` | A Maneater after four rounds, which swallows a light enemy whole (`devour`), an armored one only below a quarter of his health |
| Sunbloom, 3 | `aura` | Allies near it deal 25% more damage |
| Tangle Lily, 4 | the ability `tangle` | Ties a group of enemies for 8 s: each takes 30% of what attacks do to any other |
| Mother Tree, 5 (`grove_mother`) | `grove` {more, back} | All others have 30% more shield from the start, and until it falls 4% of it comes back each second, hit or not |
| Dew Lens, 4 | `gleam` | +35% damage while it has a shield, its own or another's |

- **What the tied share** goes on as a spell does: no armor, and nobody passes on what he was passed. Shields take it first. Spells themselves are not shared, poison is.
- **On the land** vines run between enemies who are tied, and a drop flies from a Dewcup.

### Poison

The first build with a currency of its own ([more-units.md](more-units.md)): stacks on a body (`venom`), each of which takes 1 health a second (`BITE`), through armor and shields, for as long as he lives. It is all in `sim/kit_plants_venom.gd`; only fights of two sides know it.

| Unit | In its numbers | What happens |
|---|---|---|
| Glaive Fern, Nightthorn (1), Snaptrap (2), Maneater | passive `venom` | Each hit adds so many, times the strength of the house |
| Burstpod (2), Sporecaller (4) | `venom` of the ability | The same for all in the blast, or over the time of the rain |
| Ember Poppy (2) | `ember` | On whom it has marked every stack counts twice (`MARKED`) |
| Bindweed (3) | `seeds` {radius, reach, n, part} | When a poisoned enemy dies within 6 tiles of it, the 3 nearest to him gain half of his stacks each |
| Tangle Lily (4) | `tangle` | Whoever is tied to one who is poisoned gains a part |
| Blight Lord (5) | `reaps` {rate, max} | +6% attack speed for each poisoned enemy, 15 at most |
| Nightshade (5) | `bursts` | Its blade takes all stacks off at once, for 5 damage each |

- **Healing takes stacks off**, one for every 10 health (`CURE`): that of healers and repair posts, not what a body regenerates by itself. Whoever gets up again is rid of it.
- **It wakes nobody** and does not keep shields from coming back.
- **Seen** as drops that run down the body, one more for every 4 stacks, and a green that deepens up to 30 (`tint` in `view/extras/plants_bonds.gd` and once more in `rust/gd/src/paint.rs`); a Nightshade's blow bursts it, the more the wider. One status, Poisoned, with the number.

### Blood price

Units pay health for what they do; others gain by it, or by being low. All of it is in `sim/kit_humans_blood.gd`; only fights of two sides know it.

| Unit | In its numbers | What happens |
|---|---|---|
| Raider (1) | `toss` {pays} | 8 health for each bomb |
| Archer (2) | `cost` of its stim | 5 health for 5 s of +50% attack speed |
| Harpooner (3), Thunderer (5) | `pays` of the ability | 60 for the hook, 80 for the barrage; without a quarter more than that they do not cast |
| Rover (4) | `twice` {pays} | 3 for a second shot each time |
| Medic (1) | `rushes` {more} | Heals up to 150% faster, the lower the ally |
| Flamer (2) | `rage` {dmg} | Up to +80% damage, the lower its own health |
| Prowler (2) | `jolt` {heeds} | Shocks all round it when it is hit, and when an ally within 4 tiles pays; once in 0.6 s |
| Ambulance (3) | `swathes` {share, most, time} | Half of what it heals stays on for 4 s as a shield, 60 at most |
| Warden (4) | `tithe` {radius, share} | Heals itself by half of what others within 6 tiles pay |
| Thunderer (5) | `stands` {time, least} | At 0 health it stays for 5 s and cannot be hurt, once. After that it falls unless it is back to 10% health |

- **What is paid** passes armor and shields and never takes the last point (`pay`). It grows with the strength of the house, as health does; only the stim costs all of them the same.
- **The 10%** is there because a Thunderer regenerates by itself, which would save it every time.
- **Seen** as drops that spray off whoever pays, the more the dearer, and red steam off a Thunderer on its last stand, its one status.

### Ranks

What Humans gain for good, and the currency of a build ([more-units.md](more-units.md)). A rank is 15% (`RANK`) of `grown` and of `honed`, so everything that knows those knows ranks: `R.ranks` reads the number from `grown`, 3 at most (`RANKS`), and only for a commander whose pack has `ranks`. Nothing else is saved.

- **After a fight that was won, or a draw,** all houses rise of which one unit still stands, in a bus too. **After a lost one** only the house whose last unit fell last, of two at once the one in front; so whoever loses is not left behind twice. `honored` of `sim/clash_side.gd` names them, `settle` in `sim/rounds.gd` promotes them. The three who give ranks in the shop do so whatever the fight did.
- **The lab and the scripted players** build without fighting. They take the higher half of the houses to have come through a won fight, the highest one through a lost one, and to win every other (`likely`; a job's `fate` has them win or lose all).

| Unit | In its numbers | What it does with ranks |
|---|---|---|
| Guard (1) | `learns` in the pack | Gains two at a time |
| Conscript (1) | `joins` | Placed beside a house with a rank, gains one if it has none |
| Sergeant (2) | `drills` | Each round promotes one house beside it, two at level 2, three at level 3: the lowest rank first, then the highest level |
| Tinkerer (4) | `trains` | When placed, promotes all beside it |
| Archer (2) | passive `drilled` | +15% attack speed for each rank of its own |
| Herald (3) | `honors` | Allies within 6 tiles deal 10% more damage for each rank they have |
| Marksman (4) | `rank` of a spell | Has no ability without a rank, then one with each: Blackout, Deadeye, the strike. A stolen one has all |
| Battle Bus (5) | `best` of its `crew` | The Archers inside have the highest rank of all houses |
| Walker (5) | `hails` | +2% attack speed for each rank of all houses together |

The fight's part is `sim/kit_humans_ranks.gd`. **Seen** as one to three chevrons in the corner of the plot while one builds; in the fight, as ever with what is gained for good, only by a slightly bigger body.

### Builders

Eight units set down structures in the middle of the fight, three more are worth more beside them: 11 of the pack's 33. A structure lands so far short of the nearest enemy (`near` {tiles} of the ability, within `reach`) that it is of use, stands for 15 s (25 s if the Beacon called it) and has health like anybody.

| Tier | Unit | Sets down |
|---|---|---|
| 1 | Welder | flame gun, for 75 energy: one as soon as somebody is in reach, the next some 19 s later |
| 2 | Mechanic | lightning gun, the same way |
| 2 | Barricader | one barricade a fight |
| 3 | Bombardier | mortar, for 75 energy |
| 3 | Ambulance | repair post, every 30 s |
| 4 | Hacker | auto-guns |
| 4 | Warden | a wall of stones |
| 4 | Drop Beacon | one of five at random, every 12 s |

The Tinkerer (rate), the Herald (health and time) and the War Engine (rate of guns) lift them.

| Gun | Built by | What it does |
|---|---|---|
| Flame gun | Welder | burns all in a short cone; ground only |
| Lightning gun | Mechanic | one great bolt at the enemy with the most health in reach, flyers too |
| Mortar | Bombardier | lobs shells at groups from far away, nobody within 2.5 tiles; ground only |
| Auto-gun | Hacker | steady shots at the nearest, flyers too |
| Rocket tower | Drop Beacon only | rockets at groups, 9 tiles, flyers too |
| Barricade | Barricader, Drop Beacon | 900 health; enemies within 2.5 tiles go for it (`hold` in `D.TURRETS`) |
| Repair post | Ambulance, Drop Beacon | heals all allies within 4 tiles; two of them heal nobody twice |

- **At most 12 guns of an army and 6 barricades and repair posts** stand at once (`guns` and `walls` of the pack); with one more the oldest of its sort goes (`keep_structures` in `sim/clash_side.gd`), whoever set it down. The Warden's stones count with neither. In the shared shop only the Hacker has guns, and there is no limit.
- **A better builder makes a better gun, not more:** a gun has the `might` and level of whoever built it, in health and damage.
- **Whoever stays out of reach is safe:** guns cannot follow, and flyers are safe from two of the four. A builder with nobody his gun could hit keeps his energy.
- **Structures are no army:** they are no part of the bar or of what the clock counts (`_all`), and do not keep a side alive that has nobody left. Once nobody who can fight is left all of them fall in, or three healers behind their posts held a fight up for 45 s. A barricade is no more to be feared than a scout (`danger`), so guns shoot over it at whoever stands behind; who fights up close is held by it.
- **One barricade a fight, not one after another:** with 75 energy each an army who can only bite never got through (0 of 4 fights won, three by the clock). With one it won 20 of 24 against a town of nothing but walls and healers, 4 of those 24 fights go to the clock.
- **The Herald** (`upkeep` {cut, more}, a trait anybody may have): all structures take 20% less damage and last 50% longer; two of him no more than one.
- **What stops the abuses:** two Tinkerers do not add up, and past the limit builders are weak shooters.
- **The War Engine** (`battery` {more}, a trait anybody may have): all guns of the army shoot 60% faster while it lives, and two of it no more than one. It lost its aura of 4 tiles for that, which was weaker than a Herald's beside him anyway.

**On the screen** (`view/extras/guns.gd`): a gun comes down from above on a streak and lands with a ring and dust; it stands in a ring in the colour of its side's health bars, whose pips go out as its time does and blink for the last 3 s; then it folds up in smoke. One that a War Engine drives on glows and wears a red chevron, as those do whom another finisher lifts, and the War Engine wears three.

### Late in a fight

Units that are weak at first and strong if you hold out (`sim/kit_late.gd`, seen by `view/extras/late.gd`). All of it is traits anybody may have. Half of all fights last over 27 s in round 3 and over 35 to 39 s from round 6 on, and 3 to 13% go to the clock, so who rises is at the average of its tier after some 20 s and at the top after 30.

| Unit | Trait | What happens |
|---|---|---|
| Arbalest, Humans 3 | `rise` {every, step, most, rate} | 10 tiles, +10% attack speed every 2 s, up to +150% |
| Everoak, Plants 3 | `rise` {every, step, most, hp, dmg, looks} | +10% health and damage every 2 s, up to +150%; drawn in four sizes (`everoak_2` to `_4`) |
| Brood Hive, Beasts 3 | `lays` {kind, every, n, life} | an egg every 7 s, which hatches 4 s later into 4 Dire Wolves, 4 Puffers, 2 Quillbacks or a Brute Bear, for 20 s. After its fifth egg it falls in |
| Nurse Bee, Beasts 2 | `warms` {more} | all your eggs are laid and hatch 50% faster, the Brood Egg too |
| Drop Beacon, Humans 4 | `calls` {every, fall, life, of} | every 12 s a random structure comes down 2.5 s later, near the enemy |
| Drowsebell, Plants 2 | `lull`, an ability | enemies in a circle sleep for 8 s: they cannot move, attack or cast, and any damage wakes them |

- **Who is in an egg is drawn when it is laid,** what a beacon calls when it calls: one can see it and hope, and the enemy can break the egg. The odds are even; nothing it may be is worthless.
- **Growth is no gain by the clock:** what is left of an army is a part of all the health that was ever in it (`whole`), so an Everoak who only waits has all of himself and not more.
- **Young, eggs and structures count for nothing** (`expires`): not for the army, not for Blood Scent. A hive that is the last one alive holds its side up until its fifth egg and what comes out of it are gone, about 60 s at most, so it hangs no fight.
- **Sleepers are left alone:** nobody aims at one while somebody else is about (`danger`, `_pick`), but splash wakes them.
- **How it shows:** the Arbalest glows, smokes and sparks more with every step, the Everoak grows, an egg has the colour of who is in it and rocks and cracks, the hive withers with every egg, whoever sleeps is dim and dust rises from him, and a mark and a picture show where and what a beacon calls. With Status icons on there are also who is in an egg, how many are left and a Z.
- **What beats it:** long guns and splash (Longneck, Sky Eagle, Marksman, Howitzer, Longthorn, Sun Reed): a town with six plots of them wins some 80% against a build that waits. A quick army of short range is only even with a build of Humans or Plants, and beats eggs in 6 to 7 of 10.
- **Behind and yet the winner:** of those behind after 20 s, 16 to 22% win in the end (14 to 19% before these units), and of those behind by more than a tenth of their army 9 to 14% (6 to 10%).

### The Battle Bus

It comes with four Archers (`crew` {kind, n}, a trait beside `ports`), as strong for their kind as the bus is for its own, whose level they have too. They are in no list anybody looks for a unit in, so they cannot be hit, healed or taken; they count for the army's health, and not under the limit of 120.

- They shoot from the side of the bus with their own weapon and reach. The bus drives to the front and stands as long as one of them has a target. It counts as a fighter while somebody is inside (`fights` in `sim/mission_auto.gd`).
- Stunned, lifted or shut down, nobody fires from it; in a cloud that blinds they see no farther than it does.
- **When it dies they get out** where it stood, as healthy as they were, and fight on.
- **Led astray** it goes without them. They sit in the one that waits, and get out if its double falls. A shell of the Stoker's gets up empty, and an empty bus is no fighter.
- All light units of the army deal 40% more damage while it lives, those inside too.

### Oil

The Chemist throws it under three enemies or more (`oil`, once the Grease Monk's, with no spark of its own here). It slows by half whoever wades in it, for 12 s, and burns for 5 s once something of ours that burns touches it: a unit or a gun with `"fire": true` (Welder, Flamer, Buggy, Gunship, Howitzer, War Engine, flame gun, mortar), a Raider's bomb, burning ground, a blast of rockets, or another pool that burns. The attack of such a unit says "Ignites oil" on its card. Without any of them he is a poor buy; with two he is a good one.

## The Plants pack

`plants` in `data/rounds/packs.json`: 30 plants, six in each tier. Its trait is **Grows**, and the rest of its units are good without it.

- **Six cheap plants grow** (`"grows": 10`): Thornblade, Twinbud, Glass Bud, Longthorn, Heartwood and Gourd Roller gain 10% health, shield and damage each round they are kept (the Twinbud 15), won or lost. It is one way to [gain for good](#what-a-house-gains-for-good), kept, merged and lost as told there. A new one is young: from the shop, frozen or not, free, or offered again by the Copy Vine.
- **Twinbud** (`"turns": {"into": "bigbloom", "at": 45}`) sends out one Bigbloom from +45% on, after three rounds. The house is still a Twinbud: a new one can be put on it, and it goes on growing, to +300%.
- **Root Smith** (`nurtures`): every copy of it tends one plant a round, charges too, which grows twice as much: the highest level first, then the most merged, then whoever has grown most. A plant that will be full grown by itself is left out.
- **Who looks at growth in a fight:** Elder Bloom lifts only the kinds that grow (`"lifts": "grows"`), young or old, a Bigbloom too. Grave Bloom raises only those with +50% health or more (`RIPE`), each once, for energy (`revive` with `ripe`). Doubles, mirages and whoever is led astray have what the one they stand for has gained; what a Seed Gate brings has not.
- **Beside other packs:** a unit that Night Agent steals is a young one, and does not grow with him unless he plays Plants. Whoever a Devourer has eaten is neither raised nor lives on by a Blight Lord's trick. Nobody shoots out of a bus that is under a Hush Moss's web. A gun that both a War Engine and somebody with `tend` drive on gets the larger of the two.
- **How it shows:** as with anybody who gains for good.
- **A unit of the shared shop that is another in this pack** has that in `packs.json`: its `tier` and `might`; if its text is another too, that is in `texts.json` (`without`).

- **How strong it was**, when plants grew to +50%, by one rough look with players searched for (28 December 2026, against good mixed towns, give or take 7 points): growth is worth 10 to 20 points of victories from round 6 on. A plant is about average for its tier when it is bought, or a little below, and full grown about that of tier 3. A board of nothing but growers does no better than half of one, but for the Duplicator, who merges six cheap kinds twice as fast: that wins nine in ten from round 2 on, and is the strongest abuse known. The Architect is strong with this pack too, mostly without the growth.

The plan behind it, with what is still open: [packs-plan.md](packs-plan.md).

## The pool

A town is plain data: hero, pack, round, record, tier (up to which its eggs hatch), and the plot, kind, level and growth of every house (`Rounds.town`). It goes into the pool when it is locked, before its fight, so losing towns are met too. One without a `pack` is from before there was a choice and has that of its hero's entry; whether a town is fair goes by its pack (`Rounds.fair`).

- **Who is met** (`Rounds.pick_foe`): the same rules version, the same round, one of the three closest records, never of the same run and nobody twice. It is picked after Ready.
- **Where they come from** (`view/towns.gd`): `data/rounds/towns.json` ships with the game, made by scripted players who fought one another, every hero with his own pack, and none of them without a weapon; `user://towns.json` has every town this player locked in. They go up to round 14, the last a run can have before the tenth win (`tools/rounds_league.gd`). **There is no server yet**, so nobody meets another person's town.
- **A server** would be one call: send a town, get one back. It should remember the pair, so that leaving does not reroll the foe, and check that the town could have been bought. Leaderboards would want the fight played again on the server, which takes about a second.
- `VERSION` in `sim/rounds_defs.gd` goes up when old towns should no longer be met.

The same two towns and seed always give the same fight on one machine. Different processors may round differently; it matters only once results are checked elsewhere.

## Code

| | |
|---|---|
| `sim/rounds.gd` | the run: shop, plots, merging, score, picking a foe |
| `sim/clash.gd`, `clash_side.gd` | the fight: a `Duel` of two saved towns, without buildings, money or commands |
| `sim/rounds_bot.gd` | a scripted player |
| `view/rounds_brief.gd`, `rounds_view.gd`, `rounds_hud.gd` | the screens: the heroes, the run and its HUD; the view is the match's (`mission_view.gd`) |
| `view/towns.gd` | the pool on disk |
| `view/pack_art.gd` | the sign and the line of a pack |
| `tools/rounds_league.gd`, `rounds_join.py` | make the towns that ship; also show how heroes do against each other. Every seed has all eight, each with his own pack |
| `tools/rounds_shot.gd` | a picture of any screen |
| `tools/rounds_perf.gd` | how long a tick and a frame of a late fight take |
| `tools/paint_check.gd` | whether the library and the scripts draw the same (docs/performance.md) |
| `tests/rounds_check.gd` | `-- part=run`, `rules`, `kinds`, `view` side by side: half a minute; with `rounds_plants.gd`, `rounds_gains.gd` (what is gained for good), `rounds_heroes.gd` (the pack of each hero) and `rounds_pairs.gd` (any hero with any pack) |
| `tools/lab/` | the balance lab ([balance-lab.md](balance-lab.md)): who is too strong, how it is best played, how runs go, what a change would do; its reports are in [balance/](balance/) |

## Not done

- The server, names, and what your towns did while you were away.
- A run is lost when the game is closed.
