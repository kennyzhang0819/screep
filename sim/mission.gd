extends "res://sim/squad.gd"
## A mission: one commander, one big map to build a town on, and a script of days and nights, on the squad's own
## rules for bodies, orders, abilities and zombies. The map is a single room, so nobody is shut in.
## Commands on top of the squad's: roll_for, cancel, place, scrap, power, set_rally, hold_lantern. The rest lives in
## mission_works.gd (the town), mission_rolls.gd (whom the base rolls), mission_plot.gd (the script), mission_powers.gd and
## mission_knacks.gd (what only one commander does).

const M := preload("res://sim/mission_defs.gd")
const Works := preload("res://sim/mission_works.gd")
const Rolls := preload("res://sim/mission_rolls.gd")
const Plot := preload("res://sim/mission_plot.gd")
const Powers := preload("res://sim/mission_powers.gd")
const Knacks := preload("res://sim/mission_knacks.gd")

const LOOKS := 8 # ticks between two looks at whether a body can cut a corner
const NEAR_ENOUGH := 0.36 # square of how close to a corner a body turns to the next one

var who := {} # the commander
var plan := {} # the mission
var level := 1 # index into M.LEVELS
var copper: int: # a mission's word for the money of a run
	get: return chips
	set(n): chips = n
var oil := 0
var mined := {"copper": 0, "oil": 0} # in the whole mission

var core := {} # the base's own building, one of `turrets`
var lantern := {} # and the Lantern, with `way`, how far along the rails it is
var beacons: Array = [] # {pos, dock (tiles along the rails), light, lit}
var known := {} # upgrade id -> its level
var gang: Array = [] # outlaws and heroes that come back, {kind, id, rank, back}
var souls := 0.0
var gathered := 0.0 # souls in the whole mission
var waits := PackedFloat64Array() # seconds until each power can be used again
var pods: Array = [] # on their way down, {pos, t, time, units, stay}
var shells: Array = [] # still to fall, {pos, t, power}
var knack := {} # what this commander alone does, with what he knows laid over it (mission_knacks.gd)
var husks: Array = [] # shells of fallen machines, {kind, pos, face, rank, t, time, copper}
var threads: Array = [] # lines that hold a web together, [id, id]
var feeders := PackedVector2Array() # where Heartwoods stand
var lances: Array = [] # pillars of light, {pos, t, time, radius, dps, speed}
var leaving: Array = [] # ids of units that go again, with `leaves` seconds left

var phase := "day" # day, night or last
var day := 1
var left := 0.0 # seconds of the phase
var spent := 0.0 # and how much of it is gone
var clock := 0.0 # seconds since the mission began
var gates := {} # name -> where zombies climb out
var columns: Array = [] # zombies on their way up, {gate, kinds, goal, t}
var raids: Array = [] # announced, {gate, goal, kinds, t}
var bonuses: Array = [] # {id, state (shut, open, won, lost), t, ...the mission's entry}
var burnt := 0.0 # seconds the Lantern has burned at the wound
var hush := 0.0 # share of every later horde that stays down

var heights := PackedFloat32Array() # how high every cell lies, in levels: a ramp has the quarters between
var _maze := AStarGrid2D.new()
var _built := PackedByteArray() # 1 where a building stands
var _beside := PackedByteArray() # 1 there and next to it
var _road := PackedFloat32Array() # tiles along the rails at each of their corners
var by_rail := {} # cells too near the rails to build on
var claims := 0 # goes up whenever something takes ground or gives it back


## Opens a mission with a commander: the map, the base, the first miners and troops, and day one.
func begin(commander: String, mission := M.FIRST_MISSION, difficulty := 1, game_seed := 1) -> void:
	who = M.COMMANDERS[commander]
	plan = M.MISSIONS[mission]
	level = difficulty
	rng.seed = game_seed
	kills = 0
	copper = who.start.copper
	oil = who.start.oil
	unlocked = D.base_kinds()
	_lay()
	state = "wave" # the squad's rules for battle hold from start to end
	Works.open(self)
	Powers.open(self)
	Knacks.open(self)
	Plot.open(self)
	_index()
	events.clear()


