extends "res://sim/zombies.gd"
## An experiment (docs/banners.md): the zombie run without a grid and without merging. What one buys is a group with a banner that stands
## wherever on our side it is put, and the fight starts from there. `houses` has the groups by a number each keeps, GROUPS at most; a group
## has `at`, its middle in tiles as the left side has it, and may be put anywhere, also among others: its units are bodies (`bodies`) that push each
## other aside by weight. Where everybody comes to stand is worked out at once (`_arrange`) and is the same for the same groups; `walk` has them
## walk there, for the view. A town tells where each unit is at that moment, and there it starts the fight.
## With `swells` buying a kind one has can make that group larger, up to MOST times as many.

const GROUPS := 9
const PARTS := 2 # times as many units in a group as a house of the grid sends: nothing merges, and groups are to be groups
const MOST := 3 # times one can buy a kind for one group that `swells`
const FIELD := Rect2(4.5, 4.5, 14.5, 18.0) # where groups may stand: short of the middle, which is at 21
const GAP := 0.3 # tiles between two groups of an enemy
const CLOSE_BY := 1.5 # tiles between two groups at most that count as near each other
const IN_LINE := 0.8 # tiles groups may be off and still be in line, and
const LINE := 3 # how many make one
const COLUMNS := [6.5, 11.5, 16.5] # how far in front somebody is put who is not told where: guns, others, walls

static var EXTRA: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://data/rounds/banners.json")) # what heroes do here instead, and how strong the army of every round is
static var swells := false # the other way to play: for the view, tests and tools to set before a run

const DT := 1.0 / D.TICK_HZ
const ELBOW := 1.12 # how far apart two bodies come to stand, in the sum of their radii
const YIELD := 0.5 # share of an overlap that is undone in a tick while somebody walks through
const PATIENCE := 2.0 # seconds longer than his way takes, after which who still is on it walks through the others
const STILL := 1e4 # times as heavy is who cannot walk: nobody shoves him but another of his sort

var live := false # whether somebody watches: then they walk, else they are there at once
var bodies := {} # number of a group -> its units that one sees: {pos, spot: where he goes, r, w: his weight, air, speed: in tiles a second, as in a fight, t: seconds he may still be on the way before he walks through others, goes}
var calm := true # nobody is on his way

var trial := {} # {kind, at, parts}: a group that is not there yet, to ask what it would do there


func start(commander: String, game_seed: int, pack := "") -> void:
	super(commander, game_seed, pack)
	who = of(who)


## A hero as he is played here.
static func of(c: Dictionary) -> Dictionary:
	return c.merged(EXTRA.heroes.get(c.key, {}), true)


# --- where groups stand ---

func free_plots() -> Array:
	return range(GROUPS).filter(func(i: int) -> bool: return not houses.has(i))


## Half of what so many units of a kind take up, x towards the enemy.
static func half_of(kind: String, n: int) -> Vector2:
	var r: float = D.stats(kind).r
	var files := R.files_of(n)
	return Vector2(ceili(float(n) / files), mini(files, n)) * r * R.ABREAST / 2.0


## How many units a group has as the fight begins.
func crowd(h: Dictionary) -> int:
	return R.HOUSES[h.makes].units * int(h.get("parts", PARTS))


func _there(i: int) -> Dictionary:
	return houses.get(i, trial)


## The land a group takes up.
func box(i: int) -> Rect2:
	return box_of(_there(i))


func box_of(h: Dictionary) -> Rect2:
	var half := half_of(h.makes, crowd(h))
	return Rect2(h.at - half, half * 2.0)


## The place nearest to `at` where all of a group of this size is on our side.
static func settle_at(half: Vector2, at: Vector2) -> Vector2:
	var least := FIELD.position + half
	return at.clamp(least, (FIELD.end - half).max(least))


## Where a kind is put when nobody says where: in front, in the middle or behind, by what it does, and as near to the middle of the land as there is room.
func suits_at(kind: String) -> Vector2:
	var half := half_of(kind, crowd({"makes": kind}))
	var want: float = COLUMNS[R.column_of({}, kind)]
	for room: float in [1.0, 0.2, -0.5]:
		for x: float in [want, want - 3.0, want + 3.0]:
			for k in 15:
				var at := settle_at(half, Vector2(x, R.MIDDLE + ceili(k / 2.0) * (1.0 if k % 2 else -1.0)))
				var mine := Rect2(at - half, half * 2.0).grow(room)
				if not houses.keys().any(func(i: int) -> bool: return box(i).intersects(mine)):
					return at
	return settle_at(half, Vector2(want, R.MIDDLE))


