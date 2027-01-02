extends RefCounted
## Squad defense: the whole game state and a fixed tick (D.TICK_HZ). A run is played in six rooms on a loop
## from the nest round to the hive, and between rounds the player sets one artifact; bugs walk through every room. Chips
## are shared, every purchase gives each room its own troops, and units stay in the room they were dropped in
## unless they fly. Plain data, deterministic: only `rng` is random. Commands: pick, order, cast,
## set_mode, specialize, unload, tunnel, roll, summon, buy, reroll, ready. See docs/squad.md.

const D := preload("res://sim/squad_defs.gd")
const Horde := preload("res://sim/horde.gd")
## Abilities and traits that belong to one pack; each file has the same hooks (docs/units/kits.md).
const Blood := preload("res://sim/kit_humans_blood.gd")
const KITS := [preload("res://sim/kit_humans.gd"), preload("res://sim/kit_beasts.gd"), preload("res://sim/kit_plants.gd"),
	preload("res://sim/kit_humans_more.gd"), preload("res://sim/kit_humans_heroes.gd"), preload("res://sim/kit_beasts_more.gd"), preload("res://sim/kit_beasts_heroes.gd"), preload("res://sim/kit_plants_more.gd"), preload("res://sim/kit_plants_heroes.gd"), preload("res://sim/kit_specials.gd"), preload("res://sim/kit_specials_more.gd"), preload("res://sim/kit_casters.gd"), preload("res://sim/kit_late.gd"), preload("res://sim/kit_beasts_wild.gd"), preload("res://sim/kit_humans_fort.gd"), preload("res://sim/kit_plants_bonds.gd"), preload("res://sim/kit_plants_venom.gd"), preload("res://sim/kit_humans_blood.gd"), preload("res://sim/kit_wrath.gd")]
const MORE := [preload("res://sim/kit_humans_more.gd"), preload("res://sim/kit_humans_heroes.gd"), preload("res://sim/kit_beasts_more.gd"), preload("res://sim/kit_beasts_heroes.gd"), preload("res://sim/kit_plants_more.gd"), preload("res://sim/kit_plants_heroes.gd"), preload("res://sim/kit_specials.gd"), preload("res://sim/kit_specials_more.gd"), preload("res://sim/kit_casters.gd"), preload("res://sim/kit_late.gd"), preload("res://sim/kit_beasts_wild.gd"), preload("res://sim/kit_humans_fort.gd"), preload("res://sim/kit_plants_bonds.gd"), preload("res://sim/kit_plants_venom.gd"), preload("res://sim/kit_humans_blood.gd"), preload("res://sim/kit_wrath.gd")] # kits with the later hooks: spelled, soften, felled, fallen, dues, advise

const MARKS := ["cloaked", "shade", "holding", "aligned", "reel", "trick", "frenzy", "grow", "fated", "boon", "tolled"] # what a kit's tick looks for on a unit, whatever its kind
const TICK_HZ := D.TICK_HZ
const DT := D.DT
const SINGLE := ["lift", "abduct", "yamato", "dominate", "copy", "devour", "sew", "fuse_bomb", "duplicate", "hone", "leash", "deadeye", "backfire", "cling", "jam", "mirage"] # abilities that take one body
const ALLIED := ["copy", "sew", "duplicate", "hone", "mirage"] # those of them that take an ally
const QUEUES := ["move", "attack", "attack_own", "attack_move", "load"] # orders that wait their turn with Shift
const OWN_BURN := 0.5 # seconds of a flame or ray dealt to one of ours at a time: armor counts per blow
const SQRT2 := 1.41421356
const NEIGHBOURS := [Vector2i(1, 0), Vector2i(-1, 0), Vector2i(0, 1), Vector2i(0, -1), Vector2i(1, 1), Vector2i(1, -1), Vector2i(-1, 1), Vector2i(-1, -1)]
const TURRET_R := 0.45
const TURRET_SNAP := 1.6 # tiles a turret goes from the click when that cell is taken
const HIVE_R := 1.0
const STONE_R := 0.32
const TOUCH := 0.05 # tiles left between a follower and the unit it follows
const ASTRAY := 0.3 # and how far one is moved out of its place before it looks for another
const SLOP := 0.04 # how far two bodies may overlap before they push apart
const STRIDE := 0.2 # tiles between two points of a way round solid allies
const ROUND_STEPS := 120 # the longest such way, in strides
const HUG := 0.03 # overlap at which a unit walks round a solid one: too little to be pushed off its way
const SOLID_SLOP := 0.06 # and how far they ever may where one is solid to the other
const LEADS := 2.0 # tiles to whom it strikes at which a kind that leads (`leads`) stops pressing on
const ASIDE := 0.25 # tiles between two bodies that are no business of each other
const CROWD := 0.85 # bugs in a pack squeeze this close to each other
const SHOT_SPEED := 14.0
const SIGHT_MOST := 12.0 # tiles, more than any bug looks for prey

var rng := RandomNumberGenerator.new()
var tick := 0
var size := Vector2i.ZERO
var ground := PackedByteArray() # 1 where units can walk; bugs also keep off sandbags
var feature := PackedByteArray() # index into D.FEATURE_IDS per cell
var nest := Vector2.ZERO
var nest_yard := Rect2i()
var castle := Rect2i() # the base's room: rooms[0] in a run, a yard of its own on test maps
var halls: Array = [] # Rect2i of each
var hive := Vector2.ZERO
var _rough := PackedInt32Array() # how many tight cells lie above and left of each corner of the grid
var _shut := {} # a cell and whose walls -> the closed cells round it, see _shut_by
var _tight := PackedByteArray() # 1 where a cell or one beside it is closed to units or bugs
var region := PackedInt32Array() # room index per cell, -1 outside every room
var nursery: Array = [] # Hero Eggs that lived through a round, {pos, room}: each opens as the next one does
var blocks: Array = [] # cells walled off for the whole run, {cell, pos, from, tick, room}
## Oldest first: rooms[0] is by the hive, the last one faces the nest.
## {id, name, cells, centre, lo, hi, shrines, solid (rock inside its box)}
var rooms: Array = []
var flow := PackedFloat32Array() # bugs' walking distance to the hive per cell
var _flow_aim: Array = [PackedVector2Array(), PackedVector2Array()] # per cell, where that sends a bug: two cells on, and one

var units: Array = [] # squad units and champions
var rank_mult := D.RANK_MULT # hp and damage for every rank above the first
var turrets: Array = [] # placed turrets and rampart stones
var bugs: Array = []
var shots: Array = []
var zones: Array = [] # timed ground effects: blasts with a fuse, burning ground
var events: Array = []
## Units underground for a while: {unit, t, time, from, to, room}.
## Passengers are not here: they ride in their transport's `cargo`.
var away: Array = []
var aimed_at := -1 # during a cast: the body it was aimed at, -1 for a spot
var graves: Array = [] # where light zombies fell, {pos, tick}, for a caller to raise
var roots := {} # rooted room -> the id of a Heartwood standing in it, refreshed each tick
var embers := {} # room -> {id of a zombie an Ember Poppy there has marked: [tiles more its shooters reach it from, tick]}

var state := "draft" # draft, build, wave, won, lost
var round := 1
var draft: Array = [] # artifact ids offered while the state is draft
var artifacts: Array = [] # artifact id by slot of the artifact room, row by row; "" is free
var crystal := Rect2i() # the ground the crystal stands on in a run: bugs come up to it, troops walk round
var vault := Rect2i() # the artifact room's cells; nothing can walk there
var _perks := {} # artifact effect -> its sum
var unlocked: Array = [] # base kinds rolls, heroes and the unit menu may give
var menu: Array = [] # the kinds for sale, the same every round until rerolled
var rerolls := 0 # menus paid for this run
var hive_hp := D.HIVE_HP
var hive_cd := 0.0
var hive_aim := PI
var kills := 0 # bugs that fell in the whole run
var wave := 0 # wave of the current round being sent, from 1
var chips := 0
var buffs := {"dmg": 0.0, "hp": 0.0, "rate": 0.0}

var _queue: Array = []
var _spawn_t := 0.0
var _wave_t := 0.0 # seconds to the next wave
var _due := 0 # bugs of the waves called so far that have not come up yet
var _tried := {} # body radius -> how many of Horde.spots() this burst has gone through
var _next_id := 1
var _fields := {} # (target cell, room) -> distance field, for move orders
var _bucket: Array = [] # per cell the bugs in it, null for none, rebuilt each tick
var _prey: Array = [] # units and turrets a bug goes for, rebuilt each tick
var _prey_at := PackedVector2Array() # where they stand
var _prey_r := PackedFloat64Array() # how wide they are
var _prey_box := Rect2() # and the ground from which any of them could be seen
var _ids := {} # id -> unit, bug or turret
var _boards: Array = [] # [passenger, transport] pairs touching this tick


## A new run: the first artifact in the middle of its room, and the first build phase. `kinds` are the unlocked base kinds;
## empty unlocks every one.
func start(game_seed := 1, kinds: Array = []) -> void:
	kills = 0
	rng.seed = game_seed
	unlocked = (kinds if not kinds.is_empty() else D.base_kinds()).duplicate()
	artifacts.resize(D.VAULT * D.VAULT)
	artifacts.fill("")
	if D.RELICS:
		_set_artifact(D.FIRST_ARTIFACT, artifacts.size() / 2)
	var pool: Array = D.ROOM_IDS.filter(func(id: String) -> bool: return id != D.PLAIN_ROOM)
	var ids: Array = []
	for i in D.GRID.size():
		ids.append(D.PLAIN_ROOM if i == 0 or D.GRID[i] in D.PASSAGES else pool.pop_at(rng.randi_range(0, pool.size() - 1)))
	lay_out(grid_plan(ids))
	_draw_menu()
	_open_round()


## Artifacts the run does not have yet, up to DRAFT of them.
func _offer() -> void:
	var pool: Array = D.ARTIFACTS.keys().filter(func(k: String) -> bool: return not k in artifacts)
	draft.clear()
	while draft.size() < D.DRAFT and not pool.is_empty():
		draft.append(pool.pop_at(rng.randi_range(0, pool.size() - 1)))


## Sets the draft's option `i` in the artifact room's `slot` (the first free one when -1), and the
## next build phase opens.
func pick(i: int, slot := -1) -> bool:
	if slot < 0:
		slot = artifacts.find("")
	if state != "draft" or i < 0 or i >= draft.size() or slot < 0 or slot >= artifacts.size() or artifacts[slot] != "":
		return false
	_set_artifact(draft[i], slot)
	_open_round()
	return true


func _set_artifact(id: String, slot: int) -> void:
	artifacts[slot] = id
	var a: Dictionary = D.ARTIFACTS[id]
	for key: String in a:
		if a[key] is float:
			_perks[key] = perk(key) + a[key]
	# Rounds that are cleared start again from the sums; this one adds its own share now.
	for key: String in buffs:
		buffs[key] += a.get(key, 0.0)
	events.append({"type": "artifact", "id": id, "slot": slot})


## What the run's artifacts add up to for one effect, 0 when none has it.
func perk(key: String) -> float:
	return _perks.get(key, 0.0)


## The middle of an artifact slot, in tiles.
func slot_pos(slot: int) -> Vector2:
	return Vector2(vault.position) + Vector2(slot % D.VAULT, slot / D.VAULT) + Vector2(0.5, 0.5)


## The artifact slot at `p`, or -1.
func slot_at(p: Vector2) -> int:
	var c := Vector2i(p.floor())
	return (c.x - vault.position.x) + (c.y - vault.position.y) * D.VAULT if vault.has_point(c) else -1


## Artifacts and the stipend pay out, and the build phase opens.
func _open_round() -> void:
	draft.clear()
	state = "build"
	chips += _stipend() + int(perk("chips"))
	hive_hp = minf(D.HIVE_HP, hive_hp + perk("repair"))
	for id: String in artifacts:
		var free: Dictionary = D.ARTIFACTS.get(id, {}).get("units", {})
		for kind: String in free:
			for r: int in homes():
				for i in int(free[kind]):
					_add_unit(kind, rooms[r].centre, 1, r)
	for egg: Dictionary in nursery:
		MORE[6].hatch(self, egg.pos, egg.room)
	nursery.clear()


## Chips a hero roll of `tier` costs.
func hero_cost(tier: int) -> int:
	return roundi(D.HERO_COST[tier] * (1.0 - perk("hero")))


## The ground of a run: `ids` are the layouts of its rooms in the order of D.GRID, the base's first.
static func grid_plan(ids: Array) -> Dictionary:
	var room := D.ROOM_SIZE
	var step := room + Vector2i.ONE * D.HALL
	var at := func(cell: Vector2i) -> Vector2i: return Vector2i(2, 2) + cell * step
	var base := Rect2i(at.call(D.GRID[0]), room)
	var plan := {"size": Vector2i(4, 4) + step * 2 + room, "rooms": [], "halls": [], "nest": Rect2i(at.call(D.NEST_AT), room), "castle": base,
		"hive": base.position + room / 2}
	for i in ids.size():
		plan.rooms.append({"id": ids[i], "at": at.call(D.GRID[i]), "home": not D.GRID[i] in D.PASSAGES})
	# Troops for the base land between its door and the crystal; the artifacts stand behind it.
	plan.rooms[0].centre = Vector2(plan.hive) + Vector2(-4.5, 0.5) # its pad must stay clear of the crystal
	plan.vault = Rect2i(plan.hive + Vector2i(D.VAULT_GAP + 2, -(D.VAULT / 2)), Vector2i.ONE * D.VAULT) if D.RELICS else Rect2i()
	var way: Array = D.GRID + [D.NEST_AT]
	for i in way.size() - 1:
		plan.halls.append(_hall(Rect2i(at.call(way[i]), room), Rect2i(at.call(way[i + 1]), room)))
	return plan


## The hall between two rooms that face each other, HALL wide.
static func _hall(a: Rect2i, b: Rect2i) -> Rect2i:
	var mid := a.position + a.size / 2
	var half := D.HALL / 2
	if a.position.y == b.position.y:
		var x := mini(a.end.x, b.end.x)
		return Rect2i(x, mid.y - half, maxi(a.position.x, b.position.x) - x, D.HALL)
	var y := mini(a.end.y, b.end.y)
	return Rect2i(mid.x - half, y, D.HALL, maxi(a.position.y, b.position.y) - y)


## Lays the ground of a plan (see grid_plan) and works out the bugs' way over it.
func lay_out(plan: Dictionary) -> void:
	size = plan.size
	var n := size.x * size.y
	ground.resize(n)
	ground.fill(0)
	feature.resize(n)
	feature.fill(0)
	region.resize(n)
	region.fill(-1)
	halls = plan.halls
	castle = plan.castle
	nest_yard = plan.nest
	vault = plan.vault
	crystal = Rect2i(plan.hive - Vector2i.ONE, Vector2i(3, 3)) if plan.rooms.any(func(r: Dictionary) -> bool: return r.at == plan.castle.position) else Rect2i()
	for part: Rect2i in halls + [castle, nest_yard]:
		_floor(part)
	for y in range(vault.position.y, vault.end.y):
		for x in range(vault.position.x, vault.end.x):
			ground[x + y * size.x] = 0
	hive = Vector2(plan.hive) + Vector2(0.5, 0.5)
	nest = Vector2(nest_yard.get_center()) + Vector2(0.5, 0.5)
	rooms = []
	for i in plan.rooms.size():
		var id: String = plan.rooms[i].id
		var at: Vector2i = plan.rooms[i].at
		var lay: Dictionary = D.ROOMS[id]
		var cells: Array = []
		var shrines: Array = []
		var solid := false
		for yy in lay.size.y:
			var row: String = lay.rows[yy]
			for xx in lay.size.x:
				var c := at + Vector2i(xx, yy)
				var k := c.x + c.y * size.x
				if row[xx] == "#" or vault.has_point(c):
					solid = true
					continue
				if crystal.has_point(c):
					solid = true
					ground[k] = 1
					continue
				ground[k] = 1
				region[k] = i
				feature[k] = _feature_of(row[xx])
				if D.FEATURE_IDS[feature[k]] == "shrine":
					shrines.append(Vector2(c) + Vector2(0.5, 0.5))
				cells.append(c)
		var lo := Vector2(at)
		var hi := lo + Vector2(lay.size)
		rooms.append({"id": id, "name": lay.name, "cells": cells, "lo": lo, "hi": hi, "shrines": shrines, "solid": solid, "home": plan.rooms[i].get("home", true),
			"centre": _nearest_cell(cells, plan.rooms[i].get("centre", (lo + hi) / 2.0))})
	blocks.clear()
	_route()


## Works out all that follows from which cells are floor: again when one is walled off during a run.
func _route() -> void:
	var n := size.x * size.y
	_find_walls()
	_fields.clear()
	flow = _dijkstra(Vector2i(hive.floor()), -1, true)
	for near: int in 2:
		var aims := PackedVector2Array()
		aims.resize(n)
		for i in n:
			var c := Vector2i(i % size.x, i / size.x)
			if walkable(c):
				var a := _next_cell(flow, c, true)
				aims[i] = Vector2(a if near == 1 else _next_cell(flow, a, true)) + Vector2(0.5, 0.5)
		_flow_aim[near] = aims
	for r in rooms.size():
		_find_mouth(r)


## Which cells are close to rock, in the forms the walkers ask for.
func _find_walls() -> void:
	_tight.resize(size.x * size.y)
	for yy in size.y:
		for xx in size.x:
			var shut := 0
			for dy in range(-1, 2):
				for dx in range(-1, 2):
					if not passable(Vector2i(xx + dx, yy + dy)) or crystal.has_point(Vector2i(xx + dx, yy + dy)):
						shut = 1
			_tight[xx + yy * size.x] = shut
	_shut.clear()
	var w := size.x + 1
	_rough.resize(w * (size.y + 1))
	_rough.fill(0)
	for yy in size.y:
		for xx in size.x:
			_rough[xx + 1 + (yy + 1) * w] = _tight[xx + yy * size.x] + _rough[xx + (yy + 1) * w] + _rough[xx + 1 + yy * w] - _rough[xx + yy * w]


## The rooms allies land in: every one but the passages.
func homes() -> Array:
	return range(rooms.size()).filter(func(r: int) -> bool: return rooms[r].home)


## Where the bugs come into a room: `mouth` on its edge, `into` the way they face there.
func _find_mouth(r: int) -> void:
	var sum := Vector2.ZERO
	var out := Vector2.ZERO
	var n := 0
	for c: Vector2i in rooms[r].cells:
		for d: Vector2i in [Vector2i.LEFT, Vector2i.RIGHT, Vector2i.UP, Vector2i.DOWN]:
			var q := c + d
			if walkable(q) and region[q.x + q.y * size.x] != r and flow[q.x + q.y * size.x] > flow[c.x + c.y * size.x]:
				sum += Vector2(c) + Vector2(0.5, 0.5)
				out = Vector2(d)
				n += 1
	rooms[r].mouth = sum / n + out * 0.5 if n > 0 else rooms[r].centre
	rooms[r].into = -out if n > 0 else Vector2.LEFT


func _floor(r: Rect2i) -> void:
	for y in range(r.position.y, r.end.y):
		for x in range(r.position.x, r.end.x):
			ground[x + y * size.x] = 1


func _feature_of(ch: String) -> int:
	for i in range(1, D.FEATURE_IDS.size()):
		if D.FEATURES[D.FEATURE_IDS[i]].char == ch:
			return i
	return 0


## The centre of the cell in `cells` nearest `p` (p itself when its cell is one of them).
func _nearest_cell(cells: Array, p: Vector2) -> Vector2:
	var best := p
	var bd := INF
	var at := Vector2i(p.floor())
	for c: Vector2i in cells:
		if c == at:
			return p
		var d := (Vector2(c) + Vector2(0.5, 0.5)).distance_squared_to(p)
		if d < bd:
			bd = d
			best = Vector2(c) + Vector2(0.5, 0.5)
	return best


# --- grid ---

func inside(c: Vector2i) -> bool:
	return c.x >= 0 and c.y >= 0 and c.x < size.x and c.y < size.y


func walkable(c: Vector2i) -> bool:
	return inside(c) and ground[c.x + c.y * size.x] == 1


## Floor bugs can walk: everything but sandbags.
func passable(c: Vector2i) -> bool:
	return walkable(c) and D.FEATURE_IDS[feature[c.x + c.y * size.x]] != "sandbag"


## The feature under `p` ("plinth", "shrine", "high", "sandbag", "tar"), or "".
func feature_at(p: Vector2) -> String:
	var c := Vector2i(p.floor())
	return D.FEATURE_IDS[feature[c.x + c.y * size.x]] if inside(c) else ""


func _open(c: Vector2i, room: int, bugs: bool) -> bool:
	if not (passable(c) if bugs else walkable(c) and not crystal.has_point(c)):
		return false
	return room < 0 or region[c.x + c.y * size.x] == room


func flow_at(p: Vector2) -> float:
	var c := Vector2i(p.floor())
	return flow[c.x + c.y * size.x] if walkable(c) else INF


