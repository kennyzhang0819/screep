extends "res://sim/squad.gd"
## One side of a match: a commander, his town and his troops, on the squad's own rules for bodies, abilities and shots. The
## match (duel.gd) holds two of them on the same land and steps both. Each has the other's bodies as its `bugs`: stand-ins
## with the other's ids, that follow the real ones (`body`) and carry what this side has done to them (stuns, slows, marks).
## So every rule and every kit that fights zombies fights a commander.
## Commands on top of the squad's: place, scrap, set_makes, advance. The town is in mission_works.gd, what troops do by themselves in
## mission_auto.gd, and what only one commander does in mission_knacks.gd.

const M := preload("res://sim/mission_defs.gd")
const Works := preload("res://sim/mission_works.gd")
const Knacks := preload("res://sim/mission_knacks.gd")
const Auto := preload("res://sim/mission_auto.gd")

const LOOKS := 8 # ticks between two looks at whether a body can cut a corner
const NEAR_ENOUGH := 0.36 # square of how close to a corner a body turns to the next one
const STRETCH := 16 # steps of a line that are looked at together
const NOBODY := {}
const FADES := ["expose_t", "pin", "stasis", "lift", "jam", "blind", "rend_t", "spotted", "fetched", "doze"] # seconds a stand-in may carry, that run out
const IDS := 1000000 # ids of one side, so that no two bodies of a match share one
const FIXED := ["lift", "abduct", "dominate", "devour", "leash", "deadeye", "backfire", "cling", "jam"] # abilities that take one body and cannot take a building

var who := {} # the commander
var plan := {} # the land
var seat := 0 # 0 builds on the left, 1 on the right
var ahead := Vector2.RIGHT # the way to the other side
var copper: int: # a match's word for the money of a run
	get: return chips
	set(n): chips = n
var earned := 0 # in the whole match
var payday := M.PAYDAY # seconds until the next one
var paydays := 0 # that there have been
var tier := 1 # whom the houses may send
var holds := false # the middle of the land (duel.gd)
var sent := 0 # troops that came out of houses

var core := {} # the base's own building, one of `turrets`
var gang: Array = [] # heroes that come back, {kind, id, rank, back}
var gathered := 0 # enemies that fell, for a hero who grows by it
var wants := {} # house kind -> what the last one of it was told to make
var knack := {} # what this commander alone does (mission_knacks.gd)
var husks: Array = [] # shells of fallen machines, {kind, pos, face, rank, t, time}, and in rounds who comes in a second wave (`wave`)
var threads: Array = [] # lines that hold a web together, [id, id]
var feeders := PackedVector2Array() # where Heartwoods stand
var taken: Array = [] # units of ours that fight for the other side for now (sim/kit_casters.gd)
var alone := false # whether a hero with nobody left before him goes on by himself
var clock := 0.0 # seconds since the match began

var _hiding: Array = [] # stand-ins for those whom this side does not see, who are not among its `bugs`
var shades := {} # id -> the stand-in for that body of the other side, hidden ones too
var _grips := {} # the other side's `shades`: ours, as it has them
var _rival: WeakRef
var rival: RefCounted: # the other side
	get: return _rival.get_ref() if _rival != null else null
var _striker := -1 # whose blade is falling
var _maze := AStarGrid2D.new()
var _built := PackedByteArray() # 1 where a building stands
var _beside := PackedByteArray() # 1 there and next to it
var claims := 0 # goes up whenever something takes ground or gives it back


## Sits a commander down on one side of a land: his base, his first miners and troops.
func begin(commander: String, at := 0, mission := M.FIRST_MISSION, game_seed := 1) -> void:
	M.enlist()
	who = _who(commander)
	plan = M.MISSIONS[mission]
	seat = at
	ahead = Vector2.RIGHT if seat == 0 else Vector2.LEFT
	_next_id = 1 + seat * IDS
	bugs_walk = false
	rng.seed = game_seed * 2 + seat
	kills = 0
	copper = who.start.copper
	unlocked = D.base_kinds()
	_lay()
	state = "wave" # the squad's rules for battle hold from start to end
	Knacks.open(self)


## The data of a commander by his id.
func _who(commander: String) -> Dictionary:
	return M.COMMANDERS[commander]


## Somebody has just come out of house `t`.
func sent_out(_t: Dictionary, _u: Dictionary) -> void:
	pass


## Once both sides are there.
func meet(other: RefCounted) -> void:
	_rival = weakref(other)
	_grips = other.shades


# --- the ground ---

