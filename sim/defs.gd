extends RefCounted
## Unit stats. Distances in tiles, times in seconds. Arrays are per level (0..2).
## cost[0] builds, cost[1] and cost[2] upgrade.

const HP_GROWTH := 0.25 # enemy hp multiplier per wave: 1 + HP_GROWTH * (wave - 1)
const SELL_RATE := 0.8

const TOWER_ORDER := ["slingshot", "bubble", "mortar", "robot", "nightlight", "piggy"]

const TOWERS := {
	"slingshot": {
		"name": "Arrow Tower", "desc": "Cheap and quick. One target at a time.",
		"cost": [100, 200, 335], "dmg": [10.0, 18.0, 30.0], "rate": [1.5, 1.8, 2.2],
		"range": [2.3, 2.6, 2.9], "shot_speed": 9.0,
	},
	"bubble": {
		"name": "Frost Tower", "desc": "Frost shots that slow everything nearby.",
		"cost": [180, 270, 275], "dmg": [2.0, 3.0, 4.0], "rate": [1.0, 1.1, 1.2],
		"range": [1.75, 2.0, 2.25], "shot_speed": 6.0, "splash": [0.6, 0.7, 0.8],
		"slow": [0.35, 0.45, 0.55], "slow_time": 2.0,
	},
	"mortar": {
		"name": "Bomb Tower", "desc": "Slow lobbed splash. Great on clutter. Can't hit fliers.",
		"cost": [300, 550, 750], "dmg": [30.0, 60.0, 110.0], "rate": [0.6, 0.65, 0.7],
		"range": [3.0, 3.5, 4.0], "flight": 0.8, "splash": [0.9, 1.0, 1.2], "ground_only": true,
	},
	"robot": {
		"name": "Flame Tower", "desc": "Short reach, burns through armour. Can't hit fliers.",
		"cost": [450, 600, 800], "dmg": [25.0, 45.0, 80.0], "rate": [2.5, 2.7, 3.0],
		"range": [1.3, 1.4, 1.5], "pierce": true, "ground_only": true,
	},
	"nightlight": {
		"name": "Tesla Tower", "desc": "Shocks everything in its field. Reveals shades.",
		"cost": [600, 700, 900], "dps": [12.0, 22.0, 40.0], "range": [2.5, 2.9, 3.3],
	},
	"piggy": {
		"name": "Gold Mine", "desc": "Holds what you put in and earns interest each wave. Sell to cash out.",
		"cost": [250, 400, 600], "interest": [0.06, 0.09, 0.12], "cap": [600, 1500, 3000],
		"range": [0.0, 0.0, 0.0],
	},
}

const ENEMIES := {
	"crawler": {"name": "Leafling", "hp": 40.0, "speed": 1.0, "armor": 0.0, "reward": 12, "lives": 1, "gap": 0.8, "radius": 0.24},
	"skitter": {"name": "Foxfire", "hp": 22.0, "speed": 2.0, "armor": 0.0, "reward": 12, "lives": 1, "gap": 0.5, "radius": 0.18},
	"shellback": {"name": "Shellback", "hp": 70.0, "speed": 0.8, "armor": 6.0, "reward": 12, "lives": 1, "gap": 1.0, "radius": 0.28},
	"shade": {"name": "Shade", "hp": 35.0, "speed": 1.1, "armor": 0.0, "reward": 12, "lives": 1, "gap": 0.8, "radius": 0.24, "hidden": true},
	"splitter": {"name": "Splitter", "hp": 50.0, "speed": 0.9, "armor": 0.0, "reward": 12, "lives": 1, "gap": 0.9, "radius": 0.27, "splits": "crawler"},
	"moth": {"name": "Bat", "hp": 35.0, "speed": 1.4, "armor": 0.0, "reward": 12, "lives": 1, "gap": 0.7, "radius": 0.22, "flying": true},
	"boogeyman": {"name": "Briar King", "hp": 600.0, "speed": 0.5, "armor": 4.0, "reward": 84, "lives": 5, "gap": 2.0, "radius": 0.42, "boss": true},
}

const PROPS := {
	"oak": {"name": "Oak", "size": Vector2i.ONE, "hp": 250.0, "pay": 150},
	"outcrop": {"name": "Outcrop", "size": Vector2i(1, 1), "hp": 80.0, "pay": 45},
	"bush": {"name": "Bush", "size": Vector2i(1, 1), "hp": 25.0, "pay": 15},
	"berries": {"name": "Berry bush", "size": Vector2i(1, 1), "hp": 25.0, "pay": 15},
	"lake": {"name": "Lily lake", "size": Vector2i(2, 2), "hp": 700.0, "pay": 400},
	"reeds": {"name": "Reed lake", "size": Vector2i(2, 2), "hp": 700.0, "pay": 400},
	"rock": {"name": "Boulders", "size": Vector2i.ONE, "hp": 80.0, "pay": 45},
	"tree": {"name": "Dead Tree", "size": Vector2i.ONE, "hp": 250.0, "pay": 150},
	"sock": {"name": "Copper Urn", "size": Vector2i(1, 1), "hp": 25.0, "pay": 15},
	"books": {"name": "Ruby Cluster", "size": Vector2i(1, 1), "hp": 80.0, "pay": 45},
	"toybox": {"name": "Gravestone", "size": Vector2i(1, 1), "hp": 250.0, "pay": 150},
	"laundry": {"name": "Stone Pillar", "size": Vector2i(2, 2), "hp": 700.0, "pay": 400},
	"snowbush": {"name": "Snowy bush", "size": Vector2i.ONE, "hp": 25.0, "pay": 15},
	"iceboulder": {"name": "Ice boulder", "size": Vector2i.ONE, "hp": 80.0, "pay": 45},
	"pine": {"name": "Pine", "size": Vector2i.ONE, "hp": 250.0, "pay": 150},
	"icepond": {"name": "Frozen pond", "size": Vector2i(2, 2), "hp": 700.0, "pay": 400},
	"drybush": {"name": "Dry bush", "size": Vector2i.ONE, "hp": 25.0, "pay": 15},
	"sandstone": {"name": "Sandstone", "size": Vector2i.ONE, "hp": 80.0, "pay": 45},
	"cactus": {"name": "Cactus", "size": Vector2i.ONE, "hp": 250.0, "pay": 150},
	"oasis": {"name": "Oasis", "size": Vector2i(2, 2), "hp": 700.0, "pay": 400},
	"ashbush": {"name": "Ash bush", "size": Vector2i.ONE, "hp": 25.0, "pay": 15},
	"obsidian": {"name": "Obsidian", "size": Vector2i.ONE, "hp": 80.0, "pay": 45},
	"spire": {"name": "Basalt spire", "size": Vector2i.ONE, "hp": 250.0, "pay": 150},
	"lavapool": {"name": "Lava pool", "size": Vector2i(2, 2), "hp": 700.0, "pay": 400},
}
