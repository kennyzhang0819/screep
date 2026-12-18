extends RefCounted
## Squad defense: the whole game state and a fixed 60 Hz tick. Bugs pour from the nest toward
## the hive through a chain of identical rooms. Every draw drops its troops into every room, and
## units stay in the room they were dropped in unless they fly. Plain data, deterministic: only
## `rng` is random. Commands: order, cast, set_mode, specialize, roll, exchange, summon, buy, ready.
## See docs/squad.md.

const D := preload("res://sim/squad_defs.gd")

const TICK_HZ := 60
const DT := 1.0 / TICK_HZ
const SQRT2 := 1.41421356
const NEIGHBOURS := [Vector2i(1, 0), Vector2i(-1, 0), Vector2i(0, 1), Vector2i(0, -1), Vector2i(1, 1), Vector2i(1, -1), Vector2i(-1, 1), Vector2i(-1, -1)]
const TURRET_R := 0.45
const HIVE_R := 0.6
const STONE_R := 0.32
const SLOP := 0.04 # how far two bodies may overlap before they push apart
const SHOT_SPEED := 14.0

var rng := RandomNumberGenerator.new()
var tick := 0
var map_name := ""
var size := Vector2i.ZERO
var ground := PackedByteArray() # 1 where bugs and units can walk
var nest := Vector2.ZERO
var hive := Vector2.ZERO
var region := PackedInt32Array() # room index per cell, -1 outside every room
var rooms: Array = [] # {cells, centre, lo, hi}
var flow := PackedFloat32Array() # walking distance to the hive per cell

var units: Array = [] # squad units and champions
var turrets: Array = [] # placed turrets and rampart stones
var bugs: Array = []
var shots: Array = []
var zones: Array = [] # timed ground effects: blasts with a fuse, burning ground
var events: Array = []

var state := "build" # build, wave, won, lost
var round := 1
var waves: Array = []
var build_left := D.BUILD_TIME
var hive_hp := D.HIVE_HP
var hive_cd := 0.0
var hive_aim := PI
var wave := 0 # pack of the current round being sent, from 1
var coins := D.START_COINS
var chips := D.CHIPS_PER_ROUND[0]
var buffs := {"dmg": 0.0, "hp": 0.0, "rate": 0.0}
var packs: Array = [] # unit packs this map draws from; rolls, heroes and the shop stay inside them

var _queue: Array = []
var _spawn_t := 0.0
var _in_pack := 0
var _next_id := 1
var _fields := {} # target cell -> distance field, for move orders
var _bucket := {} # cell -> bugs in it, rebuilt each tick
var _ground := {} # cell -> ground units and turrets in it, rebuilt each tick
var _ids := {} # id -> unit, bug or turret


func load_map(data: Dictionary, game_seed := 1) -> void:
	rng.seed = game_seed
	map_name = data.get("name", "")
	packs = Array(data.get("packs", D.PACK_IDS)).duplicate()
	waves = data.waves
	var rows: Array = data.rows
	size = Vector2i(String(rows[0]).length(), rows.size())
	ground.resize(size.x * size.y)
	region.resize(size.x * size.y)
	region.fill(-1)
	var room_cells := {}
	for y in size.y:
		var row: String = rows[y]
		for x in size.x:
			var ch := row[x]
			ground[x + y * size.x] = 0 if ch == "#" else 1
			if ch == "N":
				nest = Vector2(x, y) + Vector2(0.5, 0.5)
			elif ch == "H":
				hive = Vector2(x, y) + Vector2(0.5, 0.5)
			elif ch >= "0" and ch <= "9":
				var k := ch.to_int()
				region[x + y * size.x] = k
				if not room_cells.has(k):
					room_cells[k] = []
				room_cells[k].append(Vector2i(x, y))
	flow = _dijkstra(Vector2i(hive.floor()))
	var keys: Array = room_cells.keys()
	keys.sort()
	for k: int in keys:
		var cells: Array = room_cells[k]
		var lo := Vector2(INF, INF)
		var hi := -lo
		for c: Vector2i in cells:
			lo = lo.min(Vector2(c))
			hi = hi.max(Vector2(c) + Vector2.ONE)
		rooms.append({"cells": cells, "centre": (lo + hi) / 2.0, "lo": lo, "hi": hi})
	for r in rooms.size():
		for kind: String in D.START_SQUAD:
			_add_unit(kind, rooms[r].centre, 1, r)
	events.clear()


# --- grid ---

func inside(c: Vector2i) -> bool:
	return c.x >= 0 and c.y >= 0 and c.x < size.x and c.y < size.y


func walkable(c: Vector2i) -> bool:
	return inside(c) and ground[c.x + c.y * size.x] == 1


func flow_at(p: Vector2) -> float:
	var c := Vector2i(p.floor())
	return flow[c.x + c.y * size.x] if walkable(c) else INF


## Walking distance from every floor cell to `to`: 8 ways, no cutting past a wall corner.
func _dijkstra(to: Vector2i) -> PackedFloat32Array:
	var dist := PackedFloat32Array()
	dist.resize(size.x * size.y)
	dist.fill(INF)
	if not walkable(to):
		return dist
	dist[to.x + to.y * size.x] = 0.0
	var open: Array = [to]
	while not open.is_empty():
		# Small maps: a plain scan for the nearest open cell is fast enough.
		var best := 0
		for i in range(1, open.size()):
			if dist[open[i].x + open[i].y * size.x] < dist[open[best].x + open[best].y * size.x]:
				best = i
		var c: Vector2i = open[best]
		open.remove_at(best)
		var here := dist[c.x + c.y * size.x]
		for d: Vector2i in NEIGHBOURS:
			var n := c + d
			if not walkable(n) or (d.x != 0 and d.y != 0 and not (walkable(c + Vector2i(d.x, 0)) and walkable(c + Vector2i(0, d.y)))):
				continue
			var nd := here + (SQRT2 if d.x != 0 and d.y != 0 else 1.0)
			if nd < dist[n.x + n.y * size.x]:
				if dist[n.x + n.y * size.x] == INF:
					open.append(n)
				dist[n.x + n.y * size.x] = nd
	return dist


