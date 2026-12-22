# Squad defense: how to grow it

**Status (Dec 2026):**
- Built: a roguelike run (a random room joins each round, one artifact to place each round, armies reset each round, unlocks between runs), a blind gacha (shared coins and chips; each purchase gives every room its own troops), stats with `ALLY_POWER` 1.3, and StarCraft II-style controls (see docs/squad.md).
- Still to do: more units and bundles, a hero roster per tier, and sprite art (docs/art-pipeline.md).

What we took from the Zealot Defense teardown (`docs/zealot-defense/`) and how Screep turns each idea into its own design.

## What makes that game feel big

- **A draw is an army, not a unit.** One General draw drops a themed bundle of 3–31 units (median about 9), and there are 271 different bundles. The variety comes from the mix inside each bundle, not from any single unit.
- **Three tiers of draw.**
  - General: the free one each round.
  - Hero: 500 gas, a strong single unit.
  - Special: 1,000 gas, an elite unit.
- **The enemy is simple and the scale is huge.** Waves are almost all one melee unit in packs of 30–40 every 8 s, up to about 380 alive. They're only dangerous in bulk, and late in the game they get Charge.
- **Placement is the skill.** Nothing is bought during a wave. Power is what you drew and where you put it.
- **Persistence keeps people coming back.** Bans, a "prefer variety" setting and rank-gated bundles mean each run draws differently.

## What the demo now does

- **Draws:** a draw shows 3 bundles (`BUNDLES` in `sim/squad_defs.gd`). Picking one drops the whole crowd, plus any turrets and effects it includes. Merging is off (`MERGE := 0`), so the squad stays a crowd.
- **Amber:** paid every round (`INCOME`) and saved between rounds. Champions cost 500 and great champions 1,000, the same tiers as Hero and Special.
- **Enemies:** come in waves of one fixed size, more waves each round (`WAVE_SIZE`, `WAVES`, `WAVE_EVERY`). For now there is one enemy: the basic melee bug, which only attacks ground units.
- **Art:** every unit, bug and turret is a Fluent Emoji flat image (1,594 in `art/fluent/`, MIT). Kinds map to emoji in `view/sprites.gd`. People stand upright, hop while walking and mirror to face left or right; top-down creatures turn and sway as they walk. The older code-drawn figures are kept as a fallback.

## Next steps, in order

1. **Pick the cast from the set.** With about 1,600 emoji to choose from, the roster is limited by imagination, not art: people, creatures and objects, plus team tinting. Later, a PNG sheet can replace any one kind.
1. **(Old plan) Sprite pipeline.** Code-drawn figures work for the demo, but about 40 or more units need a faster art loop.
   - Keep `sprites.gd` as the format: one texture per kind and frame, facing right, about 128 px.
   - Add a loader that prefers a PNG sheet in `art/units/<kind>.png` when one exists. Then hand-drawn or AI-assisted art can replace any figure without touching game code.
   - Add an attack frame and a death frame, alongside the two walk frames.
2. **Unit roster, about 24 units in 4 families.** Each unit needs one clear job and one ability, then bundles are written as mixes of them.
   - Wall: guard, warden.
   - Line: archer, rifle, sniper.
   - Splash: flamer, sapper, mortar crew.
   - Support: medic, banner, engineer, which repairs turrets.
   - Add 2–3 units per family before adding families.
3. **Hero and Special tiers.** Turn the champion buttons into 3-card offers too, each with 6–8 heroes. Every hero should be a choke solution:
   - a wall
   - a stun
   - a big area burst
   - a pull
   - a decoy
4. **Bundle authoring.** Write about 60 bundles as data, and tag some as Hard: awkward mixes that skilled players opt into. Then add:
   - a per-run "prefer variety" weighting
   - a ban list saved in `user://`
5. **Enemy scale.** Grow to 300 or more alive.
   - This needs the per-tick cost down: worst ticks hit about 19 ms today.
   - Cache flow fields per target cell, and run bug steering every other tick.
   - Late rounds add one twist at a time, such as a charge burst, instead of new enemy types.
6. **Maps.** A text map is quick to author. Add a 2-lane map and a long chain map.
7. **Meta progression.** Account rank, ranks that unlock bundles, and achievements, saved in `user://`.

## To do: more kinds of enemy

Built: the zombie (light) and the brute (heavy, armored). Still wanted; see [units/roles.md](units/roles.md):

- [ ] **Something made to hit the air** (a spitter, or a flyer of its own): zombies only leap at flyers right over them. Needed before a big flying ship is worth building.
- [ ] **Something that sees the unseen** (a detector): bugs never go for the marksman, the nightshade or a burrowed croc.
- [ ] A fast light swarm, to test splash and lines.

`BUGS` in `sim/squad_defs.gd` takes the new kinds and `_start_wave` in `sim/squad.gd` mixes them in; bug armor needs a line in `_hurt_bug`.

## Art direction note

The teardown's units are StarCraft art and can't ship. Everything Screep shows has to be its own:
- its own names, bundle names and figures
- the flat, outlined, top-down style used in `view/sprites.gd`
- team blue for the squad, earthy reds and greys for bugs
