class_name Defs
extends RefCounted
## Unit stats. Distances in tiles, times in seconds. Arrays are per level (0..2).
## cost[0] builds, cost[1] and cost[2] upgrade.

const HP_GROWTH := 0.25 # enemy hp multiplier per wave: 1 + HP_GROWTH * (wave - 1)
const SELL_RATE := 0.8

const TOWER_ORDER := ["slingshot", "bubble", "mortar", "robot", "nightlight", "piggy"]

const TOWERS := {
	"slingshot": {
		"name": "Slingshot", "desc": "Cheap and quick. One target at a time.",
		"cost": [100, 200, 335], "dmg": [10.0, 18.0, 30.0], "rate": [1.5, 1.8, 2.2],
		"range": [2.3, 2.6, 2.9], "shot_speed": 9.0,
	},
	"bubble": {
		"name": "Bubble Wand", "desc": "Pops bubbles that slow everything nearby.",
		"cost": [180, 270, 275], "dmg": [2.0, 3.0, 4.0], "rate": [1.0, 1.1, 1.2],
		"range": [1.75, 2.0, 2.25], "shot_speed": 6.0, "splash": [0.6, 0.7, 0.8],
		"slow": [0.35, 0.45, 0.55], "slow_time": 2.0,
	},
	"mortar": {
		"name": "Marble Mortar", "desc": "Slow lobbed splash. Great on clutter. Can't hit fliers.",
		"cost": [300, 550, 750], "dmg": [30.0, 60.0, 110.0], "rate": [0.6, 0.65, 0.7],
		"range": [3.0, 3.5, 4.0], "flight": 0.8, "splash": [0.9, 1.0, 1.2], "ground_only": true,
	},
	"robot": {
		"name": "Wind-up Robot", "desc": "Short reach, hard punches. Ignores shells. Can't hit fliers.",
		"cost": [450, 600, 800], "dmg": [25.0, 45.0, 80.0], "rate": [2.5, 2.7, 3.0],
		"range": [1.3, 1.4, 1.5], "pierce": true, "ground_only": true,
	},
	"nightlight": {
		"name": "Nightlight", "desc": "Burns everything in its glow. Reveals shades.",
		"cost": [600, 700, 900], "dps": [12.0, 22.0, 40.0], "range": [2.5, 2.9, 3.3],
	},
	"piggy": {
		"name": "Piggy Bank", "desc": "Holds what you put in and earns interest each wave. Sell to cash out.",
		"cost": [250, 400, 600], "interest": [0.06, 0.09, 0.12], "cap": [600, 1500, 3000],
		"range": [0.0, 0.0, 0.0],
	},
}

const ENEMIES := {
	"crawler": {"name": "Crawler", "hp": 40.0, "speed": 1.0, "armor": 0.0, "reward": 12, "lives": 1, "gap": 0.8, "radius": 0.24},
	"skitter": {"name": "Skitter", "hp": 22.0, "speed": 2.0, "armor": 0.0, "reward": 12, "lives": 1, "gap": 0.5, "radius": 0.18},
	"shellback": {"name": "Shellback", "hp": 70.0, "speed": 0.8, "armor": 6.0, "reward": 12, "lives": 1, "gap": 1.0, "radius": 0.28},
	"shade": {"name": "Shade", "hp": 35.0, "speed": 1.1, "armor": 0.0, "reward": 12, "lives": 1, "gap": 0.8, "radius": 0.24, "hidden": true},
	"splitter": {"name": "Splitter", "hp": 50.0, "speed": 0.9, "armor": 0.0, "reward": 12, "lives": 1, "gap": 0.9, "radius": 0.27, "splits": "crawler"},
	"moth": {"name": "Moth", "hp": 35.0, "speed": 1.4, "armor": 0.0, "reward": 12, "lives": 1, "gap": 0.7, "radius": 0.22, "flying": true},
	"boogeyman": {"name": "Boogeyman", "hp": 600.0, "speed": 0.5, "armor": 4.0, "reward": 84, "lives": 5, "gap": 2.0, "radius": 0.42, "boss": true},
}

const PROPS := {
	"sock": {"name": "Sock", "size": Vector2i(1, 1), "hp": 25.0, "pay": 15},
	"books": {"name": "Book Pile", "size": Vector2i(1, 1), "hp": 80.0, "pay": 45},
	"toybox": {"name": "Toy Box", "size": Vector2i(1, 1), "hp": 250.0, "pay": 150},
	"laundry": {"name": "Laundry Heap", "size": Vector2i(2, 2), "hp": 700.0, "pay": 400},
}
