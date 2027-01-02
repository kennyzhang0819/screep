extends "res://view/rounds_view.gd"
## A run with banners on screen (docs/banners.md): rounds without a grid. Every group has a banner over it, and while building a press on the banner
## or on anybody of the group takes all of it along, freely. What comes out of the shop stands on the land while it is still in the hand, where it will
## stand: one always sees what one gets. The arrow is only for what lies in the shop, and for selling and freezing.

const Banners := preload("res://sim/banners.gd")
const BannersHud := preload("res://view/banners_hud.gd")

const CLOTH := Vector2(28, 30) # HUD units a banner is wide and high, without its tails
const CLOTH_LOW := Vector2(26, 28)
const OVER := 5.0 # and how far it is over the heads
const PLACES := [Vector2(0, -1), Vector2(-1, -1), Vector2(1, -1), Vector2(-1, 0), Vector2(1, 0), Vector2(0, 1), Vector2(-1, 1), Vector2(1, 1)] # where a banner may hang, from the middle of its group: over it if nothing is in the way
const FURL := 0.7 # seconds banners take to go once the armies have met
const ABOUT := ["trains", "joins", "drills"] # what of an entry of a pack asks who is near

var _new := {} # a group out of the shop that is in the hand over the land: {id, kind, makes, parts, at}
var _sends := {} # the target of what was just let go
var _held_at := Vector2.INF # where whom the hand holds would stand now, in tiles, looked up once a frame
var _known := {} # what was worked out in this frame, by what it is (`_kept`), and
var _hanging := [{}, {}] # by side: group -> which of PLACES its banner has, and
var _hung_for := [[], []] # how the groups stood for that
var _known_at := -1 # which frame that is
var _met := 0.0 # seconds since the armies have met


func _init() -> void:
	super()
	hud = BannersHud.new()


func _new_run() -> Rounds:
	Texts.banners = true
	return Banners.new()


func _exit_tree() -> void:
	Texts.banners = false
	super()


func _town() -> Dictionary:
	var out := run.town()
	if not _new.is_empty():
		out.houses.append({"plot": _new.id, "kind": _new.kind, "makes": _new.makes, "level": 1, "parts": _new.parts, "at": [_new.at.x, _new.at.y]})
	return out


func rebuild(moved := {}) -> void:
	_known.clear()
	super(moved)
	_known.clear()


func restart(game_seed := 0) -> void:
	_known.clear()
	_new = {}
	_met = 0.0
	super(game_seed)


func _one(kind: String, level: int) -> Dictionary:
	return super(kind, level).merged({"parts": Banners.PARTS, "at": [10.0, R.MIDDLE]})


func best_key() -> String:
	return "banners " + Best.pair(run.who)


func _process(delta: float) -> void:
	super(delta)
	if phase == "build":
		_hold()
	elif not m.marching and opening >= OPENED and not paused:
		_met += delta


# --- where things are ---

func _group(i: int) -> Dictionary:
	return _new if _new.get("id", -1) == i else run.houses[i]


func _plot(i: int) -> Vector2:
	return px(_group(i).at) if i >= 0 and (run.houses.has(i) or _new.get("id", -1) == i) else Vector2.ZERO


## A group where it stands now, in tiles, and where it would if it were let go.
func _ground(i: int) -> Rect2:
	var r: Rect2 = run.box_of(_group(i))
	if i == _in_hand():
		r.position += _taken_to(i) / TILE
	return r


func plot_rect(i: int) -> Rect2:
	var r := _ground(i)
	return Rect2(hud_at_tile(r.position), r.size * TILE * zoom)


func _plot_box(i: int) -> Rect2:
	var r := _ground(i).grow(0.15)
	return Rect2(px(r.position), r.size * TILE)


## The group whose banner, or one of whose units, is at a point of the HUD; of several the one in front. The one in the hand never is.
func plot_under(at: Vector2) -> int:
	return _kept(["under", at, pan, zoom, _in_hand(), _hits.size()], _find_under.bind(at))


