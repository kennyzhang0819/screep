# Zealot Defense RE: unit guide

Every unit a player can get in Zealot Defense RE: what it is, its attack, its abilities, and what it can morph into. Text is the game's own tooltip text, pulled from the StarCraft II install (base game, campaign, co-op) with the map's and its mods' changes layered on top.

Notes on accuracy:
- Numbers inside tooltips are filled in from the game data; a `?` means the number lives somewhere the extractor could not resolve.
- Attack lines are base values before upgrades. HP and damage are best-effort: StarCraft's data stacks many layers, and a few units may show a campaign value where the map changes it by script.
- "Morphs into" comes from the map's morph buttons (`FDTrainUnitForMorph*`): a unit you draw can be turned into one of these variants.
- Draw groups: Hero, Special, Support, General are bundle draws; `AllRandom:<pool>` is the All-Random mode pool; `MorphFrom:<unit>` means reachable by morphing.

## Heroes (500-gas Hero draw) (61)

### Alexei Stukov (`InfestedStukovCoop`)
*Hero* · 300 HP · 1 armor

Once a vice admiral of the UED, Stukov is now infested and commands other Infested Terrans. Can attack ground and air units.

- **Attack: Corrosive Bolt** (30 dmg, every 1.5s, range 7)
- **Corrosive Blast**: Deals 200 damage to target unit or structure. Target also takes increased damage for seconds.
- **Explode Infested**: Temporarily boosts attack speed drastically.
- **Spawn Infested Terrans**: Spawns four Infested Terrans. Infested Terrans last 30 seconds.
- **Neural Parasite**: Infests target enemy unit with a Neural Parasite. Stukov gains control of affected enemies when their life is low.

### Apocalisk (`StukovApocalisk`)
*Hero* · 1000 HP · 3 armor

Heavy assault beast fused with Terran weaponry. Has an area-damage attack. Can use Cluster Rockets and Burrow Charge. Can attack ground units.

- **Attack: Apocalisk Blades** (80 dmg, every 1s, range 1)
- **Cluster Rockets**: Fires 5 missiles at each of up to 7 enemies within range, dealing a total of 150 damage.
- **Burrow Charge**: Burrow and charge to target location dealing 75 damage and stunning non-heroic enemies for 5 seconds.
- **Frenzied** *(passive)*: Immune to snare and stun effects.

### Archangel (`ArchAngelCoopAssault`)
*Hero* · 500 HP · 3 armor

Prototype Viking variant with advanced targeting and weapons systems.

- **Attack: Nemesis Missile Pod** (12 dmg splash, every 3s, range 10)
- **Attack: LB-10 Gatling Minigun** (24 dmg, every 0.8s, range 12)
- **Repel**: Fires a short burst from the engine to push units away and deals 300 damage.
- **Minigun Strafe**: Fires the machine gun twice at the target, dealing 16 damage each. This continuous fire can deal massive damage.
- **Fire Missile**: Marks the target location and launches a missile there. It deals 40 area damage on impact. Can deal massive damage with rapid consecutive attacks.
- **Bombardment**: Performs a low-altitude flight and drops numerous bombs in a straight line to launch a surprise attack on the target. Each bomb deals 65 damage.
- **Fire Missile**: Marks the target location and fires a missile there. The collision point deals 30 area damage. A fast consecutive attack can deal enormous damage.

### Ascendant (`HighTemplarTaldarim`)
*Hero* · 200 HP · 150 shields · Heroic

Potent psionic master. Can use Psionic Orb, Mind Blast, and Sacrifice. Can attack ground units.

- **Attack: AscendantWeapon** (30 dmg, every 1.754s, range 7)
- **Attack: Psionic Explosion** (9 dmg, every 1.754s, range 7)
- **Psionic Orb**: Unleashes a traveling Psionic Orb that deals ? damage per second to all enemies along its path.
- **Mind Blast**: Deals ? damage to target enemy unit.Can target ground and air units.
- **Sacrifice**: Sacrifices a Zealot to fully recharge the Ascendant's energy. Can only target Zealots Automatically absorbs when energy is less than 50.
- **Morphs into:** Xel'Naga Arbiter (`ZeratulJudge`)

### Avatar of Form (`ZeratulXelNagaConstructCyan`)
*Hero* · 750 HP · 2 armor

- **Attack: Entropic Beam** (40 dmg, every 2s, range 7)
- **EntropicBlast**: After 1 seconds, the Avatar of Shape will fire a charged crystal at that location, dealing 20 damage. The mark will be destroyed after 1 seconds and will cast a debuff on nearby enemy units for ?
- **Psionic Gale**: Creates a storm of psionic energy that lasts 4.09 seconds, dealing 88 damage to all enemy units in a large target area. Does not damage friendly units.
- **Psionic Blast**: Charges up and after 0.1 seconds, deals 300 damage to the target location.
- **Charged Crystal Summon**: The embodiment of form summons a charged summon at the target point 4.
- **Summon Charged Crystals**: Marks a location on the ground. After 4 seconds, a Zerg creature will deal 75 area damage at that location.

### Blightbringer (`Blightbringer`)
*Hero* · 500 HP

A horrid zerg monstrosity.

- **Attack: Vile Stream** (3 dmg (+1.5 vs Massive), every 1.25s, range 10)
- **Spawn Egg**: Throws small eggs at the target location. The small eggs have low aggro characteristics.
- **Spawn Large Egg**: Throws a large egg at the target location. The large egg has a low aggro feature.
- **Point Strike** *(passive)*: Can attack the unit's location. When commanding an attack at a specific point, it will continuously attack that point.
- **Parasitic Bomb**: Creates a parasitic cloud that deals a total of 70 damage over 10 seconds to the target and nearby enemy units. If the target dies, the cloud remains at its death location briefly before dissipating.

### Brakk (`Brakk`)
*AllRandom:Special Hero* · 800 HP · 3 armor

An aggressive Primal Zerg pack leader. Commands the primal forces assaulting the Swarm.

- **Attack: Serrated Talons** (50 dmg splash, every 1s, range 1.5)
- **Attack: Acidic Projection** (45 dmg, every 1s, range 4)
- **Frenzied** *(passive)*: Immune to snare and stun effects.
- **Stukov Infected Wild Mutation**: Increases maximum health by ?, armor by 2, and attack speed by 100% for 10 seconds.
- **Smash**: Brakk's mighty fist slams the ground, dealing 50 damage and stunning for 2 seconds.

### Char Kerrigan (`KerriganChar`)
*Hero* · 500 HP · 1 armor

Kerrigan is a class 12 psionic. She commands god-like powers and cannot be killed with conventional weapons.

- **Attack: Psi Blast** (75 dmg (+75 vs Structure), every 1.5s, range 4)
- **Attack: Razor Talons** (75 dmg (+75 vs Structure), every 1.5s, range 1)
- **Implosion**: Creates a localized gravity well that telekinetically crushes the target.
- **Razor Swarm**: Summons a storm that deals damage to enemies in an area.
- **Deep Tunnel**: The Queen tunnels deep underground and surfaces at target Zerg structure.
- **Force Shield** *(passive)*: The damage received by this unit is capped at 5.

### Choker (`Choker`)
*Hero* · 500 HP · 2 armor

Special infested that can pull in enemy ground and air units and stun them. Can attack ground units.

- **Attack: Spit** (35 dmg (+10 vs Structure), every 1.5246s, range 8)
- **Tentacle Attack**: Fires up to 6 tentacles, drawing the target towards the Tongue Infestor and dealing sustained damage.
- **Fungal Growth**: Prevents enemy units from moving and deals 6.01 damage over 60.1 seconds. Units in stealth or burrowed are revealed.
- **Consumption**: Absorbs health up to 50 from allied Zerg units, recovering 1 energy per absorbed health point for Infestors.

### Clolarion (`FenixClolarionCarrier`)
*Hero* · 600 HP · 300 shields · 3 armor

Purifier Faction A famed executor who led the ancient Purifiers in their rebellion against the Conclave. Builds Interceptors to attack enemies. Solar Beam attacks air units and does more damage over time. Can attack ground and air units.

- **Attack: Solar Beam** (10 dmg (+10 vs Armored), every 0.5s, range 8)
- **Build Interceptor**: Builds Interceptors that automatically attack Clolarion's target. Can attack ground and air units.
- **Build Interdictor**: Builds Interdictors that automatically bomb enemy ground units for ? (+?) damage. Can attack ground units.
- **Build Interdictor**: Builds Interdictors that automatically bomb enemy ground units for ? (+?) damage. Can attack ground units.
- **Solar Beam** *(passive)*: The damage of Clolarion's Solar Beam increases the longer Clolarion remains on a single target.

### Crooked Sam (`TychusReaper`)
*Hero* · 400 HP

One of the Guns. Adept at dealing heavy damage against individual targets. Can use Demolition Charge. Can attack ground and air units.

- **Attack: The Negotiators** (35 dmg, every 1.1s, range 6)
- **Attack: ##id##**
- **Demolition Charge**: Marks a target unit and after 5 seconds, deals 150 damage. It charges up to 3 times. After the explosion, the scammer Sam throws multiple G-4 bombs.
- **Procyon Shade Suit** *(needs upgrade)*: After being attacked, 7 seconds of the scammer Sam are invulnerable and its movement speed increases by ?%.
- **Tychus Outlaw Common Ability 4**
- **Tychus Outlaw Common Ability 5**
- **Barrage**: Stuns all enemies and deals 300 damage over 5 seconds in a large area.
- **Big Red Button**: Calls down a Nuclear Strike at a target location. Nukes take 3 seconds to land, but they deal up to 1000 damage in a large area.

### Dehaka (`Dehaka`)
*Hero* · 500 HP · 2 armor

A Primal Pack Leader. A skilled fighter who is immune to the effects of the Psi Destroyer Field. Can attack ground and air units.

- **Attack: Claws** (50 dmg (+25 vs Structure), every 0.7s, range 1)
- **Attack: Corrosive Expulsion** (50 dmg (+25 vs Structure), every 1s, range 3)
- **Drag**: Pulls the target to Dehaka's location, dealing 300 damage and stunning it for 5 seconds.
- **Generate Spawns**: Generates two Spawns of Dehaka that deal 100% normal damage but have 50% life. Spawns last 30 seconds.
- **Mend**: Heals Dehaka for ?, and heals nearby friendly units for ?. An additional 50% of the amount healed regenerates over 15 seconds.
- **Cliff Jumper** *(passive)*: Dehaka can jump up and down cliffs.

### Egon Stetmann (`Stetmann`)
*Hero* · 200 HP · 1 armor · Heroic

Stetmann can heal his squad-mates at lightning speed. Has no attack.

- **Heal**: Heals allied units. (Biological) Consumes 4.30 energy per second to restore 25.8 health. (Mechanical) Consumes 4.30 energy per second to restore 8.7 health. * Healing grade (if different grades, healing can stack) - Refer to Discord.
- **Selfix Armor** *(passive)*: Stetmann will regenerate his life and energy rapidly if he has not recently performed healing or taken damage.
- **Emergency Heal**: Immediately restores ? health (mechanical units restore ?). Igon itself can be the target.
- **Attack Priority Low** *(passive)*: Units with this button visible have low aggro. If friendly units are nearby, they have a lower priority as targets.

### Fenix Arbiter (`FenixArbiter`)
*Hero* · 250 HP · 250 shields · 3 armor

Fenix's Cybros Arbiter Suit is configured for aerial support and enemy interference. Can use Stasis Field, Cloaking Field, and Recall.Can attack ground and air units.

- **Attack: Warpspace Cannon** (35 dmg, every 1.5s, range 6)
- **Stasis Field**: Places enemy units in target area into stasis for 60 seconds. Units in stasis cannot move, attack, be attacked or be affected by abilities.
- **Enable Cloaking Field**: Enable Cloaking field, cloaking friendly units near Fenix. Costs 5 Energy per second to maintain.
- **Disable Cloaking Field**: Disable Cloaking field.
- **Recall**: Summons a maximum of 25 enemy units to the Arbiter’s position within the target area. Summoned units cannot attack for 3 seconds.
- **Recall**: Teleports all friendly units in the target area to the location of the Arbiter.

### Fenix Dragoon (`FenixDragoon`)
*Hero* · 300 HP · 200 shields · 1 armor

Fenix's Solarite Dragoon Suit is configured for long range attacks and devastating abilities. Can use Solar Cannon, Solarite Flare, and Arsenal Overcharge.Can attack ground and air units.

- **Attack: Phase Disruptor** (55 dmg, every 1.5s, range 9)
- **Solar Cannon**: Fires a beam that penetrates enemies and deals 50 damage to all enemy units along the path.
- **Solarite Flare**: Fires a flashbang grenade that explodes in a circle and deals 50 damage to all enemy units.
- **Arsenal Overcharge**: Activating Arsenal Overcharge causes your damaging abilities to have no cooldown for 10 seconds.
- **Overcharged!** *(passive)*: Your damaging abilities can be cast without cooldown while Arsenal Overcharge is active.
- **Fast Recharge** *(passive)*: When not using energy for a set time, energy regeneration increases by 8.

### Gary (`GaryStetmann`)
*Hero* · 500 HP · 1 armor

Stetmann's best friend! Can use E-Gorb, Stetellite Overcharge, Semi-Stable Mass Transportation, and Super Gary Transformation Sequence. Can attack ground and air units.

- **Attack: Gary's Little Helper** (30 dmg, every 1s, range 7)
- **E-Gorb**: Releases an electric orb that deals 32 damage per second to all enemies in its path. Super Gary always fires 3 orbs.
- **Remnant Recycler** *(passive)*: When one of Stetmann's Mecha Zerg is destroyed and drops its Mecha Remnants near this unit, they are collected to be reconstructed at the corresponding tech building.
- **F.A.S.T. Overload**: Increases a friendly unit's attack speed by 30%. Effect lasts for 30 seconds.
- **H.U.G.S. Overload**: Surrounds a unit with a shield that can absorb up to 100 damage. Effect lasts for 30 seconds.
- **J.U.I.C.E. Overload**: Restores 30 Egonergy and energy to a friendly unit over 30 seconds.
- **Gary Zone**: Creates a strong buff zone around Gary for ? seconds. Nearby units gain powerful buffs. * Buff effects - Movement Speed: -1098.9% increase - Attack Speed: -1098.9% increase * Mecha Zerg Buff effects - Movement Speed: -1098.75% increase - Attack Speed: -1098.75% increase - Armor: 1 increase - Health Regeneration: ? increase - Energy Regeneration: ? increase

### General Warfield (`MarineWarfield`)
*Hero* · 300 HP · 1 armor

Commander of the Dominion occupying force on Char.

- **Attack: T-200 Modular Assault Cannon** (25 dmg splash, every 1.3s, range 6)
- **Shell**: Fires a powerful shell, dealing 100 damage to the target enemy and surrounding units.
- **Siege Breakers**: Request 2 Siege Breaker Mercenaries. Elite unit of ex-confederate Siege Tanks.
- **StimMarauder**: Injects the unit with powerful stimulants that greatly increase attack and movement speeds for 15.0 seconds. Injures the unit for 20 of the unit's life.
- **Artillery Request**: Target area will be bombarded by random enemy units for 10 seconds. Each bombardment deals 15 of area damage.

### Hive Tyrant (`HiveTyrant`)
*Hero* · 500 HP · 3 armor · Heroic

Powerful highly adaptive synapse unit Can attack ground units.

- **Attack: Scything Talons** (25 dmg, every 1.8s, range 0.86)
- **Psionic Scream**: It emits a scream that reduces nearby enemy unit damage and causes them to attack each other for 15 seconds.
- **HeathSynapse** *(passive)*: The health regeneration of units near the Hive Tyrant increases by ?.
- **SeismicRoar**: Creates toxic gas around the Hive Tyrant, dealing 50 damage on creation and has a ?% chance to stun enemies for 3 seconds. The toxic gas lasts for 12 seconds and deals 0.50 damage per second of 5.

### Hunter Killer (`HydraliskEvolved`)
*Hero* · 500 HP · Heroic

High-damage ranged unit. Attacks do 9 damage in a cone behind the target. Can attack ground and air units.

- **Attack: Needle Spines** (18 dmg, every 0.83s, range 8)
- **Frenzy**: For 15 seconds, attack speed increases by 100.00%.
- **Aggressive Mutation**: The attack power of a maximum of 15 Zerg and Infested Terran units in the area increases by 20 seconds by 7. Applies only to ground units and Zerg race units
- **Modified Spine Bone** *(passive)*: The modified tracking butcher's spines deal cone-shaped area damage to the target they hit.
- **Lunge**: The Hydralisk Lunges forward, greatly increasing it's movement speed for a short time.
- **Enable Toxic Adrenaline**: Increases attack speed by ?% and movement speed by ?% for 10 seconds. This ability can stack up to 2 times.

### Hunterling (`Hunterling`)
*Hero* · 400 HP · 2 armor

Special infested that can leap long distances and stun enemy units. Can attack ground units.

- **Attack: Claws** (30 dmg (+20 vs Light), every 0.696s, range 1.5)
- **Leap Attack**: King Zergling leaps at the enemy, stunning them and dealing 60 damage. During the leap, it is immune to damage.

### Hybrid (`Hybrid`)
*Hero* · 500 HP · 1 armor

Monstrous creature made from both Protoss and Zerg DNA. Capable of powerful attacks. Can attack ground and air units. Detector

- **Attack: Claws** (40 dmg, every 1s, range 0.8608)
- **Attack: Bio-Barrage** (50 dmg splash, every 1.8s, range 6)
- **Hybrid Channel Start**
- **Consume DNA**: Absorbs the target unit's life essence.
- **Constricting Slime**: Sprays slime on nearby enemies, slowing them for 5 seconds.
- **Enhanced Shield** *(passive)*: The damage received by this unit is capped at 15.

### Hybrid Dominator (`HybridDominator`)
*Hero* · 200 HP · 300 shields · 1 armor

Powerful psionic attacker. Can attack ground and air units. Detector

- **Attack: Psi Blast** (20 dmg (+10 vs Structure), every 1.5s, range 4)
- **Psionic Shockwave**: Releases a burst of psionic energy radiating outward from the Hybrid, knocking away all units and stunning them momentarily.
- **Graviton Prison**: Makes the target unit float in the air, disabling its abilities.
- **Plasma Blast**: Shoots a ball of bio-plasma toward a target, causing 100 damage.
- **Separation**: Creates two identical clones with full life and shields.
- **Psionic Storm**: Creates a psionic energy storm that lasts 4 seconds seconds, dealing up to ? damage to all enemy units in the target area.
- **Blink**: Teleports Zeratul to a nearby location.

### Hybrid Immortal (`MutatorHybridImmortal`)
*Hero* · 500 HP · 1 armor

- **Attack: Mutator Hybrid Immortal** (30 dmg, every 1s, range 1.2)
- **Mutator Hybrid Immortal Death**: Hybrid Immortal Revive
- **Hybrid Immortal Consume**: The Hybrid Immortal focuses for 1 seconds, draining 10 health from up to 20 enemy units within range.
- **Pull**: It pulls the target. The enemy is stunned for 10 seconds.
- **Abduct**: Pulls target unit to the Viper. Enemy is stunned for 6 second,seconds.
- **Hybrid Immortal Resurrection** *(passive)*: The Hybrid Immortal resurrects upon death. This ability can only be used once every 90 seconds.

### Kaboomer (`Kaboomer`)
*Hero* · 500 HP

Special infested that explodes on death. Can attack ground units.

- **Attack: Spew** (10 dmg (+5 vs Structure), every 5.5s, range 2.5)
- **Slivan Puke**: Charges for 2 seconds and fires a laser dealing 100 damage.
- **Psionic Charge**: It charges towards the enemy, dealing 75 damage to all enemies in its path.
- **Spawn Banelings**: Kerrigan summons a timed baneling 4 units.
- **Toxic Infestation** *(passive)*: Upon death, the Toxicling explodes and poisons nearby enemies. Poisoned units take 7 damage every 0.50 seconds for 10.
- **Attack Priority Low** *(passive)*: Units with this button visible have low aggro. If friendly units are nearby, they have a lower priority as targets.
- **Baneling Barrage**: Launches 4 Banelings towards the target point. Each Baneling explodes for 40 damage (80 vs structures).

### Kaldalis (`FenixKaldalisZealot`)
*Hero* · 250 HP · 250 shields · 2 armor

Purifier FactionA zealot of exceptional bravery who fought in the Templar's vanguard to retake Aiur. Can use Engage to leap at enemies. Can attack ground units.

- **Attack: Psi Blades** (24 dmg, every 0.8s, range 0.1)
- **Engage**: Kaldalis charges to the target location, dealing damage and stunning nearby units.
- **Shield Capacitor**: Restores ?% of the shield.
- **Shield Generator**: Generates an aura with a radius of 4 that increases the shield armor of allied units within it by 5. This lasts for 15 seconds.

### Karass (`Karass`)
*Hero* · 250 HP · 200 shields · Heroic

Legendary wielder of psionic energies. Can attack ground and air units.

- **Attack: Psionic Explosion** (50 dmg, every 1.754s, range 7)
- **Attack: Psi Discharge** (50 dmg, every 1.25s, range 6)
- **Plasma Surge**: Provides a shield of ? to up to 10 friendly units in the target area for 5 seconds, and charges the shield by ?.
- **Shield Restore**: Restores the shield of the target unit for 5 seconds, ? amount. While healing, the unit deals 8 damage to nearby enemies periodically.
- **Psionic Storm**: It generates a psionic energy storm that lasts for 4 seconds seconds, dealing up to ? damage to all enemy units in the target area. Friendly units are not harmed.
- **Healing Psionic Storm** *(passive)*: The radius of the Psionic Storm increases by 50%, and the range increases by 2. The shields of allied units in the target area are restored by 112.
- **Shield Restore Drone**: Creates a repair drone that heals the shield of all friendly units in the area by ? per second within range.

### Karax (`KaraxChampion`)
*Hero* · 100 HP · 200 shields · 1 armor

Templar phase-smith. Uses a pair of Servitors to perform ranged attacks.

- **Attack: Servitor Blast** (15 dmg (+15 vs Armored), every 1.5s, range 6)
- **Master Phase-smith** *(passive)*: Karax generates a power field similar to a Pylon. Structures within the power field gain 100% attack speed and 900% production speed.
- **Phase Cannon**: Phases in a Photon Cannon that lasts for 35 seconds before leaving the battlefield. The Photon Cannon must be placed within a power field.
- **Spawn Pylon**: Summons a Pylon that remains on the battlefield for 20 seconds.
- **Spawn Kedarine Keystone**: Summons the Kaydarin Keystone and allows it to remain on the battlefield for 35 seconds.
- **KaraxMasterSmith**: Carax’s Master Dimension forges a significant buff for 10 seconds. It also increases the phase cannon charges by 1.

### Kraith (`Kraith`)
*Hero* · 1000 HP · 3 armor

An immense Pack Leader who charges at foes. Can launch projectiles at unsuspecting prey.

- **Attack: Horn** (30 dmg, every 1.86s, range 1)
- **Attack: Spine Volley** (every 0.25s, range 20)
- **Spine Volley**: Kraith targets the enemy, firing spines in quick succession for ? seconds, dealing 7 damage.
- **Crashing Charge**: Kraith charges forward, dealing 100 damage to enemies and knocking them back. When colliding with a wall, rocks and debris fall from the ceiling.

### Lt. Layna Nikara (`TychusMedic`)
*Hero* · 450 HP · 1 armor

One of the Fixers. Adept at healing friendly units and preventing damage. Can use Reinvigorating Burst. Can be upgraded to be a Detector.

- **Attack: TychusMedicWeapon** (9 dmg, every 1.754s, range 7)
- **Attack: ##id##**
- **Reinvigorating Burst**: Instantly heals friendly units in an area around Lt. Nikara for 100 life and grants them 25% increased attack and ability damage. Regenerates an additional 5 life per second over 10 seconds.
- **XM-77 Matrix Generator**: Surrounds a target friendly unit with a shield that can absorb 300 damage over 20 seconds.
- **Super Heal**: Heals ? health per second. * Healing grade (can stack if the grade is different) - See Discord for reference
- **Big Red Button**: Calls down a Nuclear Strike at a target location. Nukes take 3 seconds to land, but they deal up to 1000 damage in a large area.

### Mirage (`PhoenixPurifier`)
*Hero* · 300 HP · 60 shields · Heroic

Air superiority starfighter. Can use Graviton Beam and can be upgraded to use Phasing Armor. Can attack air units.

- **Attack: ArtanisIonCannons2** (8 dmg (+8 vs Armored), every 0.125s)
- **Attack: ArtanisIonCannons** (10 dmg (+5 vs Light), every 1.1s)
- **Attack: IonCannons** (8 dmg (+5 vs Light), every 1.11s, range 4)

### Mitoscarab (`Mitosaurus`)
*Hero* · 750 HP · 3 armor · Heroic

A native insectoid species of the planet Nelyth. Has a decentralized nervous system allowing it to split into two smaller creatures upon death.

- **Attack: Horn** (75 dmg, every 1s)
- **Abomination Generation**: Generates 4 small Splitter Creeps at the target point. The Splitter Creeps remain on the map for 30 seconds.

### Niadra (`SwarmQueen`)
*Hero* · 500 HP · 2 armor

Broodmother Niadra. Can birth Zerg minions and collect biomass with her attack.

- **Attack: Acid Spines** (26 dmg, every 1s)
- **Regeneration Aura** *(passive)*: Increases the health regeneration rate of nearby units by ?.
- **Spawn Zergling**: Spawns 4 Zerglings at the target location. Zerglings remain on the map for 20 seconds.
- **Spawn Baneling**: Spawns 2 Roaches at the target location. Roaches remain on the map for 20 seconds.
- **Spawn Hydralisk**: Spawns 2 Hydralisks at the target location. Hydralisks remain on the map for 20 seconds.
- **Noxious Creep**: Immobilizes enemies in the target area for 7 seconds. Affected enemies take an additional 1 damage.
- **Mend**: The health of allied units and structures is immediately restored by 180. Additional health regeneration of 70 will occur over 10 seconds.

### Nova (`Nova`)
*Hero* · 300 HP · 2 armor · Heroic

Nova is permanently cloaked, has a powerful ranged attack, and has multiple special abilities. Can attack ground and air units.

- **Attack: C-20A Canister Rifle** (30 dmg, every 1.5s, range 7)
- **Snipe**: Fires a psi-charged bullet, dealing 150 damage. Mechanical units are immune.
- **Domination**: It dominates the target unit. The domination lasts until the dominated unit is destroyed or Nova un-dominates it. The dominated unit restores all health and shields and gains powerful buffs.
- **Psionic Radar** *(passive)*: Allows Nova to see enemy psionic units on radar.
- **Tac Nuke Strike**: Calls down a Nuclear Strike at a target location. Nukes take 5 seconds to land, but they deal up to 750 (+200 vs. structures) damage in a large radius.
- **Decloak**: Decloaks the selected unit, making it visible to enemies.
- **Cloak**: Cloaks Nova, preventing enemy units from seeing or attacking her. A cloaked unit will only be revealed by detectors or effects. Drains ? energy per second.
- **Arm Nuke**: Deploys a tactical nuclear missile in the hangar. The nuke drops after 3.75 seconds and deals up to 750 damage in a wide area.

### Odin (`Odin`)
*AllRandom:Special Hero* · 750 HP · 3 armor

The Odin is a massive siege walker capable of leveling entire cities. Can attack ground and air units.

- **Attack: Hellfire Missile Launcher** (15 dmg splash, every 2.5s, range 10)
- **Attack: T800 Cannon** (50 dmg (+115 vs Structure), every 2.5s, range 7)
- **Attack: Hellfire Missile Launchers** (25 dmg splash, every 2.5s, range 10)
- **Attack: T800 Cannon** (55 dmg (+115 vs Structure), every 2.5s, range 7)
- **Nova Odin Annihilate**: Bombards the front. Each bombardment deals 25 damage.
- **Barrage**: Focuses a barrage on the selected area over 7 seconds, dealing 70 damage and stunning for 3 seconds. Can attack ground units and structures
- **Nuclear Strike**: Calls down a Nuclear Strike at a target location. Nukes take time to land, but they deal up to 5,000 damage to enemies in a large radius.
- **Emergency Repair**: Regenerates 28 health per second. Armor increases by 1 during repair. Cannot move or attack until fully repaired or after 20.06 seconds.

### Pirate Capital Ship (`ACPirateCapitalShip`)
*Hero* · 750 HP · 3 armor

- **Attack: Pirate Capital Ship** (3 dmg, every 0.625s, range 8)
- **YamatoGun**: Blasts a target with a devastating plasma cannon, causing 240 damage.
- **Shock Blast**: Charges up and releases an EMP stunning nearby non-heroic units.
- **Bombing Run**: After a certain time, it concentrates fire on a specific area, dealing damage to both air and ground units. The pirate flagship deals damage every 0.25 seconds around the target area while moving to the designated spot.
- **Tractor Beam**

### Probius (`ProbeHero`)
*Hero* · 200 HP · 150 shields · Light Mechanical Heroic

A basic worker unit. It collects resources and summons Protoss buildings. Can attack ground units

- **Attack: Particle Beam** (50 dmg, every 1.5s, range 0.1)
- **Bug Fix Button**: Fixes issues related to unresponsive building abilities.
- **Warp in Ancient Nexus**: Primary structure. Can receive gathered resources. Can use the Chrono Boost ability. Can Warp in Ancient Assimilators. Enables: - Xel'Naga Precursor
- **Warp In Xel'Naga Passageway**: Builds basic Protoss and Xel'Naga ground units. Enables: - Xel'Naga Ambushers
- **Warp In Void Shrine**: Contains Artifact upgrades for Void Templar. Enables: - Void Templar at the Xel'Naga Passageway
- **Warp In Tesseract Cannon**: Primary defensive structure. Can project itself onto the battlefield. Can use Shade Barrier to absorb damage. Can attack ground and air units. Detector
- **Deploy Tesseract Monolith**: Deploys a Tesseract Monolith at the target location. Tesseract Monoliths can stun enemies, project themselves, and protect themselves from damage.
- **Alarak Beacon**: Allarak on the map is enhanced.
- **Warp In Constructs Facility**: Builds Xel'Naga robotic constructs. Enables: - Xel'Naga Enforcers - Xel'Naga Void Arrays - Xel'Naga Watchers
- **Warp In Constructs Bay**: Contains Artifact upgrades for Xel'Naga Enforcers, Xel'Naga Void Arrays, and Xel'Naga Watchers. Enables: - Xel'Naga Abrogators at the Constructs Facility
- **Zeratul Beacon**: The Zerg Nerazim Zealot on the map is enhanced.

### Ravager (`RavagerHero`)
*Hero* · 500 HP · 1 armor · Biological Heroic

It is a ranged artillery unit. It can use Corrosive Bile. Can attack ground units

- **Attack: Plasma Discharge** (37 dmg splash, every 1.6s, range 6)
- **Corrosive Bile**: It launches multiple projectiles directly ahead, dealing 50 damage to all units in the area where the projectiles land.
- **Acidic Bile**: It fires a projectile at the target location, dealing 50 damage to enemy units in the impact area. Does not destroy Protoss shields.
- **Corrosive Bile**: It launches multiple projectiles vertically from the target point, dealing 50 damage to all units in the area where the projectiles land.

### Raynor Commando (`Raynor`)
*Hero* · 300 HP · 2 armor · Heroic

Raynor is an elite Marine with more life and a stronger attack. Can attack ground and air units.

- **Attack: Gauss Rifle** (18 dmg, every 0.8608s, range 6)
- **Grenade**: Tosses a grenade that explodes for 100 damage in a small radius. Does not harm friendly units.
- **Experimental Plasma Gun**: This is a Dominion weapon trial model. It fires an explosive high-temperature plasma flame cannon at the selected target, dealing 300 damage.
- **Chrono Rift Device**: Test model of the time manipulation device. It slows down both movement speed and attack speed for a duration within a certain radius, as it creates 18.75 seconds of effect.

### Raynor Sniper (`RaynorCommando`)
*Hero* · 300 HP · 1 armor · Heroic

Raynor can hit several units in a straight line with his Commando Rifle. Can attack ground and air units.

- **Attack: Commando Rifle** (50 dmg, every 1.5s, range 7)
- **Penetrator Round**: After carefully aiming, Raynor fires a Penetrator Round that strikes enemies along its path, dealing 350 damage.
- **Radar** *(passive)*: Raynor is able to expose distant enemy movements. Does not reveal the area.
- **Snipe**: Stuns and damages enemy units in a targeted area, dealing 7 seconds of 1 damage.

### Rory Swann (`Swann`)
*Hero* · 200 HP · 1 armor · Heroic

Swann can place a flame turret that he lovingly calls "Flaming Betty." Can attack ground units.

- **Attack: Concussive Grenade** (25 dmg (+25 vs Armored), every 1.2s)
- **Place Flaming Betty**: Places a defensive flame turret that lasts for 45 seconds. It is effective against small Zerg swarms and reduces damage. Can attack ground units
- **Decimation Turret Deployment**: 60 seconds duration of the devastation turret.

### Sarah Kerrigan (`KerriganGhostLab`)
*Hero* · 300 HP

Sarah Kerrigan is an elite Ghost with more life, a stronger attack, and devastating psionic abilities.

- **Attack: C-20A Canister Rifle** (35 dmg, every 1s, range 6)
- **Kinetic Blast**: Kerrigan deals 150 damage to target unit or structure from long range.
- **Crushing Grip**: Enemies in target area are stunned and take 25 damage over [d ref='Effect,PsionicLiftControllerShort,Duration'/] seconds. Heroic units are slowed.
- **Wild Mutation**: 15 seconds increases the maximum health of all allied Zerg, primal Zerg, and mech Zerg ground units in the target area by ? and increases attack speed by 200%. Does not affect hero units

### Serdath (`ZeratulHeroDarkArchon`)
*Hero* · 50 HP · 750 shields · 1 armor · Heroic

- **Attack: Chaotic Torrent** (27 dmg splash, every 1.754s, range 3)
- **Mind Control**: Takes control of a target enemy unit. The controlled unit's health and shields are fully restored and will explode after 120 seconds. Hero units are immune
- **Maelstrom**: Temporarily stuns all enemy units within range for 16 seconds.
- **Confusion**: Forces enemy units in the target area to attack each other for 10 seconds. Heroic units are immune.

### Slayn Elemental (`SlaynElemental`)
*Hero* · 500 HP · 2 armor

Fauna native to Slayn. Its body naturally produces Solarite.

- **Attack: Energy Leech** (every 0.83s)
- **Essence Nullification**: Causes an infected infantry unit to explode, dealing 135 damage to surrounding enemies.
- **Essence Leech**: Spreads the plague to the target, dealing 10.01 seconds of additional damage of ?.
- **Spawn Solar Egg**: Fires a laser in the front, dealing 20 damage and firing 5 times.

### Slivan (`Slivan`)
*Hero* · 750 HP · 1 armor

The Eternal Mother. Spawns Creepers and vomits acid to slow her victims.

- **Attack: Acidic Saliva** (50 dmg, every 1.5s, range 6)
- **Slivan Puke**: Charges for 1 seconds and fires a laser dealing 10 damage.
- **Spawn Creepers**: Generates a number of locusts for 25 seconds.
- **Spawn Swarm**: Generates a number of primal locusts for 25 seconds.

### Spotter (`Spotter`)
*Hero* · 500 HP

Special infested that can temporarily lock down structures. Increases the movement speed and life regeneration of nearby friendly units. Can attack ground units.

- **Attack: Bio Discharge** (20 dmg (+10 vs Structure), every 1.5246s, range 4)
- **Corruption**: Covers the target unit and surrounding units with biofluid and reduces their attack speed by -69% and movement speed by -69% for 20 seconds.
- **Mutagenic Transformation Summon**: Generates a changeling at the target location.
- **CorruptionAbility**: Covers the target unit with Zerg biofluid and increases the unit's defense by 3 for 30 seconds.
- **Phase Shift**: Causes the targeted unit to phase out for 10 seconds. Phased units are immune to all damage and most effects, but they are unable to attack or use abilities.
- **Contaminate**: Increases the target unit and structure's health by ? and health regeneration by ?. This lasts for 25 seconds.
- **Corrosive Guardian's Gaze** *(passive)*: The Corruption Lord increases the health regeneration of nearby biological units by ? and increases their movement speed by 25.00%. Heroes cannot benefit from this effect.

### Suppression Tower (`CybrosEscortTowerUp`)
*Hero* · 750 HP · 1 armor · Heroic

This suppression tower was once a Purifier defensive system, it has now been corrupted and turned against them. Uses beams to damage and slow targets. Can attack ground and air units.

- **Laser Barrage**: Shoots multiple lasers at the target unit, dealing a total of ? damage.
- **Laser Barrage**: After targeting the specified location for 1 seconds, launches 10 damage with a laser 5 times.
- **Suppression Beam**: Marks the target area and explodes after 2 seconds, dealing 25 damage. Damaged targets have their attack speed reduced by ?% and movement speed by ?% for 3 seconds.
- **Fast Recharge** *(passive)*: When not using energy for a set time, energy regeneration increases by 20.
- **Building Move 3 Tile Limit** *(passive)*: This building can move 3 spaces with building movement functionality.

### Talandar (`FenixCoop`)
*Hero* · 300 HP · 500 shields · 3 armor

Fenix's Praetor Armor Suit is configured for heavy ground assault, capable of area attacks and absorbing damage. Can use Thunderous Charge, Whirlwind, and Shield Capacitor.Can attack ground units.

- **Attack: Purifier Blades** (35 dmg (+40 vs Armored), every 1.5s, range 0.5)
- **Thunderous Charge**: Fenix charges at the target location, dealing 20 damage and stunning all enemy units for 3 seconds.
- **Whirlwind**: All nearby enemies take 26 damage per second for 3 seconds. Fenix can move while Whirlwind is active.
- **Shield Capacitor**: Fully restores Fenix's shields. Autocasting activates Shield Capacitor when Fenix's shields have been depleted.

### Taldarin (`FenixTaldarinImmortal`)
*Hero* · 400 HP · 200 shields · 2 armor

Purifier FactionOne of the first dragoons, and a great warrior who fought alongside Adun himself. Attacks create a gravity well that pulls in enemies. Can use Barrier to absorb damage. Can attack ground units.

- **Attack: Graviton Disruptors** (30 dmg (+45 vs Armored) splash, every 1.45s, range 6)
- **Psionic Barrier**: Wraps in a shield, absorbing ? damage or lasting for 20 seconds.
- **Graviton Disruptors** *(passive)*: Attacks create a gravity well that pulls nearby enemy units to the target.
- **Immortal Super Cannons**: Concentrates its weapons to increase attack speed by ?% and range by 10 for 5 seconds.
- **Barrier**: Absorbs up to 100 damage. Lasts for 0 seconds. This effect can only occur once every 45 seconds.

### Talis (`FenixTalisAdept`)
*Hero* · 180 HP · 180 shields · 2 armor

Purifier Faction Ranged specialist. Can use Psionic Transfer. Can attack ground and air units.

- **Attack: Purifier Glaive Cannon** (30 dmg (+10 vs Light), every 2.25s, range 6)
- **Psionic Projection** *(passive)*: Attacks summon an invulnerable Shade that will attack enemies for a short time.
- **Ricochet Glaive**: An amplified Glaive that ricochets and hits up to 3 enemy units for ? (+?) (? (+?) vs Light) damage each.
- **Psionic Transfer**: Projects a shadow that can move but cannot attack and is immune to damage. After use, Talis teleports to the shadow location after 10 seconds. Can be canceled after use. Enemies touching the shadow receive a debuff that adds 8 extra damage to all incoming damage. The debuff lasts for 10 seconds.
- **Talis Passive** *(passive)*: The Psionic Move Shadow debuffs surrounding units, dealing 8 additional damage from all attacks. The debuff lasts for 10 seconds.

### Tassadar (`Tassadar`)
*Hero* · 200 HP · 200 shields

Spirit of Tassadar, slayer of the Overmind.

- **Attack: Energy Beam** (12 dmg, every 1s, range 8)
- **Concentrated Feedback**: Drains all the shields of the target unit at the specified point and deals damage equal to the drained shield.
- **Vortex**: Creates a gravity vortex in the target area that stuns both ground and air units. Units within the vortex are immune to all attacks and effects for 20 seconds seconds. Afterward, the movement speed of affected enemy units is temporarily slowed.

### The Turking (`MutatorTurking`)
*Hero* · 500 HP · 3 armor

- **Attack: Peck of Judgment** (250 dmg (+250 vs Structure) splash, every 2s, range 1.4)
- **Terrifying Gobble**: Causes all nearby enemy units to run in fear, temporarily preventing them from accepting commands.
- **Mini-Turkey Generation**: Generates mini turkeys 4 times. Mini turkeys will stay for 30 seconds.
- **Feather Flurry**: Throws feathers to damage up to 20 enemy units in range, dealing 50 damage.

### Tosh (`Tosh`)
*Hero* · 300 HP · 2 armor · Heroic

Tosh is permanently cloaked, has a powerful ranged attack, and has multiple special abilities. Can attack ground and air units.

- **Attack: AGR-28 Gauss Rifle** (35 dmg, every 1s)
- **Mindblast**: Creates a focused blast of psionic energy that stuns and deals 25 damage to all enemies in the target area.
- **Psi Shield**: Surrounds the Spectre in a shield of energy, absorbing incoming damage. Lasts 10 seconds or until it has absorbed 300 damage.
- **Consumption**: Consumes half of an allied biological unit's health to restore 0.5 energy to Toshi for each health consumed.
- **Advanced Cloaking Device**: Cloaks the target unit/building for 20 seconds. Cloaked units are not revealed even in combat.

### Tychus Commando (`TychusCommando`)
*Hero* · 300 HP · 1 armor · Heroic

Tychus can throw explosive grenades in this mission. Can attack ground and air units.

- **Attack: Chaingun** (5 dmg splash, every 0.2s, range 6)
- **Hail of Lead** *(passive)*: Tychus' Chaingun deals splash damage in a small area around the target.
- **Toss Shredder Grenade**: Tosses a grenade that explodes for 350 damage in a small radius. Does not harm friendly units.
- **Crushing Rounds**: For 10 seconds, Tycus' weapon damage range and attack speed are increased by 50%.

### Void Hybrid Devastator (`HybridDominatorVoid`)
*Hero* · 200 HP · 300 shields · 1 armor

Powerful psionic attacker. Can attack ground and air units. Detector

- **Attack: Psi Blast** (30 dmg, every 1.5s, range 4)
- **Psionic Storm**: Creates a psionic energy storm that lasts 4 seconds seconds, dealing up to ? damage to all enemy units in the target area.
- **Laser Attack**: Aimed fire that deals 50 damage. Ignores defense. Only biological units can be targeted
- **Split**: Creates a clone with full health and shields.
- **Gravity Collapse**: Deals 250 damage to the target unit or structure.

### Void Reanimator (`MutatorVoidReanimator`)
*Hero* · 250 HP · 250 shields · Light Biological Psionic Heroic

- **Attack: Void Energy** (20 dmg, every 1s, range 8)
- **Reanimate**
- **Resurrection**: Grants a target allied unit the Power of the Void for 150 seconds. If the unit dies, it will resurrect after 2.5 seconds of invulnerability. This ability can be used again on the resurrected unit after 30 seconds. * Upon resurrection - Health: ?% - Shields: ?% - Energy: ?% Upon resurrection [if unit has 750+ health] - Health: ?% - Shields: ?% - Energy: ?%
- **Void Resurrection**: Grants the Power of the Void to a target allied unit. If the unit dies, it resurrects after 2.5 seconds of invulnerability. Can only be used once. Only usable on hero units. Upon resurrection - Health: ?% - Shields: ?% - Energy: ?%

### Vorazun (`VorazunChampion`)
*Hero* · 150 HP · 150 shields · 1 armor

Matriarch of the Nerazim. Powerful cloaked warrior.

- **Attack: Shadow Scythe** (85 dmg, every 1.69s, range 0.1)
- **Veil of Shadows** *(passive)*: Vorazun greatly increases shield regeneration when not detected by enemies.
- **Shadow Fury**: Rapidly teleport to random enemies within ? radius ? times, attacking each of them for ? damage. A single target can be hit more than once. Can target ground units.
- **Shadow Dash**: Teleports Vorazun to the targeted location and resets Shadow Fury's cooldown.
- **Vorazun Clone Summon**: Summons two copies of Vorazun. The clones can use all skills except the clone skill and have lower attack power than the original.
- **Void Armor**: It grants 10 seconds of shield 50 to nearby friendly units.

### Vulture Nova (`NovaVulture`)
*Hero* · 400 HP · 1 armor

Dominion covert operative. Can equip and use a variety of weapons and gear. Can attack different enemy units based on weaponry.

- **Snipe**: Fires a psionically charged round from long range, dealing 150 damage.
- **Pulse Grenades**: Releases a wave of psionic energy that deals 50 damage to enemy groups.
- **Deploy Spider Mines**: Spider Mines pursue enemy units that come in range, and detonate for heavy area damage. Buried Spider Mines can only be seen by enemy detectors.

### Warbringer (`FenixWarbringerColossus`)
*Hero* · 300 HP · 200 shields · 2 armor

Purifier Faction A highly advanced AI program specifically designed for aggressive siege combat. Attacks deal area damage and slow enemy units. Can attack ground units.

- **Attack: Chrono Lance** (25 dmg, every 1.65s, range 9)
- **Purification Blast**
- **CliffWalk** *(passive)*: This unit can walk up and down cliffs.
- **Chronal Distortion** *(passive)*: When attacking, weakens the enemy unit, reducing attack speed and movement speed by 20%. Hero units will be slowed by 20%.

### Warbringer Reaver (`WarbringerReaver`)
*Hero* · 250 HP · 250 shields · 1 armor · Armored Mechanical Massive Heroic

It is a siege unit that deals area damage. It fires an explosive round that deals powerful explosion damage. Can attack ground units

- **Attack: Super Carapace Round** (125 dmg (+50 vs Armored) splash, every 2s, range 9)
- **Thunder Missile Launch**: It fires a Thunderbolt at the target unit, dealing 125 damage and stuns the unit for 2 seconds.
- **Neutron Missile Launch**: It fires a powerful explosive bomb at the target, dealing 200 damage in a wide area.
- **Super Scarab**: It creates a super scarab and fires it at the target, dealing area damage. Can attack ground units

### Yagdra (`Yagdra`)
*Hero* · 1000 HP · 1 armor

Vile and dangerous Pack Leader who breathes acid, tunnels through the ground, and lays eggs.

- **Attack: Acid Breath** (30 dmg splash, every 2.5s, range 11)
- **Spit Fire**: Fires a fireball at the target, dealing 150 damage.
- **Yagdra Tunnel**: Yagdra emerges from hiding at the target location. When emerging, nearby units are pushed away. No damage is dealt.
- **Fire Breath**: Focuses fire into a cone in front. The fire is emitted, and the target begins to chase it. It lasts for 6 seconds.

### Zeratul (`Zeratul`)
*Hero* · 300 HP · 100 shields · 2 armor · Heroic

Zeratul is a revered Dark Templar mystic. He has a powerful melee attack, and can use the Blink and Void Prison abilities.

- **Attack: Master Psi Blade** (42 dmg (+13 vs Armored), every 0.847s, range 0.1)
- **Blink**: Teleports Zeratul to a nearby location.
- **Void Prison**: Imprisons the enemy in psionic energy, stunning it and suppressing its ability to detect for 12 seconds. Can imprison ground and air units.
- **Permanently Cloaked** *(passive)*: Zeratul is permanently cloaked.
- **Attack Priority Low** *(passive)*: Units with this button visible have low aggro. If friendly units are nearby, they have a lower priority as targets.

## Specials (1,000-gas Special draw) (57)

### Abathur (`Abathur`)
*Special* · 750 HP · 1 armor · Armored Biological Heroic

This is a base defense unit. It can create larvae, generate creep tumors, and use transfusion. It moves faster on creep. Can attack both ground and air units

- **Attack: Acid Spine** (26 dmg, every 1.5s)
- **Collect Biomass**: It disables the movement of units in the target area for 5 seconds and makes them take ?% more damage.
- **Creep Mend**: It greatly enhances units on creep across the entire map for 15 seconds. The buff will be lost if the enhanced units leave the creep.
- **Spawn Toxic Nest**: Generates a toxic nest. It explodes and deals 75 damage to all nearby enemy ground units. The toxic nest does not generate creep.
- **Bug Fix Button**: Fixes issues related to unresponsive building abilities.
- **Venus Flytrap Nest Generation**: Generates a locust nest anywhere on the map. The nest will generate multiple locusts over 13 seconds.

### Alarak (`AlarakCoop`)
*Special* · 200 HP · 200 shields · 2 armor

Highlord of the Tal'darim. Powerful psionic warrior.

- **Attack: Psionic Lightning** (30 dmg, every 1.5s, range 2)
- **Deadly Charge**
- **Soul Absorption** *(passive)*: Alarak recovers 3 health and shield per supply of a dead enemy unit. As Alarak approaches death, he absorbs the health of nearby units controlled by the player. This ability has no cooldown.
- **Destruction Wave**
- **Empower Me**: Alarak's attack power and ability damage increase by 5.00 based on the number of surrounding Protoss ally units. Stacks up to 10 times and lasts for 23.0 seconds. When activated, Alarak's cooldown resets.

### Alarak Mothership (`Flagship`)
*Special* · 800 HP · 400 shields · 4 armor

Ultimate Protoss vessel. Can instantly recall multiple units to its current location. Can attack ground and air units.

- **Attack: Purifier Beam** (10 dmg, every 2.21s, range 7)
- **Flagship Warp In Phoenix**: Warps in a Phoenix.
- **Flagship Warp In Scout**: Warps in a Scout.
- **Apocalypse Summon**: Summons a Destroyer.
- **Black Hole**: Stuns enemy units in the target area for ? seconds.
- **Heat Ray**: Speeds up the time of target building or unit by ?%. * Affected by Evolution Aura. * Stacks up to 2 times.

### Aleksander (`StukovAleksander`)
*Special* · 1500 HP · 3 armor

Powerful Infested Battlecruiser. Can use Explode Infested and Neural Parasite. Can attack ground and air units.

- **Attack: Tentacles** (8 dmg, every 1s, range 6)
- **Infested Swarm**: Creates an aura that reduces the damage taken by surrounding allied units by 20% for 25 seconds.
- **Infected Terran Drop**: Fires a total of 6 times at a target unit and location. Each unit deals 10 damage to surrounding units.
- **Regeneration**: Generates an Aurora for 20 seconds, increasing the health regeneration of nearby allied units by ?.

### Artanis (`ArtanisVoid`)
*Special* · 200 HP · 500 shields · 1 armor

Hierarch of the Daelaam. Powerful psionic and melee warrior.

- **Attack: Twilight Blades** (20 dmg, every 1s, range 0)
- **Attack: Psionic Assault** (20 dmg, every 1s, range 4)
- **Lightning Dash**: Artanis charges forward, unleashing a blast of energy that deals 100 damage to nearby enemies and stuns them for 2 seconds.
- **Astral Wind**: Restores ? health and ? shield to Artanis. Restores ? health and ? shield to nearby allied units (except for heroes).
- **Force Of Will** *(passive)*: Shield regeneration increased by 300%. Regenerates 1 Life per second.
- **Artanis Channel - On**
- **Artanis Channel - Off**

### Artanis Mothership (`Artanis`)
*Special* · 1000 HP · 600 shields · 4 armor · Heroic

Ultimate Protoss vessel. Can use Vortex and Mass Recall. Cloaks nearby units and structures. Can attack ground and air units.

- **Attack: Rift Beam** (15 dmg, every 2.21s, range 7)
- **Deploy Dark Pylon**: Deals 170 damage to target bio units, followed by 4 additional bullets that each deal 80 damage. Mechanical units are immune
- **Warp In Reinforcements**: Immediately summons a pylon and 2 zealots, 2 stalkers at any location within vision. The pylon has no aggro and will disappear after a certain period of time.
- **Planet Cracker**: Scorches the ground beneath the Mothership for 15 seconds, causing damage to ground units and structures below.
- **Planet Cracker (Off)**: Turn off the Planet Cracker beam.
- **Time Bomb**: Creates a stasis field that slows time. Lasts for ? seconds, reducing the movement speed by ?% and attack speed by ?% for all enemies inside.

### Ascen Kerrigan (`KerriganEpilogue022`)
*Special* · 1000 HP · 2 armor · Biological Psionic Heroic

Queen of Blades and leader of the swarm. The only one capable of holding the essence of the Xel'Naga.

- **Attack: Celestial Beam** (3 dmg, every 0.1s, range 20)
- **Astral Shift**: Kerrigan rushes toward the enemy, dealing 50 damage to all enemies in her path. Leftover ether energy on the path deals ? damage every ? seconds to enemies.
- **Maelstrom**: For 9 seconds, Kerrigan periodically fires psionic energy at nearby enemy units, dealing 5 damage.
- **Heavenly Strike**: After leaping, Kerrigan strikes the target area, dealing 100 damage to the units in the area. She becomes immune to all damage for 2.5 seconds.
- **KerriganNova**: Fires a whirlpool wave to a wide area, dealing 40 damage.

### Avatar of Essence (`ZeratulXelNagaConstruct`)
*Special* · 1250 HP · 3 armor

Ultimate Xel'Naga Construct embodying the purity of form. Overwhelms enemies with vast psionic power. Can attack ground and air units.

- **Attack: Entropic Beam** (40 dmg, every 2s, range 7)
- **Devolution Wave**: The Avatar of Essence casts debuffs on all enemy units in a wide range around them. Debuff Effects - Attack speed decreased by ?% - Movement speed decreased by ?%
- **Evolution Aura** *(passive)*: The avatar of essence causes nearby allies to continuously evolve, increasing their stats. * The evolution aura at level 1 also applies during the preparation time. * The count for upgrading to level 2 must start at the beginning of the round. Level 1 - Attack speed: ?% increase Level 2 (1->2 80 seconds) - Attack speed: ?% increase - Attack damage: ? increase - Damage taken: 5% decrease - Health, shields: ?% increase Level 3 (2->3 110 seconds) - Attack speed: ?% increase - Attack damage: ? increase - Damage taken: 10% decrease - Health, shields: ?% increase - Energy: ?% increase - Health, shield regeneration: ? increase Level 4 (3->4 160 seconds) - Attack speed: ?% increase - Attack damage: ? increase - Damage taken: ?% decrease - Health, shields: ?% increase - Energy: ?% increase - Health, shield regeneration: ? increase
- **Void Shroud**: Slivan spits a mountain on the ground, causing damage of 4 per second and slowing nearby units by -64%.
- **Chrono Beam**: Creates a mountain that deals damage and slows units in the area. Lasts for 25.2 seconds and deals 3 per second.

### Balius (`ArchAngelPnPAssault`)
*Special* · 1000 HP · 3 armor

Moebius Archangel variant with prototype weaponry.

- **Attack: LB-10 Gatling Minigun** (8 dmg, every 0.2s, range 11)
- **Attack: Nemesis Missile Pod** (6 dmg splash, every 3s, range 10)
- **Stasis Chamber Breaker Missiles**: Focuses 32 missile hits on the target. Each missile deals 10 area damage.
- **BombingRun**: After a short delay, deals 50 damage to all targets along the flight path and stuns them for 5 seconds.
- **Bombardment**: Performs a low-altitude flight and drops numerous bombs in a straight line to launch a surprise attack on the target. Each bomb deals 65 damage.
- **Stasis Chamber Breaker Bombs**: Fires 3 missiles at the target, each dealing 20 area damage.

### Brutalisk (`Brutalisk`)
*Special* · 1500 HP · 2 armor

Massive assault beast that dwarfs even the Ultralisk in size and strength. Can attack ground and air units.

- **Attack: Brutalize** (30 dmg splash, every 3s, range 1.5)
- **Attack: Ferocious Spew** (50 dmg, every 2s, range 6)
- **Deep Tunnel**: Quickly burrow to target location.
- **Frenzied** *(passive)*: Immune to snare and stun effects.
- **Shell**: Shields self for 200. Lasts for 8 seconds.
- **Symbiote** *(needs upgrade)*: Gains a Symbiote with the following abilities: Stab: Attacks nearby enemies for 20 damage every 1.0 seconds. Shield: Absorbs 200 damage for the host every 20.0 seconds.
- **Armor Regeneration** *(passive)*: Brutalisk's health regeneration rate increases by 2 while burrowed.
- **Raging**: Increases attack speed by ?% for 10 seconds.

### Co-op Nova (`NovaCoop`)
*Special* · 300 HP · 0 armor

Dominion covert operative. Can equip and use a variety of weapons and gear. Can attack different enemy units based on weaponry.

- **Attack: NovaHero**
- **Snipe**: Deals 300 damage to target enemy ground or air unit from long range. Can target biological and mechanical units.
- **Penetrating Blast**: Deals 35 (? vs Light) damage to enemy ground units in a wide arc.Does not damage friendly units.
- **Sabotage Drone**: Deploys an undetectable explosive drone that deals 125 damage (325 vs Structure) to enemy ground units in the target area.
- **Holo Decoy**: Deploys a holographic duplicate of Nova that automatically attacks enemy units. The holo decoy lasts for 60 seconds.
- **Assault Mode**: Increases Nova's movement speed and allows her to use Penetrating Blast and Blink.Equips Nova to attack ground units within a wide arc.
- **Stealth Mode**: Permanently cloaks Nova and allows her to use Snipe and Sabotage Drone.Equips Nova to attack air and ground units.
- **Blink**: Teleports Nova to a nearby target location. Nova gains a temporary shield that absorbs up to 200 damage for 8 seconds. Ability regains a charge every 8 seconds. Can store a maximum of 3 charges.
- **Tac Nuke Strike**: Calls down a Nuclear Strike at the target location, dealing 600 damage in a large radius after ? seconds. Does not damage friendly units or structures.

### Dakrun (`DehakaDakrun`)
*Special* · 1500 HP · 2 armor

An immense Pack Leader who charges at foes. Can launch projectiles at unsuspecting prey.

- **Attack: Spiky Headbutt** (100 dmg, every 1.5s, range 0.5)
- **Brutal Charge**: Charge to target location knocking back units in the area and dealing 80 damage.
- **Make Way for the King**: Force this Pack Leader to retreat and return Dehaka to the field.

### Eradicator (`NovaEradicator`)
*Special* · 1000 HP · 2 armor

An extremely effective security bot.

- **Attack: Peace Keepers** (3 dmg, every 0.1s, range 10)
- **Attack: Flamethrower** (20 dmg, every 0.68s, range 3)
- **Fire Missile**: Marks a target location and fires a missile at it. Deals 75 damage on impact.
- **Missile Mode**: Switches to Missile Mode. Uses a long-range weapon with low damage.
- **Assault Mode**: Switches to Assault Mode, using a powerful flamethrower weapon.
- **Railgun Fire**: Carefully aims, then fires a piercing projectile that deals 75 damage to all enemies in its path.

### Gatekeeper Construct (`CODXelNagaConstruct`)
*Special* · 500 HP · 1000 shields · 1 armor

Powerful guardian serving Amon. Invincible to attacks unless disabled by Xel'Naga artifacts.

- **Attack: Thermal Beam** (40 dmg, every 1s, range 7)
- **Omnia Burst**: A construct of the Void. Bombards targets with multiple attacks.
- **Summon Artifact Truck**: Summons a relic truck. When near a Gatekeeper structure, it slows the Gatekeeper structure but increases its health regeneration, defense, and shield defense.
- **Tracking Beam**: Fires a focused beam at the target, dealing continuous and powerful damage to the target and its surroundings.
- **Psionic Barrier**: Instantly restores the shield of the gatekeeper structure.

### Glevig (`DehakaGlevig`)
*Special* · 1250 HP · 1 armor

Vile and dangerous Pack Leader who breathes acid, tunnels through the ground, and lays eggs.

- **Attack: Spit Fire** (50 dmg splash, every 2.5s, range 12)
- **Combustive Glands** *(passive)*: Glevig's normal attacks deal area damage.
- **Deep Tunnel**: Glevig burrows to the target location and erupts, dealing damage to units in the area and knocking them back.
- **Incendiary Acid**: Covers the ground in fire, dealing ? damage over ? seconds to enemies in the target area.
- **Make Way for the King**: Force this Pack Leader to retreat and return Dehaka to the field.
- **Spit Fire**: Fires a fireball at the target, dealing 150 damage.

### Gorgon Battlecruiser (`GehennaCruiser`)
*Special* · 1500 HP · 6 armor

Gigantic Terran Battlecruiser. Impervious to normal attacks.

- **Attack: ATS Laser Battery x8** (9 dmg (+5 vs Armored, +10 vs Structure), every 0.225s, range 4)
- **MissilePod**: Fires a missile barrage to deal 50 damage to enemy units in the target area (with +? to light armor units).
- **Emergency Thrusters**: Increases the Medivac's movement speed by 70% for 8 seconds.
- **Overdrive**: Each laser turret temporarily attacks up to 2 enemies.

### Hero Nova (`NovaHero`)
*Special* · 100 HP

Dominion covert operative. Can equip and use a variety of weapons and gear. Can attack different enemy units based on weaponry.

- **Attack: Blazefire Edge** (30 dmg splash, every 1.2s, range 6)
- **Attack: Blazefire Blaster** (80 dmg splash, every 1.2s, range 8)
- **Attack: NovaHero**
- **Blink**: Teleports to the target location. Can only be used once every 20 seconds. Grants stealth for 5 seconds after teleporting.
- **Fury of One**: Rapidly jump to random enemies within 5 radius 10 times, attacking each of them for 180 damage. A single target can be hit more than once. Can target ground and air units.
- **Dash Attack**: Dashes forward and deals 100 damage to enemy ground units in a straight line.Does not damage friendly units.
- **Stim Infusion**: Increases Nova's attack speed and movement speeds by 50% for 10 seconds. Heals Nova for 200 life over the effect's duration.
- **Holo Decoy**: Deploys a holographic duplicate of Nova that can be controlled. The hologram deals 25% of Nova's damage and takes 25% less damage.

### Hybrid Behemoth (`HybridBehemoth`)
*Special* · 1250 HP · 2 armor

Colossal creature made from both Protoss and Zerg DNA. Capable of powerful attacks. Can attack ground units. Detector

- **Attack: Claws** (50 dmg, every 1s, range 1.2)
- **Attack: Bio-Barrage** (50 dmg splash, every 1.8s, range 6)
- **Consume DNA**: Absorbs the target unit's life essence.
- **Constricting Slime**: Sprays slime on nearby enemies, slowing them for 5 seconds.
- **Reinforced Shield** *(passive)*: The damage received by this unit is capped at 13.

### Imitator (`ReplicantHero`)
*Special* · 200 HP · 100 shields · 1 armor · Light Mechanical Heroic

It is a robotic splitting unit that can use purification explosions for large area damage. Can attack ground units

- **Attack: Replicator Weapon** (6 dmg, every 1.5s, range 6)
- **Hero Mimic**: The imitator mimics the target hero unit. Air units/buildings can also be targeted.
- **Total Mimic**: The imitator mimics any unit. Warning! The hero mimic skill may not work if there are no heroes on the map, or it may only be useful in situations more efficient than the hero's abilities.

### James "Sirius" Sykes (`TychusWarhound`)
*Special* · 650 HP · 1 armor

One of the Guns. Adept at deploying Turrets and imbuing both himself and his Turrets with special abilities. Can use Deploy Warhound Turret. Can attack ground and air units.

- **Attack: Big Tom** (23 dmg, every 1.7s, range 7)
- **Attack: ##id##**
- **Deploy Warhound Turret**: Deploy an automated defensive turret. Turrets gain the same gear bonuses as Sirius himself. Times out after 60 seconds. Holds up to 5 charges. Can attack ground and air units.
- **Moebius M34 Terror Rounds** *(needs upgrade)*: Based on the target unit, there is a ?% chance to cast fear in the area of effect. Enemies within the area will be frightened and move erratically for 3 seconds.
- **SA-55 Thunderbolt Missiles**: Shoots 8 missiles at enemy units, dealing 30 damage each.
- **Energy Recharge**: Restores energy at a rate of ? per second. While restoring energy, no attacks or abilities can be used. Can be used when energy is below 100
- **Tychus Outlaw Common Ability 4**
- **Tychus Outlaw Common Ability 5**
- **Barrage**: Stuns all enemies and deals 300 damage over 5 seconds in a large area.
- **Big Red Button**: Calls down a Nuclear Strike at a target location. Nukes take 3 seconds to land, but they deal up to 1000 damage in a large area.

### Ji'nara (`PitAlarak`)
*Special* · 250 HP · 150 shields · 1 armor · Biological

First Ascendant of the Tal'darim. A ruthless psionic warrior who seeks vengeance against Amon.

- **Attack: Psionic Discharge** (35 dmg, every 1.25s, range 7)
- **Attack: Psionic Shockwave** (50 dmg, every 1.5s, range 7)
- **Blink**: Teleport to a nearby target location.
- **Energy Surge**: After concentrating, it casts a powerful energy wave at the targeted point. You cannot move while concentrating. * Damage 1.5 units up to ?(+?) damage 3.5 units up to ?(+?) damage 15 units up to ?(+?) damage
- **Psionic Orb**: Releases a sphere that deals ? damage per second to all enemies in its path.
- **Sacrifice**: Sacrifices a Zealot to fully recharge the Ascendant's energy. Can only target Zealots Automatically absorbs when energy is less than 50.
- **Jinara** *(passive)*: The Zerg begins with one absorption of the sacrificial unit. The Zerg increases the shield regeneration of nearby friendly units.
- **Power Overwhelming** *(passive)*: The Ascendant permanently gains +25% ability damage and +25 shields each time it uses Sacrifice. This effect stacks up to a maximum of 10.

### K5 Kerrigan (`K5Kerrigan`)
*Special* · 300 HP · 200 shields · 1 armor

Kerrigan is a powerful hero. She has a large amount of life, strong attacks, and devastating psionic abilities.

- **Attack: Energy Blast** (30 dmg, every 1.5s, range 6)
- **Heroic Fortitude** *(passive)*: Kerrigan gains +200 maximum life. Life-regeneration rate increased by 100%.
- **Metamorph Aura**: Generates an aura that increases the attack speed of surrounding units by ?% for ? seconds.
- **Chain Reaction** *(passive)*: Kerrigan's attacks deal normal damage to her target then jump to additional nearby enemies. Deals 10 damage to up to four additional targets.
- **Fury** *(passive)*: Each attack temporarily increases Kerrigan's attack speed by 10%. Can stack up to 50% increased attack speed.
- **Immobilization Wave**: Deals 10 damage to enemies in a large area around Kerrigan and stuns them for 10 seconds. Heroic units are slowed.
- **Mutating Carapace** *(passive)*: Kerrigan gains 30% of damage dealt as extra life. This bonus life constantly degenerates.
- **Apocalypse**: Deals 300 damage to enemy units and 700 damage to enemy structures in a large area.
- **Zergling Reconstitution** *(passive)*: Killed Zerglings respawn from your primary Hatchery at no cost. Respawns up to 10 Zerglings every 30 seconds until all Zerglings have returned to life.
- **Spawn Banelings**: Kerrigan summons a timed baneling 4 units.
- **Drop-Pods**: Delivers Primal Zerg forces with timed life to the battlefield. Drop-Pods contain 25 Zerglings, ? Roaches, and ? Hydralisks.

### Kev "Rattlesnake" West (`TychusMarauder`)
*Special* · 625 HP · 1 armor

One of the Muscle. Adept at supporting friendly units and dealing with armored ground units. Can use Deploy Revitalizer. Can attack ground units.

- **Attack: TychusPunisherGrenades** (40 dmg (+40 vs Armored), every 1.8s, range 6)
- **Attack: ##id##**
- **Deploy Revitalizer**: Places a structure on the ground that heals all friendly units in an area around the structure for 2% of their life every second.
- **Secret Stash Stimpack**: The rattlesnake recovers 2 health per second and increases its attack power and movement speed for 15.0 seconds.
- **Tychus Outlaw Common Ability 4**
- **Tychus Outlaw Common Ability 5**
- **Barrage**: Stuns all enemies and deals 300 damage over 5 seconds in a large area.
- **Big Red Button**: Calls down a Nuclear Strike at a target location. Nukes take 3 seconds to land, but they deal up to 1000 damage in a large area.

### Leviathan (`Leviathan`)
*Special* · 1000 HP · 2 armor

Colossal Zerg flyer. Can unleash multiple devastating attacks. Can attack ground and air units.

- **Attack: Bile Swarm** (10 dmg, every 2.5s, range 12)
- **Attack: Tentacles** (20 dmg, every 2.21s, range 12)
- **Bio-Plasmid Discharge**: Fires bio-plasma discharge at the target, dealing 25 damage to a wide area.
- **Bio-Stasis**: Affected units enter a bio-stasis state for 12 seconds, unable to fight.
- **Spawn Mutalisk**: Spawns a Mutalisk.
- **Guardian Lord Generation**: Summons a Guardian.
- **Basilisk Swarm Generation**: Generates multiple Zerglings around the massive creature.

### Maar (`Maar`)
*Special* · 500 HP · 500 shields · 1 armor

Powerful psionic attacker. Can attack ground and air units. Detector, Regenerative

- **Attack: Psionic Shock** (20 dmg (+20 vs Armored, +20 vs Structure), every 1.5s, range 2)
- **Maar Channel Start**
- **Psionic Shockwave**: Releases a burst of psionic energy radiating outward from the Hybrid, knocking away all units and stunning them momentarily.
- **Time Warp**: Reduces enemy movement and attack speed in the target area for ? seconds.
- **Death Ray**: Fires a death beam at the target area, dealing 8 seconds of total 800 damage.

### Megalith (`MegalithCutter`)
*Special* · 750 HP · 500 shields · 3 armor · Mechanical Psionic

A temporary transport for Aurana. Can interface with and reprogram corrupted Security Terminals.

- **Attack: Purifier Laser** (45 dmg, every 1.65s, range 6)
- **Attack: Incendiary Beam** (15 dmg, every 1.65s, range 6)
- **Megalith Cutter Beam**: The Megaris fires a cutting beam for 15 seconds, dealing ? damage per second.
- **Purifier Beam**: Fires a beam that deals 360 (960 vs Armored) damage over 15 seconds. The beam will auto-acquire targets if not manually controlled.
- **Reconstruction Beam**: Assault building does not gain bonus speed from Evolution Aura. * Affected by Evolution Aura. * Evolution Aura increases damage.
- **Virus Cure Beam**

### Miles "Blaze" Lewis (`TychusFirebat`)
*Special* · 1000 HP · 2 armor

One of the Muscle. Adept at dealing with masses of weak ground units. Can use Oil Spill. Can attack ground units.

- **Attack: TychusFirebatFlameThrower** (36 dmg (+17 vs Light), every 1.4s, range 2.5)
- **Attack: ##id##**
- **Oil Spill**: Douses enemy ground units in oil, reducing attack and movement speed by 75% and preventing them from cloaking. When a unit under the effect of Oil Spill is hit by a fire attack, it takes 1 (? vs Light) damage per second over 10 seconds.
- **Tychus Outlaw Common Ability 4**
- **Tychus Outlaw Common Ability 5**
- **Barrage**: Stuns all enemies and deals 300 damage over 5 seconds in a large area.
- **Big Red Button**: Calls down a Nuclear Strike at a target location. Nukes take 3 seconds to land, but they deal up to 1000 damage in a large area.

### Moebius Hybrid (`HybridDominatorCoopBoss`)
*Special* · 1000 HP · 250 shields · 2 armor · Armored Biological Mechanical

A hybrid that is being enhanced by the Moebius Corps to acquire greater power.

- **Attack: Psi Blast** (30 dmg, every 1.5s, range 8)
- **Blink**: Teleports to a nearby target location. This ability can only be used once every 8 seconds.
- **Purification**: It places a drone on the target unit, briefly tracking it. Then, after a short delay, it deals 100 damage to a small area on the ground.
- **Damage Reflection**: Reflects damage of 15 for 10 seconds to enemies.

### Murvar (`DehakaMurvar`)
*Special* · 1250 HP · 2 armor

The Eternal Mother. Spawns Creepers and vomits acid to slow her victims.

- **Attack: Acid Saliva** (50 dmg, every 1.5s, range 6)
- **Spawn Swarm**: Generates a number of primal locusts for 25 seconds.
- **Oppressive Stench**: Creates a cloud that slows movement speed and prevents enemy units and structures from attacking and using energy-based abilities. Lasts for 10 seconds.
- **Make Way for the King**: Force this Pack Leader to retreat and return Dehaka to the field.

### Nux (`TychusSpectre`)
*Special* · 500 HP

One of the Fixers. Adept at dealing with masses of enemy units and waves. Can use Ultrasonic Pulse. Can be upgraded to be a Detector. Can attack ground and air units.

- **Attack: ##id##**
- **Ultrasonic Pulse**: Fires pulses of ultrasonic energy that lasts 6 seconds, causing 20 damage per second to enemy units in the target area. Does not damage friendly units. Holds up to 3 charges.
- **Tychus Outlaw Common Ability 4**
- **Tychus Outlaw Common Ability 5**
- **Barrage**: Stuns all enemies and deals 300 damage over 5 seconds in a large area.
- **Big Red Button**: Calls down a Nuclear Strike at a target location. Nukes take 3 seconds to land, but they deal up to 1000 damage in a large area.

### Primal Dehaka (`DehakaCoop`)
*Special* · 650 HP · 2 armor

Primal Pack Leader. Collects essence from his fallen enemies to change and grow in strength. Can attack ground units.

- **Attack: Claws** (50 dmg, every 1.3s, range 1.5)
- **Leap**: Dehaka leaps to the target location, dealing ? damage to nearby enemy ground units.
- **Intimidating Roar**: Dehaka terrifies nearby enemies, reducing their movement speed by 50.00% and attack speed by 25.00% for for 5 seconds.
- **Devour**: Instantly kill the target enemy unit to heal 5% Life and gain passive abilities based on the enemy type for 5 seconds. The cooldown is based on the amount of life the enemy has when killed. Air: Gain a ranged attackArmored: Gain bonus damage against armored unitsBiological: Heal 15% lifeLight: Gain move speedMassive: Gain armor and reflect damage at attackersMechanical: Gain attack speedPsionic: Explode with Psionic Energy and abilities cooldown 50% faster
- **Deep Tunnel**: Quickly burrow to any visible location.
- **Keen Senses**: It can detect cloaked, burrowed, and hallucinated units. Additionally, its health increases by ? and its shield increases by ?.
- **Primal Regeneration**: Allied units near Dehaka heal 1 life per second.
- **Scorching Breath**: Dehaka's fiery breath scorches the earth, dealing weapon damage (?) to all enemy ground units in its path.
- **Chitinous Plating**: Increases armor by 1.
- **Deadly Reach**: Allows Dehaka to attack air units.
- **Evolve Leap**: Dehaka leaps to the target location, dealing 25 + 50% weapon damage to all enemy ground units in the area. Level 2 - Leap range increased by 6, Damage increased to 25 + 75% weapon damage. Level 3 - Each enemy hit also grants Dehaka 0.5 armor for 2 seconds.
- **Evolve Intimidating Roar**: Dehaka intimidates nearby enemies, reducing their movement speed by 75% and attack speed by 25% for 5 seconds. Level 2 - Enemies affected by Intimidating Roar also cannot use abilities that cost energy. Level 3 - Enemies affected by Intimidating Roar also have armor reduced by 2.
- **Evolve Devour**: Dehaka instantly kills the target enemy to heal 5% Life and gain passive abilities based on the enemy type for 15 seconds. The cooldown is based on the amount of life the enemy has when killed. Level 2 - Passive bonuses last 25. seconds. Range increased by 3 Level 3 - Cooldown reduced by 20%. Range increased by 3.
- **Evolve Scorching Breath**: Dehaka's fiery breath scorches the earth, dealing weapon damage (?) to all enemy ground units in its path.
- **Evolve Primal Regeneration**: Dehaka passively heals all allied units nearby. Level 2 - 2 life per second. Level 3 - 3 life per second.
- **Evolve Keen Senses**: Dehaka can detect cloaked, burrowed, and phantasmal units. Additionally, his shield regeneration increases by ? and his shield is increased by ?.
- **Evolve Chitinous Plating**: Dehaka’s armor is increased by 1. Additionally, his health increases by ?.
- **Evolve Deadly Reach**: Dehaka can attack air units. Additionally, ?% attack speed increases the range by 1.00 units.

### Purifier Warden (`RoguePurifier`)
*Special* · 750 HP · 500 shields · 1 armor

A powerful rogue Purifier whose AI has become irreversibly unstable.

- **Attack: Incendiary Laser** (45 dmg, every 1.65s, range 6)
- **Attack: Sanitization Beam** (45 dmg, every 1.5s, range 6)
- **Spawn Support Alpha**: It uses powerful weapons to deal damage.
- **Spawn Support Omega**: It uses a skill to regenerate shields.
- **Spawn Support Beta**: It is a unit with high shields.

### Raynor Hyperion (`HyperionVoidCoop`)
*Special* · 2000 HP · 3 armor

- **Attack: ATS Laser Battery x2** (8 dmg, every 0.3s, range 10)
- **Hyperjump**: Hyperjump to the targeted location.
- **Yamato Cannon**: Fires a powerful plasma shell to attack the target and nearby units, dealing splash damage. * Damage 0.750 tiles for ? damage ? tiles for ? damage
- **Point Defense Drone**: Laser attacks nearby enemy units. This lasts for 25 seconds.
- **CommanderRaynorBansheeAirStrike**: Summons a timed Banshee. The Banshee deals damage upon arrival at the target area.

### Raynor Lab (`RaynorLab`)
*Special* · 500 HP · 1 armor · Heroic

Rebel commander of Raynor's Raiders.

- **Attack: C-14 Gauss Rifle** (28 dmg, every 0.8608s, range 6)
- **Saturation Rounds**: Fires multiple bullets straight ahead. Enemies hit by the bullets take 20 damage.
- **Stimpack**: Injects the unit with powerful stimulants that greatly increase attack and movement speeds for 15.0 seconds. Injures the unit for 10 of the unit's life.
- **Call in the Fleet**: Calls in close planetary support from Horner's Armada. The Armada does massive damage to random enemy units in the target area.
- **Flashbang Grenades**: Stuns and disables the Detection of enemy ground and air units in the target area for 3 seconds.Massive units and friendly units are immune.

### Rob "Cannonball" Boswell (`TychusHERC`)
*Special* · 500 HP · 2 armor

One of the Muscle. Adept at taking damage and dealing it back. Can use Heavy Impact. Can attack ground units.

- **Attack: TychusHERCWeapon** (50 dmg, every 1.8s, range 2)
- **Attack: ##id##**
- **Heavy Impact**: Cannonball pulls himself to the target location, dealing 10 damage and stunning enemy units on impact.
- **Critical Response System** *(passive)*
- **Tychus Outlaw Common Ability 4**
- **Tychus Outlaw Common Ability 5**
- **Barrage**: Stuns all enemies and deals 300 damage over 5 seconds in a large area.
- **Big Red Button**: Calls down a Nuclear Strike at a target location. Nukes take 3 seconds to land, but they deal up to 1000 damage in a large area.

### Sgt. Hammer (`HammerTank`)
*Special* · 750 HP · 2 armor · Armored Mechanical Heroic

- **Attack: 90mmCannons** (15 dmg (+10 vs Armored), every 1.04s, range 7)
- **Overdrive**: Temporarily greatly increases attack speed.
- **Siege Mode**: Deploys the Siege Tank in Siege Mode. In Siege Mode, range is greatly increased, and it deals splash damage, but it cannot move or attack nearby enemy units.
- **Spider Mine Deployment**: Spider mines track and explode on enemy units within a certain distance, dealing strong area damage. Spider mines buried underground can only be detected by detecting units.
- **Big and Beautiful Missile**: Fires a powerful projectile to the target point. The projectile passes through enemies and deals 50 damage. When the projectile reaches its final target location, it causes a powerful explosion, dealing 75 damage.
- **Gravity Bullet**: Fires a gravity round at the target point. Enemy units hit by the gravity round take 8 damage and are pushed away.

### Stank (`Stank`)
*Special* · 1500 HP · 3 armor

Heavy assault special infested. Can leap into the air and stun enemy units upon landing. Resistant to sunlight. Can attack ground units.

- **Attack: Kaiser Blades** (25 dmg, every 0.861s, range 0.75)
- **Headbutt**: The Stank headbutts and pushes back units, dealing 35 damage.
- **Wild Mutation**: Increases maximum health by ?, armor by 2, and attack speed by 50% for 10 seconds.

### Stone (`NovaStoneHeroic`)
*Special* · 250 HP · 1 armor · Heroic

Elite covert operative. Equipped with a variety of gear and weaponry.

- **Attack: C-10 Canister Rifle** (20 dmg (+10 vs Light), every 1.5s, range 6)
- **Attack: C10CanisterRifle** (10 dmg (+10 vs Light), every 1.5s, range 6)
- **Sniper Round**: Deals 300 damage with a precise shot. Ignores armor. Can only target biological units
- **EMP**: Deals 100 damage to the shields of enemy units within the target area and drains their energy. Cloaked units are revealed for 10 seconds after being hit.
- **Defensive Matrix**: Encloses the stone in a protective shield that absorbs ? damage. While the shield is active, the stone is immune to mind control. The shield lasts for 30 seconds.
- **Blink**: Stone teleports to a nearby target location. Can only be used once every 10 seconds. Grants stealth for 5 seconds after teleporting.
- **Stim Infusion**: Increases Stone's movement speeds by 50% for 10 seconds. Heals Stone for 200 life over the effect's duration.
- **NukeCalldown**: Drops a nuclear missile on the selected location. The nuke drops after 20 seconds, dealing up to 300 damage to enemies in a wide area (an additional 200 to structures). Can be reloaded at a Control Nexus.

### Super Gary (`SuperGaryStetmann`)
*Special* · 1000 HP · 3 armor

Stetmann's super best friend! Can use E-Gorb, Stetellite Overcharge, Semi-Stable Mass Transportation, and Gary-zone. Can attack ground and air units.

- **Attack: Gary's Bigger Helper** (45 dmg, every 1s, range 7)
- **E-Gorb**: Releases an electric orb that deals 32 damage per second to all enemies in its path. Super Gary always fires 3 orbs.
- **Remnant Recycler** *(passive)*: When one of Stetmann's Mecha Zerg is destroyed and drops its Mecha Remnants near this unit, they are collected to be reconstructed at the corresponding tech building.
- **The Best Oil** *(passive)*: When Super Gary absorbs a Mecha Remnant, he gains 10% increased attack speed and regenerates an additional 1 life per second for 30 seconds.
- **Super Gary Zone**: Creates a strong buff zone around Super Gary for ? seconds. Nearby units gain powerful buffs. Buff effects - Movement Speed: -1098.5% increase - Attack Speed: -1098.5% increase * Mecha Zerg Buff effects - Movement Speed: -1098.25% increase - Attack Speed: -1098.25% increase - Armor: 1 increase - Health Regeneration: ? increase - Energy Regeneration: ? increase
- **F.A.S.T. Overload**: Increases a friendly unit's attack speed by 30%. Effect lasts for 30 seconds.
- **H.U.G.S. Overload**: Surrounds a unit with a shield that can absorb up to 100 damage. Effect lasts for 30 seconds.
- **J.U.I.C.E. Overload**: Restores 30 Egonergy and energy to a friendly unit over 30 seconds.

### Telbrus (`ZeratulSummonKarass`)
*Special* · 80 HP · 380 shields · Heroic

Call down Telbrus and his legendary legion of Zealots to aid in the battle. This legion cannot be directly controlled but can be guided via the top-bar and will fight for 60 seconds.

- **Attack: Psionic Discharge** (28 dmg, every 1.25s, range 6)
- **Rock**: Fires fire orbs at the target area, dealing ? damage.
- **Fire**: The Tesseract Keystone slows down enemies within the effect range when attacked.
- **Blizzard**: After casting, Telbrus' weapon is changed to fire orbs for 10 seconds.
- **Lightning Strike**: Strikes the target location with lightning, dealing 50 damage.
- **Blink**: Teleports Zeratul to a nearby location.
- **Psionic Storm**: Creates a storm of psionic energy that lasts 4.09 seconds, dealing 112 damage to all enemy units and restoring ? shields to all friendly units in a large target area.
- **Feedback**: Drains all energy from the target. Deals 0.5 damage per point of energy.

### Terratron (`SS_TerraTron`)
*Special* · 2000 HP · 2 armor · Armored Mechanical Robotic Massive Heroic User1

- **Attack: Serrated Blade** (20 dmg splash, every 3s)
- **Attack: SS_Terra Tron Head Tracking** (every 0.5s, range 50)
- **SS_TerraTronSawAttack**: Throws serrated blades at the target area. The serrated blades stay for 15 seconds and deal 8 damage per second.
- **Bunker Toss**: Drops a bunker at the target area, dealing 25 damage and stunning for 3 seconds.
- **Engineering Bay Toss**: Drops an engineering bay at the target area, dealing 50 damage. The dropped engineering bay will explode after 40 seconds.
- **Emergency Thrusters**: Increases the Medivac's movement speed by 70% for 8 seconds.

### Turkemperor (`Turkemperor`)
*Special* · 1250 HP · 3 armor · Massive Heroic

- **Attack: Peck of Judgment** (45 dmg (+250 vs Structure) splash, every 1.35s, range 2)
- **Attack: Noxious Discharge 1** (30 dmg (+20 vs Armored), every 0.4s, range 6)
- **Piercing Spines**: Fires sharp spikes at the target location. The spikes pierce through everything, dealing 20 damage and stunning the target for 1.00 seconds.
- **Summon Turkey Family**: The Chimeras create multiple turkeys.
- **TerrifyingGobble**: Immobilizes nearby enemy units in fear. Affected units cannot receive commands temporarily.

### Twilight Executor (`SpecialHighArchon`)
*Special* · 1000 shields · Psionic Massive Heroic

Attacks with powerful psionic energy. Can attack both ground and air units

- **Attack: Psionic Shockwave** (55 dmg (+10 vs Biological) splash, every 1.754s, range 3.5)
- **Forked Lightning**: Fires lightning that chains to enemy units, each dealing 20 damage. Units hit by lightning will be stunned for 2.50 seconds and their movement speed will be reduced by 50%. Electrocuted enemy units cannot become chain targets.
- **Zelnaga Overseer Summon**: Summons a Xel'Naga Overseer.
- **Purification**: Summons a Dark Crystalline Tower to provide power to a defensive grid. * Affected by Evolution Aura. * Tower range increases as the unit upgrades.

### Tychus Findlay (`TychusCoop`)
*Special* · 650 HP · 1 armor

- **Attack: Sweet Talker** (18 dmg splash, every 0.3s)
- **Attack: ##id##**
- **Shredder Grenade**: Deals 75 damage to enemy units in the target area.
- **Tychus Outlaw Common Ability 4**
- **Tychus Outlaw Common Ability 5**
- **Barrage**: Stuns all enemies and deals 300 damage over 5 seconds in a large area.
- **Big Red Button**: Calls down a Nuclear Strike at a target location. Nukes take 3 seconds to land, but they deal up to 1000 damage in a large area.

### Tychus Odin (`TychusOdin`)
*Special* · 1000 HP · 3 armor

The Odin is a massive siege walker capable of leveling entire cities. Can attack ground and air units.

- **Attack: Hellfire Missile Launchers** (25 dmg splash, every 2.5s, range 10)
- **Attack: T800 Cannon** (55 dmg (+115 vs Structure), every 2.5s, range 7)
- **Burst Fire**: Focuses a barrage on the selected area over 5 seconds, dealing 300 damage. Can attack ground units and structures
- **Annihilate**: Bombards the front. Each bombardment deals 50 damage.
- **Odin Dash Attack**: Odin charges forward, knocking back units and dealing 50 damage.
- **Tychus Evacuation** *(passive)*: Upon the destruction of Tychus’ Odin, enemy units in the vicinity are stunned for 2.50 seconds. Additionally, there is a ?% chance that Tychus Findlay will escape and join the battlefield.
- **Tychus Outlaw Common Ability 5**
- **Barrage**: Stuns all enemies and deals 300 damage over 5 seconds in a large area.
- **Big Red Button**: Calls down a Nuclear Strike at a target location. Nukes take 3 seconds to land, but they deal up to 1000 damage in a large area.
- **Tychus Outlaw Common Ability 1**
- **Tychus Outlaw Common Ability 2**
- **Tychus Outlaw Common Ability 3**
- **Tychus Outlaw Common Ability 4**

### Urun (`Urun`)
*Special* · 400 HP · 200 shields · 2 armor · Heroic

Air-superiority fighter. Can use Graviton Beam. Can attack air units.

- **Attack: Energy Beam** (25 dmg splash, every 0.5s, range 6)
- **Graviton Beam Urun**: Lifts up to 20 enemy units in the target area for 15 seconds.
- **Urun's Fury**: Casts a powerful buff on the target for 15 seconds. After the buff expires, the target suffers a debuff due to overload for 8 seconds. Buff Effects - Attack speed ?% increase - All attack damage ?% increase - Health ? increase - Shield ? increase - Armor 1 increase - Shield armor 1 increase * Debuff Effects - Movement speed ?% decrease - Armor ? decrease - Shield armor ? decrease
- **Temporal Field**: Aimed fire that deals 500 damage. Ignores defense. Only biological units can be targeted
- **GravitonBeam**: Makes the target unit float in the air, disabling its abilities. Effect lasts up to 10 seconds. Massive units are immune.

### Valerian Mengsk (`ValerianLab`)
*Special* · 250 HP · 1 armor

Emperor of the Terran Dominion.

- **Drop Request**: Requests a bombing at the specified location. The bombing site deals 30 damage and summons a random unit.
- **Forced Conscription**: Drops a Supply Bunker from orbit along with 6 unfortunate Trooper souls to man it.
- **Dogs of War (Level 4)**
- **Contaminated Strike**: Loads all your Earthsplitter Ordnance with an experimental payload to target any area on the map. Payloads randomly land near the target area, causing enemies to run in fear and saturating the area in irradiated biomaterial, causing all enemies who enter to take 5 damage per second. Affected units cannot cloak.
- **Bug Fix Button**: Fixes issues related to unresponsive building abilities.
- **Blink**: Teleports to a nearby target location. This ability can only be used once every 8 seconds.

### Vega (`TychusGhost`)
*Special* · 500 HP

One of the Fixers. Adept at taking control of enemy units. Can use Dominate. Can be upgraded to be a Detector. Can attack ground and air units.

- **Attack: ##id##**
- **Dominate**: Temporarily take control of target enemy unit and increases its damage by 50.0%. Dominated units self-destruct after 240 seconds. Holds up to 3 charges.
- **Psi Projector** *(needs upgrade)*: Brings up to 5 enemy air units to the ground, allowing units to attack them as if they were ground units.
- **Tychus Outlaw Common Ability 4**
- **Tychus Outlaw Common Ability 5**
- **Barrage**: Stuns all enemies and deals 300 damage over 5 seconds in a large area.
- **Big Red Button**: Calls down a Nuclear Strike at a target location. Nukes take 3 seconds to land, but they deal up to 1000 damage in a large area.

### Void Kerrigan (`KerriganVoid`)
*Special* · 400 HP

Queen of Blades and leader of the Swarm. Powerful psionic ranged attacker.

- **Attack: Energy Blast** (30 dmg, every 1.5s, range 6)
- **Leaping Strike**: Kerrigan leaps to her target and deals 75 damage. Can be used without a target to travel quickly.
- **Spawn Banelings**: Kerrigan spawns 4 Banelings for a limited time.
- **Mend**: Heals Kerrigan for ? life and friendly biological units nearby for ? life. An additional 50% of the amount healed regenerates over 15 seconds.
- **Drop-Pods**: Delivers Primal Zerg forces with timed life to the battlefield. Drop-Pods contain 25 Zerglings, ? Roaches, and ? Hydralisks.

### Void Thrasher (`VoidThrasherWalker`)
*Special* · 1000 HP · 250 shields · 1 armor

A powerful behemoth birthed from the Void.

- **Void Barrage**: Fires a Void Strike at the target unit, dealing 25 area damage.
- **Lightning AoE**: Fires 15 lightning attacks dealing area damage in the target area, 3 times.
- **Fast Recharge** *(passive)*: When not using energy for a set time, energy regeneration increases by 20.
- **Zealot**: Powerful melee warrior. Can use Charge. Can attack ground units.
- **Stalker**: Ranged attack strider. Can use Blink. Can attack ground and air units.
- **Colossus**: Powerful battle strider. Can walk up and down cliffs. Attacks incinerate multiple enemies at once. Can attack ground units.
- **Immortal**: Assault strider. Can use Barrier to absorb damage. Can attack ground units.
- **Carrier**: Capital ship. Builds and launches Interceptors that attack enemy targets. Can attack ground and air units.
- **Morph to Zergling**
- **Hydralisk**: Ranged attacker. Can attack ground and air units.
- **Ultralisk**: Heavy assault beast. Has an area-damage attack. Can use the Burrow Charge ability. Can attack ground units.
- **Marine**: General-purpose infantry. Can attack ground and air units.
- **Ghost**: Sniper. Can use Steady Targeting, EMP Round, and be upgraded to use Cloak. Can call down Tactical Nukes built at the Ghost Academy. Can attack ground and air units.
- **SiegeTank**: Heavy tank. Can switch into Siege Mode to provide long-range artillery support. Can attack ground units.
- **Banshee**: Tactical-strike aircraft. Can be upgraded to use cloak. Can attack ground units.

### Warhawk (`SkyTank`)
*Special* · 1000 HP · 3 armor · Heroic

- **Attack: Polariton Seeker Missile** (40 dmg, every 0.5s, range 10)
- **MissilePod**: Fires missiles to deal 125 damage to the target area.
- **Giant EMP**: Drains all shields of units in the target area and additionally stuns them for 2.50 seconds.
- **Charged Blast**: Summons a shadow battleship with lower attack strength than the real thing.

### Xanthos (`NovaXanthosAssault`)
*Special* · 2000 HP · 3 armor

Massive war machine. Equipped with a variety of modular weapon systems. Can attack different enemy units based on active arsenal.

- **Attack: Flamethrower** (8 dmg (+4 vs Light) splash, every 0.5s, range 7)
- **Attack: Railgun Module** (150 dmg (+50 vs Armored), every 2s, range 12)
- **Attack: Vulcan Blaster** (8 dmg, every 0.2s)
- **Death Laser**: Fires an annihilation laser forward, dealing 75 damage.
- **Repair Mode Off**
- **Repair Mode On**
- **Tac Fighter**: The Hyperion's fighters. Excellent at engaging enemy spacecraft and long-range targets. Can attack air units.
- **RocketBarrage**: A regional bombardment weapon system. Launches 7 missiles across a wide area, dealing 50 damage to multiple units simultaneously. Can attack ground and air units
- **Plasma Shot**: Fires a slow moving ball of plasma that deals 20 damage to enemies in its path and leaves behind a trail of plasma that damages enemies within it.

### Xel'Naga Construct (`XelNagaConstruct`)
*Special* · 1250 HP · 2 armor

Powerful guardians that test the strength of those who seek the Halls of Revelation.

- **Attack: Optic Blast** (40 dmg, every 2s, range 7)
- **Summon Charged Crystals**: Marks a location on the ground. After 4 seconds, a Zerg creature will deal 75 area damage at that location.
- **Xel'Naga Shadow Step**: Uses Shadow Step to move to the target location over 5 seconds. While moving, no orders can be issued, and all incoming damage is reduced by ?%.
- **XelNaga Construct Smash**: After focusing for 2.5 seconds at the casting location, the Xel'Naga strikes the ground, pushing enemy units and dealing 120 damage. During focus, it becomes immune to damage.

### Xel'Naga Kerrigan (`KerriganEpilogue03`)
*Special* · 1000 HP · 2 armor

Ascended Xel'Naga. A being of godlike power and the only one who can stand against Amon.

- **Attack: Celestial Beam** (50 dmg splash, every 1.5s, range 4)
- **Improved Overlords** *(passive)*: Overlords morph instantly and provide 50% more supply.
- **Malignant Creep** *(passive)*: Increases the attack speed of friendly units by 30% while on creep. Increases the life regeneration of friendly units while on creep. Creep Tumors spread creep faster and farther.
- **Quantum Ray**: Kerrigan charges energy and fires a ray at the target enemy unit, dealing ? area damage.
- **Celestial Radiance**: Heals Kerrigan for 300 life and nearby friendly units in a huge radius for 100 life.
- **Extinction**: After channeling celestial energy for 5 seconds, Kerrigan releases a massive shockwave that deals 100 damage to all enemies on the map. All Void Entities are instantly obliterated.
- **Cosmic Fury** *(passive)*: Increases the attack and movement speed of nearby friendly units by 20%.
- **Creep Teleport**: Kerrigan teleports herself and all Zerg and Infested Terran units within a wide radius to any location on the map with creep. Only Zerg units are moved, once per use.

### Xel'Naga Zeratul (`ZeratulCoop`)
*Special* · 150 HP · 450 shields · 1 armor

Dark Prelate. Can search for Xel'Naga Artifact Fragments, which increase the power of his army and abilities.

- **Attack: Master Warp Blade** (100 dmg, every 1.5s, range 0.1)
- **Attack: Psionic Lightning** (50 dmg, every 1.5s, range 2)
- **Blink**: Teleports Zeratul to a nearby location.
- **Shadow Cleave**: Deals 100 damage to nearby enemies.
- **One With the Shadows** *(passive)*: This unit's energy regeneration rate is increased.
- **CommanderZeratulLevel15** *(passive)*: Zeratul will gain additional shields, increased Shadow Cleave damage, and additional charges of Blink with each Artifact Fragment he finds.
- **Void Armor**: Grants nearby friendly units +100 shields for 10 seconds.
- **Summon Void Seeker**: Transports Zeratul to a target location.
- **Deploy Void Seeker**: Deploys the Void Seeker to the target location, cloaking all friendly units and structures in the area and rendering them undetectable. Lasts 15 seconds.

### Zagara (`ZagaraVoidCoop`)
*Special* · 600 HP

Zagara is the first of Kerrigan's Broodmothers. She has a large amount of energy and can spawn special Zerg units to attack her enemies.

- **Attack: Acid Spines** (30 dmg, every 1.5s, range 6)
- **Relentless Swarmer** *(passive)*: Zagara's supply cap is limited to 100, but her combat units have reduced resource costs and morph times. Larvae spawn at an increased rate.
- **Baneling Barrage**: Launches 4 Banelings towards the target point. Each Baneling explodes for 40 damage (80 vs structures).
- **Spawn Hunter Killers**: Spawns 4 Hunter Killers at the target point that last 20 seconds.
- **Mass Frenzy**: Grants all friendly units on the map 25% attack speed and 25% movement speed for 15 seconds.
- **Infested Drop**: Calls down 10 drop-pods onto the target area, dealing 50 damage with each drop-pod and spawning a total of 10 Roaches that last 30 seconds.
- **Deep Tunnel**: Quickly burrow to target location.

### Zurvan (`ZurvanCore`)
*Special* · 1000 HP · 3 armor

The most powerful Primal Zerg on Zerus.

- **Attack: Volatile Spike** (15 dmg, every 3s, range 9)
- **Attack: Zurvan Dummy** (every 5s, range 20)
- **Spawn Primal Zergling**: Zurvan spits out a Primal Zergling.
- **Spawn Primal Hydralisk**: Zurvan spits out a Primal Hydralisk.
- **Summon Lavasaurs**: Zurvan spits out a Ravasaur.
- **Spawn Primal Ultralisk**: Zurvan spits out a Primal Ultralisk.
- **Zurvan Lightning Breath**: Fires a forward lightning breath 8 times, dealing 7 damage to all targets in front.

## Support draw units (54)

### Adept (`Adept`)
*AllRandom:Basic Support* · 90 HP · 90 shields · 1 armor

Purifier Faction Ranged specialist. Can use Psionic Transfer. Can attack ground and air units.

- **Attack: Purifier Glaive Cannon** (16 dmg (+6 vs Light), every 2.25s, range 6)
- **Psionic Transfer**: Projects an invulnerable Shade that can move but cannot attack. The Adept teleports to the Shade's location 10 seconds after activation. Can be canceled after activation.
- **Apostle Weapon Damage** *(passive)*: Units hit by the Adep's weapon suffer 5 seconds of increased damage taken by 2.
- **Acolyte Passive** *(passive)*: The Psionic Move Shadow applies a debuff to nearby units, reducing their attack power and attack speed. The debuff lasts for 5 seconds.

### Aircraft Transport (`MilitarizedColonistTransport`)
*AllRandom:Support General MorphFrom:ColonistTransport Support* · 500 HP · 1 armor

- **Attack: Gauss Cannon** (10 dmg, every 1s, range 7)
- **Air Transport APC Cargo Load** *(passive)*: When this unit dies, one of the following unit combinations is randomly created.

### Arbiter (`ArbiterMP`)
*AllRandom:Support General Support* · 200 HP · 150 shields

- **Attack: Warpspace Cannon** (10 dmg, every 1.5s, range 6)
- **Cloak Field** *(passive)*: Cloaks friendly units near the Arbiter.

### Armored Personnel Carrier (`ColonistTransport`)
*AllRandom:Support General Support* · 500 HP · 1 armor

The APC 300. Have the peace of mind to move forward.

- **Attack: Autogun** (6 dmg, every 1s, range 7)
- **Troop Transport APC Cargo Load** *(passive)*: When this unit dies, one of the following unit combinations is randomly created.
- **Morphs into:** Infested APC (`InfestedColonistTransportNova`), Aircraft Transport (`MilitarizedColonistTransport`), Militarized Transport (`MilitarizedColonistTransportNova`), Mengsk APC (`MengskTransport`)

### Brood Queen (`QueenClassic`)
*AllRandom:Support General Support* · 120 HP

Flying Support Unit. Can use Parasite, Ensnare, Spawn Broodlings and Spawn Creep Tumor.

- **Ocular Symbiote**: Increases a friendly unit's sight range by 5 and grants it the ability to detect cloaked and burrowed units for 180 seconds.
- **Ensnare**: Reduces movement of units in the targeted area by 50% for 6 seconds. Reveals cloaked and burrowed units.
- **Spawn Broodlings**: Kills target enemy ground or air unit and spawns 2 Broodlings from its corpse. Massive units and heroic units are immune.
- **CreepTumor**: A creep generator. Creep feeds nearby Zerg structures. A Creep Tumor can spawn one additional Creep Tumor. Bonus: Zerg move faster on creep.

### Changeling (`Changeling`)
*General Support* · 100 HP

- **Changling ON**: Allows the shapeshifter to react to nearby enemy units. If this button is visible, it is in the OFF state.
- **Changling OFF**: Prevents the shapeshifter from reacting to nearby enemy units. If this button is visible, it is in the ON state.
- **Gas Tower Range**: Displays the range of the Gas Turret effect.

### Conservator (`SentryFenix`)
*AllRandom:Support General Support* · 40 HP · 40 shields · 1 armor

Purifier Faction Robotic support unit. Can use Protective Field and Phasing mode. Can attack ground and air units.

- **Attack: EnergizerWeapon** (6 dmg, every 1s, range 6)
- **Protective Field**: Generates a shield that reduces all damage taken by allied units by ?%. ?
- **Phasing Mode**: Transforms the Conservator to Phasing Mode and generates a power field as if it was a Pylon. The Conservator cannot move in this mode.
- **Morphs into:** Purifier (`SentryFenixUpgrade`)

### Corruptor (`Corruptor`)
*AllRandom:Support General Support* · 200 HP · 2 armor

Anti-air flyer. Can use Corruption. Can attack air units.

- **Attack: Parasite Spore** (14 dmg (+6 vs Massive), every 1.9s, range 6)
- **CorruptionAbility**: Covers the target unit with Zerg biofluid and increases the unit's defense by 3 for 30 seconds.
- **Caustic Spray**: Ejects a stream of acid, dealing ? damage per second for the first 10.0 seconds, then ? damage per second for the next 20.0 seconds. Focus Ability
- **Corruption Bomb**: Creates a bomb at the target location which explodes after 3 seconds, dealing 65 + 20 Armored damage to enemies within 2.2 radius. Channeled ability. Does not deal damage to friendly units.
- **Morphs into:** BroodLord (`BroodLord`), Mecha Corruptor (`CorruptorStetmann`)

### Corsair (`CorsairMP`)
*AllRandom:Support General Support* · 120 HP · 60 shields · 1 armor

Air-superiority fighter. Can use Disruption Web to prevent enemy ground units and structures from attacking. Can attack air units.

- **Attack: Neutron Flare** (5 dmg (+5 vs Light) splash, every 0.55s)
- **Disruption Web**: Creates an energy web on the ground, preventing structures and ground units within the area from attacking for ? seconds.
- **Dimensional Shift**: Moves the target to a different dimension for 10 seconds. The target cannot be attacked or use abilities and cannot provide power or technology.

### Dark Archon (`DarkArchon`)
*AllRandom:Support General Support* · 10 HP · 350 shields

Powerful attack caster. Can Confuse and Mind Control enemies. Can attack ground and air units.

- **Attack: Chaotic Torrent** (18 dmg splash, every 1.754s, range 3)
- **Mind Control**: Permanently takes control of a target enemy unit. Heroic units are immune.
- **Confusion**: Forces enemy units in the target area to attack each other for 10 seconds. Heroic units are immune.
- **Argus Crystal** *(passive)*: Dark Archons start with full energy.

### Defiler (`DefilerMP`)
*AllRandom:Support General Support* · 180 HP · 2 armor

Specialized support unit. Can use Consume, Dark Swarm and Plague.

- **Plague**: Infects all enemy units and buildings in the target area, inflicting 300 damage over 40 seconds. Cannot reduce units or buildings below 1 life. Ignores shields. Reveals infected cloaked units.
- **Consumption**: Absorbs an allied Zerg unit to recover ? energy. The absorbed unit dies.
- **Dark Swarm**: Zerg units [excluding mechanical Zerg], and infected Terran units inside the cloud gain ? seconds of invisibility. Invisible units inside the cloud deal ? damage every second. (exposed units can be attacked within the cloud).
- **Consume**
- **Evolve to Brutalisk**: Evolve into a Brutalisk.
- **Morphs into:** Plaguer (`Plaguer`), Primal Defiler (`DefilerPrimal`)

### Devourer (`Devourer`)
*AllRandom:AirBasic General Support* · 250 HP · 2 armor

Powerful anti-air flying unit. Can use Corrosive Acid. Can attack air units.

- **Attack: Corrosive Acid** (25 dmg (+25 vs Armored), every 2s, range 6)
- **Attack: Devourer Ground** (25 dmg (+25 vs Armored), every 2.5s, range 6)
- **Corrosive Acid**: Launches acid at all enemy units in the target area, reducing their attack speed and armor. Stacks 3 times.
- **Devour**: The Devourer pulls the target enemy to its position and deals 330 damage.
- **Evolve to Leviathan**: Evolve into a Leviathan.

### Drone (`Drone`)
*AllRandom:Worker General Support* · 40 HP

- **Attack: Spines** (5 dmg, every 1.5s, range 0.1)
- **Carry Biomass**: Carry the Quillgor Biomass to the Ancient One.
- **Harvest Quillgor Corpse**: Harvests a Quillgor Corpse for Biomass.
- **MapObjectInteract**
- **Wake Up!**: This worker is taking a nap. How lazy!
- **Bug Fix Button**: Fixes issues related to unresponsive building abilities.
- **Mutate into Automated Extractor**: Mutated over a Vespene Geyser to allow automatic harvesting of vespene gas.
- **EvolutionChamber**: Contains upgrades for Zerg ground units and Zerg hero units.
- **Mutate into Bile Launcher**: Bombards target location with bile, damaging ground and air units in the area.
- **Mutate into Sunken Colony**: Anti-ground defensive structure. Can attack ground units.
- **Mutate into Nydus Network**: Friendly ground units can instantly travel to other Nydus Networks or Nydus Worms. Usable: - Nydus Worm[Requires 50 gas] - Boarding Conditions: No Heroic, Armored, Massive traits; must be Zerg
- **Summon Omega Worm**: Summons an Omega Worm at the target location. Allied ground units can instantly teleport through Omega Networks to other Omega Networks or Omega Worms. Generates creep to supply nearby Zerg structures. Available: - Burrower[Gas cost 50] - Prerequisite: No hero trait, Zerg only
- **HydraliskDen**: Contains upgrades for Hydralisks. Can mutate into a Lurker Den. Enables: - Hydralisks from Larvae
- **Mutate into Lurker Den**: Contains an upgrade for Lurkers. Enables: - Lurkers from Hydralisks
- **Mutate into Scourge Nest**: Contains upgrades for Scourge and Zerg air units. Enables: - Scourge from Larvae - Corruptors from Larvae
- **Morphs into:** Primal Drone (`DehakaDrone`), Mecha Drone (`DroneStetmann`), Stukov Drone (`SIDrone`)

### EMP Scrambler (`ShadowScrambler`)
*Support* · 350 HP · 2 armor · Mechanical

Generates electromagnetic pulses that damage Protoss shields.

- **EMP Nova**: Releases EMP in all directions every 4 seconds for a total of 6 times, dealing damage to shields and stunning the units.
- **EMP**: Deals 150 damage to the shields of enemy units within the target area.
- **Attack Priority Low** *(passive)*: Units with this button visible have low aggro. If friendly units are nearby, they have a lower priority as targets.

### Energizer (`SentryPurifier`)
*AllRandom:Support General Support* · 40 HP · 160 shields · 1 armor

Robotic support unit. Can use Chrono Beam and Phasing Mode. Can be upgraded to use Reclamation. Can attack ground and air units.

- **Attack: EnergizerWeapon x2** (6 dmg, every 1s, range 6)
- **Chrono Beam**: Friendly target gains 25% attack speed and 50% movement speed.
- **Phasing Mode**: Transforms the Energizer to Phasing Mode and generates a power field as if it was a Pylon. The Energizer cannot move in this mode.
- **Fast Recharge** *(passive)*: When not in combat for a set time, energy regeneration increases by 10. Activates only in phase mode.
- **Time Amplification**: Gives a 100% increase to both movement speed and attack speed to up to 12 units.
- **Reclamation**: Temporarily takes control of target enemy mechanical unit. Reclaimed units self-destruct after 120 seconds.

### Gas Turret (`LabTurret`)
*General Support* · 300 HP · 1 armor

This automated-defense device releases gas that damages biological organisms.

- **Attack Priority Low** *(passive)*: Units with this button visible have low aggro. If friendly units are nearby, they have a lower priority as targets.
- **Gas Tower** *(passive)*: Units with immunity to gas, despite having biological traits, are unaffected by the Gas Turret. * Toxic Ultralisk * Toxic Mutalisk * Banelings * Toxicling

### Ghost (`Ghost`)
*AllRandom:Support General Support* · 100 HP

Sniper. Can use Steady Targeting, EMP Round, and be upgraded to use Cloak. Can call down Tactical Nukes built at the Ghost Academy. Can attack ground and air units.

- **Attack: C10CanisterRifle** (10 dmg (+10 vs Light), every 1.5s, range 6)
- **NukeCalldown**: Drops a nuclear missile on the selected location. The nuke drops after 20 seconds, dealing up to 300 damage to enemies in a wide area (an additional 200 to structures). Can be reloaded at a Control Nexus.
- **EMP**: Deals 100 damage to the shields of enemy units within the target area and drains their energy. Cloaked units are revealed for 10 seconds after being hit.
- **Snipe**: A careful shot, dealing 50 (? vs. Psionic) damage. Ignores armor. Can only target biological units.
- **Steady Targeting**: After carefully aiming for 2.00 seconds while not taking damage, the Ghost fires a sniper round dealing 170(+40 vs Psionic) damage. Ignores armor. Can only target biological units.
- **Snipe**: After carefully aiming, the Ghost fires a sniper round dealing 60 damage. Ignores armor. Can only target biological units.
- **EMP Blast**
- **Ionic Force Field**: Surrounded by a shield, it absorbs damage from each attack and can absorb a total of 75 damage. The shield lasts for 20 seconds.
- **Detector Cone On**
- **Place Psi-Emitter**
- **Morphs into:** Ghost Vulture (`GhostVulture`), Spec Ops Ghost (`GhostFemale_BlackOps`), Emperor's Shadow (`GhostMengsk`)

### Havoc (`Monitor`)
*AllRandom:Support General Support* · 40 HP · 40 shields

Robotic support unit. Can use Target Lock, Squad Sight, and Force Field. Detector

- **Attack: MonitorFakeWeapon** (every 3s, range 7)
- **Target Lock**: Increases damage dealt to target enemy unit by 15%. Effect lasts as long as the Havoc remains locked onto the target.
- **Squad Sight**: Increases the non-close range attack range of all allied units around by 10. 15 seconds of duration.
- **Force Field**: Creates a solid barrier that lasts for 15 seconds and impedes movement of ground units. Massive units shatter Force Fields on contact.

### Hercules (`HerculesLanderFlying`)
*AllRandom:Support General Support* · 500 HP · 1 armor · Heroic

Massive transport ship.

- **Consume**: Transport units into the Zerg Fortress. * Boarding Conditions - No trait: Hero, Huge, Structure - Race: Terran, Infested Terran - Maximum boarding capacity: 10
- **Land**: Lands the structure at a target location, allowing it to once again produce units, research upgrades, and use abilities.
- **Morphs into:** Spe-Hercules (`Hercules`), MilitarizedColonistShipFlying (`MilitarizedColonistShipFlying`)

### HighTemplar (`HighTemplar`)
*AllRandom:Support General Support* · 40 HP · 40 shields

Potent psionic master. Can use Feedback and be upgraded to use Psionic Storm. Can transform into an Archon. Can attack ground units.

- **Attack: Psionic Explosion** (9 dmg, every 1.754s, range 7)
- **PsiStorm**: Creates a storm of psionic energy that lasts 4 seconds, causing up to 109.6 damage to all enemy units in the target area. Does not damage friendly units.
- **Morphs into:** Aiur High Templar (`HighArchonTemplar`), Xel'Naga Arbiter (`ZeratulJudge`)

### Hive Mind Emulator (`HiveMindEmulator`)
*Support* · 300 HP

Defensive structure. Can permanently Mind Control Zerg units.

- **Mind Control**: Permanently takes control of the target enemy unit. * Gains the following effects. - Increases shield ?. Heroes are immune
- **Healing Mental Control**: Permanently takes control of the target enemy unit. * Gains the following effects. - Full health/shields recovery. - Increases shield ?. - Increases armor 1. - Increases shield armor 2. Heroes are immune
- **Mental Destruction Control**: Permanently takes control of the target enemy unit. * Gains the following effects. - Full health/shields recovery. - Increases shield ?. - Increases attack speed ?% - Increases movement speed -1098.500% - Increases attack power ?%. Heroes are immune
- **Warp ON**: The Mind Control Mimic warps units controlled by it toward the Mind Control Mimic. This button indicates it is OFF.
- **Warp OFF**: The Mind Control Mimic does not warp units controlled by it toward the Mind Control Mimic. This button indicates it is ON.

### Infestor (`Infestor`)
*AllRandom:Support General Support* · 150 HP

Infestation specialist. Can use the Fungal Growth and Infested Terran abilities.

- **FungalGrowth**: Slows the movement speed of enemy units to ?%, and deals 45 damage over 4 seconds seconds. Units in stealth or burrowed are revealed.
- **InfestedTerrans**: Spawn an Infested Terran. Infested Terrans last 30 seconds. Can cast while burrowed.
- **Consumption**: Absorbs health up to 50 from allied Zerg units, recovering 1 energy per absorbed health point for Infestors.
- **NeuralParasite**: Target unit is controlled by the Infestor for 15 seconds. The Infestor cannot take any other action while controlling an enemy unit. Channeled ability. Can cast while burrowed.
- **Parasitic Domination**: Target unit is permanently controlled by the Swarm.
- **Morphs into:** Mecha Infestor (`InfestorStetmann`), Primal Infestor (`InfestorPrimal`)

### Larva (`Larva`)
*AllRandom:Support General Support* · 25 HP · 2 armor

- **Larva and Egg**: Transforms into a high-aggro, Passable Egg. If the Alo is killed, one of the following unit combinations will be randomly generated.
- **Infestor**: Infestation specialist. Can use the Fungal Growth and Infested Terran abilities.
- **Ultralisk**: Heavy assault beast. Has an area-damage attack. Can use the Burrow Charge ability. Can attack ground units.
- **Corruptor**: Anti-air flyer. Can use Corruption. Can attack air units.
- **Hydralisk**: Ranged attacker. Can attack ground and air units.
- **Morph to Scourge**: Flying suicide unit. Scourge hatch in pairs from a single Larva. Can attack air units.
- **Morph to Defiler**
- **Morph to Swarm Host**: Siege unit that attacks by spawning Locust minions. Locusts can attack ground units.
- **Morph to Viper**: Flying caster. Able to manipulate battlefield conditions. Can use Parasitic Bomb, Consumption, Disabling Cloud, and Abduct abilities.Can attack air units.
- **Morphs into:** Mecha Larva (`LarvaStetmann`), Stukov Larva (`SILarva`), Primal Larva (`DehakaLarva`)

### Medic (`Medic`)
*AllRandom:Support General Support* · 60 HP · 1 armor

Support trooper. Heals nearby biological units.

- **Heal**: Heals allied biological units. Consumes 2.97 energy per second and heals 9 health Treatment grade (can be stacked with different grades) - Refer to Discord
- **Flare**: Allows the Medic to fire a flare. Reveals target area for 10 seconds. Not a detector.
- **Heal**: Heals a friendly biological target. Heals 9 life per 2.97 energy.
- **Morphs into:** Field Response Theta (`MengskMedic`), Skibi's Angel (`MercMedic`), Infested Medic (`InfestedMedic`)

### Medivac (`Medivac`)
*AllRandom:Support General Support* · 150 HP · 1 armor

Air transport. Heals nearby biological units. Can use Afterburners.

- **Heal**: Heals allied biological units. Consumes 2.97 energy per second, healing 9 health. * Healing grade (stacking healing is possible if grades differ) - See Discord for reference.
- **Emergency Thrusters**: Increases the Medivac's movement speed by 70% for 8 seconds.
- **MedivacLoad**: Carries units in the Medivac's transport bay. * Transport conditions - No traits: Heroic, Huge, Structure - With trait: Mechanical - Race: Terran, Infested Terran - Maximum cargo: 8
- **Morphs into:** Medivac BlackOps (`Medivac_BlackOps`), Imperial Intercessor (`MedivacMengsk`)

### Mothership Core (`MothershipCore`)
*AllRandom:Support General Support* · 130 HP · 60 shields · 1 armor

Mobile flying caster. Can use Purify and Mass Recall. Can upgrade into the Mothership. Can attack ground units.

- **Attack: Repulsor Cannon** (8 dmg, every 0.85s)
- **Time Warp**: Distorts the space in the target area for 30 seconds. Enemy ground units that enter the distortion field have their movement speed reduced by 40%.
- **Photon Overcharge**: Enhances the target unit and causes it to use a weapon that deals 30 damage for 45 seconds.
- **Deploy Pylon**: Quickly warps in a Pylon to any visible location.
- **Morphs into:** Aiur Mothership (`MothershipAiur06`), Tal’darim Mothership (`SOAMothershipv4`)

### NydusCanalCreeper (`NydusCanalCreeper`)
*General Support* · 400 HP · 1 armor

Creep Tower can launch creep in a chosen direction. Bonus: Zerg move faster on creep.

- **Creep Spray**: Places a large membrane in a wide area in the direction of casting.
- **Projectile Creep**: It launches a projectile to create creep at the target location. The projectile deals 50 damage to nearby units. Damaged enemies take additional 10 seconds of damage from all sources.
- **Attack Priority Low** *(passive)*: Units with this button visible have low aggro. If friendly units are nearby, they have a lower priority as targets.

### Observer (`Observer`)
*AllRandom:AirBasic General Support* · 40 HP · 20 shields

- **Gravitic Boosters** *(needs upgrade)*
- **Surveillance Mode**: Switches the Observer to Surveillance Mode. The Observer's sight increases by -1098.50%, but it cannot move. * In Surveillance Mode, the Observer grants the following buffs to nearby Protoss units. - Increases attack speed by 25.00%. - Increases shield regeneration by ?. - Increases shield armor by 1.
- **Morphs into:** Xel'Naga Watcher (`ZeratulObserver`)

### Oracle (`Oracle`)
*AllRandom:Support General Support* · 100 HP · 60 shields

Flying Caster. Can use Stasis Ward. Can attack ground units. Detector

- **Attack: Pulsar Beam x2** (15 dmg (+10 vs Light), every 0.86s, range 4)
- **Deactivate Pulsar Beam**: Deactivates the Oracle's Pulsar Beam and prevents it from attacking.
- **Stasis Ward**: Places a cloaked Stasis Ward at the target location that lasts 126 seconds. Once activated by an enemy ground unit, the ward traps nearby enemies in stasis for 25 seconds. Trapped units cannot be attacked or affected by abilities.
- **Revelation**: Revealed units gain 3 shield armor for 13 seconds.
- **Activate Pulsar Beam**: Charges the Oracle's Pulsar Beam and allows it to attack enemy ground units. Drains ? energy per second.
- **Void Siphon**: Siphons minerals from an enemy structure, dealing 3 damage and generating 3 minerals every second.
- **Entomb**: Creates Mineral Shields over Mineral Fields within the target area. Shields prevent minerals from being harvested for 60 seconds or until destroyed.
- **Morphs into:** Prophet (`OracleUpgrade`)

### Overlord (`Overlord`)
*AllRandom:Support General Support* · 200 HP

Provides supply. Supply allows you to create more units.

- **MorphToOverseer**: Advanced aerial observer. Provides the same supply as an Overlord. Detector
- **OverlordTransportLoad**: Loads units into the Overlord’s ventral sacs. Boarding Conditions - No trait: Heroic, Massive, Structure - Race: Zerg, Infested Terran - Max passengers: 8
- **Morphs into:** Overlord Transport (`OverlordTransport`), Overseer (`Overseer`), Mecha Overlord (`OverlordStetmann`), Mecha Overseer (`OverseerStetmann`)

### Perdition Turret (`PerditionTurret`)
*AllRandom:Building General Support* · 350 HP · 1 armor

Automated defensive turret. Burrows when there are no enemies nearby. Can attack ground units.

- **Attack: Flamethrower** (24 dmg (+4 vs Light), every 1s, range 4)
- **Salvage**: Salvages the structure, removing it and returning 100% of its mineral and gas value. Salvage takes 5 seconds to finish. Warning: once Salvage is triggered, it cannot be canceled.

### Preserver Prison (`PreserverPrison`)
*General Support* · 400 HP · 2 armor · Mechanical

The Protoss-Zerg Hybrid has imprisoned the Preservers in a stasis field and is using their psionic energies to recreate his physical form when he dies. Destroy the Preserver Prisons to permanently kill the Hybrid.

- **Soul Channel**: Every second, the target unit's health is modified by ?

### Probe (`Probe`)
*AllRandom:Worker General Support* · 20 HP · 20 shields

- **Attack: ParticleBeam** (500 dmg, every 1.5s, range 0.1)
- **MapObjectInteract**
- **Wake Up!**: This worker is taking a nap. How lazy!
- **Bug Fix Button**: Fixes issues related to unresponsive building abilities.
- **Orbital Assimilator**: Warped in over a Vespene Geyser to allow harvesting of vespene gas.
- **Pylon**: It supplies power to nearby structures. The Nexus has relatively low aggro. Construction limit: Must have fewer than 3 Nexus towers
- **Forge**: Contains weapon and armor upgrades for Protoss ground units and shield upgrades for all Protoss units and structures. Enables: - Photon Cannons from Probes
- **PhotonCannon**: This is a primary defensive structure. Can attack ground and air units Detector Build restriction: must have less than 7 Photon Cannons
- **Warp In Shield Battery**: Restores shields to nearby friendly units and structures. Can be upgraded to use Fortification Barrier.
- **Gateway**: Warps in Protoss ground units.
- **Warp In Xel'Naga Passageway**: Builds basic Protoss and Xel'Naga ground units. Enables: - Xel'Naga Ambushers
- **Warp In Core Forge**: Contains Artifact upgrades for Xel'Naga Ambushers, Xel'Naga Shieldguards, Tesseract Cannons, and Tesseract Monoliths. Enables: - Xel'Naga Shieldguards at the Xel'Naga Passageway - Tesseract Cannons from Xel'Naga Precursors
- **Warp In Tesseract Cannon**: Primary defensive structure. Can project itself onto the battlefield. Can use Shade Barrier to absorb damage. Can attack ground and air units. Detector
- **DarkShrine**: Contains an upgrade for Dark Templar. Enables: - Dark Templar at the Gateway - Archon Merge from Dark Templar
- **TwilightCouncil**: Enables: - Dark Shrine from Probes - Templar Archives from Probes
- **RoboticsBay**: Enables: - Colossi at the Robotics Facility
- **RoboticsFacility**: Warps in Protoss robotic units. Enables: - Observers - Warp Prisms - Immortals
- **Warp In Constructs Facility**: Builds Xel'Naga robotic constructs. Enables: - Xel'Naga Enforcers - Xel'Naga Void Arrays - Xel'Naga Watchers
- **Warp In Void Shrine**: Contains Artifact upgrades for Void Templar. Enables: - Void Templar at the Xel'Naga Passageway
- **Warp In Constructs Bay**: Contains Artifact upgrades for Xel'Naga Enforcers, Xel'Naga Void Arrays, and Xel'Naga Watchers. Enables: - Xel'Naga Abrogators at the Constructs Facility

### Psi Disrupter (`PsiDisruptor`)
*General Support* · 200 HP

Defensive structure. Slows the attack and movement speeds of all nearby Zerg units. Heroic units are immune.

- **Psi Disruption** *(passive)*: It increases the movement speed and attack speed of all nearby friendly units. Hero units are immune

### Purifier (`SentryFenixUpgrade`)
*MorphFrom:SentryFenix Support* · 40 HP · 40 shields · 1 armor · Light Mechanical Psionic


### Queen (`QueenCoop`)
*AllRandom:Support General Support* · 175 HP · 1 armor

Defensive unit. Can use Spawn Larvae, Spawn Creep Tumor, and Transfusion. Moves much faster on creep. Can attack ground and air units.

- **Attack: AcidSpines** (9 dmg, every 1s, range 8)
- **Attack: Talons** (25 dmg (+2 vs Armored, +25 vs Mechanical), every 1s)
- **Attack: Acid Spines** (25 dmg (+2 vs Armored, +25 vs Mechanical), every 1s, range 3)
- **BuildCreepTumor**: A creep generator. Creep feeds nearby Zerg structures. A Creep Tumor can spawn one additional Creep Tumor. Bonus: Zerg move faster on creep.
- **Transfusion**: Restores ? health to the target biological unit or building immediately.
- **Bug Fix Button**: Fixes issues related to unresponsive building abilities.
- **MorphMorphalisk**: Target Hatchery, Lair, or Hive spawns 3 Larvae in 40 seconds.
- **Morphs into:** Swarm Queen (`Queen`), Naktul (`BroodMother`)

### Raven (`Raven`)
*AllRandom:Support General Support* · 140 HP · 1 armor

Aerial support unit. Can use Auto-Turret, Interference Matrix, and Anti-Armor Missile. Detector

- **AutoTurret**: Automated defensive turret. Can attack ground and air units.
- **HunterSeekerMissile**: Deploys Tracking Missiles. The missiles immediately fire and chase the target unit, dealing 50 (additional shield damage: 15) upon impact.
- **Data Scrambler Missile**: It makes the target unit absorb all damage for 8 seconds.
- **Morphs into:** Raven Type-II (`Raven_BlackOps`), Imperial Witness (`RavenMengsk`), Theia Raven (`HHRaven`)

### Replicant (`Replicant`)
*AllRandom:Support General Support* · 100 HP · 150 shields · 1 armor

Robotic disruption unit. Can use Purification Nova to deal heavy area damage. Can attack ground units.

- **Attack: Replicant Weapon** (6 dmg, every 1.5s, range 6)
- **Replicate**: The replicant transforms into the target unit.

### Science Vessel (`ScienceVessel`)
*AllRandom:Support General Support* · 200 HP · 1 armor

Aerial support unit. Can use Irradiate and Nano-Repair abilities. Detector

- **Nano-Repair**: Heals allied mechanical units. Consumes 2.97 energy per second to restore 9 health Healing Tier (can stack if tiers are different) - See Discord for details
- **Defensive Matrix**: Surrounds the target with a shield that absorbs up to 200 damage. The shield lasts for 20 seconds.
- **Irradiate**: Damages an enemy biological unit and adjacent enemy biological units, dealing ? damage over 25 seconds.
- **Tactical Jump**: Warps to the target location. Aircraft is invulnerable while warping.
- **Morphs into:** Elite Science Vessel (`ScienceVesselElite`)

### Scientist (`Scientist`)
*AllRandom:Support General Support* · 60 HP

A terran expert in the sciences.

- **Nano-Repair**: Heals allied mechanical units. Consumes 2.97 energy per second to restore 9 health Healing Tier (can stack if tiers are different) - See Discord for details
- **Place Turrey**
- **Morphs into:** Science Officer (`DOMScientist`), Scientist Officer (`ScientistOfficer`), Station Officer (`StationOfficer`)

### SCV (`SCV`)
*AllRandom:Worker General Support* · 45 HP

- **Attack: FusionCutter** (5 dmg, every 1.5s, range 0.1)
- **MapObjectInteract**
- **Wake Up!**: This worker is taking a nap. How lazy!
- **Advanced Construction**: Multiple SCVs can build a structure, reducing its construction time. Repair has no resource cost.
- **Build Automated Refinery**: Improved Refinery that sends refined vespene gas straight to the Command Center via short-range warp fields. Eliminates the need for SCVs in vespene gas production.
- **SupplyDepot**: Defensive structure. The supply depot can be lowered underground so that units can pass through. Build restriction: Must have less than 8 supply depots
- **EngineeringBay**: Contains upgrades for Terran infantry units. Enables the construction of Terran defensive structures.
- **Bunker**: Defensive structure. Able to protect up to 4 infantry unit slots. Units inside the Bunker have +1 range to their attacks. Bunkers can be salvaged.
- **Calldown: Supply Depot**: Improved Supply Depot. Can be instantly deployed from orbit. Eliminates the time required for an SCV to assemble a standard Supply Depot.
- **Barracks**: Infantry-production facility. Enables: - Marines - Reapers - Bunkers from SCVs - Orbital Commands from Command Centers
- **Build Bunker**: Defensive structure. Able to protect up to 4 infantry unit slots. Units inside the Bunker have +1 range to their attacks. Bunkers can be salvaged.
- **Build Perdition Turret**: Automated defensive turret. Burrows when there are no enemies nearby. Can attack ground units.
- **Build Railgun Turret**: Automated defensive turret. Damages all enemy ground units in a straight line. Can attack ground units.
- **Build Spinning Dizzy**: Anti-air defensive structure. Can attack air units. Detector
- **Build Hive Mind Emulator**: Defensive structure. Can permanently Mind Control Zerg units.
- **Build Psi Disrupter**: Defensive structure. Slows the attack and movement speeds of all nearby Zerg units. Heroic units are immune.
- **Build Command Center with Orbital Relay**: Primary structure. Used to train SCVs and receive gathered resources. Can use the Lift Off, Calldown: MULE, and Scanner Sweep abilities. Enables: - SCVs
- **Build Merc Compound**: Trains Mercenary units.
- **Build Shadow Ops**: Contains upgrades for Nova. Enables: - Ghosts at the Barracks - Tac Nuke Strike on Nova
- **Factory**: Vehicle-production facility. Enables: - Hellbats - Goliaths - Flaming Bettys from SCVs - Blaster Billys from SCVs
- **Armory**: Contains weapon and armor upgrades for Factory and Starport units. Enables: - Hellbat at the Factory - Thor at the Factory
- **Starport**: Air-unit production facility. Enables: - Vikings - Medivacs - Liberators
- **FusionCore**: Contains Battlecruiser upgrades. Enables: - Battlecruisers at the Starport
- **Build Ghost Academy**: Contains upgrades for Nova. Enables: - Ghosts at the Barracks - Tac Nuke Strike on Nova
- **Morphs into:** Infested SCV (`SISCV`), Kel-Morian Worker (`KelMorianWorker`), HH SCV (`HHSCV`), Dominion Laborer (`SCVMengsk`), Tychus SCV (`TychusSCV`)

### Sentry (`Sentry`)
*AllRandom:Support General Support* · 40 HP · 40 shields · 1 armor

Energy-manipulator unit. Can use Shield Recharge, Guardian Shield, and Force Field. Can attack ground and air units.

- **Attack: DisruptionBeam** (6 dmg, every 1s, range 6)
- **ForceField**: Barrier that lasts 15 seconds and impedes movement of ground units.
- **GuardianShield**: Generates an aura with a radius of 4 that increases the shield armor of allied units within it by 5. This lasts for ? seconds.
- **ZealotHallucination**: Powerful melee warrior. Can attack ground units.
- **Summon Oracle Hallucination**: This hallucinated copy functions like the original unit, but it cannot use active abilities, cannot deal damage, and dies more easily. Hallucinations last 60 seconds before they disappear.
- **Summon 2 Adept Hallucinations**: This hallucinated copy functions like the original unit, but it cannot use active abilities, cannot deal damage, and dies more easily. Hallucinations last 60 seconds before they disappear.
- **Summon Disruptor Hallucination**: This hallucinated copy functions like the original unit, but it cannot use active abilities, cannot deal damage, and dies more easily. Hallucinations last 60 seconds before they disappear.
- **Morphs into:** Aiur Sentry (`SentryAiur`), Nullifier (`Nullifier`)

### Shadow Shield Generator (`ShadowShieldGeneratorSmall`)
*General Support* · 500 HP · 1 armor · Mechanical

- **Activate Shield Generator**: Enables the shield generator, providing shielding to all nearby allies.
- **Deactivate Shield Generator**: Deactivates the shield generator. Warning: The shield generator cannot create shields during the cooldown period of activating the shield generator.

### Shield Battery (`ShieldBattery`)
*AllRandom:Building General Support* · 75 HP · 50 shields · 1 armor

Restores shields to nearby friendly units and structures. Can be upgraded to use Fortification Barrier.

- **Restore**: Restores target unit or structure's shields. Restores 3 shields per 1 energy. Autocasting targets units and defensive structures only.
- **Fortification Barrier**: Grants the target structure a Barrier that absorbs up to 100 damage for 10 seconds.

### Shuttle (`ProtossFrigate`)
*AllRandom:Support General Support* · 200 HP · 100 shields

Super massive Protoss transportation vessel.

- **WarpPrismLoad**: It transports units into the Spectral Field of the Dimensional Specter. * Transport conditions - No special trait: Hero, Structure - Race: Protoss - Max cargo space: 12
- **Morphs into:** Xel'Naga Void Array (`ZeratulWarpPrism`)

### Spectre (`Spectre`)
*AllRandom:Basic General Support* · 80 HP

Infiltration unit. Can use Ultrasonic Pulse and Cloak. Can also call down Tactical Nukes built at the Ghost Academy. Can attack ground and air units.

- **Attack: AGR-14 Gauss Rifle** (20 dmg (+5 vs Armored), every 2s, range 6)
- **Hold Fire**: Orders selected units to holster their weapons and avoid engaging enemies, unless given a direct command. Units holding fire will flee if attacked.
- **Weapons Free**: Orders selected units to fire at will. They will engage enemy units within range and chase them as normal.
- **Cloaking Drone**: Cloaks the target unit for 20 seconds. The cloak is removed if the target attacks an enemy.
- **Ultrasonic Pulse**: Deals 15 damage and stuns enemies in the target area for a short duration. Hero units are immune.
- **Psionic Lash**: Deals 200 damage to a single target.
- **Morphs into:** Elite Spectre (`SpectreElite`)

### Super Egg (`SuperEgg`)
*Support* · 1000 HP · 8 armor · Biological Structure Heroic

- **Building Move 3 Tile Limit** *(passive)*: This building can move 3 spaces with building movement functionality.
- **Self-destruct**: Self-destructs the target unit/building. If the entrance is blocked and enemy units cannot move freely, use it to push them to the back. Cannot be canceled.

### Viper (`Viper`)
*AllRandom:Support General MorphFrom:MutaliskViper Support* · 150 HP · 1 armor

Flying caster. Able to manipulate battlefield conditions. Can use Parasitic Bomb, Consumption, Disabling Cloud, and Abduct abilities.Can attack air units.

- **Attack: Acid Spores** (10 dmg (+5 vs Armored), every 1.5s, range 6)
- **Parasitic Bomb**: Creates a parasitic cloud that deals a total of 70 damage over 10 seconds to the target and nearby enemy units. If the target dies, the cloud remains at its death location briefly before dissipating.
- **Abduct**: Pulls target unit to the Viper. Enemy is stunned for 6 second,seconds.
- **Disabling Cloud**: Creates a cloud that slows movement speed and prevents enemy units and structures from attacking and using energy-based abilities. Lasts for 10 seconds.
- **Consume**: Latches onto the target structure, dealing ? damage and restoring ? energy to the Viper every second. Lasts for 20 seconds. Cannot target allied or enemy structures.
- **Blinding Cloud**: Creates a cloud for 10 seconds that reduces attack range of biological units under it to melee range.
- **Evolve to Leviathan**: Evolve into a Leviathan.

### Virophage (`ACVirophage`)
*AllRandom:Building General Support* · 350 HP

Specialized infestation organism. Spawns volatile infested units to defend itself. Can attack ground and air units.

- **Attack: Vile Stream** (3 dmg (+1.5 vs Massive), every 1.25s, range 7)
- **Infestation Source** *(passive)*: Creates an Infestation that Infests nearby Colonist Huts.
- **Point Strike** *(passive)*: Can attack the unit's location. When commanding an attack at a specific point, it will continuously attack that point.
- **Attack Priority Low** *(passive)*: Units with this button visible have low aggro. If friendly units are nearby, they have a lower priority as targets.

### Warden Support Omega (`RoguePurifierSupportDroneB`)
*AllRandom:Support General Support* · 100 HP · 200 shields

A support drone programmed to accompany a Warden and recharge its shields.

- **Shield Recharge**: Restores the shields of allied Protoss units. Consumes ? energy per second to restore 8 shield.
- **Shield Restoration**: Restores the shield of the target unit for 5 seconds, ? amount.

### Warp Energy Supporter (`WarpEnergySupporter`)
*AllRandom:Support General Support* · 50 HP · 450 shields · Armored Mechanical

It is a support flying unit that accompanies observers and provides additional firepower.

- **Attack: Electrostatic Charge** (20 dmg, every 1.5s)
- **Dimensional Power Support** *(passive)*: When this unit dies, one of the following unit combinations is randomly created.
- **Invulnerability**: Target friendly becomes Invulnerable for 8 seconds.

### WarpPrism (`WarpPrism`)
*AllRandom:Support General Support* · 80 HP · 100 shields

Flying transport. Can load units from a distance. Can also deploy to create a power field.

- **Summon Zealot**
- **Stalker**: Ranged attack strider. Can use Blink. Can attack ground and air units.
- **Warp in Sentry**: Aiur Faction Robotic support unit. Can use Double Shield Recharge and Guardian Shield. Can attack ground and air units.
- **Warp in Dark Templar**: Deadly warrior-assassin. Cloak renders the unit invisible without detection. Can teleport to a nearby location. Can attack ground units.
- **Warp in High Templar**: Aiur Faction Potent psionic master. Can use Feedback and Psionic Storm. Can merge into an Archon. Can attack ground units.
- **Morphs into:** War Prism (`WarpPrismTaldarim`), Titanic Warp Prism (`WarpPrismGiant`)

### Xel'Naga Shieldguard (`ZeratulSentry`)
*General Support* · 60 HP · 60 shields · 1 armor

- **Attack: Disruption Beam** (12 dmg, every 1s, range 6)
- **Reflection Shield**: While active, the Xel'Naga disruptor cannot move.
- **Combat Chrono Aura**: Generates an aura with a radius of 4, increasing the attack speed of all nearby allied units by ?%.
- **Force Push**: Forces away the targeted unit, pushing them back a long distance.
- **Psionic Barrier**: Gives the target unit ? shields, absorbing ? damage or lasting for 20 seconds.
- **Shield Recharge**: Restores the shields of allied Protoss units. Consumes ? energy per second to restore 18 shield.

### Zergling (`Zergling`)
*AllRandom:Basic General Support* · 25 HP

- **Attack: Claws** (5 dmg, every 0.696s, range 0.1)
- **Morph Zergling to Raptor**
- **Shredding Claws** *(needs upgrade)*: Zergling attacks reduce their target's armor to 0 for 10 seconds.
- **Evasion** *(needs upgrade)*: Zerglings have a ?% chance to dodge an attack.
- **Morph to Baneling**: Splitter Strain Suicide unit. Deals damage over a small area upon death. Splits into smaller units as it dies. Can attack ground units.
- **Morphs into:** Baneling (`Baneling`), Mecha Zergling (`ZerglingStetmann`), Hunter Zergling (`HotSRaptor`), Swarm Zergling (`HotSSwarmling`), Primal Zergling (`DehakaZerglingLevel2`), Wild Zergling (`PrimalZergling`)

## General / All-Random units (292)

### A.R.E.S. (`Warbot`)
*AllRandom:Advanced General MorphFrom:Cyclone* · 500 HP

Armored weapons platform. Can be outfitted with various specialized weapons.

- **Attack: 120mm Cannon** (30 dmg, every 0.6s, range 9)
- **Attack: T82 Missile Pod** (12 dmg (+3.75 vs Armored) splash, every 1.25s, range 9)
- **Energy Recharge**: Quickly restores energy. While restoring energy, attacks cannot be made.
- **Equip 120mm Cannon**: Changes the weapon to a 120mm cannon.
- **Equip T82 Missiles**: Changes the weapon to T82. Consumes 4 energy per second.

### Aberration (`InfestedAbomination`)
*AllRandom:Basic General* · 450 HP · 2 armor

Aberrations are durable units that deal heavy damage. Can attack ground units.

- **Attack: Pustulant Smash** (20 dmg (+20 vs Armored), every 1.2s, range 1.5)
- **Towering** *(passive)*: Aberrations can walk over smaller units.
- **Rapid Regeneration** *(passive)*: This unit regenerates health very quickly while cloaked.
- **Morphs into:** Miomination (`InfestedAbominationMix`), Toxic Abomination (`InfestedAbominationPoison`), Giant Abomination (`InfestedAbominationGiant`), Swarm Abomination (`InfestedAbominationMini`)

### Aiur Carrier (`CarrierAiur`)
*AllRandom:AirAdvanced MorphFrom:Carrier MorphFrom:CarrierAiur* · 300 HP · 150 shields · 2 armor

Capital ship. Builds and launches Interceptors that attack enemy targets. Can be upgraded with Repair Drones that heal nearby mechanical units. Can attack ground and air units.

- **Attack: Interceptor Aiur Launch x2** (every 0.5s, range 8)
- **Repair Drones** *(passive)*: Two repair hovercraft automatically repair nearby friendly mechanical units and buildings around the Battlecruiser.
- **Morphs into:** Aiur Carrier (`CarrierAiur`), Skylord (`CarrierTaldarim`)

### Aiur Dragoon (`DragoonAiur`)
*AllRandom:Upgrade MorphFrom:Dragoon* · 130 HP · 80 shields · 1 armor · Armored Mechanical

A ranged quadruped assault unit. It has enhanced health and attack. Can attack both ground and air units

- **Attack: Phase Disruptor** (15 dmg (+15 vs Armored), every 1.764s)
- **Phase Disruptor** *(passive)*: Dragoons fire a slow but powerful anti-matter bolt.
- **Phase Shield** *(passive)*: The damage taken by this unit is capped at 10. Does not apply if the enemy unit is not a Dragoon in the game settings.

### Aiur Immortal (`ImmortalAiur`)
*AllRandom:Upgrade General MorphFrom:Immortal MorphFrom:ImmortalAiur* · 100 HP · 150 shields · 1 armor

Assault strider. Can use Barrier to absorb damage. Can attack ground units.

- **Attack: Phase Disruptor** (30 dmg (+30 vs Armored), every 1.45s, range 6)
- **Attack: Phase Disruptors** (20 dmg (+30 vs Armored), every 1.45s, range 6)
- **Barrier**: Absorbs up to 100 damage. Lasts for 10 seconds.
- **Shadow Cannon**: Deal 320 damage to target unit or structure. Can target ground and air units.
- **Improved Barrier** *(passive)*: Increases the amount of damage absorbed by the Immortal's Barrier by 100%.
- **Immortal Super Cannons**: Concentrates its weapons to increase attack speed by ?% and range by 10 for 5 seconds.
- **Morphs into:** Aiur Immortal (`ImmortalAiur`), Annihilator (`ImmortalShakuras`), Vanguard (`ImmortalTaldarim`), Xel'Naga Enforcer (`ZeratulImmortal`)

### Aiur Mothership (`MothershipAiur06`)
*AllRandom:Support* · 300 HP · 300 shields · 2 armor

Ultimate Protoss vessel. Can use Mass Recall and Time Warp abilities. Can attack ground and air units.

- **Attack: Purifier Beam** (6 dmg, every 2.21s, range 7)
- **Purify**: Energizes the target Pylon's khaydarin crystal, turning it into a powerful long-range weapon for 45 seconds that deals 20 damage.
- **Time Warp**: Distorts the space in the target area for 30 seconds. Enemy ground units that enter the distortion field have their movement speed reduced by 40%.
- **Deploy Pylon**: Quickly warps in a Pylon to any visible location.

### Aiur Phoenix (`PhoenixAiur`)
*AllRandom:AirUpgrade MorphFrom:Phoenix* · 120 HP · 60 shields

Air-superiority fighter. Can Graviton two enemy units simultaneously. Can attack air units.

- **Attack: ArtanisIonCannons** (10 dmg (+5 vs Light), every 1.1s)
- **Attack: IonCannons** (8 dmg (+5 vs Light), every 1.11s, range 4)
- **Graviton Beam**: Makes the target unit float in the air, disabling its abilities. Effect lasts up to 10 seconds. Massive units are immune.
- **Graviton Beam**: Makes the target unit along with another nearby enemy unit float in the air, disabling their abilities. Effect lasts up to 10 seconds. Massive units are immune.
- **Anion Pulse-Crystals** *(needs upgrade)*: Phoenixes gain +2 range.

### Aiur VoidRay (`VoidRayAiur`)
*AllRandom:AirUpgrade MorphFrom:VoidRay* · 150 HP · 100 shields

- **Attack: Prismatic Beam** (5 dmg (+4 vs Armored) splash, every 0.5s, range 6)
- **Attack: Void Ray Swarm** (6 dmg (+4 vs Armored), every 0.5s, range 6)
- **Attack: VoidRayChargeBeamBounce** (4 dmg (+4 vs Armored), every 0.5s, range 6)
- **Destruction Beam** *(passive)*: As the Destructor continues attacking, the beam splits into spectral rays, attacking up to 3 additional targets.

### Aiur Zealot (`ZealotAiur`)
*AllRandom:Upgrade General MorphFrom:PrisonZealot MorphFrom:Zealot MorphFrom:ZealotAiur* · 100 HP · 50 shields · 1 armor

Powerful melee warrior. Has Charge and Whirlwind abilities. Can attack ground units.

- **Attack: Solarite Reaper** (18 dmg, every 1.2s, range 0.1)
- **Attack: PsiBlades** (8 dmg, every 1.2s, range 0.1)
- **Charge**: Allows Zealots to intercept nearby enemies, dealing 8 damage to the charged target. Also increases the movement speed of Zealots. Ability can only be used once every 10 seconds.
- **Whirlwind**: Deals 8 damage per second to all nearby enemy units. Lasts 3 seconds.
- **Morphs into:** Prisoner Zealot (`PrisonZealot`), PreserverA (`PreserverA`), Giant Zealot (`ZealotGiant`), Sentinel (`ZealotPurifier`), Aiur Zealot (`ZealotAiur`), Supplicant (`Supplicant`), Centurion (`ZealotShakuras`)

### Annihilator (`ImmortalShakuras`)
*AllRandom:Upgrade General MorphFrom:Immortal MorphFrom:ImmortalAiur MorphFrom:ImmortalShakuras* · 200 HP · 100 shields · 1 armor

Nerazim Faction Assault Strider. Can use Shadow Cannon to damage air and ground units. Can attack ground units.

- **Attack: AnnihilatorParticleDisruptors x2** (20 dmg (+30 vs Armored), every 1.45s, range 6)
- **Shadow Cannon**: Deal 320 damage to target unit or structure. Can target ground and air units.
- **Plasma Beam**: It fires a bioplasma orb at the target, dealing 75 damage. Additional damage to armored ?.
- **Morphs into:** Aiur Immortal (`ImmortalAiur`), Annihilator (`ImmortalShakuras`), Vanguard (`ImmortalTaldarim`), Xel'Naga Enforcer (`ZeratulImmortal`)

### Archon (`Archon`)
*AllRandom:Basic General* · 10 HP · 350 shields

- **Attack: PsionicShockwave** (25 dmg (+10 vs Biological) splash, every 1.754s, range 2)
- **Feedback**: Drains all energy from the target. Deals 0.5 damage per point of energy.
- **PsiStorm**: Creates a storm of psionic energy that lasts 4 seconds, causing up to 109.6 damage to all enemy units in the target area. Does not damage friendly units.
- **Morphs into:** Xel'Naga Archon (`ZeratulDarkArchon`)

### Assault Galleon (`HHMercStarportNoArmy`)
*AllRandom:Building* · 500 HP · 1 armor


### Asteria Wraith (`HHWraith`)
*AllRandom:AirAdvanced* · 300 HP

Highly mobile flying unit. Excellent at surgical strikes.

- **Attack: Burst Lasers** (16 dmg (+4 vs Armored), every 0.85s)
- **Tactical Jump**: Warps to the target location. Aircraft is invulnerable while warping.
- **Cloak**: Cloaks the unit, preventing enemy units from seeing or attacking it. A cloaked unit will only be revealed by detectors or effects. Drains ? energy per second.
- **Decloak**: Decloaks the selected unit, making it visible to enemies.

### Avenger (`DarkTemplarAiur`)
*AllRandom:Basic General MorphFrom:DarkTemplar MorphFrom:DarkTemplarAiur* · 40 HP · 80 shields · 1 armor

Aiur Faction Deadly warrior-assassin. Permanently cloaked. Can use Recall on Death. Can attack ground units.

- **Attack: AvengerWeapon x2** (45 dmg, every 1.694s, range 0.1)
- **Blink**: Teleport to a nearby target location.
- **Shadow Stride**: Teleports the Dark Templar to a nearby target location. Ability can only be used once every 20 seconds.
- **PermanentlyCloaked** *(passive)*: This unit is permanently cloaked.
- **Deep Shadow Blink**: Teleport to a nearby target location and become undetectable for 5 seconds. Movement speed increased by 50% and can attack air and ground units for the duration.
- **Power Strike**: Deals a strong blow to the target, dealing 75 damage.
- **Deep Shadows**: The Dark Templar becomes cloaked for 5 seconds.
- **Morphs into:** Avenger (`DarkTemplarAiur`), Blood Hunter (`DarkTemplarTaldarim`), Void Templar (`ZeratulDarkTemplar`), Shakuras Dark Templar (`DarkTemplarShakuras`)

### Baneling (`Baneling`)
*AllRandom:Basic General* · 30 HP

- **Attack: Baneling Explosion** (35 dmg (+40 vs Structure), every 0.2s, range 0.25)
- **Attack: Volatile Burst x2** (40 dmg, every 0.833s, range 0.25)
- **Morph Baneling to Splitterling**
- **Enable Structure Attack**: Allows banelings to automatically attack structures.
- **Rupture** *(needs upgrade)*: Blast radius increased by 50%.
- **Explosion**: The Baneling explodes in place, dealing 35(structure +?) damage to nearby enemy units and buildings.
- **Disable Structure Attack**: Prevents banelings from automatically attacking structures. Banelings can still attack structures if commanded.

### Banshee (`Banshee`)
*AllRandom:AirBasic General* · 140 HP

Tactical-strike aircraft. Can be upgraded to use cloak. Can attack ground units.

- **Attack: BacklashRockets** (12 dmg, every 1.25s, range 6)
- **Ignite Afterburners**: Increases this unit's movement speed by 100% for 8 seconds.
- **Morphs into:** Covert Banshee (`Banshee_BlackOps`), Dusk Wings (`DuskWing`), Plague Banshee (`InfestedBanshee`), Infested Banshee (`StukovInfestedBanshee`), Night Wolf (`MengskBanshee`)

### Barracks (`Barracks`)
*AllRandom:Building* · 500 HP · 1 armor

Infantry-production facility. Enables: - Marines - Reapers - Bunkers from SCVs - Orbital Commands from Command Centers

- **Reaper**: Raider. Capable of jumping up and down cliffs. Can attack ground units.
- **Train Medic**: Support trooper. Heals nearby biological units.
- **Train Firebat**: Specialized anti-infantry attacker. Can attack ground units.
- **Build Tech Reactor**: Enables additional unit construction options and allows 2 units to be created simultaneously.
- **Train Spectre**: Infiltration unit. Can use Ultrasonic Pulse and Cloak. Can also call down Tactical Nukes built at the Ghost Academy. Can attack ground and air units.
- **Marine**: General-purpose infantry. Can attack ground and air units.
- **Marauder**: Heavy assault infantry. Can attack ground units.
- **Ghost**: Sniper. Can use Steady Targeting, EMP Round, and be upgraded to use Cloak. Can call down Tactical Nukes built at the Ghost Academy. Can attack ground and air units.
- **TechLabBarracks**: Infantry-research structure. A Tech Lab can fit onto any production structure. Enables: - Marauders - Ghosts with Ghost Academy
- **Deploy Elite Marines**: Deploys 4 Elite Marines.Elite all-purpose infantry. Can attack ground and air units.
- **Deploy Marauder Commandos**: Deploys 2 Marauder Commandos.Elite heavy assault infantry. Can attack ground units.
- **Deploy Spec Ops Ghosts**: Deploys ? Spec Ops Ghosts.Elite sniper. Can use Snipe and is permanently cloaked. Can be upgraded to use EMP Rounds. Can attack ground and air units.
- **War Pigs**: Request 4 War Pig Mercenaries. Elite Marines with upgraded equipment.
- **Hammer Securities**: Request 2 Hammer Securities Mercenaries. Marauders with superior equipment and training.
- **Devil Dogs**: Request 2 Devil Dog Mercenaries. Veteran unit of ex-Confederate Firebats.
- **Death Head**: Raider. Capable of jumping up and down cliffs. Throws explosive mines. Can attack ground units.
- **Skibi's Angel**: Support trooper. Heals nearby biological units.
- **Train Trooper**: General-purpose infantry. Can attack ground and air units.

### Battlecruiser (`Battlecruiser`)
*AllRandom:AirBasic General* · 550 HP · 3 armor

Powerful warship. Can use Yamato Cannon and Tactical Jump. Can attack ground and air units.

- **Tactical Jump**: Warps to the target location. Battlecruiser is invulnerable while warping.
- **ATX Laser Battery** *(needs upgrade)*: Battlecruisers can attack up to 4 targets at once.
- **YamatoGun**: Blasts a target with a devastating plasma cannon, causing 240 damage.
- **Cloak** *(needs upgrade)*: Cloaks the unit, preventing enemy units from seeing or attacking it. A cloaked unit will only be revealed by detectors or effects. Drains ? energy per second.
- **Ignite Afterburners**: Increases this unit's movement speed by 100% for 8 seconds.
- **Morphs into:** Jackson's Revenge (`DukesRevenge`), Sovereign Battlecruiser (`HHBattlecruiser`), Valor of Vardona (`MengskBC`), Pride of Augustgrad (`BattlecruiserMengsk`), Shadow Battlecruiser (`ShadowBattlecruiser`)

### Beach Boy (`BeachMale`)
*AllRandom:Basic* · 50 HP

- **Attack: Fist** (5 dmg, every 1.2s, range 0.1)

### Blackhammer (`MengskThor`)
*AllRandom:Upgrade General* · 500 HP · 1 armor

Heavy assault mech. Part of Mengsk's elite guard. Can attack ground and air units.

- **Attack: Javelin Missile Launchers** (9 dmg (+9 vs Light) splash, every 2.4s, range 10)
- **Attack: Blackhammer** (35 dmg (+25 vs Armored) splash, every 1.93s, range 7)
- **330mm Barrage Cannons**: Stuns all enemies in a small area. Deals 250 damage over 3 seconds in a larger area.
- **Javelin Missile**: Uses Javelin missiles to deal strong damage to light armor units and reduce the movement speed of surrounding units by 10.00%.
- **Thunder Hammer**: Uses Thunder Hammer weapon to deal strong damage to heavy armor units and reduce the movement speed of surrounding units by 50.00%.

### Blood Hunter (`DarkTemplarTaldarim`)
*AllRandom:Upgrade General MorphFrom:DarkTemplar MorphFrom:DarkTemplarAiur MorphFrom:DarkTemplarShakuras MorphFrom:DarkTemplarTaldarim* · 40 HP · 80 shields · 1 armor

Tal'darim Faction Deadly warrior-assassin. Permanently cloaked. Can use Void Stasis. Can attack ground units.

- **Attack: DarkTemplarTaldarim x2** (45 dmg, every 1.694s, range 0.1)
- **Void Stasis**: Encases the target unit or structure in a stasis field for 10 seconds. Units in stasis cannot be attacked or affected by abilities. Units in stasis cannot be targeted for 10 seconds after. Available for ground units and structures.
- **Shadow Fury**: Jump from target to target, dealing 35 (+10 vs. Light) damage with each jump. Hits 5 times.
- **Shadow Stride**: Teleports the Dark Templar to a nearby target location. Ability can only be used once every 20 seconds.
- **PermanentlyCloaked** *(passive)*: This unit is permanently cloaked.
- **Blink**: Teleport to a nearby target location.
- **Deep Shadows**: The Dark Templar becomes cloaked for 5 seconds.
- **Morphs into:** Avenger (`DarkTemplarAiur`), Blood Hunter (`DarkTemplarTaldarim`), Void Templar (`ZeratulDarkTemplar`), Shakuras Dark Templar (`DarkTemplarShakuras`)

### Broodling (`Broodling2`)
*General* · 40 HP · 10 armor

A fast melee unit that can fight for a short time. Can attack ground units.

- **Attack: Pointed Claws** (35 dmg, every 0.6455s, range 0.1)

### BroodLord (`BroodLord`)
*AllRandom:AirUpgrade General* · 225 HP · 1 armor

- **Attack: BroodlingStrike** (20 dmg, every 2.5s, range 9.5)
- **Frenzied** *(passive)*: Immune to snare and stun effects.
- **Morphs into:** Mecha Battlecarrier Lord (`BroodLordStetmann`)

### Bulldozer (`PredatorRobot`)
*AllRandom:Upgrade MorphFrom:Predator* · 240 HP · 2 armor · Armored Mechanical

It is a heavy infantry unit that deals area damage with each attack. Can attack ground units

- **Attack: Loot Bot** (22 dmg, every 1s, range 0.1)
- **Retribution Field** *(passive)*: A deadly electric field is released with each attack, dealing 20 damage.
- **Combat Drugs** *(passive)*: Heals rapidly outside of combat.
- **Grinding**: It activates the grinder to deal 30 immediate damage to enemy units ahead.

### Bulwark Company (`MengskGoliath`)
*AllRandom:Upgrade General MorphFrom:Goliath* · 275 HP · 1 armor

Heavy-fire support unit. Part of Davis's elite guard. Can attack ground and air units.

- **Attack: Gatling Cannons x2** (20 dmg, every 1.5s, range 6)
- **Attack: Lanzer Torpedoes x2** (9 dmg (+9 vs Armored), every 1.5s, range 6)

### Bunker (`Bunker`)
*AllRandom:Building General* · 400 HP · 1 armor

Defensive structure. Able to protect up to 4 infantry unit slots. Units inside the Bunker have +1 range to their attacks. Bunkers can be salvaged.

- **Attack: Shrike Turret** (6 dmg, every 0.8608s, range 6)
- **Neosteel Bunker** *(needs upgrade)*: Increases the number of Bunker slots by 2.
- **Super Stimpack**: Orders all units inside of the Bunker to use Super Stimpacks. They will heal and have increased attack speed as normal.
- **Super Stimpack**: Orders all units inside of the Bunker to use Super Stimpacks. They will heal and have increased attack speed as normal.
- **Super Stimpack**: Orders all units inside of the Bunker to use Super Stimpacks. They will heal and have increased attack speed as normal.
- **Deploy Spider Mine**: Spider Mines pursue enemy units that come in range, and detonate for heavy area damage. Buried Spider Mines can only be seen by enemy Detectors.
- **Salvage**: Salvages the structure, removing it and returning 100% of its mineral and gas value. Salvage takes 5 seconds to finish. Warning: once Salvage is triggered, it cannot be canceled.

### Burrow Swarm Host (`SwarmHostSplitB`)
*AllRandom:Upgrade MorphFrom:SwarmHost* · 120 HP · 1 armor

Siege unit that attacks while rooted or burrowed by spawning Locusts. Can use the Deep Tunnel ability and generate creep while burrowed. Locusts can attack ground units.

- **Attack: Locust Spawn x2** (10 dmg, every 15s, range 15)
- **Generate Creep** *(passive)*: Generates creep while Swarm Host is burrowed or rooted.
- **Deep Tunnel**: Quickly burrow to a target visible location.
- **Root**: Roots the Swarm Host. Prevents it from moving, but allows it to spawn Locusts.
- **Burrow**: Burrows the Swarm Host. Prevents it from moving, but allows it to spawn Locusts.
- **Spawn Locusts**: Sends Locusts to target location.
- **Non-Stealth Rapid Cultivation** *(passive)*: This unit's build time is increased when not in burrowed state.

### Cannon Tank (`CannonTank`)
*AllRandom:Upgrade General* · 210 HP · 1 armor · Armored Mechanical

- **Attack: Steel Shell Cannon** (20 dmg (+10 vs Armored), every 2.75s, range 10)

### Carrier (`Carrier`)
*AllRandom:AirUpgrade General* · 300 HP · 150 shields · 2 armor

Capital ship. Builds and launches Interceptors that attack enemy targets. Can attack ground and air units.

- **Attack: InterceptorLaunch** (every 0.5s, range 8)
- **Morphs into:** Aiur Carrier (`CarrierAiur`), Skylord (`CarrierTaldarim`)

### Centurion (`ZealotShakuras`)
*AllRandom:Advanced MorphFrom:PrisonZealot MorphFrom:Zealot MorphFrom:ZealotAiur MorphFrom:ZealotPurifier MorphFrom:ZealotShakuras* · 100 HP · 50 shields · 1 armor

Powerful melee warrior. Has Shadow Charge and Darkcoil abilities. Can attack ground units.

- **Attack: CenturionWarpBlades x2** (8 dmg, every 1.2s, range 0.1)
- **Shadow Charge**: Intercepts nearby enemies and increases the Centurion's movement speed. Ability can only be used once every 10 seconds. Briefly cloaks the Centurion and allows it to move through other units.
- **Darkcoil**: Stuns nearby enemy ground units for 1.5 seconds. Also temporarily grants the Centurion 25 additional shields for 10.0 seconds Massive units are slowed.
- **Morphs into:** Prisoner Zealot (`PrisonZealot`), PreserverA (`PreserverA`), Giant Zealot (`ZealotGiant`), Sentinel (`ZealotPurifier`), Aiur Zealot (`ZealotAiur`), Supplicant (`Supplicant`), Centurion (`ZealotShakuras`)

### Charged Crystal (`ZeratulXelNagaChargedCrystalCyan`)
*AllRandom:Basic General* · 75 HP · 25 shields · 1 armor · Light Psionic

Psionic Xel'Naga minion. Has a chance to trigger a miniature storm of psionic energy with each attack. Can attack ground and air units.

- **Attack: Entropic Beam** (11 dmg, every 1s, range 5)
- **Psionic Winds**: A small psionic storm is triggered in the area, dealing ? seconds of damage to all enemy units in a small range, dealing ? damage.
- **Morphs into:** Xel'Naga Emerald (`XelNagaChargedCrystal`)

### Civilian (`Civilian`)
*AllRandom:Basic General* · 30 HP

Male civilian.

- **Attack: Throw Molotov** (6 dmg splash, every 3s, range 12)
- **Stimpack**: Injects the unit with powerful stimulants that greatly increase attack and movement speeds for 15.0 seconds. Injures the unit for 10 of the unit's life.
- **Morphs into:** Colonist (`Colonist`), Infested Civilian (`SIInfestedCivilian`), Beach Boy (`BeachMale`)

### Civilian Prisoner (`PrisonerCivilian`)
*AllRandom:Upgrade* · 50 HP

New Folsom prisoner.

- **Attack: Fluffy Fist** (2 dmg, every 1.2s, range 0.1)

### Colonist (`Colonist`)
*AllRandom:Basic MorphFrom:Civilian MorphFrom:Colonist* · 35 HP

- **Attack: Firebomb Toss** (7 dmg splash, every 3s, range 13.5)
- **Attack: Throw Molotov** (6 dmg splash, every 3s, range 12)
- **Stimpack**: Injects the unit with powerful stimulants that greatly increase attack and movement speeds for 15.0 seconds. Injures the unit for 10 of the unit's life.
- **Morphs into:** Colonist (`Colonist`), Infested Civilian (`SIInfestedCivilian`), Beach Boy (`BeachMale`)

### Colossus (`Colossus`)
*AllRandom:Basic General* · 200 HP · 150 shields · 1 armor

Powerful battle strider. Can walk up and down cliffs. Attacks incinerate multiple enemies at once. Can attack ground units.

- **Attack: ThermalLances** (15 dmg (+5 vs Light), every 2.2s, range 6)
- **CliffWalk** *(passive)*: This unit can walk up and down cliffs.
- **Morphs into:** Purifier Colossus (`ColossusPurifier`), Wrathwalker (`ColossusTaldarim`), Stone Zealot (`StoneZealot`), Xel'Naga Colossus (`ZeratulColossus`)

### Command Center (`CommandCenter`)
*AllRandom:Building General* · 1500 HP · 1 armor

Primary structure. Used to train SCVs and receive gathered resources. Can use the Lift Off ability. Enables: - SCVs

- **CalldownMULE**: Drops an experimental robotic MULE miner onto the target Mineral Field. MULEs collect minerals more quickly than SCVs. MULEs last 90 seconds before their systems fail.
- **OrbitalCommand**: Upgrades Command Center to an Orbital Command, unlocking Scanner Sweep and Calldown: MULE. Cannot load SCVs.
- **UpgradeToPlanetaryFortress**: Adds a powerful turret, and increases armor. Can attack ground units.
- **Neosteel Command Center** *(needs upgrade)*: Increases the number of Command Center slots by 5.
- **Vespene Harvester**: Calls down an automated harvester that gathers extra vespene for you and your ally from any friendly vespene gathering structure. Targets a friendly gas gathering structure.

### Corpser Roach (`RoachCorpser`)
*AllRandom:Advanced MorphFrom:Roach* · 145 HP · 1 armor

Assault unit. Regenerates life quickly while burrowed. Can infest the enemy with Roachlings. Can attack ground units.

- **Attack: Acid Saliva** (16 dmg, every 2s, range 4)
- **Infest Roachlings** *(passive)*: Enemies damaged by the Roach become infested and will spawn two Roachlings if killed quickly.
- **Morph to Ravager**: Ranged artillery. Can use Corrosive Bile. Can attack ground units.

### Covert Banshee (`Banshee_BlackOps`)
*AllRandom:AirAdvanced MorphFrom:Banshee* · 350 HP

Improved tactical-strike aircraft. Can be upgraded to be permanently cloaked. Can attack ground units.

- **Attack: Backlash Rockets** (18 dmg, every 1.25s, range 6)
- **Rocket Barrage**: Deals 75 damage to enemy ground units in the target area.

### Crane Robot (`CraneRobot`)
*AllRandom:Upgrade* · 325 HP · 4 armor · Armored Mechanical

Heavy vehicle mechanical unit. The Rampage missile deals extra damage to mechanical units. Can attack ground units

- **Attack: Pit Fight** (23 dmg, every 1.3s, range 0.5)
- **Attack: Conversation by Force** (23 dmg, every 1.3s, range 7)
- **FireSuppressionSystems** *(passive)*: Health automatically regenerates up to 75% of maximum health.
- **Steel Shield** *(passive)*: Damage taken by this unit is capped at a maximum of 10. Does not apply when enemy units are not Protoss warriors, according to game settings.

### Cyclone (`Cyclone`)
*AllRandom:Basic General* · 200 HP · 1 armor

Mobile assault vehicle. Can use Lock On to quickly fire while moving. Can attack ground and air units.

- **Attack: Typhoon Missile Pod** (18 dmg (+3 vs Light), every 0.83s, range 6)
- **Lock On**: Locks the Cyclone's weapons on the target unit, dealing 500 damage over 8 seconds. Can move while firing. Cancels if target moves out of range.
- **Mag-Field Accelerator** *(needs upgrade)*: Increases the damage of Lock On by ?%.
- **Heated Missile Pod** *(passive)*: The Cyclone increases its attack speed as it kills enemies. Stage 1: 3 kills ?% Stage 2: 7 kills ?% Stage 3: 12 kills ?% Stage 4: 18 kills ?%, damage 1 increased Stage 5: 26 kills ?%, damage 2 increased Stage 6: 36 kills ?%, damage 3 increased
- **Morphs into:** A.R.E.S. (`Warbot`), Tornado (`Tornado`)

### DarkShrine (`DarkShrine`)
*AllRandom:Building General* · 500 HP · 500 shields · 1 armor

Contains an upgrade for Dark Templar. Enables: - Dark Templar at the Gateway - Archon Merge from Dark Templar

- **Research Shadow Stride**: Allows Dark Templars to teleport to a nearby target location.
- **Research Shadow Fury**: Allows Dark Templar to jump from target to target, dealing 35 (+10 vs. Light) damage with each jump. Hits 5 times.
- **Research Blink**: Enables Dark Templar to teleport to nearby locations.
- **Research Void Stasis**: Grants Dark Templar an ability to phase a target unit or structure out of existence for 10 seconds. This disables it entirely and prevents it from being attacked by units or abilities. Can target structures or ground units.
- **Research Argus Crystal**: Dark Archons start with full energy.
- **Research Mind Control**: Allows a Dark Archon to take control of a targeted unit permanently. Heroic units are immune.

### DarkTemplar (`DarkTemplar`)
*AllRandom:Basic General* · 40 HP · 80 shields · 1 armor

Deadly warrior-assassin. Cloak renders the unit invisible to enemies without detection. Can transform into an Archon. Can attack ground units.

- **Attack: WarpBlades** (45 dmg, every 1.694s, range 0.1)
- **Deep Shadow Blink**: Teleport to a nearby target location and become undetectable for 5 seconds. Movement speed increased by 50% and can attack air and ground units for the duration.
- **Shadow Stride**: Teleports the Dark Templar to a nearby target location. Ability can only be used once every 20 seconds.
- **PermanentlyCloaked** *(passive)*: This unit is permanently cloaked.
- **Blink**: Teleport to a nearby target location.
- **Morphs into:** Avenger (`DarkTemplarAiur`), Blood Hunter (`DarkTemplarTaldarim`), Void Templar (`ZeratulDarkTemplar`), Shakuras Dark Templar (`DarkTemplarShakuras`)

### Death Head (`MercReaper`)
*AllRandom:Upgrade* · 75 HP

Raider. Capable of jumping up and down cliffs. Throws explosive mines. Can attack ground units.

- **Attack: P-55 Scythe Gauss Pistol** (5 dmg (+7 vs Light), every 1.1s, range 4.5)
- **Attack: D-9 Charge** (50 dmg, every 1.8s)
- **G-4 Cluster Bombs**: Timed explosive that does heavy area damage.
- **Combat Drugs** *(passive)*: Heals rapidly outside of combat.

### Deimos Viking (`HHVikingFighter`)
*AllRandom:AirAdvanced* · 300 HP

Durable support flyer. Loaded with strong anti-capital air missiles. Can switch into Assault mode to attack ground units.

- **Attack: Lanzer Torpedoes** (20 dmg (+15 vs Armored), every 2s, range 9)
- **Tactical Jump**: Warps to the target location. Aircraft is invulnerable while warping.
- **W.I.L.D. Missiles**: Launches 5 rockets at the target unit. Each rocket deals 25 (40 vs armored) damage.

### Destroser (`Disruptor2`)
*AllRandom:Upgrade MorphFrom:Disruptor* · 100 HP · 200 shields · 1 armor · Armored Mechanical

It is a robot splitting unit. It can deal large area damage using purification explosions.

- **Purification Nova**: Shoots out a ball of energy that emits a powerful nova dealing 150 splash damage and an additional 50 shield damage to nearby ground units and structures.

### Destroyer (`VoidRayTaldarim`)
*AllRandom:AirAdvanced General MorphFrom:VoidRay* · 150 HP · 100 shields

Area assault craft. Can use Destruction Beam to attack multiple units. Can attack ground and air units.

- **Attack: VoidRayChargeBeamBounce** (4 dmg (+4 vs Armored), every 0.5s, range 6)
- **Destruction Beam** *(passive)*: As the Destructor continues attacking, the beam splits into spectral rays, attacking up to 3 additional targets.

### Devastation Turret (`KelMorianGrenadeTurret`)
*AllRandom:Building* · 300 HP

Deals bonus damage to armored units. Attacks slow enemies. Can attack ground units.

- **Attack: Grenade Launcher** (25 dmg (+50 vs Armored), every 1.5s, range 6)
- **Salvage**: This building and unit will be removed. It takes 3 seconds to complete the recovery. Warning - recovery once started cannot be canceled.
- **Salvage**: Salvages the structure, removing it and returning 100% of its mineral and gas value. Salvage takes 5 seconds to finish. Warning: once Salvage is triggered, it cannot be canceled.

### Devil Dog (`DevilDog`)
*AllRandom:Upgrade General* · 175 HP · 2 armor

Specialized anti-infantry attacker. Can attack ground units.

- **Attack: Firestorm Flamethrower** (12 dmg (+6 vs Light), every 1.4s, range 2)
- **StimMarauder**: Injects the unit with powerful stimulants that greatly increase attack and movement speeds for 15.0 seconds. Injures the unit for 20 of the unit's life.

### Diamondback (`Diamondback`)
*AllRandom:Basic General* · 180 HP · 1 armor

Fast, high-damage hovertank. Rail Gun can fire while the Diamondback is moving. Can attack ground units.

- **Attack: Eviscerator Rail Gun** (20 dmg (+20 vs Armored), every 1.5s, range 6)
- **Fire on the Move** *(passive)*: This unit can fire its weapons while moving.
- **Chain Railgun**: Fires a railgun that explodes in a chain reaction. The railgun deals 6 damage and reduces the target's attack speed by 20.000% and movement speed by 20.000%.
- **Morphs into:** Red Adder (`MengskDiamondback`), Infested Diamondback (`StukovInfestedDiamondBack`)

### Disruptor (`Disruptor`)
*AllRandom:Basic General* · 100 HP · 100 shields · 1 armor

Robotic disruption unit. Can use Purification Nova to deal heavy area damage.

- **Purification Nova**: Shoots out a ball of energy that lasts 3 seconds and emits a powerful nova dealing 150 splash damage and an additional 50 shield damage to nearby ground units and structures. The Disruptor is immobile while this is active.
- **Morphs into:** Xel'Naga Abrogator (`ZeratulDisruptor`), Destroser (`Disruptor2`)

### Dominion Assault Trooper (`TrooperMengskImproved`)
*AllRandom:Upgrade MorphFrom:TrooperMengsk* · 45 HP

Upgraded general-purpose infantry. Can switch to a Laborer suit. Can attack ground and air units.

- **Attack: B-2 High-Cal LMG** (12 dmg, every 0.8608s)
- **Working Crew** *(passive)*: Multiple Laborers and Troopers can build a structure, reducing its construction time.
- **Cooperative Operations** *(passive)*: As the number of units increases, both attack speed and movement speed increase. Once applied, the buff does not disappear even if the quantity decreases.This effect does not disappear even if the quantity decreases. * Units: Separatist Infantry, Dominion Assault Marines, Infested Separatist Infantry, Dominion Rocket Infantry, Dominion Infantry * Co-op Operations Stage 1 (3 units): Attack speed 10%, Movement speed 0.10 increase Stage 2 (6 units): Attack speed 20%, Movement speed 0.20 increase Stage 3 (9 units): Attack speed 30%, Movement speed 0.30 increase Stage 4 (13 units): Attack speed 40%, Movement speed 0.40 increase Stage 5 (17 units): Attack speed 50%, Movement speed 0.50 increase Stage 6 (23 units): Attack speed 75%, Movement speed 0.50 increase
- **Build Supply Bunker**: Defensive structure that provides supply. Supply allows you to create more units. Troopers fight from inside. Bonus: +1 range to units inside.
- **Build Earthsplitter Ordnance**: Randomly bombards near a target location, dealing damage to ground units in the area. Enables Contaminated Strike from the top panel. Can attack ground units.
- **Build Missile Turret**: Anti-air defensive structure. Can attack air units. Detector

### Dominion Flame Trooper (`TrooperMengskFlamethrower`)
*AllRandom:Upgrade General MorphFrom:Firebat MorphFrom:TrooperMengsk* · 145 HP · 1 armor

Specialized anti-infantry attacker. Can switch to a Laborer suit. Can attack ground units.

- **Attack: CPO-7 Salamander Flamethrower** (16 dmg (+8 vs Light), every 1.4s, range 2)
- **Working Crew** *(passive)*: Multiple Laborers and Troopers can build a structure, reducing its construction time.
- **Cooperative Operations** *(passive)*: As the number of units increases, both attack speed and movement speed increase. Once applied, the buff does not disappear even if the quantity decreases.This effect does not disappear even if the quantity decreases. * Units: Separatist Infantry, Dominion Assault Marines, Infested Separatist Infantry, Dominion Rocket Infantry, Dominion Infantry * Co-op Operations Stage 1 (3 units): Attack speed 10%, Movement speed 0.10 increase Stage 2 (6 units): Attack speed 20%, Movement speed 0.20 increase Stage 3 (9 units): Attack speed 30%, Movement speed 0.30 increase Stage 4 (13 units): Attack speed 40%, Movement speed 0.40 increase Stage 5 (17 units): Attack speed 50%, Movement speed 0.50 increase Stage 6 (23 units): Attack speed 75%, Movement speed 0.50 increase
- **Build Supply Bunker**: Defensive structure that provides supply. Supply allows you to create more units. Troopers fight from inside. Bonus: +1 range to units inside.
- **Build Earthsplitter Ordnance**: Randomly bombards near a target location, dealing damage to ground units in the area. Enables Contaminated Strike from the top panel. Can attack ground units.
- **Build Missile Turret**: Anti-air defensive structure. Can attack air units. Detector

### Dominion Kill Team (`DominionKillTeam`)
*AllRandom:Upgrade General* · 125 HP · 1 armor

Marauder kill team.

- **Attack: Punisher Grenades** (4 dmg (+4 vs Armored), every 1.5s, range 6)
- **Concussive Shells** *(passive)*: Marauder attack temporarily slows all units in target area. Massive units are immune.
- **Stimpack**: Injects the unit with powerful stimulants that greatly increase attack and movement speeds for 15.0 seconds. Injures the unit for 10 of the unit's life.
- **Kinetic Foam** *(passive)*: Increases Marauder life by 25.
- **Shock Splitting Shell** *(passive)*: Normal attacks hit 3 enemies simultaneously.

### Dominion Laborer (`SCVMengsk`)
*AllRandom:Worker MorphFrom:SCV* · 45 HP

Basic worker unit. Can gather resources, build structures, and repair. Can switch to a Trooper suit. Can attack ground units.

- **Attack: Fusion Cutter** (5 dmg, every 1.5s, range 0.1)
- **MapObjectInteract**
- **Report for Combat**: Commands the worker to change into a squad member uniform at the nearest Barracks or Supply Depot. Cannot be used on summoned buildings.
- **Wake Up!**: This worker is taking a nap. How lazy!
- **Working Crew** *(passive)*: Multiple Laborers and Troopers can build a structure, reducing its construction time.
- **Bug Fix Button**: Fixes issues related to unresponsive building abilities.
- **Build Enlistment Center**: Primary structure. Used to receive gathered resources and covert Dominion Laborers and Dominion Troopers. Can use the Lift Off ability. Enables: - Dominion Laborers - Dominion Troopers - Supply Bunkers from Laborers and Troopers
- **Build Refinery**: Built over a Vespene Geyser to allow harvesting of vespene gas.
- **Build Barracks**: Royal Guard Infantry-production facility. Enables: - Aegis Guards
- **Build Missile Turret**: Anti-air defensive structure. Can attack air units. Detector
- **Build Engineering Bay**: Contains upgrades for Dominion Troopers and structures. Enables: - Missile Turrets from Laborers and Troopers - Earthsplitter Ordnance from Laborers and Troopers
- **Build Supply Bunker**: Defensive structure that provides supply. Supply allows you to create more units. Troopers fight from inside. Bonus: +1 range to units inside.
- **Build Earthsplitter Ordnance**: Randomly bombards near a target location, dealing damage to ground units in the area. Enables Contaminated Strike from the top panel. Can attack ground units.
- **Build Royal Academy**: Contains upgrades for Aegis Guards and Emperor's Shadows. Can build Tactical Missiles for Emperor's Shadows. Enables: - Emperor's Shadows at the Barracks
- **Build Factory**: Royal Guard vehicle-production facility. Enables: - Shock Divisions
- **Build Armory**: Contains upgrades for Factory and Starport units. Enables: - Blackhammers at the Factory
- **Build Starport**: Imperial and Royal Guard air-unit production facility. Enables: - Imperial Intercessors - Imperial Witnesses - Sky Furies
- **Build Fusion Core**: Contains upgrades for Starport units. Enables: - Pride of Augustgrads at the Starport

### Dominion Rocket Trooper (`TrooperMengskAA`)
*AllRandom:Upgrade MorphFrom:TrooperMengsk* · 45 HP

Specialized anti-air attacker. Can switch to a Laborer suit. Can attack ground and air units.

- **Attack: Hailstorm Launcher** (5 dmg (+3 vs Armored), every 1.5s, range 10)
- **Attack: Ferromag SMG** (6 dmg, every 0.8608s)
- **Working Crew** *(passive)*: Multiple Laborers and Troopers can build a structure, reducing its construction time.
- **Cooperative Operations** *(passive)*: As the number of units increases, both attack speed and movement speed increase. Once applied, the buff does not disappear even if the quantity decreases.This effect does not disappear even if the quantity decreases. * Units: Separatist Infantry, Dominion Assault Marines, Infested Separatist Infantry, Dominion Rocket Infantry, Dominion Infantry * Co-op Operations Stage 1 (3 units): Attack speed 10%, Movement speed 0.10 increase Stage 2 (6 units): Attack speed 20%, Movement speed 0.20 increase Stage 3 (9 units): Attack speed 30%, Movement speed 0.30 increase Stage 4 (13 units): Attack speed 40%, Movement speed 0.40 increase Stage 5 (17 units): Attack speed 50%, Movement speed 0.50 increase Stage 6 (23 units): Attack speed 75%, Movement speed 0.50 increase
- **Build Supply Bunker**: Defensive structure that provides supply. Supply allows you to create more units. Troopers fight from inside. Bonus: +1 range to units inside.
- **Build Earthsplitter Ordnance**: Randomly bombards near a target location, dealing damage to ground units in the area. Enables Contaminated Strike from the top panel. Can attack ground units.
- **Build Missile Turret**: Anti-air defensive structure. Can attack air units. Detector

### Dominion Trooper (`TrooperMengsk`)
*AllRandom:Basic General* · 45 HP

General-purpose infantry. Can be outfitted with weapons for different combat situations. Can switch to a Laborer suit. Can attack ground and air units.

- **Attack: Ferromag SMG** (6 dmg, every 0.8608s)
- **Working Crew** *(passive)*: Multiple Laborers and Troopers can build a structure, reducing its construction time.
- **Cooperative Operations** *(passive)*: As the number of units increases, both attack speed and movement speed increase. Once applied, the buff does not disappear even if the quantity decreases.This effect does not disappear even if the quantity decreases. * Units: Separatist Infantry, Dominion Assault Marines, Infested Separatist Infantry, Dominion Rocket Infantry, Dominion Infantry * Co-op Operations Stage 1 (3 units): Attack speed 10%, Movement speed 0.10 increase Stage 2 (6 units): Attack speed 20%, Movement speed 0.20 increase Stage 3 (9 units): Attack speed 30%, Movement speed 0.30 increase Stage 4 (13 units): Attack speed 40%, Movement speed 0.40 increase Stage 5 (17 units): Attack speed 50%, Movement speed 0.50 increase Stage 6 (23 units): Attack speed 75%, Movement speed 0.50 increase
- **Build Supply Bunker**: Defensive structure that provides supply. Supply allows you to create more units. Troopers fight from inside. Bonus: +1 range to units inside.
- **Build Earthsplitter Ordnance**: Randomly bombards near a target location, dealing damage to ground units in the area. Enables Contaminated Strike from the top panel. Can attack ground units.
- **Build Missile Turret**: Anti-air defensive structure. Can attack air units. Detector
- **Morphs into:** Dominion Rocket Trooper (`TrooperMengskAA`), Dominion Assault Trooper (`TrooperMengskImproved`), Dominion Flame Trooper (`TrooperMengskFlamethrower`), Separatist (`Separatist`), Infested Trooper (`SIInfestedTrooper`)

### Dragoon (`Dragoon`)
*AllRandom:Basic General* · 100 HP · 80 shields · 1 armor

Ranged assault strider. Has enhanced life and attack damage. Can attack ground and air units.

- **Attack: Phase Disruptor** (15 dmg (+15 vs Armored), every 1.764s, range 5)
- **Phase Disruptor** *(passive)*: Dragoons fire a slow but powerful anti-matter bolt.
- **Morphs into:** Aiur Dragoon (`DragoonAiur`)

### Drakken Laser Drill (`DrakkenLaserDrillCoop`)
*AllRandom:Building* · 500 HP · 2 armor

174 gigawatt laser bore. The power of the sun at your fingertips. Can attack ground and air units.

- **Attack: Ventorini Beam** (20 dmg, every 1s, range 500)
- **Concentrated Beam**: Deals 125 damage to enemy units and structures in a line across the entire map.
- **Pulse Cannon**: Deals 120 damage to enemy units and structures in the target area.
- **Broken Drakken Laser Drill**
- **Upgrade Laser Drill Level 1**: Enables the Concentrated Beam ability and increases the Drakken Laser Drill's attack damage by 10.
- **Upgrade Laser Drill Level 2**: Enables the Pulse Cannon ability and increases the Drakken Laser Drill's attack damage by 20.

### Dusk Wings (`DuskWing`)
*AllRandom:AirUpgrade MorphFrom:Banshee* · 175 HP

Tactical-strike aircraft. Can attack ground units.

- **Attack: Screecher Missiles** (18 dmg, every 1.25s, range 6)
- **Cloak**: Cloaks the unit, preventing enemy units from seeing or attacking it. A cloaked unit will only be revealed by detectors or effects. Drains ? energy per second.
- **Shockwave Missile Battery** *(passive)*: Banshee attacks fire multiple missile bursts in a straight line.

### Earthsplitter Ordnance (`ArtilleryMengsk`)
*AllRandom:Building* · 400 HP

Randomly bombards near a target location, dealing damage to ground units in the area. Enables Contaminated Strike from the top panel. Can attack ground units.

- **Attack: Bombardment** (100 dmg, every 30s, range 50)
- **Bombardment**: Bombards a target location, randomly delivering payloads near that location, which deal 100 damage to enemy ground units.
- **Load**: Loads Laborers and Troopers into the Earthsplitter Ordnance. Each additional Laborer loaded increases the Earthsplitter Ordnance's Bombardment rate.
- **Unload All**: Unloads all units.
- **Set Earthsplitter Ordnance Rally Point**: Sends unloaded Laborers and Troopers to designated point.
- **Contaminated Strike** *(passive)*: This structure can be loaded with an experimental payload to target any location on the map. Payloads land randomly near the target location, saturating the area in irradiated biomaterial and causing all enemies who enter to take 5 damage per second. Activate this ability from the top panel.

### Elite Hellion (`MercHellion`)
*AllRandom:Basic General MorphFrom:Hellion* · 120 HP

Fast scout. Has a flame attack that damages all enemy units in its line of fire. Can attack ground units.

- **Attack: Incendiary Grenade** (16 dmg (+10 vs Light) splash, every 1.5s, range 6)
- **Attack: Hellfire Flamethrower** (18 dmg (+6 vs Light), every 2.5s, range 7)

### Elite Marauder (`MengskMarauder`)
*AllRandom:Upgrade General MorphFrom:Marauder* · 150 HP · 1 armor

Heavy assault infantry. Part of Mengsk's elite guard. Can attack ground units.

- **Attack: Punisher Grenades** (4 dmg (+4 vs Armored), every 1.5s, range 6)
- **StimMarauder**: Injects the unit with powerful stimulants that greatly increase attack and movement speeds for 15.0 seconds. Injures the unit for 20 of the unit's life.

### Elite Marine (`Marine_BlackOps`)
*AllRandom:Advanced MorphFrom:Marine* · 120 HP

Elite all-purpose infantry. Can attack ground and air units.

- **Attack: C-14 Gauss Rifle** (13 dmg, every 0.8608s)
- **Super Stimpack**: During 15.0 seconds, the elite marine's health regenerates by 0.50 per second and both attack and movement speed increase.

### Elite Reaper (`MengskReaper`)
*AllRandom:Upgrade* · 60 HP · 1 armor

Raider. Can jump up and down cliffs. Part of Mengsk's elite guard. Can attack ground units.

- **Attack: D-9 Charge** (15 dmg (+10 vs Armored) splash, every 1.6s)
- **Attack: P-55 "Scythe" Gauss Pistol** (5 dmg (+7 vs Light), every 1.1s, range 4.5)
- **KD8 Charge**: Explodes after a short delay, dealing 10 damage and knocking back nearby units.
- **Stimpack**: Injects the unit with powerful stimulants that greatly increase attack and movement speeds for 15.0 seconds. Injures the unit for 10 of the unit's life.
- **Combat Drugs** *(passive)*: Heals rapidly outside of combat.

### Elite Spectre (`SpectreElite`)
*AllRandom:Upgrade MorphFrom:Spectre* · 120 HP · Biological Psionic

An infiltrator unit. It can use ultrasonic waves and cloak, and drop tactical nukes produced by the Ghost Academy. Can attack both ground and air units

- **Attack: AGR-14 Gauss Rifle** (20 dmg (+5 vs Armored), every 2s, range 6)
- **Hold Fire**: Orders selected units to holster their weapons and avoid engaging enemies, unless given a direct command. Units holding fire will flee if attacked.
- **Weapons Free**: Orders selected units to fire at will. They will engage enemy units within range and chase them as normal.
- **Advanced Cloaking Device**: Cloaks the target unit/building for 20 seconds. Cloaked units are not revealed even in combat.
- **Ultrasonic Pulse**: Deals 15 damage and stuns enemies in the target area for a short duration. Hero units are immune.
- **Psionic Lash**: Deals 200 damage to a single target.
- **Ionic Force Field**: Surrounded by a shield, it absorbs damage from each attack and can absorb a total of 75 damage. The shield lasts for 20 seconds.

### Elite Vulture (`MercVulture`)
*AllRandom:Upgrade* · 130 HP · 1 armor

- **Attack: Fragmentation Grenade** (20 dmg (+15 vs Light), every 1.694s, range 6)
- **Deploy Spider Mine**: Spider Mines pursue enemy units that come in range, and detonate for heavy area damage. Buried Spider Mines can only be seen by enemy Detectors.
- **Spider Mine Deployment**: Spider mines track and explode on enemy units within a certain distance, dealing strong area damage. Spider mines buried underground can only be detected by detecting units.
- **Replenish Spider Mine**: Constructs a new Spider Mine to replace those used. A Vulture can only carry 3 Spider Mines at a time.

### Emperor's Shadow (`GhostMengsk`)
*AllRandom:Support General MorphFrom:Ghost* · 200 HP

Royal Guard specialist. Can use Pyrokinetic Immolation and EMP Blast. Can call down Tactical Missiles built at the Royal Academy. Can attack ground and air units.

- **Attack: C-10 Canister Rifle** (15 dmg (+15 vs Light), every 1.5s, range 6)
- **Hold Fire**: Orders selected units to holster their weapons and avoid engaging enemies, unless given a direct command. Units holding fire will flee if attacked.
- **Pyrokinetic Immolation**: Immolates a target Biological enemy for 20 seconds, dealing 20 damage per second to themselves and nearby Biological enemies.
- **Pyrokinetic Immolation**: Immolates a target Biological enemy for 20 seconds, dealing 10 damage per second to themselves and nearby Biological enemies.
- **Tactical Missile Strike**: Calls down a Tactical Missile Strike at a target location. Tactical Missiles take 4.05 seconds to land, but they deal up to 150 (+100 vs. structures) damage to enemies in a small radius. Purchase charges at the Royal Academy.
- **Royal Guard of the Dominion** *(passive)*
- **EMP Blast**: Deals 100 damage to shields and depletes the energy of enemy units in the target area. Stuns Mechanical units for 2 seconds. Cloaked units are revealed for 10 seconds after being hit.
- **EMP Blast**: Deals 100 damage to shields and depletes the energy of enemy units in the target area. Stuns Mechanical units for 1 second. Cloaked units are revealed for 10 seconds after being hit.
- **Weapons Free**: Orders selected units to fire at will. They will engage enemy units within range and chase them as normal.
- **Labyrinth Cloak**: Prevents the Emperor's Shadow from taking any damage for 10 seconds after being attacked. Cannot occur more than once every 30 seconds.
- **Might of the Empire** *(passive)*: Royal Guards increase Imperial Support based on their supply cost and Rank. Each point of Imperial Support generates 1 Imperial Mandate every 240 seconds. This unit is increasing Imperial Support by ?.

### EngineeringBay (`EngineeringBay`)
*AllRandom:Building General* · 850 HP · 1 armor

Contains upgrades for Terran infantry units. Enables the construction of Terran defensive structures.

- **Upgrade Neosteel Armor**: Upgrades the armor of structures by 2. Increases the cargo space of Bunkers by 2. Also provides extra cargo space for Command Centers and Planetary Fortresses.
- **Upgrade Infantry Armor Level 2**: Further upgrades the armor of infantry units and increases their life by an additional 5%.
- **Upgrade Infantry Weapons Level 4**: Maximizes the damage dealt by infantry units.
- **Upgrade Infantry Weapons Level 1**: Upgrades the damage dealt by and firing speed of infantry units.
- **Upgrade Infantry Weapons Level 3**: Maximizes the damage dealt by and firing speed of infantry units.
- **Upgrade Infantry Armor Level 1**: Upgrades the armor of infantry units and increases their life by 5%.
- **Upgrade Infantry Armor Level 3**: Maximizes the armor of infantry units and increases their life by an additional 5%.
- **ResearchNeosteelFrame**: Increases the cargo space of Bunkers by 2. Also provides extra cargo space for Command Centers.
- **Upgrade Infantry Armor Level 4**: Maximizes the armor of infantry units.
- **Research Fire Suppression Systems**: All structure fires are automatically extinguished and all structures automatically repair themselves to 50% of their maximum life.
- **Research KMC Auto-Loaders**: Increases the attack speed of all Turrets by 25%.

### Field Response Theta (`MengskMedic`)
*AllRandom:Support MorphFrom:Medic* · 75 HP · 1 armor

Support trooper. Heals nearby biological units. Part of Mengsk's elite guard. Cannot attack.

- **Advanced Healing**: Heals allied biological units quickly. Consumes 4.00 energy per second and heals 16 health * Treatment grade (can be stacked with different grades) - Refer to Discord

### Firebat (`Firebat`)
*AllRandom:Basic General* · 145 HP · 1 armor

Specialized anti-infantry attacker. Can attack ground units.

- **Attack: Perdition Flamethrower** (8 dmg (+4 vs Light), every 1.4s, range 2)
- **StimMarauder**: Injects the unit with powerful stimulants that greatly increase attack and movement speeds for 15.0 seconds. Injures the unit for 20 of the unit's life.
- **Morphs into:** Devil Dog (`DevilDog`), Frostbat (`MengskFirebat`), Poisonbat (`Poisonbat`), Dominion Flame Trooper (`TrooperMengskFlamethrower`)

### Forge (`Forge`)
*AllRandom:Building* · 400 HP · 400 shields · 1 armor

Contains weapon and armor upgrades for Protoss ground units and shield upgrades for all Protoss units and structures. Enables: - Photon Cannons from Probes

- **Photon Cannon** *(needs upgrade)*: This unit is locked by your Commander Prestige.
- **Khaydarin Monolith** *(needs upgrade)*: This unit is locked by your Commander Prestige.
- **Research Enhanced Targeting**: Photon Cannons, Khaydarin Monoliths, and Shield Batteries gain +2 range.
- **Upgrade Protoss Weapons Level 2**: Further upgrades the damage dealt by all Protoss units.
- **Upgrade Protoss Weapons Level 3**: Maximizes the damage dealt by all Protoss units.
- **Upgrade Protoss Armor Level 2**: Further upgrades the armor of all Protoss units.
- **Upgrade Protoss Armor Level 3**: Maximizes the armor of all Protoss units.
- **Research Imposing Presence**: Allows Alarak's attacks to stun enemy units for 2 seconds.Heroic units are slowed.
- **Research Optimized Ordnance**: Increases the attack speed of Photon Cannons and Khaydarin Monoliths by 25%.
- **Research Fortification Barrier**: Allows Shield Batteries to grant target structures a barrier that absorbs up to 100 damage for 10 seconds.

### Frostbat (`MengskFirebat`)
*AllRandom:Upgrade General MorphFrom:Firebat* · 185 HP · 2 armor

Specialized anti-infantry attacker. Part of Mengsk's elite guard. Can attack ground units.

- **Attack: Cryo Sprayer** (8 dmg (+4 vs Light), every 1.4s, range 2)
- **Frostwave Gunner** *(passive)*: Every certain period, regular attacks slow down the attack and movement speed of enemies.
- **StimMarauder**: Injects the unit with powerful stimulants that greatly increase attack and movement speeds for 15.0 seconds. Injures the unit for 20 of the unit's life.

### Ghost Vulture (`GhostVulture`)
*AllRandom:Support MorphFrom:Ghost* · 175 HP · 1 armor

- **Snipe**: A careful shot, dealing 50 (? vs. Psionic) damage. Ignores armor. Can only target biological units.
- **NukeCalldown**: Drops a nuclear missile on the selected location. The nuke drops after 20 seconds, dealing up to 300 damage to enemies in a wide area (an additional 200 to structures). Can be reloaded at a Control Nexus.
- **Spider Mine Deployment**: Spider mines track and explode upon entering a certain distance of enemy units, dealing powerful area damage. Spider mines buried underground are only revealed to the enemy by detectors.
- **EMP**: Deals 100 damage to the shields of enemy units within the target area and drains their energy. Cloaked units are revealed for 10 seconds after being hit.

### Giant Zealot (`ZealotGiant`)
*AllRandom:Advanced General MorphFrom:PrisonZealot MorphFrom:Zealot MorphFrom:ZealotAiur* · 160 HP · 100 shields · 1 armor · Armored Biological

A strong melee attacker. Can use Charge. Can attack ground units

- **Attack: Psionic Blade** (8 dmg, every 1.2s, range 0.1)
- **Charge**: Allows Zealots to intercept nearby enemies, dealing 8 damage to the charged target. Also increases the movement speed of Zealots. Ability can only be used once every 10 seconds.
- **Morphs into:** Giant Aiur Zealot (`ZealotAiurGiant`), Giant Sentinel (`ZealotPurifierGiant`)

### Goliath (`Goliath`)
*AllRandom:Basic General* · 175 HP · 1 armor

Heavy-fire support unit. Can attack ground and air units.

- **Attack: Hellfire Missiles x2** (8 dmg (+8 vs Armored), every 1.5s, range 6)
- **Attack: Autocannon x2** (18 dmg, every 1.5s, range 6)
- **Multi-Lock Weapons System** *(passive)*: The Goliath can target ground and air units simultaneously.
- **Morphs into:** Strike Goliath (`Goliath_BlackOps`), Bulwark Company (`MengskGoliath`), Spartan Company (`SpartanCompany`)

### Guardian (`GuardianMP`)
*AllRandom:AirBasic General* · 150 HP · 2 armor

Long-range anti-ground flyer. Can attack ground units.

- **Attack: Acid Spores** (30 dmg, every 2s, range 9)
- **Evolve to Leviathan**: Evolve into a Leviathan.
- **Wild Mutation**: Increases attack speed by ?% for 15 seconds.

### Hammer Securities (`HammerSecurity`)
*AllRandom:Upgrade* · 150 HP · 1 armor

Heavy assault infantry. Can attack ground units.

- **Attack: The Mediator** (15 dmg (+13 vs Armored), every 1.5s, range 6)
- **StimMarauder**: Injects the unit with powerful stimulants that greatly increase attack and movement speeds for 15.0 seconds. Injures the unit for 20 of the unit's life.

### Hatchery (`Hatchery`)
*AllRandom:Building* · 750 HP · 1 armor

- **Birth Queen**: Defensive unit. Can use Spawn Larvae, Spawn Creep Tumor, and Transfusion. Moves much faster on creep. Can attack ground and air units.
- **RallyEgg**: Sends morphed worker units and Overlords to the designated point. Workers rallied to Mineral Fields or Extractors will begin gathering automatically.
- **Birth Swarm Queen**: Support unit. Can use Spawn Creep Tumor and Rapid Transfusion. Can attack ground and air units.
- **BuildCreepTumor**: A creep generator. Creep feeds nearby Zerg structures. A Creep Tumor can spawn one additional Creep Tumor. Bonus: Zerg move faster on creep.
- **Birth Classic Queen**
- **Morph to Viper**: Flying caster. Able to manipulate battlefield conditions. Can use Parasitic Bomb, Consumption, Disabling Cloud, and Abduct abilities.Can attack air units.
- **Spawn Infestor**: Train an Infestor.
- **Morph to Defiler**
- **overlordspeed**: Increases the movement speed of Overlords and Overseers.

### Heavy Siege Tank (`SiegeTank_BlackOps`)
*AllRandom:Advanced MorphFrom:SiegeTank* · 425 HP · 1 armor

Enhanced heavy tank. Can switch into Siege Mode to provide long-range artillery support. Can be upgraded to use Spider Mines. Can attack ground units.

- **Attack: 90mm Cannon** (25 dmg (+15 vs Armored), every 1.04s, range 7)
- **Siege Mode**: Deploys into Siege Mode. In this mode Heavy Siege Tanks have very long range and inflict area damage. Heavy Siege Tanks in this mode cannot move or attack targets at close range.
- **Deploy Spider Mines**: Spider Mines pursue enemy units that come in range, and detonate for heavy area damage. Buried Spider Mines can only be seen by enemy detectors.

### Hellion (`Hellion`)
*AllRandom:Basic General* · 90 HP

Fast scout. Has a flame attack that damages all enemy units in its line of fire. Can transform into a close range combat unit. Can attack ground units.

- **Attack: InfernalFlameThrower** (every 2.5s, range 4.5)
- **Hellbat Mode**: Close range combat unit. Deals damage in a small frontal cone. Can transform into a fast scout unit. Can attack ground units.
- **Morphs into:** Hellion Ranger (`HellionBlackOps`), HH Hellion (`HHHellion`), Outback Hunter (`MengskHellion`), Elite Hellion (`MercHellion`)

### Hellion Ranger (`HellionBlackOps`)
*AllRandom:Upgrade General MorphFrom:Hellion* · 150 HP

Elite fast scout. Has a flame attack that damages all enemy units in its line of fire. Can transform into a close range combat unit. Can attack ground units.

- **Attack: Infernal Flamethrower** (16 dmg (+10 vs Light), every 2.5s)
- **Hellbat Mode**: Close range combat unit. Deals damage in a small frontal cone. Can transform into a fast scout unit. Can attack ground units.

### HERC (`HERC`)
*AllRandom:Basic General* · 200 HP · 1 armor

Front-line infantry. Can use Grapple. Can attack ground units.

- **Attack: H1 Flash Welder** (20 dmg splash, every 1.6s, range 2)
- **Grapple**: The HERC quickly moves to the target location. There is a ?% chance to stun enemy units at the target location.
- **Chemical Treatment** *(passive)*: Provides HERCs with immunity to acid explosions.
- **Pulling**: Pulls the targeted enemy unit and stuns them temporarily.
- **Shredder Bullet** *(passive)*: The weapon deals splash damage.
- **Combat Drugs** *(passive)*: Heals rapidly outside of combat.
- **Morphs into:** Miner (`MinerMale`), Infested HERC (`InfestedHERC`)

### HH Hellion (`HHHellion`)
*AllRandom:Upgrade General* · 90 HP

Fast scout. Has a grenade attack that slows enemy units. Can transform into a close range combat unit. Can attack ground units.

- **Attack: Infernal Grenades** (15 dmg (+25 vs Armored) splash, every 1.5s, range 6)
- **Hellbat Mode**: Close range combat unit. Deals damage in a small frontal cone. Can transform into a fast scout unit. Can attack ground units.
- **Tar Bombs**: Launches a tar bomb that deals 20 damage to the target unit. Nearby enemies have their movement speed reduced by 75% and attack ranged reduced by 3 for 5 seconds.

### HH SCV (`HHSCV`)
*AllRandom:Worker* · 45 HP

Basic worker unit. Can gather resources, build Terran structures, and repair. Can attack ground units.

- **Attack: FusionCutter** (5 dmg, every 1.5s, range 0.1)
- **MapObjectInteract**
- **Wake Up!**: This worker is taking a nap. How lazy!
- **Bug Fix Button**: Fixes issues related to unresponsive building abilities.
- **CommandCenter**: Primary structure. Used to train SCVs and receive gathered resources. Can use the Lift Off ability. Enables: - SCVs
- **SupplyDepot**: Defensive structure. The supply depot can be lowered underground so that units can pass through. Build restriction: Must have less than 8 supply depots
- **MissileTurret**: Primary anti-air defensive structure. Can attack air units. Detector
- **Build Assault Galleon**: Han's production facility. A flying fortress that can be upgraded further with Assault Drones. Enables: - Reapers - Widowmines - Hellions - Hellbats Can attack ground and air units.
- **Build Engineering Bay**: Contains upgrades for Han's units. Enables: - Missile Turrets from SCVs
- **Build Strike Fighter Platform**: Precision strike platform. Can launch a Strike Fighter to perform an airstrike against a targeted enemy or location.

### HH Spider Mine (`HHWidowMine`)
*AllRandom:Upgrade General* · 90 HP

Robotic mine. Launches missiles at nearby enemy units while burrowed. Attacks deal splash damage in a small area around the target. Can attack ground and air units.

- **Sentinel Missiles** *(passive)*: Attacks by launching missiles at enemy ground and air units that get too close. Missiles deal 125 (+35 vs. shields) damage to their primary target, and 40 (+40 vs. shields) splash damage to units nearby. Cooldown: 40 seconds.
- **Activate Mine**: Burrows the Widow Mine and readies its weapon. Cannot move while activated.
- **Horner's Spider Mine Passive** *(passive)*: The Hellion Widow Mine's reloading time is reduced when it is not burrowed.

### HH Wraith (`HHReaper`)
*AllRandom:Upgrade General* · 60 HP

Raider. Capable of throwing knockback grenades and jumping up and down cliffs. Can attack ground units.

- **Attack: P-55 Scythe Gauss Pistol** (4 dmg, every 1.2s)
- **Attack: D9 Charge** (20 dmg, every 1.8s)
- **KD8 Charge**: Explodes after a short delay, doing 10 area damage and knocking back nearby units.
- **Jet Pack Overdrive**: Allows the Reaper to fly for 15 seconds. While flying, the Reaper can attack air units.
- **Combat Drugs** *(passive)*: Heals rapidly outside of combat.

### Hunter Baneling (`HotSHunter`)
*AllRandom:Upgrade* · 30 HP

Suicide unit. Deals damage over a small area upon death. Launches toward enemy at range 6. Can attack ground units.

- **Attack: Baneling Explosion** (30 dmg (+30 vs Structure), every 0.2s, range 0.25)
- **Attack: HotS Baneling Launch x2** (40 dmg (+40 vs Structure), every 1s, range 6)
- **Explosion**: The Baneling explodes in place, dealing 30(structure +?) damage to nearby enemy units and buildings. It heals nearby allied units by ?.
- **Cliff Jumper** *(passive)*: This unit can jump up and down cliffs.

### Hunter Killer (`HunterKiller`)
*General* · 150 HP · 2 armor

- **Attack: Melee** (20 dmg, every 0.83s, range 0.5)
- **Attack: Needle Spines** (20 dmg, every 0.83s, range 6)
- **Lunge**: The Hydralisk Lunges forward, greatly increasing it's movement speed for a short time.

### Hunter Zergling (`HotSRaptor`)
*AllRandom:Upgrade* · 40 HP

Fast melee unit. Leaps over obstacles and onto targets from range. Deals increased damage. Can morph into a Baneling. Can attack ground units.

- **Attack: Claws** (7 dmg, every 0.696s, range 0.1)
- **Aggressive** *(passive)*: Zergling gains +2 damage.
- **Cliff Jumper** *(passive)*: This unit can jump up and down cliffs.
- **Evasion** *(passive)*: Zerglings have a ?% chance to dodge an attack.
- **Morphs into:** Hunter Baneling (`HotSHunter`)

### Hydralisk (`Hydralisk`)
*AllRandom:Basic General* · 90 HP

Ranged attacker. Can attack ground and air units.

- **Attack: NeedleSpines** (13 dmg, every 0.83s)
- **Muscular Augments** *(needs upgrade)*: Improves Hydralisk movement speed and increases attack range by +1.
- **Lunge**: The Hydralisk Lunges forward, greatly increasing it's movement speed for a short time.
- **Lurker**: Anti-ground ambusher. Has a spine attack that damages all enemy units in its line of fire. Can attack ground units. Must burrow to attack.
- **Morph Hydralisk to Impaler**
- **Morphs into:** Mutant Lurker Hydralisk (`HydraliskLurker`), Impaler Hydralisk (`HydraliskImpaler`), Mecha Hydralisk (`HydraliskStetmann`), Primal Hydralisk (`DehakaHydraliskLevel2`), Wild Hydralisk (`PrimalHydralisk`)

### Immortal (`Immortal`)
*AllRandom:Basic General* · 200 HP · 100 shields · 1 armor

Assault strider. Can use Barrier to absorb damage. Can attack ground units.

- **Attack: Phase Disruptors** (20 dmg (+30 vs Armored), every 1.45s, range 6)
- **Barrier** *(passive)*: Absorbs up to 100 damage. Lasts for 0 seconds. This effect can only occur once every 45 seconds.
- **Morphs into:** Aiur Immortal (`ImmortalAiur`), Annihilator (`ImmortalShakuras`), Vanguard (`ImmortalTaldarim`), Xel'Naga Enforcer (`ZeratulImmortal`)

### Impaler (`Impaler`)
*AllRandom:Advanced General MorphFrom:HydraliskImpaler* · 200 HP · 2 armor

Long-range anti-armor ambusher. Must burrow to attack. Can attack ground units.

- **Attack: Piercing Tentacle** (20 dmg (+20 vs Armored), every 2.1s, range 11)
- **Point Strike** *(passive)*: Can attack the unit's location. When commanding an attack at a specific point, it will continuously attack that point.

### Impaler Hydralisk (`HydraliskImpaler`)
*AllRandom:Upgrade General MorphFrom:Hydralisk* · 100 HP

High-damage ranged unit. Can morph into an Impaler. Can attack ground and air units.

- **Attack: NeedleSpines** (13 dmg, every 0.83s)
- **Lunge**: The Hydralisk Lunges forward, greatly increasing it's movement speed for a short time.
- **Sharp Spikes**: Deals 20 damage to enemy units in the target area and lifts them up for a certain time.
- **Morphs into:** Impaler (`Impaler`)

### Imperial Intercessor (`MedivacMengsk`)
*AllRandom:Support MorphFrom:Medivac* · 150 HP · 1 armor

Air transport. Heals nearby biological units. Can use Ignite Afterburners.

- **MedivacLoad**: Carries units in the Medivac's transport bay. * Transport conditions - No traits: Heroic, Huge, Structure - With trait: Mechanical - Race: Terran, Infested Terran - Maximum cargo: 8
- **Heal**: Heals allied biological units. Consumes ? energy per second, healing 9 health. Healing grade (stacking healing is possible if grades differ) - See Discord for reference.
- **Ignite Afterburners**: Increases this unit's movement speed by 70% for 8 seconds.

### Imperial Witness (`RavenMengsk`)
*AllRandom:Support General MorphFrom:Raven* · 350 HP · 1 armor

Aerial support unit. Can use Patriot Mode to Indoctrinate nearby allies. Detector

- **Patriot Mode**: Grants the Imperial Witness the ability to Indoctrinate nearby allies but removes its ability to move.

### Infested APC (`InfestedColonistTransportNova`)
*AllRandom:Support General MorphFrom:ColonistTransport* · 500 HP · 1 armor · Biological

Armored personnel carrier.

- **Attack: Gauss Cannon** (10 dmg, every 1s, range 7)
- **Attack: InfestedColonistTransportNova**
- **Infested Troop Transport APC Cargo Load** *(passive)*: When this unit dies, one of the following unit combinations is randomly created.

### Infested Banshee (`StukovInfestedBanshee`)
*AllRandom:AirUpgrade MorphFrom:Banshee* · 140 HP

Tactical-strike aircraft. Can cloak and can be upgraded to burrow. Can attack ground units.

- **Attack: Backlash Rockets** (10 dmg, every 1.25s, range 6)
- **Rapid Hibernation** *(passive)*: While airborne, the infected banshee regenerates 1.00 health and 0.64 energy per second.
- **Remote Deployment**: Launches the Infested Banshee's cargo content at the target location, dealing 20 damage to nearby enemy ground units on impact.
- **Cloak**: Cloaks the unit, preventing enemy units from seeing or attacking it. A cloaked unit will only be revealed by detectors or effects. Cloaked Infested Banshees also have their range increased by 2. Drains ? energy per second.
- **Load**: Loads nearby infested infantry into the Banshee's hold.

### Infested Bunker (`SIInfestedBunkerUprooted`)
*General* · 500 HP · 1 armor · Structure

Uprooted defensive structure. Can move and transport units. Must root to produce units. Units inside can attack while uprooted. Bonus: +1 range to units inside. Can attack ground units.

- **Attack: Neosteel Claws** (25 dmg (+25 vs Armored), every 1.72s)
- **Attack: Infested Bunker Hidden Real Uprooted Weapon** (6 dmg, every 0.86s)
- **Root**: Roots the Infested Bunker, allowing it to resume unit production.
- **Spawning Chamber** *(passive)*: Infested Bunkers regenerate life and automatically spawn Infested Troopers while rooted.Infested Troopers fight from inside the Infested Bunker and are deployed onto the battlefield if no slots are currently open.

### Infested Civilian (`InfestedCivilian`)
*General* · 50 HP

Infested Terrans do moderate damage. Can attack ground units.

- **Attack: Infested Claws** (8 dmg, every 1.2s, range 0.1)

### Infested Civilian (`SIInfestedCivilian`)
*AllRandom:Basic MorphFrom:Civilian MorphFrom:Colonist* · 35 HP

General-purpose Infested infantry. Has a duration of 90 seconds. Can attack ground units.

- **Attack: Baneling Throw** (7 dmg splash, every 3s, range 12)
- **Attack: Infested Claws** (8 dmg, every 1.2s, range 0.1)

### Infested Diamondback (`StukovInfestedDiamondBack`)
*AllRandom:Advanced General MorphFrom:Diamondback* · 250 HP · 1 armor

Fast, high-damage hovertank. Can attack while moving and can bring flying units to the ground. Can attack ground units.

- **Attack: Bile Cannons** (20 dmg (+10 vs Armored), every 1s, range 8)
- **Fire on the Move** *(passive)*: This unit can fire its weapons while moving.
- **Fungal Snare**: Brings a target enemy air unit to the ground, allowing units to attack it as if it were a ground unit.

### Infested Liberator (`SILiberator`)
*AllRandom:AirUpgrade MorphFrom:Liberator* · 180 HP

Artillery fighter. Attacks deal area damage to enemy air units. Can attack air units.

- **Attack: Viral Swarm** (5 dmg, every 6s)
- **Attack: Swarm Form Permanent** (5 dmg, every 0.25s, range 0)

### Infested Marine (`SIInfestedMarine`)
*AllRandom:Basic General MorphFrom:Marine* · 55 HP

General-purpose Infested infantry. Has a duration of 90 seconds. Can attack ground and air units.

- **Attack: Gauss Rifle** (every 0.8608s)

### Infested Medic (`InfestedMedic`)
*AllRandom:Support General* · 250 HP · 1 armor

- **Heal**: Heals allied biological units. Consumes 2.97 energy per second and heals 9 health Treatment grade (can be stacked with different grades) - Refer to Discord

### Infested SCV (`SISCV`)
*AllRandom:Worker MorphFrom:SCV* · 45 HP

Basic worker unit. Can gather resources, build Infested structures, and repair. Can attack ground units.

- **Attack: FusionCutter** (5 dmg, every 1.5s, range 0.1)
- **MapObjectInteract**
- **Wake Up!**: This worker is taking a nap. How lazy!
- **Bug Fix Button**: Fixes issues related to unresponsive building abilities.
- **Build Infested Command Center**: Primary structure. Used to receive gathered resources. Grows creep used to feed nearby Zerg structures. Can use the Uproot ability. Enables: - Infested SCVs - Overlords
- **Build Infested Barracks**: Infantry-production facility. Enables: - Infested Marines
- **Build Infested Engineering Bay**: Contains upgrades for Infested infantry and structures. Enables: - Infested Missile Turrets from Infested SCVs
- **Build Infested Bunker**: Defensive structure. Periodically spawns Infested infantry that fight from inside. Acts as a mobile ground transport while uprooted. Bonus: +1 range to units inside.Enables: - Infested Troopers
- **Build Infested Missile Turret**: Anti-air defensive structure. Can attack air units. Detector
- **Build Infested Colonist Compound**: Civilian residence. Periodically spawns Infested infantry. Enables: - Infested Civilians
- **Build Infested Supply Depot**: Provides supply. Supply allows you to create more units. Supply Depots can be lowered to allow units to walk over them.
- **Build Infested Refinery**: Built over a Vespene Geyser to allow harvesting of vespene gas.
- **Build Infested Factory**: Vehicle-production facility. Enables: - Infested Diamondbacks
- **Build Infested Starport**: Air-unit production facility. Enables: - Infested Liberators
- **Build Infested Armory**: Contains upgrades for Infested Factory and Infested Starport units.

### Infested Siege Tank (`StukovInfestedSiegeTankUprooted`)
*AllRandom:Advanced General MorphFrom:SiegeTank* · 200 HP · 1 armor

Heavy tank. Can root itself to provide long-range artillery support by consuming Infested infantry units. Can use the Deep Tunnel ability to travel quickly to any visible location with creep. Can attack ground units.

- **Attack: Impaler Tentacle** (25 dmg (+5 vs Armored), every 1.85s, range 7)
- **Root**: Roots the Infested Siege Tank. A rooted Infested Siege Tank has the ability to attack ground units, but it's unable to move.
- **Volatile Biomass**: Consumes infected marines or infested squad members to restore 30 health, and generates 2 shots of the infested siege tank’s instant explosive weapon. A maximum of 8 shots can be stored.
- **Ammo Use Disabled**: Does not use instant explosion ammo. Continues to use piercing tentacles.
- **Deep Tunnel**: Can travel quickly to any visible location with creep.
- **Ammo Use**: Uses instant explosion ammo.

### Infested Trooper (`SIInfestedTrooper`)
*AllRandom:Basic* · 50 HP

General-purpose Infested infantry. Has a duration of 30 seconds. Can attack ground and air units.

- **Attack: Gauss Rifle** (6 dmg, every 0.8608s)
- **Cooperative Operations** *(passive)*: As the number of units increases, both attack speed and movement speed increase. Once applied, the buff does not disappear even if the quantity decreases.This effect does not disappear even if the quantity decreases. * Units: Separatist Infantry, Dominion Assault Marines, Infested Separatist Infantry, Dominion Rocket Infantry, Dominion Infantry * Co-op Operations Stage 1 (3 units): Attack speed 10%, Movement speed 0.10 increase Stage 2 (6 units): Attack speed 20%, Movement speed 0.20 increase Stage 3 (9 units): Attack speed 30%, Movement speed 0.30 increase Stage 4 (13 units): Attack speed 40%, Movement speed 0.40 increase Stage 5 (17 units): Attack speed 50%, Movement speed 0.50 increase Stage 6 (23 units): Attack speed 75%, Movement speed 0.50 increase

### Infested Wraith (`SIWraith`)
*AllRandom:AirUpgrade* · 140 HP · 1 armor · Biological

Highly mobile flying unit. Excellent at surgical strikes. Can attack ground and air units.

- **Attack: Burst Lasers** (10 dmg (+15 vs Armored), every 1.25s)
- **Cloak**: Cloaks the unit, preventing enemy units from seeing or attacking it. A cloaked unit will only be revealed by detectors or effects. Drains ? energy per second.
- **Decloak**: Decloaks the selected unit, making it visible to enemies.
- **Wild Mutation**: Increases attack speed by ?% for 15 seconds.

### Insect Swarm Host (`SwarmHostSplitA`)
*AllRandom:Upgrade General MorphFrom:SwarmHost* · 120 HP · 1 armor

Siege unit that attacks while rooted or burrowed by spawning flying Locusts. Flying Locusts are faster and deal more damage, but have less life than ground Locusts. Locusts can attack ground units.

- **Attack: Locust Spawn x2** (10 dmg, every 15s, range 15)
- **Root**: Roots the Swarm Host. Prevents it from moving, but allows it to spawn Locusts.
- **Burrow**: Burrows the Swarm Host. Prevents it from moving, but allows it to spawn Locusts.
- **Spawn Locusts**: Sends flying Locusts to target location.
- **Non-Stealth Rapid Cultivation** *(passive)*: This unit's build time is increased when not in burrowed state.

### Instigator (`StalkerPurifier`)
*AllRandom:Upgrade MorphFrom:Stalker MorphFrom:StalkerPurifier* · 140 HP · 120 shields · 1 armor

Purifier Faction Ranged support strider. Can store multiple Blink charges. Can attack ground and air units.

- **Attack: ParticleDisruptors** (24 dmg (+8 vs Armored), every 1.44s, range 6)
- **Blink**: Teleports the Stalker to a nearby target location. Ability regains a charge every 4 seconds. Can store a maximum of 3 charges.
- **Blink**: Teleports to a nearby target location. This ability can only be used once every 8 seconds.
- **Concentration**: Concentrates mentally. During mental focus, Blink's cooldown time decreases dramatically, and the Blink distance is greatly increased.
- **Morphs into:** Instigator (`StalkerPurifier`), Slayer (`StalkerShakuras`), Xel'Naga Ambusher (`ZeratulStalker`)

### Jackson's Revenge (`DukesRevenge`)
*AllRandom:AirUpgrade MorphFrom:Battlecruiser* · 700 HP · 3 armor

Powerful warship. Can attack ground and air units.

- **Attack: Revenger Cannons** (24 dmg (+8 vs Armored), every 0.3s, range 6)
- **Attack: Revenger Cannons** (16 dmg (+6 vs Armored), every 0.3s, range 6)
- **Attack: ATS Laser Battery** (24 dmg (+8 vs Armored), every 0.225s, range 2)
- **Attack: ATA Laser Battery** (16 dmg (+6 vs Armored), every 0.225s, range 2)
- **Yamato Cannon**: Attacks the target with a powerful plasma cannon, dealing 300 damage to the target.
- **Missile Pods**: Missile Pods deal 30 (+? vs. light) damage to air units in target area.
- **Ignite Afterburners**: Increases this unit's movement speed by 100% for 8 seconds.

### Kel-Morian Worker (`KelMorianWorker`)
*AllRandom:Worker General* · 90 HP

- **Bug Fix Button**: Fixes issues related to unresponsive building abilities.
- **Build Railgun Turret**: Automated defensive turret. Damages all enemy ground units in a straight line. Can attack ground units.
- **Build Perdition Turret**: Automated defensive turret. Burrows when there are no enemies nearby. Can attack ground units.
- **Build Spinning Dizzy**: Anti-air defensive structure. Can attack air units. Detector
- **Build Devastation Turret**: Deals additional damage to armored units. Attacked enemies are slowed. 120 seconds. Can attack ground units.
- **SupplyDepot**: Defensive structure. The supply depot can be lowered underground so that units can pass through. Build restriction: Must have less than 8 supply depots

### Liberator (`Liberator`)
*AllRandom:AirBasic General* · 180 HP

Artillery fighter. Loaded with missiles that deal area damage to enemy air targets. Can switch into Defender Mode to provide siege support. Can attack air units.

- **Attack: Lexington Rockets** (7 dmg splash, every 1.8s)
- **Cloak** *(needs upgrade)*: Cloaks the unit, preventing enemy units from seeing or attacking it. A cloaked unit will only be revealed by detectors or effects. Drains ? energy per second.
- **Ignite Afterburners**: Increases this unit's movement speed by 100% for 8 seconds.
- **Defender Mode**: Deploys into Defender Mode. In this mode Liberators inflict single target damage to ground units. Liberators in this mode cannot move.
- **Morphs into:** Raid Liberator (`Liberator_BlackOps`), Infested Liberator (`SILiberator`)

### LurkerMP (`LurkerMP`)
*General* · 200 HP · 1 armor

Anti-ground ambusher. Has a spine attack that damages all enemy units in its line of fire. Can attack ground units. Must burrow to attack.

- **Burrow**: Buries the Lurker underground. Burrowed Lurkers are unable to move, but are able to attack. They cannot be seen without detection.
- **Attack Priority Low** *(passive)*: Units with this button visible have low aggro. If friendly units are nearby, they have a lower priority as targets.

### Marauder (`Marauder`)
*AllRandom:Basic General* · 125 HP · 1 armor

Heavy assault infantry. Can attack ground units.

- **Attack: PunisherGrenades** (10 dmg (+10 vs Armored), every 1.5s, range 6)
- **Magrail Munitions**: Deals 125 damage to target enemy unit.
- **Morphs into:** Dominion Kill Team (`DominionKillTeam`), Hammer Securities (`HammerSecurity`), Marauder Commando (`Marauder_BlackOps`), Mengsk Aegis Guard (`MarauderMengsk`), Elite Marauder (`MengskMarauder`)

### Marauder Commando (`Marauder_BlackOps`)
*AllRandom:Advanced MorphFrom:Marauder* · 210 HP · 1 armor

Elite heavy assault infantry. Can attack ground units.

- **Attack: Punisher Grenades** (20 dmg (+15 vs Armored), every 1.5s, range 6)
- **Magrail Munitions**: Deals 125 damage to target enemy unit.
- **StimMarauder**: Injects the unit with powerful stimulants that greatly increase attack and movement speeds for 15.0 seconds. Injures the unit for 20 of the unit's life.

### Marine (`Marine`)
*AllRandom:Basic General* · 45 HP

General-purpose infantry. Can attack ground and air units.

- **Attack: GuassRifle** (6 dmg, every 0.8608s)
- **Stimpack**: Injects the unit with powerful stimulants that greatly increase attack and movement speeds for 15.0 seconds. Injures the unit for 10 of the unit's life.
- **Morphs into:** War Pig (`WarPig`), Sons of Korhal (`MengskMarine`), Elite Marine (`Marine_BlackOps`), Infested Marine (`SIInfestedMarine`), Tauren Space Marine (`TaurenSpaceMarine`)

### Mecha Baneling (`BanelingStetmann`)
*AllRandom:Upgrade* · 30 HP

Suicide unit. Does damage over a small area on death. Can attack ground units.

- **Attack: Explode** (60 dmg (+40 vs Structure), every 0.2s, range 0.25)
- **Egonergy Impact Barrier** *(passive)*: Allows this unit to take damage to its Egonergy pool before it takes damage to its life. Each point of Egonergy absorbs 1 point of damage.
- **Explode**: The Mecha Baneling detonates where it is standing, damaging nearby enemy units and structures.
- **Anti-Centripetal Rocket Servos**: Increases the movement speed of this unit by ?% and allows it to leap onto enemy units.
- **Recyclable** *(passive)*: When this unit is destroyed near an active Stetellite, Gary, or Super Gary, it will drop 2 Mecha Zergling Remnant.

### Mecha Battlecarrier Lord (`BroodLordStetmann`)
*AllRandom:AirAdvanced MorphFrom:BroodLord* · 550 HP · 1 armor

Flying heavy-assault unit. Shoots Mecha Broodlings at its target. Builds and launches Mecha Locusceptors that attack enemy ground targets. Can use Stetmato Cannon. Can attack ground units.

- **Attack: Mecha Broodling Strike** (30 dmg, every 2s, range 9.5)
- **Ready Mecha Broodling**: Builds Mecha Broodlings that can attack ground units.
- **Build Mecha Locusceptor**: Builds Mecha Locusceptors that automatically attack the Mecha Battlecarrier Lord's target. Can attack ground units.
- **Recyclable** *(passive)*: When this unit is destroyed near an active Stetellite, Gary, or Super Gary, it will drop 2 Mecha Corruptor Remnant.
- **Stetmato Cannon**: Blasts a target with a devastating plasma cannon causing 200 damage and delusions of grandeur.

### Mecha Corruptor (`CorruptorStetmann`)
*AllRandom:Support General MorphFrom:Corruptor* · 200 HP · 2 armor

Anti-air flyer. Can use Cluster Busters and Terraclean Solvent. Can attack air units.

- **Attack: Mecha Parasite Spore** (28 dmg, every 1.9s, range 6)
- **Cluster Busters**: Fires a barrage of missiles dealing 90 (+? vs. light) damage to enemy air units in a target area.
- **Terraclean Solvent**: Ejects a stream of corrosive fluid, dealing ? damage per second for the first 12.5 seconds, then ? damage per second for the next 25.0 seconds. Focus Ability Can only target enemy ground units and structures.
- **Recyclable** *(passive)*: When this unit is destroyed near an active Stetellite, Gary, or Super Gary, it will drop 1 Mecha Corruptor Remnant.
- **CorruptionAbility**: Covers the target unit with Zerg biofluid and increases the unit's defense by 3 for 30 seconds.
- **Morphs into:** Mecha Battlecarrier Lord (`BroodLordStetmann`)

### Mecha Drone (`DroneStetmann`)
*AllRandom:Worker General MorphFrom:Drone* · 40 HP

Basic worker unit. Can harvest minerals and vespene gas. Can mutate into structures. Can attack ground units.

- **Attack: Monomolecular Saw Claws** (5 dmg, every 1.5s, range 0.1)
- **MapObjectInteract**
- **Wake Up!**: This worker is taking a nap. How lazy!
- **Bug Fix Button**: Fixes issues related to unresponsive building abilities.
- **Mutate into Mecha Evolution Chamber**: When this building is destroyed, the following units are temporarily created. - 10 mech symbiotes - Multiple mech symbiotes
- **Mutate into Mecha Hatchery**: When Fenix uses this ability, his energy is consumed at a rate of ? and his energy is restored at a rate of ?.
- **Mutate into Mecha Spawning Pool**: When this building explodes, the following units will be generated temporarily. - 8 Mech Zerglings - Several Mech Symbiotes
- **Mutate into Mecha Spine Crawler**: Anti-ground defensive structure. Can attack ground units.
- **Mutate into Mecha Spore Crawler**: Anti-air defensive structure. Can attack air units. Detector
- **Mutate into Mecha Baneling Nest**: This building generates the following units temporarily when it explodes. - 4 Mecha Banelings - Multiple Mecha Symbiotes
- **Mutate into Mecha Roach Warren**: When this building explodes, the following units are created with a time limit: - 2 Mecha Zerglings - 2 Mecha Banelings - Multiple Mecha Symbiotes
- **Mutate into Mecha Spire**: When this building explodes, the following units will be generated temporarily. - 1 Mech Baneling - Several Mech Symbiotes
- **Mutate into Mecha Ultralisk Cavern**: When this building is destroyed, the following units are generated with a time limit: - 1 Mecha Ultralisk - Multiple Mecha Symbiotes
- **Mutate into Mecha Infestation Pit**: When this building explodes, the following units are created temporarily: - 1 Mecha Infestor - Multiple Mecha Symbiotes
- **Mutate into Mecha Hydralisk Den**

### Mecha Hydralisk (`HydraliskStetmann`)
*AllRandom:Upgrade General MorphFrom:Hydralisk* · 80 HP

Ranged attacker. Can attack ground and air units.

- **Attack: Mecha Needle Spines** (13 dmg, every 0.83s, range 6)
- **Attack: Erudition Missiles** (12 dmg (+4 vs Armored), every 0.83s, range 9)
- **Juiced Up Payload: On**: The missile damage of the well-versed missile increases by 300.00%.
- **Recyclable** *(passive)*: When this unit is destroyed near an active Stetellite, Gary, or Super Gary, it will drop 1 Mecha Hydralisk Remnant.
- **Juiced Up Payload: Off**: Switches to a less powerful missile armament, conserving Egonergy.
- **Morphs into:** Mecha Lurker (`LurkerStetmann`)

### Mecha Infestation Pit (`InfestationPitStetmann`)
*General* · 850 HP · 1 armor

When this building explodes, the following units are created temporarily: - 1 Mecha Infestor - Multiple Mecha Symbiotes

- **Mecha Infestor** *(passive)*: Mecha Infestation Pit enables you to morph Mecha Infestors.
- **Science Multiplier** *(passive)*: This building can research two upgrades at once.
- **Research UMI-C Charging Protocol**: Allows the Mecha Infestor to launch a mechanical nerve cord at a friendly unit, restoring 150 life, 50 Egonergy, and 50 energy instantly. An additional 100 life, 20 Egonergy, and 20 energy regenerates over 20.06 seconds. The unit's ability cooldown rate is increased by 25%
- **Research BONUS Ravager!**: Allows the Mecha Infestor's Roaches Away! and Deconstructive Roach-nites to spawn an additional Mecha Ravager.
- **Recycle Mecha Infestor**: For each 4 Mecha Infestor Remnant collected by Stetellites, Gary, and Super Gary, a Mecha Infestor will respawn here at no cost.

### Mecha Infestor (`InfestorStetmann`)
*AllRandom:Support General MorphFrom:Infestor* · 170 HP

Infestation specialist. Can use the Roaches Away!, Deconstructive Roach-nites, and UMI-C Charging Protocol abilities.

- **Roaches Away!**: Spawn 2 Mecha Roaches. Spawned units last 45 seconds.
- **UMI-C Charging Protocol**: The Mecha Infestor launches a mechanical nerve cord at a friendly unit, restoring 150 life, 50 Egonergy, and 50 energy instantly. An additional 100 life, 20 Egonergy, and 20 energy regenerates over 20.06 seconds. The unit's ability cooldown rate is increased by 25%
- **Deconstructive Roach-nites**: Infests target enemy structure, dealing 300 damage over 5 seconds and disabling it for the duration of the effect. If the structure is destroyed while under the effects of Deconstructive Roach-nites, it will spawn 2 Mecha Roaches.
- **Recyclable** *(passive)*: When this unit is destroyed near an active Stetellite, Gary, or Super Gary, it will drop 1 Mecha Infestor Remnant.

### Mecha Larva (`LarvaStetmann`)
*AllRandom:Support MorphFrom:Larva* · 25 HP · 2 armor

Morphs into Mecha Zerg units.

- **Larva and Egg**: Transforms into a high-aggro, Passable Egg. If the Alo is killed, one of the following unit combinations will be randomly generated.

### Mecha Lurker (`LurkerStetmann`)
*AllRandom:Advanced General MorphFrom:HydraliskStetmann* · 200 HP · 1 armor

Anti-ground ambusher. Has a spine attack that damages all enemy units in its line of fire. Can use Tunnel of TERROR Algorithm and Focused Strike Algorithm. Can attack ground units. Must burrow to attack.

- **Focused Strike Algorithm**: The Mecha Thorn Hell will focus its attacks on the target unit and deal a total of ? damage over 1 seconds in the target and surrounding small area.
- **Recyclable** *(passive)*: When this unit is destroyed near an active Stetellite, Gary, or Super Gary, it will drop 2 Mecha Hydralisk Remnant.

### Mecha Overlord (`OverlordStetmann`)
*AllRandom:Support MorphFrom:Overlord* · 200 HP

Increases supply. Supply allows you to create more units. Cannot attack.

- **Load**: Loads units into the Mecha Overlord’s hangar. * Boarding Conditions - No trait: Heroic, Massive, Structure - Has trait: Mechanical - Max passengers: 8

### Mecha Overseer (`OverseerStetmann`)
*AllRandom:Support MorphFrom:Overlord* · 200 HP · 1 armor

Advanced aerial observer. Maintains the unit cap set by the Mecha Overlord. Can use Oversight. Detector

- **SpawnChangeling**: Generates changelings. Changelings have no attack ability and die after 80 seconds. Changeling lifespan after transformation: 35 seconds.
- **Contaminate**: Increases the health of target mechanical units and structures by ? and defense by 1. This lasts for 25 seconds.
- **Oversight**: The Mecha Overseer’s vision increases by 50%, but it loses the ability to move. This ability can be canceled after activation. In Surveillance Mode, it grants buffs to nearby Mecha Zerg units. * Buff Effects - Attack Speed: -1098.75% increased - Health Regeneration: ? increased - Energy Regeneration: ? increased

### Mecha Ravager (`RavagerStetmann`)
*AllRandom:Upgrade General* · 120 HP · 1 armor

Ranged artillery. Can use Environmentally Unfriendly Eruption. Can attack ground units.

- **Attack: Mecha Plasma Discharge** (22 dmg, every 1.6s, range 6)
- **Environmentally Unfriendly Eruption**: It fires a projectile at the target location, dealing 100 damage to enemy units in the impact area. Does not destroy Protoss shields.

### Mecha Roach (`RoachStetmann`)
*AllRandom:Upgrade General MorphFrom:Roach* · 165 HP · 1 armor

Assault unit. Regenerates life quickly when burrowed. Can attack ground units.

- **Attack: Mecha Acid Saliva** (16 dmg (+10 vs Light), every 2s, range 4)
- **Rapid Regeneration** *(passive)*: This unit regenerates health very quickly while cloaked.
- **Morphs into:** Mecha Ravager (`RavagerStetmann`)

### Mecha Ultralisk (`UltraliskStetmann`)
*AllRandom:Upgrade General MorphFrom:Ultralisk* · 500 HP · 3 armor

Heavy assault beast. Has an area-damage attack. Can use Vectored Burrow Charge and Mecha Mooch Module. Can attack ground units.

- **Attack: Mecha Kaiser Blades** (35 dmg splash, every 0.86s, range 1)
- **Frenzied** *(passive)*: Immune to snare and stun effects.
- **Vectored Burrow Charge**: Burrow and charge towards a unit. Upon unburrowing, all enemy units in the vicinity are knocked back and dealt 200 damage.
- **Mecha Mooch Module**: Absorbs 25 health from a nearby enemy or friendly mechanical unit, healing for that amount.
- **Recyclable** *(passive)*: When this unit is destroyed near an active Stetellite, Gary, or Super Gary, it will drop 1 Mecha Ultralisk Remnant.

### Mecha Zergling (`ZerglingStetmann`)
*AllRandom:Upgrade General MorphFrom:Zergling* · 60 HP

Fast melee creature. Can morph into a Mecha Baneling. Can attack ground units.

- **Attack: Mecha Claws** (5 dmg, every 0.696s, range 0.1)
- **Recyclable** *(passive)*: When this unit is destroyed near an active Stetellite, Gary, or Super Gary, it will drop 1 Mecha Zergling Remnant.
- **Morphs into:** Mecha Baneling (`BanelingStetmann`)

### Medivac BlackOps (`Medivac_BlackOps`)
*AllRandom:Support MorphFrom:Medivac* · 375 HP · 1 armor

- **Load**: Carries units in the Medivac's transport bay. * Transport conditions - No traits: Heroic, Huge, Structure - With trait: Biological - Race: Terran, Infested Terran - Maximum cargo: 8
- **Heal**: Heals allied biological units. Consumes ? energy per second and heals ? health * Treatment grade (can be stacked with different grades) - Refer to Discord
- **Emergency Thrusters**: Increases the Medivac's movement speed by 70% for 8 seconds.
- **MedivacLoad**: Carries units in the Medivac's transport bay. * Transport conditions - No traits: Heroic, Huge, Structure - With trait: Mechanical - Race: Terran, Infested Terran - Maximum cargo: 8
- **Heal**: Heals allied biological units. Consumes 2.97 energy per second, healing 9 health. * Healing grade (stacking healing is possible if grades differ) - See Discord for reference.

### Mengsk Aegis Guard (`MarauderMengsk`)
*AllRandom:Advanced General MorphFrom:Marauder* · 200 HP · 1 armor

Royal Guard heavy assault infantry. Can attack ground units.

- **Attack: Punisher Grenades** (20 dmg (+20 vs Armored), every 1.5s, range 6)
- **High-Grade Stimpacks**: Increases attack speed by 200% for 10 seconds.
- **Royal Guard of the Dominion** *(passive)*
- **Might of the Empire** *(passive)*: Royal Guards increase Imperial Support based on their supply cost and Rank. Each point of Imperial Support generates 1 Imperial Mandate every 240 seconds. This unit is increasing Imperial Support by ?.

### Mengsk APC (`MengskTransport`)
*General MorphFrom:ColonistTransport* · 500 HP · 1 armor · Armored Mechanical

- **Attack: Gauss Rifle** (10 dmg, every 1s, range 7)
- **Mengsk Transport APC Cargo Load** *(passive)*: When this unit dies, one of the following unit combinations is randomly created.

### Mengsk Blackhammer (`ThorMengsk`)
*AllRandom:Advanced General MorphFrom:Thor* · 800 HP · 3 armor

Royal Guard heavy assault mech. Can use Overwatch Mode. Can attack ground and air units.

- **Attack: Thor's Hammer** (65 dmg (+25 vs Armored), every 1.28s, range 7)
- **Attack: Javelin Missile Launchers** (9 dmg (+9 vs Light) splash, every 3s, range 10)
- **Overwatch Mode**: Deploys into Overwatch Mode. In this mode Blackhammers inflict heavy area damage to air units. Blackhammers in this mode cannot move.
- **Royal Guard of the Dominion** *(passive)*
- **Might of the Empire** *(passive)*: Royal Guards increase Imperial Support based on their supply cost and Rank. Each point of Imperial Support generates 1 Imperial Mandate every 240 seconds. This unit is increasing Imperial Support by ?.
- **330mm Barrage Cannons**: Stuns all enemies in a small area. Deals 250 damage over 3 seconds in a larger area.

### Mengsk Sky Fury (`VikingMengskFighter`)
*AllRandom:AirUpgrade MorphFrom:VikingFighter* · 230 HP

Durable Royal Guard support flyer. Loaded with strong anti-capital air missiles. Can switch into Assault Mode to attack ground units. Can attack air units.

- **Assault Mode**: Transforms the Sky Fury to Assault Mode. In this mode Sky Furies move on the ground and can only attack ground targets.
- **Royal Guard of the Dominion** *(passive)*
- **Might of the Empire** *(passive)*: Royal Guards increase Imperial Support based on their supply cost and Rank. Each point of Imperial Support generates 1 Imperial Mandate every 240 seconds. This unit is increasing Imperial Support by ?.
- **Ignite Afterburners**: Increases this unit's movement speed by 100% for 8 seconds.

### Militarized Transport (`MilitarizedColonistTransportNova`)
*AllRandom:Support MorphFrom:ColonistTransport* · 500 HP · 1 armor

Armored personnel carrier.

- **Attack: Gauss Rifle** (10 dmg, every 1s, range 7)
- **Military Transport APC Cargo Load** *(passive)*: When this unit dies, one of the following unit combinations is randomly created.

### MilitarizedColonistShipFlying (`MilitarizedColonistShipFlying`)
*AllRandom:Support MorphFrom:HerculesLanderFlying* · 1250 HP · 2 armor · Heroic

- **Attack: Gauss Cannon** (5 dmg, every 0.225s, range 6)
- **Load**: Transport units into the Zerg Fortress. * Boarding Conditions - No trait: Hero, Huge, Structure - Race: Terran, Infested Terran - Maximum boarding capacity: 10
- **Unload All**: Unloads all units.
- **Rapid Deployment** *(passive)*: The Zeus deploys loaded troops almost instantly.
- **FireSuppressionSystems** *(passive)*: Health automatically regenerates up to 75% of maximum health.

### Miner (`MinerMale`)
*AllRandom:Upgrade MorphFrom:HERC* · 275 HP · Armored

Local miner. The backbone of the economy.

- **Attack: Miner Drill** (25 dmg splash, every 1.6s, range 2.5)
- **Combat Drugs** *(passive)*: Heals rapidly outside of combat.
- **Explosive Drill**: Deals 25 damage to the target point (with additional damage ? to armored units) and stuns for 1.50 seconds.

### Mini Sentry (`SentryMini`)
*AllRandom:Support General* · 40 HP · 40 shields · 1 armor · Light Mechanical Psionic

This is a robotic support unit. It can use Shield Recharge and Guardian Shields. Ground and air units can be attacked

- **Attack: DisruptionBeam** (6 dmg, every 1s, range 6)
- **ForceField**: Barrier that lasts 15 seconds and impedes movement of ground units.
- **GuardianShield**: Generates an aura with a radius of 4 that increases the shield armor of allied units within it by 5. This lasts for ? seconds.
- **Shield Recharge**: Restores the shields of allied Protoss units. Consumes ? energy per second to restore 18 shield.
- **ZealotHallucination**: Powerful melee warrior. Can attack ground units.
- **Summon Oracle Hallucination**: This hallucinated copy functions like the original unit, but it cannot use active abilities, cannot deal damage, and dies more easily. Hallucinations last 60 seconds before they disappear.
- **Summon 2 Adept Hallucinations**: This hallucinated copy functions like the original unit, but it cannot use active abilities, cannot deal damage, and dies more easily. Hallucinations last 60 seconds before they disappear.
- **Summon Disruptor Hallucination**: This hallucinated copy functions like the original unit, but it cannot use active abilities, cannot deal damage, and dies more easily. Hallucinations last 60 seconds before they disappear.
- **Morphs into:** Mini Nullifier (`NullifierSmall`)

### MULE (`MULE`)
*AllRandom:Worker General* · 60 HP

Prototype harvesting unit. Gathers minerals more quickly than regular SCVs. MULEs last 90 seconds before their systems fail.


### Mutalisk (`Mutalisk`)
*AllRandom:AirBasic General* · 120 HP

- **Attack: Glave Wurm** (9 dmg, every 1.5246s, range 3)
- **Tissue Regeneration** *(passive)*: The Mutalisk regenerates life faster than most zerg units.
- **Stukov Infested Wild Mutation**: Mutalisk gains +? maximum life and 200% increased attack speed for 15 seconds.
- **Morph To Guardian**: Long-range anti-ground flyer. Can attack ground units.
- **Evolve to Leviathan**: Evolve into a Leviathan.
- **Morphs into:** Viper Mutalisk (`MutaliskViper`), Guardian (`GuardianMP`), Swarm Brood Mutalisk (`MutaliskBroodlord`), Devourer (`Devourer`)

### Mutant Lurker (`Lurker`)
*AllRandom:Advanced General MorphFrom:HydraliskLurker* · 200 HP · 1 armor

Anti-ground ambusher. Has a spine attack that damages all enemy units in its line of fire. Can attack ground units. Must burrow to attack.

- **Attack: Spines** (20 dmg (+10 vs Armored, +10 vs Light), every 2s, range 9)
- **Burrow**: Buries the Lurker underground. Burrowed Lurkers are unable to move, but are able to attack. They cannot be seen without detection.
- **Burrow**: Buries the Lurker underground. Burrowed Lurkers are unable to move, but they cannot be seen without detection.

### Mutant Lurker Hydralisk (`HydraliskLurker`)
*AllRandom:Upgrade General MorphFrom:Hydralisk* · 100 HP

High-damage ranged unit. Can morph into a Lurker. Can attack ground and air units.

- **Attack: NeedleSpines** (13 dmg, every 0.83s)
- **Lunge**: The Hydralisk Lunges forward, greatly increasing it's movement speed for a short time.
- **Impale**: Deals 75 damage in a very small area.
- **Morphs into:** Mutant Lurker (`Lurker`)

### Nexus (`Nexus`)
*AllRandom:Building* · 1000 HP · 1000 shields · 1 armor

Primary structure. Can receive gathered resources. Can use the Chrono Boost and Mass Recall abilities. Enables: - Probes - Mothership

- **Warp In Mothership Core**: Mobile flying caster. Can use Purify and Mass Recall. Can upgrade into the Mothership. Can attack ground units.
- **Time Amplification**: Gives a 100% increase to both movement speed and attack speed to up to 12 units.
- **Warp in Corsair**: Air-superiority fighter. Can use Disruption Web to prevent enemy ground units and structures from attacking. Can attack air units.
- **Mothership**: Ultimate Protoss vessel. Can use Strategic Recall and Time Warp abilities. Cloaks nearby friendly units and structures. Can attack ground and air units.
- **TimeWarp**: Gives a 100% increase to both movement speed and attack speed to up to 12 units.
- **Warp In Ancient Assimilator**: Warped in over a Vespene Geyser to allow harvesting of vespene gas.

### Night Wolf (`MengskBanshee`)
*AllRandom:AirUpgrade MorphFrom:Banshee* · 160 HP · 1 armor

Tactical-strike aircraft. Part of Mengsk's elite guard. Can attack ground units.

- **Attack: Backlash Rockets** (12 dmg, every 1.25s, range 6)

### Noxious (`HotSNoxious`)
*AllRandom:Upgrade General* · 500 HP · 3 armor

Heavy assault beast. Has an area-damage cleave attack. Poisons enemies. Can attack ground units.

- **Attack: KaiserBlades** (15 dmg (+20 vs Armored) splash, every 0.861s, range 1)
- **Frenzied** *(passive)*: Immune to snare and stun effects.
- **Noxious Cloud** *(passive)*: Nearby enemy ground units take ? damage per second.
- **Burrow Charge**: The Ultralisk burrows and charges towards enemy units. When it emerges from the ground, it pushes all surrounding units and stuns them for 2 seconds. Pushed units take 50 damage.
- **Toxic Blast**: It immediately deals 20 damage to nearby enemy ground units.
- **Chitinous Plating** *(passive)*: Gives +2 armor to Ultralisks.

### Nydus Network (`NydusNetwork`)
*General* · 300 HP · 1 armor

Friendly ground units can instantly travel to other Nydus Networks or Nydus Worms. Usable: - Nydus Worm[Requires 50 gas] - Boarding Conditions: No Heroic, Armored, Massive traits; must be Zerg

- **Subterranean Scales** *(passive)*: Nydus Worms have 3 armor when emerging from the ground.
- **Summon Nydus Worm**: Summons a Nydus Worm at the target location. Friendly ground units can use a Nydus Worm to instantly travel to any other Nydus Worm or Nydus Network owned by the player. Grows creep used to feed nearby Zerg structures. Bonus: Zerg move faster on creep.
- **Summon Creep Tower**: Summons a Creep Tower at the target location. Creep Tower can launch creep in a chosen direction. Bonus: Zerg move faster on creep.
- **NydusCanalUnloadAll**: Unloads all units.
- **Summon Nydus Worm**: Summons a Nydus Worm at the target location that friendly ground units can use to instantly travel to any other friendly Nydus Worm or Nydus Network. Grows creep used to feed nearby Zerg structures. Bonus: Zerg move faster on creep.
- **Summon Nydus Destroyer**: Summons a Nydus Destroyer at the target location. Attacks structures only.

### Omegalisk (`Omegalisk`)
*AllRandom:Advanced General* · 1250 HP · 3 armor

Gargantuan assault beast with an area attack. Can attack ground units.

- **Attack: Head Charge** (120 dmg, every 1.6665s, range 1)
- **Attack: Scythe Blades** (60 dmg, every 1.2s, range 1.5)
- **Frenzied** *(passive)*: Immune to snare and stun effects.
- **Rampage Attack** *(passive)*: The Ultralisk is able to crash into structures, dealing massive damage.
- **Rampage**: Deals massive damage to units and structures in a 180-degree arc in front of the Ultralisk, and knocks back units. Deals extra damage to structures.

### Outback Hunter (`MengskHellion`)
*AllRandom:Basic General MorphFrom:Hellion* · 120 HP · 1 armor

Fast scout. Has a flame attack that damages all enemy units in its line of fire. Can turn into a close-range combat unit. Part of Mengsk's elite guard. Can attack ground units.

- **Attack: Hellfire Flamethrower** (18 dmg (+10 vs Light), every 2.5s)

### Overlord Transport (`OverlordTransport`)
*AllRandom:Support MorphFrom:Overlord* · 200 HP

Provides supply. Supply allows you to create more units.

- **OverlordTransportLoad**: Loads units into the Overlord’s ventral sacs. Boarding Conditions - No trait: Heroic, Massive, Structure - Race: Zerg, Infested Terran - Max passengers: 8

### Overseer (`Overseer`)
*AllRandom:Support MorphFrom:Overlord* · 200 HP · 1 armor

Advanced aerial observer. Maintains the unit cap set by the Overlord. Can use Oversight. Detector

- **Contaminate**: Increases the target unit and structure's health by ? and health regeneration by ?. This lasts for 25 seconds.
- **SpawnChangeling**: Generates changelings. Changelings have no attack ability and die after 80 seconds. Changeling lifespan after transformation: 35 seconds.
- **Oversight**: Increases the Overseer's sight by 50% but it cannot move. This mode can be cancelled after activation. In Surveillance Mode, nearby Zerg units' health regeneration and attack speed increase.

### Phoenix (`Phoenix`)
*AllRandom:AirBasic* · 120 HP · 60 shields

Air superiority starfighter. Can use Graviton Beam. Can attack air units.

- **Attack: IonCannons** (8 dmg (+5 vs Light), every 1.11s, range 4)
- **Graviton Beam**: Makes the target unit float in the air, disabling its abilities. Effect lasts up to 10 seconds. Massive units are immune.
- **Destruction Beam** *(passive)*
- **Morphs into:** Aiur Phoenix (`PhoenixAiur`)

### PhotonCannon (`PhotonCannon`)
*AllRandom:Building General* · 150 HP · 150 shields · 1 armor

This is a primary defensive structure. Can attack ground and air units Detector Build restriction: must have less than 7 Photon Cannons

- **Attack: PhotonCannon** (30 dmg, every 1.25s, range 7)

### Plague Banshee (`InfestedBanshee`)
*AllRandom:AirUpgrade MorphFrom:Banshee* · 175 HP

- **Attack: Backlash Rockets** (18 dmg, every 1.25s, range 6)

### Plague Siege Tank (`NovaInfestedSiegeTankUprooted`)
*AllRandom:Upgrade General* · 180 HP · 1 armor

Infested heavy tank. Can move when uprooted, but cannot attack. Must plant itself in creep to attack.

- **Attack: Plague Cannon** (15 dmg (+10 vs Armored), every 1.04s, range 7)
- **Root**: Roots the Infested Siege Tank. A rooted Infested Siege Tank has the ability to attack ground units, but it's unable to move.
- **Plagued Munitions** *(passive)*: Spreads a plague on the target, dealing additional damage of 10.01 seconds for 33.37 over time.

### Plaguer (`Plaguer`)
*AllRandom:Support General MorphFrom:DefilerMP* · 280 HP · 2 armor · Biological Psionic

It is a support specialized unit. It can use absorption, dark cloud, and plague.

- **Attack: Plague Parasite** (0.9375 dmg, every 2.2s, range 9)
- **Consumption**: Absorbs an allied Zerg unit to recover ? energy. The absorbed unit dies.
- **Dark Swarm**: Zerg units [excluding mechanical Zerg], and infected Terran units inside the cloud gain ? seconds of invisibility. Invisible units inside the cloud deal ? damage every second. (exposed units can be attacked within the cloud).
- **Plague Parasite** *(passive)*: The Plaguecharger uses a weapon that casts a small area plague.

### Predator (`Predator`)
*AllRandom:Basic General* · 200 HP · 1 armor

Anti-infantry specialist that deals area damage with each attack. Can attack ground units.

- **Attack: Titanium Claws** (8 dmg, every 1s, range 0.1)
- **Lightning Field** *(passive)*: The Plunderer releases a deadly electric field with each attack, dealing 15 damage.
- **Combat Drugs** *(passive)*: Heals rapidly outside of combat.
- **Morphs into:** Bulldozer (`PredatorRobot`)

### PreserverA (`PreserverA`)
*AllRandom:Upgrade General* · 100 HP · 50 shields · 1 armor

- **Attack: Energy Round** (14 dmg, every 0.8s, range 8)
- **Feedback**: Drains all the target's shields and deals damage equal to the drained shield. For hero units, it reduces half of the current shields.

### Pride of Augustgrad (`BattlecruiserMengsk`)
*AllRandom:AirAdvanced General MorphFrom:Battlecruiser* · 800 HP · 3 armor

Powerful Royal Guard warship. Can use Yamato Cannon and Tactical Jump. Can attack ground and air units.

- **Attack: Laser Battery** (9 dmg, every 0.225s, range 6)
- **Yamato Cannon**: Blasts a target with a devastating plasma cannon, causing 300 damage.
- **Tactical Jump**: Warps to the target location. Battlecruiser is invulnerable while warping.
- **Royal Guard of the Dominion** *(passive)*
- **Might of the Empire** *(passive)*: Royal Guards increase Imperial Support based on their supply cost and Rank. Each point of Imperial Support generates 1 Imperial Mandate every 240 seconds. This unit is increasing Imperial Support by ?.

### Primal Creeper Host (`DehakaPrimalSwarmHost`)
*AllRandom:Advanced* · 160 HP · 1 armor

Siege unit that attacks by spawning Creeper minions. Creepers can attack ground units.

- **Spawn Explosive Creeper**: Siege unit that attacks by spawning Explosive Creepers. Creepers last 25 seconds. Creepers can attack ground units.
- **Flying Explosive Creepers** *(passive)*: Creepers spawned by the Creeper Host can fly. Creepers will dive bomb to attack ground targets.
- **Non-Stealth Rapid Cultivation** *(passive)*: This unit's build time is increased when not in burrowed state.

### Primal Defiler (`DefilerPrimal`)
*AllRandom:Support MorphFrom:DefilerMP* · 220 HP · 2 armor · Biological Psionic

This is a support specialized unit. It can use Absorption, Dark Cloud, and Plague.

- **Primal Gas Cloud**: It launches a strong spiked cloud at the target point 7 times. Each cloud deals 6 damage to enemy units and heals ? health to friendly Zerg and infected Terran biological units.
- **Consumption**: Absorbs an allied Zerg unit to recover ? energy. The absorbed unit dies.

### Primal Drone (`DehakaDrone`)
*AllRandom:Worker General* · 40 HP

Basic worker unit. Can harvest minerals and vespene gas. Can summon structures. Can attack ground units.

- **Attack: Claws** (5 dmg, every 1.5s, range 0.1)
- **MapObjectInteract**
- **Wake Up!**: This worker is taking a nap. How lazy!
- **Bug Fix Button**: Fixes issues related to unresponsive building abilities.
- **Summon Primal Hive**: When this building explodes, the following units are created for a limited time. - 8 primal zerglings - 2 primal lavasaurs
- **Summon Primal Warden**: When this building explodes, the following units are created for a limited time. - 4 primal zerglings - 1 primal igniter - 1 primal guardian
- **Summon Glevig's Den**: When this building explodes, the following units are created for a limited time. - 4 primal hydralisks - 1 primal penetrating spine - 2 primal mutalisks
- **Summon Murvar's Den**: When this building explodes, the following units are created for a limited time. - 2 primal swarm hosts - 2 primal locust swarm hosts
- **Summon Dakrun's Den**: When this building explodes, the following units are created for a limited time. - 2 primal ultralisks
- **Summon Primal Wurm**: Powerful defensive structure. Can attack ground and air units. Detector
- **Mutate into Nydus Network**: Friendly ground units can instantly travel to other Nydus Networks or Nydus Worms. Usable: - Nydus Worm[Requires 50 gas] - Boarding Conditions: No Heroic, Armored, Massive traits; must be Zerg

### Primal Guardian (`DehakaGuardian`)
*AllRandom:AirBasic* · 175 HP · 2 armor

Long range anti-ground flier. Can attack ground units.

- **Attack: Acid Spores** (35 dmg, every 2s, range 9)
- **Explosive Spores**: Fires an Explosive Spore at the target, causing the target and all nearby enemy ground units to take 10 damage.

### Primal Hive (`PrimalTownHallUprooted`)
*AllRandom:Basic General* · 300 HP · 1 armor

- **Attack: Volatile Spike** (30 dmg (+20 vs Armored), every 3s, range 9)
- **Attack: Acid Spores** (10 dmg, every 1.3s, range 6)
- **Root**: It plants structures to enable production. Primordial hives generated outside of practice mode cannot use the summoning skill.

### Primal Hydralisk (`DehakaHydraliskLevel2`)
*AllRandom:Upgrade General* · 125 HP

- **Attack: Needle Spines** (15 dmg, every 0.83s)
- **Lunge**: The Hydralisk Lunges forward, greatly increasing it's movement speed for a short time.
- **Impale**: Deals 75 damage in a very small area.
- **Morphs into:** Primal Mutalisk (`DehakaMutaliskLevel3`), Primal Imparler (`ImpalerDehaka`)

### Primal Igniter (`DehakaRoachLevel3`)
*AllRandom:Advanced General MorphFrom:DehakaRoachLevel2* · 350 HP · 2 armor

Assault unit. Has an area-damage attack. Regenerates life quickly when burrowed. Can attack ground units.

- **Attack: Fire Breath** (25 dmg, every 2s, range 2)

### Primal Imparler (`ImpalerDehaka`)
*AllRandom:Upgrade General MorphFrom:DehakaHydraliskLevel2* · 200 HP · 1 armor

Long-range anti-armor ambusher. Must burrow to attack. Can attack ground units.


### Primal Infestor (`InfestorPrimal`)
*AllRandom:Support General MorphFrom:Infestor* · 175 HP · Armored Biological Psionic

An expert in infection. Can use fungal growth and infested Terrans.

- **Attack: Spit** (20 dmg (+10 vs Structure), every 1.5246s, range 8)
- **Bacterial Growth**: Reduces the movement speed of enemy units by 25% and deals 4.51 seconds of 63.42 damage. Units in stealth or burrowed will be revealed. When infected enemies die, a primal infested zergling is created.
- **Consumption**: Absorbs health up to 50 from allied Zerg units, recovering 1 energy per absorbed health point for Infestors.
- **Primal Evolution**: The maximum 15 Zerg and infected Terran units in the area gain 1 armor and ? health for 20 seconds. Applies only to ground units and Zerg units
- **Parasitic Domination**: Target unit is permanently controlled by the Swarm.

### Primal Larva (`DehakaLarva`)
*AllRandom:Support* · 25 HP · 2 armor

Morphs into Zerg units.


### Primal Mutalisk (`DehakaMutaliskLevel3`)
*AllRandom:AirBasic MorphFrom:DehakaHydraliskLevel2* · 200 HP

- **Attack: Glaive Wurm** (14 dmg, every 1.5246s, range 3)

### Primal Ravasaurs (`DehakaRavasaur`)
*AllRandom:Upgrade General* · 90 HP

Ranged unit. Shoots large globs of acid at long range. Can attack ground units.

- **Attack: Volatile Projection** (15 dmg splash, every 1.5s, range 7)

### Primal Roach (`DehakaRoachLevel2`)
*AllRandom:Upgrade General* · 175 HP · 1 armor

- **Attack: Acid Saliva** (16 dmg, every 2s, range 4)
- **Primal Guardian**: Two Primal Roaches battle and the survivor evolves into a Primal Guardian. Long range anti-ground flier. Can attack ground units.
- **Morphs into:** Primal Igniter (`DehakaRoachLevel3`), Primal Guardian (`DehakaGuardian`)

### Primal Swarm Host (`DehakaSwarmHost`)
*AllRandom:Upgrade General* · 160 HP · 1 armor

Siege unit that attacks by spawning Locust minions. Locusts can attack ground units.

- **Spawn Primal Locusts**: Siege unit that attacks by spawning Primal Locusts. Primal Locusts last 25 seconds. Primal Locusts can attack ground units.
- **Flying Primal Locusts** *(passive)*: Primal Locusts spawned by the Primal Host can fly. Flying Primal Locusts can use Swoop to land and attack.
- **Non-Stealth Rapid Cultivation** *(passive)*: This unit's build time is increased when not in burrowed state.
- **Primal Creeper Host**: Two Primal Hosts battle and the survivor evolves into a Creeper Host. Siege unit that attacks by spawning Creeper minions. Creepers can attack ground units.
- **Morphs into:** Primal Creeper Host (`DehakaPrimalSwarmHost`)

### Primal Tyrannozor (`DehakaUltraliskLevel3`)
*AllRandom:Special MorphFrom:DehakaUltraliskLevel2* · 1000 HP · 2 armor · Heroic

Heavy assault beast. Has a ground area-damage attack. Can attack ground and air units.

- **Attack: Kaiser Blades** (35 dmg, every 0.861s, range 1)
- **Attack: Spike Burst** (15 dmg, every 2s)
- **Frenzied** *(passive)*: Immune to snare and stun effects.
- **Barrage of Spikes**: Unleash a Barrage of Spikes, dealing 100 damage to enemy ground and air units around the Tyrannozor.

### Primal Ultralisk (`DehakaUltraliskLevel2`)
*AllRandom:Upgrade General* · 625 HP · 2 armor

- **Attack: Kaiser Blades** (35 dmg, every 0.861s, range 1)
- **Frenzied** *(passive)*: Immune to snare and stun effects.
- **Brutal Charge**: Charges towards the target location, pushing back nearby enemies and dealing 50 damage. Absorbs ?% of the damage as health.
- **Morphs into:** Primal Tyrannozor (`DehakaUltraliskLevel3`)

### Primal Zergling (`DehakaZerglingLevel2`)
*AllRandom:Upgrade General* · 80 HP

- **Attack: Claws** (10 dmg, every 0.696s, range 0.1)
- **Morphs into:** Primal Ravasaurs (`DehakaRavasaur`)

### Prisoner (`SpacePrisonerBig`)
*AllRandom:Basic General* · 40 HP

Captive Terran. Incarcerated for life aboard the Moros.

- **Attack: Big Meaty Fist** (8 dmg, every 1.2s, range 0.1)
- **Morphs into:** Trusty (`SpacePrisoner`), Prisoner S (`SpacePrisonerSpecial`), Civilian Prisoner (`PrisonerCivilian`), Special Prisoner (`PrisonerSpectre`)

### Prisoner S (`SpacePrisonerSpecial`)
*AllRandom:Upgrade MorphFrom:SpacePrisonerBig* · 55 HP

Captive Terran. Incarcerated for life aboard the Moros.

- **Attack: Nuclear Fist** (10 dmg, every 1.2s, range 0.1)
- **Attack: Big Meaty Fist** (8 dmg, every 1.2s, range 0.1)
- **Special Prisoner Suit** *(passive)*: The damage received by this unit is capped at ?. This does not apply to enemy units unless they are zealots in game settings.

### Prisoner Zealot (`PrisonZealot`)
*AllRandom:Upgrade General MorphFrom:PrisonZealot* · 100 HP · 100 shields · 1 armor

- **Attack: PsiBlades** (8 dmg, every 1.2s, range 0.1)
- **Charge**: Allows Zealots to intercept nearby enemies, dealing 8 damage to the charged target. Also increases the movement speed of Zealots. Ability can only be used once every 10 seconds.
- **Psionic Gloves** *(passive)*: This unit rapidly regenerates shields while in a non-combat state.
- **Morphs into:** Prisoner Zealot (`PrisonZealot`), PreserverA (`PreserverA`), Giant Zealot (`ZealotGiant`), Sentinel (`ZealotPurifier`), Aiur Zealot (`ZealotAiur`), Supplicant (`Supplicant`), Centurion (`ZealotShakuras`)

### Prophet (`OracleUpgrade`)
*AllRandom:Support MorphFrom:Oracle* · 100 HP · 60 shields · Light Mechanical Psionic

A flying unit with special abilities. Can use Stasis Wards. Can attack ground units Detector

- **Attack: Pulsar Beam** (15 dmg (+10 vs Light), every 0.86s, range 4)
- **Pulsar Beam Activation**: Charges the pulsar beam to attack enemy ground units. Consumes ? energy per second
- **Pulsar Beam Deactivation**: Deactivates the pulsar beam and stops attacking.
- **Premonition**: After 3 seconds of focus, grants buffs and debuffs to friendly units at the target location for 8 seconds. * Attack speed increased by ?% Attack damage increased by ?% Movement speed reduced by ?% Armor decreased by 1 * Shield armor decreased by 1
- **Stasis Ward**: Places a cloaked Stasis Ward at the target location that lasts 126 seconds. Once activated by an enemy ground unit, the ward traps nearby enemies in stasis for 25 seconds. Trapped units cannot be attacked or affected by abilities.
- **Cloak Field**: Cloaks friendly units near the Oracle. Lasts 10 seconds.

### Purifier Colossus (`ColossusPurifier`)
*AllRandom:Advanced MorphFrom:Colossus MorphFrom:ColossusPurifier* · 200 HP · 150 shields · 1 armor

Purifier Faction A combat-type quadruped unit with strong area attack abilities. It can climb hills. Can attack ground units

- **Attack: ThermalLances** (15 dmg (+5 vs Light), every 2.2s, range 6)
- **Attack: Incendiary Lance** (20 dmg, every 1.65s, range 6)
- **Fire Beam** *(passive)*: Attacks set fire to the ground, dealing an additional 50 damage to enemy ground units in the area over 5 seconds.
- **Morphs into:** Purifier Colossus (`ColossusPurifier`), Wrathwalker (`ColossusTaldarim`), Stone Zealot (`StoneZealot`), Xel'Naga Colossus (`ZeratulColossus`)

### Purifier Tempest (`TempestPurifier`)
*AllRandom:AirUpgrade MorphFrom:Tempest* · 300 HP · 150 shields · 2 armor

Purifier Faction Siege artillery craft. Attacks from long range. Can use Disintegration. Can attack ground and air units.

- **Attack: Resonance Coil** (60 dmg, every 2.8s, range 12)
- **Attack: Kinetic Overload** (60 dmg, every 2.8s, range 10)
- **Deconstruction**: Deals ? damage over 10 seconds to the target enemy unit or structure. Nearby enemies take ? damage.

### Pygalisk (`Pygalisk`)
*AllRandom:Basic General* · 175 HP · 1 armor

New xenotype created by Dominion scientists. Can attack ground units.

- **Attack: Kaiser Blades** (20 dmg, every 0.861s, range 0.1)

### Pylon (`Pylon`)
*AllRandom:Building General* · 200 HP · 200 shields · 1 armor

It supplies power to nearby structures. The Nexus has relatively low aggro. Construction limit: Must have fewer than 3 Nexus towers

- **Attack Priority Low** *(passive)*: Units with this button visible have low aggro. If friendly units are nearby, they have a lower priority as targets.

### Queen Larva (`LarvalQueen`)
*AllRandom:Basic General* · 75 HP · 2 armor

A larval broodmother that can invade enemies. Seek out biomass to evolve and grow.

- **Attack: Sawtooth Bite** (18 dmg, every 0.6455s, range 0.1)
- **Parasitic Invasion**: Causes the Larva to leap toward the targeted creature, infest it, and take control.

### Raid Liberator (`Liberator_BlackOps`)
*AllRandom:AirUpgrade MorphFrom:Liberator* · 450 HP

Elite artillery fighter. Loaded with missiles that deal area damage to enemy air targets. Can switch into Defender Mode to provide siege support. Can attack air units.

- **Attack: Lexington Rockets** (13 dmg splash, every 1.8s, range 9)
- **Defender Mode**: Deploys into Defender Mode. In this mode Raid Liberators inflict single target damage to ground units. Raid Liberators in this mode cannot move.

### Railgun Turret (`NovaACLaserTurret`)
*AllRandom:Building* · 200 HP · 1 armor

Automated defensive turret. Damages all enemy ground units in a straight line. Can attack ground units.

- **Attack: RGX Perforator** (25 dmg, every 2s, range 6)
- **Salvage**: Salvages the structure, removing it and returning 100% of its mineral and gas value. Salvage takes 5 seconds to finish. Warning: once Salvage is triggered, it cannot be canceled.

### Ravager (`RavagerAbathur`)
*AllRandom:Basic General* · 120 HP · 1 armor

- **Attack: Plasma Discharge** (22 dmg, every 1.6s, range 6)
- **Corrosive Bile**: It fires a projectile at the target location, dealing 60 damage to enemy units in the impact area. Does not destroy Protoss shields.
- **Evolve to Brutalisk**: Evolve into a Brutalisk.
- **Deep Tunnel**: Quickly burrow to target location.

### Ravasaur (`Ravasaur`)
*AllRandom:Upgrade General MorphFrom:PrimalZergling* · 200 HP · 1 armor

Ranged unit. Shoots large globs of acid at long range. Can attack ground and air units.

- **Attack: Volatile Projection** (30 dmg, every 3s, range 9)
- **Morphs into:** Kaliosaur (`RavasaurAdvanced`)

### Raven Type-II (`Raven_BlackOps`)
*AllRandom:Support General MorphFrom:Raven* · 350 HP · 1 armor

Prototype aerial support unit. Can use Railgun Turret, Bio-Mechanical Repair Drone, and Predator Missile. Detector

- **Build Railgun Turret**: Automated defensive turret. Damages all enemy ground units in a straight line. Lasts for 60 seconds. Can attack ground units.
- **Deploy Bio-Mechanical Repair Drone**
- **Predator Missile**: Fires a missile that tracks the target enemy unit, dealing 75 damage (with additional 15 against shields) to a wide area upon impact.

### Reaper (`Reaper`)
*AllRandom:Basic General* · 50 HP

Raider. Capable of jumping up and down cliffs. Can attack ground units.

- **Attack: P38ScytheGuassPistol** (4 dmg (+5 vs Light), every 1.1s, range 4.5)
- **Attack: D-8 Charge** (30 dmg, every 1.8s)
- **G-4 Cluster Bombs**: Timed explosive that does heavy area damage.
- **KD8 Charge**: Explodes after a short delay, dealing 10 damage and knocking back nearby units.
- **Stimpack**: Injects the unit with powerful stimulants that greatly increase attack and movement speeds for 15.0 seconds. Injures the unit for 10 of the unit's life.
- **Combat Drugs** *(passive)*: Heals rapidly outside of combat.
- **Morphs into:** HH Wraith (`HHReaper`), Elite Reaper (`MengskReaper`), Death Head (`MercReaper`)

### Reaver (`Reaver`)
*AllRandom:Basic General* · 200 HP · 150 shields · 1 armor

Area-damage siege unit. Shoots Scarabs for high burst damage. Can attack ground units.

- **Attack: Scarabs** (100 dmg (+50 vs Structure) splash, every 2s, range 9)
- **Create Scarab**: Builds Scarabs that automatically launch at the Reaver's target and explode for area damage. Can attack ground units.
- **Scarab**: It creates an explosive scarab and fires it at the target, dealing area damage. Can attack ground units The explosive scarab immediately fires and deals 125 damage with a wider range.
- **Launch Scarab**: It fires a charged explosive scarab.

### Red Adder (`MengskDiamondback`)
*AllRandom:Upgrade MorphFrom:Diamondback* · 250 HP · 1 armor

Fast, high-damage hovertank. Rail gun can fire while the Red Adder is moving. Part of Mengsk's elite guard. Can attack ground units.

- **Attack: Thunderbolt Rail Gun** (25 dmg (+25 vs Armored), every 2s, range 6)
- **Fire on the Move** *(passive)*: This unit can fire its weapons while moving.
- **Chain Railgun**: Fires a railgun that explodes in a chain reaction. The railgun deals 9 damage and reduces the target's attack speed by 30.000% and movement speed by 30.000%.

### Roach (`Roach`)
*AllRandom:Basic General* · 145 HP · 1 armor

Assault unit. Regenerates life quickly when burrowed. Can attack ground units.

- **Attack: AcidSaliva** (16 dmg, every 2s, range 3)
- **Tunneling Claws** *(needs upgrade)*: Can move at full speed while burrowed. Burrowed regeneration rate increased by 100%.
- **Hydriodic Bile** *(needs upgrade)*: Roach gains +? damage vs. light units.
- **Glial Reconstitution** *(needs upgrade)*: Movement speed increased.
- **Morph to Ravager**: Ranged artillery. Can use Corrosive Bile. Can attack ground units.
- **Morph Roach to Vile**
- **Morph Roach to Corpser**
- **Evolve to Brutalisk**: Evolve into a Brutalisk.
- **Deep Tunnel**: Quickly burrow to target location.
- **Morphs into:** Vile Roach (`RoachVile`), Wild Roach (`PrimalRoach`), Ravager (`RavagerAbathur`), Corpser Roach (`RoachCorpser`), Mecha Roach (`RoachStetmann`), Primal Roach (`DehakaRoachLevel2`)

### Science Officer (`DOMScientist`)
*AllRandom:Support* · 75 HP

Expert in research and development.

- **Precision Repair**: Rapidly heals allied mechanical units. Consumes 4.00 energy per second to restore 16 health * Healing Tier (can stack if tiers are different) - See Discord for details
- **Place Turrey**

### ScienceVessel2 (`ScienceVessel2`)
*AllRandom:Support*


### Scientist Officer (`ScientistOfficer`)
*AllRandom:Support MorphFrom:Scientist* · 75 HP

- **Dual Repair**: Simultaneously heals two allied mechanical units. Consumes 2.64 energy per second to restore 8 health * Healing Tier (can stack if tiers are different) - See Discord for details
- **Place Turrey**

### Scourge (`Scourge`)
*AllRandom:AirBasic General* · 25 HP

Flying suicide unit. Scourge hatch in pairs from a single Larva. Can attack air units.

- **Attack: SuicideBuilding** (every 0.833s, range 0.25)
- **Attack: Suicide** (300 dmg splash, every 0.833s, range 0.25)
- **Detonate**: The Scourge detonates at its current location and damages all nearby enemy air units.
- **Enable Structure Attack**: Allows Scourge to automatically target structures.
- **Disable Structure Attack**: Prevents Scourge from automatically targeting structures. Scourge can still be explicitly ordered to attack structures.
- **Morphs into:** Scourge E (`ScourgeMP`)

### Scourge E (`ScourgeMP`)
*AllRandom:AirBasic MorphFrom:Scourge* · 25 HP

Air unit. Bounces its shot to strike multiple targets. Can attack ground and air units.

- **Attack: Suicide** (200 dmg splash, range 0)

### Scout (`Scout`)
*AllRandom:AirBasic* · 150 HP · 100 shields

Versatile air and ground attacker. Can attack ground and air units.

- **Attack: Anti-Matter Missiles** (7 dmg (+7 vs Armored), every 1.25s, range 4)
- **Attack: Photon Blaster** (16 dmg (+16 vs Light), every 1.694s, range 4)

### Sentinel (`ZealotPurifier`)
*AllRandom:Upgrade MorphFrom:PrisonZealot MorphFrom:Zealot MorphFrom:ZealotAiur MorphFrom:ZealotPurifier* · 100 HP · 50 shields · 1 armor

Powerful melee warrior. Can be upgraded to use Charge and Reconstruction. Can attack ground units.

- **Attack: PsiBlades** (8 dmg, every 1.2s, range 0.1)
- **Charge**: Allows Zealots to intercept nearby enemies, dealing 8 damage to the charged target. Also increases the movement speed of Zealots. Ability can only be used once every 10 seconds.
- **Morphs into:** Prisoner Zealot (`PrisonZealot`), PreserverA (`PreserverA`), Giant Zealot (`ZealotGiant`), Sentinel (`ZealotPurifier`), Aiur Zealot (`ZealotAiur`), Supplicant (`Supplicant`), Centurion (`ZealotShakuras`)

### Separatist (`Separatist`)
*AllRandom:Basic* · 35 HP

General-purpose infantry. Can attack ground and air units.

- **Attack: CK-27 Carbine Rifle** (5 dmg, every 0.8608s)
- **Cooperative Operations** *(passive)*: As the number of units increases, both attack speed and movement speed increase. Once applied, the buff does not disappear even if the quantity decreases.This effect does not disappear even if the quantity decreases. * Units: Separatist Infantry, Dominion Assault Marines, Infested Separatist Infantry, Dominion Rocket Infantry, Dominion Infantry * Co-op Operations Stage 1 (3 units): Attack speed 10%, Movement speed 0.10 increase Stage 2 (6 units): Attack speed 20%, Movement speed 0.20 increase Stage 3 (9 units): Attack speed 30%, Movement speed 0.30 increase Stage 4 (13 units): Attack speed 40%, Movement speed 0.40 increase Stage 5 (17 units): Attack speed 50%, Movement speed 0.50 increase Stage 6 (23 units): Attack speed 75%, Movement speed 0.50 increase

### Shackled Ultralisk (`CastanarUltraliskShackledUnit`)
*General* · 600 HP · 3 armor · Structure

Lab specimen U-23A.


### Shadow Battlecruiser (`ShadowBattlecruiser`)
*AllRandom:AirAdvanced MorphFrom:Battlecruiser* · 1000 HP · 6 armor

Gigantic Terran Battlecruiser. Impervious to normal attacks.

- **Attack: Air-to-Ground Laser Turret** (5 dmg (+4 vs Structure), every 0.225s, range 4)
- **MissilePod**: Fires a missile barrage to deal 40 damage to enemy units in the target area (with +? to light armor units).
- **Spawn Shadow Battlecruiser**: Summons a Shadow Battlecruiser, which has lower attack power compared to its physical form.
- **Ignite Afterburners**: Increases this unit's movement speed by 100% for 8 seconds.

### Shakuras Dark Templar (`DarkTemplarShakuras`)
*AllRandom:Upgrade MorphFrom:DarkTemplar MorphFrom:DarkTemplarAiur MorphFrom:DarkTemplarShakuras* · 60 HP · 130 shields · 1 armor

Deadly warrior-assassin. Cloak renders the unit invisible without detection. Can teleport to a nearby location. Can attack ground units.

- **Attack: WarpBlades** (45 dmg, every 1.694s, range 0.1)
- **Xel'Naga Overseer Fusion**: Two Dark Templars merge into a Zealot as a Judicator.
- **Blink**: Teleport to a nearby target location.
- **Deep Shadow Blink**: Teleport to a nearby target location and become undetectable for 5 seconds. Movement speed increased by 50% and can attack air and ground units for the duration.
- **Power Strike**: Deals a strong blow to the target, dealing 75 damage.
- **PermanentlyCloaked** *(passive)*: This unit is permanently cloaked.
- **Shadow Stride**: Teleports the Dark Templar to a nearby target location. Ability can only be used once every 20 seconds.
- **Shadow Fury**: Jump from target to target, dealing 35 (+10 vs. Light) damage with each jump. Hits 5 times.
- **Void Stasis**: Encases the target unit or structure in a stasis field for 10 seconds. Units in stasis cannot be attacked or affected by abilities. Units in stasis cannot be targeted for 10 seconds after. Available for ground units and structures.
- **Morphs into:** Avenger (`DarkTemplarAiur`), Blood Hunter (`DarkTemplarTaldarim`), Void Templar (`ZeratulDarkTemplar`), Shakuras Dark Templar (`DarkTemplarShakuras`)

### Shakuras VoidRay (`VoidRayShakuras`)
*AllRandom:AirUpgrade MorphFrom:VoidRay* · 150 HP · 100 shields

Surgical strike craft. Attacks charge up for extra range and extra damage versus armored targets. Can attack ground and air units.

- **Attack: Prismatic Beam** (8 dmg (+4 vs Armored), every 0.5s, range 6)
- **Prismatic Alignment** *(passive)*: The Void Ray increases its weapon damage the longer it continues attacking.

### Shock Division (`SiegeTankMengsk`)
*AllRandom:Advanced MorphFrom:SiegeTank* · 230 HP · 1 armor

Royal Guard heavy tank. Can switch into Siege Mode to provide long-range artillery support. Can attack ground units.

- **Attack: 90mm Cannons** (25 dmg (+15 vs Armored), every 1.04s, range 7)
- **Siege Mode**: Deploys into Siege Mode. In this mode Shock Divisions have very long range and inflict area damage. Shock Divisions in this mode cannot move or attack targets at close range.
- **Royal Guard of the Dominion** *(passive)*
- **Might of the Empire** *(passive)*: Royal Guards increase Imperial Support based on their supply cost and Rank. Each point of Imperial Support generates 1 Imperial Mandate every 240 seconds. This unit is increasing Imperial Support by ?.

### Shredder (`Shredder`)
*AllRandom:Upgrade General* · 100 HP · Mechanical

- **Attack: Bursting Laser** (12 dmg (+4 vs Armored), every 1.25s, range 7)
- **Self-Destruct**: The crusher explodes in a circular pattern.
- **Self-Destruct**: The crusher explodes in a cross pattern.
- **Self-Destruct**: The crusher explodes in diagonal directions.

### Siege Breaker (`SiegeBreaker`)
*AllRandom:Upgrade* · 200 HP · 1 armor

Heavy tank. Long-range artillery in Siege Mode. Can attack ground units.

- **Attack: 90mm Cannons** (25 dmg (+10 vs Armored), every 1.04s, range 7)

### Siege Tank (`SiegeTank`)
*AllRandom:Basic General* · 160 HP · 1 armor

Heavy tank. Can switch into Siege Mode to provide long-range artillery support. Can attack ground units.

- **Attack: 90mmCannons** (15 dmg (+10 vs Armored), every 1.04s, range 7)
- **Ignite Afterburners**: Increases this unit's movement speed by 100% for 8 seconds.
- **Morphs into:** Siege Breaker (`SiegeBreaker`), Heavy Siege Tank (`SiegeTank_BlackOps`), Shock Division (`SiegeTankMengsk`), Infested Siege Tank (`StukovInfestedSiegeTankUprooted`), Plague Siege Tank (`NovaInfestedSiegeTankUprooted`), Cannon Tank (`CannonTank`)

### Skibi's Angel (`MercMedic`)
*AllRandom:Support MorphFrom:Medic* · 75 HP · 1 armor

Support trooper. Heals nearby biological units.

- **Dual Healing**: Heals two allied biological units at the same time. Consumes 2.64 energy per second and heals 8 health Treatment grade (can be stacked with different grades) - Refer to Discord
- **Super Heal**

### Skylord (`CarrierTaldarim`)
*AllRandom:AirAdvanced MorphFrom:Carrier MorphFrom:CarrierAiur MorphFrom:CarrierTaldarim* · 450 HP · 150 shields · 2 armor

Ultimate Protoss vessel. Can use Mass Teleport and Thermal Lance. Can attack ground and air units.

- **Attack: Interceptor Taldarim Launch x2** (every 0.5s, range 8)
- **Repair Drones** *(passive)*: Two repair hovercraft automatically repair nearby friendly mechanical units and buildings around the Battlecruiser.
- **Morphs into:** Aiur Carrier (`CarrierAiur`), Skylord (`CarrierTaldarim`)

### Slayer (`StalkerShakuras`)
*AllRandom:Upgrade MorphFrom:Stalker MorphFrom:StalkerPurifier MorphFrom:StalkerShakuras* · 140 HP · 120 shields · 1 armor

Ranged support strider. Using Blink provides a shield restore. Can attack ground and air units.

- **Attack: ParticleDisruptors** (24 dmg (+8 vs Armored), every 1.44s, range 6)
- **Blink**: Teleports to a target location. This can be used once every 8 seconds.
- **Blink** *(needs upgrade)*: Teleports to a nearby target location. This ability can only be used once every 8 seconds.
- **Phase Reactor** *(passive)*
- **Morphs into:** Instigator (`StalkerPurifier`), Slayer (`StalkerShakuras`), Xel'Naga Ambusher (`ZeratulStalker`)

### Sons of Korhal (`MengskMarine`)
*AllRandom:Basic MorphFrom:Marine* · 55 HP · 1 armor

General-purpose infantry. Part of Mengsk's elite guard. Can attack ground and air units.

- **Attack: C-14 Gauss Rifle** (4 dmg, every 0.8608s, range 6)
- **Stimpack**: Injects the unit with powerful stimulants that greatly increase attack and movement speeds for 15.0 seconds. Injures the unit for 10 of the unit's life.
- **Combat Shield** *(passive)*: Increases Marine life by 10.
- **Shock Splitting Shell** *(passive)*: Normal attacks hit 3 enemies simultaneously.

### Sovereign Battlecruiser (`HHBattlecruiser`)
*AllRandom:AirAdvanced MorphFrom:Battlecruiser* · 900 HP · 3 armor

Powerful warship. Can use Tactical Jump.

- **Attack: ATX Laser Battery** (18 dmg, every 0.225s, range 6)
- **Attack: Mini Yamato Gun** (200 dmg, every 2s, range 6)
- **Tactical Jump**: Warps to the target location. Battlecruiser is invulnerable while warping.
- **Overcharged Reactor**: Weapons systems are upgraded to a powerful particle cannon that deals 200 damage per attack.
- **Revert to ATX Laser Battery**: Use the Battlecruiser's standard ATX Laser Battery.

### Spartan Company (`SpartanCompany`)
*AllRandom:Upgrade MorphFrom:Goliath* · 200 HP · 1 armor

Heavy-fire support unit. Can attack ground and air units.

- **Attack: Lanzer Torpedoes** (11 dmg (+11 vs Armored), every 0.7s, range 6)
- **Attack: Gatling Cannon x2** (12 dmg, every 1.5s, range 6)
- **Attack: Lanzer Torpedoes** (11 dmg (+11 vs Armored), every 1.5s, range 6)

### Spe-Hercules (`Hercules`)
*AllRandom:Support* · 500 HP · 3 armor · Heroic

Massive transport ship. Can use Tactical Jump.

- **Load**: Special Hercules transports a unit. * Transport Conditions - No ability: Hero, structure - Race: Terran, Infested Terran - Max passengers: 20
- **Unload All**: Unloads all units.
- **Rapid Deployment** *(passive)*: The Hercules deploys loaded troops twice as fast.
- **Tactical Jump**: Warps to the target location. Hercules is invulnerable while warping.

### Spec Ops Ghost (`GhostFemale_BlackOps`)
*AllRandom:Support MorphFrom:Ghost* · 150 HP

Elite sniper. Can use Snipe and is permanently cloaked. Can be upgraded to use EMP Rounds. Can attack ground and air units.

- **Attack: C-10 Canister Rifle** (15 dmg (+15 vs Light), every 1.5s, range 6)
- **Snipe**: Deals 170 damage to target enemy biological unit.Mechanical units are immune.
- **EMP**: Deals ? damage to the shields of enemy units within the target area and drains their energy. Cloaked units are revealed for 10 seconds after being hit.
- **NukeCalldown**: Drops a nuclear missile on the selected location. The nuke drops after 20 seconds, dealing up to 300 damage to enemies in a wide area (an additional 200 to structures). Can be reloaded at a Control Nexus.
- **EMP**: Deals 100 damage to the shields of enemy units within the target area and drains their energy. Cloaked units are revealed for 10 seconds after being hit.

### Special Prisoner (`PrisonerSpectre`)
*AllRandom:Upgrade* · 75 HP

Former Spectre. Current New Folsom prisoner.

- **Attack: Uranium Fist** (12 dmg, every 1.2s, range 0.1)

### SpineCrawler (`SpineCrawler`)
*AllRandom:Building* · 300 HP · 2 armor

- **Attack: ImpalerTentacle** (35 dmg (+5 vs Armored), every 1.6s, range 7)

### SpineCrawlerUprooted (`SpineCrawlerUprooted`)
*General* · 300 HP · 2 armor


### SporeCrawler (`SporeCrawler`)
*AllRandom:Building* · 400 HP · 2 armor

- **Attack: AcidSpew** (20 dmg (+30 vs Biological), every 0.8608s, range 7)

### SporeCrawlerUprooted (`SporeCrawlerUprooted`)
*General* · 400 HP · 2 armor


### Stalker (`Stalker`)
*AllRandom:Basic General* · 140 HP · 120 shields · 1 armor

Ranged attack strider. Can use Blink. Can attack ground and air units.

- **Attack: ParticleDisruptors** (24 dmg (+8 vs Armored), every 1.44s, range 6)
- **Blink**: Teleports to a nearby target location. This ability can only be used once every 8 seconds.
- **Morphs into:** Instigator (`StalkerPurifier`), Slayer (`StalkerShakuras`), Xel'Naga Ambusher (`ZeratulStalker`)

### Station Officer (`StationOfficer`)
*AllRandom:Support General MorphFrom:Scientist* · 75 HP

- **Place Turrey**
- **Build Devastation Turret**: Deals additional damage to armored units. Attacked enemies are slowed. 120 seconds. Can attack ground units.
- **Advanced Repair**: Repairs allied mechanical units and structures. Consumes 2.97 energy per second to restore 9 health * Healing Tier (can stack if tiers are different) - See Discord for details

### Stone Zealot (`StoneZealot`)
*AllRandom:Upgrade General MorphFrom:Colossus MorphFrom:ColossusPurifier MorphFrom:ColossusTaldarim* · 500 HP · 2 armor · Mechanical

Ancient guardian. You must destroy it to liberate the Artifact.

- **Attack: Eye Beams** (13 dmg, every 1.2s, range 5)
- **Attack: Eye Beams** (14 dmg, every 1.25s, range 7)

### Stone Zealot Statue (`StoneZealotStatue`)
*General* · 500 HP · 2 armor · Armored Mechanical Structure

It is an ancient guardian. The artifact can only be obtained by destroying the guardian.


### Strike Goliath (`Goliath_BlackOps`)
*AllRandom:Advanced General MorphFrom:Goliath* · 450 HP · 1 armor

Elite heavy-fire support unit. Can attack ground and air units.

- **Attack: Hellfire Missiles** (12 dmg (+12 vs Armored), every 1.5s, range 6)
- **Attack: Autocannon** (27 dmg, every 1.5s, range 6)

### Stukov Drone (`SIDrone`)
*AllRandom:Worker MorphFrom:Drone* · 40 HP

- **Attack: Spines** (5 dmg, every 1.5s, range 0.1)
- **Bug Fix Button**: Fixes issues related to unresponsive building abilities.
- **EvolutionChamber**: Contains upgrades for Zerg ground units and Zerg hero units.
- **Mutate into Sunken Colony**: Anti-ground defensive structure. Can attack ground units.
- **InfestationPit**: Enables: - Infestors from Larvae - Defilers from Larvae

### Stukov Larva (`SILarva`)
*AllRandom:Support MorphFrom:Larva* · 25 HP · 2 armor

- **Overlord**: Provides supply. Supply allows you to create more units.
- **Morph to Aberration**: Aberrations are durable units that deal heavy damage to armored targets. Can attack ground units.
- **Infestor**: Infestation specialist. Can use the Fungal Growth and Infested Terran abilities.
- **Morph to Zergling**

### Supplicant (`Supplicant`)
*AllRandom:Upgrade General MorphFrom:PrisonZealot* · 75 HP · 125 shields

- **Attack: Blood Orb** (5 dmg, every 1.65s, range 3)
- **Devotion** *(passive)*: Supplicants are the first units sacrificed to heal Alarak when he is near death.

### Supply Bunker (`BunkerDepotMengsk`)
*General* · 400 HP · 1 armor

Defensive structure that provides supply. Supply allows you to create more units. Troopers fight from inside. Bonus: +1 range to units inside.

- **Set Supply Bunker Rally Point**: Sends unloaded Laborers and Troopers to designated point.
- **Load**: Loads Laborers and Troopers into the Supply Bunker.
- **Unload All**: Unloads all units.
- **Salvage**: This building and unit will be removed. It takes 3 seconds to complete the recovery. Warning - recovery once started cannot be canceled.

### SupplyDepot (`SupplyDepot`)
*AllRandom:Building General* · 400 HP · 1 armor

Defensive structure. The supply depot can be lowered underground so that units can pass through. Build restriction: Must have less than 8 supply depots

- **Salvage**: This building and unit will be removed. It takes 3 seconds to complete the recovery. Warning - recovery once started cannot be canceled.

### Swarm Abomination (`InfestedAbominationMini`)
*General MorphFrom:InfestedAbomination* · 175 HP · 1 armor · Light Biological

Powerful unit with strong attack power and resilience. Ground unit attack enabled

- **Attack: Fungus Crusher** (16 dmg (+16 vs Armored), every 1.2s, range 1)
- **Rapid Regeneration** *(passive)*: This unit regenerates health very quickly while cloaked.

### Swarm Baneling (`HotSSplitterlingBig`)
*AllRandom:Upgrade* · 30 HP

Suicide unit. Deals damage over a small area upon death. Splits into smaller units as it dies. Can attack ground units.

- **Attack: Baneling Explosion** (40 dmg (+40 vs Structure), every 0.2s, range 0.25)
- **Division** *(passive)*: Splits into two smaller Baneling Spawn upon death or eruption.
- **Explosion**: The Baneling explodes in place, dealing 40(structure +?) damage to nearby enemy units and buildings.

### Swarm Brood Lord (`SS_SwarmGuardian`)
*AllRandom:Basic General* · 100 HP · Armored Biological

- **Attack: Acid Spore** (20 dmg (+42 vs Armored), every 1.3s, range 8)
- **Infinite Spores**: Fires 5 swarm spores at the front. Each spore deals 15 damage.

### Swarm Brood Mutalisk (`MutaliskBroodlord`)
*AllRandom:AirBasic MorphFrom:Mutalisk* · 120 HP

Air unit. Bounces its shot to strike multiple targets. Can morph into a Brood Lord. Can attack ground and air units.

- **Attack: Glave Wurm** (9 dmg, every 1.5246s, range 3)
- **Stukov Infested Wild Mutation**: Mutalisk gains +? maximum life and 200% increased attack speed for 15 seconds.

### Swarm Host (`SwarmHost`)
*AllRandom:Basic General* · 120 HP · 1 armor

Siege unit that attacks while rooted or burrowed by spawning Locusts. Locusts last 18 seconds. Locusts can attack ground units.

- **Attack: Locust Spawn x2** (10 dmg, every 15s, range 15)
- **Burrow**: Burrows the Swarm Host. Prevents it from moving, but allows it to spawn Locusts.
- **Spawn Locusts**: Sends Locusts to target location.
- **Non-Stealth Rapid Cultivation** *(passive)*: This unit's build time is increased when not in burrowed state.
- **Morph Swarm Host to Carrion**
- **Morph Swarm Host to Creeper**
- **Deep Tunnel**: Quickly burrow to target location.
- **Evolve to Brutalisk**: Evolve into a Brutalisk.
- **Morphs into:** Insect Swarm Host (`SwarmHostSplitA`), Burrow Swarm Host (`SwarmHostSplitB`), Primal Swarm Host (`DehakaSwarmHost`)

### Swarm Queen (`Queen`)
*AllRandom:Support* · 175 HP · 1 armor

Support unit. Can use Spawn Creep Tumor and Rapid Transfusion. Can attack ground and air units.

- **Attack: Talons** (25 dmg (+2 vs Armored, +25 vs Mechanical), every 1s)
- **Attack: AcidSpines** (9 dmg, every 1s, range 8)
- **Attack: Acid Spines** (25 dmg (+2 vs Armored, +25 vs Mechanical), every 1s, range 3)
- **MorphMorphalisk**: Target Hatchery, Lair, or Hive spawns 3 Larvae in 40 seconds.
- **Build Creep Tumor**
- **Rapid Transfusion**: Heals a biological unit or structure for 25 life over time.
- **Rapid Transfusion**: Heals a unit or structure for 25 life over time.
- **Spawn Toxic Nest**: Generates a toxic nest. It explodes and deals 75 damage to all nearby enemy ground units. The toxic nest does not generate creep.
- **Bug Fix Button**: Fixes issues related to unresponsive building abilities.
- **BuildCreepTumor**: A creep generator. Creep feeds nearby Zerg structures. A Creep Tumor can spawn one additional Creep Tumor. Bonus: Zerg move faster on creep.
- **Transfusion**: Restores ? health to the target biological unit or building immediately.
- **Evolve to Brutalisk**: Evolve into a Brutalisk.

### Swarm Zergling (`HotSSwarmling`)
*AllRandom:Upgrade* · 45 HP

Fast melee unit. Spawns in groups of three. Morphs almost instantly. Can morph into a Baneling. Can attack ground units.

- **Attack: Claws** (5 dmg, every 0.696s, range 0.1)
- **Rapid Gestation** *(passive)*: Morphs almost instantly. Spawns in groups of three.
- **Morphs into:** Swarm Baneling (`HotSSplitterlingBig`)

### Tal'darim SlAiur (`ZealotTaldarim`)
*General* · 100 HP · 50 shields · 1 armor · Light Biological Psionic

A strong melee attacker. Can use Charge. Can attack ground units

- **Attack: Psionic Blade** (8 dmg, every 1.2s, range 0.1)
- **Life Leech** *(passive)*: Recovers ?% of the damage dealt as health and shields.
- **Charge**: Allows Zealots to intercept nearby enemies, dealing 8 damage to the charged target. Also increases the movement speed of Zealots. Ability can only be used once every 10 seconds.

### Tal’darim Mothership (`SOAMothershipv4`)
*AllRandom:Support MorphFrom:MothershipCore* · 300 HP · 300 shields · 2 armor

Ultimate Protoss vessel. Can attack ground and air units.

- **Attack: Terminator Beam** (7 dmg, every 2.21s, range 7)
- **Black Hole**: Stuns enemy units in the target area for 8 seconds.
- **Blink**: Teleports the Mothership to target location.
- **Structure Overcharge**: Energizes target friendly structure or War Prism in phasing mode, allowing it to attack nearby enemy ground and air units for 50 damage. This effect lasts for 45 seconds.
- **Warp in Destroyer**: Area assault craft. Can use Destruction Beam to attack multiple units. Can attack ground and air units.

### Tauren Space Marine (`TaurenSpaceMarine`)
*AllRandom:Advanced General MorphFrom:Marine* · 150 HP · 1 armor

For the Horde.

- **Attack: Gauss Rifle** (12 dmg, every 0.8608s, range 7)
- **StimMarauder**: Injects the unit with powerful stimulants that greatly increase attack and movement speeds for 15.0 seconds. Injures the unit for 20 of the unit's life.
- **Bullet Barrage** *(passive)*: The Tauren Space Marine’s rifle deals splash damage to the target and small nearby areas.

### Tempest (`Tempest`)
*AllRandom:AirBasic* · 300 HP · 150 shields · 2 armor

Siege artillery craft. Attacks from long range. Can use Disintegration. Can attack ground and air units.

- **Attack: Kinetic Overload** (25 dmg (+50 vs Massive), every 2.8s, range 12)
- **Attack: Resonance Coil** (30 dmg, every 2.8s, range 12)
- **Disintegration**: Deals 25 damage over 10 seconds to target enemy unit or structure.
- **Morphs into:** Purifier Tempest (`TempestPurifier`)

### Theia Raven (`HHRaven`)
*AllRandom:Support General* · 140 HP · 1 armor

Aerial support unit. Can use Analyze Weakness and has a radar sensor. Detector

- **Imaging Radar** *(passive)*: Reveals the locations of enemy units at long range.
- **Analyze Weakness**: All attacks targeting analyzed units deal an additional ? damage. This effect lasts as long as the Raven's target lock is maintained.
- **Tactical Jump**: Warps to the target location. Aircraft is invulnerable while warping.
- **Enable Silent Mode**: Activates Silence Mode and uses Aurora to reduce the cooldowns of nearby units' abilities.

### Thor (`Thor`)
*AllRandom:Basic General* · 400 HP · 1 armor

Heavy assault mech. Can alter between High Impact and Explosive Payloads. Can attack ground and air units.

- **Attack: ThorsHammer** (30 dmg (+20 vs Armored), every 1.93s, range 7)
- **Attack: 250mm Punisher Cannons** (24 dmg (+15 vs Massive), every 2s, range 10)
- **Attack: JavelinMissileLaunchers** (6 dmg (+6 vs Light) splash, every 2.4s, range 10)
- **Emergency Repair**: Regenerates 20 life per second. Thor cannot move or attack until fully repaired or 20.06 seconds have passed.
- **250mm Strike Cannons**: Stuns target unit. Deals 200 damage over 6 seconds.
- **330mm Barrage Cannons**: Stuns all enemies in a small area. Deals 250 damage over 3 seconds in a larger area.
- **Explosive Payload**: The Thor is equipped with a Javelin missile launcher. The Javelin missile deals splash damage and additional damage to light armored units.
- **Morphs into:** Mengsk Blackhammer (`ThorMengsk`), Blackhammer (`MengskThor`), Odin (`Odin`)

### Titanic Warp Prism (`WarpPrismGiant`)
*AllRandom:Support MorphFrom:WarpPrism* · 1000 HP · 1000 shields · 2 armor

Heavy duty Warp Prism powered by a pure Solarite reactor.

- **Warp in Corsair**: Air-superiority fighter. Can use Disruption Web to prevent enemy ground units and structures from attacking. Can attack air units.
- **Immortal**: Assault strider. Can use Barrier to absorb damage. Can attack ground units.
- **Warp in Energizer**: Robotic support unit. Can use Chrono Beam and Phasing Mode. Can be upgraded to use Reclamation. Can attack ground and air units.
- **Warp In Reaver**

### Tornado (`Tornado`)
*General MorphFrom:Cyclone* · 120 HP · 1 armor · Armored Mechanical

Mobile vehicle unit. Uses target locking to attack while moving. Can attack ground and air units

- **Attack: Typhoon Missile Cannon** (22 dmg (+3 vs Light), every 0.83s, range 6)
- **Scan Move**: Orders selected units to move to the target area or follow the target unit. Scan-moving units will not engage enemies.
- **Tornado Missile**: Fires 15 missiles at the target unit. Each missile deals 2 damage.
- **Heated Missile Pod** *(passive)*: The Cyclone increases its attack speed as it kills enemies. Stage 1: 3 kills ?% Stage 2: 7 kills ?% Stage 3: 12 kills ?% Stage 4: 18 kills ?%, damage 1 increased Stage 5: 26 kills ?%, damage 2 increased Stage 6: 36 kills ?%, damage 3 increased

### Torrasque (`HotSTorrasque`)
*AllRandom:Upgrade General* · 500 HP · 1 armor

Heavy assault beast. Has an area-damage cleave attack. When killed, can be revived. Can attack ground units.

- **Attack: KaiserBlades** (15 dmg (+20 vs Armored) splash, every 0.861s, range 1)
- **Frenzied** *(passive)*: Immune to snare and stun effects.
- **Burrow Charge**: The Ultralisk burrows and charges towards enemy units. When it emerges from the ground, it pushes all surrounding units and stuns them for 2 seconds. Pushed units take 50 damage.
- **Reincarnation** *(passive)*: When the Ultralisk dies, it can be resurrected. Cooldown time: 60

### Toxic Abomination (`InfestedAbominationPoison`)
*AllRandom:Upgrade General MorphFrom:InfestedAbomination* · 290 HP · 2 armor · Armored Biological

Powerful unit with strong attack power and resilience. Ground unit attack enabled

- **Attack: Fungus Crusher** (20 dmg (+20 vs Armored), every 1.2s, range 1.5)
- **Towering** *(passive)*: Aberrations can walk over smaller units.
- **Incubate Banelings** *(passive)*: Aberrations spawn 2 Banelings when killed.
- **Rapid Regeneration** *(passive)*: This unit regenerates health very quickly while cloaked.
- **Toxic Cloud** *(passive)*: Nearby enemy ground units take ? damage per second.

### Toxic Creep Tumor (`CreepTumorBurrowed22`)
*AllRandom:Building General* · 50 HP · Armored Biological Structure

Generates Creep from the ground. The Creep nourishes surrounding Zerg structures. Additional effect: Increases movement speed of Zerg units on Creep

- **Creep Generator** *(passive)*: Automatically produces creep to feed nearby Zerg structures. Bonus: Zerg move faster on creep.
- **Building Move 3 Tile Limit** *(passive)*: This building can move 3 spaces with building movement functionality.

### Trusty (`SpacePrisoner`)
*AllRandom:Upgrade* · 55 HP

Captive Terran. Incarcerated for life aboard the Moros.

- **Attack: Fist** (10 dmg, every 1.2s, range 0.1)

### Tychus SCV (`TychusSCV`)
*AllRandom:Worker MorphFrom:SCV* · 45 HP

Basic worker unit. Can gather resources, build Terran structures, and repair. Can attack ground units.

- **Attack: FusionCutter** (5 dmg, every 1.5s, range 0.1)
- **MapObjectInteract**
- **Wake Up!**: This worker is taking a nap. How lazy!
- **Bug Fix Button**: Fixes issues related to unresponsive building abilities.
- **Build Command Center**: Primary structure. Used to receive gathered resources. Can use the Lift Off ability. Enables: - SCVs
- **Build Gunslingers' Hideout**: Contains gear upgrades for the Guns: Tychus, Crooked Sam, and Sirius. Enables: - Crooked Sam from Joeyray's Bar - Sirius from Joeyray's Bar
- **Build Engineering Bay**: Contains upgrades for Tychus, his Outlaws, and the Odin. Enables: - Auto-Turrets from SCVs
- **Build Joeyray's Bar**: A hideout for premier Outlaws. Enables: - Recruit Outlaw - Revive Outlaw
- **Build Fixers' Safehouse**: Contains gear upgrades for the Fixers: Vega, Nux, and Lt. Nikara. Enables: - Vega from Joeyray's Bar - Nux from Joeyray's Bar - Lt. Nikara from Joeyray's Bar
- **Build Auto-Turret**: Automated defensive structure. Auto-Turrets can be salvaged. Can attack ground and air units. Detector
- **Build Muscle Armory**: Contains gear upgrades for the Muscle: Blaze, Cannonball, and Rattlesnake. Enables: - Blaze from Joeyray's Bar - Cannonball from Joeyray's Bar - Rattlesnake from Joeyray's Bar
- **Build Medivac Platform**: Transport platform. Can instantly transport Tychus' combat units in the target area to a targeted location, healing and cloaking them on drop-off.
- **SupplyDepot**: Defensive structure. The supply depot can be lowered underground so that units can pass through. Build restriction: Must have less than 8 supply depots

### Ultralisk (`Ultralisk`)
*AllRandom:Basic General* · 500 HP · 1 armor

Heavy assault beast. Has an area-damage attack. Can use the Burrow Charge ability. Can attack ground units.

- **Attack: KaiserBlades** (15 dmg (+20 vs Armored) splash, every 0.861s, range 1)
- **Attack: Ram** (75 dmg, every 1.6665s, range 1)
- **Burrow Charge**: The Ultralisk burrows and charges towards enemy units. When it emerges from the ground, it pushes all surrounding units and stuns them for 2 seconds. Pushed units take 50 damage.
- **Tissue Assimilation** *(needs upgrade)*: Gains life equal to 40% of all damage dealt from normal attacks.
- **Frenzied** *(passive)*: Immune to snare and stun effects.
- **Morph Ultralisk to Noxious**
- **Morph Ultralisk to Torrasque**
- **Morphs into:** Wild Ultralisk (`PrimalUltralisk`), Pygalisk (`Pygalisk`), Noxious (`HotSNoxious`), Torrasque (`HotSTorrasque`), Primal Ultralisk (`DehakaUltraliskLevel2`), Mecha Ultralisk (`UltraliskStetmann`), Omegalisk (`Omegalisk`)

### UtilityBot (`UtilityBot`)
*AllRandom:Upgrade* · 100 HP

- **Attack: Grenade** (every 1.5s)

### Valor of Vardona (`MengskBC`)
*AllRandom:AirUpgrade MorphFrom:Battlecruiser* · 550 HP · 3 armor

Powerful warship. Part of Davis's elite guard. Can attack ground and air units.

- **Attack: ATS Laser Battery** (9 dmg, every 0.3s, range 6)
- **Attack: ATA Laser Battery** (6 dmg, every 0.3s, range 6)
- **YamatoGun**: Blasts a target with a devastating plasma cannon, causing 240 damage.
- **Missile Pods**: Missile Pods deal 30 (+? vs. light) damage to air units in target area.
- **Defensive Matrix**: Surrounds the Battlecruiser with a shield that can absorb ? damage. Ability can only be used once every 20 seconds.

### Vanguard (`ImmortalTaldarim`)
*AllRandom:Advanced General MorphFrom:Immortal MorphFrom:ImmortalAiur MorphFrom:ImmortalShakuras MorphFrom:ImmortalTaldarim* · 200 HP · 100 shields · 1 armor

Assault Strider. Attacks deal damage in an area around target enemy unit. Can attack ground units.

- **Attack: Scatter Cannon** (8 dmg (+7 vs Armored), every 3.75s, range 6)
- **Attack: Phase Disruptors** (20 dmg (+30 vs Armored), every 1.45s, range 6)
- **Scatter Cannon** *(passive)*: Attacks deal damage to target enemy ground unit and other enemy ground units near it. Damages enemy ground units only.
- **Morphs into:** Aiur Immortal (`ImmortalAiur`), Annihilator (`ImmortalShakuras`), Vanguard (`ImmortalTaldarim`), Xel'Naga Enforcer (`ZeratulImmortal`)

### Viking (`VikingAssault`)
*General* · 135 HP

Durable support unit. Can switch into Fighter Mode to attack air units. Can attack ground units.

- **Attack: TwinGatlingCannon** (12 dmg (+8 vs Mechanical), every 1s, range 6)
- **Ignite Afterburners**: Increases this unit's movement speed by 100% for 8 seconds.

### Viking (`VikingFighter`)
*AllRandom:AirBasic* · 135 HP

Durable support flyer. Loaded with strong anti-capital air missiles. Can switch into Assault Mode to attack ground units. Can attack air units.

- **Attack: LanzerTorpedoes** (10 dmg (+4 vs Armored) splash, every 2s, range 9)
- **Ignite Afterburners**: Increases this unit's movement speed by 100% for 8 seconds.
- **Morphs into:** Hel's Angel (`HelsAngelFighter`), Sky Fury (`MengskVikingFighter`), Mengsk Sky Fury (`VikingMengskFighter`), Deimos Viking (`HHVikingFighter`)

### VikingMengskAssault (`VikingMengskAssault`)
*General* · 230 HP

Durable support unit. Can switch into Fighter Mode to attack air units. Can attack ground units.

- **Fighter Mode**: Transforms the Sky Fury to Fighter Mode. In this mode Sky Furies fly, but they can only attack air targets.
- **Royal Guard of the Dominion** *(passive)*
- **Might of the Empire** *(passive)*: Royal Guards increase Imperial Support based on their supply cost and Rank. Each point of Imperial Support generates 1 Imperial Mandate every 240 seconds. This unit is increasing Imperial Support by ?.

### Vile Roach (`RoachVile`)
*AllRandom:Upgrade MorphFrom:Roach* · 160 HP · 1 armor

Assault unit. Regenerates life quickly while burrowed. Attacks debilitate the target, slowing its attack and movement speeds. Can attack ground units.

- **Attack: Acid Saliva** (16 dmg, every 2s, range 4)
- **Vile Strain** *(passive)*: Attacks debilitate targets, slowing attack and movement speeds by 75%. Heroic units are slowed by 20%. The Roach regenerates life very quickly while burrowed.
- **Exoskeleton Shell** *(passive)*: Damage taken by this unit is fixed to a maximum of 12. Does not apply if the enemy unit is not a zealot in game settings.
- **Morph to Ravager**: Ranged artillery. Can use Corrosive Bile. Can attack ground units.
- **Evolve to Brutalisk**: Evolve into a Brutalisk.

### Viper Mutalisk (`MutaliskViper`)
*AllRandom:AirBasic MorphFrom:Mutalisk* · 120 HP

Air unit. Bounces its shot to strike multiple targets. Can morph into a Viper. Can attack ground and air units.

- **Attack: Glave Wurm** (9 dmg, every 1.5246s, range 3)
- **Stukov Infested Wild Mutation**: Mutalisk gains +? maximum life and 200% increased attack speed for 15 seconds.
- **Abduct**: Pulls target unit to the Viper. Enemy is stunned for 6 second,seconds.
- **Morphs into:** Viper (`Viper`)

### Void Templar (`ZeratulDarkTemplar`)
*AllRandom:Advanced General MorphFrom:DarkTemplar MorphFrom:DarkTemplarAiur MorphFrom:DarkTemplarShakuras MorphFrom:DarkTemplarTaldarim* · 80 HP · 320 shields · 1 armor

- **Attack: Warp Blades** (60 dmg, every 1.21s, range 0.1)
- **Blink**: Allows the Void Templar to teleport to a nearby target location.
- **Back to the Shadows** *(needs upgrade)*: When this unit takes fatal damage, it retreats to the Void and regenerates its health and shields over 10 seconds. Cannot occur more than once every 180 seconds.
- **Deep Shadow Blink**: Teleport to a nearby target location and become undetectable for 5 seconds. Movement speed increased by 50% and can attack air and ground units for the duration.
- **PermanentlyCloaked** *(passive)*: This unit is permanently cloaked.

### VoidRay (`VoidRay`)
*AllRandom:AirBasic General* · 150 HP · 100 shields

Surgical strike craft. Deals increased damage with prolonged attacks. Can attack ground and air units.

- **Attack: Void Ray Swarm** (6 dmg (+4 vs Armored), every 0.5s, range 6)
- **Attack: PrismaticBeam** (6 dmg (+4 vs Armored), every 0.5s, range 7)
- **Attack: Prismatic Beam** (7 dmg (+4 vs Armored), every 0.5s, range 6)
- **Prismatic Allignment**: Realigns the Void Ray's Prismatic Beam to gain +6 damage vs. armored units for 20 seconds. Movement speed reduced by 25% while active.
- **PrismaticBeam** *(passive)*: The Void Ray's damage output increases the longer the Void Ray remains on a single target. Deals 20% more damage to Massive units.
- **Morphs into:** Aiur VoidRay (`VoidRayAiur`), Shakuras VoidRay (`VoidRayShakuras`), Destroyer (`VoidRayTaldarim`)

### Vulture (`Vulture`)
*AllRandom:Basic General* · 75 HP · 1 armor

Fast skirmish unit. Can use the Spider Mine ability. Can attack ground units.

- **Attack: Fragmentation Grenade** (10 dmg (+15 vs Light), every 1.694s, range 6)
- **Deploy Spider Mine**: Spider Mines pursue enemy units that come in range, and detonate for heavy area damage. Buried Spider Mines can only be seen by enemy Detectors.
- **Ignite Afterburners**: Increases this unit's movement speed by 100% for 8 seconds.
- **Morphs into:** Elite Vulture (`MercVulture`)

### War Pig (`WarPig`)
*AllRandom:Basic MorphFrom:Marine* · 65 HP

General-purpose infantry. Can attack ground and air units.

- **Attack: Gauss Rifle** (12 dmg, every 0.8608s)
- **Stimpack**: Injects the unit with powerful stimulants that greatly increase attack and movement speeds for 15.0 seconds. Injures the unit for 10 of the unit's life.
- **Combat Shield** *(passive)*: Increases Marine life by 10.

### War Prism (`WarpPrismTaldarim`)
*AllRandom:Support General MorphFrom:WarpPrism* · 100 HP · 100 shields

Flying transport. Can load and unload units. Can also deploy to create a power field. Can attack ground and air units.

- **Attack: Phase Blaster** (10 dmg, every 2s, range 7)
- **Phasing Mode**: Transforms the War Prism to Phasing Mode and generates a power radius similar to that of a Pylon. The War Prism cannot move or attack in this mode.
- **War Configuration** *(passive)*: Increases the War Prism's transformation speed and power radius. Allows the War Prism to attack ground and air units while in Transport Mode.
- **Warp In Supplicant**: Short range warrior. Sacrifices itself to heal Alarak when he is near death. Supplicants are warped in two at a time. Can attack ground units.
- **Warp In Vanguard**: Assault Strider. Attacks deal damage in an area around target enemy unit. Can attack ground units.
- **WarpPrismLoad**: It transports units into the Spectral Field of the Dimensional Specter. * Transport conditions - No special trait: Hero, Structure - Race: Protoss - Max cargo space: 12
- **Warp In Dark Archon**: Powerful attack caster. Can Confuse and Mind Control enemies. Can attack ground and air units.
- **Blood Hunter Summon**: Blood Hunter
- **Warp In Wrathwalker**: Battle strider with a powerful single target attack. Can walk up and down cliffs. Can attack ground units.

### Warden Support Alpha (`RoguePurifierSupportDroneA`)
*AllRandom:Upgrade General* · 100 HP · 50 shields

A support drone programmed to accompany a Warden and provide additional firepower.

- **Attack: Electrostatic Charge** (75 dmg, every 0.7s, range 8)

### Warden Support Beta (`RoguePurifierSupportDroneC`)
*General* · 50 HP · 250 shields · Light Mechanical

This is a support airship programmed to accompany the Overseer and provide additional firepower.

- **Attack: Electrostatic Charge** (16 dmg, every 0.6s, range 1)

### Warhound (`WarHound`)
*AllRandom:Basic General* · 280 HP · 4 armor

Anti-vehicle mech. Haywire missiles do bonus damage to mechanical units. Can attack ground units.

- **Attack: Railgun** (23 dmg, every 1.3s, range 7)
- **FireSuppressionSystems** *(passive)*: Health automatically regenerates up to 50% of maximum health.
- **Morphs into:** Crane Robot (`CraneRobot`)

### Widow Mine (`WidowMine`)
*AllRandom:Basic General* · 90 HP

Robotic mine. Launches missiles at nearby enemy units while burrowed. Attacks deal splash damage in a small area around the target. Widow Mine is revealed when Sentinel Missile is on cooldown. Can attack ground and air units.

- **Sentinel Missiles** *(passive)*: Attacks air and ground units in proximity dealing 125 (+35 vs. shields) damage to their primary target and 40 (+40 vs. shields) splash damage to units nearby. This unit is revealed while reloading. Cooldown: 40 seconds.
- **Activate Mine**: Burrows the Widow Mine and readies its weapon. Cannot move while activated.
- **Self-Destruction**: After 1.5 seconds, it randomly explodes in a circle, cross, or diagonal shape.
- **Spider Mine Passive** *(passive)*: When a Burrowed Widow Mine is not in hiding, its reload time becomes faster.
- **Morphs into:** HH Spider Mine (`HHWidowMine`), Shredder (`Shredder`)

### Wild Guardian (`PrimalFlyer`)
*AllRandom:AirBasic* · 150 HP

Long-range anti-ground flyer. Has a weak anti-air attack. Can attack ground and air units.

- **Attack: Acid Spores** (15 dmg (+25 vs Armored), every 3s, range 9)
- **Attack: Acid Spores (Air)** (10 dmg, every 2s, range 6)
- **Stukov Infested Wild Mutation**: Mutalisk gains +? maximum life and 200% increased attack speed for 15 seconds.

### Wild Hydralisk (`PrimalHydralisk`)
*AllRandom:Upgrade General MorphFrom:Hydralisk* · 80 HP

Ranged attacker. Can attack ground units.

- **Attack: Needle Spines** (12 dmg, every 0.83s)
- **Lunge**: The Hydralisk Lunges forward, greatly increasing it's movement speed for a short time.
- **Distributed Spinebone** *(passive)*: Normal attacks hit 3 enemies simultaneously.

### Wild Mutalisk (`PrimalMutalisk`)
*AllRandom:AirBasic* · 120 HP

Air unit. Bounces its shot to strike multiple targets. Can attack ground and air units.

- **Attack: Glave Wurm** (9 dmg (+9 vs Armored, +9 vs Massive), every 1.5246s, range 3)
- **Attack: Glave Wurm** (9 dmg, every 1.5246s, range 3)
- **Stukov Infested Wild Mutation**: Mutalisk gains +? maximum life and 200% increased attack speed for 15 seconds.
- **Morphs into:** Wild Guardian (`PrimalFlyer`)

### Wild Roach (`PrimalRoach`)
*AllRandom:Upgrade General* · 165 HP · 1 armor

Assault unit. Can attack ground units.

- **Attack: Acid Saliva** (18 dmg (+8 vs Light), every 2s, range 0.5)
- **Spine Barrage**: Releases spines that deal 8 damage to nearby enemy ground and air units.

### Wild Terrorzor (`Terrorzor`)
*AllRandom:Special General MorphFrom:PrimalUltralisk* · 1500 HP · 3 armor

A massive and wild primal creature. Capable of powerful attacks that strike many targets at once.

- **Attack: Chomp** (12 dmg (+8 vs Armored) splash, range 0.5)
- **Attack: Spike Burst** (6 dmg, every 1.75s)
- **Frenzy**: Increases defense for 15 seconds, also adding the use of thorn weapons. Enemies hit by the thorn weapons will experience a significant movement speed reduction.

### Wild Ultralisk (`PrimalUltralisk`)
*AllRandom:Basic General* · 650 HP · 3 armor

Durable melee unit. Can attack ground units.

- **Attack: KaiserBlades** (15 dmg (+20 vs Armored) splash, every 0.861s, range 1)
- **Frenzied** *(passive)*: Immune to snare and stun effects.
- **Swipe**: Deals 50 damage in a forward arc.
- **Morphs into:** Wild Terrorzor (`Terrorzor`), Brakk (`Brakk`)

### Wild Zergling (`PrimalZergling`)
*AllRandom:Upgrade General* · 65 HP

Fast melee creature. Can attack ground units.

- **Attack: Claws** (8 dmg, every 0.696s, range 0.1)
- **Stunning Blow**: Stuns the target enemy unit for 1.5 seconds.
- **Morphs into:** Ravasaur (`Ravasaur`)

### Winged Nightmare (`MengskWraith`)
*AllRandom:AirUpgrade* · 160 HP · 1 armor

Highly mobile flying unit. Excellent at surgical strikes. Can attack ground and air units.

- **Attack: Gemini Missiles** (8 dmg (+5 vs Armored), every 1.25s)
- **Attack: Burst Lasers** (10 dmg, every 1.694s)
- **Cloak**: Cloaks the unit, preventing enemy units from seeing or attacking it. A cloaked unit will only be revealed by detectors or effects. Drains ? energy per second.
- **Pulse Amplifier** *(passive)*: Increases the damage of Gemini Missiles by 100% and Burst Lasers by 100% while the Wraith is moving.

### Wraith (`Wraith`)
*AllRandom:AirBasic General* · 140 HP

Highly mobile flying unit. Excellent at surgical strikes. Can attack ground and air units.

- **Attack: Gemini Missiles** (5 dmg (+5 vs Armored), every 1.25s)
- **Attack: Burst Lasers** (10 dmg (+15 vs Armored), every 1.25s)
- **Cloak**: Cloaks the unit, preventing enemy units from seeing or attacking it. A cloaked unit will only be revealed by detectors or effects. Drains ? energy per second.
- **Decloak**: Decloaks the selected unit, making it visible to enemies.
- **Morphs into:** Winged Nightmare (`MengskWraith`), Asteria Wraith (`HHWraith`), Infested Wraith (`SIWraith`)

### Wrathwalker (`ColossusTaldarim`)
*AllRandom:Upgrade General MorphFrom:Colossus MorphFrom:ColossusPurifier MorphFrom:ColossusTaldarim* · 200 HP · 150 shields · 1 armor

Battle strider with a powerful single target attack. Can walk up and down cliffs. Can attack ground units.

- **Attack: Charged Blast** (100 dmg (+75 vs Structure), every 3s, range 11)
- **Attack: ThermalLances** (15 dmg (+5 vs Light), every 2.2s, range 6)
- **CliffWalk** *(passive)*: This unit can walk up and down cliffs.
- **Charged Blast** *(passive)*: Attacks a single unit or structure for heavy damage. Can attack while moving. Deals bonus damage to structures.
- **Overcharge Explosion**: Fires a powerful energy burst at the target unit, dealing 125 damage to the target and up to two surrounding enemies.
- **Morphs into:** Purifier Colossus (`ColossusPurifier`), Wrathwalker (`ColossusTaldarim`), Stone Zealot (`StoneZealot`), Xel'Naga Colossus (`ZeratulColossus`)

### Xel'Naga Abrogator (`ZeratulDisruptor`)
*AllRandom:Upgrade General MorphFrom:Disruptor* · 200 HP · 200 shields · 1 armor

- **Attack: Purification Nova** (75 dmg, every 25s, range 10)
- **Purification Nova**: Fires an energy orb. The orb explodes after 3 seconds or upon contact with an enemy unit, dealing 75 splash damage to surrounding ground units and structures, and stuns them for 1.5 seconds, dealing additional 75 damage.

### Xel'Naga Ambusher (`ZeratulStalker`)
*AllRandom:Upgrade MorphFrom:Stalker MorphFrom:StalkerPurifier MorphFrom:StalkerShakuras* · 100 HP · 100 shields · 1 armor

- **Attack: Particle Disruptors** (28 dmg (+10 vs Armored), every 1.44s, range 6)
- **Predictive Blink**: Teleports this unit to a nearby target location.
- **Predictive Blink** *(passive)*: Allows this unit to teleport to a nearby target location. Xel'Naga Ambushers will automatically teleport to safety once their hulls have been breached.
- **Vengeance of the Void** *(passive)*: Blinking leaves behind a Void Apparition that attacks once for 228.57% of the unit's weapon damage. Cannot occur more than once every 8 seconds.
- **Phase Battery** *(passive)*: This unit can now store up to ? charges of Predictive Blink and regains a charge every 8 seconds.

### Xel'Naga Arbiter (`ZeratulJudge`)
*General MorphFrom:HighTemplar MorphFrom:HighTemplarTaldarim* · 40 HP · 40 shields · Light Biological Psionic

- **Attack: Psionic Explosion** (9 dmg, every 1.754s, range 7)
- **Judgment**: Strikes the target location with lightning, dealing 50 damage at the center and stunning surrounding units for 5.00 seconds.

### Xel'Naga Archon (`ZeratulDarkArchon`)
*AllRandom:Upgrade General MorphFrom:Archon* · 10 HP · 450 shields

Powerful attack caster. Can Mind Control and Maelstorm enemies. Can attack ground and air units.

- **Attack: Maelstrom** (35 dmg (+10 vs Biological) splash, every 1.754s, range 3)
- **Attack: Chaotic Torrent** (18 dmg splash, every 1.754s, range 3)
- **Mind Control**: Takes control of a target enemy unit. The controlled unit's health and shields are fully restored and will explode after 120 seconds. Hero units are immune
- **Maelstrom**: Temporarily stuns all enemy units within range for 16 seconds.

### Xel'Naga Colossus (`ZeratulColossus`)
*AllRandom:Upgrade General MorphFrom:Colossus MorphFrom:ColossusPurifier MorphFrom:ColossusTaldarim* · 200 HP · 150 shields · 1 armor · Armored Mechanical Massive

- **Attack: Thermal Beam** (17 dmg, every 1.65s, range 6)
- **CliffWalk** *(passive)*: This unit can walk up and down cliffs.
- **Time Warp** *(passive)*: When attacking, weakens enemy units, reducing their attack speed by 25% and movement speed by 25%.

### Xel'Naga Enforcer (`ZeratulImmortal`)
*AllRandom:Advanced General MorphFrom:Immortal MorphFrom:ImmortalAiur MorphFrom:ImmortalShakuras MorphFrom:ImmortalTaldarim* · 300 HP · 100 shields · 1 armor

- **Attack: Phase Disruptors** (20 dmg (+30 vs Armored), every 1.45s)
- **Attack: Annihilation Cannon** (40 dmg (+60 vs Armored) splash, every 2.18s, range 11)
- **Barrier**: Absorbs up to 100 damage. Lasts for 10 seconds.
- **Force Cannon** *(needs upgrade)*: Allows this unit's anti-air weapon to knock back enemy air units, dealing 25% of its damage to units caught in the path of the blast.

### Xel'Naga Void Array (`ZeratulWarpPrism`)
*AllRandom:Support General MorphFrom:ProtossFrigate* · 200 HP · 200 shields

- **Wormhole Mode**: Transforms the Xel'Naga Void Array to Wormhole Mode, allowing it to transfer units between Xel'Naga Void Arrays. The unit cannot move in this mode.
- **Select Wormhole Exit**: Selects the Void Array currently in Auto-Unload mode.

### Xel'Naga Watcher (`ZeratulObserver`)
*AllRandom:AirUpgrade MorphFrom:Observer* · 40 HP · 20 shields

Flying spy. Cloak renders the unit invisible to enemies without detection. Detector

- **Permanently Cloaked** *(passive)*: The Xel'Naga Watcher is permanently cloaked.
- **Surveillance Mode**: The Xel'Naga Observer enters Surveillance Mode. Its vision increases by -1098.50%, but it cannot move. * In Surveillance Mode, it applies the following debuffs to nearby enemy units. - Movement Speed reduced by ?% - Damage dealt reduced by ?

### Zealot (`Zealot`)
*AllRandom:Basic General* · 100 HP · 50 shields · 1 armor

Powerful melee warrior. Can use Charge. Can attack ground units.

- **Attack: PsiBlades** (8 dmg, every 1.2s, range 0.1)
- **Charge**: Allows Zealots to intercept nearby enemies, dealing 8 damage to the charged target. Also increases the movement speed of Zealots. Ability can only be used once every 10 seconds.
- **Morphs into:** Prisoner Zealot (`PrisonZealot`), PreserverA (`PreserverA`), Giant Zealot (`ZealotGiant`), Sentinel (`ZealotPurifier`), Aiur Zealot (`ZealotAiur`), Supplicant (`Supplicant`), Centurion (`ZealotShakuras`)

## Morph variants (only reachable by morphing another unit) (16)

### Aiur High Templar (`HighArchonTemplar`)
*MorphFrom:HighTemplar* · 40 HP · 40 shields

- **Attack: Psionic Explosion** (9 dmg, every 1.754s, range 7)
- **PsiStorm**: Creates a Psionic Energy Storm lasting 4 seconds seconds, dealing up to 80 damage to all enemy units in the target area. No damage is dealt to allied units. Enemy units damaged by the storm experience a significant movement speed reduction.
- **Morphs into:** Xel'Naga Arbiter (`ZeratulJudge`)

### Aiur Sentry (`SentryAiur`)
*MorphFrom:Sentry* · 40 HP · 40 shields · 1 armor

Aiur Faction Robotic support unit. Can use Double Shield Recharge and Guardian Shield. Can attack ground and air units.

- **Attack: DisruptionBeam** (6 dmg, every 1s, range 6)
- **Shield Generator**: Generates an aura with a radius of 4 that increases the shield armor of allied units within it by 5. This lasts for 15 seconds.
- **Double Shield Recharge**: Restores the shields of two allied Protoss units. Consumes ? energy per second to restore 18 shield.
- **ForceField**: Barrier that lasts 15 seconds and impedes movement of ground units.
- **Shield Recharge**: Restores the shields of allied Protoss units. Consumes ? energy per second to restore 18 shield.
- **ZealotHallucination**: Powerful melee warrior. Can attack ground units.
- **Summon Oracle Hallucination**: This hallucinated copy functions like the original unit, but it cannot use active abilities, cannot deal damage, and dies more easily. Hallucinations last 60 seconds before they disappear.
- **Summon 2 Adept Hallucinations**: This hallucinated copy functions like the original unit, but it cannot use active abilities, cannot deal damage, and dies more easily. Hallucinations last 60 seconds before they disappear.
- **Summon Disruptor Hallucination**: This hallucinated copy functions like the original unit, but it cannot use active abilities, cannot deal damage, and dies more easily. Hallucinations last 60 seconds before they disappear.

### Elite Science Vessel (`ScienceVesselElite`)
*MorphFrom:ScienceVessel* · 200 HP · 1 armor · Light Mechanical Psionic

This is an aerial support unit. It can use Radiation and Nano Repair. Detector

- **Irradiate**: Deals ? damage over 25 seconds to enemy biological units and nearby enemy biological units.
- **Nano Repair**: Heals allied mechanical units. Consumes ? energy per second to restore 4 health * Healing Tier (can stack if tiers are different) - See Discord for details
- **Defensive Matrix**: Surrounds the target with a shield that absorbs up to 300 damage. The shield lasts for 20 seconds.

### Giant Abomination (`InfestedAbominationGiant`)
*MorphFrom:InfestedAbomination* · 400 HP · 2 armor · Armored Biological Massive

Powerful unit with strong attack power and resilience. Ground unit attack enabled

- **Attack: Fungus Crusher** (50 dmg (+40 vs Armored), every 1.2s, range 1.5)
- **Towering** *(passive)*: Aberrations can walk over smaller units.
- **Rapid Regeneration** *(passive)*: This unit regenerates health very quickly while cloaked.

### Giant Aiur Zealot (`ZealotAiurGiant`)
*MorphFrom:ZealotGiant* · 160 HP · 100 shields · 1 armor · Armored Biological

A powerful melee warrior. Can use Charge and Whirlwind. Can attack ground units

- **Attack: Sunstone Reaper Blade** (23 dmg, every 1.2s, range 0.1)
- **Charge**: Allows Zealots to intercept nearby enemies, dealing 8 damage to the charged target. Also increases the movement speed of Zealots. Ability can only be used once every 10 seconds.

### Giant Sentinel (`ZealotPurifierGiant`)
*MorphFrom:ZealotGiant* · 160 HP · 100 shields · 1 armor · Armored Biological

A strong melee attacker. Can use Charge and Rebuild when upgraded. Can attack ground units

- **Attack: Psionic Blade** (8 dmg, every 1.2s, range 0.1)
- **Charge**: Allows Zealots to intercept nearby enemies, dealing 8 damage to the charged target. Also increases the movement speed of Zealots. Ability can only be used once every 10 seconds.

### Hel's Angel (`HelsAngelFighter`)
*MorphFrom:VikingFighter* · 180 HP

Durable support flyer. Loaded with strong anti-capital air missiles. Can switch into Assault Mode to attack ground units. Can attack air units.

- **Attack: Lanzer Torpedoes** (14 dmg (+6 vs Armored) splash, every 2s, range 9)

### Infested HERC (`InfestedHERC`)
*MorphFrom:HERC* · 250 HP · 1 armor · Armored Biological

Frontline infantry. Can use a hook. Ground unit attack enabled

- **Attack: H1 Flash Welder** (25 dmg splash, every 1.6s, range 2)
- **Chemical Treatment** *(passive)*: Provides HERCs with immunity to acid explosions.
- **Combat Drugs** *(passive)*: Heals rapidly outside of combat.
- **Shredder Bullet** *(passive)*: The weapon deals splash damage.
- **Grapple**: The HERC quickly moves to the target location. There is a ?% chance to stun enemy units at the target location.

### Kaliosaur (`RavasaurAdvanced`)
*MorphFrom:Ravasaur* · 200 HP · 1 armor · Armored Biological

It is a ranged attack unit. It fires large acidic chunks from a long distance. Can attack ground and air units

- **Attack: Volatile Spike** (18 dmg, every 3s, range 8)
- **Point Strike** *(passive)*: Can attack the unit's location. When commanding an attack at a specific point, it will continuously attack that point.

### Mini Nullifier (`NullifierSmall`)
*MorphFrom:SentryMini* · 40 HP · 40 shields · 1 armor · Light Mechanical Psionic

Robotic support unit. Can recharge shields and use a guardian shield. Can attack ground and air units

- **Attack: DisruptionBeam** (6 dmg, every 1s, range 6)
- **Force Field**: Creates a barrier for 15 seconds that impedes the movement of ground units. The barrier breaks when colliding with massive units.
- **Shield Generator**: Generates an aura with a radius of 4 that increases the shield armor of allied units within it by 5. This lasts for 15 seconds.
- **Shield Recharge**: Restores the shields of allied Protoss units. Consumes ? energy per second to restore 18 shield.
- **ZealotHallucination**: Powerful melee warrior. Can attack ground units.
- **Summon Oracle Hallucination**: This hallucinated copy functions like the original unit, but it cannot use active abilities, cannot deal damage, and dies more easily. Hallucinations last 60 seconds before they disappear.
- **Summon 2 Adept Hallucinations**: This hallucinated copy functions like the original unit, but it cannot use active abilities, cannot deal damage, and dies more easily. Hallucinations last 60 seconds before they disappear.
- **Summon Disruptor Hallucination**: This hallucinated copy functions like the original unit, but it cannot use active abilities, cannot deal damage, and dies more easily. Hallucinations last 60 seconds before they disappear.

### Miomination (`InfestedAbominationMix`)
*MorphFrom:InfestedAbomination* · 320 HP · 2 armor · Armored Biological Massive

Powerful unit with strong attack power and resilience. Ground unit attack enabled

- **Attack: Fungus Crusher** (16 dmg (+16 vs Armored), every 1.2s, range 1)
- **Rapid Regeneration** *(passive)*: This unit regenerates health very quickly while cloaked.
- **Incubate Banelings** *(passive)*: Aberrations spawn 2 Banelings when killed.
- **Composite** *(passive)*: Reduces movement speed and increases damage taken by nearby enemy units.
- **Towering** *(passive)*: Aberrations can walk over smaller units.

### Naktul (`BroodMother`)
*MorphFrom:QueenCoop* · 250 HP · 2 armor

A highly evolved Queen with the ability to control entire broods.

- **Attack: Talons** (6 dmg, every 1s, range 3)
- **Attack: Acid Spines** (11 dmg, every 1s, range 7)
- **BuildCreepTumor**: A creep generator. Creep feeds nearby Zerg structures. A Creep Tumor can spawn one additional Creep Tumor. Bonus: Zerg move faster on creep.
- **Self Heal**: Restores ? health to Naktul immediately.
- **Deep Tunnel**: The Queen tunnels deep underground and surfaces at target Zerg structure.

### Nullifier (`Nullifier`)
*MorphFrom:Sentry* · 40 HP · 40 shields · 1 armor · Light Mechanical Psionic

Robotic support unit. Can recharge shields and use a guardian shield. Can attack ground and air units

- **Attack: DisruptionBeam** (6 dmg, every 1s, range 6)
- **Force Field**: Creates a barrier for 15 seconds that impedes the movement of ground units. The barrier breaks when colliding with massive units.
- **Shield Generator**: Generates an aura with a radius of 4 that increases the shield armor of allied units within it by 5. This lasts for 15 seconds.
- **Shield Recharge**: Restores the shields of allied Protoss units. Consumes ? energy per second to restore 18 shield.
- **ZealotHallucination**: Powerful melee warrior. Can attack ground units.
- **Summon Oracle Hallucination**: This hallucinated copy functions like the original unit, but it cannot use active abilities, cannot deal damage, and dies more easily. Hallucinations last 60 seconds before they disappear.
- **Summon 2 Adept Hallucinations**: This hallucinated copy functions like the original unit, but it cannot use active abilities, cannot deal damage, and dies more easily. Hallucinations last 60 seconds before they disappear.
- **Summon Disruptor Hallucination**: This hallucinated copy functions like the original unit, but it cannot use active abilities, cannot deal damage, and dies more easily. Hallucinations last 60 seconds before they disappear.

### Poisonbat (`Poisonbat`)
*MorphFrom:Firebat* · 175 HP · 2 armor · Armored Biological

- **Attack: Bile Sprayer** (8 dmg (+4 vs Light), every 1.4s, range 2)
- **StimMarauder**: Injects the unit with powerful stimulants that greatly increase attack and movement speeds for 15.0 seconds. Injures the unit for 20 of the unit's life.
- **Poison** *(passive)*: The venom gunner's weapon causes any hit enemy to become poisoned.

### Sky Fury (`MengskVikingFighter`)
*MorphFrom:VikingFighter* · 180 HP · 1 armor

Durable support flyer. Loaded with strong anti-capital air missiles. Can switch to Assault Mode to attack ground units. Part of Davis's elite guard. Can attack air units.

- **Attack: Lanzer Torpedoes** (16 dmg (+6 vs Armored) splash, every 2s, range 9)
- **Ignite Afterburners**: Increases this unit's movement speed by 100% for 8 seconds.

### Xel'Naga Emerald (`XelNagaChargedCrystal`)
*MorphFrom:ZeratulXelNagaChargedCrystalCyan* · 100 HP · 50 shields · Light Psionic

Receptacles of the temple's mysterious energies.

- **Attack: Concussive Beam** (15 dmg, every 1s, range 6)
- **Judgment**: Strikes the target location with lightning, dealing 50 damage at the center and stunning surrounding units for 0.50 seconds.