## Walking distance from every floor cell to `to`: 8 ways, no cutting past a wall corner. With
## `room` only that room's cells count; with `bugs` sandbags are walls.
func _dijkstra(to: Vector2i, room := -1, bugs := false) -> PackedFloat32Array:
	var dist := PackedFloat32Array()
	dist.resize(size.x * size.y)
	dist.fill(INF)
	if not _open(to, room, bugs):
		return dist
	dist[to.x + to.y * size.x] = 0.0
	# A binary heap of (distance, cell index).
	var keys := PackedFloat32Array([0.0])
	var heap := PackedInt32Array([to.x + to.y * size.x])
	while not heap.is_empty():
		var here := keys[0]
		var ci := heap[0]
		var last := heap.size() - 1
		keys[0] = keys[last]
		heap[0] = heap[last]
		keys.resize(last)
		heap.resize(last)
		var i := 0
		while true:
			var l := i * 2 + 1
			if l >= last:
				break
			var m := l + 1 if l + 1 < last and keys[l + 1] < keys[l] else l
			if keys[m] >= keys[i]:
				break
			var tk := keys[i]
			keys[i] = keys[m]
			keys[m] = tk
			var tc := heap[i]
			heap[i] = heap[m]
			heap[m] = tc
			i = m
		if here > dist[ci]:
			continue
		var c := Vector2i(ci % size.x, ci / size.x)
		for d: Vector2i in NEIGHBOURS:
			var n := c + d
			if not _open(n, room, bugs) or (d.x != 0 and d.y != 0 and not (_open(c + Vector2i(d.x, 0), room, bugs) and _open(c + Vector2i(0, d.y), room, bugs))):
				continue
			var nd := here + (SQRT2 if d.x != 0 and d.y != 0 else 1.0)
			var ni := n.x + n.y * size.x
			if nd < dist[ni]:
				dist[ni] = nd
				var j := keys.size()
				keys.append(nd)
				heap.append(ni)
				while j > 0 and keys[(j - 1) / 2] > keys[j]:
					var p := (j - 1) / 2
					var tk := keys[p]
					keys[p] = keys[j]
					keys[j] = tk
					var tc := heap[p]
					heap[p] = heap[j]
					heap[j] = tc
					j = p
	return dist


## The neighbour of `c` lowest on `field`; with `bugs`, never onto or past a sandbag.
func _next_cell(field: PackedFloat32Array, c: Vector2i, bugs := false) -> Vector2i:
	var best := c
	var low := field[c.x + c.y * size.x] if walkable(c) else INF
	for d: Vector2i in NEIGHBOURS:
		var n := c + d
		if not _open(n, -1, bugs) or (d.x != 0 and d.y != 0 and not (_open(c + Vector2i(d.x, 0), -1, bugs) and _open(c + Vector2i(0, d.y), -1, bugs))):
			continue
		if field[n.x + n.y * size.x] < low:
			low = field[n.x + n.y * size.x]
			best = n
	return best


## Which way a bug at `p` walks: toward the cell two steps nearer the hive, or one with `near`.
func _flow_dir(p: Vector2, near := false) -> Vector2:
	var c := Vector2i(p.floor())
	if not walkable(c):
		return Vector2.ZERO
	var aim: Vector2 = _flow_aim[1 if near else 0][c.x + c.y * size.x]
	return Vector2.ZERO if Vector2i(aim.floor()) == c else (aim - p).normalized()


## Which way bug `b` goes with nobody to fight, and how far it still has to go.
func _way_on(b: Dictionary, near := false) -> Vector2:
	return _flow_dir(b.pos, near)


func _way_left(b: Dictionary) -> float:
	return flow_at(b.pos)


func _field(to: Vector2i, room: int) -> PackedFloat32Array:
	var key := Vector3i(to.x, to.y, room)
	if not _fields.has(key):
		if _fields.size() > 48:
			_fields.clear()
		_fields[key] = _dijkstra(to, room)
	return _fields[key]


# --- lookups ---

func find(id: int) -> Dictionary:
	return _ids.get(id, {})


func _index() -> void:
	_ids.clear()
	for list: Array in [units, bugs, turrets]:
		for x: Dictionary in list:
			_ids[x.id] = x


func near(at: Vector2, r: float) -> Array:
	var out: Array = []
	var lo := Vector2i((at - Vector2.ONE * (r + 1.0)).floor())
	var hi := Vector2i((at + Vector2.ONE * (r + 1.0)).floor())
	lo = lo.max(Vector2i.ZERO)
	hi = hi.min(size - Vector2i.ONE)
	# A wide search is cheaper over the bug list than over the cells it covers.
	if (hi.x - lo.x + 1) * (hi.y - lo.y + 1) > bugs.size():
		var most := r + _broadest()
		for b: Dictionary in bugs:
			var p: Vector2 = b.pos
			var d := at.distance_to(p)
			if d <= most and b.hp > 0.0 and d <= r + D.BUGS[b.kind].r:
				out.append(b)
		return out
	if _bucket.is_empty():
		return out
	for y in range(lo.y, hi.y + 1):
		for k in range(y * size.x + lo.x, y * size.x + hi.x + 1):
			if _bucket[k] == null:
				continue
			for b: Dictionary in _bucket[k]:
				if b.hp > 0.0 and b.pos.distance_to(at) <= r + D.BUGS[b.kind].r:
					out.append(b)
	return out


static var _kinds := 0 # of bugs, when _breadth was last looked up
static var _breadth := 0.0


## The radius of the widest bug there is.
static func _broadest() -> float:
	if _kinds != D.BUGS.size():
		_kinds = D.BUGS.size()
		_breadth = 0.0
		for k: String in D.BUGS:
			_breadth = maxf(_breadth, D.BUGS[k].r)
	return _breadth


## The bugs near `at` that a blow of a unit with stats `s` can harm: none in the air if it is grounded.
func within(s: Dictionary, at: Vector2, r: float) -> Array:
	var list := near(at, r)
	return _low(list) if not s.is_empty() and D.grounded(s) else list


func _low(list: Array) -> Array:
	return list.filter(func(b: Dictionary) -> bool: return not D.BUGS[b.kind].get("air", false))


func room_at(p: Vector2) -> int:
	var c := Vector2i(p.floor())
	return region[c.x + c.y * size.x] if inside(c) else -1


## The closest point to `p` inside room `r`'s box.
func clamp_to_room(r: int, p: Vector2, margin := 0.35) -> Vector2:
	if r < 0 or r >= rooms.size() or room_at(p) == r:
		return p
	var lo: Vector2 = rooms[r].lo + Vector2(margin, margin)
	var hi: Vector2 = rooms[r].hi - Vector2(margin, margin)
	return p.clamp(lo, hi)


## `p` if it is on room `r`'s floor, else the nearest point that is.
func room_point(r: int, p: Vector2) -> Vector2:
	if r < 0 or r >= rooms.size() or room_at(p) == r:
		return p
	var q := clamp_to_room(r, p)
	return q if room_at(q) == r else _nearest_cell(rooms[r].cells, q)


## The room whose box lies nearest `p` (the room under it when there is one).
func nearest_room(p: Vector2) -> int:
	var best := room_at(p)
	if best >= 0:
		return best
	var bd := INF
	for i in rooms.size():
		var d: float = p.distance_to(p.clamp(rooms[i].lo, rooms[i].hi))
		if d < bd:
			bd = d
			best = i
	return best


# --- crossing rooms ---

func pack_of(u: Dictionary) -> String:
	return D.UNITS[u.kind].get("pack", "") if D.UNITS.has(u.kind) else ""


func rooted(r: int) -> bool:
	return roots.has(r)


## Transport slots a passenger takes, by body size: a troop 1, a big unit 2, a vehicle 3.
func slots(kind: String) -> int:
	var r: float = D.stats(kind).r
	return 1 if r <= 0.55 else (2 if r <= 0.8 else 3)


func carry(u: Dictionary) -> int:
	return int(ustats(u).get("carry", 0))


func cargo_slots(u: Dictionary) -> int:
	var n := 0
	for p: Dictionary in u.cargo:
		n += slots(p.kind)
	return n


## Whether transport `h` takes `u` at all, full or not: light ground troops of its own pack, never a hero.
func can_board(u: Dictionary, h: Dictionary) -> bool:
	var s := D.stats(u.kind)
	return carry(h) > 0 and pack_of(u) == pack_of(h) and s.get("weight", "light") == "light" and not s.has("tier") \
		and not u.air and not u.moded and u.shift <= 0.0 and not u.has("expires") and (h.air or h.room == u.room)


func can_tunnel(u: Dictionary) -> bool:
	return not u.is_empty() and deep(u) and not u.air and not u.moded and u.shift <= 0.0


## A digger, that tunnels from room to room.
func deep(u: Dictionary) -> bool:
	return ustats(u).get("passive", {}).get("deep", false)


## Where a tunnel to `at` would surface: a floor cell of another room, else x is -1.
func tunnel_spot(u: Dictionary, at: Vector2) -> Vector2:
	var r := room_at(at)
	if r < 0 or r == u.room or not walkable(Vector2i(at.floor())):
		return Vector2(-1, -1)
	return at


## The share of its bark a plant gets back a second whatever hits it, in a room with a Heartwood.
func fed(u: Dictionary) -> float:
	if u.max_bark <= 0.0 or not rooted(u.room) or pack_of(u) != "plants":
		return 0.0
	var tree := find(roots[u.room])
	return float(trait_of(ustats(tree), "root").get("feed", 0.0)) if tree.has("rank") else 0.0 # it may have fallen this very tick


## A passive trait by name, written either as {"name": n, ...} or as {n: {...}}; {} when absent.
static func trait_of(s: Dictionary, name: String) -> Dictionary:
	var p: Variant = s.get("passive", {})
	if not p is Dictionary:
		return {}
	if p.get("name", "") == name:
		return p
	var v: Variant = p.get(name)
	if v is Dictionary:
		return v
	return {"name": name} if v != null and v != false else {}


static func has_trait(s: Dictionary, name: String) -> bool:
	return not trait_of(s, name).is_empty()


## Every unit of the squad: on the board, underground, and riding in transports.
func all_units() -> Array:
	var out: Array = []
	for u: Dictionary in units:
		out.append(u)
		out.append_array(u.cargo)
	for a: Dictionary in away:
		out.append(a.unit)
	return out


## Waves round `r` sends, each of D.WAVE_SIZE bugs.
func waves_in(r: int) -> int:
	return D.WAVES[mini(r, D.WAVES.size()) - 1]


## How far a unit reaches from where it stands: ranged units on high ground or by the crystal reach farther.
func reach(u: Dictionary, s: Dictionary) -> float:
	var far: float = s.range + boon(u, "range")
	if amplified(u):
		return far + D.AMPLIFY.range
	if s.role in ["ranged", "lob"] and feature_at(u.pos) == "high":
		return far + D.FEATURES.high.range
	return far


## How much farther `u` reaches bug `b`: only shooters in the room of the Ember Poppy that marked it do.
func ember_reach(u: Dictionary, s: Dictionary, b: Dictionary) -> float:
	if embers.is_empty() or not s.role in ["ranged", "lob", "beam"] or s.range <= 1.0 or s.has("line") or s.has("circle"):
		return 0.0
	var m: Array = embers.get(room_at(u.pos) if u.air else u.room, {}).get(b.id, [])
	return m[0] if not m.is_empty() and m[1] >= tick - 1 else 0.0


## The nearest marked bug that `u` reaches from where it stands.
func _ember_target(u: Dictionary, s: Dictionary) -> Dictionary:
	var best := {}
	var bd := INF
	for id: int in embers.get(room_at(u.pos) if u.air else u.room, {}):
		var b := find(id)
		if b.is_empty() or b.hp <= 0.0 or not D.can_hit(s, D.BUGS[b.kind].get("air", false)):
			continue
		var more := ember_reach(u, s, b)
		var gap: float = u.pos.distance_to(b.pos) - s.r - D.BUGS[b.kind].r
		if more > 0.0 and gap < bd and gap <= reach(u, s) + more:
			bd = gap
			best = b
	return best


func over() -> bool:
	return state == "won" or state == "lost"


## A unit's stats as they stand: with its mode (siege) applied while it is in it.
func ustats(u: Dictionary) -> Dictionary:
	return u.form if u.has("form") else D.stats(u.kind, u.moded) # `form`: what a kit has made of this one for now


## Whether `kind` (or the base it is a path of) is unlocked for this run.
func allows(kind: String) -> bool:
	return D.UNITS.has(kind) and D.base_of(kind) in unlocked


## What a unit's health, damage, heals and shields are multiplied by for its rank.
func rank_power(u: Dictionary) -> float:
	return pow(rank_mult, u.rank - 1)


func unit_stat(u: Dictionary, key: String) -> float:
	var s: Dictionary = ustats(u)
	var v: float = s[key]
	if key == "dmg":
		v *= rank_power(u) * (1.0 + buffs.dmg + u.aura_dmg + boon(u, "dmg")) * D.ALLY_POWER
	elif key == "hp":
		v = v * rank_power(u) * (1.0 + buffs.hp) + boon(u, "hp")
	elif key == "rate":
		v *= 1.0 + buffs.rate + u.aura_rate + boon(u, "rate") + gang_up(u, s)
		if u.stim > 0.0:
			v *= 1.0 + D.spell(s, "stim").rate
	return v


## Health as this game counts it: rounds count in fives.
func evened(x: float) -> float:
	return x


## How much faster a unit with `gang` {rate, most} attacks for every ally who has just hit the same enemy.
func gang_up(u: Dictionary, s: Dictionary) -> float:
	var g: Dictionary = s.get("passive", {}).get("gang", {})
	if g.is_empty() or u.target == -1:
		return 0.0
	var n := 0
	for v: Dictionary in units:
		if v.target == u.target and v.cd > 0.0 and v.id != u.id:
			n += 1
	return minf(g.most, g.rate * n)


## What a kit has given one unit for good: `u.boon` {dmg, rate, speed} as shares, {armor, range, hp} flat.
static func boon(u: Dictionary, key: String) -> float:
	return u.boon.get(key, 0.0) if u.has("boon") else 0.0


## Whether a unit has stealth now: it takes less from attacks (D.STEALTH) until somebody detects it.
func hidden(x: Dictionary) -> bool:
	if x.has("rank") and x.veil <= 0.0 and not x.moded and not x.has("form") and not _born(x.kind)[3]:
		return false
	return x.has("rank") and x.get("seen", 0.0) <= 0.0 and (x.veil > 0.0 or ustats(x).get("passive", {}).get("hidden", false))


## Whether a unit has stealth and nobody over there detects it. Bugs detect by `seen` alone.
func undetected(x: Dictionary) -> bool:
	return hidden(x)


## Whether bugs never go for a unit: they take it for one of them (`mingle`), or it is a pit they are to step on (`gulp`).
func ignored(x: Dictionary) -> bool:
	return x.has("rank") and (_born(x.kind)[1] or D.stats(x.kind).get("passive", {}).has("gulp"))


## Whether the crystal lengthens a unit's reach: a shooter, or one with a ray, close enough to it.
func amplified(u: Dictionary) -> bool:
	var s := ustats(u)
	return crystal.has_area() and s.role in ["ranged", "lob", "beam"] and s.range > 1.0 and u.pos.distance_to(hive) <= D.AMPLIFY.radius


## Whether a unit is dug in below the floor: allies and bugs alike walk over it.
func under(u: Dictionary) -> bool:
	if not u.moded and not u.has("form"):
		return _born(u.kind)[0]
	return ustats(u).get("passive", {}).get("under", false)


## A burster on its way slips between its friends; bugs and turrets stop it.
func rolling(u: Dictionary) -> bool:
	return u.dash > 0.0 and ustats(u).get("passive", {}).get("burst", false)


static var _borns := {} # kind -> _born


## What a kind is outside its mode, asked many times a tick: [under, mingle, stride, hidden, root, mobile].
static func _born(kind: String) -> Array:
	var got: Variant = _borns.get(kind)
	if got == null:
		var p: Dictionary = D.stats(kind).get("passive", {})
		got = [bool(p.get("under", false)), bool(p.get("mingle", false)), bool(p.get("stride", false)), bool(p.get("hidden", false)), has_trait(D.stats(kind), "root"), bool(p.get("mobile", false))]
		_borns[kind] = got
	return got


## Dug in, or walking among the bugs as one of them (`mingle`): touches nothing.
func untouched(u: Dictionary) -> bool:
	if not u.moded and not u.has("form"):
		var born: Array = _born(u.kind)
		return born[0] or born[1]
	return under(u) or ustats(u).get("passive", {}).get("mingle", false)


## Long legs (`stride`): walks over rock, ledges and bodies into any area, and bodies pass under it.
func strides(u: Dictionary) -> bool:
	if not u.moded and not u.has("form"):
		return _born(u.kind)[2]
	return ustats(u).get("passive", {}).get("stride", false)


## The nearest place to `p` where ground unit `u` may stand: in its own area, or in any if it strides.
func footing(u: Dictionary, p: Vector2) -> Vector2:
	return room_point(nearest_room(p) if strides(u) else u.room, p)


## Whether a unit's mode pins it to its spot; one that `walks` (a landed skyhawk) goes on as before.
func rooted_by_mode(u: Dictionary) -> bool:
	return u.moded and not D.stats(u.kind).mode.get("walks", false)


## A change of mode may lift a unit off the ground or set it down; it lands inside its area.
func _refit(u: Dictionary) -> void:
	var flew: bool = u.air
	u.air = ustats(u).get("air", false)
	if flew and not u.air:
		u.room = nearest_room(u.pos)
	if not u.air and u.room >= 0 and room_at(u.pos) != u.room:
		u.pos = room_point(u.room, u.pos)
		u.last = u.pos


## Where troops for `room` arrive: its middle, or a free spot under a unit over it that calls them (`warp`).
func landing(room: int) -> Vector2:
	for u: Dictionary in units:
		var warp: Dictionary = ustats(u).get("passive", {}).get("warp", {})
		if u.hp <= 0.0 or room_at(u.pos) != room or warp.is_empty():
			continue
		for i in 40:
			var p: Vector2 = u.pos + Vector2.from_angle(i * 2.4) * (float(warp.radius) * sqrt(i / 40.0))
			if room_at(p) == room and near(p, 0.4).is_empty() and units.all(func(v: Dictionary) -> bool: return v.air or v.pos.distance_to(p) > ustats(v).r + 0.4):
				return p
		return u.pos
	return rooms[room].centre


## Marks a bug so every hit on it does `more` (a share) extra for `time` seconds; the strongest mark counts.
func expose(b: Dictionary, more: float, time: float) -> void:
	var left: float = maxf(0.0, b.get("expose_t", 0.0))
	# A weaker mark never keeps a stronger one going.
	if left > 0.0 and b.expose > more:
		return
	b.expose_t = maxf(left, time) if left > 0.0 and b.expose == more else time
	b.expose = more


## Throws a bug to `to` (or as near as there is open floor on the way), over whatever stands between.
func fling(b: Dictionary, to: Vector2) -> void:
	var from: Vector2 = b.pos
	for i in 12:
		var p := to.lerp(from, i / 12.0)
		if _open(Vector2i(p.floor()), -1, true):
			b.pos = p
			break
	b.was = b.pos
	b.stuck = false
	b.target = -1
	b.mark = b.pos
	events.append({"type": "fling", "id": b.id, "kind": b.kind, "pos": from, "to": b.pos})


# --- commands ---

## type: move, attack (the id of a bug, or of a unit or turret of ours), attack_move, patrol, hold, stop, board (`target` a transport to ride in)
## or load (a transport fetching unit `target`). With `queue` the order waits behind
## the unit's current orders (Shift). A compact group sent outside its own spread keeps its
## formation; otherwise every unit heads for the same point and they ball up there.
func order(ids: Array, type: String, at := Vector2.ZERO, target := -1, queue := false) -> void:
	var group: Array = []
	for id: int in ids:
		var u := _unit(id)
		# A unit in its mode (sieged) or changing into it is rooted and takes no orders.
		if not u.is_empty() and not rooted_by_mode(u) and u.shift <= 0.0:
			group.append(u)
	# A patrol is an attack-move that turns round at its end, see _next_order.
	var patrol := type == "patrol"
	if patrol:
		type = "attack_move"
	# An attack on one of ours is an order of its own, which the kits leave alone.
	if type == "attack" and not find(target).is_empty() and not find(target).has("slow"):
		type = "attack_own"
		group = group.filter(func(u: Dictionary) -> bool: return u.id != target)
	if group.is_empty():
		return
	var mid := Vector2.ZERO
	var box := Rect2(group[0].pos, Vector2.ZERO)
	for u: Dictionary in group:
		mid += u.pos
		box = box.expand(u.pos)
	mid /= group.size()
	var follow: bool = type == "move" and target >= 0
	var keep_shape: bool = not follow and type in ["move", "attack_move"] and group.size() > 1 and maxf(box.size.x, box.size.y) <= D.FORMATION and not box.grow(0.5).has_point(at)
	# Units sent to one shared point count arrivals together, per room, so the spot they stop
	# around grows as they come in instead of all fighting for its centre.
	var flocks := {}
	for u: Dictionary in group:
		var goal: Vector2 = at + (u.pos - mid if keep_shape else Vector2.ZERO)
		if not walkable(Vector2i(goal.floor())):
			goal = at
		if not u.air:
			goal = footing(u, goal)
		var o := {"type": type, "at": goal if type != "stop" and type != "hold" else u.pos, "target": target, "n": 1 if keep_shape else group.size()}
		if not keep_shape and not follow and group.size() > 1 and type in ["move", "attack_move"]:
			if not flocks.has(u.room):
				flocks[u.room] = {"done": 0, "area": 0.0}
			o.flock = flocks[u.room]
		if type == "move":
			MORE[2].route(self, u, o, at) # through a Tunnel Worm, when aimed at one of its mouths
		if patrol:
			o.back = u.queue[-1].at if queue and not u.queue.is_empty() else u.order.at if queue and u.order.type in QUEUES else u.pos
		if queue and type in QUEUES and u.order.type in QUEUES:
			u.queue.append(o)
			continue
		u.queue.clear()
		u.order = o
		u.stuck = 0.0
		u.best = INF
		u.since = 0.0
		if type == "move":
			u.wind = 0.0


## Standing idle at `at`: it fights what comes near and walks back, but does not hold.
func _rest(at: Vector2) -> Dictionary:
	return {"type": "stop", "at": at, "target": -1}


## The unit's next queued order, or standing idle where it is.
func _next_order(u: Dictionary) -> void:
	u.stuck = 0.0
	u.best = INF
	u.since = 0.0
	if not u.queue.is_empty():
		u.order = u.queue.pop_front()
	elif u.order.has("back"):
		u.order = {"type": "attack_move", "at": u.order.back, "back": u.order.at, "target": -1, "n": 1}
	else:
		u.order = _rest(u.pos)


## Whether a unit has its ability number `which` off cooldown and the energy for it, and its hands free.
func can_use(u: Dictionary, which := 0) -> bool:
	var list := D.spells(ustats(u))
	if which >= list.size():
		return false
	var a: Dictionary = list[which]
	# Casting a cloak again ends it, whatever energy is left.
	return a.name == "cloak" and u.get("cloaked", false) or ((wait_of(u, which) <= 0.0 or _resets(u, a)) and u.shift <= 0.0 and u.energy >= a.get("energy", 0.0) and not busy(u))