func _downhill(c: Vector2i, steps: int) -> Vector2:
	for i in steps:
		c = _next_cell(flow, c)
	return Vector2(c) + Vector2(0.5, 0.5)


func _next_cell(field: PackedFloat32Array, c: Vector2i) -> Vector2i:
	var best := c
	var low := field[c.x + c.y * size.x] if walkable(c) else INF
	for d: Vector2i in NEIGHBOURS:
		var n := c + d
		if not walkable(n) or (d.x != 0 and d.y != 0 and not (walkable(c + Vector2i(d.x, 0)) and walkable(c + Vector2i(0, d.y)))):
			continue
		if field[n.x + n.y * size.x] < low:
			low = field[n.x + n.y * size.x]
			best = n
	return best


## Which way to walk from `p` along a distance field: toward the cell two steps downhill.
func _steer(field: PackedFloat32Array, p: Vector2) -> Vector2:
	var c := Vector2i(p.floor())
	if not walkable(c):
		return Vector2.ZERO
	var a := _next_cell(field, c)
	var b := _next_cell(field, a)
	var aim := Vector2(b) + Vector2(0.5, 0.5)
	if b == c:
		return Vector2.ZERO
	return (aim - p).normalized()


func _field(to: Vector2i) -> PackedFloat32Array:
	if not _fields.has(to):
		if _fields.size() > 48:
			_fields.clear()
		_fields[to] = _dijkstra(to)
	return _fields[to]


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
	lo.y = maxi(lo.y, 0)
	hi.y = mini(hi.y, size.y - 1)
	# A wide search is cheaper over the bug list than over the cells it covers.
	if (hi.x - lo.x + 1) * (hi.y - lo.y + 1) > bugs.size():
		for b: Dictionary in bugs:
			if b.hp > 0.0 and b.pos.distance_to(at) <= r + D.BUGS[b.kind].r:
				out.append(b)
		return out
	for y in range(lo.y, hi.y + 1):
		for x in range(lo.x, hi.x + 1):
			for b: Dictionary in _bucket.get(Vector2i(x, y), []):
				if b.hp > 0.0 and b.pos.distance_to(at) <= r + D.BUGS[b.kind].r:
					out.append(b)
	return out


func room_at(p: Vector2) -> int:
	var c := Vector2i(p.floor())
	return region[c.x + c.y * size.x] if inside(c) else -1


## The closest point to `p` inside room `r`.
func clamp_to_room(r: int, p: Vector2, margin := 0.35) -> Vector2:
	if r < 0 or r >= rooms.size() or room_at(p) == r:
		return p
	var lo: Vector2 = rooms[r].lo + Vector2(margin, margin)
	var hi: Vector2 = rooms[r].hi - Vector2(margin, margin)
	return p.clamp(lo, hi)


## Packs the round `r` sends.
func waves_in(r: int) -> int:
	var n := 0
	for g: Array in waves[r - 1]:
		n += int(g[1])
	return ceili(n / float(D.PACK[mini(r, D.PACK.size()) - 1]))


func over() -> bool:
	return state == "won" or state == "lost"


## A unit's stats as they stand: with its mode (siege) applied while it is in it.
func ustats(u: Dictionary) -> Dictionary:
	return D.stats(u.kind, u.moded)


## Whether this map's packs hold `kind`.
func allows(kind: String) -> bool:
	return D.UNITS.has(kind) and D.UNITS[kind].pack in packs


func unit_stat(u: Dictionary, key: String) -> float:
	var s: Dictionary = ustats(u)
	var v: float = s[key]
	if key == "dmg":
		v *= pow(D.RANK_MULT, u.rank - 1) * (1.0 + buffs.dmg + u.aura_dmg) * D.ALLY_POWER
	elif key == "hp":
		v *= pow(D.RANK_MULT, u.rank - 1) * (1.0 + buffs.hp)
	elif key == "rate":
		v *= 1.0 + buffs.rate + u.aura_rate
	return v


# --- commands ---

## type: move, attack (a bug id), attack_move, hold or stop.
## type: move, attack (a bug id), attack_move, hold or stop. With `queue` the order waits behind
## the unit's current orders (Shift). A compact group sent outside its own spread keeps its
## formation; otherwise every unit heads for the same point and they ball up there.
func order(ids: Array, type: String, at := Vector2.ZERO, target := -1, queue := false) -> void:
	var group: Array = []
	for id: int in ids:
		var u := _unit(id)
		# A unit in its mode (sieged) or changing into it is rooted and takes no orders.
		if not u.is_empty() and not u.moded and u.shift <= 0.0:
			group.append(u)
	if group.is_empty():
		return
	var mid := Vector2.ZERO
	var box := Rect2(group[0].pos, Vector2.ZERO)
	for u: Dictionary in group:
		mid += u.pos
		box = box.expand(u.pos)
	mid /= group.size()
	var keep_shape: bool = type in ["move", "attack_move"] and group.size() > 1 and maxf(box.size.x, box.size.y) <= D.FORMATION and not box.grow(0.5).has_point(at)
	# Units sent to one shared point count arrivals together, per room, so the spot they stop
	# around grows as they come in instead of all fighting for its centre.
	var flocks := {}
	for u: Dictionary in group:
		var goal: Vector2 = at + (u.pos - mid if keep_shape else Vector2.ZERO)
		if not walkable(Vector2i(goal.floor())):
			goal = at
		if not u.air:
			goal = clamp_to_room(u.room, goal)
		var o := {"type": type, "at": goal if type != "stop" and type != "hold" else u.pos, "target": target, "n": 1 if keep_shape else group.size()}
		if not keep_shape and group.size() > 1 and type in ["move", "attack_move"]:
			if not flocks.has(u.room):
				flocks[u.room] = {"done": 0, "area": 0.0}
			o.flock = flocks[u.room]
		if queue and type in ["move", "attack", "attack_move"] and u.order.type in ["move", "attack", "attack_move"]:
			u.queue.append(o)
			continue
		u.queue.clear()
		u.order = o
		u.stuck = 0.0
		u.best = INF
		u.since = 0.0
		if type == "move":
			u.wind = 0.0


## The unit's next queued order, or standing idle where it is.
func _next_order(u: Dictionary) -> void:
	u.stuck = 0.0
	u.best = INF
	u.since = 0.0
	if not u.queue.is_empty():
		u.order = u.queue.pop_front()
	else:
		u.order = {"type": "stop", "at": u.pos, "target": -1}