# --- the ground ---

func _lay() -> void:
	size = Vector2i(plan.size[0], plan.size[1])
	var n := size.x * size.y
	ground.resize(n)
	ground.fill(0)
	feature.resize(n)
	feature.fill(0)
	region.resize(n)
	region.fill(-1)
	heights.resize(n)
	heights.fill(0.0)
	_built.resize(n)
	_built.fill(0)
	_beside.resize(n)
	_beside.fill(0)
	# A row of the map has a character for every cell: # for what nobody can walk on, else how high it lies, in quarters.
	for y in size.y:
		var row: String = plan.ground[y]
		for x in size.x:
			if row[x] != "#":
				_cut_out([x, y, 1, 1], 1)
				heights[x + y * size.x] = row.unicode_at(x) * 0.25 - 12.0
	_road = PackedFloat32Array([0.0])
	for i in range(1, plan.road.size()):
		_road.append(_road[-1] + _spot(plan.road[i]).distance_to(_spot(plan.road[i - 1])))
	by_rail.clear()
	for k in int(_road[-1] * 4.0) + 1:
		for d: Vector2 in Works.around(2.0):
			var at := (on_way(k / 4.0) + d).floor()
			if (at + Vector2(0.5, 0.5)).distance_to(on_way(k / 4.0)) < M.NEAR_ROAD:
				by_rail[Vector2i(at)] = true
	# Beacons are part of the rock.
	beacons.clear()
	for b: Dictionary in plan.beacons:
		var at := _spot(b.at)
		_cut_out([int(at.x), int(at.y), 1, 1], 0)
		beacons.append({"pos": at, "dock": way_of(_spot(b.dock)), "light": b.light, "lit": false})
	gates.clear()
	for g: String in plan.gates:
		gates[g] = _spot(plan.gates[g])
	hive = Vector2(-999, -999) # nobody's: the base is a building here
	crystal = Rect2i()
	vault = Rect2i()
	castle = Rect2i()
	nest_yard = Rect2i()
	nest = _spot(plan.wound)
	halls = []
	var home := _spot(plan.home.core)
	rooms = [{"id": "field", "name": plan.name, "cells": [], "lo": Vector2.ZERO, "hi": Vector2(size), "shrines": [], "solid": true, "home": true, "centre": home, "mouth": home, "into": Vector2.RIGHT}]
	_find_walls()
	_shade()
	_maze.region = Rect2i(Vector2i.ZERO, size)
	_maze.diagonal_mode = AStarGrid2D.DIAGONAL_MODE_ONLY_IF_NO_OBSTACLES
	_maze.default_compute_heuristic = AStarGrid2D.HEURISTIC_OCTILE
	_maze.default_estimate_heuristic = AStarGrid2D.HEURISTIC_OCTILE
	_maze.update()
	for i in n:
		if ground[i] == 0:
			_maze.set_point_solid(Vector2i(i % size.x, i / size.x))


func height(p: Vector2) -> float:
	var c := Vector2i(p.floor())
	return heights[c.x + c.y * size.x] if inside(c) else 0.0


## Shooters reach farther at whoever stands lower.
func ember_reach(u: Dictionary, s: Dictionary, b: Dictionary) -> float:
	var more := super(u, s, b)
	if not u.air and s.role in ["ranged", "lob", "beam"] and s.range > 1.0 and not s.has("circle") and _over(u.pos, b):
		more += M.UPHILL
	return more


func _over(p: Vector2, b: Dictionary) -> bool:
	return height(p) - height(b.pos) > 0.6 and not D.BUGS[b.kind].get("air", false)


## How much farther than it reaches a body on high ground looks about.
func _spare(x: Dictionary) -> float:
	return M.UPHILL if height(x.pos) > 0.6 else 0.0


func _in_range(t: Dictionary, b: Dictionary, far: float) -> bool:
	return b.pos.distance_to(t.pos) <= far + D.BUGS[b.kind].r or _over(t.pos, b)


static func _spot(a: Array) -> Vector2:
	return Vector2(a[0], a[1])


