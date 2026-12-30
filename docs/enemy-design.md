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

## Act 3, the desert

| Id | Name | What it does, in a line | Rule | What answers it |
|---|---|---|---|---|
| `zombie_hexer` | Hexer | takes control of your strongest unit for some seconds | `leash`, there is | several strong units instead of one; whoever reaches him: flyers, long range; stuns end it |
| `zombie_rotter` | Rotter | spits poison that goes through armor and shields | `venom`, there is | healers, who take it off; killing fast |
| `zombie_hurler` | Hurler | throws Zombies over your front line | new: `hurls` | somebody tough at the back |
| `zombie_shrieker` | Shrieker | flyer whose scream makes units flee | `fear`, there is, on a flyer | anti-air; not all in one place |
| `zombie_doorman` | Doorman | his door stops shots from the front | new: `door` | splash, spells, melee, whoever comes from the side |
| `zombie_grave` | Grave | building that keeps sending Zombies until it falls | `building`, `spawn`, there are | long range, flyers, quick units |
| `zombie_totem` | Totem | building: all near it take half damage until it falls | `aura` with `cut`, there is | the same |

Three bosses, one drawn for each run:

- **The Twins** (`zombie_twin_jaw`, melee and tough; `zombie_twin_eye`, a caster who shoots from behind). When one falls, he gets up again after 8 seconds with half his health, as long as the other stands. A clock over the fallen one shows the time left. *Asks for damage in two places at once:* splash, long range and flyers besides a front. New: `twin`.
- **The Colossus** (`zombie_colossus`, with `zombie_colossus_fist`, `_maw` and `_eye`). His body cannot be hurt and is not aimed at while a part lives. The fist stuns groups, the maw spews poison, the eye burns from afar; each is gone with its part. When all are dead he falls. *Asks for damage that lasts and for units that stand spread out.* New: `parts`.
- **The Pale King** (`zombie_king`, then `zombie_king_foot`, then `zombie_king_ghost`). A slow giant on his throne; when it breaks he goes on on foot, quick, and cuts through groups; when he falls, his ghost goes on, quicker still and frail, and heals by every blow. *Asks for strength that is left at the end:* whoever spends all on the giant loses to the ghost. Everybody can hit all three: a last form that flew would beat a town without anti-air for sure. New: `next`.

## A life back for a boss?

Not built, only thought about. For it: three lives over fifteen rounds make a lost fight in round 2 weigh as much as one in round 14, and most runs end at bosses; a life back (never more than three) gives a reason to be glad and lets the bosses be harder. Against it: whoever has lost nothing gets nothing. Proposal: give one back, three at most, and let the bosses of acts 1 and 2 win a little more often for it.