## What is asked for several times in a frame is worked out once; a rebuild forgets it.
func _kept(key: Array, work: Callable) -> Variant:
	var now := Engine.get_process_frames()
	if now != _known_at:
		_known_at = now
		_known.clear()
	if not _known.has(key):
		_known[key] = work.call()
	return _known[key]


func _find_under(at: Vector2) -> int:
	if _over_ui(at):
		return -1
	var held := _in_hand()
	var p := board_at(at)
	for g: Array in _groups(false):
		if g[0] != held and run.houses.has(g[0]) and _cloth_at(g).has_point(p * TILE):
			return g[0]
	var best := -1
	var front := -INF
	for u: Dictionary in m.units:
		var i := int(u.get("plot", -1))
		if i != held and run.houses.has(i) and u.pos.y > front:
			var half := _unit_dims(u) * 0.42 / TILE
			if Rect2(_unit_drawn(u) - half, half * 2.0).has_point(p):
				front = u.pos.y
				best = i
	if best < 0:
		for i: int in run.houses:
			if i != held and _ground(i).has_point(p):
				return i
	return best


func plot_near(at: Vector2) -> int:
	if _over_ui(at) or not Ui.whole(screen).has_point(at):
		return -1
	var h := taken()
	var i := plot_under(at)
	if h.has("plot") and not dragging():
		return i if i >= 0 and i != h.plot and _joins(h, i) else -1
	if i >= 0 or not h.has("slot"):
		return i
	return run.free_plots()[0] if _on_field(at) and not run.free_plots().is_empty() else -1


func _on_field(at: Vector2) -> bool:
	return Banners.FIELD.grow(maxf(1.0, Hand.reach() / zoom / TILE)).has_point(board_at(at))


## Our side and theirs as far as groups may stand, and no more.
func _look() -> void:
	if phase != "build":
		super()
		return
	var view := _open_view()
	var shown := Vector2(m.size.x - 2.0 * Banners.FIELD.position.x + 1.4, Banners.FIELD.size.y + (1.0 if Ui.low else 3.0))
	var aside: float = hud.pad_rect().end.x + 8.0 - view.position.x
	var fit := minf((view.size.x - aside) / (shown.x * TILE), view.size.y / (shown.y * TILE))
	zoom = fit
	for l: float in _levels:
		if l <= fit and l > fit * (0.97 if Ui.low else 0.85):
			zoom = l
	_zoom_to = zoom
	_rest = zoom
	look_at_tile(Vector2(m.size) / 2.0 - Vector2(aside / 2.0 / (TILE * zoom), 0.0))


# --- what is in the hand ---

func _in_hand() -> int:
	return _new.id if not _new.is_empty() else super()


## Where a group goes if the pointer is at `at`: what was taken by its edge is held by its edge, and out of the shop it is over the fingertip.
func _goes(h: Dictionary, at: Vector2) -> Vector2:
	return _kept(["goes", at, pan, zoom, h.get("slot", -1), h.get("plot", -1)], _spot_for.bind(h, at))


func _spot_for(h: Dictionary, at: Vector2) -> Vector2:
	var p := board_at(at - (Vector2(0, RAISED * Ui.point) if Hand.finger and h.has("slot") else Vector2.ZERO))
	if h.has("slot"):
		var kind: String = run.slot(h.slot).kind
		return run.settle_at(Banners.half_of(kind, run.crowd({"makes": kind})), p)
	var g: Dictionary = run.houses[h.plot]
	return run.settle_at(run.box(h.plot).size / 2.0, g.at + p - board_at(h.from), h.plot)