func _cut_out(r: Array, floor_: int) -> void:
	for y in range(int(r[1]), int(r[1] + r[3])):
		for x in range(int(r[0]), int(r[0] + r[2])):
			ground[x + y * size.x] = floor_
			region[x + y * size.x] = 0 if floor_ == 1 else -1


## The squad's sums of tight cells again, with what stands on the floor now counted in.
func _shade() -> void:
	_beside.fill(0)
	for i in _built.size():
		if _built[i] == 1:
			for dy in range(-1, 2):
				for dx in range(-1, 2):
					_beside[i + dx + dy * size.x] = 1
	var w := size.x + 1
	for y in size.y:
		var row := 0
		for x in size.x:
			var k := x + y * size.x
			row += 1 if _tight[k] == 1 or _beside[k] == 1 else 0
			_rough[x + 1 + (y + 1) * w] = _rough[x + 1 + y * w] + row


## The cells a building `wide` cells across covers when it stands at `at`, and where its middle then is.
static func footprint(at: Vector2, wide: int) -> Rect2i:
	return Rect2i(Vector2i((at - Vector2.ONE * (wide - 1) * 0.5).floor()), Vector2i.ONE * wide)


## A building goes up (or comes down): walkers plan their way round it.
func _claim(cells: Rect2i, yes: bool) -> void:
	claims += 1
	for y in range(cells.position.y, cells.end.y):
		for x in range(cells.position.x, cells.end.x):
			_built[x + y * size.x] = 1 if yes else 0
			_maze.set_point_solid(Vector2i(x, y), yes)
	_shade()


## How far along the rails the point nearest `p` is, and back.
func way_of(p: Vector2) -> float:
	var best := 0.0
	var bd := INF
	for i in plan.road.size() - 1:
		var a := _spot(plan.road[i])
		var b := _spot(plan.road[i + 1])
		var q := Geometry2D.get_closest_point_to_segment(p, a, b)
		if q.distance_to(p) < bd:
			bd = q.distance_to(p)
			best = _road[i] + a.distance_to(q)
	return best


func on_way(k: float) -> Vector2:
	for i in range(1, _road.size()):
		if k <= _road[i]:
			return _spot(plan.road[i - 1]).lerp(_spot(plan.road[i]), (k - _road[i - 1]) / (_road[i] - _road[i - 1]))
	return _spot(plan.road[-1])


# --- light ---

## Everything that shines: [where, how far].
func lights() -> Array:
	var out: Array = [[core.pos, float(plan.core_light)]] if not core.is_empty() else []
	if not lantern.is_empty():
		out.append([lantern.pos, float(plan.lantern.light)])
	for b: Dictionary in beacons:
		if b.lit:
			out.append([b.pos, float(b.light)])
	return out


func lit(p: Vector2, margin := 0.0) -> bool:
	return lights().any(func(l: Array) -> bool: return p.distance_to(l[0]) <= l[1] - margin)


# --- finding the way ---

func _open_cell(c: Vector2i) -> bool:
	return walkable(c) and _built[c.x + c.y * size.x] == 0


## The open cell nearest `p`, within 12 of it.
func _free_cell(p: Vector2) -> Vector2i:
	var c := Vector2i(p.floor()).clamp(Vector2i.ZERO, size - Vector2i.ONE)
	if _open_cell(c):
		return c
	for r in range(1, 13):
		var best := Vector2i(-1, -1)
		var bd := INF
		for y in range(-r, r + 1):
			for x in range(-r, r + 1):
				if maxi(absi(x), absi(y)) != r or not _open_cell(c + Vector2i(x, y)):
					continue
				var d := (Vector2(c + Vector2i(x, y)) + Vector2(0.5, 0.5)).distance_squared_to(p)
				if d < bd:
					bd = d
					best = c + Vector2i(x, y)
		if best.x >= 0:
			return best
	return c