## Tiles between two boxes.
static func between(a: Rect2, b: Rect2) -> float:
	return Vector2(maxf(0.0, maxf(a.position.x - b.end.x, b.position.x - a.end.x)), maxf(0.0, maxf(a.position.y - b.end.y, b.position.y - a.end.y))).length()


## Those near a group: what stood on the next plot in the game with a grid.
func beside(i: int) -> Array:
	if _there(i).is_empty():
		return []
	var mine := box(i)
	var out := houses.keys().filter(func(j: int) -> bool: return j != i and between(mine, box(j)) <= CLOSE_BY)
	out.sort()
	return out


## Those in line with group `i`, as [abreast, behind each other], each empty if they are too few.
func in_line(i: int) -> Array:
	var at: Vector2 = _there(i).at
	return [0, 1].map(func(axis: int) -> Array:
		var some := houses.keys().filter(func(j: int) -> bool: return j != i and absf(houses[j].at[axis] - at[axis]) <= IN_LINE)
		return some if some.size() >= LINE - 1 else [])


func twins(kind: String) -> bool:
	return who.has("twins") and houses.values().filter(func(h: Dictionary) -> bool: return h.kind == kind).size() > 1


# --- buying and moving ---

func _bought(s: Dictionary, plot: int) -> Dictionary:
	return super(s, plot).merged({"at": trial.at if trial.has("at") else suits_at(s.kind), "parts": PARTS}, true)


## Buys what is in slot `i` as a new group that stands as near to `at` as it can. -1 if it cannot, else its number.
func place(i: int, at := Vector2.INF) -> int:
	var free := free_plots()
	if free.is_empty() or bar_buy(i) != "":
		return -1
	var kind: String = slot(i).kind
	trial = {"kind": kind, "makes": kind, "at": suits_at(kind) if at == Vector2.INF else settle_at(half_of(kind, crowd({"makes": kind})), at)}
	var ok := buy(i, free[0])
	trial = {}
	return free[0] if ok else -1


func buy(i: int, plot: int) -> bool:
	var ok := super(i, plot)
	_arrange()
	return ok


## Whether what is in slot `i` can take the place of a group, which is sold for it.
func may_replace(i: int, plot: int) -> bool:
	return _may() and houses.has(plot) and not slot(i).is_empty() and copper + worth(plot) >= slot(i).price


## Sells a group and puts what is in slot `i` where it stood. Gives its number, -1 if that cannot be.
func replace(i: int, plot: int) -> int:
	if not may_replace(i, plot):
		return -1
	var at: Vector2 = houses[plot].at
	sell(plot)
	return place(i, at)


## Sends group `i` to `at`, or as near to it as is on our side.
func shift(i: int, at: Vector2) -> bool:
	if not _may() or not houses.has(i):
		return false
	var h: Dictionary = houses[i]
	h.at = settle_at(box(i).size / 2.0, at)
	_arrange()
	return true


func sell(plot: int) -> bool:
	var ok := super(plot)
	_arrange()
	return ok


func merges(kind: String, _level: int, plot: int, from := -1) -> bool:
	return swells and plot != from and houses.has(plot) and houses[plot].kind == kind and houses[plot].parts + (houses[from].parts if houses.has(from) else PARTS) <= MOST * PARTS


## Group `from` joins group `to`, if they can: there is nothing else to do for one on top of another.
func move(from: int, to: int) -> bool:
	if not _may() or not houses.has(from) or not merges(houses[from].kind, 1, to, from):
		return false
	var h: Dictionary = houses[from]
	houses.erase(from)
	bodies.get_or_add(to, []).append_array(bodies.get(from, []))
	bodies.erase(from)
	_fuse(to, h.parts, h.paid, h.grown, h.honed)
	return true


func _bought_in(h: Dictionary) -> int:
	return h.parts / PARTS


func takers(kind: String) -> Array:
	var out := houses.keys().filter(func(i: int) -> bool: return merges(kind, 1, i))
	out.sort_custom(func(a: int, b: int) -> bool: return houses[a].parts > houses[b].parts if houses[a].parts != houses[b].parts else a < b)
	return out


