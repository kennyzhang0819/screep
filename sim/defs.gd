extends RefCounted
## Unit stats. Distances in tiles, times in seconds. Tower arrays are per level (0..2).
## Each upgrade should change what a tower visibly does (more shots, faster, wider), not only its damage.
## Towers: price is the cost to build; upgrades cost 1x then 2x the price. cat is the sidebar group.
## Props: rar (0 common, 1 uncommon, 2 rare) sets how often one grows each wave.

const HP_GROWTH := 0.22 # enemy hp multiplier per wave: 1 + HP_GROWTH * (wave - 1)
const SELL_RATE := 0.8
const SHOT_SPEED := 22.0
const SHELL_FLIGHT := 0.5

## Sidebar groups, top to bottom: [id, label].
const CATEGORIES := [["primary", "Primary"], ["heavy", "Heavy"], ["magic", "Magic"], ["support", "Support"]]

const TOWER_ORDER := ["blaster", "volley", "needle", "cannon", "laser", "freezer", "pulse", "arc", "mint"]
const PROP_ORDER := ["bush", "rock", "tree", "crate", "crystal", "vault"]

const TOWERS := {
	# twin: homing shots fired side by side per volley.
	"blaster": {"cat": "primary", "price": 60, "dmg": [18.0, 15.0, 20.0], "rate": [2.5, 3.0, 3.0], "range": [2.3, 2.6, 2.9], "twin": [1, 2, 3]},
	"freezer": {"cat": "magic", "price": 125, "slow": [0.3, 0.4, 0.5], "range": [1.8, 2.1, 2.4]},
	"cannon": {
		"cat": "heavy", "price": 125, "dmg": [70.0, 140.0, 130.0], "rate": [0.55, 0.6, 0.7], "range": [3.2, 3.7, 4.2],
		"splash": [1.0, 1.15, 1.3], "shells": [1, 1, 2],
	},
	"laser": {"cat": "heavy", "price": 250, "dps": [95.0, 180.0, 340.0], "range": [1.9, 2.1, 2.3],
		"ramp": 4.0, "ramp_time": 3.0}, # damage climbs to ramp x over ramp_time s on one target
	"pulse": {"cat": "magic", "price": 250, "dps": [28.0, 50.0, 90.0], "range": [2.2, 2.5, 2.8]},
	# Ported towers, see docs/ported-towers.md for where the numbers come from.
	# push: tiles a volley bolt shoves an enemy back along the path; "steady" enemies don't move.
	"volley": {
		"cat": "primary", "price": 125, "dmg": [27.0, 27.0, 27.0], "rate": [1.39, 1.56, 2.5], "range": [1.88, 2.3, 2.3],
		"bolts": [3, 4, 5], "fan": [10.0, 8.0, 6.0], "push": [0.15, 0.18, 0.22],
	},
	"needle": {
		"cat": "primary", "price": 250, "dmg": [18.0, 13.5, 13.5], "rate": [7.58, 7.58, 15.6], "range": [4.0, 4.4, 4.8],
		"pierce": [0, 0, 1], "speed": 1.2, "bolts": [1, 2, 2], "fan": [0.0, 3.0, 3.0],
	},
	# first/chain: [min, max] hp each struck enemy is charged against the dmg budget.
	"arc": {
		"cat": "magic", "price": 125, "dmg": [2880.0, 2880.0, 2880.0], "recharge": [16.0, 12.0, 8.0], "range": [1.88, 1.88, 1.88],
		"first": [45.0, 1080.0], "chain": [36.0, 180.0], "chain_r": 2.3,
	},
	"mint": {"cat": "support", "price": 60, "pay": [12, 18, 18], "every": [12.0, 12.0, 7.2], "range": [0.0, 0.0, 0.0]},
}

## New props that grow near the lane at the start of each wave, at most this many in all.
const PROP_WAVE := 4
const PROP_MAX := 40
const PROP_NEAR := 3 # tiles from the lane
const PROP_ODDS := [0.62, 0.3, 0.08] # chance of each rarity

## Obstacles the room places; shooting one down pays. `grow`: worth this much more per wave.
const PROPS := {
	"bush": {"rar": 0, "hp": 60.0, "pay": 40},
	"rock": {"rar": 0, "hp": 220.0, "pay": 90},
	"tree": {"rar": 1, "hp": 520.0, "pay": 190},
	"crate": {"rar": 1, "hp": 150.0, "pay": 80},
	"crystal": {"rar": 2, "hp": 1200.0, "pay": 480},
	"vault": {"rar": 2, "hp": 400.0, "pay": 150, "grow": 60},
}

## gap: seconds before the next enemy of the wave spawns.
const ENEMIES := {
	"basic": {"hp": 30.0, "speed": 1.5, "reward": 10, "gap": 0.55, "lives": 1},
	"fast": {"hp": 20.0, "speed": 2.7, "reward": 10, "gap": 0.38, "lives": 1},
	"tank": {"hp": 130.0, "speed": 1.05, "reward": 22, "gap": 0.9, "lives": 1},
	"boss": {"hp": 900.0, "speed": 0.8, "reward": 120, "gap": 1.5, "lives": 5, "steady": true},
}