## As in rounds, but with `at`, the place a group would stand at, in tiles. With a full army, somebody from the shop takes the place of whom he is held over (swap).
func target(at := _mouse) -> Dictionary:
	var out := {"to": "", "plot": -1, "tone": "", "at": Vector2.INF}
	var h := taken()
	if h.is_empty() or menu:
		return out
	var drags := dragging()
	if hud.pad_rect().grow(Hand.reach() if drags else 0.0).has_point(at):
		out.to = "sell" if h.has("plot") else "freeze"
		out.tone = out.to
		return out
	var i := plot_under(at)
	if not drags and not _feeding.is_empty() and _aims(h, _feeding[1]) and (i < 0 or run.houses.has(i)):
		i = _feeding[1]
	if i >= 0 and i != h.get("plot", -1):
		if not drags and (_fed(h, i) and not _aims(h, i) or not _joins(h, i)):
			return out
		if _joins(h, i):
			return out.merged({"to": "plot", "plot": i, "tone": "eat" if _fed(h, i) else "merge"}, true)
		if h.has("slot") and run.free_plots().is_empty():
			return out.merged({"to": "plot", "plot": i, "tone": "swap" if run.may_replace(h.slot, i) else "bad"}, true)
	if h.has("plot"):
		return out.merged({"to": "plot", "plot": h.plot, "tone": "free", "at": _goes(h, at)}, true) if drags else out
	if _over_ui(at) or not _on_field(at) or run.free_plots().is_empty():
		return out
	if run.bar_buy(h.slot) != "":
		return out.merged({"to": "plot", "plot": run.free_plots()[0], "tone": "bad"}, true)
	return out.merged({"to": "plot", "plot": run.free_plots()[0], "tone": "free", "at": _goes(h, at)}, true)


## Puts whom the hand brings from the shop onto the land as it comes there, and takes him away as it leaves.
func _hold() -> void:
	var over := target()
	var held := taken()
	_held_at = over.at if dragging() else Vector2.INF
	if dragging() and held.has("slot") and over.tone == "free":
		if _new.is_empty():
			var kind: String = run.slot(held.slot).kind
			_new = {"id": over.plot, "kind": kind, "makes": kind, "parts": Banners.PARTS, "at": over.at}
			rebuild()
	elif not _new.is_empty():
		_new = {}
		rebuild()
	var i := _in_hand()
	if i >= 0:
		var to := _taken_to(i)
		_hand = Vector2(Motion.to(["hand x", 0], to.x, [44.0, 0.62]), Motion.to(["hand y", 0], to.y, [44.0, 0.62])) if Motion.full() else to
		for u: Dictionary in m.units:
			if u.get("plot", -1) == i:
				u.walking = _hand.distance_to(to) > 0.12 * TILE


func _taken_to(plot: int) -> Vector2:
	return px(_held_at) - px(_group(plot).at) if _held_at != Vector2.INF else Vector2.ZERO


func _raised() -> Vector2:
	return Vector2.ZERO


func _tried(_i: int) -> Vector2:
	return Vector2.ZERO


func _sent(h: Dictionary, over: Dictionary) -> bool:
	_sends = over
	return super(h, over)


func _put_down(h: Dictionary, to: int) -> bool:
	if h.has("plot"):
		if _sends.tone == "merge":
			if not run.move(h.plot, to):
				return false
			_hops[to] = [Motion.now, 9.0]
			_take([])
			rebuild()
			return true
		var from := px(run.houses[h.plot].at) + _hand
		if _sends.at == Vector2.INF or not run.shift(h.plot, _sends.at):
			return false
		_drop(h.plot, from - _plot(h.plot), 4.0)
		rebuild()
		return true
	var from := px(_new.at) + _hand if not _new.is_empty() else Vector2.INF
	_new = {}
	var got := -1
	match _sends.tone:
		"swap":
			got = run.replace(h.slot, to)
		"eat", "merge":
			got = to if run.buy(h.slot, to) else -1
		_:
			got = run.place(h.slot, _sends.at) if _sends.at != Vector2.INF else -1
	if got < 0:
		hud.refuse("Army full" if run.free_plots().is_empty() and run.copper >= run.slot(h.slot).get("price", 0) else WHY.copper)
		rebuild()
		return false
	_take([])
	_drop(got, from - _plot(got) if from != Vector2.INF else Vector2(0, -0.9 * TILE), 7.0)
	rebuild()
	return true


## Buys what is in slot `i` with nobody saying where.
func _buy_in_front(i: int) -> void:
	if i < 0 or run.slot(i).is_empty():
		return
	var mates := run.takers(run.slot(i).kind)
	var got: int = mates[0] if not mates.is_empty() and run.buy(i, mates[0]) else run.place(i)
	if got < 0:
		hud.refuse(WHY.copper if run.copper < run.slot(i).price else "Army full")
		return
	_drop(got, Vector2(0, -1.6 * TILE), 6.0)
	rebuild()