func _lay() -> void:
	size = Vector2i(plan.size[0], plan.size[1])
	var n := size.x * size.y
	ground.resize(n)
	feature.resize(n)
	feature.fill(0)
	region.resize(n)
	_built.resize(n)
	_built.fill(0)
	_beside.resize(n)
	_beside.fill(0)
	# A row of the map has a character for every cell: # for what nobody can walk on.
	for y in size.y:
		var row: String = plan.ground[y]
		for x in size.x:
			ground[x + y * size.x] = int(row[x] != "#")
			region[x + y * size.x] = 0 if row[x] != "#" else -1
	hive = Vector2(-999, -999) # nobody's: a base is a building here
	nest = hive
	crystal = Rect2i()
	vault = Rect2i()
	castle = Rect2i()
	nest_yard = Rect2i()
	halls = []
	rooms = [{"id": "field", "name": plan.name, "cells": [], "lo": Vector2.ZERO, "hi": Vector2(size), "shrines": [], "solid": true, "home": true, "centre": Vector2(size) / 2.0, "mouth": theirs(), "into": -ahead}]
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


## A place of the land's plan, which is written for the left side, as this side has it.
func spot(a: Array) -> Vector2:
	return Vector2(a[0] if seat == 0 else size.x - a[0], a[1])


## Where the other side's base stands.
func theirs() -> Vector2:
	return Vector2(size.x - plan.home.core[0] if seat == 0 else plan.home.core[0], plan.home.core[1])


## Where `u` marches to.
func goal(_u: Dictionary) -> Vector2:
	return theirs()


## Whether a cell lies behind this side's line.
func own_ground(c: Vector2i) -> bool:
	return (c.x if seat == 0 else size.x - 1 - c.x) < plan.line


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


## A building goes up (or comes down): walkers of both sides plan their way round it.
func _claim(cells: Rect2i, yes: bool) -> void:
	_block(cells, yes)
	if rival != null:
		rival._block(cells, yes)


func _block(cells: Rect2i, yes: bool) -> void:
	claims += 1
	for y in range(cells.position.y, cells.end.y):
		for x in range(cells.position.x, cells.end.x):
			_built[x + y * size.x] = 1 if yes else 0
			_maze.set_point_solid(Vector2i(x, y), yes)
	_shade()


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
	var wide := size.x
	var i := 0
	while i <= n:
		# Nothing can be in the way where no cell of the next stretch is tight.
		var end := mini(i + STRETCH, n)
		if i < end and _no_rock(a.lerp(b, float(i) / n), a.lerp(b, float(end) / n)):
			i = end + 1
			continue
		for j in range(i, end + 1):
			var p := a.lerp(b, float(j) / n)
			var x := floori(p.x)
			var y := floori(p.y)
			var k := x + y * wide
			if x < 0 or y < 0 or x >= wide or y >= size.y or ground[k] == 0 or _built[k] != 0:
				return false
			if r > 0.0 and (_tight[k] == 1 or _beside[k] == 1) and not (_open_cell(Vector2i((p + side).floor())) and _open_cell(Vector2i((p - side).floor()))):
				return false
		i = end + 1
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


## Whether somebody on this open cell could walk out to the middle of the land: a town may shut a corner in.
func leads_out(c: Vector2i) -> bool:
	return not _maze.get_id_path(c, size / 2).is_empty()


## The middle of the open cell nearest to `p` that leads out: over the houses, when a town has shut itself in.
func way_out(p: Vector2) -> Vector2:
	for d: Vector2 in Works.around(32.0):
		var c := Vector2i((p + d).floor())
		if inside(c) and _open_cell(c) and leads_out(c):
			return Vector2(c) + Vector2(0.5, 0.5)
	return room_point(0, p)


func room_point(_r: int, p: Vector2) -> Vector2:
	return p if walkable(Vector2i(p.floor())) else Vector2(_free_cell(p)) + Vector2(0.5, 0.5)


func nearest_room(_p: Vector2) -> int:
	return 0


func flow_at(p: Vector2) -> float:
	return p.distance_to(core.pos) if not core.is_empty() else 0.0


## Which way enemies are coming at `p` (a wall is raised across it).
func _flow_dir(p: Vector2, _near := false) -> Vector2:
	var sum := Vector2.ZERO
	for b: Dictionary in near(p, 6.0):
		sum += p - b.pos
	return sum.normalized() if sum.length() > 0.5 else -ahead


## What was called up fights whoever is near, else it goes where all go.
func _send_out(y: Dictionary) -> void:
	y.order = {"type": "attack_move", "at": theirs(), "target": -1}


# --- the other side, as this one has it ---

