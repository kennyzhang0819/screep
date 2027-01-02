extends RefCounted
## The way of whoever walks in a fight of a round, round those of his own who stand in front of him: to the nearest free place from which he can
## hit somebody, whoever that is (docs/rounds.md, "Nobody stands about"). `sim` is his side (clash_side.gd).

const D := preload("res://sim/squad_defs.gd")
const DT := D.DT
const KEEPS := 8 # ticks for which what is known of the land is good enough
const LOOKS := 12 # ticks between two looks at whether the way is free
const WAITS := 30 # ticks until somebody who found no way looks for one again
const MOST := 800 # cells looked at for one way
const WIDE := 2.0 # tiles round a body that are marked as near to it: more than the widest who walks
const TIGHT := 0.1 # tiles a way may be narrower than who takes it
const LEAN := 0.5 # tiles farther that one reaches who is held up by his own, if he shoots, and
const CRANE := 0.2 # if he does not
const PATIENCE := 2 # looks in vain before one slips through between one's own
const CRAMPED := 3 # times as long is a step between them
const DETOUR := 8.0 # tiles a way may be longer than the straight one
const SHARE := 0.2 # tiles by which the places two are on their way to may overlap
const SEES := 5.0 # tiles ahead that have to be free
const STEPS := [[1, 0, 5], [-1, 0, 5], [0, 1, 5], [0, -1, 5], [1, 1, 7], [1, -1, 7], [-1, 1, 7], [-1, -1, 7]] # and how long they are, in tenths of a tile

# What is known of the land in cells of half a tile, until it is too old.
var _made := -1000
var _wide := 0
var _high := 0
var _gaps := [PackedFloat64Array(), PackedFloat64Array(), PackedFloat64Array(), PackedFloat64Array()] # to the nearest who stands: for walkers, for who strides, for who flies, and of theirs for walkers
var _foes := [] # by class: to the nearest foe of those one can hit, -1 where nobody has looked
var _spots := [] # and where those are, and
var _sizes := [] # how wide
var _taken := [] # the places others are on their way to, for walkers, for who strides and for who flies: [whose, where, how wide]
var _seen := PackedInt64Array() # the search a cell was last reached in, and
var _cost := PackedInt32Array() # how far it was, and
var _from := PackedInt32Array() # from where
var _search := 0


static func middle(x: int, y: int) -> Vector2:
	return Vector2((x + 0.5) / 2.0, (y + 0.5) / 2.0)


func _fresh(sim: RefCounted) -> void:
	if _seen.is_empty():
		_wide = sim.size.x * 2
		_high = sim.size.y * 2
		for a: Variant in [_seen, _cost, _from]:
			a.resize(_wide * _high)
	if sim.tick - _made >= KEEPS:
		_made = sim.tick
		for i in 4:
			_gaps[i] = PackedFloat64Array()
		_foes = [null, null, null, null, null, null, null, null]
		_spots = _foes.duplicate()
		_sizes = _foes.duplicate()
		_taken = [[], [], []]
		for x: Dictionary in sim.units:
			if x.has("path") and x.path.hunts:
				_taken[_layer(sim, x)].append([x.id, x.path.pts[-1], D.UNITS[x.kind].r])


static func _layer(sim: RefCounted, u: Dictionary) -> int:
	return 2 if u.air else 1 if sim.strides(u) else 0


## Marks round everybody who stands how much room there is.
func _mark_gaps(sim: RefCounted, layer: int) -> void:
	if not _gaps[layer].is_empty():
		return
	var gaps := _empty()
	for x: Dictionary in sim.units:
		if x.push <= 0.0 and not x.walking and _layer(sim, x) == layer and not sim.untouched(x):
			_stamp(gaps, x.pos, D.UNITS[x.kind].r)
	if layer == 0:
		for t: Dictionary in sim.turrets:
			_stamp(gaps, t.pos, sim._radius(t))
		var theirs := _empty()
		for b: Dictionary in sim.bugs:
			if b.biting and not D.BUGS[b.kind].get("air", false) and b.get("lift", 0.0) <= 0.0:
				_stamp(theirs, b.pos, D.BUGS[b.kind].r)
		_gaps[3] = theirs
	_gaps[layer] = gaps


