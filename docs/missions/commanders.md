# Commanders: who they are and what their armies look like

A commander is one people: one look, one rule he breaks, and a handful of units. The old split into Humans, Beasts and Plants does not bind him. He may lead infantry, only machines, or a gang of five. What StarCraft II does is in [research.md](research.md), how a mission plays in [design.md](design.md).

## What StarCraft II does

- **How many.** 6 to 12 units a commander, 8.4 on average. Zeratul and Karax have 6, Mengsk 12.
- **The mix.** Cheap troops and a few dear ones; something in front, two to four shooters, at least one that heals, shields or casts; one siege unit; none to four flyers.
- **One variant for the whole army.** Zeratul's troops are ordinary Protoss units in Xel'Naga armour with green light, Stetmann's are Zerg made of metal, Mengsk's are the Royal Guard. The outlines stay the units' own; the material, the trim and the light are the commander's.
- **One rule broken.** Where units arrive, what a kill is worth, what an army is.

**Ours:** 6 to 9 units to train, a worker, two defences, and one great unit that comes when called. A hero where the commander himself fights.

## The armies

| Commander | Made of | Trim | Light | On every one of them | State |
|---|---|---|---|---|---|
| **The Marshal** | gunmetal, storm-blue cloth, white belts | brass | ice blue | the crested helmet or its plume, a white stripe on blue | playable |
| **The Shepherd** | black fleece | carved bone | coals | a bone mask, a red cord with a bell, a fire behind the ribs | playable |
| **The Fence** | brown leather, scrap iron | worn brass | lamplight | a red scarf | playable |
| **The Stoker** | burnt-orange shells over black iron | steel | molten metal | insects and crabs with a fire inside | drawn |
| **The Architect** | gold leaf over indigo | none | a prism: pink, cyan, white | petals or feathers round a prism | drawn |
| **The Gardener** | one bark, one leaf | rose petals | golden pollen | a blossom | drawn, has no worker yet |

Ideas without a drawing: **the Broodmother** (chitin blades and red flesh, everything in litters), **the Lampkeeper** (deep-sea shells and lures), **the Abbess** (black and violet, nobody sees her come).

## Rosters

*Plays like* names the unit of ours whose rules it has or would have.

**The Marshal**, a line that does not break. *Everything he trains lands by pod.* Shieldman (Guard), Line Rifle (Archer), Surgeon (Medic), Blue Burner (Flamer), Siege Gun (Howitzer), Strider (Walker). Called: the Great Organ (War Engine), whose pipes are mortars and which marches on twelve legs; Conscripts. Drawn and not on his list yet: Sapper.

**The Shepherd**, the dead get up for him. *Souls, not time, pay for his powers.* Himself; Hound (Dire Wolf), Lamb (Puffer), Thornback (Quillback), Lamp Raven (Nurse Bee), Great Ram (Rhino), Old Mammoth. Living defences: Spine Worm, Cradle. Called: the Old Ewe (Brood Matron). The dead who follow him wear his mask.

**The Fence**, five outlaws and no army. *Hires at most five, each a hero.* Harpooner, Grease Monk, Fuse Sister, Sage, Night Agent, Warden, Iron Sergeant. Called: a stolen Cruiser.

**The Stoker**, nothing he builds is lost. *A machine that falls leaves its shell, and he can light it again for half the price.*

| | Plays like | What is new about it |
|---|---|---|
| Tick | a worker | |
| Ant Lion | Snap Mine | two jaws over a pit |
| Pillbug | Buggy | curls up and rolls, spitting fire from its hub |
| Borer | Rover, at arm's length | a centipede with a drill for a head; bites deeper the longer it holds on |
| Firefly | Bomber | drops its lantern's coals on a circle you choose |
| Scorpion | Howitzer | its tail is the gun; claws dig in for the long shot |
| Mantis | Walker | folds its two guns like arms in prayer |
| Hammerclaw | Mammoth | one claw as big as itself |
| The Crucible | the great one | a cauldron on eight legs that throws what is in it |

**The Architect**, light passed from hand to hand. *A beam that meets another of his prisms goes on through it, stronger.*

| | Plays like | What is new about it |
|---|---|---|
| Seed | a worker | works by opening |
| Crescents | Thornblade | two blades that chase each other round a splinter of glass |
| Prism Strider | Bramble Strider | a crystal in a bow, on four legs |
| Halo | Bulb Ward | feathers that spread when it shields |
| Bulwark | Ironbark | a shell that opens into a wall |
| Dial | Howitzer | rolls as rings; planted, they line up into a cannon of light |
| Heron | Sun Reed | three legs as tall as a tower |
| Moon Barque | Storm Lotus | a ship with prisms hung in its ribs |
| The Seraph | the great one | six wings, two wheels, one light |

**The Gardener**, his guns walk by day and root by night. Twinbud, Thornblade, Bulb Ward, Sporecaller, Bramble Strider, Ironbark, Sun Reed, Dew Lens, Heartwood. Hero: Root Smith. Called: Elder Bloom.

## Rules for an army's art

1. **Three materials, one light.** A unit uses its army's ramps and nothing else. `check_armies` in `tests/mission_check.gd` holds the playable ones to it: 44 colours make up at least 94% of an army.
2. **One badge everybody wears,** from the worker to the great unit. It is what makes a stranger's unit look wrong among them.
3. **Told apart by outline.** Same clothes, so each one needs a shape nobody else has, and a way of moving of its own.
4. **Never a box on tracks with a turret.** Let the gun be the body, a tail, two arms, a row of pipes. Let it walk, roll itself, march or fly. No building-site machines, and no bare triangles, columns and slabs: all of that was drawn once and thrown out.
5. **No head stuck on a machine.**
6. **Big ones are filled with small flat parts** laid over one another (plates, petals, locks, pipes) round something that glows. Never with shading, never with blank metal.
7. **Drawn at their final size,** with `kit.py` (curved plates and limbs), `forge.py` (flat plates, seams, stripes) and `troops.py` (small soldiers).

## How a look gets into the game

- `tools/pixel/rich/army_<id>.py` draws `<id>_<kind>` for every kind. `army.py` takes older drawings over in the army's colours (`borrowed`) and sets a drawing over its feet (`centred`).
- `Rich.army` names the commander on screen. Wherever a kind is shown (board, cards, icons, pods), `Rich.art` gives his drawing of it if there is one. The squad run has no commander, so nothing changes there.
- A drawing that stands in for a kind needs every clip that kind has (`check_armies` looks).
- `view/looks/armies.gd` gives his shots and his healers' light one colour. `names` in his JSON is what he calls his troops.
- To see all six walk and strike: `godot --path . -s tools/army_parade.gd -- stoker` (left and right change army).

## Not done

- **Playing the Stoker, the Architect or the Gardener.** Each needs a JSON in `data/commanders/`, his base buildings, and his rule in code. Units that play like an old one need an entry in a pack.
- The Marshal's armory, the Shepherd's altar and the Fence's shops still have the colours they were drawn in.
