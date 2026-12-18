extends RefCounted
## Squad defense numbers: units, champions, turrets, effects, bugs and the round economy.
## Distances are in tiles, times in seconds, rates in attacks per second.

## Gacha: every round pays COINS. A coin rolls the basic gacha (a random bundle into every room,
## unseen until it lands) or is exchanged for a random number of chips. Chips roll the hero
## gachas or buy a specific troop for one room. Both carry over between rounds.
const COINS_PER_ROUND := 2
## Chips paid as each build phase opens, by round, like the original's growing gas stipend.
const CHIPS_PER_ROUND := [250, 300, 625, 650, 1160, 1190]
const START_COINS := 2
const EXCHANGE := [500, 1500] # chips one coin exchanges for, inclusive
const HERO_COST := [500, 1000] # chips for a hero roll, a great hero roll
## Chips for one troop bought for the room you are looking at.
const SHOP := {"guard": 120, "archer": 120, "flamer": 180, "medic": 180, "sapper": 220,
	"chemist": 200, "welder": 250, "mechanic": 300, "astronaut": 300, "bombardier": 350}
const START_SQUAD := [] # the original starts empty; round one is your first rolls
const BUILD_TIME := 60.0 # seconds to roll and place before a wave starts by itself
const HIVE_HP := 3000.0 # bugs that reach the hive stop and bite it; at 0 the run is lost
const HIVE_GUN := {"dmg": 45.0, "rate": 2.0, "range": 7.0, "splash": 1.2} # a splash cannon on the hive
const ARMY_RESETS := true # as in the original, every unit and placed turret is gone when a round ends
const MERGE := 0 # three of a kind at one rank become one of the next; 0 keeps every body
const ALIVE_CAP := 380 # spawning waits while this many bugs are alive
const ALLY_POWER := 1.3 # every squad and turret hit; at 1.25 the scripted player falls in round 4 now that bugs cannot push units
const RANK_MULT := 1.8 # hp and damage per rank above the first
const HP_GROWTH := 0.0 # bug hp per round; the original grows only the count
const SPAWN_GAP := 0.05 # between bugs inside a pack
const PACK := [30, 30, 40, 40, 40, 40] # bugs per pack, by round
const PACK_GAP := 6.4 # seconds between packs
const CHARGE_ROUND := 5 # from this round bugs run faster and lunge at the first unit they meet
const CHARGE_SPEED := 0.7
const LUNGE := {"range": 4.0, "speed": 2.4, "time": 0.45}
const FORMATION := 6.0 # a group no wider than this keeps its shape when sent past itself
const TURN := 17.4 # radians a second: units turn almost at once, as in classic RTS
## Wind-up before a hit by role; a move order during it cancels the attack (stutter step).
const WINDUP := {"melee": 0.12, "ranged": 0.1, "lob": 0.2}
const AGGRO := 1.7 # how close a squad body must be before a bug turns to fight it
const LEASH := 3.0 # an idle unit chases this far past its range
const SETTLE := 1.0 # an idle unit nudged less than this stays put instead of walking back
const SEPARATE := 0.5 # share of an overlap undone per tick: bodies ease apart over a few ticks
const PUSH_SPEED := 1.0 # a body is never pushed faster than this times its walking speed
const PACKING := 0.7 # how tightly a group that walked to one point fills the disc around it
const GIVE_UP := 0.6 # seconds without getting closer before a moving unit stops where it is