func _empty() -> PackedFloat64Array:
	var out := PackedFloat64Array()
	out.resize(_wide * _high)
	out.fill(INF)
	return out


func _stamp(gaps: PackedFloat64Array, at: Vector2, r: float) -> void:
	var far := r + WIDE
	var lo := ((at - Vector2(far, far)) * 2.0).floor()
	var hi := ((at + Vector2(far, far)) * 2.0).floor()
	for y in range(maxi(0, int(lo.y)), mini(_high - 1, int(hi.y)) + 1):
		for x in range(maxi(0, int(lo.x)), mini(_wide - 1, int(hi.x)) + 1):
			var gap: float = Vector2((x + 0.5) / 2.0, (y + 0.5) / 2.0).distance_to(at) - r
			if gap < gaps[x + y * _wide]:
				gaps[x + y * _wide] = gap


## Which foes one can hit, as a number.
static func _class(sim: RefCounted, s: Dictionary) -> int:
	return int(D.can_hit(s, false)) + 2 * int(D.can_hit(s, true) or D.armed(s) and sim.rival.routed()) + 4 * int(s.role == "melee")


## How far a cell is from where one wants to be: from the nearest foe of a class, or from `to` if that is -1.
func _left(sim: RefCounted, class_: int, to: Vector2, x: int, y: int) -> float:
	if class_ < 0:
		return middle(x, y).distance_to(to)
	if _foes[class_] == null:
		_list(sim, class_)
	var all: PackedFloat64Array = _foes[class_]
	var k := x + y * _wide
	if all[k] < 0.0:
		var at := middle(x, y)
		var least := 1e6
		var spots: PackedVector2Array = _spots[class_]
		var sizes: PackedFloat64Array = _sizes[class_]
		for i in spots.size():
			var gap: float = spots[i].distance_to(at) - sizes[i]
			if gap < least:
				least = gap
		all[k] = maxf(0.0, least)
	return all[k]


func _list(sim: RefCounted, class_: int) -> void:
	var all := PackedFloat64Array()
	all.resize(_wide * _high)
	all.fill(-1.0)
	_foes[class_] = all
	var spots := PackedVector2Array()
	var sizes := PackedFloat64Array()
	for b: Dictionary in sim.bugs:
		if class_ & (2 if D.BUGS[b.kind].get("air", false) else 1) != 0 and not (class_ >= 4 and b.get("lift", 0.0) > 0.0):
			spots.append(b.pos)
			sizes.append(D.BUGS[b.kind].r)
	_spots[class_] = spots
	_sizes[class_] = sizes


## Whether somebody stands in the next few tiles of the straight way to `to`, before one is where one wants to be.
func _shut_ahead(sim: RefCounted, u: Dictionary, to: Vector2, class_: int, goal: Vector2, near: float) -> bool:
	var layer := _layer(sim, u)
	_fresh(sim)
	_mark_gaps(sim, layer)
	var need: float = D.UNITS[u.kind].r - TIGHT
	var far := minf(u.pos.distance_to(to), SEES)
	var way: Vector2 = (to - u.pos).normalized()
	for n in range(1, int(far * 2.0) + 1):
		var p := Vector2i(((u.pos + way * (n * 0.5)) * 2.0).floor())
		if p.x < 0 or p.y < 0 or p.x >= _wide or p.y >= _high:
			return false
		var k := p.x + p.y * _wide
		if _gaps[layer][k] < need or layer == 0 and _gaps[3][k] < need:
			return _left(sim, class_, goal, p.x, p.y) > near
	return false