func cast(id: int, at := Vector2.ZERO) -> bool:
	var u := _unit(id)
	if u.is_empty() or u.ab > 0.0 or u.shift > 0.0 or over():
		return false
	var s := ustats(u)
	# Units without an active ability, and those whose ability goes off by itself, ignore Q.
	if not s.has("ability") or s.ability.get("auto", false):
		return false
	return _use(u, at)


func _use(u: Dictionary, at: Vector2) -> bool:
	var a: Dictionary = ustats(u).ability
	if a.aim:
		if u.pos.distance_to(at) > a.reach:
			at = u.pos + (at - u.pos).normalized() * a.reach
	else:
		at = u.pos
	if a.name == "build":
		var spot := _build_spot(u, at)
		if spot.x < 0:
			return false
		at = Vector2(spot) + Vector2(0.5, 0.5)
		u.post = at
	u.ab = a.cd
	var power: float = pow(D.RANK_MULT, u.rank - 1) * (1.0 + buffs.dmg)
	events.append({"type": "cast", "id": u.id, "kind": u.kind, "ability": a.name, "pos": at, "from": u.pos})
	match a.name:
		"brace":
			u.brace = a.time
			for b: Dictionary in near(u.pos, a.taunt):
				b.taunt = u.id
				b.taunt_t = a.time
		"volley", "charge", "meteor", "barrage":
			zones.append({"kind": a.name, "pos": at, "radius": a.radius, "dmg": a.dmg * power, "t": a.get("fuse", 0.35), "stun": a.get("stun", 0.0)})
		"napalm":
			zones.append({"kind": "napalm", "pos": at, "radius": a.radius, "dps": a.dps * power, "t": a.time})
		"mend":
			for v: Dictionary in units:
				if v.pos.distance_to(u.pos) <= a.radius:
					v.hp = minf(v.max_hp, v.hp + a.heal * pow(D.RANK_MULT, u.rank - 1))
		"nova", "quake":
			for b: Dictionary in near(u.pos, a.radius):
				b.stun = maxf(b.stun, a.stun)
				_hurt_bug(b, a.dmg * power)
		"build":
			var hp: float = D.TURRETS[a.turret].hp * pow(D.RANK_MULT, u.rank - 1)
			var t := {"id": _id(), "kind": a.turret, "pos": at, "hp": hp, "max_hp": hp, "cd": 0.0, "life": a.life, "max_life": a.life,
				"aim": 0.0, "firing": false, "beam": Vector2.ZERO, "room": u.room, "power": pow(D.RANK_MULT, u.rank - 1)}
			turrets.append(t)
			_ids[t.id] = t
			events.append({"type": "place", "id": t.id, "kind": t.kind, "pos": t.pos})
		"rampart":
			var along := _steer(flow, at)
			if along == Vector2.ZERO:
				along = Vector2.RIGHT
			var across := along.orthogonal()
			var n := int(a.len / 0.6)
			for i in n + 1:
				var p: Vector2 = at + across * (i - n / 2.0) * 0.6
				if walkable(Vector2i(p.floor())):
					turrets.append({"id": _id(), "kind": "stone", "pos": p, "hp": a.hp / (n + 1), "max_hp": a.hp / (n + 1), "cd": 0.0, "life": a.time, "aim": 0.0, "firing": false})
	return true


## Basic gacha: one coin, one random bundle of this round's pool, dropped into every room.
func roll() -> bool:
	if coins <= 0 or over():
		return false
	var pool: Array = []
	var weights: Array = []
	for name: String in D.BUNDLES:
		if D.BUNDLES[name].from <= round and D.BUNDLES[name].packs.all(func(p: String) -> bool: return p in packs):
			pool.append(name)
			weights.append(float(D.BUNDLES[name].w))
	if pool.is_empty():
		return false
	coins -= 1
	var name: String = pool[rng.rand_weighted(PackedFloat32Array(weights))]
	var b: Dictionary = D.BUNDLES[name]
	for r in rooms.size():
		var at: Vector2 = rooms[r].centre
		var n := 0
		for kind: String in b.get("units", {}):
			for k in b.units[kind]:
				# Spread the drop so a bundle lands as a crowd, not one stack.
				var p := at + Vector2.from_angle(n * 2.4) * (0.3 + 0.18 * sqrt(n))
				_add_unit(kind, p if room_at(p) == r else at, 1, r)
				n += 1
	for kind: String in b.get("effects", []):
		_apply_effect(kind)
	events.append({"type": "roll", "bundle": name})
	return true


## One coin for a random handful of chips.
func exchange() -> bool:
	if coins <= 0 or over():
		return false
	coins -= 1
	var got := rng.randi_range(D.EXCHANGE[0], D.EXCHANGE[1])
	chips += got
	events.append({"type": "exchange", "amount": got})
	return true


## A troop bought with chips for room `room`.
func buy(kind: String, room := 0) -> bool:
	if not D.SHOP.has(kind) or not allows(kind) or chips < D.SHOP[kind] or over():
		return false
	chips -= D.SHOP[kind]
	room = clampi(room, 0, rooms.size() - 1)
	_add_unit(kind, rooms[room].centre, 1, room)
	events.append({"type": "buy", "kind": kind})
	return true


func _apply_effect(kind: String) -> void:
	if kind == "renew":
		for u: Dictionary in units:
			u.hp = u.max_hp
	else:
		for key: String in D.EFFECTS[kind]:
			buffs[key] += D.EFFECTS[kind][key]
		if D.EFFECTS[kind].has("hp"):
			for u: Dictionary in units:
				var was: float = u.max_hp
				u.max_hp = unit_stat(u, "hp")
				u.hp += u.max_hp - was


## Hero gacha: chips for a random hero of `tier`. Like every gacha it lands in every room.
func summon(tier: int) -> bool:
	var kinds := heroes(tier)
	if chips < D.HERO_COST[tier] or kinds.is_empty() or over():
		return false
	chips -= D.HERO_COST[tier]
	var kind: String = kinds[rng.randi_range(0, kinds.size() - 1)]
	for r in rooms.size():
		var u := _add_unit(kind, rooms[r].centre, 1, r)
		events.append({"type": "summon", "id": u.id, "kind": u.kind, "pos": u.pos})
	return true