func _fuse(plot: int, parts: int, paid: int, grown := 0, honed := 0, _had := 1) -> void:
	var h: Dictionary = houses[plot]
	h.grown = maxi(grown, h.grown)
	h.honed = maxi(honed, h.honed)
	h.makes = R.makes(h.kind, h.grown)
	h.parts += parts if parts > 1 else PARTS # one from the shop is a whole group
	h.paid += paid
	h.at = settle_at(box(plot).size / 2.0, h.at)
	_arrange()
	events.append({"type": "part", "plot": plot, "level": 1, "gifts": []})


## A plant that turns into another may be bigger than it was.
func gain(plot: int, hp: int, dmg: int) -> void:
	super(plot, hp, dmg)
	houses[plot].at = settle_at(box(plot).size / 2.0, houses[plot].at)
	_arrange()


## A thief takes a group of the strongest out of the army he has just beaten, of those he can add to where groups grow: it is as large as a bought one,
## and waits in the shop like any gift, also where nine stand already.
func _steal() -> void:
	if not who.has("steals"):
		return
	var some := R.spoils(beaten)
	if some.any(func(k: String) -> bool: return not takers(k).is_empty()):
		some = some.filter(func(k: String) -> bool: return not takers(k).is_empty())
	if some.is_empty():
		return
	var best: int = some.map(func(k: String) -> int: return R.tier_of(who, k)).max()
	some = some.filter(func(k: String) -> bool: return R.tier_of(who, k) == best)
	gifts.append(_on_offer(some[rng.randi_range(0, some.size() - 1)], 0))


# --- bodies ---

## How many units of every group are there to be seen, in an army that may send no more than R.LIMIT: a second wave is not.
func _heads() -> Dictionary:
	var plots := houses.keys()
	plots.sort()
	var twice := plots.map(func(i: int) -> bool: return who.has("brood") and D.stats(houses[i].makes).weight == "light")
	var many := R.muster(range(plots.size()).map(func(k: int) -> int: return crowd(houses[plots[k]]) * (2 if twice[k] else 1)))
	var out := {}
	for k in plots.size():
		out[plots[k]] = (many[k] + 1) / 2 if twice[k] else many[k]
	return out


## Works out where everybody comes to stand: each in the ranks of his group, and from there pushed aside by whoever is in the same place, the heavier
## one less. It starts anew from the ranks each time, so the same groups always stand alike and nobody drifts.
func _arrange() -> void:
	var heads := _heads()
	for i: int in bodies.keys():
		if not heads.has(i):
			bodies.erase(i)
	var all: Array = []
	var pos := PackedVector2Array()
	for i: int in heads:
		var h: Dictionary = houses[i]
		var s := D.stats(h.makes)
		var mine: Array = bodies.get_or_add(i, [])
		mine.resize(mini(mine.size(), heads[i]))
		for k: int in heads[i]:
			var to: Vector2 = h.at + R.in_rank(k, heads[i], s.r)
			if k >= mine.size():
				mine.append({"pos": Vector2.INF, "spot": Vector2.INF, "t": 0.0, "goes": false}) # he comes down where he was dropped
			mine[k].merge({"r": float(s.r), "w": float(s.r) * float(s.r) * (1.0 if s.speed > 0.0 else STILL), "air": bool(s.get("air", false)), "speed": float(s.speed)}, true)
			all.append(mine[k])
			pos.append(to)
	_part(all, pos)
	for k in all.size():
		var b: Dictionary = all[k]
		var to := Vector2(snappedf(pos[k].x, 0.01), snappedf(pos[k].y, 0.01))
		if not live or b.pos == Vector2.INF or b.speed <= 0.0:
			b.pos = to
		elif to != b.spot:
			b.t = b.pos.distance_to(to) / b.speed + PATIENCE
		b.spot = to
		b.goes = b.pos != to
	calm = all.all(func(b: Dictionary) -> bool: return not b.goes)


## Pushes bodies at `pos` apart until nobody stands in anybody.
static func _part(all: Array, pos: PackedVector2Array) -> void:
	var pairs := PackedInt32Array()
	for turn in 90:
		if turn % 10 == 0:
			pairs = _near(all, pos, 0.4)
		var most := 0.0
		for p in range(0, pairs.size(), 2):
			var i := pairs[p]
			var j := pairs[p + 1]
			var a: Dictionary = all[i]
			var b: Dictionary = all[j]
			var want: float = (a.r + b.r) * ELBOW
			var off := pos[j] - pos[i]
			var far := off.length()
			if far >= want:
				continue
			var way := off / far if far > 0.001 else Vector2.from_angle(i * 2.4 + j)
			var by := want - far
			most = maxf(most, by)
			pos[i] -= way * by * b.w / (a.w + b.w)
			pos[j] += way * by * a.w / (a.w + b.w)
		for k in all.size():
			pos[k] = settle_at(Vector2.ONE * all[k].r, pos[k])
		if most < 0.01:
			return