## kind: hp, dmg, rate, range, speed, r (body), role ("melee", "ranged", "lob", "cone", "heal"),
## ability: {name, cd, aim (needs a spot), ...}
const UNITS := {
	"guard": {"hp": 300.0, "dmg": 20.0, "rate": 1.0, "range": 0.3, "speed": 3.15, "r": 0.5, "role": "melee",
		"ability": {"name": "brace", "cd": 12.0, "aim": false, "time": 4.0, "cut": 0.7, "taunt": 2.5}},
	"archer": {"hp": 100.0, "dmg": 12.0, "rate": 1.0, "range": 5.5, "speed": 3.15, "r": 0.375, "role": "ranged",
		"ability": {"name": "volley", "cd": 9.0, "aim": true, "radius": 1.5, "dmg": 60.0, "reach": 7.0}},
	"flamer": {"hp": 150.0, "dmg": 14.0, "rate": 0.0, "range": 2.0, "speed": 3.15, "r": 0.45, "role": "cone",
		"ability": {"name": "napalm", "cd": 11.0, "aim": true, "radius": 1.4, "dps": 30.0, "time": 5.0, "reach": 4.0}},
	"medic": {"hp": 60.0, "dmg": 12.6, "rate": 0.0, "range": 4.0, "speed": 3.15, "r": 0.375, "role": "heal",
		"ability": {"name": "mend", "cd": 14.0, "aim": false, "radius": 3.0, "heal": 100.0}},
	"sapper": {"hp": 175.0, "dmg": 40.0, "rate": 0.47, "range": 7.0, "speed": 3.15, "r": 0.6, "role": "lob", "splash": 1.25,
		"ability": {"name": "charge", "cd": 10.0, "aim": true, "radius": 1.6, "dmg": 200.0, "reach": 6.0, "fuse": 1.2}},
	# Builders: a light gun, and an ability that sets down one turret that stands for `life` seconds.
	"chemist": {"hp": 110.0, "dmg": 7.0, "rate": 1.0, "range": 4.5, "speed": 3.15, "r": 0.4, "role": "ranged",
		"ability": {"name": "build", "turret": "glue", "cd": 20.0, "life": 15.0, "aim": true, "reach": 4.0}},
	"welder": {"hp": 140.0, "dmg": 7.0, "rate": 1.0, "range": 4.5, "speed": 3.15, "r": 0.4, "role": "ranged",
		"ability": {"name": "build", "turret": "flame", "cd": 20.0, "life": 15.0, "aim": true, "reach": 4.0}},
	"mechanic": {"hp": 120.0, "dmg": 7.0, "rate": 1.0, "range": 4.5, "speed": 3.15, "r": 0.4, "role": "ranged",
		"ability": {"name": "build", "turret": "lightning", "cd": 20.0, "life": 15.0, "aim": true, "reach": 4.0}},
	"astronaut": {"hp": 120.0, "dmg": 7.0, "rate": 1.0, "range": 4.5, "speed": 3.15, "r": 0.4, "role": "ranged",
		"ability": {"name": "build", "turret": "laser", "cd": 20.0, "life": 15.0, "aim": true, "reach": 4.0}},
	"bombardier": {"hp": 120.0, "dmg": 7.0, "rate": 1.0, "range": 4.5, "speed": 3.15, "r": 0.4, "role": "ranged",
		"ability": {"name": "build", "turret": "mortar", "cd": 22.0, "life": 15.0, "aim": true, "reach": 4.0}},
}

## Heroes (champions) are units too, rolled with chips into every room; tier 0 costs HERO_COST[0], tier 1 the other.
const CHAMPIONS := {
	"warden": {"tier": 0, "hp": 650.0, "dmg": 35.0, "rate": 1.2, "range": 0.5, "speed": 3.15, "r": 0.75, "role": "melee", "cleave": 0.8,
		"ability": {"name": "rampart", "cd": 18.0, "aim": true, "time": 6.0, "hp": 1500.0, "len": 3.0, "reach": 6.0}},
	"sage": {"tier": 0, "hp": 300.0, "dmg": 25.0, "rate": 1.0, "range": 6.0, "speed": 3.15, "r": 0.5, "role": "ranged",
		"ability": {"name": "nova", "cd": 15.0, "aim": false, "radius": 3.2, "stun": 3.0, "dmg": 60.0}},
	"dragon": {"tier": 1, "air": true, "hp": 1500.0, "dmg": 60.0, "rate": 0.0, "range": 6.0, "speed": 1.75, "r": 1.25, "role": "cone",
		"ability": {"name": "meteor", "cd": 16.0, "aim": true, "radius": 2.8, "dmg": 600.0, "fuse": 1.0, "reach": 8.0}},
	"titan": {"tier": 1, "hp": 1500.0, "dmg": 60.0, "rate": 1.0, "range": 0.6, "speed": 2.6, "r": 1.0, "role": "melee", "cleave": 1.2,
		"ability": {"name": "quake", "cd": 14.0, "aim": false, "radius": 3.6, "stun": 2.5, "dmg": 150.0}},
}