## Heroes of `tier` this map's packs can roll.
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
	if not D.stats(variant).has("mode"):
		u.moded = false
		u.mode_to = false
		u.shift = 0.0
	u.air = D.stats(variant).get("air", false)
	u.max_hp = unit_stat(u, "hp")
	u.hp = share * u.max_hp
	events.append({"type": "specialize", "id": u.id, "kind": variant, "pos": u.pos})
	return true


## Switches a unit's mode (a howitzer's siege) on or off. In the build phase it is instant;
## during a wave the unit spends the mode's `time` changing over, rooted and not firing.
func set_mode(id: int, on: bool) -> bool:
	var u := _unit(id)
	if u.is_empty() or over() or not D.stats(u.kind).has("mode"):
		return false
	if (u.mode_to if u.shift > 0.0 else u.moded) == on:
		return false
	u.mode_to = on
	u.queue.clear()
	u.order = {"type": "hold" if on else "stop", "at": u.pos, "target": -1}
	u.wind = 0.0
	u.walking = false
	if state == "build":
		u.moded = on
		u.shift = 0.0
	else:
		u.shift = D.stats(u.kind).mode.time
	events.append({"type": "mode", "id": u.id, "kind": u.kind, "on": on, "pos": u.pos})
	return true


## A cell a turret may stand on: in a room, clear of turrets and bugs. Units step aside.
func can_place(c: Vector2i) -> bool:
	# Turrets stand in rooms, never in the halls between them.
	if not walkable(c) or region[c.x + c.y * size.x] < 0 or Vector2(c).distance_to(hive.floor()) < 1.5 or Vector2(c).distance_to(nest.floor()) < 3.0:
		return false
	var at := Vector2(c) + Vector2(0.5, 0.5)
	for list: Array in [bugs, turrets]:
		for x: Dictionary in list:
			if x.pos.distance_to(at) < 0.7:
				return false
	return true


## The free cell in the builder's room nearest `at`, within its reach; x is -1 when there is none.
func _build_spot(u: Dictionary, at: Vector2) -> Vector2i:
	var reach: float = ustats(u).ability.reach
	var best := Vector2i(-1, -1)
	var bd := INF
	var c := Vector2i(at.floor())
	for dy in range(-2, 3):
		for dx in range(-2, 3):
			var k := c + Vector2i(dx, dy)
			if k.x < 0 or k.y < 0 or k.x >= size.x or k.y >= size.y or region[k.x + k.y * size.x] != u.room or not can_place(k):
				continue
			var p := Vector2(k) + Vector2(0.5, 0.5)
			var d := p.distance_to(at)
			if d < bd and p.distance_to(u.pos) <= reach + 1.0:
				bd = d
				best = k
	return best


func ready() -> void:
	if state == "build":
		_start_wave()


# --- the tick ---

func step() -> void:
	if over():
		return
	tick += 1
	# The view takes events after each step; a long run with no reader must not pile them up.
	if events.size() > 4000:
		events.clear()
	if state == "build":
		build_left -= DT
		if build_left <= 0.0:
			_start_wave()
	elif state == "wave":
		_spawn()
	_fill_buckets()
	_move_bugs()
	_passives()
	_move_units()
	_collide()
	_push_off_hive()
	_keep_in_rooms()
	_update_turrets()
	_update_hive()
	_update_shots()
	_update_zones()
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
	var u := {"id": _id(), "kind": kind, "rank": rank, "pos": spot, "hp": 0.0, "max_hp": 0.0, "cd": 0.0, "ab": 0.0,
		"brace": 0.0, "aim": 0.0, "firing": false, "target": -1, "stuck": 0.0, "champion": D.CHAMPIONS.has(kind), "air": D.stats(kind).get("air", false), "room": room, "last": spot,
		"moded": false, "mode_to": false, "shift": 0.0, "aura_dmg": 0.0, "aura_rate": 0.0, "taunt_cd": 0.0,
		"order": {"type": "stop", "at": spot, "target": -1}, "queue": [], "wind": 0.0, "face": 0.0, "push": 1.0, "walking": false, "returning": false, "best": INF, "since": 0.0}
	u.max_hp = unit_stat(u, "hp")
	u.hp = u.max_hp
	units.append(u)
	_ids[u.id] = u
	events.append({"type": "join", "id": u.id, "kind": kind, "pos": u.pos, "rank": rank})
	if not u.champion:
		_merge(kind, rank)
	return u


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
	_queue.clear()
	var groups: Array = []
	for g: Array in waves[round - 1]:
		groups.append([g[0], int(g[1])])
	# Groups take turns so a wave is a mix, not one kind after another.
	var left := true
	while left:
		left = false
		for g: Array in groups:
			if g[1] > 0:
				_queue.append(g[0])
				g[1] -= 1
				left = true
	_spawn_t = 0.0
	_in_pack = 0
	wave = 0
	events.append({"type": "wave", "round": round})


func _end_round() -> void:
	coins += D.COINS_PER_ROUND
	if D.ARMY_RESETS:
		units.clear()
		turrets.clear()
		zones.clear()
		_index()
	for u: Dictionary in units:
		u.hp = minf(u.max_hp, u.hp + u.max_hp * 0.5)
	events.append({"type": "cleared", "round": round})
	if round >= waves.size():
		state = "won"
		return
	round += 1
	state = "build"
	build_left = D.BUILD_TIME
	chips += _stipend()


func _stipend() -> int:
	return D.CHIPS_PER_ROUND[mini(round, D.CHIPS_PER_ROUND.size()) - 1]