func gains() -> Dictionary:
	var held := taken()
	var over := target()
	if held.has("slot") and over.at != Vector2.INF:
		var kind: String = run.slot(held.slot).kind
		run.trial = {"kind": kind, "makes": kind, "at": over.at}
	var out := super()
	run.trial = {}
	return out


func _draw_arrow() -> void:
	var h := taken()
	var over := target()
	if h.is_empty() or menu or _in_hand() >= 0 and not over.tone in ["sell", "freeze", "merge"] or over.to == "" and not dragging():
		arrow.let_go(false)
		arrow.draw(ui)
		return
	if over.at == Vector2.INF:
		super()
		return
	var r: Rect2 = hud.slot_rect(h.slot)
	arrow.aim(Vector2(r.end.x - 8.0, r.get_center().y), hud_at_tile(over.at), over.tone)
	arrow.draw(ui)


# --- what is drawn ---

## A level says nothing here.
func unit_tags(u: Dictionary) -> Array:
	return super(u).filter(func(t: String) -> bool: return not t.begins_with("Lv. 1") and not "to Lv." in t)


func _draw_unknown() -> void:
	pass


## The ground under groups: the field while one is dragged, round whoever is pointed at or picked a line, and lines to all who are near or in line with whom that matters to.
func _draw_plots() -> void:
	if phase != "build":
		return
	var held := taken()
	var hand := _in_hand()
	var aim := target()
	if dragging():
		var f := Banners.FIELD
		draw_rect(Rect2(px(f.position), f.size * TILE), Color(Ui.TEXT, 0.03))
		Pix.box_line(self, Rect2(px(f.position), f.size * TILE), 0, Color(Ui.TEXT, 0.4), 1)
	var gains := gainers()
	var over := plot_under(_mouse) if _pointed and Hand.there() else -1
	for i: int in run.houses.keys() + ([_new.id] if not _new.is_empty() else []):
		var col: Color = TIERS[R.tier_of(run.who, _group(i).kind)]
		var r := _plot_box(i)
		draw_rect(r, Color(col, 0.1))
		if i == hand or i == held.get("plot", -1) or i == over:
			Pix.box_line(self, r, 0, Ui.TEXT, 1)
		if i in gains or held.has("slot") and run.swells and _merges(held, i):
			Pix.box_line(self, r.grow(T), 0, Ui.UP if i in gains else AMBER, 1)
	if aim.to == "plot" and aim.at == Vector2.INF and run.houses.has(aim.plot):
		for k in 2:
			Pix.box_line(self, _plot_box(aim.plot).grow(k * T), 0, Arrow.TONES[aim.tone], 1)
	_draw_bonds(hand if hand >= 0 else held.get("plot", -1))


## Thin lines from group `i` to those it has something to do with.
func _draw_bonds(i: int) -> void:
	if i < 0:
		return
	# Where it is held, not where it stood.
	var g: Dictionary = _group(i)
	var there: Vector2 = g.at
	g.at = _ground(i).get_center()
	run.trial = g
	if run.who.has("line"):
		for l: Array in run.in_line(i):
			for j: int in l:
				_bond(i, j, AMBER)
	var mine := R.entry(run.who, g.kind)
	for j: int in run.beside(i):
		var its := R.entry(run.who, run.houses[j].kind)
		if ABOUT.any(func(k: String) -> bool: return mine.has(k)) or its.has("drills"):
			_bond(i, j, Ui.UP)
	run.trial = {}
	g.at = there


func _bond(i: int, j: int, col: Color) -> void:
	Pix.line(self, px(_group(i).at), px(_group(j).at), col)
	Pix.box_line(self, _plot_box(j), 0, col, 1)


## Banners are in place of the labels of a grid.
func _draw_labels(_base: Transform2D) -> void:
	pass


