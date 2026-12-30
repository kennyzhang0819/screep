# Enemies and bosses

What makes the enemies of other games good, what of it carries over to a fight that nobody commands, and from that the zombies and bosses of act 3. How a run and the armies work: [zombie-run.md](zombie-run.md). Read on 30 December 2026, from search results only: the pages themselves could not be opened from here, so numbers of other games are left out.

## What others do

| Game | What it does | What we take |
|---|---|---|
| Slay the Spire | Each boss of an act tests another weakness of a deck: many small cards, many powers, damage that is not spread ([acts and bosses](https://slay-the-spire.fandom.com/wiki/Bosses)). Donu and Deca strengthen each other, so the order matters. What an enemy is about to do is shown before one decides. | One question for each boss, and one of three bosses drawn, so that a run cannot be built for one. We show the army in the shop: that is our intent. |
| Slay the Spire 2 | The [Kaiser Crab](https://allthings.how/every-boss-in-slay-the-spire-2-organized-by-act-and-location/) is two claws; once both are gone the crab flees. Random intents were cut back, as they felt unfair ([report](https://outsidergaming.com/slay-the-spire-2-random-enemy-intents/)). | The boss of parts: the parts are the fight. Nothing about an enemy is left to luck once he is seen. |
| StarCraft II co-op | [Mutators](https://liquipedia.net/starcraft2/Co-op_Missions) change one rule each: enemies who are brought back to life, a plague that spreads, units that flee in fear. | One rule per enemy. The one who brings back, poison and fear are ours to use. |
| Plants vs. Zombies | A screen door stops peas, but not fumes or what is lobbed; the [Gargantuar](https://plantsvszombies.wiki.gg/wiki/Gargantuar_(PvZ)) throws his Imp over the defense; graves send zombies until they are eaten. | The Doorman, the Hurler and the Grave. Each has an answer one can see from its shape. |
| Teamfight Tactics | In monster rounds the [Rift Herald](https://wiki.leagueoflegends.com/en-us/Monster_(Teamfight_Tactics)) charges the back line, wolves are for area damage, others for where one stands. | An enemy may ask where units stand, not only which. |
| Super Auto Pets | Snipers hit the healthiest or the last pet, so [the order of a team](https://superautopets.wiki.gg/wiki/Strategies) is a decision. | The Hexer takes the strongest: one big unit alone is a risk. |
| Monster Train | Bosses come in [variants](https://www.pcgamer.com/monster-train-friends-and-foes-update-adds-champions-bosses-artifacts-more/) that can stand in for each other. | Three bosses for one place, later whole acts. |
| The Bazaar | Monsters pay better the harder they are, and one chooses. | Not now: a choice between armies is for later. |

On bosses in general: two that revive each other turn into a [tiresome chase](https://tvtropes.org/pmwiki/pmwiki.php/Main/Dualboss) when nobody can tell how long one has, so the time left must be seen; and a boss needs [something that changes within the fight](https://www.gamedeveloper.com/design/die-die-die-boss-battle-design-in-i-death-s-gambit-i-).

## What is different here

- **Nobody commands.** A question has to be answered in the shop: by what one buys, where one puts it and whom one merges. "Kill that one first" is only fair where units do so by themselves, by reach, by place or because it stands in front.
- **Nobody may waste the fight.** What cannot be hurt is never aimed at (`_pick` in `sim/clash_side.gd`), and what is worth killing first is a danger to them.
- **It is seen before.** So an enemy may be harsh, if one line of his box says what he does.
- **It has to be seen in the fight:** a sign over whom it hits, a bar for what is left, a clock for what is coming.
- **Bodies are few.** An army has 120 at most, and a player's town grows about as much from round 10 to 15 as in all rounds before: act 3 is for heavy bodies and for rules, not for crowds.

## Six lands, six factions

Every land has its own few enemies and its own boss, and none of them is met elsewhere. An act has two lands, which are about equally hard. A fight shows about three kinds, in crowds small enough to tell them apart. A land changes over as a whole once its faction is drawn; until then it has the armies it had.

How to read it: `r` is half the width of the body in tiles (Guard and Zombie 0.45, Rhino 0.95, Hulk 1.35, Crawler 1.8). Heavy ones are drawn medium or big, light ones small or medium. Reach is in tiles; **near** means up to one. Everybody is seen from the side and faces right.

### Forest, act 1: Orcs

Where one learns. One plain question each.

| Id | Name | What it does | `r` | Attack, reach | Ability | What answers it |
|---|---|---|---|---|---|---|
| `orc_grunt` | Grunt | tough, comes in front | 0.5, light | axe, near | | anything; more damage |
| `orc_spear` | Spear Thrower | hits from behind the Grunts | 0.45, light | thrown spear, 6 | | longer reach, flyers, quick units |
| `orc_boar` | Boar Rider | runs into the first it sees and stuns | 0.8, heavy | tusks, near | `charge` | a wall in front |
| `orc_shaman` | Shaman | heals those round it | 0.45, light | small bolt, 5 | `mend`, 3 tiles round it | many hits on one; reaching it |
| `orc_drum` | War Drum | an orc who beats a drum he carries before him: all near him attack faster | 0.75, heavy | none | `aura` with `rate`, 5 tiles | reaching it; splash |
| `orc_warlord` | Warlord, **boss** | leads, hits groups, stomps | 1.5, heavy | great axe, 2.5, in a sweep | `leads`, `cleave`, `quake` | bonus vs heavy, units spread out |

### Desert, act 1: the tomb's guard

| Id | Name | What it does | `r` | Attack, reach | Ability | What answers it |
|---|---|---|---|---|---|---|
| `tomb_guard` | Jackal Guard | its shield stops shots from the front | 0.6, heavy | short spear, near | `door` | splash, spells, melee |
| `tomb_archer` | Tomb Archer | hits from behind the shields | 0.42, light | bow, 6.5 | | longer reach, flyers |
| `tomb_scarab` | Scarab | a swarm, quick and frail | 0.28, light | bite, near | | splash |
| `tomb_cobra` | Sand Cobra | poison that goes through armor | 0.5, light | spits, 5 | `venom` | healers; killing fast |
| `tomb_worm` | Sand Worm | comes up behind you once part of its army has fallen | 0.95, heavy | bite, near, hits groups | `wakes`, as the Titan | somebody tough at the back |
| `tomb_scorpion` | Scorpion, **boss** | its body is shut until both claws and the tail are broken | 1.9, heavy | jaws, 2.5, in a sweep | `parts`, `leads` | damage that lasts |
| `tomb_claw` | Claw, twice | snaps at groups in front | 0.85, heavy | 2, in a sweep | `part` | |
| `tomb_tail` | Tail | stings from afar with poison, over the body | 0.7, heavy | 6.5 | `part`, `venom` | |

### Autumn, act 2: Zombies

Drawn already: Zombie, Slinger, Ghoul, Bloater, Gravecaller, Brute, and the Hulk, who there throws Zombies behind your front line (`zombie_hurler`, `like` the Hulk and with his sheets; `sprout` with `behind`). Boss: the Crawler, who keeps spawning Zombies.

### Ocean, act 2: the deep

| Id | Name | What it does | `r` | Attack, reach | Ability | What answers it |
|---|---|---|---|---|---|---|
| `sea_crab` | Crab | much armor | 0.8, heavy | claws, near | `armor` | few big hits, spells |
| `sea_trident` | Tideman | his trident goes through all in a line | 0.5, light | thrown trident, 6 | `line` | not standing one behind another |
| `sea_jelly` | Jellyfish | flyer that stuns those under it | 0.65, light | sting from above, near | `nova`, 2 tiles round it | anti-air |
| `sea_puffer` | Pufferfish | rolls in and explodes | 0.55, light | explodes on contact and on death | `burst`, `death` | reach |
| `sea_siren` | Siren | sings a group to sleep until somebody hits it | 0.5, light | none | `lull`, 8 tiles, 2.5 round | several groups; reaching her |
| `sea_hermit` | Hermit, **boss**, in its shell | slow, hardly to be hurt with small hits | 1.9, heavy | great claw, 2.5, in a sweep | much `armor`, `leads`, `next` | big hits |
| `sea_hermit_bare` | the Hermit without its shell | the shell breaks: quick, soft and angry | 1.3, heavy | both claws, 1.5, in a sweep, fast | | strength that is left at the end |

### Snow, act 3: hunters from under the ice

| Id | Name | What it does | `r` | Attack, reach | Ability | What answers it |
|---|---|---|---|---|---|---|
| `ice_picker` | Picker | blade of ice; whom it hits is slowed | 0.5, light | near | `chill` | reach |
| `ice_lampling` | Lampling | takes control of your strongest unit for a while | 0.45, light | none | `leash`, 8 tiles | several strong units; stuns end it |
| `ice_lancer` | Lancer | on four legs, runs at the first it sees and stuns all round there | 0.75, heavy | horn, near | `charge` with a radius | a wall in front, spread out |
| `ice_ray` | Ice Ray | flyer that glides over your units and drops ice on groups | 0.7, light | falling ice, 2, splash, only on the ground | | anti-air; spread out |
| `ice_lantern` | Lantern | stands: its light halves the damage all near it take | 0.75, heavy, stands still | none | `aura` with `cut`, 6 tiles | reach, flyers, quick units |
| `ice_hunter` | Lamp Hunter, **boss** | its lamp drags units toward it, then it rears up and smashes them | 2.0, heavy | both arms, 2.8, in a sweep | `drags`, 6 tiles; `quake`, 3.5 | few in its reach at a time, long reach |

### Inferno, act 3: Dragons

| Id | Name | What it does | `r` | Attack, reach | Ability | What answers it |
|---|---|---|---|---|---|---|
| `dragon_whelp` | Whelp | a flying swarm | 0.4, light | bite, near | | splash that hits flyers |
| `dragon_drake` | Drake | walks and breathes fire on groups | 1.0, heavy | cone of fire, 3 | role `cone` | reach, not standing close together |
| `dragon_wyvern` | Wyvern | flyer whose scream makes units flee | 0.85, heavy | claws, near | `fear`, 3.5 tiles round it | anti-air; not all in one place |
| `dragon_nest` | Egg Nest | sends Whelps until it is broken | 1.0, heavy, stands still | none | `building`, `spawn` | reach, flyers |
| `dragon_horn` | Horned Drake | shields those round it | 1.0, heavy | horns, near | `shield`, 3.5 tiles | killing it first; many hits |
| `dragon_red` | Red Dragon, **boss** | walks in front; gets up again while the Black Dragon stands | 1.7, heavy | jaws, 2.5, in a sweep | `twin`, `leads` | damage in two places |
| `dragon_black` | Black Dragon, **boss** | throws fire at groups from behind; gets up again while the Red Dragon stands | 1.5, heavy | ball of fire, 6.5, splash | `twin` | |

Both dragons stay on the ground: a boss who flew would beat a town without anti-air for sure. No rule is new but one: a boss's shell, which is only `next`.

**What each needs drawn,** by rule: a walk, a stand, an attack and a death for all; `charge` a run; `mend`, `lull`, `leash`, `shield`, `nova`, `fear` and `quake` a cast; `next` a break of the shell; `wakes` a coming up; what stands still only a stand and a death.

## The rules of act 3

The rules stand and are tested; the world they get, with its looks, names and texts, is not chosen yet. Until then the ids say what each does, the names are plain, the sheets are borrowed (`SAME` in `view/rich.gd`), and the armies wait in an act no run draws (`act3` in `data/rounds/zombies.json`, `place` 0). `tests/zombies_check.gd` and `tests/rust_check.gd` fight them all the same.

| Id | What it does, in a line | Rule | What answers it |
|---|---|---|---|
| `act3_curse` | takes control of your strongest unit for some seconds | `leash` | several strong units instead of one; whoever reaches it: flyers, long range; stuns end it |
| `act3_venom` | poison that goes through armor and shields | `venom` | healers, who take it off; killing fast |
| `act3_thrower` | throws small ones over your front line | `sprout` with `behind` | somebody tough at the back |
| `act3_flyer` | flyer whose scream makes units flee | `fear` | anti-air; not all in one place |
| `act3_wall` | stops shots from the front | `door` | splash, spells, melee, whoever comes from the side |
| `act3_nest` | building that keeps sending small ones until it falls | `building`, `spawn` | long range, flyers, quick units |
| `act3_totem` | building: all near it take half damage until it falls | `aura` with `cut` | the same |

Three bosses, one drawn for each run (`sim/kit_bosses.gd`):

- **Twins** (`act3_twin_near`, melee and tough; `act3_twin_far`, who shoots groups from behind; `twin`). When one falls, it gets up again after 8 seconds with half its health, as long as the other stands. A clock over the fallen one and beside its bar shows the time left. *Asks for damage in two places at once:* splash, long range and flyers besides a front.
- **One of many parts** (`act3_body` with `act3_part_a`, `_b` and `_c`; `parts`). The body cannot be hurt, and nobody aims at it, while a part lives; then it is hurt like anybody. One part stuns groups, one poisons, one makes units flee; each is gone with its part. There may be any number of them, and several alike: `act3_shut` has five shards of one kind round it, each with a piece of the bar. *Asks for damage that lasts and for units that stand spread out.*
- **One with three forms** (`act3_form_a`, `_b`, `_c`; `next`). A slow giant; then quick, with blows that hit groups; then quicker still, frail, and healing by itself. *Asks for strength that is left at the end.* Everybody can hit all three: a last form that flew would beat a town without anti-air for sure.

**Two worlds, one set of rules:** `"like": "act3_twin_near"` gives a unit of the pack all of another's numbers, abilities and traits, and it says itself only what differs, its name, its colour, which kind is its twin, or a number. Until it has its own, it also has the other's text, sheets and effects (`Texts._its`, `Rich.enable`, `Flair._looks`). It needs its own line under `houses` in `data/rounds/zombies.json`.

```json
"act3_shard": {"like": "act3_part_b", "name": "Shard", "hp": 8000, "dmg": 60, "r": 0.8}
```

**Bosses are `unbowed`:** nobody takes control of them, eats them whole or raises them again, or the fight would be over before it is one, and a form eaten would have no next. This holds for the Alpha Hulk and the Crawler too.

**How hard:** the lab's player who merges wins about 70% of his fights with each of the three, 80 to 90% of rounds 11 to 14, and with them in act 3 about 40% of whole runs (most heroes 30 to 60%, Duplicator none). Each kind's health and the armies are to be tried again once the world is there.

Their health is a bar for each of them under the army's (`_draw_bosses` in `view/rounds_hud.gd`), in segments for parts and forms.

## A life back for a boss?

Not built, only thought about. For it: three lives over fifteen rounds make a lost fight in round 2 weigh as much as one in round 14, and most runs end at bosses; a life back (never more than three) gives a reason to be glad and lets the bosses be harder. Against it: whoever has lost nothing gets nothing. Proposal: give one back, three at most, and let the bosses of acts 1 and 2 win a little more often for it.
