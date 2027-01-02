extends "res://sim/zombies.gd"
## An experiment (docs/banners.md): the zombie run without a grid and without merging. What one buys is a group with a banner that stands
## wherever on our side it is put, and the fight starts from there. `houses` has the groups by a number each keeps, GROUPS at most; a group
## has `at`, its middle in tiles as the left side has it. Groups push each other apart softly: `settle_at` finds the nearest spot.
## With `swells` buying a kind one has can make that group larger, up to MOST times as many.

const GROUPS := 9
const PARTS := 2 # times as many units in a group as a house of the grid sends: nothing merges, and groups are to be groups
const MOST := 3 # times one can buy a kind for one group that `swells`
const FIELD := Rect2(4.5, 4.5, 14.5, 18.0) # where groups may stand: short of the middle, which is at 21
const SOFT := [[1.0, 0.0], [0.7, 2.0], [0.45, 5.0], [0.2, 9.0]] # how much of a group nobody else may stand on, and how many tiles of way are worth it to keep to the one before
const GAP := 0.3 # tiles between two groups that stand as close as they can
const CLOSE_BY := 1.5 # tiles between two groups at most that count as near each other
const IN_LINE := 0.8 # tiles groups may be off and still be in line, and
const LINE := 3 # how many make one
const COLUMNS := [6.5, 11.5, 16.5] # how far in front somebody is put who is not told where: guns, others, walls

static var EXTRA: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://data/rounds/banners.json")) # what heroes do here instead, and how strong the army of every round is
static var swells := false # the other way to play: for the view, tests and tools to set before a run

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
	return R.HOUSES[h.makes].units * int(h.get("parts", PARTS)) * (2 if who.has("brood") and D.stats(h.makes).weight == "light" else 1)


func _there(i: int) -> Dictionary:
	return houses.get(i, trial)


## The land a group takes up.
func box(i: int) -> Rect2:
	return box_of(_there(i))


func box_of(h: Dictionary) -> Rect2:
	var half := half_of(h.makes, crowd(h))
	return Rect2(h.at - half, half * 2.0)


## Where a group of this size that is put at `at` comes to stand, with group `but` out of the way: there if nobody is in the way, else beside them. They
## only stand partly among each other (SOFT) where that saves a longer way, or where there is no room left.
func settle_at(half: Vector2, at: Vector2, but := -1) -> Vector2:
	var least := FIELD.position + half
	var most := (FIELD.end - half).max(least)
	at = at.clamp(least, most)
	var best := at
	var cost := INF
	for soft: Array in SOFT:
		if soft[1] >= cost:
			break
		var others: Array = [] # where the middle of this one may not be
		for i: int in houses:
			if i != but:
				var b := box(i)
				var keep: Vector2 = (b.size / 2.0 + half) * soft[0] + Vector2.ONE * GAP * soft[0]
				others.append(Rect2(b.get_center() - keep, keep * 2.0).grow(-0.001))
		var xs := [at.x, least.x, most.x]
		var ys := [at.y, least.y, most.y]
		if _free(at, others):
			return at if soft[1] == 0.0 or soft[1] < cost else best
		for r: Rect2 in others:
			xs += [r.position.x - 0.001, r.end.x + 0.001]
			ys += [r.position.y - 0.001, r.end.y + 0.001]
		for x: float in xs:
			for y: float in ys:
				var p := Vector2(x, y)
				var c: float = p.distance_to(at) + soft[1]
				if c < cost and p == p.clamp(least, most) and _free(p, others):
					cost = c
					best = p
	return best


static func _free(p: Vector2, others: Array) -> bool:
	for r: Rect2 in others:
		if r.has_point(p):
			return false
	return true


## Where a kind is put when nobody says where: in front, in the middle or behind, by what it does, and as near to the middle of the land as there is room.
func suits_at(kind: String) -> Vector2:
	var half := half_of(kind, crowd({"makes": kind}))
	var want := Vector2(COLUMNS[R.column_of({}, kind)], R.MIDDLE)
	for room: float in [1.2, 0.4, 0.0]:
		for k in 15:
			var at := Vector2(want.x, want.y + ceili(k / 2.0) * (1.0 if k % 2 else -1.0))
			if settle_at(half + Vector2.ONE * room, at) == at:
				return at
	return settle_at(half, want)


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