## Brings every stand-in to where its body is now.
func watch() -> void:
	bugs = []
	_hiding = []
	_looked = false
	var other := rival
	for list: Array in [other.units, other.turrets]:
		for x: Dictionary in list:
			var id: int = x.id
			var b: Dictionary = shades.get(id, NOBODY)
			if b.is_empty():
				b = {"id": id, "kind": x.kind, "pos": x.pos, "was": x.pos, "seen_at": x.pos, "hp": x.hp, "max_hp": x.max_hp, "cd": 0.0, "stun": 0.0, "slow": 0.0, "slow_t": 0.0, "target": -1,
					"taunt": -1, "taunt_t": 0.0, "passed": 0, "aim": 0.0, "look": 0, "biting": true, "body": x}
				shades[id] = b
			var at: Vector2 = x.pos
			b.pos = at
			b.seen_at = at
			b.hp = x.hp
			b.max_hp = x.max_hp
			b.aim = x.aim
			if x.has("rank"):
				b.was = x.was
				b.target = x.target
				b.biting = not x.walking # one that stands is a wall, one that walks gives way
				if (x.veil > 0.0 or x.moded or x.has("form") or _born(x.kind)[3]) and other.hidden(x) and not _spots(x):
					_ids.erase(id)
					_hiding.append(b)
					continue
			bugs.append(b)
			_ids[id] = b


func struck(at: Vector2, r: float) -> Array:
	var out := near(at, r)
	for b: Dictionary in _hiding:
		if b.hp > 0.0 and b.pos.distance_to(at) <= r + D.BUGS[b.kind].r:
			out.append(b)
	return out


var _looked := false # whether the two below are of this watch(), during which nobody moves
var _eyes := PackedVector2Array() # where everybody of ours stands, from left to right
var _scouts: Array = [] # [place, how far it sees those who hide]


func _look_about() -> void:
	_looked = true
	_eyes.clear()
	_scouts.clear()
	for list: Array in [units, turrets]:
		for u: Dictionary in list:
			_eyes.append(u.pos)
			var eye: Dictionary = D.stats(u.kind).get("passive", {}).get("sight", {}) if u.has("rank") else {}
			if not eye.is_empty():
				_scouts.append([u.pos, eye.radius])
	_eyes.sort()


## Whether somebody of ours stands so near one that hides that it is seen, or one with an eye for them has it in sight.
func _spots(x: Dictionary) -> bool:
	if not _looked:
		_look_about()
	var at: Vector2 = x.pos
	for i in range(_eyes.bsearch(Vector2(at.x - M.SPOTTED - 0.1, 0.0)), _eyes.size()):
		var eye := _eyes[i]
		if eye.x > at.x + M.SPOTTED + 0.1:
			break
		if at.distance_squared_to(eye) < M.SPOTTED * M.SPOTTED:
			return true
	for s: Array in _scouts:
		if at.distance_to(s[0]) < s[1]:
			return true
	return false


## What this side's kits have done to a stand-in's place or health directly goes on to its body.
func pass_on() -> void:
	for b: Dictionary in bugs + _hiding:
		var x: Dictionary = b.body
		if b.pos != b.seen_at and x.has("rank"):
			x.pos = b.pos
			x.last = b.pos
			x.erase("trail")
			b.seen_at = b.pos
		if b.hp <= 0.0 and x.hp > 0.0:
			rival._hurt_squad(x, INF)
			b.hp = x.hp


## What this side has laid on the other's bodies runs out.
func _wear_off() -> void:
	for id: int in shades:
		var b: Dictionary = shades[id]
		b.slow_t -= DT
		b.taunt_t -= DT
		b.bound = false
		for k: String in FADES:
			if b.has(k):
				b[k] -= DT
		if b.stun > 0.0:
			b.stun -= DT
		elif b.has("spell"):
			b.bound = MORE.any(func(kit: GDScript) -> bool: return kit.spelled(self, b, D.BUGS[b.kind]))
		if b.get("fear", 0.0) > 0.0:
			b.fear -= DT


## The other side's hold on a body of ours.
func _grip(id: int) -> Dictionary:
	return _grips.get(id, NOBODY)


func _held(u: Dictionary) -> bool:
	var b := _grip(u.id)
	if b.is_empty():
		return false
	if b.stun > 0.0 or b.get("lift", 0.0) > 0.0 or b.get("jam", 0.0) > 0.0 or b.get("doze", 0.0) > 0.0 or b.get("bound", false):
		return true
	if b.get("fear", 0.0) > 0.0 and not rooted_by_mode(u) and u.shift <= 0.0:
		u.walking = true
		_walk(u, core.pos, ustats(u).speed, false)
		return true
	return false