## Seconds until ability `which` can be used again: `ab` for the first, `waits` for the others.
func wait_of(u: Dictionary, which: int) -> float:
	return u.ab if which == 0 else u.waits[which - 1] if u.has("waits") else 0.0


## Takes what a cast costs.
func _pay(u: Dictionary, which: int, a: Dictionary) -> void:
	var cd: float = a.cd * (1.0 - perk("cooldown"))
	if which == 0:
		u.ab = cd
	else:
		if not u.has("waits"):
			u.waits = []
			u.waits.resize(D.spells(ustats(u)).size() - 1)
			u.waits.fill(0.0)
		u.waits[which - 1] = cd
	u.energy -= a.get("energy", 0.0)


## Whether a unit is taken up with a cast that lasts: it stands and does nothing else.
func busy(u: Dictionary) -> bool:
	return u.get("busy_to", -1) >= tick


## Whether the other side keeps a unit from casting.
func silenced(_u: Dictionary) -> bool:
	return false


## How much armor the other side has taken off a body.
func frail(_x: Dictionary) -> float:
	return 0.0


## In the build phase a builder may set its turret down again elsewhere, as often as it likes.
func _resets(u: Dictionary, a: Dictionary) -> bool:
	return state == "build" and a.get("rebuild", false) and not find(u.get("built", -1)).is_empty()


## Whether the ability `a` (one of SINGLE) of `u` can take the body `x` where they stand.
func can_take(u: Dictionary, a: Dictionary, x: Dictionary) -> bool:
	if x.is_empty() or x.hp <= 0.0 or x.id == u.id or x.has("slow") == (a.name in ALLIED):
		return false
	if a.name in ["duplicate", "hone"]:
		return MORE[6].can_take(self, u, a, x)
	if a.name in MORE[8].TAKES:
		return MORE[8].can_take(self, u, a, x)
	if a.name == "sew":
		return x.has("rank") and not x.has("expires") and x.get("sewn", 0) < a.max and x.pos.distance_to(u.pos) <= a.reach
	if a.name in ["devour", "lift", "abduct"] and unbowed(x.kind) or a.name == "devour" and D.BUGS[x.kind].weight == "heavy" and x.hp > x.max_hp * a.giant:
		return false
	if a.name == "fuse_bomb" and x.get("fused", false):
		return false
	if a.name == "copy":
		return x.has("rank") and x.room == u.room and not x.champion and not x.has("expires") and x.pos.distance_to(u.pos) <= a.reach
	return x.pos.distance_to(u.pos) <= a.reach + D.BUGS[x.kind].r and (a.name != "lift" or x.get("lift", 0.0) <= 0.0) and (a.name != "dominate" or room_at(x.pos) >= 0)


## Uses the unit's ability number `which` on the spot `at`. With `target` an ability that takes one body (SINGLE)
## takes that very one, or is refused; without it, the one that suits it best near `at`.
func cast(id: int, at := Vector2.ZERO, target := -1, which := 0) -> bool:
	var u := _unit(id)
	if u.is_empty() or not can_use(u, which) or over():
		return false
	var a: Dictionary = D.spells(ustats(u))[which]
	# Those whose ability goes off by itself ignore Q.
	if a.get("auto", false):
		return false
	if target != -1:
		if not a.name in SINGLE or not can_take(u, a, find(target)):
			return false
		at = find(target).pos
	aimed_at = target
	var done := _use(u, at, which)
	aimed_at = -1
	return done


func _use(u: Dictionary, at: Vector2, which := 0) -> bool:
	var a: Dictionary = D.spells(ustats(u))[which]
	if state == "draft":
		return false
	var goal := at # where the click was, before it is cut to reach
	if aimed(a):
		var span := INF if a.name == "build" else float(a.get("reach", a.get("range", 6.0)))
		if u.pos.distance_to(at) > span:
			at = u.pos + (at - u.pos).normalized() * span
	else:
		at = u.pos
	if a.name == "hop":
		return _hop(u, at, a, which)
	if a.name == "cloak" and u.get("cloaked", false):
		KITS[0].uncloak(self, u)
		return true
	# These need a body or a room to work on; without one the cast is not spent.
	var mark := {}
	match a.name:
		"dominate":
			mark = _bug_near(at)
			if mark.is_empty():
				return false
		"copy":
			mark = _ally_near(u, at)
			if mark.is_empty():
				return false
		"dig":
			if room_at(goal) < 0 or room_at(goal) == u.room or u.room < 0:
				return false
			at = goal
	for kit: GDScript in KITS:
		if not kit.can_use(self, u, a, at):
			return false
	if a.name == "build":
		var spot := _build_spot(u, at)
		if spot.x < 0:
			return false
		at = Vector2(spot) + Vector2(0.5, 0.5)
		u.post = at
	_pay(u, which, a)
	if a.has("pays"):
		_bleed(u, a.pays * rank_power(u))
	var power: float = rank_power(u) * (1.0 + buffs.dmg)
	events.append({"type": "cast", "id": u.id, "kind": u.kind, "ability": a.name, "pos": at, "from": u.pos})
	if a.has("lands"): # it comes down so many seconds later, where he stands now
		events[-1].lands = float(a.lands)
	match a.name:
		"brace":
			u.brace = a.time
			for b: Dictionary in near(u.pos, a.taunt):
				b.taunt = u.id
				b.taunt_t = a.time
		"volley", "charge", "meteor", "barrage":
			zones.append({"kind": a.name, "pos": at, "radius": a.radius, "dmg": a.dmg * power, "t": a.get("fuse", 0.35), "stun": a.get("stun", 0.0), "spell": true})
		"storm":
			zones.append({"kind": "storm", "pos": at, "radius": a.radius, "dps": a.dmg * power / a.time, "t": a.time, "slow": a.get("slow", 0.0), "venom": a.get("venom", 0.0) * power / a.time})
		"stim":
			u.stim = a.time
			_bleed(u, a.cost)
		"napalm":
			zones.append({"kind": "napalm", "pos": at, "radius": a.radius, "dps": a.dps * power, "t": a.time, "spell": true})
		"mend":
			for v: Dictionary in units:
				if v.hp < v.max_hp and _can_mend(u, v, a):
					v.hp = minf(v.max_hp, v.hp + a.heal * rank_power(u))
					_cured(v, a.heal * rank_power(u))
					v.mend_by = u.id
					v.mend_until = tick + int(maxf(a.get("cd", 0.0), a.get("energy", 0.0) / D.ENERGY.regen) * TICK_HZ)
		"dominate":
			_dominate(u, mark, a)
		"copy":
			_copy(u, mark, a)
		"dig":
			_dig(u, at, a)
		"shield":
			for v: Dictionary in units:
				if v.room == u.room and v.pos.distance_to(u.pos) <= a.radius:
					v.ward = maxf(v.ward if v.ward_t > 0.0 else 0.0, a.soak * rank_power(u))
					v.ward_t = a.time
		"fear":
			for b: Dictionary in near(u.pos, a.radius):
				if unbowed(b.kind):
					continue
				b.fear = a.time
				b.target = -1
				b.taunt_t = 0.0
		"nova", "quake" when a.has("lands"):
			zones.append({"kind": a.name, "owner": u.id, "pos": u.pos, "radius": a.radius, "dmg": a.dmg * power, "t": float(a.lands), "stun": a.stun, "low": a.get("hits", "") == "ground", "spell": true})
		"nova", "quake":
			for b: Dictionary in _low(near(u.pos, a.radius)) if a.get("hits", "") == "ground" else near(u.pos, a.radius):
				if not unbowed(b.kind):
					b.stun = maxf(b.stun, a.stun)
				_hurt_bug(b, a.dmg * power, 1.0, true)
		"build":
			if state == "build" and a.get("rebuild", false):
				turrets = turrets.filter(func(o: Dictionary) -> bool: return o.id != u.get("built", -1))
			var hp: float = D.TURRETS[a.turret].hp * rank_power(u)
			# On a plinth it hits harder and stands for the whole round.
			var plinth := feature_at(at) == "plinth"
			var life: float = 1e6 if plinth else a.life
			var t := {"id": _id(), "kind": a.turret, "pos": at, "hp": hp, "max_hp": hp, "cd": 0.0, "life": life, "max_life": life,
				"aim": 0.0, "firing": false, "beam": Vector2.ZERO, "room": room_at(at), "plinth": plinth, "owner": u.id,
				"power": rank_power(u) * (D.FEATURES.plinth.power if plinth else 1.0)}
			turrets.append(t)
			_ids[t.id] = t
			u.built = t.id
			events.append({"type": "place", "id": t.id, "kind": t.kind, "pos": t.pos})
		"rampart":
			var along := _flow_dir(at)
			if along == Vector2.ZERO:
				along = Vector2.RIGHT
			var across := along.orthogonal()
			var n := int(a.len / 0.6)
			for i in n + 1:
				var p: Vector2 = at + across * (i - n / 2.0) * 0.6
				if walkable(Vector2i(p.floor())):
					turrets.append({"id": _id(), "kind": "stone", "maker": u.kind, "pos": p, "hp": a.hp / (n + 1), "max_hp": a.hp / (n + 1), "cd": 0.0, "life": a.time, "aim": 0.0, "firing": false})
		_:
			for kit: GDScript in KITS:
				kit.use(self, u, a, at, power)
	return true


func _bug_near(at: Vector2) -> Dictionary:
	if aimed_at != -1:
		return find(aimed_at)
	var best := {}
	var bd := INF
	for b: Dictionary in near(at, D.PICK):
		var d: float = b.pos.distance_to(at) - D.BUGS[b.kind].r
		if d < bd and room_at(b.pos) >= 0:
			bd = d
			best = b
	return best


## The troop nearest `at` that can be copied: not a hero, not another copy.
func _ally_near(u: Dictionary, at: Vector2) -> Dictionary:
	if aimed_at != -1:
		return find(aimed_at)
	var best := {}
	var bd := D.PICK
	for v: Dictionary in units:
		var d: float = v.pos.distance_to(at) - ustats(v).r
		if d < bd and v.id != u.id and v.room == u.room and v.hp > 0.0 and not v.champion and not v.has("expires"):
			bd = d
			best = v
	return best


## The bug changes sides, with the share of health it had left.
func _dominate(u: Dictionary, b: Dictionary, a: Dictionary) -> void:
	bugs.erase(b)
	_ids.erase(b.id)
	var t := _add_unit(D.BUGS[b.kind].thrall, b.pos, u.rank, room_at(b.pos))
	t.pos = b.pos
	t.hp = t.max_hp * b.hp / b.max_hp
	t.expires = float(a.time)
	_send_out(t)


## A second one of an ally beside it, for a while. It takes orders from nobody and holds its ground.
func _copy(u: Dictionary, v: Dictionary, a: Dictionary) -> void:
	var t := _add_unit(v.kind, v.pos, v.rank, v.room)
	t.moded = v.moded
	t.mode_to = v.moded
	t.mark = v.mark
	_refit(t)
	t.max_hp *= a.hp
	t.hp = t.max_hp
	t.ghost = true
	t.expires = float(a.time)


## The digger takes the ground allies nearest it down with it, up to `n`, and they come up round `at`.
func _dig(u: Dictionary, at: Vector2, a: Dictionary) -> void:
	var crew: Array = units.filter(func(v: Dictionary) -> bool: return v.id != u.id and v.room == u.room and not v.air and not v.moded and v.shift <= 0.0 \
		and not v.has("expires") and ustats(v).speed > 0.0 and v.pos.distance_to(u.pos) <= a.radius)
	crew.sort_custom(func(x: Dictionary, y: Dictionary) -> bool:
		var dx: float = x.pos.distance_squared_to(u.pos)
		var dy: float = y.pos.distance_squared_to(u.pos)
		return dx < dy if dx != dy else x.id < y.id)
	crew = [u] + crew.slice(0, int(a.n))
	var r := room_at(at)
	for i in crew.size():
		var to := at + Vector2.from_angle(i * 2.4) * (0.45 * sqrt(i))
		_go_under(crew[i], to if room_at(to) == r and walkable(Vector2i(to.floor())) else at, a.speed)


## Whether an ability waits for a spot (seed hop always does).
static func aimed(a: Dictionary) -> bool:
	return a.get("aim", false) or a.get("name", "") == "hop"


## A leap to `at`, over walls and gaps, into any room it reaches.
func _hop(u: Dictionary, at: Vector2, a: Dictionary, which: int) -> bool:
	var r := room_at(at)
	if not u.air and (r < 0 or not walkable(Vector2i(at.floor()))):
		r = u.room
		at = room_point(r, at)
	if u.pos.distance_to(at) < 0.3:
		return false
	_pay(u, which, a)
	events.append({"type": "cast", "id": u.id, "kind": u.kind, "ability": "hop", "pos": at, "from": u.pos})
	_blink(u, at, r)
	return true


## A unit is at `at` in room `r` from one moment to the next.
func _blink(u: Dictionary, at: Vector2, r: int) -> void:
	u.pos = at
	u.last = at
	if not u.air:
		u.room = r
	u.queue.clear()
	u.order = _rest(at)
	u.wind = 0.0


## Chips a roll costs.
func roll_cost() -> int:
	return roundi(D.ROLL_COST * (1.0 - perk("roll")))


## Basic gacha: drops a random bundle of what this run has unlocked into every room, each
## room rolling its own.
func roll() -> bool:
	if chips < roll_cost() or over() or state == "draft" or rooms.is_empty():
		return false
	var pool := bundles()
	if pool.is_empty():
		return false
	var weights := PackedFloat32Array()
	for name: String in pool:
		weights.append(float(pool[name].w))
	chips -= roll_cost()
	for room: int in homes():
		var name: String = pool.keys()[rng.rand_weighted(weights)]
		var b: Dictionary = pool[name]
		var at := landing(room)
		var n := 0
		for kind: String in b.get("units", {}):
			for k in b.units[kind]:
				# Spread the drop so a bundle lands as a crowd, not one stack.
				var p := at + Vector2.from_angle(n * 2.4) * (0.3 + 0.18 * sqrt(n))
				_add_unit(kind, p if room_at(p) == room else at, 1, room)
				n += 1
		for kind: String in b.get("effects", []):
			_apply_effect(kind)
		events.append({"type": "roll", "bundle": name, "room": room, "pos": at})
	return true


## What a roll can give this round: every pack bundle whose units are all unlocked, and for each
## unlocked kind none of those holds, a bundle of that kind alone, so every unlock can drop.
func bundles() -> Dictionary:
	var out := {}
	var held := {}
	for name: String in D.BUNDLES:
		var b: Dictionary = D.BUNDLES[name]
		if b.from <= round and b.units.keys().all(allows) and not b.units.keys().any(too_late):
			out[name] = b
			for k: String in b.units:
				held[k] = true
	for kind: String in unlocked:
		if held.has(kind) or not D.UNITS.has(kind) or D.CHAMPIONS.has(kind) or too_late(kind):
			continue
		var brood: int = D.UNITS[kind].get("brood", 1)
		var n := clampi(roundi(D.SOLO_BUNDLE / float(D.UNITS[kind].get("shop", 225))), 1, 8) * brood
		out[D.UNITS[kind].get("name", kind)] = {"from": 1, "w": 6, "units": {kind: n}}
	return out


## Whether a kind that pays off only next round (a Hero Egg) comes in the last one, or in any from `from` on.
func too_late(kind: String, from := D.ROUNDS) -> bool:
	return round >= from and D.stats(kind).get("passive", {}).has("incubate")


## Chips buy one of a troop on the menu (or its `brood`) for every room, for one price.
func buy(kind: String) -> bool:
	if not kind in menu or chips < D.price(kind) or too_late(kind) or over() or state == "draft" or rooms.is_empty():
		return false
	chips -= D.price(kind)
	for room: int in homes():
		for i in D.UNITS[kind].get("brood", 1):
			_add_unit(kind, landing(room), 1, room)
	events.append({"type": "buy", "kind": kind})
	return true


## Unlocked kinds the menu is drawn from.
func _for_sale() -> Array:
	return D.basics().filter(allows)


## Draws the unit menu, kept in load order.
func _draw_menu() -> void:
	var all := _for_sale()
	var pool := all.duplicate()
	menu.clear()
	while menu.size() < D.MENU and not pool.is_empty():
		menu.append(pool.pop_at(rng.randi_range(0, pool.size() - 1)))
	menu = all.filter(func(k: String) -> bool: return k in menu)


## Chips for the next new menu.
func reroll_cost() -> int:
	return D.REROLL * (rerolls + 1)


## Whether a new menu could show anything new, and can be paid for.
func can_reroll() -> bool:
	return chips >= reroll_cost() and not over() and state != "draft" and _for_sale().size() > D.MENU


## Chips for a new unit menu; every one in a run costs more than the last.
func reroll() -> bool:
	if not can_reroll():
		return false
	chips -= reroll_cost()
	rerolls += 1
	_draw_menu()
	return true


func _apply_effect(kind: String) -> void:
	if kind == "renew":
		for u: Dictionary in all_units():
			u.hp = u.max_hp
	else:
		for key: String in D.EFFECTS[kind]:
			buffs[key] += D.EFFECTS[kind][key]
		if D.EFFECTS[kind].has("hp"):
			for u: Dictionary in all_units():
				var was: float = u.max_hp
				u.max_hp = unit_stat(u, "hp")
				u.hp += u.max_hp - was


## Hero gacha: chips for a random unlocked hero of `tier` in every room, each room rolling its own.
func summon(tier: int) -> bool:
	var kinds := heroes(tier)
	if chips < hero_cost(tier) or kinds.is_empty() or over() or state == "draft" or rooms.is_empty():
		return false
	chips -= hero_cost(tier)
	for room: int in homes():
		var u := _add_unit(kinds[rng.randi_range(0, kinds.size() - 1)], landing(room), 1, room)
		events.append({"type": "summon", "id": u.id, "kind": u.kind, "pos": u.pos})
	return true


## Heroes of `tier` this run has unlocked.
func heroes(tier: int) -> Array:
	var kinds: Array = []
	for k: String in D.CHAMPIONS:
		if D.CHAMPIONS[k].tier == tier and allows(k):
			kinds.append(k)
	return kinds


## Chips turn one unit into one of its kind's paths for good: it keeps its health share, rank,
## room and orders. Variants have no further paths.
func specialize(id: int, variant: String) -> bool:
	var u := _unit(id)
	if u.is_empty() or over() or not variant in D.stats(u.kind).get("paths", []):
		return false
	var cost: int = D.stats(variant).cost
	if chips < cost:
		return false
	chips -= cost
	var share: float = u.hp / u.max_hp
	u.kind = variant
	u.stim = 0.0
	if not D.stats(variant).has("mode"):
		u.moded = false
		u.mode_to = false
		u.shift = 0.0
	u.air = D.stats(variant).get("air", false)
	u.max_hp = unit_stat(u, "hp")
	u.hp = share * u.max_hp
	u.max_bark = _max_bark(u)
	u.bark = minf(u.bark, u.max_bark)
	events.append({"type": "specialize", "id": u.id, "kind": variant, "pos": u.pos})
	return true


## Switches a unit's mode (a howitzer's siege) on or off. In the build phase it is instant;
## during a wave the unit spends the mode's `time` changing over, rooted and not firing.
## A mode with a `circle` (a bomber's) covers the spot `at`, by default on the bugs' way in; giving
## another spot while it is on moves the circle.
func set_mode(id: int, on: bool, at := Vector2.INF) -> bool:
	var u := _unit(id)
	if u.is_empty() or over() or not D.stats(u.kind).has("mode"):
		return false
	var ring: Dictionary = D.stats(u.kind).mode.get("circle", {})
	if on and not ring.is_empty():
		if at == Vector2.INF:
			at = rooms[u.room].mouth if u.room >= 0 and u.room < rooms.size() else u.pos
		u.mark = u.pos + (at - u.pos).limit_length(ring.reach)
		if u.moded and u.shift <= 0.0:
			u.target = -1
			return true
	if (u.mode_to if u.shift > 0.0 else u.moded) == on:
		return false
	u.mode_to = on
	u.queue.clear()
	u.order = {"type": "hold", "at": u.pos, "target": -1} if on and not D.stats(u.kind).mode.get("walks", false) else _rest(u.pos)
	u.wind = 0.0
	u.walking = false
	if state != "wave":
		u.moded = on
		u.shift = 0.0
		_refit(u)
	else:
		u.shift = D.stats(u.kind).mode.time
	events.append({"type": "mode", "id": u.id, "kind": u.kind, "on": on, "pos": u.pos})
	return true


func _max_bark(u: Dictionary) -> float:
	return float(ustats(u).get("bark", 0.0)) * rank_power(u)


## A transport drops everyone it carries around itself, onto the floor of the room under it.
func unload(id: int) -> bool:
	var h := _unit(id)
	if h.is_empty() or h.cargo.is_empty() or over() or room_at(h.pos) < 0:
		return false
	_drop(h, room_at(h.pos))
	return true


func _drop(h: Dictionary, r: int) -> void:
	var at := room_point(r, h.pos)
	var n := 0
	var wide: float = 0.0 if h.air or h.hp <= 0.0 else ustats(h).r # round one that stands on the ground, not under it
	for p: Dictionary in h.cargo:
		var spot := at + Vector2.from_angle(n * 2.4) * (0.3 + 0.3 * sqrt(n) + wide)
		if room_at(spot) != r:
			spot = room_point(r, spot)
		n += 1
		_put_back(p, spot, r)
	events.append({"type": "unload", "id": h.id, "kind": h.kind, "pos": at, "n": h.cargo.size()})
	h.cargo.clear()


## A unit that was off the board stands at `at` in room `r`, idle.
func _put_back(u: Dictionary, at: Vector2, r: int) -> void:
	u.pos = at
	u.last = at
	u.room = r
	u.erase("shade")
	u.erase("rides")
	u.queue.clear()
	u.order = _rest(at)
	u.target = -1
	u.walking = false
	u.wind = 0.0
	units.append(u)
	_ids[u.id] = u