func _clear_line(a: Vector2, b: Vector2, r := 0.0) -> bool:
	if _no_rock(a, b):
		return true
	var n := int(a.distance_to(b) / 0.4) + 1
	var side := (b - a).normalized().orthogonal() * r
	for i in n + 1:
		var p := a.lerp(b, float(i) / n)
		var c := Vector2i(p.floor())
		if not _open_cell(c):
			return false
		var k := c.x + c.y * size.x
		if r > 0.0 and (_tight[k] == 1 or _beside[k] == 1) and not (_open_cell(Vector2i((p + side).floor())) and _open_cell(Vector2i((p - side).floor()))):
			return false
	return true


## The corners on the way from `from` to `to` for a body of radius `r`, the goal last.
func trail(from: Vector2, to: Vector2, r: float) -> PackedVector2Array:
	if _clear_line(from, to, r):
		return PackedVector2Array([to])
	var goal := _free_cell(to)
	var cells := _maze.get_id_path(_free_cell(from), goal, true)
	var turns := PackedVector2Array() # only where the way bends can a corner be
	for i in cells.size():
		if i == 0 or i == cells.size() - 1 or cells[i] - cells[i - 1] != cells[i + 1] - cells[i]:
			turns.append(Vector2(cells[i]) + Vector2(0.5, 0.5))
	var out := PackedVector2Array()
	var at := from
	for i in range(1, turns.size()):
		if not _clear_line(at, turns[i], r):
			out.append(turns[i - 1])
			at = turns[i - 1]
	if not turns.is_empty():
		out.append(to if _open_cell(Vector2i(to.floor())) and cells[-1] == goal else turns[-1])
	return out if not out.is_empty() else PackedVector2Array([to])


## Where body `x` heads next on its way to `to`: the point itself once it is in sight, else the next corner.
func lead(x: Dictionary, to: Vector2, r: float) -> Vector2:
	var w: Dictionary = x.get("trail", {})
	if w.is_empty() or w.to.distance_squared_to(to) > 1.0 or tick - w.seen > TICK_HZ:
		w = {"to": to, "pts": trail(x.pos, to, r), "i": 0, "seen": tick}
		x.trail = w
	w.seen = tick
	var pts: PackedVector2Array = w.pts
	while w.i < pts.size() - 1 and x.pos.distance_squared_to(pts[w.i]) < NEAR_ENOUGH:
		w.i += 1
	if (tick + x.id) % LOOKS == 0:
		if w.i < pts.size() - 1 and _clear_line(x.pos, pts[w.i + 1], r):
			w.i += 1
		elif not _clear_line(x.pos, pts[w.i], r):
			# Pushed off its way: from here, then.
			w.pts = trail(x.pos, to, r)
			w.i = 0
			pts = w.pts
	return to if w.i == pts.size() - 1 and pts[-1].distance_squared_to(w.to) < 0.01 else pts[w.i]


func _waypoint(u: Dictionary, to: Vector2) -> Vector2:
	var p := lead(u, to, minf(D.stats(u.kind).r, D.WALL_R) - 0.03)
	if p == to:
		u.left = INF
		return to
	if u.left == INF:
		u.best = INF
	var pts: PackedVector2Array = u.trail.pts
	var far: float = u.pos.distance_to(p)
	for i in range(u.trail.i + 1, pts.size()):
		far += pts[i - 1].distance_to(pts[i])
	u.left = far
	return p


## Round held troops and guns it goes only as far as the next corner, which it can see.
func _way_round(u: Dictionary, _to: Vector2, aim: Vector2, speed: float, _plain: bool) -> Vector2:
	return super(u, aim, aim, speed, true)


func _bug_way(b: Dictionary, s: Dictionary, foe: Dictionary) -> Vector2:
	if s.get("air", false) or foe.get("air", false) or _walks_to(b, s, foe):
		b.erase("detour")
		return (foe.pos - b.pos).normalized()
	b.detour = lead(b, foe.pos, minf(s.r, D.WALL_R) - 0.03)
	return (b.detour - b.pos).normalized()


## Whether somebody on this open cell could walk to the Lantern: a town may shut a corner in.
func leads_out(c: Vector2i) -> bool:
	return not _maze.get_id_path(c, _free_cell(lantern.pos)).is_empty()