func _draw_signs(base: Transform2D) -> void:
	super(base)
	var seen := 1.0 if phase == "build" else clampf(1.0 - _met / FURL, 0.0, 1.0) if phase == "fight" else 0.0
	if seen <= 0.0:
		return
	for g: Array in _groups(true):
		_draw_banner(g, seen)
	for g: Array in _groups(false):
		_draw_banner(g, seen)


## What stands in the hand is seen itself.
func _draw_hand(_over: Dictionary) -> void:
	pass


## All groups of a side from the back of the land to its front: [number, kind, left, right and top of them as drawn, in board units, whether they are theirs, bottom].
func _groups(theirs_: bool) -> Array:
	return _kept(["groups", theirs_, _drawing], _gather.bind(theirs_))


func _gather(theirs_: bool) -> Array:
	var by := {}
	for x: Dictionary in foes() if theirs_ else m.units:
		var u: Dictionary = x.body if theirs_ else x
		if not u.has("plot") or u.hp <= 0.0:
			continue
		var c := _middle(x, _bug_air(x)) if theirs_ else _unit_drawn(x) * TILE
		var half := (_bug_dims(x) if theirs_ else _unit_dims(x)) * Vector2(0.34, 0.42)
		var g: Array = by.get_or_add(int(u.plot), [int(u.plot), u.kind, INF, -INF, INF, theirs_, -INF])
		g[2] = minf(g[2], c.x - half.x)
		g[3] = maxf(g[3], c.x + half.x)
		g[4] = minf(g[4], c.y - half.y)
		g[6] = maxf(g[6], c.y + half.y)
	var out := by.values()
	out.sort_custom(func(a: Array, b: Array) -> bool: return a[4] < b[4])
	return out


func _cloth_size() -> Vector2:
	return CLOTH_LOW if Ui.low else CLOTH


## The cloth of one of our groups, in the HUD.
func _cloth(i: int) -> Rect2:
	for g: Array in _groups(false):
		if g[0] == i:
			var r := _cloth_at(g)
			return Rect2(r.position * zoom + pan, r.size * zoom)
	return Rect2()


func _cloth_at(g: Array) -> Rect2:
	return _hung(g, PLACES[_hangs(g[5]).get(g[0], 0)])


## The cloth of a group if it hangs at `place`. At the upper and lower corners it still is over or under the group, flush with its side.
func _hung(g: Array, place: Vector2) -> Rect2:
	var size := _cloth_size() / zoom
	var gap := OVER / zoom
	var mid := Vector2(g[2] + g[3], g[4] + g[6]) / 2.0
	if place.y == 0.0:
		mid.x = g[2] - gap - size.x / 2.0 if place.x < 0.0 else g[3] + gap + size.x / 2.0
	else:
		mid.x += place.x * maxf(size.x * 0.6, (g[3] - g[2] - size.x) / 2.0)
		mid.y = g[4] - gap - size.y / 2.0 if place.y < 0.0 else g[6] + gap + size.y / 2.0
	return Rect2(Pix.snap(mid - size / 2.0), size)


## Which of PLACES every banner of a side has: each where it covers least of other banners, of what stands at the top of the screen and of other groups.
## In a fight they stay as they were.
func _hangs(theirs_: bool) -> Dictionary:
	var side := int(theirs_)
	if phase != "build":
		return _hanging[side]
	var all := _groups(theirs_)
	var key := [roundi(zoom * 100), all.map(func(g: Array) -> Array: return [g[0], roundi(g[2] / 9.0), roundi(g[3] / 9.0), roundi(g[4] / 9.0), roundi(g[6] / 9.0)])]
	if key == _hung_for[side]:
		return _hanging[side]
	_hung_for[side] = key
	var bodies := all.map(func(g: Array) -> Rect2: return Rect2(g[2], g[4], g[3] - g[2], g[6] - g[4]))
	var head := Rect2(hud.title_rect().position - pan, hud.title_rect().size)
	head = Rect2(head.position / zoom, head.size / zoom)
	var top: float = (screen.position.y - pan.y) / zoom
	var hung: Array = []
	var out := {}
	var grip := 4.0 / zoom
	for k in all.size():
		var best := 0
		var least := INF
		for i in PLACES.size():
			var r := _hung(all[k], PLACES[i]).grow(grip)
			var cost := 0.04 * i + 8.0 * _covers(r, head) + (8.0 if r.position.y < top else 0.0)
			for h: Rect2 in hung:
				cost += 6.0 * _covers(r, h)
			for j in bodies.size():
				if j != k:
					cost += _covers(r, bodies[j])
			if cost < least:
				least = cost
				best = i
		out[all[k][0]] = best
		hung.append(_hung(all[k], PLACES[best]))
	_hanging[side] = out
	return out