## A digger goes under and surfaces in another room after distance / speed seconds.
func tunnel(id: int, at: Vector2) -> bool:
	var u := _unit(id)
	if over() or not can_tunnel(u):
		return false
	var to := tunnel_spot(u, at)
	if to.x < 0:
		return false
	_go_under(u, to, D.TUNNEL_SPEED * minf(1.0, D.TUNNEL_R / ustats(u).r))
	return true


func _go_under(u: Dictionary, to: Vector2, speed: float) -> void:
	var time: float = maxf(0.5, u.pos.distance_to(to) / speed)
	units.erase(u)
	_ids.erase(u.id)
	away.append({"unit": u, "t": time, "time": time, "from": u.pos, "to": to, "room": room_at(to)})
	events.append({"type": "burrow", "id": u.id, "kind": u.kind, "pos": u.pos, "to": to})


## Units underground count down, then come back on the board.
func _update_away() -> void:
	var back: Array = []
	for a: Dictionary in away:
		a.t -= DT
		if a.t <= 0.0:
			back.append(a)
	for a: Dictionary in back:
		away.erase(a)
		var u: Dictionary = a.unit
		_put_back(u, room_point(a.room, a.to), a.room)
		events.append({"type": "surface", "id": u.id, "kind": u.kind, "pos": u.pos})


## Bark comes back once nothing has hit it for a while, and slower but all the time beside a Heartwood.
func _grow_bark(u: Dictionary) -> void:
	if u.max_bark <= 0.0:
		return
	u.bark_t += DT
	if u.bark < u.max_bark:
		var rate: float = D.BARK_RATE if u.bark_t >= D.BARK_DELAY else fed(u)
		u.bark = minf(u.max_bark, u.bark + u.max_bark * rate * DT)


## A cell a turret may stand on: any floor in the rooms and halls, clear of bugs and of turrets but the
## one with id `but`, and neither at the hive's door nor in the nest's yard. Units step aside.
func can_place(c: Vector2i, but := -1) -> bool:
	if not walkable(c) or nest_yard.has_point(c) or Vector2(c).distance_to(hive.floor()) < 1.9:
		return false
	var at := Vector2(c) + Vector2(0.5, 0.5)
	for list: Array in [bugs, turrets]:
		for x: Dictionary in list:
			if x.id != but and x.pos.distance_to(at) < 0.7:
				return false
	return true


## The cell a turret aimed at `at` goes on, in any room: that very cell, or the nearest free one
## within TURRET_SNAP tiles; x is -1 when there is none.
func _build_spot(u: Dictionary, at: Vector2) -> Vector2i:
	var own: int = u.get("built", -1) if state == "build" else -1 # about to move, so not in the way
	var c := Vector2i(at.floor())
	if can_place(c, own):
		return c
	var best := Vector2i(-1, -1)
	var bd := TURRET_SNAP
	for dy in range(-2, 3):
		for dx in range(-2, 3):
			var k := c + Vector2i(dx, dy)
			var d := (Vector2(k) + Vector2(0.5, 0.5)).distance_to(at)
			if d < bd and can_place(k, own):
				bd = d
				best = k
	return best


func ready() -> void:
	if state == "build":
		_start_wave()


## Rounds held: every one after a win, the ones before the last otherwise.
func survived() -> int:
	return D.ROUNDS if state == "won" else round - 1


## Unlock picks a finished run earns: one, and one more for every UNLOCK_EVERY rounds held.
func unlock_picks() -> int:
	return 1 + survived() / D.UNLOCK_EVERY


## Up to UNLOCK_OFFER base kinds not in `owned`, drawn with the run's rng.
func unlock_offer(owned: Array) -> Array:
	var pool: Array = D.base_kinds().filter(func(k: String) -> bool: return not k in owned)
	var out: Array = []
	while out.size() < D.UNLOCK_OFFER and not pool.is_empty():
		out.append(pool.pop_at(rng.randi_range(0, pool.size() - 1)))
	return out


# --- the tick ---

func step() -> void:
	if over() or state == "draft":
		return
	tick += 1
	# The view takes events after each step; a long run with no reader must not pile them up.
	if events.size() > 4000:
		events.clear()
	if state == "wave":
		_spawn()
	_fill_buckets()
	for list: Array in [units, bugs]:
		for x: Dictionary in list:
			x.was = x.pos
	_move_bugs()
	_passives()
	_move_units()
	_collide()
	_push_off_hive()
	_keep_in_rooms()
	_solid()
	_update_turrets()
	_update_hive()
	_update_shots()
	_update_zones()
	_update_away()
	_reap()
	if state == "wave" and _queue.is_empty() and bugs.is_empty():
		_end_round()


func _id() -> int:
	_next_id += 1
	return _next_id


func _unit(id: int) -> Dictionary:
	var u: Dictionary = _ids.get(id, {})
	return u if u.has("rank") else {}


func _add_unit(kind: String, at: Vector2, rank := 1, room := -2) -> Dictionary:
	if room == -2:
		room = room_at(at)
	var spot := at + Vector2(rng.randf_range(-0.6, 0.6), rng.randf_range(-0.6, 0.6))
	if not walkable(Vector2i(spot.floor())) or (room >= 0 and room_at(spot) != room):
		spot = at
	var u := {"id": _id(), "kind": kind, "rank": rank, "pos": spot, "was": spot, "hp": 0.0, "max_hp": 0.0, "cd": 0.0, "ab": 0.0,
		"brace": 0.0, "aim": 0.0, "firing": false, "target": -1, "stuck": 0.0, "still": 0.0, "trod": spot, "champion": D.CHAMPIONS.has(kind), "air": D.stats(kind).get("air", false), "room": room, "last": spot,
		"moded": false, "mode_to": false, "shift": 0.0, "aura_dmg": 0.0, "aura_rate": 0.0, "aura_armor": 0.0, "aura_cut": 0.0, "aura_charge": 0.0, "aura_speed": 0.0, "aura_heal": 0.0, "taunt_cd": 0.0,
		"energy": D.ENERGY.start, "stim": 0.0, "dash": 0.0, "dash_cd": 0.0, "out": 0.0, "lock": 0.0, "locked": -1, "ward": 0.0, "ward_t": 0.0, "ward_cd": 0.0, "lay_cd": 0.0, "veil": 0.0, "mark": spot, "heat": 0.0, "beam": -1,
		"order": _rest(spot), "queue": [], "wind": 0.0, "face": 0.0, "push": 1.0, "walking": false, "returning": false, "heal_by": -1, "heal_tick": -9, "mend_by": -1, "mend_until": 0, "best": INF, "since": 0.0,
		"cargo": [], "bark": 0.0, "max_bark": 0.0, "bark_t": 0.0,
		"way": Vector2.INF, "way_to": Vector2i(-1, -1), "way_t": 0, "left": INF}
	u.max_hp = unit_stat(u, "hp")
	u.hp = u.max_hp
	u.max_bark = _max_bark(u)
	u.bark = u.max_bark
	units.append(u)
	_ids[u.id] = u
	events.append({"type": "join", "id": u.id, "kind": kind, "pos": u.pos, "rank": rank})
	if not u.champion:
		_merge(kind, rank)
	return u


## One that `u` brings, or that stands in for it: as strong for its kind as `u` is for its own. Here everybody of a rank is.
func _add_like(_u: Dictionary, kind: String, at: Vector2, rank := 1, room := -2) -> Dictionary:
	return _add_unit(kind, at, rank, room)


## Three of a kind at one rank fold into one of the next rank, where the first of them stood.
func _merge(kind: String, rank: int) -> void:
	var same: Array = units.filter(func(u: Dictionary) -> bool: return u.kind == kind and u.rank == rank)
	if D.MERGE <= 0 or same.size() < D.MERGE or rank >= 3:
		return
	var keep: Dictionary = same[0]
	for i in D.MERGE:
		units.erase(same[i])
	var u := _add_unit(kind, keep.pos, rank + 1)
	u.order = keep.order
	events.append({"type": "merge", "id": u.id, "kind": kind, "pos": u.pos, "rank": rank + 1})


func _start_wave() -> void:
	state = "wave"
	_queue = Horde.waves(round, waves_in(round))
	graves.clear()
	_spawn_t = 0.0
	_wave_t = 0.0
	_due = 0
	wave = 0
	events.append({"type": "wave", "round": round})


func _end_round() -> void:
	# What the reset takes away, for the view to show falling.
	var fallen := {"units": units.duplicate() if D.ROUND_RESETS else [], "turrets": turrets.duplicate()}
	var paid := 0
	nursery.clear()
	for u: Dictionary in units:
		if u.hp > 0.0 and too_late(u.kind, 0):
			nursery.append({"pos": u.pos, "room": u.room})
			fallen.units.erase(u)
		for kit: GDScript in MORE:
			paid += kit.dues(self, u)
	turrets.clear()
	zones.clear()
	shots.clear()
	graves.clear()
	if D.ROUND_RESETS:
		units.clear()
		away.clear()
		roots.clear()
		chips = int(chips * minf(1.0, D.CARRY + perk("carry")))
		for k: String in buffs:
			buffs[k] = perk(k)
	_index()
	for u: Dictionary in all_units():
		u.hp = minf(u.max_hp, u.hp + u.max_hp * 0.5)
		u.ab = 0.0
	chips += paid
	events.append({"type": "cleared", "round": round, "units": fallen.units, "turrets": fallen.turrets})
	if round >= D.ROUNDS:
		state = "won"
		return
	round += 1
	state = "draft"
	_offer()
	# Builders set their turrets back where they stood, waiting for the next wave.
	for u: Dictionary in units:
		if u.has("post") and ustats(u).get("ability", {}).get("name", "") == "build":
			_use(u, u.post)
	if not D.RELICS:
		_open_round()


func _stipend() -> int:
	return D.CHIPS_PER_ROUND[mini(round, D.CHIPS_PER_ROUND.size()) - 1] + (0 if D.RELICS else D.RELIC_PAY)


## A wave is called every WAVE_EVERY seconds, cleared or not, and bursts out of the nest as one pack:
## each bug on the free spot nearest to it, one every SPAWN_GAP.
func _spawn() -> void:
	if _queue.size() > _due:
		_wave_t -= DT
		if _wave_t <= 0.0:
			_wave_t += D.WAVE_EVERY
			_due = mini(_due + D.WAVE_SIZE, _queue.size())
			_tried.clear()
			wave += 1
	_spawn_t = maxf(_spawn_t - DT, -DT)
	while _due > 0 and _spawn_t <= 0.0:
		var at := _spawn_spot(D.BUGS[_queue[0]].r)
		if at != Vector2.INF:
			_due -= 1
			_spawn_t += D.SPAWN_GAP
			_add_bug(_queue.pop_front(), at)
			# The buckets are from the last tick; the next one out must see this one.
			_file(bugs[-1])
			continue
		# No room for a big one: a plain zombie of the same wave goes first.
		var small := _queue.slice(0, _due).find("basic")
		if small <= 0:
			_tried.clear()
			_spawn_t = D.SPAWN_WAIT
			return
		_queue[small] = _queue[0]
		_queue[0] = "basic"


## The free spot nearest the nest for a body of radius `r`, or INF when its yard is full.
func _spawn_spot(r: float) -> Vector2:
	var spots := Horde.spots()
	var yard := Rect2(nest_yard).grow(-r)
	for i in range(_tried.get(r, 0), spots.size()):
		var at := nest + spots[i] + Vector2(rng.randf_range(-0.12, 0.12), rng.randf_range(-0.12, 0.12))
		if yard.has_point(at) and near(at, r - 0.1).is_empty():
			_tried[r] = i + 1
			return at
	_tried[r] = spots.size()
	return Vector2.INF


func _add_bug(kind: String, at: Vector2) -> void:
	var s: Dictionary = D.BUGS[kind]
	var b := {"id": _id(), "kind": kind, "pos": at, "hp": s.hp, "max_hp": s.hp, "cd": 0.0, "stun": 0.0, "slow": 0.0,
		"slow_t": 0.0, "target": -1, "taunt": -1, "taunt_t": 0.0, "passed": 0, "aim": 0.0, "look": rng.randi_range(0, 9), "biting": false}
	bugs.append(b)
	_ids[b.id] = b


func _file(b: Dictionary) -> void:
	var at: Vector2 = b.pos
	if at.x < 0.0 or at.y < 0.0 or at.x >= size.x or at.y >= size.y or _bucket.is_empty():
		return
	var k := int(at.x) + int(at.y) * size.x
	if _bucket[k] == null:
		_bucket[k] = [b]
	else:
		_bucket[k].append(b)


func _fill_buckets() -> void:
	_bucket.resize(size.x * size.y)
	_bucket.fill(null)
	for b: Dictionary in bugs:
		_file(b)
	_prey = (units + turrets).filter(func(x: Dictionary) -> bool: return x.hp > 0.0 and not ignored(x))
	_prey_at.resize(_prey.size())
	_prey_r.resize(_prey.size())
	for i in _prey.size():
		_prey_at[i] = _prey[i].pos
		_prey_r[i] = _radius(_prey[i])
		_prey_box = Rect2(_prey_at[0], Vector2.ZERO) if i == 0 else _prey_box.expand(_prey_at[i])
	_prey_box = _prey_box.grow(SIGHT_MOST) if not _prey.is_empty() else Rect2()


# --- bugs ---

func _move_bugs() -> void:
	for b: Dictionary in bugs:
		var s: Dictionary = D.BUGS[b.kind]
		b.cd -= DT
		b.taunt_t -= DT
		b.slow_t -= DT
		if b.has("expose_t"):
			b.expose_t -= DT
		if b.has("sore_t"):
			b.sore_t -= DT
		if b.has("pin"):
			b.pin -= DT
		if b.has("stasis"):
			b.stasis -= DT
		if b.get("lift", 0.0) > 0.0:
			# Held off the ground: it can do nothing, and nothing on the floor touches it.
			b.lift -= DT
			b.biting = false
			b.stuck = false
			continue
		if b.stun > 0.0:
			b.stun -= DT
			continue
		if b.has("spell") and MORE.any(func(kit: GDScript) -> bool: return kit.spelled(self, b, s)):
			continue
		if b.get("fear", 0.0) > 0.0:
			# Scared: back the way it came.
			b.fear -= DT
			b.biting = false
			b.stuck = false
			var away_dir := -_way_on(b)
			if away_dir != Vector2.ZERO:
				b.aim = away_dir.angle()
				_bug_step(b, away_dir * s.speed * DT)
			continue
		if b.target == -1 and not b.biting and _dozes(b):
			continue
		Horde.tick(self, b, s)
		var foe := _bug_target(b, s)
		b.biting = false
		var speed := bug_speed(b)
		# Charge: once per bug, a short dash at the first squad body it goes for.
		if b.get("lunge", 0.0) > 0.0:
			b.lunge -= DT
			speed *= D.LUNGE.speed
		if not foe.is_empty():
			var gap: float = b.pos.distance_to(foe.pos) - s.r - _radius(foe)
			var dir := _bug_way(b, s, foe)
			b.aim = dir.angle()
			if round >= D.CHARGE_ROUND and not b.has("lunge") and gap < D.LUNGE.range and not b.has("detour"):
				b.lunge = D.LUNGE.time
				events.append({"type": "lunge", "pos": b.pos})
			if gap <= s.reach:
				b.biting = true
				b.aim = (foe.pos - b.pos).angle()
				if b.cd <= 0.0:
					b.cd = 1.0 / s.rate
					var dmg: float = s.dmg + (s.get("bonus", {}).get(D.stats(foe.kind).get("weight", ""), 0.0) if foe.has("rank") else 0.0)
					if not Horde.strike(self, b, s, foe, dmg):
						_hurt_squad(foe, dmg, b)
					events.append({"type": "bite", "id": b.id, "target": foe.id, "kind": b.kind, "pos": b.pos, "to": foe.pos, "ranged": s.reach > 1.0})
				continue
			if not _dozes(b) and not Horde.waits(self, b, s):
				_bug_step(b, dir * speed * DT)
		elif b.pos.distance_to(hive) - s.r - HIVE_R <= s.reach:
			b.biting = true
			b.aim = (hive - b.pos).angle()
			if b.cd <= 0.0:
				b.cd = 1.0 / s.rate
				_hurt_hive(s.dmg)
				events.append({"type": "bite", "id": b.id, "target": -1, "kind": b.kind, "pos": b.pos, "to": hive, "ranged": s.reach > 1.0})
		elif Horde.waits(self, b, s):
			continue
		elif s.get("air", false):
			b.aim = (_next_stop(b) - b.pos).angle()
			_bug_step(b, Vector2.from_angle(b.aim) * speed * DT)
		elif not _dozes(b):
			var dir := _way_on(b)
			if dir != Vector2.ZERO:
				b.aim = dir.angle()
			# Cut off at a sandbag corner, it heads for the next cell instead.
			if not _bug_step(b, dir * speed * DT):
				_bug_step(b, _way_on(b, true) * speed * DT)


## How fast a bug walks now, slows, tar and artifacts counted, but not its charge.
func bug_speed(b: Dictionary) -> float:
	var s: Dictionary = D.BUGS[b.kind]
	var speed: float = (s.speed + (D.CHARGE_SPEED if round >= D.CHARGE_ROUND else 0.0)) * (1.0 - b.slow if b.slow_t > 0.0 else 1.0) * (1.0 - perk("slow"))
	if feature_at(b.pos) == "tar" and not s.get("air", false):
		speed *= 1.0 - D.FEATURES.tar.slow
	return speed


## Where one that flies heads: the middle of the next room on the bugs' way, then the hive. It goes over
## walls, but round the loop like the rest.
func _next_stop(b: Dictionary) -> Vector2:
	var left := flow_at(b.pos)
	if left < INF:
		b.leg = rooms.size()
		while b.leg > 0 and flow_at(rooms[b.leg - 1].centre) > left - 2.0:
			b.leg -= 1
	return rooms[b.leg - 1].centre if b.get("leg", 0) > 0 else hive


## A bug stuck in a jam rests and only tries again now and then, so big crowds stand still and cheap.
func _dozes(b: Dictionary) -> bool:
	return b.get("stuck", false) and (tick + b.id) % 4 != 0


## Whether a bug that has just moved is stuck: one that got nowhere since its last check is, until
## it walks freely twice in a row.
func _check_stuck(b: Dictionary) -> void:
	if b.get("stuck", false):
		var step: float = D.BUGS[b.kind].speed * DT
		b.free = b.free + 1 if (b.pos - b.was).dot(Vector2.from_angle(b.aim)) > step * 0.6 else 0
		if b.free >= 2:
			b.stuck = false
			b.mark = b.pos
	elif (tick + b.id) % 10 == 0:
		b.stuck = b.has("mark") and b.pos.distance_to(b.mark) < 0.15
		b.free = 0
		b.mark = b.pos


## Moves a bug by `d`, sliding along sandbags and walls; false if it hardly moved.
func _bug_step(b: Dictionary, d: Vector2) -> bool:
	if b.get("pin", 0.0) > 0.0:
		return true
	var was: Vector2 = b.pos
	if D.BUGS[b.kind].get("air", false):
		b.pos = (was + d).clamp(Vector2.ONE, Vector2(size) - Vector2.ONE)
		return true
	b.pos = _slide(was, was + d, D.BUGS[b.kind].r, true)
	return was.distance_to(b.pos) > d.length() * 0.3


func _bug_target(b: Dictionary, s: Dictionary) -> Dictionary:
	if b.get("hunted", 0.0) > Horde.BORED:
		b.target = -1
		return {}
	if b.taunt_t > 0.0:
		var t := _unit(b.taunt)
		if not t.is_empty() and (not t.air or Horde.hits_air(s)) and (s.get("air", false) or t.air or room_at(t.pos) == room_at(b.pos) or _walks_to(b, s, t)):
			return t
	var reach: float = maxf(s.get("hunts", D.AGGRO), s.reach + 0.6)
	var sky: float = reach if Horde.hits_air(s) else -INF # how far it goes for a flyer
	var sore: bool = b.get("sore_t", 0.0) > 0.0
	var keep := {}
	if b.target != -1:
		keep = _squad_body(b.target)
		if not keep.is_empty() and (sore and b.target == b.sore or keep.pos.distance_to(b.pos) <= (sky if keep.get("air", false) else reach) + 1.0) and (tick + b.id) % 12 != 0:
			return keep
		# One that went behind a wall is still its prey, or it would turn back and forth at the corner.
		if not keep.is_empty() and (not _same_room(b, keep) or keep.get("air", false) or keep.pos.distance_to(b.pos) > reach + 1.0):
			keep = {}
	elif (tick + b.id) % 4 != 0:
		return {}
	var best := {}
	var bd := INF
	var here: Vector2 = b.pos
	var most := (reach + 1.25) * (reach + 1.25)
	for i in (_prey_at.size() if _prey_box.has_point(here) else 0):
		var gap := _prey_at[i].distance_squared_to(here)
		# Farther than the best so far, by a margin for what moved since the tick began.
		if gap > most or gap > (bd + _prey_r[i] + 0.5) * (bd + _prey_r[i] + 0.5):
			continue
		var t: Dictionary = _prey[i]
		if t.hp <= 0.0:
			continue
		var d: float = t.pos.distance_to(here) - _prey_r[i]
		if d >= bd:
			continue
		# One that flies passes over the fighters for whoever stands behind them.
		if s.has("hunts") and t.has("rank") and not t.get("air", false) and D.stats(t.kind).role == "melee":
			continue
		if d < (sky if t.get("air", false) else reach) and d < bd and (d - s.r <= s.reach or _walks_to(b, s, t)):
			bd = d
			best = t
	if best.is_empty() and sore:
		var t := _squad_body(b.sore)
		if not t.is_empty() and (not t.air or Horde.hits_air(s)) and (_same_room(b, t) or _walks_to(b, s, t)):
			best = t
	if best.is_empty():
		best = keep
	b.target = best.get("id", -1)
	return best


func _same_room(b: Dictionary, t: Dictionary) -> bool:
	return room_at(b.pos) >= 0 and room_at(b.pos) == room_at(t.pos)