func silenced(u: Dictionary) -> bool:
	var b := _grip(u.id)
	return not b.is_empty() and (b.stun > 0.0 or b.get("lift", 0.0) > 0.0 or b.get("jam", 0.0) > 0.0 or b.get("doze", 0.0) > 0.0)


func shut_off(u: Dictionary) -> bool:
	return _grip(u.id).get("jam", 0.0) > 0.0


func frail(x: Dictionary) -> float:
	var b := _grip(x.id)
	return b.rend if b.get("rend_t", 0.0) > 0.0 else 0.0


## What a unit is at stake for, by what it cost: whom an ability is worth spending on (sim/kit_casters.gd).
func stake(x: Dictionary) -> float:
	return D.UNITS[x.kind].get("shop", 100) / 100.0 * (0.5 if x.has("expires") and not x.has("sham") else 1.0)


## One of ours that fell while it fought for the other side.
func mourn(x: Dictionary) -> void:
	Knacks.fell(self, x)


## Where one who does not fight goes when there is nobody to follow.
func left_alone(_u: Dictionary) -> Vector2:
	return spot(plan.home.gather) - ahead * Auto.BEHIND


## Where one who does not fight goes, behind the first of the army.
func follow_at(u: Dictionary, lead: Dictionary) -> Vector2:
	return lead.pos - ahead * behind(u)


## How far behind the first of the army one who does not fight stays.
func behind(_u: Dictionary) -> float:
	return Auto.BEHIND


func haste(u: Dictionary) -> float:
	var b := _grip(u.id)
	if b.is_empty():
		return super(u)
	return 0.0 if b.get("pin", 0.0) > 0.0 else super(u) * (1.0 - b.slow if b.slow_t > 0.0 else 1.0)


func _unit_target(u: Dictionary, s: Dictionary, o: Dictionary) -> Dictionary:
	var t := _puller(u, s)
	if t.is_empty():
		return super(u, s, o)
	u.target = t.id
	return t


## Who taunts a unit of ours, if it can hit him.
func _puller(u: Dictionary, s: Dictionary) -> Dictionary:
	var b := _grip(u.id)
	if b.is_empty() or b.taunt_t <= 0.0:
		return NOBODY
	var t := find(b.taunt)
	return t if t.has("slow") and t.hp > 0.0 and D.can_hit(s, D.BUGS[t.kind].get("air", false)) else NOBODY


func _attack(u: Dictionary, s: Dictionary, foe: Dictionary) -> void:
	if _grip(u.rides if u.get("rides", -1) != -1 else u.id).get("hush", -1) >= tick: # nobody attacks under a Hush Moss's web, out of a bus neither
		u.wind = 0.0
		return
	_striker = u.id if s.role == "melee" else -1
	super(u, s, foe)
	_striker = -1


## A hit goes to the body itself, whose own side knows its armor, shields and bark. A steady burn is dealt in lumps, since
## armor counts per blow, but not that of a spell.
func _hurt_bug(b: Dictionary, dmg: float, over := 1.0, spell := false) -> void:
	var x: Dictionary = b.get("body", {})
	if x.is_empty() or b.hp <= 0.0 or x.hp <= 0.0:
		return
	if b.get("expose_t", 0.0) > 0.0:
		dmg *= 1.0 + b.expose
	if over < 1.0 and not spell:
		b.sear = b.get("sear", 0.0) + dmg
		b.sear_t = b.get("sear_t", 0.0) + over
		if b.sear_t < OWN_BURN and b.sear < x.hp:
			return
		dmg = b.sear
		b.sear = 0.0
		b.sear_t = 0.0
	if b.get("doze", 0.0) > 0.0: # a hit wakes him
		b.doze = 0.0
	rival._hurt_squad(x, dmg, rival.find(_striker) if _striker != -1 else {}, spell)
	b.hp = x.hp


## Nobody is drawn off his way by a hit: troops go for whoever is near.
func _provoke(_b: Dictionary, _id: int) -> void:
	pass


func fling(b: Dictionary, to: Vector2) -> void:
	if b.body.has("rank"):
		super(b, to)


func can_take(u: Dictionary, a: Dictionary, x: Dictionary) -> bool:
	return not (a.name in FIXED and x.has("body") and not x.body.has("rank")) and super(u, a, x)


func _bug_near(at: Vector2) -> Dictionary:
	var b := super(at)
	return b if b.is_empty() or b.body.has("rank") else {}