## Pairs of bodies, both in the air or both on the ground, that are no more than `more` tiles from standing in each other: i, j, i, j, ...
static func _near(all: Array, pos: PackedVector2Array, more: float) -> PackedInt32Array:
	var out := PackedInt32Array()
	var order := range(all.size())
	order.sort_custom(func(i: int, j: int) -> bool: return pos[i].y < pos[j].y if pos[i].y != pos[j].y else i < j)
	var big: float = all.reduce(func(most: float, b: Dictionary) -> float: return maxf(most, b.r), 0.0)
	for n in order.size():
		var i: int = order[n]
		var a: Dictionary = all[i]
		var y: float = pos[i].y + (a.r + big) * ELBOW + more
		for k in range(n + 1, order.size()):
			var j: int = order[k]
			if pos[j].y > y:
				break
			var b: Dictionary = all[j]
			if a.air == b.air and pos[i].distance_to(pos[j]) < (a.r + b.r) * ELBOW + more:
				out.append_array([i, j])
	return out


## A tick of those who walk to where they will stand. They shove who is in the way, and who was shoved goes back to his place.
func walk() -> void:
	if calm:
		return
	var all: Array = []
	var pos := PackedVector2Array()
	for i: int in houses:
		all.append_array(bodies.get(i, []))
	for b: Dictionary in all:
		if b.goes:
			b.t -= DT
			pos.append(b.pos.move_toward(b.spot, b.speed * DT))
		else:
			pos.append(b.pos)
	var pairs := _near(all, pos, 0.0)
	for p in range(0, pairs.size(), 2):
		var a: Dictionary = all[pairs[p]]
		var b: Dictionary = all[pairs[p + 1]]
		if not a.goes and not b.goes or a.goes and a.t < 0.0 or b.goes and b.t < 0.0:
			continue
		var off := pos[pairs[p + 1]] - pos[pairs[p]]
		var far := off.length()
		var by: float = ((a.r + b.r) * ELBOW - 0.02 - far) * YIELD
		if by <= 0.0:
			continue
		# A little to the side, or two who meet head on would stand there.
		var way := (off / far).rotated(0.35) if far > 0.001 else Vector2.from_angle(pairs[p] * 2.4)
		pos[pairs[p]] -= way * by * b.w / (a.w + b.w)
		pos[pairs[p + 1]] += way * by * a.w / (a.w + b.w)
	calm = true
	for k in all.size():
		var b: Dictionary = all[k]
		b.pos += (pos[k] - b.pos).limit_length(b.speed * DT) # nobody is faster than he walks, shoved or not
		var was: bool = b.goes
		b.goes = b.pos.distance_squared_to(b.spot) > 1e-8
		if b.goes:
			calm = false
			if not was:
				b.t = PATIENCE
		else:
			b.pos = b.spot


## Everybody is where he was going.
func rest() -> void:
	for list: Array in bodies.values():
		for b: Dictionary in list:
			b.pos = b.spot
			b.goes = false
	calm = true


# --- the fight ---

func town() -> Dictionary:
	var out := super()
	for h: Dictionary in out.houses:
		h["spots"] = bodies.get(h.plot, []).map(func(b: Dictionary) -> Array: return [snappedf(b.pos.x, 0.01), snappedf(b.pos.y, 0.01)])
		if h.spots.is_empty(): # set down by hand, by a tool
			h.erase("spots")
		var at: Vector2 = houses[h.plot].at
		h["at"] = [snappedf(at.x, 0.01), snappedf(at.y, 0.01)]
		if who.has("line"):
			h["lines"] = _lines_of(h.plot)
		if twins(h.kind):
			h["bulk"] = 1.0 + who.twins
	return out


## How strong the army of a round is next to that of the run with a grid, where merging makes one stronger.
static func strength_of(n: int) -> float:
	return EXTRA["strength_swells" if swells else "strength"][n - 1]


func ahead() -> Dictionary:
	return spread(super(), strength_of(stage()))