## Whether bug `b` can walk straight up to `t`, or it would push against the wall between them.
func _walks_to(b: Dictionary, s: Dictionary, t: Dictionary) -> bool:
	if s.get("air", false) or t.get("air", false):
		return true
	if _no_rock(b.pos, t.pos):
		return true
	var touch: Vector2 = t.pos + (b.pos - t.pos).limit_length(s.r + _radius(t))
	var body := minf(s.r, D.WALL_R)
	# A wide body's edge can touch across a one-cell wall that keeps its middle out of reach.
	return _clear_line(b.pos, touch, body - 0.03) and _clearance(touch, body, true) >= body - s.reach


## Which way bug `b` goes for `foe`: straight, or round the wall between them.
func _bug_way(b: Dictionary, s: Dictionary, foe: Dictionary) -> Vector2:
	var straight: Vector2 = (foe.pos - b.pos).normalized()
	if s.get("air", false) or foe.get("air", false):
		b.erase("detour")
		return straight
	if (tick + b.id) % 3 != 0 and b.has("detour"):
		return (b.detour - b.pos).normalized()
	b.erase("detour")
	var room := room_at(b.pos)
	if room < 0 or room != room_at(foe.pos) or _walks_to(b, s, foe):
		return straight
	var c := Vector2i(b.pos.floor())
	var n := _next_cell(_field(Vector2i(foe.pos.floor()), room), c, true)
	if n == c:
		return straight
	b.detour = Vector2(n) + Vector2(0.5, 0.5)
	return (b.detour - b.pos).normalized()


func _squad_body(id: int) -> Dictionary:
	var x: Dictionary = _ids.get(id, {})
	return x if not x.has("slow") and x.get("hp", 0.0) > 0.0 and not ignored(x) else {}


func _radius(x: Dictionary) -> float:
	if x.has("rank"):
		return D.stats(x.kind).r
	if x.has("wide"):
		return x.wide
	if x.has("life"):
		return STONE_R if x.kind == "stone" else D.TURRETS.get(x.kind, {}).get("r", TURRET_R)
	return D.BUGS[x.kind].r


## Bugs bite the hive like any body; at 0 hit points the run is lost.
func _hurt_hive(dmg: float) -> void:
	if state == "lost":
		return
	hive_hp = maxf(0.0, hive_hp - dmg)
	events.append({"type": "leak", "pos": hive})
	if hive_hp <= 0.0:
		state = "lost"


## The hive is solid: nothing stands inside it.
func _push_off_hive() -> void:
	for b: Dictionary in bugs:
		var r: float = HIVE_R + D.BUGS[b.kind].r
		var d: Vector2 = b.pos - hive
		if d.length() < r:
			b.pos = hive + (d.normalized() if d != Vector2.ZERO else Vector2.LEFT) * r


## The crystal fires at the bug with the least way left to it, wherever that is.
func _update_hive() -> void:
	hive_cd -= DT
	if hive_cd > 0.0 or bugs.is_empty():
		return
	var g: Dictionary = D.HIVE_GUN
	var foe := {}
	var bd := INF
	for b: Dictionary in bugs:
		if b.hp <= 0.0:
			continue
		var left := flow_at(b.pos)
		if left == INF:
			left = b.pos.distance_to(hive) * 2.0 # a flyer over a wall
		if left < bd:
			bd = left
			foe = b
	if foe.is_empty():
		return
	hive_aim = (foe.pos - hive).angle()
	hive_cd = 1.0 / g.rate
	shots.append({"kind": "hive", "pos": hive, "from": hive, "to": foe.pos, "target": foe.id, "dmg": g.dmg * (1.0 + perk("cannon")),
		"splash": g.splash, "t": 0.0, "flight": maxf(0.15, foe.pos.distance_to(hive) / g.speed), "lob": false})
	events.append({"type": "shoot", "kind": "hive", "pos": hive, "dir": hive_aim})


## Units cannot leave their room; whatever pushed one out, it goes back to where it last stood inside.
func _keep_in_rooms() -> void:
	for u: Dictionary in units:
		if u.air or u.room < 0:
			continue
		if strides(u):
			# Its area is whichever floor it last stood over.
			if room_at(u.pos) >= 0:
				u.room = room_at(u.pos)
				u.last = u.pos
			continue
		var here := room_at(u.pos)
		if here != u.room:
			u.pos = clamp_to_room(u.room, u.pos, 0.02)
			here = room_at(u.pos)
		if here == u.room:
			u.last = u.pos
		else:
			u.pos = u.last


# --- squad ---

## Passive traits: auras, regeneration, taunts, and abilities a unit uses by itself.
func _passives() -> void:
	roots.clear()
	for u: Dictionary in units:
		u.aura_dmg = 0.0
		u.aura_rate = 0.0
		u.aura_armor = 0.0
		u.aura_cut = 0.0
		u.aura_charge = 0.0
		u.aura_speed = 0.0
		u.aura_heal = 0.0
		if (has_trait(ustats(u), "root") if u.moded or u.has("form") else _born(u.kind)[4]) and u.room >= 0 and not roots.has(u.room):
			roots[u.room] = u.id
	var hatched: Array = []
	var mends := perk("regen")
	var places := PackedVector2Array() # where the units are, once someone with an aura asks
	for u: Dictionary in units:
		var s := ustats(u)
		var p: Dictionary = s.get("passive", {})
		if u.max_bark > 0.0:
			_grow_bark(u)
		u.stim -= DT
		u.dash -= DT
		u.dash_cd -= DT
		u.out -= DT
		u.ward_t -= DT
		u.ward_cd -= DT
		u.veil -= DT
		if u.has("seen"):
			u.seen -= DT
		for kit: GDScript in _tickers(u, s, p):
			kit.tick(self, u, s, p)
		if u.has("expires"):
			u.expires -= DT
			if u.expires <= 0.0:
				_hurt_squad(u, INF)
				continue
		if u.lay_cd > 0.0:
			u.lay_cd -= DT
		elif state == "wave" and not bugs.is_empty() and not shut_off(u):
			if p.has("spawn"):
				u.lay_cd = p.spawn.every
				hatched.append(u)
			elif p.has("mine"):
				_lay_mine(u, p.mine)
		if p.has("sight") and (tick + u.id) % 3 == 0:
			for b: Dictionary in near(u.pos, p.sight.radius):
				expose(b, p.sight.more, 0.2)
		if places.is_empty() and (p.has("aura") or p.has("den")):
			for v: Dictionary in units:
				places.append(v.pos)
		if p.has("aura"):
			var a: Dictionary = p.aura
			# A margin for whoever moved since: the true distance is what counts. One for the whole `army` has none.
			var far: float = INF if a.get("army", false) else a.radius
			var span := pow(far + 0.5, 2.0)
			var from: Vector2 = u.pos
			for i in mini(places.size(), units.size()):
				if places[i].distance_squared_to(from) > span:
					continue
				var v: Dictionary = units[i]
				if v.room == u.room and v.pos.distance_to(u.pos) <= far and (not a.has("for") or v.id != u.id and lifts(u, a["for"], v)):
					v.aura_dmg = maxf(v.aura_dmg, a.get("dmg", 0.0))
					v.aura_rate = maxf(v.aura_rate, a.get("rate", 0.0))
					v.aura_armor = maxf(v.aura_armor, a.get("armor", 0.0))
					v.aura_cut = maxf(v.aura_cut, a.get("cut", 0.0))
					if v.id != u.id:
						v.aura_charge = maxf(v.aura_charge, a.get("charge", 0.0))
		if p.has("den"):
			# Its own pack on the ground around it: a flyer helps whoever is under it.
			var den: Dictionary = p.den
			var here: int = room_at(u.pos) if u.air else u.room
			var span := pow(den.radius + 0.5, 2.0)
			for i in mini(places.size(), units.size()):
				if places[i].distance_squared_to(u.pos) > span:
					continue
				var v: Dictionary = units[i]
				if v.room == here and not v.air and pack_of(v) == pack_of(u) and v.pos.distance_to(u.pos) <= den.radius:
					v.aura_speed = maxf(v.aura_speed, den.get("speed", 0.0))
					v.aura_heal = maxf(v.aura_heal, den.get("heal", 0.0))
		if p.has("regen"):
			var cap: float = u.max_hp * p.get("regen_cap", 1.0)
			if u.hp < cap:
				u.hp = minf(cap, u.hp + p.regen * DT)
		if p.has("taunt"):
			u.taunt_cd -= DT
			if u.taunt_cd <= 0.0:
				var t: Dictionary = p.taunt
				var hit := near(u.pos, t.radius)
				for b: Dictionary in hit:
					b.taunt = u.id
					b.taunt_t = t.time
				u.taunt_cd = t.every if not hit.is_empty() else 0.25
		# A builder places turrets by hand in the build phase; in a wave it rebuilds at its last spot by itself.
		if s.has("ability") and s.ability.get("rebuild", false) and u.ab <= 0.0 and state == "wave" and (tick + u.id) % 5 == 0 and find(u.get("built", -1)).is_empty():
			if not _use(u, u.get("post", u.pos)):
				_use(u, u.pos)
		if s.has("ability") and (tick + u.id) % 5 == 0:
			_cast_auto(u, s)
		if mends != 0.0 and u.hp < u.max_hp:
			u.hp = minf(u.max_hp, u.hp + u.max_hp * mends * DT)
		if u.hp < u.max_hp and u.room >= 0 and u.room < rooms.size():
			for at: Vector2 in rooms[u.room].shrines:
				if u.pos.distance_to(at) <= D.FEATURES.shrine.radius:
					u.hp = minf(u.max_hp, u.hp + u.max_hp * D.FEATURES.shrine.heal * DT)
					break
	for u: Dictionary in units:
		if u.aura_heal > 0.0 and u.hp < u.max_hp:
			u.hp = minf(u.max_hp, u.hp + u.max_hp * u.aura_heal * DT)
	# Hatching waits for the end, so the list is not changed while it is walked.
	for u: Dictionary in hatched:
		_hatch(u, ustats(u).passive.spawn)


## Whether the aura of `u`, which is for `whom`, is for `v`.
func lifts(_u: Dictionary, whom: String, v: Dictionary) -> bool:
	return D.is_for(whom, v.kind)


static var _ticks := {} # kind -> the kits whose tick does something for it


## The kits that have something to do for `u` each tick: by its passives (TICKS in each kit), or all of
## them once it carries a mark one of them has put on it.
func _tickers(u: Dictionary, s: Dictionary, p: Dictionary) -> Array:
	if u.has("form") or u.order.has("hole"):
		return KITS
	for m: String in MARKS:
		if u.has(m):
			return KITS
	var key: String = u.kind + "+" if u.moded else u.kind
	if not _ticks.has(key):
		_ticks[key] = KITS.filter(func(kit: GDScript) -> bool:
			return s.get("pack", "") in kit.TICKS or D.spells(s).any(func(a: Dictionary) -> bool: return a.name in kit.TICKS) or kit.TICKS.any(func(t: String) -> bool: return p.has(t)))
	return _ticks[key]


## Abilities that go off by themselves (`auto`), each as soon as it is worth it.
func _cast_auto(u: Dictionary, s: Dictionary) -> void:
	var list := D.spells(s)
	for i in list.size():
		var a: Dictionary = list[i]
		if not a.get("auto", false) or not can_use(u, i) or silenced(u):
			continue
		var go := false
		if a.name == "mend":
			for v: Dictionary in units:
				if v.room == u.room and v.hp < v.max_hp * D.AUTO.hurt and _can_mend(u, v, a):
					go = true
					break
		else:
			go = near(u.pos, a.get("radius", 2.0)).size() >= D.AUTO.crowd and u.hp > a.get("cost", 0.0) * 3.0
		if go:
			_use(u, u.pos, i)


## Short-lived young, sent at the way the bugs come in.
func _hatch(u: Dictionary, p: Dictionary) -> void:
	for i in int(p.n):
		var y := _add_like(u, p.kind, u.pos, u.rank, u.room)
		y.expires = float(p.life)
		_send_out(y)
	events.append({"type": "hatch", "id": u.id, "kind": u.kind, "pos": u.pos})


func _send_out(y: Dictionary) -> void:
	if y.room >= 0 and y.room < rooms.size():
		y.order = {"type": "attack_move", "at": rooms[y.room].mouth + rooms[y.room].into * 0.5, "target": -1}


## Where the next mine of a unit goes, INF for nowhere yet.
func mine_spot(u: Dictionary, _p: Dictionary) -> Vector2:
	return u.pos


## A mine where the unit stands, unless one is close by or `max` of its own still lie.
func _lay_mine(u: Dictionary, p: Dictionary) -> void:
	var own := 0
	var at := mine_spot(u, p)
	if at == Vector2.INF:
		return
	for z: Dictionary in zones:
		if z.kind == "mine":
			own += int(z.owner == u.id)
			if z.pos.distance_to(at) < p.radius:
				return
	if own >= int(p.max):
		return
	u.lay_cd = p.every
	zones.append({"kind": "mine", "owner": u.id, "pos": at, "radius": p.radius, "dmg": p.dmg * rank_power(u) * (1.0 + buffs.dmg), "t": 1e6, "arm": D.MINE_ARM, "stun": 0.0, "low": D.grounded(ustats(u))})


## Walks `u` up to `mate` at full speed, stopping exactly where it touches it, or over it when one flies
## and the other does not. Those following the same unit pack in round it: each goes round the ones
## nearer to it until that brings it no closer. That is its place, and from then on it moves as its
## leader does. All this is worked out from where each stood to the leader (`off`), so it does not
## matter who has moved already this tick.
func _follow(u: Dictionary, s: Dictionary, o: Dictionary, mate: Dictionary) -> void:
	o.at = mate.pos if u.air else footing(u, mate.pos)
	var saw: Vector2 = o.get("saw", mate.pos)
	var moved: Vector2 = mate.pos - saw
	var was: Vector2 = u.pos
	var off: Vector2 = was - saw
	o.saw = mate.pos
	o.off = off
	var near: float = s.r + ustats(mate).r + TOUCH if u.air == mate.air else 0.0
	var full: float = s.speed * haste(u) * DT
	var gap: float = off.length()
	# Pushed or held up on the way, it has to find its place again.
	if o.has("place") and absf(gap - o.place) > ASTRAY:
		o.erase("place")
	elif o.has("place") and not mate.walking:
		u.push = 0.3
		return # a leader the crowd only nudges is not followed, or they would rock each other for good
	if not o.has("place"):
		if gap <= near + 0.001 or near == 0.0 and gap < s.r and _takes_middle(u, mate, s.r):
			o.place = gap
		else:
			var first := _in_front(u, off, mate, off * (1.0 - minf(1.0, full / gap)), s.r)
			if first.is_empty():
				var left: float = was.distance_to(mate.pos) - near
				if left <= 0.0:
					return
				# The last step is only as long as what is left: a full one would overshoot, and it would stop and start.
				_walk(u, o.at, s.speed * minf(1.0, left / full), false)
				u.walking = true
				u.push = 0.15
				u.stuck = u.stuck + DT if was.distance_to(u.pos) < minf(left, full) * 0.3 else 0.0
				if u.stuck > 0.35 and moved == Vector2.ZERO:
					o.place = gap # something else is in the way
				o.off = u.pos - mate.pos
				return
			var apart: float = s.r + D.stats(first.kind).r
			var hub: Vector2 = first.order.off
			var out: Vector2 = off - hub
			var turn: float = angle_difference(out.angle(), (-hub).angle())
			if absf(turn) > 3.0:
				turn = PI if u.id % 2 == 0 else -PI
			var spare := maxf(0.0, full - moved.length())
			var to: Vector2 = off + (hub + Vector2.from_angle(out.angle() + clampf(turn, -spare / apart, spare / apart)) * maxf(apart, out.length() - spare) - off).limit_length(spare)
			if gap - to.length() > 0.001 and _in_front(u, off, mate, to, s.r - SLOP).is_empty():
				off = to
			elif spare > 0.0:
				o.place = gap
	var goal: Vector2 = was + (mate.pos + off - was).limit_length(full)
	if goal.distance_to(was) < 0.0001:
		return
	u.pos = goal if u.air or strides(u) else _slide(was, goal, D.stats(u.kind).r)
	u.aim = (goal - was).angle()
	u.walking = true
	u.push = 0.15
	u.stuck = 0.0
	o.off = u.pos - mate.pos


## Whether `u` is the one to hover over `mate` with others crowding it: the nearest, while nobody has a place.
func _takes_middle(u: Dictionary, mate: Dictionary, r: float) -> bool:
	var crowded := false
	for v: Dictionary in units:
		if v.id == u.id or v.air != u.air or v.order.type != "move" or v.order.target != mate.id:
			continue
		if v.order.has("place") or v.pos.distance_squared_to(mate.pos) < u.pos.distance_squared_to(mate.pos):
			return false
		crowded = crowded or v.pos.distance_to(u.pos) < r + D.stats(v.kind).r
	return crowded


## The follower of `mate` already in its place, nearer to it than `off`, that a body of radius `r` at `to` would run into, all
## as seen from the leader.
func _in_front(u: Dictionary, off: Vector2, mate: Dictionary, to: Vector2, r: float) -> Dictionary:
	var best := {}
	var bd := -0.001
	var mine: float = off.length_squared()
	for v: Dictionary in units:
		if v.id == u.id or v.air != u.air or v.order.type != "move" or v.order.target != mate.id or not v.order.has("place") or v.order.off.length_squared() >= mine:
			continue
		var d: float = v.order.off.distance_to(to) - D.stats(v.kind).r - r
		if d < bd:
			bd = d
			best = v
	return best


## Whether a unit can do nothing of its own this tick: in a match, one the other side has stunned, lifted or shut off.
func _held(_u: Dictionary) -> bool:
	return false


## Whether the other side has shut a unit off: what it carries or sends out rests as well.
func shut_off(_u: Dictionary) -> bool:
	return false


func _move_units() -> void:
	var refill: float = D.ENERGY.regen / (1.0 - perk("cooldown"))
	for u: Dictionary in units:
		var s: Dictionary = ustats(u)
		u.cd -= DT
		u.ab -= DT * (1.0 + u.aura_charge)
		if u.has("waits"):
			for i in u.waits.size():
				u.waits[i] -= DT * (1.0 + u.aura_charge)
		u.energy = minf(D.ENERGY.max, u.energy + refill * (1.0 + u.aura_charge) * DT)
		u.brace -= DT
		u.firing = false
		u.walking = false
		if _held(u):
			u.push = 0.15 if u.walking else 0.0 # whoever runs is no wall
			u.wind = 0.0
			continue
		if u.shift > 0.0:
			# Changing mode: rooted and silent until it is done.
			u.shift -= DT
			u.push = 0.0
			u.wind = 0.0
			if u.shift <= 0.0:
				u.moded = u.mode_to
				s = ustats(u)
				_refit(u)
			else:
				continue
		if u.get("holding", -1) != -1 or busy(u):
			# Holding a bug in the air, or taken up with a cast: it does nothing else.
			u.push = 0.0
			u.wind = 0.0
			continue
		if rooted_by_mode(u) and u.order.type != "hold":
			u.order = {"type": "hold", "at": u.pos, "target": -1}
			u.queue.clear()
		u.push = 0.0 if u.order.type == "hold" else 1.0
		var o: Dictionary = u.order
		var foe := {}
		if o.type == "board" or o.type == "load":
			_carry_order(u, s, o)
			continue
		if o.type == "attack":
			foe = find(o.target)
			# Transports and the unarmed never fight.
			if foe.is_empty() or not foe.has("slow") or s.has("carry") or s.role == "heal" or s.role != "heal" and not D.can_hit(s, D.BUGS[foe.kind].get("air", false)):
				_next_order(u)
				o = u.order
				foe = {}
		if o.type == "attack_own":
			if _attack_own(u, s, find(o.target)):
				continue
			_next_order(u)
			o = u.order
		# A flying ambulance told to move goes first and heals when it is there.
		if s.role == "heal" and not (o.type == "move" and s.has("carry")):
			if _heal(u, s):
				continue
		elif foe.is_empty() and o.type != "move" and D.armed(s):
			foe = _unit_target(u, s, o)
		var ch: Dictionary = s.get("passive", {}).get("charge", {})
		# After its charge a unit on Hold goes back to its post, fighting only if it cannot get there.
		if not ch.is_empty() and o.type == "hold" and not o.has("reel") and u.dash <= 0.0 and u.out <= 0.0 and u.pos.distance_to(o.at) > 0.25:
			var was: Vector2 = u.pos
			u.push = 0.3
			u.walking = true
			_walk(u, o.at, s.speed, false)
			if was.distance_to(u.pos) > s.speed * DT * 0.3 and was.distance_to(u.was) < 1.0:
				u.wind = 0.0
				continue
		if not foe.is_empty():
			var gap: float = u.pos.distance_to(foe.pos) - s.r - D.BUGS[foe.kind].r
			u.aim = (foe.pos - u.pos).angle()
			var far := reach(u, s) + ember_reach(u, s, foe)
			if gap <= far + leans(u, s):
				got_at(u, gap > far)
				if u.dash > 0.0:
					_land(u, s)
				if o.type != "hold":
					u.push = plants
				if gap > LEADS and o.type != "hold" and s.get("passive", {}).get("leads", false):
					u.walking = true
					_walk(u, foe.pos, s.speed, true)
				_attack(u, s, foe)
				continue
			u.wind = 0.0
			if not ch.is_empty() and u.dash_cd <= 0.0 and gap > 1.0 and gap <= ch.range:
				u.dash = D.CHARGE_TIME
				u.dash_cd = ch.cd
				events.append({"type": "charge", "id": u.id, "kind": u.kind, "pos": u.pos, "to": foe.pos})
			if o.type != "hold" or u.dash > 0.0:
				u.push = 0.15
				u.walking = true
				_walk(u, foe.pos, s.speed * (ch.speed if u.dash > 0.0 else 1.0), true)
			continue
		u.wind = 0.0
		# A move aimed at an ally follows it, and waits beside it without shoving the crowd.
		if o.type == "move" and o.target >= 0:
			var mate := find(o.target)
			if mate.is_empty() or mate.has("slow") or mate.id == u.id or not units.has(mate):
				_next_order(u)
				continue
			_follow(u, s, o, mate)
			continue
		# An idle unit nudged by its own army stays where it was nudged; only a chase sends it back.
		if o.type == "stop":
			var off: float = u.pos.distance_to(o.at)
			if not u.returning and off <= D.SETTLE:
				o.at = u.pos
			u.returning = off > 0.25 and (u.returning or off > D.SETTLE)
		if o.type in ["move", "attack_move", "stop"] and u.pos.distance_to(o.at) > 0.25:
			var before: Vector2 = u.pos
			u.push = 0.15 if o.type != "stop" else 0.5
			u.walking = true
			_walk(u, o.at, s.speed, false)
			u.stuck = u.stuck + DT if before.distance_to(u.pos) < s.speed * DT * 0.3 else 0.0
			# Arrived once inside the disc the units already there would fill, plus this one.
			if o.has("flock") and o.type != "stop":
				var f: Dictionary = o.flock
				if u.pos.distance_to(o.at) <= 0.3 + sqrt((f.area + PI * s.r * s.r) / (PI * D.PACKING)):
					f.done += 1
					f.area += PI * s.r * s.r
					_next_order(u)
					continue
			# Blocked: a unit that has got no closer for a while (circling a wall of holders, say)
			# takes where it stands as arrived.
			var left: float = u.pos.distance_to(o.at) if u.left == INF else u.left
			if left < u.best - 0.05:
				u.best = left
				u.since = 0.0
			else:
				u.since += DT
			# The big go through a gap one by one, so they wait longer for their turn.
			if u.since > (D.GIVE_UP if left < D.JAM else D.JAM * maxf(1.0, s.r / 0.5)):
				if o.type == "stop":
					o.at = u.pos
					u.returning = false
					u.since = 0.0
				else:
					_next_order(u)
				continue
			# A crowd heading for one point stops once it is packed around it.
			if u.stuck > 0.35 and u.pos.distance_to(o.at) < 0.6 + 0.35 * sqrt(float(o.get("n", 1))):
				if o.type == "stop":
					o.at = u.pos
				else:
					_next_order(u)
		elif o.type in ["move", "attack_move"]:
			_next_order(u)
	for u: Dictionary in units:
		if u.walking and (u.moded or u.has("form") or _born(u.kind)[5]) and not u.order.type in ["attack", "attack_own"]:
			_fire_walking(u)
		u.face = rotate_toward(u.face, u.aim, D.TURN * DT)
		if not u.cargo.is_empty():
			MORE[0].ride(self, u)
	# Boarding waits until every unit has moved, so the list is not changed while it is walked.
	for pair: Array in _boards:
		var p: Dictionary = pair[0]
		var h: Dictionary = pair[1]
		if not units.has(p) or not units.has(h) or cargo_slots(h) + slots(p.kind) > carry(h):
			continue
		units.erase(p)
		_ids.erase(p.id)
		h.cargo.append(p)
		if h.order.type == "load" and h.order.target == p.id:
			_next_order(h)
		events.append({"type": "board", "id": p.id, "kind": p.kind, "pos": p.pos, "to": h.id})
	_boards.clear()