func _spawn() -> void:
	_spawn_t -= DT
	if _spawn_t > 0.0 or _queue.is_empty():
		return
	if bugs.size() >= D.ALIVE_CAP:
		_spawn_t = 0.5
		return
	_in_pack += 1
	if _in_pack == 1:
		wave += 1
	_spawn_t = D.SPAWN_GAP
	if _in_pack >= D.PACK[mini(round, D.PACK.size()) - 1]:
		_in_pack = 0
		_spawn_t = D.PACK_GAP
	var kind: String = _queue.pop_front()
	var s: Dictionary = D.BUGS[kind]
	var hp: float = s.hp * (1.0 + D.HP_GROWTH * (round - 1))
	var at := nest + Vector2(rng.randf_range(-1.2, 1.2), rng.randf_range(-1.2, 1.2))
	if not walkable(Vector2i(at.floor())):
		at = nest
	bugs.append({"id": _id(), "kind": kind, "pos": at, "hp": hp, "max_hp": hp, "cd": 0.0, "stun": 0.0, "slow": 0.0,
		"slow_t": 0.0, "target": -1, "taunt": -1, "taunt_t": 0.0, "passed": 0, "aim": 0.0, "look": rng.randi_range(0, 9), "biting": false})
	_ids[bugs[-1].id] = bugs[-1]


func _fill_buckets() -> void:
	_bucket.clear()
	for b: Dictionary in bugs:
		var c := Vector2i(b.pos.floor())
		if not _bucket.has(c):
			_bucket[c] = []
		_bucket[c].append(b)
	# Ground units and turrets by cell, for bugs looking for something to bite.
	_ground.clear()
	for list: Array in [units, turrets]:
		for x: Dictionary in list:
			if x.get("air", false):
				continue
			var c := Vector2i(x.pos.floor())
			if not _ground.has(c):
				_ground[c] = []
			_ground[c].append(x)


# --- bugs ---

func _move_bugs() -> void:
	for b: Dictionary in bugs:
		var s: Dictionary = D.BUGS[b.kind]
		b.cd -= DT
		b.taunt_t -= DT
		b.slow_t -= DT
		if b.stun > 0.0:
			b.stun -= DT
			continue
		var foe := _bug_target(b, s)
		b.biting = false
		var speed: float = (s.speed + (D.CHARGE_SPEED if round >= D.CHARGE_ROUND else 0.0)) * (1.0 - b.slow if b.slow_t > 0.0 else 1.0)
		# Charge: once per bug, a short dash at the first squad body it goes for.
		if b.get("lunge", 0.0) > 0.0:
			b.lunge -= DT
			speed *= D.LUNGE.speed
		if not foe.is_empty():
			var gap: float = b.pos.distance_to(foe.pos) - s.r - _radius(foe)
			b.aim = (foe.pos - b.pos).angle()
			if round >= D.CHARGE_ROUND and not b.has("lunge") and gap < D.LUNGE.range:
				b.lunge = D.LUNGE.time
				events.append({"type": "lunge", "pos": b.pos})
			if gap <= s.reach:
				b.biting = true
				if b.cd <= 0.0:
					b.cd = 1.0 / s.rate
					_hurt_squad(foe, s.dmg, b)
					events.append({"type": "bite", "id": b.id, "target": foe.id, "kind": b.kind, "pos": b.pos, "to": foe.pos, "ranged": s.reach > 1.0})
				continue
			b.pos += (foe.pos - b.pos).normalized() * speed * DT
		elif b.pos.distance_to(hive) - s.r - HIVE_R <= s.reach:
			b.biting = true
			b.aim = (hive - b.pos).angle()
			if b.cd <= 0.0:
				b.cd = 1.0 / s.rate
				_hurt_hive(s.dmg)
				events.append({"type": "bite", "id": b.id, "target": -1, "kind": b.kind, "pos": b.pos, "to": hive, "ranged": s.reach > 1.0})
		else:
			var dir := _steer(flow, b.pos)
			if dir != Vector2.ZERO:
				b.aim = dir.angle()
			b.pos += dir * speed * DT


func _bug_target(b: Dictionary, s: Dictionary) -> Dictionary:
	if b.taunt_t > 0.0:
		var t := _unit(b.taunt)
		if not t.is_empty():
			return t
	var reach: float = maxf(D.AGGRO, s.reach + 0.6)
	if b.target != -1:
		var keep := _squad_body(b.target)
		if not keep.is_empty() and keep.pos.distance_to(b.pos) <= reach + 1.0 and (tick + b.id) % 12 != 0:
			return keep
	elif (tick + b.id) % 4 != 0:
		return {}
	var best := {}
	var bd := INF
	var c := Vector2i(b.pos.floor())
	var span := int(ceil(reach + 1.25))
	for y in range(c.y - span, c.y + span + 1):
		for x in range(c.x - span, c.x + span + 1):
			for t: Dictionary in _ground.get(Vector2i(x, y), []):
				if t.hp <= 0.0:
					continue
				var d: float = t.pos.distance_to(b.pos) - _radius(t)
				if d < reach and d < bd:
					bd = d
					best = t
	b.target = best.get("id", -1)
	return best


func _squad_body(id: int) -> Dictionary:
	var x: Dictionary = _ids.get(id, {})
	return x if not x.has("slow") and x.get("hp", 0.0) > 0.0 else {}


func _radius(x: Dictionary) -> float:
	if x.has("rank"):
		return D.stats(x.kind).r
	if x.has("life"):
		return STONE_R if x.kind == "stone" else TURRET_R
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


## The hive's cannon shells the nearest bug in range.
func _update_hive() -> void:
	hive_cd -= DT
	var g: Dictionary = D.HIVE_GUN
	var foe := {}
	var bd := INF
	for b: Dictionary in near(hive, g.range):
		var d: float = b.pos.distance_to(hive)
		if d < bd:
			bd = d
			foe = b
	if foe.is_empty():
		return
	hive_aim = (foe.pos - hive).angle()
	if hive_cd > 0.0:
		return
	hive_cd = 1.0 / g.rate
	shots.append({"kind": "hive", "pos": hive, "from": hive, "to": foe.pos, "target": foe.id, "dmg": g.dmg,
		"splash": g.splash, "t": 0.0, "flight": maxf(0.15, bd / SHOT_SPEED), "lob": false})
	events.append({"type": "shoot", "kind": "hive", "pos": hive, "dir": hive_aim})


## Units cannot leave their room; whatever pushed one out, it goes back to where it last stood inside.
func _keep_in_rooms() -> void:
	for u: Dictionary in units:
		if u.air or u.room < 0:
			continue
		if room_at(u.pos) != u.room:
			u.pos = clamp_to_room(u.room, u.pos, 0.02)
		if room_at(u.pos) == u.room:
			u.last = u.pos
		else:
			u.pos = u.last