## The middle of the open cell nearest to `p` that leads out.
func way_out(p: Vector2) -> Vector2:
	for d: Vector2 in Works.around(9.0):
		var c := Vector2i((p + d).floor())
		if inside(c) and _open_cell(c) and leads_out(c):
			return Vector2(c) + Vector2(0.5, 0.5)
	return room_point(0, p)


func room_point(_r: int, p: Vector2) -> Vector2:
	return p if walkable(Vector2i(p.floor())) else Vector2(_free_cell(p)) + Vector2(0.5, 0.5)


func nearest_room(_p: Vector2) -> int:
	return 0


func flow_at(p: Vector2) -> float:
	return p.distance_to(lantern.pos) if not lantern.is_empty() else 0.0


# --- the horde ---

## Which way zombies are coming at `p` (a wall is raised across it).
func _flow_dir(p: Vector2, _near := false) -> Vector2:
	var sum := Vector2.ZERO
	for b: Dictionary in near(p, 6.0):
		sum += p - b.pos
	return sum.normalized() if sum.length() > 0.5 else (lantern.pos - p).normalized()


func _way_on(b: Dictionary, _near := false) -> Vector2:
	var to := Plot.goal(self, b)
	if b.pos.distance_squared_to(to) < 0.5:
		return Vector2.ZERO
	return (lead(b, to, minf(D.BUGS[b.kind].r, D.WALL_R) - 0.03) - b.pos).normalized()


func _way_left(b: Dictionary) -> float:
	return b.pos.distance_to(Plot.goal(self, b))


func _next_stop(b: Dictionary) -> Vector2:
	return Plot.goal(self, b)


func _rests(b: Dictionary, s: Dictionary) -> bool:
	return s.get("still", false) or Plot.sleeps(self, b)


func _dozes(b: Dictionary) -> bool:
	return b.has("asleep") or super(b)


## A ghoul that has had enough of one lot of troops looks for another: there is no hive to leave them for.
func _bug_target(b: Dictionary, s: Dictionary) -> Dictionary:
	if b.get("hunted", 0.0) > Horde.BORED:
		b.hunted = 0.0
		b.target = -1
	return super(b, s)


## What was called up fights whoever is near, else it goes where the horde comes from.
func _send_out(y: Dictionary) -> void:
	var foe := {}
	var bd := 14.0
	for b: Dictionary in bugs:
		var d: float = b.pos.distance_to(y.pos)
		if d < bd and b.hp > 0.0 and not b.has("asleep"):
			bd = d
			foe = b
	y.order = {"type": "attack_move", "at": foe.pos if not foe.is_empty() else y.pos, "target": -1}


func _push_off_hive() -> void:
	pass


func _update_hive() -> void:
	pass


## Notes who was hurt when, for the light to mend; armor for buildings, and what the commander knows about standing firm.
func _hurt_squad(x: Dictionary, dmg: float, from := {}) -> void:
	x.sore = tick
	if dmg < INF:
		if x.has("armor"):
			dmg = maxf(1.0, dmg - x.armor)
		elif x.get("firm", 0.0) > 0.0:
			dmg *= 1.0 - Works.gift(self, "entrench", "cut")
		else:
			dmg *= 1.0 - Knacks.cut(self, x)
	super(x, dmg, from)


func _add_unit(kind: String, at: Vector2, rank := 1, room := -2) -> Dictionary:
	var u := super(kind, at, rank, 0 if room == -2 else room)
	Works.bless(self, u)
	return u


func _reap() -> void:
	for b: Dictionary in bugs:
		if b.hp <= 0.0 and who.has("souls"):
			Powers.soul(self, b)
	var fell := false
	for t: Dictionary in turrets:
		if t.hp <= 0.0 and t.has("cells"):
			_claim(t.cells, false)
			Works._teach(self, t, -1)
			fell = true
	var down := units.filter(func(u: Dictionary) -> bool: return u.hp <= 0.0)
	super()
	for u: Dictionary in down:
		if u.hp <= 0.0: # nobody got it back on its feet
			Knacks.fell(self, u)
	if fell:
		Works.relift(self)
	Works.count_losses(self)
	if core.hp <= 0.0 or lantern.hp <= 0.0:
		state = "lost"
		events.append({"type": "over", "won": false, "pos": core.pos if core.hp <= 0.0 else lantern.pos, "why": "core" if core.hp <= 0.0 else "lantern"})