## How much farther one reaches over his own who hold him up.
func leans(_u: Dictionary, _s: Dictionary) -> float:
	return 0.0


## Somebody has whom he was after in reach, or leans over to him.
func got_at(_u: Dictionary, _leaning: bool) -> void:
	pass


## Whether one slips through between his own, as there is no other way.
func slipping(_u: Dictionary) -> bool:
	return false


## A `mobile` unit shoots at what comes in reach without stopping, and goes on facing where it is headed.
func _fire_walking(u: Dictionary) -> void:
	var s := ustats(u)
	if not s.get("passive", {}).get("mobile", false) or u.shift > 0.0:
		return
	var foe := _unit_target(u, s, {"type": "hold", "at": u.pos})
	if foe.is_empty() or u.pos.distance_to(foe.pos) - s.r - D.BUGS[foe.kind].r > reach(u, s):
		return
	var way: float = u.aim
	u.aim = (foe.pos - u.pos).angle()
	u.wind = D.WINDUP.get(s.role, 0.1)
	_attack(u, s, foe)
	u.wind = 0.0
	u.aim = way


## A charge ends on the bug it was after, dazing those around if it can.
func _land(u: Dictionary, s: Dictionary) -> void:
	u.dash = 0.0
	u.out = D.CHARGE_STAY
	var ch: Dictionary = s.get("passive", {}).get("charge", {})
	if not ch.has("stun"):
		return
	var at: Vector2 = u.pos + Vector2.from_angle(u.aim) * s.r
	for b: Dictionary in within(s, at, ch.radius):
		_afflict(b, {}, ch.stun)
	events.append({"type": "land", "id": u.id, "kind": u.kind, "pos": at, "radius": ch.radius})


## Walking to a transport to board it (`board`), or a transport flying to a unit to pick it up (`load`).
func _carry_order(u: Dictionary, s: Dictionary, o: Dictionary) -> void:
	var other := _unit(o.target)
	var h: Dictionary = other if o.type == "board" else u
	var p: Dictionary = u if o.type == "board" else other
	if other.is_empty() or other.id == u.id or not can_board(p, h) or cargo_slots(h) + slots(p.kind) > carry(h):
		_next_order(u)
		return
	var touch: float = ustats(p).r + ustats(h).r + D.CARRY_REACH
	if p.pos.distance_to(h.pos) <= touch:
		_boards.append([p, h])
		return
	var goal: Vector2 = other.pos if u.air else footing(u, other.pos)
	if u.pos.distance_to(goal) > 0.1:
		u.walking = true
		u.push = 0.15
		_walk(u, goal, s.speed, false)



func _unit_target(u: Dictionary, s: Dictionary, o: Dictionary) -> Dictionary:
	if s.has("circle"):
		return _circle_target(u, s)
	if s.get("passive", {}).has("dive"):
		return {} # a Dart Wasp picks its own (kit_beasts_more.gd)
	var span := reach(u, s)
	var look: float = span + s.r + (0.6 if o.type == "hold" else 2.0)
	if u.dash > 0.0 or u.dash_cd <= 0.0:
		look = maxf(look, s.get("passive", {}).get("charge", {}).get("range", 0.0) + s.r + 0.6)
	var least: float = s.get("min", 0.0) # a sieged gun cannot hit bugs this close
	# Keep the last target while it stays in sight; look again only now and then.
	var keep: Dictionary = _ids.get(u.target, {})
	if (tick + u.id) % 8 != 0 and keep.has("slow") and keep.hp > 0.0 and not (s.role == "melee" and keep.get("lift", 0.0) > 0.0):
		var gap: float = keep.pos.distance_to(u.pos)
		if gap >= least and gap <= look + keep_r(keep) + (ember_reach(u, s, keep) if not embers.is_empty() else 0.0):
			return keep
	if keep.is_empty() and u.target != -1:
		u.target = -1
	elif u.target == -1 and (tick + u.id) % 2 != 0:
		return {}
	var best := {}
	var bd := INF
	var about := near(u.pos, look)
	var able := [D.can_hit(s, false), D.can_hit(s, true)] if not about.is_empty() else []
	for b: Dictionary in about:
		if not able[int(D.BUGS[b.kind].get("air", false))] or s.role == "melee" and b.get("lift", 0.0) > 0.0:
			continue
		var d: float = b.pos.distance_to(u.pos)
		if d < bd and d >= least:
			bd = d
			best = b
	# Idle units chase only so far from where they were told to stand.
	if not best.is_empty() and o.type == "stop" and best.pos.distance_to(o.at) > span + D.LEASH:
		best = {}
	if not embers.is_empty() and (best.is_empty() or bd - s.r - keep_r(best) > span):
		var lit := _ember_target(u, s)
		best = lit if not lit.is_empty() else best
	u.target = best.get("id", -1)
	return best


## A bomber fires only into its circle, at the toughest bug there; its `range` must reach all of it.
func _circle_target(u: Dictionary, s: Dictionary) -> Dictionary:
	var best := {}
	for b: Dictionary in near(u.mark, s.circle.radius):
		if D.can_hit(s, D.BUGS[b.kind].get("air", false)) and (best.is_empty() or b.hp > best.hp):
			best = b
	u.target = best.get("id", -1)
	return best


## How much one of theirs is to be feared by `u`; the most feared are fought first. Here all alike.
func danger(_u: Dictionary, _b: Dictionary) -> int:
	return 0


func keep_r(b: Dictionary) -> float:
	return D.BUGS[b.kind].r


## How much more a focused unit does to a heavy one, as a share.
func focus(u: Dictionary, s: Dictionary, foe: Dictionary) -> float:
	return float(D.spell(s, "align").get("more", 0.0)) if u.get("aligned", 0.0) > 0.0 and D.BUGS[foe.kind].weight == "heavy" else 0.0


## A mirage goes through the motions, and nothing comes of it.
func _pretend(u: Dictionary, s: Dictionary, foe: Dictionary) -> void:
	if s.role in ["cone", "beam"]:
		u.firing = true
		u.beam = foe.id
		return
	if u.cd > 0.0:
		return
	u.wind += DT
	if u.wind < D.WINDUP.get(s.role, 0.1):
		return
	u.wind = 0.0
	u.cd = 1.0 / unit_stat(u, "rate")
	if s.role == "melee":
		events.append({"type": "strike", "id": u.id, "target": foe.id, "kind": u.kind, "pos": foe.pos, "dir": u.aim})
		return
	_fire(u, s, foe, 0.0)
	shots[-1].sham = true
	events.append({"type": "shoot", "id": u.id, "kind": u.kind, "pos": u.pos, "dir": u.aim})


func _attack(u: Dictionary, s: Dictionary, foe: Dictionary) -> void:
	if u.has("sham"):
		_pretend(u, s, foe)
		return
	match s.role:
		"cone":
			u.firing = true
			var dps: float = unit_stat(u, "dmg") * (1.0 + u.aura_rate) # who burns steadily burns hotter instead of faster
			var chill: Dictionary = s.get("passive", {}).get("chill", {})
			for b: Dictionary in within(s, u.pos, s.range + s.r):
				if absf(angle_difference(u.aim, (b.pos - u.pos).angle())) < 0.55:
					_hurt_bug(b, dps * DT * (1.0 + focus(u, s, b)) * D.edge(s, D.BUGS[b.kind].weight), DT)
					_provoke(b, u.id)
					_afflict(b, chill, 0.0)
		"beam":
			# A steady ray on one bug, hotter the longer it stays on it (`ramp`: share a second, most).
			var ramp: Dictionary = s.get("passive", {}).get("ramp", {})
			if u.beam != foe.id:
				u.beam = foe.id
				u.heat = 0.0
			elif not ramp.is_empty():
				u.heat = minf(ramp.max, u.heat + ramp.step * DT)
			u.firing = true
			_hurt_bug(foe, unit_stat(u, "dmg") * (1.0 + u.aura_rate) * (1.0 + u.heat) * (1.0 + focus(u, s, foe)) * D.edge(s, D.BUGS[foe.kind].weight) * DT, DT)
			_provoke(foe, u.id)
		_:
			if u.cd > 0.0:
				return
			# The swing or draw before the hit lands; moving away in this window cancels it.
			u.wind += DT
			if u.wind < D.WINDUP.get(s.role, 0.1):
				return
			u.wind = 0.0
			u.cd = 1.0 / unit_stat(u, "rate")
			var dmg := unit_stat(u, "dmg") * (1.0 + focus(u, s, foe))
			for kit: GDScript in KITS:
				if kit.attack(self, u, s, foe, dmg):
					return
			# One that locks on hits harder with every blow at the same bug.
			var lock: Dictionary = s.get("passive", {}).get("lock", {})
			if not lock.is_empty():
				u.lock = minf(lock.max, u.lock + lock.step) if u.locked == foe.id else 0.0
				u.locked = foe.id
				dmg *= 1.0 + u.lock
			if s.has("line"):
				_hit_line(u, s, dmg)
			elif s.role == "melee":
				for b: Dictionary in within(s, foe.pos, s.cleave) if s.has("cleave") else [foe]:
					if b.get("lift", 0.0) > 0.0:
						continue
					_hurt_bug(b, dmg * D.edge(s, D.BUGS[b.kind].weight))
					_provoke(b, u.id)
					_afflict(b, {}, s.get("stun", 0.0))
					_envenom(b, u, s)
				events.append({"type": "strike", "id": u.id, "target": foe.id, "kind": u.kind, "pos": foe.pos, "dir": u.aim})
				if s.get("passive", {}).get("burst", false):
					_hurt_squad(u, INF)
			else:
				_fire(u, s, foe, dmg)
				if _again(u, s):
					_fire(u, s, foe, dmg)
					shots[-1].flight += 0.1
				if s.get("multi", 1) > 1:
					for b: Dictionary in _others(u, s, foe, s.multi - 1):
						_fire(u, s, b, dmg)
				events.append({"type": "shoot", "id": u.id, "kind": u.kind, "pos": u.pos, "dir": u.aim})


## An ordered attack on a unit or turret of ours: the plain weapon, and nobody but the target is hurt.
## False once there is nothing to attack.
func _attack_own(u: Dictionary, s: Dictionary, foe: Dictionary) -> bool:
	if foe.is_empty() or foe.hp <= 0.0 or not D.can_hit(s, foe.get("air", false)):
		return false
	u.target = foe.id
	u.aim = (foe.pos - u.pos).angle()
	if u.pos.distance_to(foe.pos) - s.r - _radius(foe) > reach(u, s):
		if s.speed <= 0.0:
			return false
		u.wind = 0.0
		u.push = 0.15
		u.walking = true
		_walk(u, foe.pos, s.speed, true)
		return true
	u.push = 0.3
	var weight: String = ustats(foe).get("weight", "light") if foe.has("rank") else "heavy"
	var dmg: float = unit_stat(u, "dmg") * D.edge(s, weight)
	if s.role in ["cone", "beam"]:
		u.firing = true
		if s.role == "beam":
			u.beam = foe.id
			u.heat = 0.0
		u.own_t = u.get("own_t", 0.0) + DT
		if u.own_t >= OWN_BURN:
			u.own_t = 0.0
			_hurt_squad(foe, dmg * OWN_BURN)
		return true
	if u.cd > 0.0:
		return true
	u.wind += DT
	if u.wind < D.WINDUP.get(s.role, 0.1):
		return true
	u.wind = 0.0
	u.cd = 1.0 / unit_stat(u, "rate")
	if s.role == "melee":
		var bursts: bool = s.get("passive", {}).get("burst", false)
		if bursts:
			# Its blast passes over friends, so the one it was sent at takes it here.
			var d: Dictionary = s.passive.death
			dmg += d.get("dmg", 0.0) * D.edge(d, weight) * rank_power(u) * (1.0 + buffs.dmg)
		_hurt_squad(foe, dmg)
		events.append({"type": "strike", "id": u.id, "target": foe.id, "kind": u.kind, "pos": foe.pos, "dir": u.aim})
		if bursts:
			_hurt_squad(u, INF)
	else:
		_fire(u, s, foe, dmg)
		shots[-1].own = true
		events.append({"type": "shoot", "id": u.id, "kind": u.kind, "pos": u.pos, "dir": u.aim})
	return true


func _fire(u: Dictionary, s: Dictionary, foe: Dictionary, dmg: float) -> void:
	var lob: bool = s.role == "lob"
	shots.append({"kind": u.kind, "pos": u.pos, "from": u.pos, "to": foe.pos, "target": foe.id, "dmg": dmg, "edge": s,
		"splash": s.get("splash", 0.0), "t": 0.0, "flight": maxf(0.2, u.pos.distance_to(foe.pos) / (6.0 if lob else SHOT_SPEED)), "lob": lob,
		"chill": s.get("passive", {}).get("chill", {}), "stun": s.get("stun", 0.0), "bounce": s.get("bounce", 0), "been": [foe.id], "by": u.id})
	if s.get("passive", {}).has("venom"):
		shots[-1].venom = s.passive.venom * rank_power(u)


## The `n` bugs in reach nearest to `u` besides `foe`.
func _others(u: Dictionary, s: Dictionary, foe: Dictionary, n: int) -> Array:
	var span: float = reach(u, s) + s.r
	var list: Array = near(u.pos, span + 0.5).filter(func(b: Dictionary) -> bool: return b.id != foe.id and b.hp > 0.0 and D.can_hit(s, D.BUGS[b.kind].get("air", false)) and b.pos.distance_to(u.pos) - D.BUGS[b.kind].r <= span)
	list.sort_custom(func(a: Dictionary, b: Dictionary) -> bool:
		var da: float = a.pos.distance_squared_to(u.pos)
		var db: float = b.pos.distance_squared_to(u.pos)
		return da < db if da != db else a.id < b.id)
	return list.slice(0, n)


## Hits every bug on the way out to the unit's full range.
func _hit_line(u: Dictionary, s: Dictionary, dmg: float) -> void:
	var span: float = reach(u, s) + s.r
	var end: Vector2 = u.pos + Vector2.from_angle(u.aim) * span
	for b: Dictionary in within(s, (u.pos + end) / 2.0, span / 2.0 + 0.5):
		if Geometry2D.get_closest_point_to_segment(b.pos, u.pos, end).distance_to(b.pos) <= s.line + D.BUGS[b.kind].r:
			_hurt_bug(b, dmg * D.edge(s, D.BUGS[b.kind].weight))
			_provoke(b, u.id)
			_afflict(b, s.get("passive", {}).get("chill", {}), s.get("stun", 0.0))
	events.append({"type": "line", "id": u.id, "kind": u.kind, "pos": u.pos, "to": end, "dir": u.aim, "width": s.line})


## Whether another healer is at work on `v`: only one heals a unit at a time.
func _tended(v: Dictionary, u: Dictionary) -> bool:
	return v.heal_by != u.id and v.heal_tick >= tick - 1


## Whether the burst heal `a` of unit `u` may reach `v`: not while another heals it, nor until
## whoever last burst-healed it could have done so again.
func _can_mend(u: Dictionary, v: Dictionary, a: Dictionary) -> bool:
	return heals(u, v) and v.pos.distance_to(u.pos) <= a.radius and not _tended(v, u) and (v.mend_by == u.id or tick >= v.mend_until)


## Whether `u` is a healer for `v`: some know only light units, or only armored ones (`heals`, a weight).
func heals(u: Dictionary, v: Dictionary) -> bool:
	var whom: String = D.stats(u.kind).get("heals", "")
	return whom == "" or D.stats(v.kind).get("weight", "heavy") == whom


## Medics mend the most hurt ally in reach that no other healer is busy with; returns true while
## they are at it. Whoever also `repairs` mends what has been set up, once nobody of his own needs him.
func _heal(u: Dictionary, s: Dictionary) -> bool:
	var best := {}
	var low := 0.999
	for v: Dictionary in units:
		if v.room != u.room or v.hp >= v.max_hp or not heals(u, v) or v.has("sham") or _tended(v, u) or (v.id == u.id and s.has("carry")):
			continue
		var k: float = v.hp / v.max_hp
		if k < low and v.pos.distance_to(u.pos) <= s.range + 3.0:
			low = k
			best = v
	if best.is_empty() and s.get("repairs", false):
		for t: Dictionary in turrets:
			var k: float = t.hp / t.max_hp
			if t.hp > 0.0 and k < low and not (t.get("heal_by", -1) != u.id and t.get("heal_tick", -9) >= tick - 1) and t.pos.distance_to(u.pos) <= s.range + 3.0:
				low = k
				best = t
	if best.is_empty():
		return false
	u.aim = (best.pos - u.pos).angle()
	if best.pos.distance_to(u.pos) <= s.range:
		u.firing = true
		u.target = best.id
		best.heal_by = u.id
		best.heal_tick = tick
		var more: float = unit_stat(u, "dmg") * DT * Blood.hurry(s, best)
		best.hp = minf(best.max_hp, best.hp + more)
		_cured(best, more)
		Blood.swathe(self, u, s, best, more)
	elif u.order.type != "hold":
		_walk(u, best.pos, s.speed, true)
	return true


## What a den near a unit and its own stim do to its walking speed.
func haste(u: Dictionary) -> float:
	var k: float = 1.0 + u.aura_speed
	if u.stim > 0.0:
		k *= 1.0 + D.spell(D.stats(u.kind), "stim").speed
	return k * (1.0 + boon(u, "speed"))


func _walk(u: Dictionary, to: Vector2, speed: float, chase: bool) -> void:
	var over := strides(u)
	if not u.air and not over:
		to = clamp_to_room(u.room, to)
	speed *= haste(u)
	# Flyers, and units in a room with no rock inside it, walk straight; around pillars and walls
	# a unit heads for the farthest cell of its way there that it can walk straight to.
	var plain: bool = u.air or over or u.room < 0 or u.room >= rooms.size() or not rooms[u.room].solid
	var aim := to if plain else _waypoint(u, to)
	if (not chase or plants == 0.0) and not u.air and not over and u.room >= 0 and u.room < rooms.size():
		aim = _way_round(u, to, aim, speed, plain)
	var step: Vector2 = u.pos + (aim - u.pos).limit_length(speed * DT)
	var dir: Vector2 = aim - u.pos
	u.pos = step if u.air or over else _slide(u.pos, step, D.stats(u.kind).r)
	if not chase and dir != Vector2.ZERO:
		u.aim = dir.angle()


## Where unit `u` heads next on its way to `to`: `to` itself when nothing is in between, else a
## corner of the way round. Looked up every REPATH ticks. `u.left` is the walk left, INF when straight.
func _waypoint(u: Dictionary, to: Vector2) -> Vector2:
	var goal := Vector2i(room_point(u.room, to).floor())
	if tick < u.way_t and u.way_to == goal:
		return to if u.way == Vector2.INF else u.way
	u.way_t = tick + D.REPATH
	u.way_to = goal
	var r := minf(D.stats(u.kind).r, D.WALL_R) - 0.03
	u.way = _corner(u.pos, to, goal, u.room, r)
	if u.way == Vector2.INF:
		u.left = INF
		return to
	var field := _field(goal, u.room)
	var best := Vector2i(u.way.floor())
	var left: float = u.pos.distance_to(u.way) + field[best.x + best.y * size.x]
	# The walk round is longer than the straight line was: start timing progress afresh.
	if u.left == INF:
		u.best = INF
	u.left = left
	return u.way