## The corners of the shortest way to `near` from where one wants to be, or as close as one gets, whether it goes all the way, and how long it is.
func _find(sim: RefCounted, u: Dictionary, class_: int, goal: Vector2, near: float, slips: bool) -> Array:
	var layer := _layer(sim, u)
	_fresh(sim)
	_mark_gaps(sim, layer)
	var r: float = D.UNITS[u.kind].r
	var need := r - TIGHT
	var body := minf(r, D.WALL_R) - 0.03
	var at := _cell(u.pos)
	_search += 1
	var start := at.x + at.y * _wide
	_seen[start] = _search
	_cost[start] = 0
	_from[start] = -1
	var gaps: PackedFloat64Array = _gaps[layer]
	var theirs: PackedFloat64Array = _gaps[3]
	var least := int(maxf(0.0, _left(sim, class_, goal, at.x, at.y) - near) * 9.0)
	if least > 1000:
		return [[], false, 0] # nobody is left whom it can hit
	var rows: Array = [] # cells by how long a way through them is at least
	for i in least + 1:
		rows.append([])
	rows[least].append(start)
	var best := start
	var f := 0
	var n := 0
	var looked := 0
	var found := false
	while f < rows.size():
		if n >= rows[f].size():
			f += 1
			n = 0
			continue
		var k: int = rows[f][n]
		n += 1
		var x := k % _wide
		var y := k / _wide
		var was := _cost[k]
		var free := k == start or gaps[k] >= need
		var to_go := int(maxf(0.0, _left(sim, class_, goal, x, y) - near) * 9.0)
		if not free:
			to_go = maxi(to_go, 1)
		elif to_go == 0 and class_ >= 0 and not slips:
			var here := middle(x, y)
			for t: Array in _taken[layer]:
				if t[0] != u.id and t[1].distance_to(here) < t[2] + r - SHARE:
					to_go = 1
					break
		if free:
			if was + to_go < f:
				continue # it has been reached by a shorter way since
			if to_go < least:
				least = to_go
				best = k
				if to_go == 0:
					found = true
					break
		looked += 1
		if looked > MOST:
			break
		for step: Array in STEPS:
			var nx: int = x + step[0]
			var ny: int = y + step[1]
			if nx < 0 or ny < 0 or nx >= _wide or ny >= _high:
				continue
			var j := nx + ny * _wide
			var tight := gaps[j] < need
			var cost: int = was + (step[2] * CRAMPED if tight else step[2])
			if _seen[j] == _search and _cost[j] <= cost or tight and not slips or layer == 0 and theirs[j] < need:
				continue
			if layer < 2:
				var p := Vector2((nx + 0.5) / 2.0, (ny + 0.5) / 2.0)
				if not sim._open_cell(Vector2i(p.floor())) or layer == 0 and sim._clearance(p, body, false) < body:
					continue
			_seen[j] = _search
			_cost[j] = cost
			_from[j] = k
			var all := cost + int(maxf(0.0, _left(sim, class_, goal, nx, ny) - near) * 9.0)
			while all >= rows.size():
				rows.append([])
			rows[all].append(j)
	var pts: Array = []
	var at_k := best
	var last := 0
	while at_k != start:
		var from := _from[at_k]
		if at_k - from != last:
			pts.append(middle(at_k % _wide, at_k / _wide)) # only where it bends
			last = at_k - from
		at_k = from
	pts.reverse()
	return [pts, found, _cost[best]]


func _cell(p: Vector2) -> Vector2i:
	return Vector2i((p * 2.0).floor()).clamp(Vector2i.ZERO, Vector2i(_wide - 1, _high - 1))