## An army of the grid in groups with banners: every column of it is one in line, each group as far from the next as they are large, and where a
## column is longer than the field two of a kind in it are one. `strength` is
## how many more of them come, and where they cannot be parted, how much stronger they are.
static func spread(town: Dictionary, strength := 1.0) -> Dictionary:
	var out := town.duplicate(true)
	for h: Dictionary in out.houses:
		var n: int = maxi(1, roundi(h.n * strength)) if h.n > 2 else h.n
		if h.n * strength != n:
			h["bulk"] = h.n * strength / n
		h.n = n
	var rear := INF # of the column before
	for c in range(R.COLS - 1, -1, -1):
		var col: Array = out.houses.filter(func(h: Dictionary) -> bool: return int(h.plot) / R.ROWS == c)
		while _long(col) > FIELD.size.y and _join(col):
			pass
		var ys: Array = []
		for k in col.size():
			var y: float = R.plot_at(col[k].plot)[1]
			if k > 0:
				y = maxf(y, ys[k - 1] + half_of(col[k - 1].makes, col[k - 1].n).y + half_of(col[k].makes, col[k].n).y + 2.0 * GAP)
			ys.append(y)
		if ys.is_empty():
			continue
		var off := 0.0 # back to where the middle of them was
		for k in col.size():
			off += (R.plot_at(col[k].plot)[1] - ys[k]) / col.size()
		off = clampf(off, FIELD.position.y + half_of(col[0].makes, col[0].n).y - ys[0], maxf(FIELD.position.y + half_of(col[0].makes, col[0].n).y - ys[0], FIELD.end.y - half_of(col[-1].makes, col[-1].n).y - ys[-1]))
		var deep: float = col.map(func(h: Dictionary) -> float: return half_of(h.makes, h.n).x).max()
		var x: float = minf(R.plot_at(col[0].plot)[0], rear - GAP - deep)
		rear = x - deep
		for k in col.size():
			col[k]["at"] = [snappedf(x, 0.01), snappedf(ys[k] + off, 0.01)]
	out.houses = out.houses.filter(func(h: Dictionary) -> bool: return h.n > 0)
	return out


static func _long(col: Array) -> float:
	return col.reduce(func(sum: float, h: Dictionary) -> float: return sum + half_of(h.makes, h.n).y * 2.0 + 2.0 * GAP, -2.0 * GAP)


## Two neighbours of a kind in a column become one group, the two smallest. False if no two are alike. The one that is gone has nobody left.
static func _join(col: Array) -> bool:
	var at := -1
	for k in col.size() - 1:
		if col[k].makes == col[k + 1].makes and col[k].level == col[k + 1].level and (at < 0 or col[k].n + col[k + 1].n < col[at].n + col[at + 1].n):
			at = k
	if at < 0:
		return false
	col[at].n += col[at + 1].n
	col[at + 1].n = 0
	col.remove_at(at + 1)
	return true


# --- what a place would do ---

## What changes if group `h` stands at `at`: number `i` if it is one of ours, -1 if it comes from the shop. Each is {from, to: numbers, -1 for the group
## itself, sort: "rank" or "line", by: percent}: who gains, and by whom. Nothing is changed by asking.
func effects(h: Dictionary, at: Vector2, i := -1) -> Array:
	var keep := houses
	var me := i if i >= 0 else GROUPS
	houses = houses.duplicate()
	houses[me] = {"level": 1, "parts": PARTS, "grown": 0, "honed": 0}.merged(h, true).merged({"at": at}, true)
	var out: Array = []
	var add := func(from: int, to: int, sort: String, by: int) -> void:
		if not out.any(func(e: Dictionary) -> bool: return e.to == to and e.sort == sort):
			out.append({"from": from, "to": to, "sort": sort, "by": by})
	if i < 0:
		for j: int in trained(h.kind, me):
			if j != me:
				add.call(me, j, "rank", rises(j))
			else: # he joins one who has a rank
				var some := beside(me).filter(func(k: int) -> bool: return R.ranks(who, houses[k].get("grown", 0)) > 0)
				add.call(some[0], me, "rank", rises(me))
	for s: int in houses:
		for j: int in drilled(s):
			if s == me or j == me:
				add.call(s, j, "rank", rises(j))
	if who.has("line"):
		for l: Array in in_line(me):
			for j: int in l:
				add.call(me, j, "line", roundi(100.0 * who.line * _lines_of(j)))
			if not l.is_empty():
				add.call(l[0], me, "line", roundi(100.0 * who.line * _lines_of(me)))
	houses = keep
	for e: Dictionary in out:
		if i < 0:
			e.from = -1 if e.from == me else e.from
			e.to = -1 if e.to == me else e.to
	return out


func _lines_of(i: int) -> int:
	return in_line(i).filter(func(l: Array) -> bool: return not l.is_empty()).size()