## The farthest cell on the way from `from` to `to` that a body of radius `r` can walk straight to;
## INF when `to` itself is.
func _corner(from: Vector2, to: Vector2, goal: Vector2i, room: int, r: float) -> Vector2:
	var c := Vector2i(from.floor())
	if c == goal or not walkable(c) or _clear_line(from, to, r):
		return Vector2.INF
	var field := _field(goal, room)
	var best := c
	for i in D.LOOK:
		var n := _next_cell(field, c)
		if n == c or (i > 0 and not _clear_line(from, Vector2(n) + Vector2(0.5, 0.5), r)):
			break
		best = n
		c = n
	return Vector2(best) + Vector2(0.5, 0.5)


# --- round solid allies ---

## Where a walker heads: `aim`, or the next step round the units on Hold and turrets it is stuck
## behind. Such a way is kept in its order, so a new order drops it.
func _way_round(u: Dictionary, to: Vector2, aim: Vector2, speed: float, plain: bool) -> Vector2:
	u.still = u.still + DT if u.pos.distance_to(u.trod) < speed * DT * 0.3 else minf(u.still, 0.0)
	u.trod = u.pos
	var o: Dictionary = u.order
	if o.has("round"):
		var w: Dictionary = o.round
		while w.i < w.pts.size() and u.pos.distance_to(w.pts[w.i]) < (0.3 if w.i < w.pts.size() - 1 else 0.1):
			w.i += 1
		# Measured from here on: the way round may have led farther from the goal.
		u.best = INF
		u.since = 0.0
		if w.i < w.pts.size() and tick < w.until and u.still < 0.4:
			return w.pts[w.i]
		o.erase("round")
		return aim
	if u.still < 0.1 or plants > 0.0 and int(o.get("rounds", 0)) >= D.ROUNDABOUTS:
		return aim
	u.still = -0.5 # not looked for again at once
	var pts := _outline(u, to, aim, plain)
	if pts.is_empty():
		return aim
	o.rounds = int(o.get("rounds", 0)) + 1
	o.round = {"pts": pts, "i": 0, "until": tick + int(pts.size() * STRIDE / speed * TICK_HZ * 2.0) + TICK_HZ}
	return pts[0]


## The shorter way round the solid bodies touching `u` on its way to `aim`, in steps of STRIDE, up to
## where the way on to `to` is clear of them. Empty when nothing solid is there or both sides are shut.
func _outline(u: Dictionary, to: Vector2, aim: Vector2, plain: bool) -> Array:
	var r: float = D.stats(u.kind).r
	var posts: Array = [] # [place, distance to keep]
	var first := -1
	for list: Array in [units, turrets]:
		for x: Dictionary in list:
			if x.id == u.id or x.has("rank") and (x.push > 0.0 or x.walking or x.air or untouched(x) or strides(x)):
				continue
			var keep: float = r + _radius(x) - HUG
			var gap: float = u.pos.distance_to(x.pos) - keep
			if gap < 0.15 and (aim - u.pos).dot(x.pos - u.pos) > 0.0 and (first < 0 or gap < u.pos.distance_to(posts[first][0]) - posts[first][1]):
				first = posts.size()
			posts.append([x.pos, keep])
	if first < 0:
		return []
	var goal := Vector2i(room_point(u.room, to).floor())
	var body := minf(r, D.WALL_R) - 0.03
	var best: Array = []
	var least := INF
	for turn: float in [1.0, -1.0]:
		var at := first
		var angle: float = (u.pos - posts[at][0]).angle()
		var seen := [first]
		var pts: Array = []
		for n in ROUND_STEPS:
			angle += turn * STRIDE / posts[at][1]
			var p: Vector2 = posts[at][0] + Vector2.from_angle(angle) * posts[at][1]
			for j in posts.size():
				if j != at and p.distance_to(posts[j][0]) < posts[j][1] - 0.001:
					# On along the next body from where the two outlines cross.
					p = _crossing_point(posts[at], posts[j], p)
					at = j
					angle = (p - posts[j][0]).angle()
					if not j in seen:
						seen.append(j)
					break
			if room_at(p) != u.room or _clearance(p, body, false) < body:
				break
			pts.append(p)
			var next := to
			if not plain:
				next = _corner(p, to, goal, u.room, body)
				if next == Vector2.INF:
					next = to
			if seen.all(func(k: int) -> bool: return Geometry2D.get_closest_point_to_segment(posts[k][0], p, next).distance_to(posts[k][0]) > posts[k][1] - 0.02):
				var far := pts.size() * STRIDE + p.distance_to(next)
				if far < least:
					least = far
					best = pts
				break
	return best


## Where the circles `a` and `b` ([middle, radius]) cross, the crossing nearer `p`.
static func _crossing_point(a: Array, b: Array, p: Vector2) -> Vector2:
	var d: Vector2 = b[0] - a[0]
	var len := maxf(d.length(), 0.001)
	var along: float = (len * len + a[1] * a[1] - b[1] * b[1]) / (2.0 * len)
	var off := sqrt(maxf(0.0, a[1] * a[1] - along * along))
	var mid: Vector2 = a[0] + d / len * along
	var side := d.orthogonal() / len * off
	return mid + side if p.distance_squared_to(mid + side) < p.distance_squared_to(mid - side) else mid - side


## Whether a body of radius `r` can walk straight from `a` to `b`.
func _clear_line(a: Vector2, b: Vector2, r := 0.0) -> bool:
	if _no_rock(a, b):
		return true
	var n := int(a.distance_to(b) / 0.4) + 1
	var side := (b - a).normalized().orthogonal() * r
	for i in n + 1:
		var p := a.lerp(b, float(i) / n)
		var c := Vector2i(p.floor())
		if not walkable(c):
			return false
		if r > 0.0 and _tight[c.x + c.y * size.x] == 1 and not (walkable(Vector2i((p + side).floor())) and walkable(Vector2i((p - side).floor()))):
			return false
	return true


# --- walls ---

## Whether no cell of the box round `a` and `b` is tight, so nothing there is in anyone's way.
func _no_rock(a: Vector2, b: Vector2) -> bool:
	var x0 := floori(minf(a.x, b.x))
	var y0 := floori(minf(a.y, b.y))
	var x1 := floori(maxf(a.x, b.x)) + 1
	var y1 := floori(maxf(a.y, b.y)) + 1
	if x0 < 0 or y0 < 0 or x1 > size.x or y1 > size.y:
		return false
	var w := size.x + 1
	return _rough[x1 + y1 * w] - _rough[x0 + y1 * w] - _rough[x1 + y0 * w] + _rough[x0 + y0 * w] == 0


## How far `p` is from the nearest closed cell, up to `most` (at most 1).
func _clearance(p: Vector2, most: float, bug: bool) -> float:
	var c := Vector2i(p.floor())
	var out := most
	for lo in _shut_by(c, bug):
		out = minf(out, p.distance_to(p.clamp(lo, lo + Vector2.ONE)))
	return out


## The corners of the closed cells round `c`, in the order of NEIGHBOURS.
func _shut_by(c: Vector2i, bug: bool) -> PackedVector2Array:
	var key := (c.x + c.y * 4096) * 2 + int(bug)
	if _shut.has(key):
		return _shut[key]
	var out := PackedVector2Array()
	for d: Vector2i in NEIGHBOURS:
		if not _open(c + d, -1, bug):
			out.append(Vector2(c + d))
	_shut[key] = out
	return out


## Where a body of radius `r` ends up stepping from `from` to `to`: it slides along rock and round
## corners. It is never pushed farther than the step itself, so nothing jumps; a body already too
## close to a wall just gets no closer (`_ease_off` moves it away).
func _slide(from: Vector2, to: Vector2, r: float, bug := false) -> Vector2:
	var c := Vector2i(to.floor())
	# A cell that is not tight is open, and so is everything round it.
	if c.x >= 0 and c.y >= 0 and c.x < size.x and c.y < size.y and _tight[c.x + c.y * size.x] == 0:
		return to
	var a := Vector2i(from.floor())
	if not _open(a, -1, bug):
		return to
	var shut := _shut_by(a, bug)
	var keep := minf(r, D.WALL_R)
	for lo in shut:
		keep = minf(keep, from.distance_to(from.clamp(lo, lo + Vector2.ONE)))
	var p := to
	for pass_n in 2:
		for lo in shut:
			var q := p.clamp(lo, lo + Vector2.ONE)
			var away := p - q
			var len := away.length()
			if len < 0.0001:
				# Inside the rock: back out the way it came.
				return from
			if len < keep:
				p += away / len * (keep - len)
	return p if _open(Vector2i(p.floor()), -1, bug) else from


## `from` is the bug that bit, for thorns. Nothing takes a share off a `spell` (docs/units/kits.md); shields still take it first.
func _hurt_squad(x: Dictionary, dmg: float, from := {}, spell := false) -> void:
	if x.hp <= 0.0:
		return
	var p: Dictionary = {}
	if x.has("rank"):
		var s := ustats(x)
		p = s.get("passive", {})
		if x.brace > 0.0 and not spell:
			dmg *= 1.0 - D.spell(s, "brace").get("cut", 0.0)
		dmg *= (1.0 if spell else 1.0 - x.aura_cut) * x.get("sham", 1.0)
		if dmg < INF and not spell:
			for kit: GDScript in MORE:
				dmg = kit.soften(self, x, dmg, from)
			if dmg <= 0.0 or x.hp <= 0.0: # what it set off may have come back and killed it already
				return
		if not spell:
			dmg = maxf(1.0, dmg - p.get("armor", 0.0) - x.aura_armor - boon(x, "armor") + frail(x))
			if undetected(x):
				dmg *= 1.0 - D.STEALTH
		if p.has("thorns") and not from.is_empty():
			_hurt_bug(from, p.thorns * barbs(x))
		# The first bite raises the barrier, which soaks what follows for a moment.
		if p.has("barrier") and dmg < INF:
			if x.ward_cd <= 0.0:
				x.ward = p.barrier.soak * rank_power(x)
				x.ward_t = p.barrier.time
				x.ward_cd = p.barrier.every
				events.append({"type": "barrier", "id": x.id, "kind": x.kind, "pos": x.pos})
		if x.ward_t > 0.0 and dmg < INF:
			var held: float = minf(x.ward, dmg)
			x.ward -= held
			dmg -= held
			if x.ward <= 0.0:
				x.ward_t = 0.0
			if dmg <= 0.0:
				return
		# Bark takes the hit first and stops growing back for a while.
		if x.max_bark > 0.0:
			x.bark_t = 0.0
			var soak: float = minf(x.bark, dmg)
			x.bark -= soak
			dmg -= soak
			if dmg <= 0.0:
				return
	x.hp -= dmg
	if x.hp <= 0.0:
		events.append({"type": "down", "id": x.id, "kind": x.kind, "pos": x.pos})
		if p.has("death"):
			# On death: burning ground or a blast where the unit fell.
			var d: Dictionary = p.death
			var power: float = rank_power(x) * (1.0 + buffs.dmg)
			zones.append({"kind": d.kind, "pos": x.pos, "radius": d.radius, "dps": d.get("dps", 0.0) * power, "dmg": d.get("dmg", 0.0) * power, "edge": d, "t": d.time, "stun": 0.0, "low": D.grounded(ustats(x))})
			if p.get("burst", false):
				x.raised = true # what burst never stands up to burst again


## What is left of a shot from `from` at `b`, who may carry a door before him: only fights of two sides know that.
func stopped(_b: Dictionary, _from: Vector2) -> float:
	return 1.0


## How much more than its kind's thorns those of a unit do.
func barbs(_x: Dictionary) -> float:
	return 1.0


## Slows from a chilling attack and stuns from a stunning shell.
func _afflict(b: Dictionary, chill: Dictionary, stun: float) -> void:
	if not chill.is_empty():
		b.slow = maxf(b.slow if b.slow_t > 0.0 else 0.0, chill.slow)
		b.slow_t = maxf(b.slow_t, chill.time)
	if stun > 0.0 and not unbowed(b.kind):
		b.stun = maxf(b.stun, stun)


## Stacks of poison for `b`, which only fights of two sides know (kit_plants_venom.gd), and what the blade of `u` does with them.
func _poison(_b: Dictionary, _n: float) -> void:
	pass


func _envenom(_b: Dictionary, _u: Dictionary, _s: Dictionary) -> void:
	pass


## He pays health for something.
func _bleed(u: Dictionary, n: float) -> void:
	u.hp = maxf(1.0, u.hp - n)


## Whether he pays for a second shot.
func _again(_u: Dictionary, _s: Dictionary) -> bool:
	return false


## What healing does besides.
func _cured(_u: Dictionary, _healed: float) -> void:
	pass


## Unit `id` has hurt `b`: with nobody nearer to fight, it goes after that one.
func _provoke(b: Dictionary, id: int) -> void:
	if D.BUGS[b.kind].has("hunts") or b.get("sore_t", 0.0) > 0.0 and b.sore != id and not _squad_body(b.sore).is_empty():
		return
	b.sore = id
	b.sore_t = D.SORE


## A heavy bug's armor takes a flat share off each hit; a steady burn passes `over`, the part of a second it covers.
## All of a `spell` counts.
func _hurt_bug(b: Dictionary, dmg: float, over := 1.0, spell := false) -> void:
	if b.hp <= 0.0:
		return
	if b.get("expose_t", 0.0) > 0.0:
		dmg *= 1.0 + b.expose
	var armor: float = D.BUGS[b.kind].get("armor", 0.0) * over
	if armor > 0.0 and not spell:
		dmg = maxf(dmg * 0.2, dmg - armor)
	b.hp -= dmg
	if b.hp <= 0.0:
		Horde.fall(self, b, D.BUGS[b.kind])
		events.append({"type": "kill", "id": b.id, "kind": b.kind, "pos": b.pos})


# --- bodies push apart ---

func _collide() -> void:
	var refs: Array = []
	var pos := PackedVector2Array()
	var rad := PackedFloat32Array()
	var wt := PackedFloat32Array()
	var side := PackedByteArray() # 0 bug, 1 unit, 2 turret, 3 flyer: flyers only bump into each other, 4 lifted or dug in: touches nothing, 5 strider: only bumps into its like
	var doze := PackedByteArray() # 1 for a bug resting in a jam this tick: nothing pushes it
	var cross := PackedFloat32Array() # how far a body gives way to the other side
	var cap := PackedFloat32Array() # the most a body can be pushed in one tick
	var slips := PackedByteArray() # 1 for one who slips through between his own
	var sent := PackedByteArray() # 1 for a unit walking where it was told, 2 for an idle one, which lets it by
	var front := _span() if not bugs_walk else Vector2(-INF, INF)
	var left_out := PackedInt32Array() # how many bugs before each that is in
	var gone := 0
	for b: Dictionary in bugs:
		var s: Dictionary = D.BUGS[b.kind]
		if b.pos.x + s.r < front.x or b.pos.x - s.r > front.y:
			gone += 1
			continue
		left_out.append(gone)
		refs.append(b)
		pos.append(b.pos)
		rad.append(s.r)
		wt.append(0.0 if b.get("stasis", 0.0) > 0.0 else 1.0)
		side.append(4 if b.get("lift", 0.0) > 0.0 else 3 if s.get("air", false) else 0)
		doze.append(1 if _dozes(b) or b.get("pin", 0.0) > 0.0 else 0)
		cross.append(0.0 if b.biting else 1.0)
		slips.append(0)
		sent.append(0)
		cap.append(s.speed * DT * D.PUSH_SPEED)
	var foes := refs.size()
	for u: Dictionary in units:
		var s: Dictionary = D.UNITS[u.kind]
		var walks: bool = u.walking
		var told: String = u.order.type
		refs.append(u)
		pos.append(u.pos)
		rad.append(s.r)
		wt.append(u.push * (0.4 if u.champion else 1.0))
		side.append(3 if u.air else 4 if untouched(u) else 5 if strides(u) else 1)
		doze.append(0)
		cross.append(1.0 if walks and told != "hold" else 0.0)
		slips.append(int(slipping(u)))
		var idle := told == "stop"
		sent.append(0 if told == "hold" or u.shift > 0.0 or s.speed <= 0.0 or idle == walks else 2 if idle else 1)
		cap.append(s.speed * DT * D.PUSH_SPEED)
	for t: Dictionary in turrets:
		refs.append(t)
		pos.append(t.pos)
		rad.append(_radius(t))
		wt.append(0.0)
		side.append(2)
		doze.append(0)
		cross.append(0.0)
		slips.append(0)
		sent.append(0)
		cap.append(0.0)
	var n := refs.size()
	# The bodies in each map cell as a chain, the first in the lists first: all of them, and those that do not rest.
	var cells := size.x * size.y
	var wide := size.x
	var last := size.x - 1
	var low := size.y - 1
	var cell := PackedInt32Array()
	cell.resize(n)
	var first := PackedInt32Array()
	first.resize(cells)
	first.fill(-1)
	var next := PackedInt32Array()
	next.resize(n)
	var first_up := first.duplicate()
	var next_up := next.duplicate()
	for i in range(n - 1, -1, -1):
		var k: int = clampi(floori(pos[i].x), 0, last) + clampi(floori(pos[i].y), 0, low) * wide
		cell[i] = k
		next[i] = first[k]
		first[k] = i
		if doze[i] == 0:
			next_up[i] = first_up[k]
			first_up[k] = i
	var move := PackedVector2Array()
	move.resize(n)
	move.fill(Vector2.ZERO)

	# How many cells round itself a body looks for others. The one that looks farther settles the pair.
	var span := PackedByteArray()
	span.resize(n)
	for i in n:
		span[i] = 1 if rad[i] <= 0.5 else ceili(rad[i] * 2.0)
	for i in n:
		var si: int = side[i]
		if si == 4:
			continue
		var by_far: int = span[i]
		var cx: int = cell[i] % wide
		var cy: int = cell[i] / wide
		var pi := pos[i]
		var ri: float = rad[i]
		# Two that rest have nothing to do with each other.
		var heads := first_up if doze[i] == 1 else first
		var links := next_up if doze[i] == 1 else next
		var x0 := maxi(cx - by_far, 0)
		var x1 := mini(cx + by_far, last)
		for y in range(maxi(cy - by_far, 0), mini(cy + by_far, low) + 1):
			for k in range(y * wide + x0, y * wide + x1 + 1):
				var then := heads[k]
				while then >= 0:
					var j := then
					then = links[j]
					if span[j] > by_far or span[j] == by_far and j <= i:
						continue
					# Bodies may overlap by a hair, so a settled crowd stops nudging itself.
					var want: float = ri + rad[j] - SLOP
					var d: Vector2 = pos[j] - pi
					var len2 := d.length_squared()
					if len2 >= want * want:
						continue
					var sj: int = side[j]
					if sj == 4 or (si != sj and (si >= 3 or sj >= 3)):
						continue
					if si == 1 and sj == 1 and rolling(refs[i]) != rolling(refs[j]) or si > 0 and sj > 0 and (slips[i] == 1 or slips[j] == 1):
						continue
					var len := sqrt(len2)
					var push := (d / len if len > 0.0001 else Vector2(1, 0).rotated(((i + (left_out[i] if i < foes else gone)) * 7 + j + (left_out[j] if j < foes else gone)) * 0.7)) * (want - len) * D.SEPARATE
					var wa: float = wt[i]
					var wb: float = wt[j]
					# Foes never shove each other: a standing unit is a wall to bugs, and a walking
					# unit slides off bugs that are biting.
					if side[i] + side[j] == 1:
						wa = cross[i]
						wb = cross[j]
						if wa + wb <= 0.0:
							if side[i] == 0:
								wa = 1.0
							else:
								wb = 1.0
					elif sent[i] + sent[j] == 3 and side[i] == side[j]:
						# It steps aside, out of the walker's way instead of along in front of it.
						var by: int = i if sent[i] == 1 else j
						var rest: int = j if by == i else i
						var way := Vector2.from_angle(refs[by].aim).orthogonal()
						if way.dot(pos[rest] - pos[by]) < 0.0:
							way = -way
						move[rest] += way * (want - len)
						move[by] += (push if by == j else -push) * 0.1
						continue
					var total := wa + wb
					if total <= 0.0:
						continue
					move[i] -= push * wa / total
					move[j] += push * wb / total
	# Every overlap is measured before anything moves, and no body is pushed faster than it walks,
	# so a squeezed unit eases out instead of being flung.
	for i in n:
		if side[i] == 3:
			refs[i].pos = pos[i] + move[i].limit_length(cap[i])
			continue
		if side[i] == 5:
			var p := pos[i] + move[i].limit_length(cap[i])
			if refs[i].walking or room_at(p) >= 0:
				refs[i].pos = p
			continue
		if side[i] == 2 or side[i] == 4 or doze[i] == 1:
			continue
		var bug := side[i] == 0
		if move[i] != Vector2.ZERO:
			refs[i].pos = _slide(pos[i], pos[i] + move[i].limit_length(cap[i]), rad[i], bug)
		var at: Vector2 = refs[i].pos
		var k := floori(at.x) + floori(at.y) * size.x
		if k < 0 or k >= cells or _tight[k] != 0:
			_ease_off(refs[i], rad[i], cap[i] * 0.5, bug)


## From where to where along the land our units reach with their bodies.
func _span() -> Vector2:
	var out := Vector2(INF, -INF)
	for u: Dictionary in units:
		var x: float = u.pos.x
		var r: float = D.UNITS[u.kind].r
		out.x = minf(out.x, x - r)
		out.y = maxf(out.y, x + r)
	return out