# --- squad ---

## Passive traits: auras, regeneration, taunts, and abilities a unit uses by itself.
func _passives() -> void:
	for u: Dictionary in units:
		u.aura_dmg = 0.0
		u.aura_rate = 0.0
	for u: Dictionary in units:
		var s := ustats(u)
		var p: Dictionary = s.get("passive", {})
		if p.has("aura"):
			var a: Dictionary = p.aura
			for v: Dictionary in units:
				if v.room == u.room and v.pos.distance_to(u.pos) <= a.radius:
					v.aura_dmg = maxf(v.aura_dmg, a.get("dmg", 0.0))
					v.aura_rate = maxf(v.aura_rate, a.get("rate", 0.0))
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
		if s.has("ability") and s.ability.get("rebuild", false) and u.ab <= 0.0 and state == "wave" and (tick + u.id) % 10 == 0:
			if not _use(u, u.get("post", u.pos)):
				_use(u, u.pos)
		if s.has("ability") and s.ability.get("auto", false) and u.ab <= 0.0 and u.shift <= 0.0 and (tick + u.id) % 10 == 0:
			var a: Dictionary = s.ability
			var go := false
			if a.name == "mend":
				for v: Dictionary in units:
					if v.room == u.room and v.hp < v.max_hp * 0.7 and v.pos.distance_to(u.pos) <= a.radius:
						go = true
						break
			else:
				go = near(u.pos, a.get("radius", 2.0)).size() >= 3
			if go:
				_use(u, u.pos)


func _move_units() -> void:
	for u: Dictionary in units:
		var s: Dictionary = ustats(u)
		u.cd -= DT
		u.ab -= DT
		u.brace -= DT
		u.firing = false
		u.walking = false
		if u.shift > 0.0:
			# Changing mode: rooted and silent until it is done.
			u.shift -= DT
			u.push = 0.0
			u.wind = 0.0
			if u.shift <= 0.0:
				u.moded = u.mode_to
				s = ustats(u)
			else:
				continue
		if u.moded and u.order.type != "hold":
			u.order = {"type": "hold", "at": u.pos, "target": -1}
			u.queue.clear()
		u.push = 0.0 if u.order.type == "hold" else 1.0
		var o: Dictionary = u.order
		var foe := {}
		if o.type == "attack":
			foe = find(o.target)
			if foe.is_empty() or not foe.has("slow"):
				_next_order(u)
				o = u.order
				foe = {}
		if s.role == "heal":
			if _heal(u, s):
				continue
		elif foe.is_empty() and o.type != "move":
			foe = _unit_target(u, s, o)
		if not foe.is_empty():
			var gap: float = u.pos.distance_to(foe.pos) - s.r - D.BUGS[foe.kind].r
			u.aim = (foe.pos - u.pos).angle()
			if gap <= s.range:
				if o.type != "hold":
					u.push = 0.3
				_attack(u, s, foe)
				continue
			u.wind = 0.0
			if o.type != "hold":
				u.push = 0.15
				u.walking = true
				_walk(u, foe.pos, s.speed, true)
			continue
		u.wind = 0.0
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
			var left: float = u.pos.distance_to(o.at)
			if left < u.best - 0.05:
				u.best = left
				u.since = 0.0
			else:
				u.since += DT
			if u.since > D.GIVE_UP:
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
		u.face = rotate_toward(u.face, u.aim, D.TURN * DT)



func _unit_target(u: Dictionary, s: Dictionary, o: Dictionary) -> Dictionary:
	var look: float = s.range + s.r + (0.6 if o.type == "hold" else 2.0)
	var least: float = s.get("min", 0.0) # a sieged gun cannot hit bugs this close
	# Keep the last target while it stays in sight; look again only now and then.
	var keep: Dictionary = _ids.get(u.target, {})
	if keep.has("slow") and keep.hp > 0.0 and keep.pos.distance_to(u.pos) <= look + keep_r(keep) and keep.pos.distance_to(u.pos) >= least and (tick + u.id) % 8 != 0:
		return keep
	if keep.is_empty() and u.target != -1:
		u.target = -1
	elif u.target == -1 and (tick + u.id) % 4 != 0:
		return {}
	var best := {}
	var bd := INF
	for b: Dictionary in near(u.pos, look):
		var d: float = b.pos.distance_to(u.pos)
		if d < bd and d >= least:
			bd = d
			best = b
	# Idle units chase only so far from where they were told to stand.
	if not best.is_empty() and o.type == "stop" and best.pos.distance_to(o.at) > s.range + D.LEASH:
		best = {}
	u.target = best.get("id", -1)
	return best


func keep_r(b: Dictionary) -> float:
	return D.BUGS[b.kind].r


func _attack(u: Dictionary, s: Dictionary, foe: Dictionary) -> void:
	match s.role:
		"cone":
			u.firing = true
			var dps := unit_stat(u, "dmg")
			var chill: Dictionary = s.get("passive", {}).get("chill", {})
			for b: Dictionary in near(u.pos, s.range + s.r):
				if absf(angle_difference(u.aim, (b.pos - u.pos).angle())) < 0.55:
					_hurt_bug(b, dps * DT)
					_afflict(b, chill, 0.0)
		_:
			if u.cd > 0.0:
				return
			# The swing or draw before the hit lands; moving away in this window cancels it.
			u.wind += DT
			if u.wind < D.WINDUP.get(s.role, 0.1):
				return
			u.wind = 0.0
			u.cd = 1.0 / unit_stat(u, "rate")
			var dmg := unit_stat(u, "dmg")
			if s.role == "melee":
				if s.has("cleave"):
					for b: Dictionary in near(foe.pos, s.cleave):
						_hurt_bug(b, dmg)
				else:
					_hurt_bug(foe, dmg)
				events.append({"type": "strike", "id": u.id, "target": foe.id, "kind": u.kind, "pos": foe.pos, "dir": u.aim})
			else:
				var lob: bool = s.role == "lob"
				shots.append({"kind": u.kind, "pos": u.pos, "from": u.pos, "to": foe.pos, "target": foe.id, "dmg": dmg,
					"splash": s.get("splash", 0.0), "t": 0.0, "flight": maxf(0.2, u.pos.distance_to(foe.pos) / (6.0 if lob else SHOT_SPEED)), "lob": lob,
					"chill": s.get("passive", {}).get("chill", {}), "stun": s.get("stun", 0.0)})
				events.append({"type": "shoot", "id": u.id, "kind": u.kind, "pos": u.pos, "dir": u.aim})