## Turrets are built by builder units, sit on a floor cell, block bugs, can be broken and fall after their life.
const TURRETS := {
	"glue": {"hp": 300.0, "dmg": 8.0, "rate": 1.3, "range": 5.0, "slow": 0.5, "slow_time": 3.0},
	"flame": {"hp": 300.0, "dps": 30.0, "range": 2.5, "cone": 0.55},
	"mortar": {"hp": 300.0, "dmg": 60.0, "rate": 0.33, "range": 9.0, "min": 2.5, "splash": 1.5, "flight": 1.1},
	"lightning": {"hp": 300.0, "dmg": 110.0, "rate": 0.5, "range": 6.0},
	"laser": {"hp": 300.0, "dmg": 30.0, "rate": 1.0, "range": 4.0, "reach": 10.0, "width": 0.4},
}

## Squad-wide effects a bundle can carry; they last the rest of the run and stack.
const EFFECTS := {
	"might": {"dmg": 0.2},
	"vigor": {"hp": 0.25},
	"haste": {"rate": 0.15},
	"renew": {"heal": 1.0}, # heals every unit to full once
}

## Bugs: hp, dmg, rate, reach (how far past touching they hit), speed, r, ranged attacks shoot.
const BUGS := {
	"basic": {"hp": 150.0, "dmg": 16.0, "rate": 1.17, "reach": 0.1, "speed": 3.15, "r": 0.5},
	"fast": {"hp": 45.0, "dmg": 6.0, "rate": 1.6, "reach": 0.15, "speed": 3.0, "r": 0.26},
	"tank": {"hp": 260.0, "dmg": 23.0, "rate": 1.17, "reach": 0.2, "speed": 3.15, "r": 0.75},
	"spitter": {"hp": 90.0, "dmg": 14.0, "rate": 0.7, "reach": 2.8, "speed": 1.5, "r": 0.3},
	"boss": {"hp": 5200.0, "dmg": 70.0, "rate": 0.7, "reach": 0.3, "speed": 0.9, "r": 0.7},
}


## The basic gacha rolls one bundle: a themed group of units and effects that all drop in at once.
## name -> {from: first round, w: weight, units: {kind: n}, effects: [...]}
const BUNDLES := {
	"Shield Wall": {"from": 1, "w": 10, "units": {"guard": 5, "archer": 3, "medic": 2}},
	"Firing Line": {"from": 1, "w": 10, "units": {"archer": 8, "guard": 2}},
	"Vanguard": {"from": 1, "w": 10, "units": {"guard": 3, "archer": 5, "flamer": 1}},
	"Sticky Trap": {"from": 1, "w": 6, "units": {"archer": 5, "guard": 2, "chemist": 2}},
	"Burn Squad": {"from": 1, "w": 8, "units": {"flamer": 4, "guard": 3, "medic": 1}},
	"Field Hospital": {"from": 1, "w": 6, "units": {"medic": 4, "guard": 3, "archer": 3}},
	"Furnace": {"from": 2, "w": 5, "units": {"flamer": 3, "archer": 3, "welder": 2}},
	"Battle Cry": {"from": 2, "w": 4, "units": {"guard": 6, "archer": 3}, "effects": ["might"]},
	"Iron Skin": {"from": 2, "w": 4, "units": {"guard": 4, "archer": 4}, "effects": ["vigor"]},
	"Second Wind": {"from": 3, "w": 3, "units": {"medic": 3, "archer": 4}, "effects": ["renew"]},
	"Demolition": {"from": 1, "w": 7, "units": {"sapper": 4, "archer": 3, "guard": 2}},
	"Storm Net": {"from": 2, "w": 5, "units": {"archer": 5, "guard": 2, "mechanic": 2}},
	"Quickening": {"from": 3, "w": 4, "units": {"archer": 7, "medic": 1}, "effects": ["haste"]},
	"Artillery": {"from": 3, "w": 5, "units": {"guard": 4, "archer": 2, "bombardier": 2}},
	"Lancers": {"from": 3, "w": 5, "units": {"sapper": 3, "guard": 2, "astronaut": 2}},
	"Warband": {"from": 4, "w": 4, "units": {"guard": 5, "archer": 6, "flamer": 3, "sapper": 2, "medic": 2}},
	"Siege Corps": {"from": 5, "w": 3, "units": {"sapper": 6, "guard": 4, "medic": 2, "bombardier": 1, "mechanic": 1}},
	"Horde": {"from": 2, "w": 2, "units": {"guard": 10, "archer": 10, "medic": 3}},
}


static func stats(kind: String) -> Dictionary:
	if UNITS.has(kind):
		return UNITS[kind]
	return CHAMPIONS[kind]