## Bodies are solid: whatever a crowd pushes, no bug ends a tick inside a unit or turret, and no unit
## that moved inside a bug, nor one that walked inside a turret or a unit told to hold. One that cannot be eased
## clear stays where it began the tick, so nothing squeezes through a gap it does not fit.
func _solid() -> void:
	var cells := size.x * size.y
	# Every body that stops another, once; the grids below are chains of them, in the order they were put in.
	_at.clear()
	_wide.clear()
	_whose.clear()
	_bug_body.clear()
	_widest = 1.0
	var stand := _grid(cells) if bugs_walk else [] # what stops a bug
	var stop := _grid(cells) # what stops a walking unit
	var foes := _grid(cells) # the bugs, all that stops a unit its own side pushes
	var ahead: Array = [] # what stops a rolling one, filled when there is one
	var mine := PackedInt32Array() # unit -> its body
	mine.resize(units.size())
	mine.fill(-1)
	for i in units.size():
		var u: Dictionary = units[i]
		if not u.air and not untouched(u) and not strides(u):
			mine[i] = _body(u, D.UNITS[u.kind].r, false)
			if bugs_walk:
				_put(stand, mine[i])
			if u.push == 0.0:
				_put(stop, mine[i])
	for t: Dictionary in turrets:
		var k := _body(t, _radius(t), false)
		if bugs_walk:
			_put(stand, k)
		_put(stop, k)
	var theirs := PackedInt32Array()
	theirs.resize(bugs.size())
	theirs.fill(-1)
	var front := (_span() if not bugs_walk else Vector2(-INF, INF)) + Vector2(-ASIDE, ASIDE)
	for i in bugs.size():
		var b: Dictionary = bugs[i]
		var s: Dictionary = D.BUGS[b.kind]
		if b.get("lift", 0.0) <= 0.0 and not s.get("air", false):
			if b.pos.x + s.r < front.x or b.pos.x - s.r > front.y:
				_widest = maxf(_widest, s.r)
				continue
			theirs[i] = _body(b, s.r, true)
			_put(stop, theirs[i])
			_put(foes, theirs[i])
	for i in units.size():
		var u: Dictionary = units[i]
		if mine[i] >= 0 and u.pos != u.was:
			var roll := rolling(u)
			if roll and ahead.is_empty():
				ahead = _grid(cells)
				for k in _whose.size():
					if not _whose[k].has("rank"):
						_put(ahead, k)
			_clear_of(u, D.stats(u.kind).r, foes if slipping(u) else ahead if roll else stop if u.walking else foes, false)
			if u.room >= 0 and room_at(u.pos) != u.room:
				u.pos = u.was
			_at[mine[i]] = u.pos
	if not bugs_walk:
		return
	# Bugs settle front to back, each clear of the ones ahead, so a pack queues instead of piling up.
	var ranks: Array = []
	for i in bugs.size():
		if theirs[i] >= 0:
			var b: Dictionary = bugs[i]
			ranks.append([-1.0 if b.biting else _way_left(b), b.id, i])
	ranks.sort()
	for q: Array in ranks:
		var b: Dictionary = bugs[q[2]]
		var k: int = theirs[q[2]]
		if not _dozes(b) and b.get("pin", 0.0) <= 0.0:
			_clear_of(b, _wide[k], stand, true)
			_check_stuck(b)
			_at[k] = b.pos
		_put(stand, k)


var plants := 0.3 # how easily its own side shoves one that attacks: at 0 it stands like one on Hold, and those behind walk round it
var bugs_walk := true # false where bugs are the other side's bodies, which it moves itself
# The bodies of this tick's _solid, side by side: where each is, its radius, itself, and 1 for a bug.
var _at := PackedVector2Array()
var _wide := PackedFloat64Array()
var _whose: Array = []
var _bug_body := PackedByteArray()
var _widest := 1.0


func _body(x: Dictionary, r: float, bug: bool) -> int:
	_widest = maxf(_widest, r)
	_at.append(x.pos)
	_wide.append(r)
	_whose.append(x)
	_bug_body.append(1 if bug else 0)
	return _whose.size() - 1


## A grid of the bodies by map cell: [first in each cell, last in each cell, the next one after each body].
func _grid(cells: int) -> Array:
	var none := PackedInt32Array()
	none.resize(cells)
	none.fill(-1)
	var next := PackedInt32Array()
	next.resize(units.size() + turrets.size() + bugs.size())
	next.fill(-1)
	return [none, none.duplicate(), next]


func _put(grid: Array, i: int) -> void:
	var at := _at[i]
	var k := clampi(floori(at.x), 0, size.x - 1) + clampi(floori(at.y), 0, size.y - 1) * size.x
	if grid[0][k] < 0:
		grid[0][k] = i
	else:
		grid[2][grid[1][k]] = i
	grid[1][k] = i


## Moves `x` out of the solid bodies in `grid`, or back to where it began the tick if that fails
## and it was better off there.
func _clear_of(x: Dictionary, r: float, grid: Array, bug: bool) -> void:
	var spots := PackedVector2Array() # what is close
	var keeps := PackedFloat64Array() # and how far to stay from it
	# Only the cells the widest body can reach from.
	var me: Vector2 = x.pos
	var far := r + _widest
	var most := (far + 0.3) * (far + 0.3)
	var x0 := maxi(0, floori(me.x - far))
	var x1 := mini(size.x - 1, floori(me.x + far))
	var first: PackedInt32Array = grid[0]
	var next: PackedInt32Array = grid[2]
	for cy in range(maxi(0, floori(me.y - far)), mini(size.y - 1, floori(me.y + far)) + 1):
		var row := cy * size.x
		for k in range(row + x0, row + x1 + 1):
			var i := first[k]
			while i >= 0:
				var gap := _at[i].distance_squared_to(me)
				if gap < most:
					var keep: float = r + _wide[i] - SOLID_SLOP
					if bug and _bug_body[i] == 1:
						keep *= CROWD
					if gap < (keep + 0.2) * (keep + 0.2) and not is_same(_whose[i], x):
						spots.append(_at[i])
						keeps.append(keep)
				i = next[i]
	var n := spots.size()
	if n == 0:
		return
	var p := me
	for i in 4:
		var moved := false
		for q in n:
			var d: Vector2 = p - spots[q]
			var len := d.length()
			if len < keeps[q] and len > 0.0001:
				var to: Vector2 = spots[q] + d / len * keeps[q]
				var k := floori(to.x) + floori(to.y) * size.x
				p = to if k >= 0 and k < _tight.size() and _tight[k] == 0 else _slide(p, to, r, bug)
				moved = true
		if not moved:
			break
	# Out of a crowd a step at a time, never in a jump.
	var was: Vector2 = x.was
	var speed: float = (D.BUGS if bug else D.UNITS)[x.kind].speed
	p = was + (p - was).limit_length(maxf(me.distance_to(was), 2.0 * speed * DT))
	var now := 0.0
	var before := 0.01
	for q in n:
		now = maxf(now, keeps[q] - p.distance_to(spots[q]))
		before = maxf(before, keeps[q] - was.distance_to(spots[q]))
	x.pos = p if now <= before else was


## Eases a body whose edge is over rock (or a bug's over sandbags) off it, at most `most` a tick,
## and puts one whose middle is inside back on the nearest floor.
func _ease_off(x: Dictionary, r: float, most: float, bug := false) -> void:
	var c := Vector2i(x.pos.floor())
	if not inside(c) or _tight[c.x + c.y * size.x] == 0:
		return
	if not _open(c, -1, bug):
		var best := Vector2.INF
		for d: Vector2i in NEIGHBOURS:
			if _open(c + d, -1, bug):
				var lo := Vector2(c + d) + Vector2.ONE * 0.02
				var p: Vector2 = x.pos.clamp(lo, lo + Vector2.ONE * 0.96)
				if best == Vector2.INF or p.distance_to(x.pos) < best.distance_to(x.pos):
					best = p
		if best != Vector2.INF:
			x.pos = best
		return
	# The strongest push each way, so a long flat wall pushes no harder than one cell of it and
	# walls on both sides cancel out.
	var lo_push := Vector2.ZERO
	var hi_push := Vector2.ZERO
	for lo in _shut_by(c, bug):
		var away: Vector2 = x.pos - x.pos.clamp(lo, lo + Vector2.ONE)
		var len := away.length()
		if len < r - SLOP and len > 0.0001:
			var push := away / len * (r - SLOP - len)
			lo_push = lo_push.min(push)
			hi_push = hi_push.max(push)
	var move := (lo_push + hi_push) * D.SEPARATE
	if move.length_squared() > 1e-8:
		x.pos = _slide(x.pos, x.pos + move.limit_length(most), r, bug)


# --- turrets, shots, zones ---

## What a turret's damage is multiplied by.
func turret_power(t: Dictionary) -> float:
	return (1.0 + buffs.dmg) * D.ALLY_POWER * t.get("power", 1.0) * (1.0 + perk("turret"))


func _update_turrets() -> void:
	for t: Dictionary in turrets:
		t.firing = false
		# Turrets set in the build phase start counting down when the wave starts.
		if state == "wave" or not t.has("max_life"):
			t.life -= DT / (1.0 + kept("more"))
		if t.life <= 0.0:
			t.hp = 0.0
			continue
		if not D.TURRETS.has(t.kind) or t.get("built", 1.0) < 1.0:
			continue
		var s: Dictionary = D.TURRETS[t.kind]
		if s.has("heal"):
			MORE[0].simmer(self, t, s)
			continue
		if s.has("hold"):
			t.cd -= DT
			if t.cd <= 0.0:
				t.cd = 1.0 / s.rate
				for b: Dictionary in near(t.pos, s.range):
					b.taunt = t.id
					b.taunt_t = s.hold
			continue
		if t.get("hasty", tick) < tick: # nobody drives it on any more
			t.haste = t.get("tended", 0.0)
		t.cd -= DT * (1.0 + buffs.rate + t.get("haste", 0.0))
		var foe := {}
		var bd := INF
		var foes := near(t.pos, s.range)
		if s.get("hits", "") == "ground":
			foes = _low(foes)
		for b: Dictionary in foes:
			var d: float = b.pos.distance_to(t.pos)
			if t.kind == "mortar" and d < s.min:
				continue
			var score := d
			if t.kind == "lightning":
				score = -b.hp
			elif t.kind == "mortar":
				score = _way_left(b)
			if score < bd:
				bd = score
				foe = b
		if foe.is_empty():
			continue
		t.aim = (foe.pos - t.pos).angle()
		var power := turret_power(t)
		match t.kind:
			"flame":
				t.firing = true
				for b: Dictionary in foes:
					if absf(angle_difference(t.aim, (b.pos - t.pos).angle())) < s.cone:
						_hurt_bug(b, s.dps * power * (1.0 + t.get("haste", 0.0)) * DT, DT)
			"glue":
				if t.cd <= 0.0:
					t.cd = 1.0 / s.rate
					shots.append({"kind": "glue", "pos": t.pos, "from": t.pos, "to": foe.pos, "target": foe.id, "dmg": s.dmg * power,
						"splash": 0.0, "t": 0.0, "flight": t.pos.distance_to(foe.pos) / SHOT_SPEED, "lob": false})
					events.append({"type": "shoot", "id": t.id, "kind": "glue", "pos": t.pos, "dir": t.aim})
			"mortar":
				if t.cd <= 0.0:
					t.cd = 1.0 / s.rate
					shots.append({"kind": "mortar", "pos": t.pos, "from": t.pos, "to": foe.pos, "target": -1, "dmg": s.dmg * power,
						"splash": s.splash, "t": 0.0, "flight": s.flight, "lob": true, "edge": s})
					events.append({"type": "shoot", "id": t.id, "kind": "mortar", "pos": t.pos, "dir": t.aim})
			"autogun", "briar":
				if t.cd <= 0.0:
					t.cd = 1.0 / s.rate
					shots.append({"kind": t.kind, "pos": t.pos, "from": t.pos, "to": foe.pos, "target": foe.id, "dmg": s.dmg * power,
						"splash": 0.0, "t": 0.0, "flight": maxf(0.05, t.pos.distance_to(foe.pos) / SHOT_SPEED), "lob": false})
					events.append({"type": "shoot", "id": t.id, "kind": t.kind, "pos": t.pos, "dir": t.aim})
			"rocket":
				if t.cd <= 0.0:
					t.cd = 1.0 / s.rate
					shots.append({"kind": "rocket", "pos": t.pos, "from": t.pos, "to": foe.pos, "target": foe.id, "dmg": s.dmg * power,
						"splash": s.splash, "t": 0.0, "flight": maxf(0.05, t.pos.distance_to(foe.pos) / SHOT_SPEED), "lob": false})
					events.append({"type": "shoot", "id": t.id, "kind": "rocket", "pos": t.pos, "dir": t.aim})
			"lightning":
				if t.cd <= 0.0:
					t.cd = 1.0 / s.rate
					_hurt_bug(foe, s.dmg * power)
					events.append({"type": "zap", "id": t.id, "pos": t.pos, "to": foe.pos})
			"laser":
				if t.cd <= 0.0:
					t.cd = 1.0 / s.rate
					var end: Vector2 = t.pos + Vector2.from_angle(t.aim) * s.reach
					for b: Dictionary in near((t.pos + end) / 2.0, s.reach / 2.0 + 0.5):
						if Geometry2D.get_closest_point_to_segment(b.pos, t.pos, end).distance_to(b.pos) <= s.width + D.BUGS[b.kind].r:
							_hurt_bug(b, s.dmg * power)
					t.beam = end
					events.append({"type": "laser", "id": t.id, "pos": t.pos, "to": end})


var _author := -1 # the unit whose blow or shot is hitting somebody


func _update_shots() -> void:
	var hops: Array = []
	for s: Dictionary in shots:
		s.t += DT
		var target := find(s.target) if s.target != -1 else {}
		if not target.is_empty():
			s.to = target.pos
		var k: float = minf(1.0, s.t / s.flight)
		s.pos = s.from.lerp(s.to, k)
		if k < 1.0:
			continue
		s.done = true
		_author = s.get("by", -1)
		if s.has("own"):
			if not target.is_empty():
				_hurt_squad(target, s.dmg)
			if s.splash > 0.0:
				events.append({"type": "boom", "pos": s.to, "radius": s.splash, "kind": s.kind})
			else:
				events.append({"type": "hit", "kind": s.kind, "pos": s.to, "dir": (s.to - s.from).angle()})
			continue
		if s.has("sham"):
			events.append({"type": "hit", "kind": s.kind, "pos": s.to, "dir": (s.to - s.from).angle()})
			continue
		for kit: GDScript in KITS:
			kit.landed(self, s, target)
		var spell: bool = s.get("yamato", false) or s.get("edge", {}).get("spell", false)
		if s.splash > 0.0:
			for b: Dictionary in within(s.get("edge", {}), s.to, s.splash):
				_hurt_bug(b, s.dmg * D.edge(s.get("edge", {}), D.BUGS[b.kind].weight), 1.0, spell)
				if s.has("by"):
					_provoke(b, s.by)
				_afflict(b, s.get("chill", {}), s.get("stun", 0.0))
				if s.has("venom"):
					_poison(b, s.venom)
			events.append({"type": "boom", "pos": s.to, "radius": s.splash, "kind": s.kind})
		elif not target.is_empty():
			_hurt_bug(target, s.dmg * D.edge(s.get("edge", {}), D.BUGS[target.kind].weight) * (1.0 if spell else stopped(target, s.from)), 1.0, spell)
			if s.has("by"):
				_provoke(target, s.by)
			_afflict(target, s.get("chill", {}), s.get("stun", 0.0))
			if s.has("venom"):
				_poison(target, s.venom)
			if s.kind == "glue":
				target.slow = D.TURRETS.glue.slow
				target.slow_t = D.TURRETS.glue.slow_time
			events.append({"type": "hit", "kind": s.kind, "pos": s.to, "dir": (s.to - s.from).angle()})
		if s.get("bounce", 0) > 0:
			_bounce(s, hops)
	_author = -1
	shots.append_array(hops)
	shots = shots.filter(func(s: Dictionary) -> bool: return not s.get("done", false))


## The shot goes on to the nearest bug it has not touched, weaker.
func _bounce(s: Dictionary, hops: Array) -> void:
	var next := {}
	var bd := INF
	for b: Dictionary in within(s.get("edge", {}), s.to, D.BOUNCE.range):
		var d: float = b.pos.distance_to(s.to)
		if d < bd and b.hp > 0.0 and not b.id in s.been:
			bd = d
			next = b
	if next.is_empty():
		return
	var h := s.duplicate()
	h.merge({"from": s.to, "pos": s.to, "to": next.pos, "target": next.id, "dmg": s.dmg * D.BOUNCE.keep, "t": 0.0,
		"flight": maxf(0.1, bd / SHOT_SPEED), "bounce": s.bounce - 1, "been": s.been + [next.id], "hop": true, "done": false}, true)
	hops.append(h)


func _update_zones() -> void:
	var wet := _storms("storm")
	clung = _storms("cling")
	for z: Dictionary in zones:
		z.t -= DT
		var taken := Horde.zone(self, z)
		for kit: GDScript in KITS:
			taken = taken or kit.zone(self, z)
		if taken:
			continue
		if z.kind == "napalm":
			for b: Dictionary in _caught(z):
				_hurt_bug(b, z.dps * DT, DT, z.get("spell", false))
		elif z.kind == "storm":
			for b: Dictionary in near(z.pos, z.radius):
				if is_same(wet.get(b.id), z):
					_hurt_bug(b, z.dps * DT, DT, true)
					_poison(b, z.get("venom", 0.0) * DT)
				if z.slow > 0.0:
					_afflict(b, {"slow": z.slow, "time": 0.5}, 0.0)
		elif z.kind == "mine" and z.t > 0.0:
			z.arm -= DT
			if z.arm <= 0.0 and not (_low(near(z.pos, D.MINE_TRIP)) if z.get("low", false) else near(z.pos, D.MINE_TRIP)).is_empty():
				z.t = 0.0
				z.arm = 0.0
				_blow(z)
		elif z.t <= 0.0:
			_blow(z)
	zones = zones.filter(func(z: Dictionary) -> bool: return z.t > 0.0)


var cosy := 0.0 # how much sooner eggs come for somebody of ours who `warms` them
var cosy_at := -9 # the last tick anybody did


func warmth() -> float:
	return cosy if cosy_at >= tick - 1 else 0.0


var upkeep := {} # what somebody who looks after our structures does for them, {cut, more}
var kept_at := -9 # the last tick he did


func kept(key: String) -> float:
	return upkeep[key] if kept_at >= tick - 1 else 0.0


var clung := {} # id of a flyer -> which of the swarms round it (`cling`) hurts it this tick


## Zones of `kind` do not add up: which one hurts each body this tick, by its id. It is the worst of those over it.
func _storms(kind: String) -> Dictionary:
	var out := {}
	for z: Dictionary in zones:
		if z.kind == kind:
			for b: Dictionary in near(z.pos, z.radius):
				if not out.has(b.id) or out[b.id].dps < z.dps:
					out[b.id] = z
	return out


## Whom a zone hurts: `spell` ones came from an ability, `low` ones from a unit that hits only the ground.
func _caught(z: Dictionary) -> Array:
	var list := near(z.pos, z.radius)
	return _low(list) if z.get("low", false) else list


func _blow(z: Dictionary) -> void:
	for b: Dictionary in _caught(z):
		_hurt_bug(b, z.dmg * D.edge(z.get("edge", {}), D.BUGS[b.kind].weight), 1.0, z.get("spell", false))
		_afflict(b, {}, z.get("stun", 0.0))
		_poison(b, z.get("venom", 0.0))
	events.append({"type": "boom", "pos": z.pos, "radius": z.radius, "kind": z.kind})


## A fallen unit stands up again, once a round, if one that revives is alive in its room with the energy.
func _raise(u: Dictionary) -> void:
	if unbowed(u.kind):
		return
	for v: Dictionary in units:
		var p: Dictionary = ustats(v).get("passive", {}).get("revive", {})
		if p.is_empty() or v.hp <= 0.0 or v.room != u.room or v.energy < p.energy or not may_raise(u, p):
			continue
		v.energy -= p.energy
		u.raised = true
		u.hp = evened(u.max_hp * p.hp)
		u.cd = 0.0
		events.append({"type": "raise", "id": u.id, "kind": u.kind, "pos": u.pos, "from": v.pos})
		return


## Bosses are neither eaten nor turned, nothing keeps them from attacking or moves them (docs/enemy-design.md), and nobody but their own rule gets
## them up again.
static func unbowed(kind: String) -> bool:
	return D.UNITS.has(kind) and D.stats(kind).get("passive", {}).get("unbowed", false)


## Whether a trait `p` that revives is for a fallen unit `u`.
func may_raise(_u: Dictionary, _p: Dictionary) -> bool:
	return true


func _reap() -> void:
	var alive := bugs.filter(func(b: Dictionary) -> bool: return b.hp > 0.0)
	kills += bugs.size() - alive.size()
	if alive.size() < bugs.size():
		for b: Dictionary in bugs:
			if b.hp <= 0.0:
				for kit: GDScript in MORE:
					kit.felled(self, b)
		# What a kit does with the dead may kill or raise others.
		alive = bugs.filter(func(b: Dictionary) -> bool: return b.hp > 0.0)
	bugs = alive
	# A transport that falls drops what it carries where it fell, in the nearest room.
	for u: Dictionary in units.duplicate():
		if u.hp <= 0.0 and not u.cargo.is_empty() and not rooms.is_empty():
			_drop(u, nearest_room(u.pos))
	for u: Dictionary in units:
		if u.hp <= 0.0 and not u.has("expires") and not u.has("raised"):
			_raise(u)
	for u: Dictionary in units.duplicate():
		if u.hp <= 0.0:
			for kit: GDScript in MORE:
				if kit.fallen(self, u):
					break
	units = units.filter(func(u: Dictionary) -> bool: return u.hp > 0.0)
	var before := turrets.size()
	for t: Dictionary in turrets:
		if t.hp <= 0.0 and t.kind != "stone":
			events.append({"type": "gone", "kind": t.kind, "pos": t.pos, "expired": t.life <= 0.0})
	turrets = turrets.filter(func(t: Dictionary) -> bool: return t.hp > 0.0)
	_index()
	if turrets.size() < before:
		events.append({"type": "broke"})