## How much of `r` lies on `other`, 0 to 1.
static func _covers(r: Rect2, other: Rect2) -> float:
	return r.intersection(other).get_area() / r.get_area()


## A cloth on a pole with a bar across, in the colour of the tier and with who stands under it: theirs is red.
func _draw_banner(g: Array, seen: float) -> void:
	var ours: bool = not g[5]
	var i: int = g[0]
	var p := Ui.P / zoom
	var r := _cloth_at(g)
	if phase == "build": # from one place to another it glides; where it can be pressed is where it goes
		var off := r.position - Vector2(g[2], g[4])
		var key := "flag %s %d" % [ours, i]
		r.position = Pix.snap(Vector2(g[2], g[4]) + Vector2(Motion.to(key + " x", off.x, Motion.GLIDE), Motion.to(key + " y", off.y, Motion.GLIDE)))
	var lit: bool = ours and phase == "build" and (i == _in_hand() or i == taken().get("plot", -1) or i == _over_plot and not dragging())
	var col: Color = TIERS[R.tier_of(run.who, g[1])].darkened(0.3) if ours else Color("b8382e")
	var ink := Color(Ui.TEXT if lit else Ui.INK, seen)
	var part := func(at: Rect2, c: Color) -> void: draw_rect(at, Color(c, c.a * seen))
	var mid := r.get_center().x
	# The pole, the bar, then the cloth with its two tails.
	part.call(Rect2(mid - p, r.position.y - 3 * p, 2 * p, r.size.y + 8 * p), Ui.INK)
	part.call(Rect2(r.position.x - 2 * p, r.position.y - p, r.size.x + 4 * p, 2 * p), ink)
	var tail := Vector2(roundf(r.size.x / p * 0.3) * p, 3 * p)
	for side in 2:
		var x: float = r.position.x if side == 0 else r.end.x - tail.x
		part.call(Rect2(x - p, r.end.y, tail.x + 2 * p, tail.y + p), ink)
		part.call(Rect2(x, r.end.y - p, tail.x, tail.y + p), col.darkened(0.25))
	part.call(r.grow(p), ink)
	part.call(r, col)
	part.call(Rect2(r.position, Vector2(r.size.x, p)), col.lightened(0.3))
	part.call(r.grow(-2 * p), col.darkened(0.45 if ours else 0.6))
	hud.face(self, g[1], r.grow(-2 * p), Color(1, 1, 1, seen))
	if not ours or phase != "build" or not run.houses.has(i):
		return
	var h: Dictionary = run.houses[i]
	for k in R.ranks(run.who, h.get("grown", 0)):
		for x in range(-2, 3):
			var at := Rect2(r.end.x - 4 * p + x * p, r.position.y + (1.0 + 3.0 * k + absi(x)) * p, p, 2 * p)
			draw_rect(at.grow(p * 0.5), Ui.INK)
			draw_rect(at, RoundsHud.DAY)
	if run.swells:
		var parts: int = run._bought_in(h) + int(target().tone == "merge" and target().plot == i and _blinks_on())
		var wide := r.size.x / Banners.MOST
		for k in Banners.MOST:
			var box := Rect2(r.position.x + k * wide, r.end.y - 3 * p, wide, 4 * p)
			draw_rect(box, Ui.INK)
			draw_rect(Rect2(box.position + Vector2(p * 0.5, p), box.size - Vector2(p, 2 * p)), RoundsHud.DAY if k < parts else Ui.PLATE)