## One of theirs changes sides, with the share of health it had left.
func _dominate(u: Dictionary, b: Dictionary, a: Dictionary) -> void:
	var x: Dictionary = b.body
	rival.units.erase(x)
	rival._ids.erase(x.id)
	bugs.erase(b)
	shades.erase(b.id)
	_ids.erase(b.id)
	var t := _add_unit(x.kind, x.pos, x.rank, 0)
	t.pos = x.pos
	t.hp = t.max_hp * x.hp / x.max_hp
	t.expires = float(a.time)
	t.by = u.id
	_send_out(t)


# Stand-ins never move by themselves, and nothing here pushes them: their own side does.
func _dozes(_b: Dictionary) -> bool:
	return true


func _way_left(b: Dictionary) -> float:
	return b.pos.distance_to(core.pos)


func _fill_buckets() -> void:
	_bucket.resize(size.x * size.y)
	_bucket.fill(null)
	for b: Dictionary in bugs:
		_file(b)


# --- bodies ---

## Notes who was hurt when; armor for buildings, and what the commander knows about standing firm.
func _hurt_squad(x: Dictionary, dmg: float, from := {}, spell := false) -> void:
	x.sore = tick
	if dmg < INF and not spell:
		dmg = maxf(1.0, dmg - x.armor) if x.has("armor") else dmg * (1.0 - Knacks.cut(self, x))
	super(x, dmg if spell or x.has("rank") else dmg * (1.0 - kept("cut")), from, spell)


func _add_unit(kind: String, at: Vector2, rank := 1, room := -2) -> Dictionary:
	var u := super(kind, at, rank, 0 if room == -2 else room)
	u.face = ahead.angle()
	u.aim = u.face
	Works.bless(self, u)
	return u


func _reap() -> void:
	bugs += _hiding.filter(func(b: Dictionary) -> bool: return b.hp <= 0.0)
	for b: Dictionary in bugs:
		if b.hp <= 0.0:
			gathered += 1
			Works.grow_hero(self)
			Works.bounty(self, b.body)
	for t: Dictionary in turrets:
		if t.hp <= 0.0 and t.has("cells"):
			_claim(t.cells, false)
	var down := units.filter(func(u: Dictionary) -> bool: return u.hp <= 0.0)
	super()
	for u: Dictionary in down:
		if u.hp <= 0.0: # nobody got it back on its feet
			Knacks.fell(self, u)
	Works.count_losses(self)


## Forgets the stand-ins of whoever is gone.
func forget() -> void:
	for id: int in shades.keys():
		if not is_same(rival._ids.get(id), shades[id].body):
			shades.erase(id)
			if _ids.get(id, {}).has("slow"):
				_ids.erase(id)


## The land of a match has no crystal and no high ground, which the squad would look for here.
func reach(u: Dictionary, s: Dictionary) -> float:
	var far: float = s.range + boon(u, "range") if u.has("boon") else s.range
	var b := _grip(u.rides if u.get("rides", -1) != -1 else u.id) # who rides sees no more than his bus does
	if not u.air and b.get("blind", 0.0) > 0.0:
		return minf(far, b.blind_to)
	return far + Knacks.reach(self, u, s) if u.has("stand") else far


func fed(u: Dictionary) -> float:
	return super(u) if Knacks.fed(self, u) else 0.0


# --- commands ---

func order(ids: Array, type: String, at := Vector2.ZERO, target := -1, queue := false) -> void:
	for id: int in ids:
		_unit(id).erase("trail")
	super(ids, type, at, target, queue)


## Sets up a building at `at`, or close by when that spot is taken; with `exact` there or nowhere.
func place(kind: String, at: Vector2, exact := false) -> bool:
	return Works.place(self, kind, at, exact)


func scrap(body: int) -> bool:
	return Works.scrap(self, body)


## Tells a house whom to send from now on.
func set_makes(body: int, kind: String) -> bool:
	return Works.set_makes(self, body, kind)


## Opens the next tier for every house.
func advance() -> bool:
	return Works.advance(self)


# --- the tick, in the parts the match runs for both sides in turn ---

func open_tick() -> void:
	tick += 1
	clock += DT
	if events.size() > 4000:
		events.clear()
	for u: Dictionary in units:
		u.was = u.pos
	Works.tick(self)


func act() -> void:
	_fill_buckets()
	_wear_off()
	Auto.act(self)
	_passives()
	Knacks.tick(self)
	_move_units()
	pass_on()


## Pushes this side's bodies apart, and off the other's.
func settle() -> void:
	_collide()
	_keep_in_rooms()
	_solid()


func shoot() -> void:
	_fill_buckets()
	Works.shoot(self)
	_update_turrets()
	_update_shots()
	_update_zones()
	pass_on()


## Seconds a match has taken, as minutes and seconds.
static func time_text(t: float) -> String:
	return "%d:%02d" % [int(t) / 60, int(t) % 60]