func reach(u: Dictionary, s: Dictionary) -> float:
	return super(u, s) + Knacks.reach(self, u, s)


func fed(u: Dictionary) -> float:
	return super(u) if Knacks.fed(self, u) else 0.0


## How hard a gun of ours hits.
func turret_power(t: Dictionary) -> float:
	return super(t) * (1.0 + (t.lift.more if t.has("lift") else 0.0) + Knacks.lit(self, t))


# --- commands ---

func order(ids: Array, type: String, at := Vector2.ZERO, target := -1, queue := false) -> void:
	for id: int in ids:
		var u := _unit(id)
		u.erase("bound")
		u.erase("trail")
	super(ids, type, at, target, queue)


## Rolls for troops in the base.
func roll_for(id: String) -> bool:
	return Rolls.roll(self, id)


func cancel(i: int) -> bool:
	return Rolls.cancel(self, i)


## Sets up a building at `at`, or close by when that spot is taken; with `exact` there or nowhere.
func place(kind: String, at: Vector2, exact := false) -> bool:
	return Works.place(self, kind, at, exact)


func scrap(body: int) -> bool:
	return Works.scrap(self, body)


func power(i: int, at := Vector2.ZERO) -> bool:
	return Powers.use(self, i, at)


## Where troops go: a point, or the Lantern when `at` is INF.
func set_rally(at := Vector2.INF) -> void:
	Works.set_rally(self, at)


## The Lantern waits where it is until told to go on. At a beacon it cannot be sent before the next morning.
func hold_lantern(yes: bool) -> void:
	lantern.held = yes or lantern.rests


# --- the tick ---

func step() -> void:
	if over():
		return
	tick += 1
	clock += DT
	if events.size() > 4000:
		events.clear()
	Plot.tick(self)
	Powers.tick(self)
	_fill_buckets()
	for list: Array in [units, bugs]:
		for x: Dictionary in list:
			x.was = x.pos
	_move_bugs()
	_passives()
	Knacks.tick(self)
	_move_units()
	Works.tick(self)
	Rolls.tick(self)
	# Sleepers wake before anybody can touch them, so the pushing leaves them out.
	var all := bugs
	bugs = all.filter(func(b: Dictionary) -> bool: return not b.has("asleep"))
	_collide()
	_keep_in_rooms()
	_solid()
	bugs = all
	Works.shoot(self)
	_update_turrets()
	_update_shots()
	_update_zones()
	_reap()


# --- keeping a mission for later ---

const LOOSE := ["_maze", "rng", "core", "lantern", "_ids", "heights", "ground", "region", "copper"] # worked out again, or kept in their own way


## The whole mission as bytes, to go on from with `thaw`.
func freeze() -> PackedByteArray:
	var kept := {}
	for p: Dictionary in get_property_list():
		if p.usage & PROPERTY_USAGE_SCRIPT_VARIABLE and not p.name in LOOSE:
			kept[p.name] = get(p.name)
	return var_to_bytes({"state": kept, "seed": rng.seed, "dice": rng.state}).compress(FileAccess.COMPRESSION_GZIP)


func thaw(bytes: PackedByteArray) -> void:
	var all: Dictionary = bytes_to_var(bytes.decompress_dynamic(-1, FileAccess.COMPRESSION_GZIP))
	plan = all.state.plan
	who = all.state.who
	_lay()
	for k: String in all.state:
		set(k, all.state[k])
	rng.seed = all.seed
	rng.state = all.dice
	for t: Dictionary in turrets:
		if t.get("of", "") == "core":
			core = t
		elif t.get("of", "") == "lantern":
			lantern = t
		if t.has("cells"):
			_claim(t.cells, true)
	_index()


## Seconds a mission has taken, as minutes and seconds.
static func time_text(t: float) -> String:
	return "%d:%02d" % [int(t) / 60, int(t) % 60]