## Medics mend the most hurt ally in reach; returns true while they are busy at it.
func _heal(u: Dictionary, s: Dictionary) -> bool:
	var best := {}
	var low := 0.999
	for v: Dictionary in units:
		if v.room != u.room or v.hp >= v.max_hp:
			continue
		var k: float = v.hp / v.max_hp
		if k < low and v.pos.distance_to(u.pos) <= s.range + 3.0:
			low = k
			best = v
	if best.is_empty():
		return false
	u.aim = (best.pos - u.pos).angle()
	if best.pos.distance_to(u.pos) <= s.range:
		u.firing = true
		u.target = best.id
		best.hp = minf(best.max_hp, best.hp + unit_stat(u, "dmg") * DT)
	elif u.order.type != "hold":
		_walk(u, best.pos, s.speed, true)
	return true


func _walk(u: Dictionary, to: Vector2, speed: float, chase: bool) -> void:
	if not u.air:
		to = clamp_to_room(u.room, to)
	var dir: Vector2
	# Inside a room, and for flyers, the way is always straight.
	if u.air or u.room >= 0 or to.distance_to(u.pos) < 1.5 or _clear_line(u.pos, to):
		dir = (to - u.pos).normalized()
	else:
		var goal := Vector2i(to.floor())
		dir = _steer(_field(goal) if walkable(goal) else flow, u.pos)
	if dir == Vector2.ZERO:
		dir = (to - u.pos).normalized()
	u.pos += dir * minf(speed * DT, u.pos.distance_to(to))
	if not chase:
		u.aim = dir.angle()


func _clear_line(a: Vector2, b: Vector2) -> bool:
	var n := int(a.distance_to(b) / 0.4) + 1
	for i in n + 1:
		if not walkable(Vector2i(a.lerp(b, float(i) / n).floor())):
			return false
	return true


## `from` is the bug that bit, for thorns.
func _hurt_squad(x: Dictionary, dmg: float, from := {}) -> void:
	if x.hp <= 0.0:
		return
	var p: Dictionary = {}
	if x.has("rank"):
		var s := ustats(x)
		p = s.get("passive", {})
		if x.brace > 0.0:
			dmg *= 1.0 - s.get("ability", {}).get("cut", 0.0)
		dmg = maxf(1.0, dmg - p.get("armor", 0.0))
		if p.has("thorns") and not from.is_empty():
			_hurt_bug(from, p.thorns)
	x.hp -= dmg
	if x.hp <= 0.0:
		events.append({"type": "down", "id": x.id, "kind": x.kind, "pos": x.pos})
		if p.has("death"):
			# On death: burning ground or a blast where the unit fell.
			var d: Dictionary = p.death
			var power: float = pow(D.RANK_MULT, x.rank - 1) * (1.0 + buffs.dmg)
			zones.append({"kind": d.kind, "pos": x.pos, "radius": d.radius, "dps": d.get("dps", 0.0) * power, "dmg": d.get("dmg", 0.0) * power, "t": d.time, "stun": 0.0})


## Slows from a chilling attack and stuns from a stunning shell.
func _afflict(b: Dictionary, chill: Dictionary, stun: float) -> void:
	if not chill.is_empty():
		b.slow = maxf(b.slow if b.slow_t > 0.0 else 0.0, chill.slow)
		b.slow_t = maxf(b.slow_t, chill.time)
	if stun > 0.0:
		b.stun = maxf(b.stun, stun)


func _hurt_bug(b: Dictionary, dmg: float) -> void:
	if b.hp <= 0.0:
		return
	b.hp -= dmg
	if b.hp <= 0.0:
		events.append({"type": "kill", "id": b.id, "kind": b.kind, "pos": b.pos})


# --- bodies push apart ---

func _collide() -> void:
	var refs: Array = []
	var pos := PackedVector2Array()
	var rad := PackedFloat32Array()
	var wt := PackedFloat32Array()
	var side := PackedByteArray() # 0 bug, 1 unit, 2 turret
	var cross := PackedFloat32Array() # how far a body gives way to the other side
	var cap := PackedFloat32Array() # the most a body can be pushed in one tick
	for b: Dictionary in bugs:
		refs.append(b)
		pos.append(b.pos)
		rad.append(D.BUGS[b.kind].r)
		wt.append(1.0)
		side.append(0)
		cross.append(0.0 if b.biting else 1.0)
		cap.append(D.BUGS[b.kind].speed * DT * D.PUSH_SPEED)
	for u: Dictionary in units:
		if u.air:
			continue
		refs.append(u)
		pos.append(u.pos)
		rad.append(D.stats(u.kind).r)
		wt.append(u.push * (0.4 if u.champion else 1.0))
		side.append(1)
		cross.append(1.0 if u.walking and u.order.type != "hold" else 0.0)
		cap.append(D.stats(u.kind).speed * DT * D.PUSH_SPEED)
	for t: Dictionary in turrets:
		refs.append(t)
		pos.append(t.pos)
		rad.append(_radius(t))
		wt.append(0.0)
		side.append(2)
		cross.append(0.0)
		cap.append(0.0)
	var n := refs.size()
	# Bodies sorted by map cell (a counting sort), so neighbours are a slice of `order`.
	var cells := size.x * size.y
	var cell := PackedInt32Array()
	cell.resize(n)
	var start := PackedInt32Array()
	start.resize(cells + 1)
	start.fill(0)
	for i in n:
		var c := Vector2i(pos[i].floor())
		var k: int = clampi(c.x, 0, size.x - 1) + clampi(c.y, 0, size.y - 1) * size.x
		cell[i] = k
		start[k + 1] += 1
	for k in cells:
		start[k + 1] += start[k]
	var fill := start.duplicate()
	var move := PackedVector2Array()
	move.resize(n)
	move.fill(Vector2.ZERO)
	var order := PackedInt32Array()
	order.resize(n)
	for i in n:
		order[fill[cell[i]]] = i
		fill[cell[i]] += 1
	for i in n:
		var cx: int = cell[i] % size.x
		var cy: int = cell[i] / size.x
		for y in range(maxi(cy - 1, 0), mini(cy + 2, size.y)):
			for x in range(maxi(cx - 1, 0), mini(cx + 2, size.x)):
				var k := x + y * size.x
				for m in range(start[k], start[k + 1]):
					var j: int = order[m]
					if j <= i:
						continue
					var d: Vector2 = pos[j] - pos[i]
					# Bodies may overlap by a hair, so a settled crowd stops nudging itself.
					var want: float = rad[i] + rad[j] - SLOP
					var len2 := d.length_squared()
					if len2 >= want * want:
						continue
					var len := sqrt(len2)
					var push := (d / len if len > 0.0001 else Vector2(1, 0).rotated((i * 7 + j) * 0.7)) * (want - len) * D.SEPARATE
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
					var total := wa + wb
					if total <= 0.0:
						continue
					move[i] -= push * wa / total
					move[j] += push * wb / total
	# Every overlap is measured before anything moves, and no body is pushed faster than it walks,
	# so a squeezed unit eases out instead of being flung.
	for i in n:
		if side[i] == 2 or move[i] == Vector2.ZERO:
			continue
		refs[i].pos = pos[i] + move[i].limit_length(cap[i])
		_unstick(refs[i], rad[i])