## Whether what is in slot `i` can take the place of a group, which is sold for it.
func may_replace(i: int, plot: int) -> bool:
	return _may() and houses.has(plot) and not slot(i).is_empty() and copper + worth(plot) >= slot(i).price


## Sells a group and puts what is in slot `i` where it stood. Gives its number, -1 if that cannot be.
func replace(i: int, plot: int) -> int:
	if not may_replace(i, plot):
		return -1
	var was := box(plot)
	sell(plot)
	var new := place(i, was.get_center())
	if new >= 0 and box(new).size == box(new).size.min(was.size): # who is no bigger fits where he stood, however narrow it is there
		houses[new].at = was.get_center()
	return new


## Puts group `i` as near to `at` as it can stand.
func shift(i: int, at: Vector2) -> bool:
	if not _may() or not houses.has(i):
		return false
	var h: Dictionary = houses[i]
	h.at = settle_at(box(i).size / 2.0, at, i)
	return true


func merges(kind: String, _level: int, plot: int, from := -1) -> bool:
	return swells and plot != from and houses.has(plot) and houses[plot].kind == kind and houses[plot].parts + (houses[from].parts if houses.has(from) else PARTS) <= MOST * PARTS


## Group `from` joins group `to`, if they can: there is nothing else to do for one on top of another.
func move(from: int, to: int) -> bool:
	if not _may() or not houses.has(from) or not merges(houses[from].kind, 1, to, from):
		return false
	var h: Dictionary = houses[from]
	houses.erase(from)
	_fuse(to, h.parts, h.paid, h.grown, h.honed)
	return true


func _bought_in(h: Dictionary) -> int:
	return h.parts / PARTS


func takers(kind: String) -> Array:
	var out := houses.keys().filter(func(i: int) -> bool: return merges(kind, 1, i))
	out.sort_custom(func(a: int, b: int) -> bool: return houses[a].parts > houses[b].parts if houses[a].parts != houses[b].parts else a < b)
	return out


## A group that swells may need more room than it has: it makes way itself.
func _fuse(plot: int, parts: int, paid: int, grown := 0, honed := 0, _had := 1) -> void:
	var h: Dictionary = houses[plot]
	h.grown = maxi(grown, h.grown)
	h.honed = maxi(honed, h.honed)
	h.makes = R.makes(h.kind, h.grown)
	h.parts += parts if parts > 1 else PARTS # one from the shop is a whole group
	h.paid += paid
	h.at = settle_at(box(plot).size / 2.0, h.at, plot)
	events.append({"type": "part", "plot": plot, "level": 1, "gifts": []})


## A plant that turns into another may be bigger than it was.
func gain(plot: int, hp: int, dmg: int) -> void:
	super(plot, hp, dmg)
	houses[plot].at = settle_at(box(plot).size / 2.0, houses[plot].at, plot)


## Without levels there is no end to what a thief goes on with: it is anybody his shop could have by now, first whom he has room to add to.
func _steal() -> void:
	if not who.has("steals"):
		return
	var all := R.loot(who)
	var some := all.filter(func(k: String) -> bool: return not takers(k).is_empty())
	if some.is_empty():
		some = all.filter(func(k: String) -> bool: return R.tier_of(who, k) <= tier)
	if not some.is_empty():
		var kind: String = some[rng.randi_range(0, some.size() - 1)]
		for i in who.steals:
			gifts.append(_on_offer(kind, 0))


# --- the fight ---

func town() -> Dictionary:
	var out := super()
	for h: Dictionary in out.houses:
		var at: Vector2 = houses[h.plot].at
		h["at"] = [snappedf(at.x, 0.01), snappedf(at.y, 0.01)]
		if who.has("line"):
			h["lines"] = in_line(h.plot).filter(func(l: Array) -> bool: return not l.is_empty()).size()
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