## Whether the way one is on is still free, and still leads to somebody.
func _still_open(sim: RefCounted, u: Dictionary, s: Dictionary) -> bool:
	var layer := _layer(sim, u)
	_fresh(sim)
	_mark_gaps(sim, layer)
	var need: float = D.UNITS[u.kind].r - TIGHT
	var slips: bool = u.get("slips", 0) > sim.tick
	var w: Dictionary = u.path
	var p := Vector2i.ZERO
	for i in range(w.i, w.pts.size()):
		p = Vector2i((w.pts[i] * 2.0).floor())
		if not slips and _gaps[layer][p.x + p.y * _wide] < need or layer == 0 and _gaps[3][p.x + p.y * _wide] < need:
			return false
	return not w.hunts or _left(sim, _class(sim, s), Vector2.ZERO, p.x, p.y) <= sim.reach(u, s) + s.r + 0.5


## Whether his own are in his way: then he takes whomever he can get at, and leans over them.
static func held_up(sim: RefCounted, u: Dictionary) -> bool:
	return u.has("path") or u.get("shut", 0) > sim.tick


## How much farther one reaches who is held up. A flamer would only burn the ground before him.
static func lean(s: Dictionary) -> float:
	return 0.0 if s.role == "cone" else CRANE if s.role == "melee" else LEAN


## Where one who walks heads: `aim`, or the next corner of the way round those who stand in front of him.
func round_them(sim: RefCounted, u: Dictionary, aim: Vector2, to: Vector2, speed: float) -> Vector2:
	var tick: int = sim.tick
	u.still = u.still + DT if u.pos.distance_to(u.trod) < speed * DT * 0.3 else 0.0
	u.trod = u.pos
	if sim._grip(u.id).get("fear", 0.0) > 0.0:
		return aim # whoever runs looks for nobody
	var s: Dictionary = sim.ustats(u)
	var hunts: bool = not sim.marching and D.armed(s) and u.order.type != "move" and not s.get("passive", {}).has("dive") and not s.has("circle") and s.role != "heal"
	if u.has("path") and (u.path.hunts != hunts or not hunts and u.path.to.distance_to(to) > 1.5):
		u.erase("path")
		u.slips = 0
	var looks: bool = (tick + u.id) % LOOKS == 0
	var again := false
	if u.has("path"):
		var w: Dictionary = u.path
		while w.i < w.pts.size() and u.pos.distance_to(w.pts[w.i]) < 0.35:
			w.i += 1
		u.best = INF
		u.since = 0.0
		if w.i < w.pts.size() and tick < w.until and u.still < 0.3:
			if not looks or _still_open(sim, u, s):
				return w.pts[w.i]
			again = true
		u.erase("path")
		if u.get("slips", 0) > tick:
			u.slips = 0
		elif u.still >= 0.3:
			u.tries = u.get("tries", 0) + 1 # it does not fit through
	if not again and (tick < u.get("shut", 0) or u.still < 0.2 and not looks):
		return aim
	var class_ := _class(sim, s) if hunts else -1
	var near: float = sim.reach(u, s) + s.r - 0.1 if hunts else 0.7
	if u.still < 0.2 and (sim.marching or not _shut_ahead(sim, u, aim, class_, to, near)):
		return aim
	var slips: bool = u.get("tries", 0) >= PATIENCE
	var got := _find(sim, u, class_, to, near, slips)
	var at := _cell(u.pos)
	var far: bool = got[2] * 0.1 > maxf(0.0, _left(sim, class_, to, at.x, at.y) - near) + DETOUR
	var found: bool = got[1] and (slips or not far)
	u.still = 0.0
	if not found:
		u.shut = tick + WAITS
		u.tries = u.get("tries", 0) + 1
	if far and not found or got[0].is_empty():
		return aim
	# Twice as long as it takes, and a second.
	var until := tick + int(got[2] * 0.1 / maxf(speed, 0.1) * 60.0) + 30
	if slips and found:
		u.slips = until
		u.tries = 0
	u.path = {"pts": got[0], "i": 0, "until": until, "to": to, "hunts": hunts}
	if hunts:
		_taken[_layer(sim, u)].append([u.id, got[0][-1], D.UNITS[u.kind].r])
	return got[0][0]