## Keeps a body out of the rock.
func _unstick(x: Dictionary, r: float) -> void:
	var c := Vector2i(x.pos.floor())
	if not walkable(c):
		var best := Vector2.INF
		for d: Vector2i in NEIGHBOURS:
			if walkable(c + d):
				var box := Rect2(Vector2(c + d), Vector2.ONE).grow(-0.02)
				var p := Vector2(clampf(x.pos.x, box.position.x, box.end.x), clampf(x.pos.y, box.position.y, box.end.y))
				if best == Vector2.INF or p.distance_to(x.pos) < best.distance_to(x.pos):
					best = p
		if best != Vector2.INF:
			x.pos = best
		return
	for d: Vector2i in NEIGHBOURS:
		var n := c + d
		if walkable(n):
			continue
		var box := Rect2(Vector2(n), Vector2.ONE)
		var q := Vector2(clampf(x.pos.x, box.position.x, box.end.x), clampf(x.pos.y, box.position.y, box.end.y))
		var away: Vector2 = x.pos - q
		var len := away.length()
		if len < r and len > 0.0001:
			x.pos += away / len * (r - len)


# --- turrets, shots, zones ---

func _update_turrets() -> void:
	for t: Dictionary in turrets:
		t.firing = false
		# Turrets set in the build phase start counting down when the wave starts.
		if state == "wave" or not t.has("max_life"):
			t.life -= DT
		if t.life <= 0.0:
			t.hp = 0.0
			continue
		if t.kind == "stone":
			continue
		var s: Dictionary = D.TURRETS[t.kind]
		t.cd -= DT * (1.0 + buffs.rate)
		var foe := {}
		var bd := INF
		for b: Dictionary in near(t.pos, s.range):
			var d: float = b.pos.distance_to(t.pos)
			if t.kind == "mortar" and d < s.min:
				continue
			var score := d
			if t.kind == "lightning":
				score = -b.hp
			elif t.kind == "mortar":
				score = flow_at(b.pos)
			if score < bd:
				bd = score
				foe = b
		if foe.is_empty():
			continue
		t.aim = (foe.pos - t.pos).angle()
		var power: float = (1.0 + buffs.dmg) * D.ALLY_POWER * t.get("power", 1.0)
		match t.kind:
			"flame":
				t.firing = true
				for b: Dictionary in near(t.pos, s.range):
					if absf(angle_difference(t.aim, (b.pos - t.pos).angle())) < s.cone:
						_hurt_bug(b, s.dps * power * DT)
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
						"splash": s.splash, "t": 0.0, "flight": s.flight, "lob": true})
					events.append({"type": "shoot", "id": t.id, "kind": "mortar", "pos": t.pos, "dir": t.aim})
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


func _update_shots() -> void:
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
		if s.splash > 0.0:
			for b: Dictionary in near(s.to, s.splash):
				_hurt_bug(b, s.dmg)
				_afflict(b, s.get("chill", {}), s.get("stun", 0.0))
			events.append({"type": "boom", "pos": s.to, "radius": s.splash, "kind": s.kind})
		elif not target.is_empty():
			_hurt_bug(target, s.dmg)
			_afflict(target, s.get("chill", {}), s.get("stun", 0.0))
			if s.kind == "glue":
				target.slow = D.TURRETS.glue.slow
				target.slow_t = D.TURRETS.glue.slow_time
			events.append({"type": "hit", "kind": s.kind, "pos": s.to, "dir": (s.to - s.from).angle()})
	shots = shots.filter(func(s: Dictionary) -> bool: return not s.get("done", false))


func _update_zones() -> void:
	for z: Dictionary in zones:
		z.t -= DT
		if z.kind == "napalm":
			for b: Dictionary in near(z.pos, z.radius):
				_hurt_bug(b, z.dps * DT)
		elif z.t <= 0.0:
			for b: Dictionary in near(z.pos, z.radius):
				_hurt_bug(b, z.dmg)
				if z.get("stun", 0.0) > 0.0:
					b.stun = maxf(b.stun, z.stun)
			events.append({"type": "boom", "pos": z.pos, "radius": z.radius, "kind": z.kind})
	zones = zones.filter(func(z: Dictionary) -> bool: return z.t > 0.0)


func _reap() -> void:
	bugs = bugs.filter(func(b: Dictionary) -> bool: return b.hp > 0.0)
	units = units.filter(func(u: Dictionary) -> bool: return u.hp > 0.0)
	var before := turrets.size()
	for t: Dictionary in turrets:
		if t.hp <= 0.0 and t.kind != "stone":
			events.append({"type": "gone", "kind": t.kind, "pos": t.pos, "expired": t.life <= 0.0})
	turrets = turrets.filter(func(t: Dictionary) -> bool: return t.hp > 0.0)
	_index()
	if turrets.size() < before:
		events.append({"type": "broke"})
