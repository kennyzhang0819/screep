extends "res://view/rounds_view.gd"
## A run with banners on screen (docs/banners.md): rounds without a grid. Every group has a banner over it, and while building a press on the banner
## or on anybody of the group takes hold of it. It stays where it is while the arrow shows where it would go, the same as for somebody out of the shop,
## with the shapes of its units at the tip; let go, they walk there, and shove who is in the way (sim/banners.gd has their bodies).
## Only a banner takes what is dropped on it: who eats, who merges, or whose place is taken once the army is full.

const Banners := preload("res://sim/banners.gd")
const BannersHud := preload("res://view/banners_hud.gd")

const CLOTH := Vector2(28, 30) # HUD units a banner is wide and high, without its tails
const CLOTH_LOW := Vector2(26, 28)
const OVER := 5.0 # and how far it is over the heads
const PLACES := [Vector2(0, -1), Vector2(-1, -1), Vector2(1, -1), Vector2(-1, 0), Vector2(1, 0), Vector2(0, 1), Vector2(-1, 1), Vector2(1, 1)] # where a banner may hang, from the middle of its group: over it if nothing is in the way
const FURL := 0.7 # seconds banners take to go once the armies have met
const LANDS := 0.16 # seconds who was bought is in the air
const TAKES := 1.25 # times as big is a banner that would take what is held over it
const CHIPS := {"rank": "icon_trains", "line": "icon_attack", "eat": "icon_feeds"} # what a gain shows beside its number

var _sends := {} # the target of what was just let go
var _known := {} # what was worked out in this frame, by what it is (`_kept`), and
var _them_at := [0, -100, []] # the groups over there: whose they are, in which frame they were looked at, and how they stand
var _hanging := [{}, {}] # by side: group -> which of PLACES its banner has, and
var _hung_for := [[], []] # how the groups stood for that
var _known_at := -1 # which frame that is
var _met := 0.0 # seconds since the armies have met


func _init() -> void:
	super()
	hud = BannersHud.new()


func _new_run() -> Rounds:
	Texts.banners = true
	var out := Banners.new()
	out.live = true
	return out


## For measuring: a full army before round `n`, in which `swells` counts too. `-- stage=10`, or ?stage=10 in a browser (docs/web.md).
func stage(n: int) -> void:
	run.wins = n - 1
	run.round = n
	run.tier = R.TIERS
	run.copper = 999
	for kind: String in ["guard", "conscript", "archer", "medic", "howitzer", "rover", "conscript", "archer", "walker"]:
		run.shop[0] = {"kind": kind, "price": 0}
		run.place(0)
	if run.swells:
		for i: int in run.houses:
			run.houses[i].parts = Banners.MOST * Banners.PARTS
		run._arrange()
	run.rest()
	restart()


func _exit_tree() -> void:
	Texts.banners = false
	super()


func rebuild(moved := {}) -> void:
	_known.clear()
	super(moved)
	_stand()
	_known.clear()


func restart(game_seed := 0) -> void:
	_known.clear()
	_met = 0.0
	super(game_seed)
	_stand()


func _one(kind: String, level: int) -> Dictionary:
	return super(kind, level).merged({"parts": Banners.PARTS, "at": [10.0, R.MIDDLE]})


func best_key() -> String:
	return "banners " + Best.pair(run.who)


func _process(delta: float) -> void:
	super(delta)
	if phase != "build" and not m.marching and opening >= OPENED and not paused:
		_met += delta


## While building a tick is for those who walk.
func _advance() -> void:
	if phase != "build":
		super()
		return
	_was.clear()
	if run.calm:
		return
	run.walk()
	_stand(true)


## Sets the units down where their bodies are.
func _stand(walked := false) -> void:
	if phase != "build":
		return
	var next := {} # group -> which of its units comes next
	for u: Dictionary in m.units:
		var i := int(u.get("plot", -1))
		var k: int = next.get(i, 0)
		next[i] = k + 1
		var mine: Array = run.bodies.get(i, [])
		if k >= mine.size():
			continue
		var b: Dictionary = mine[k]
		if walked:
			_was[u.id] = u.pos
			if absf(b.pos.x - u.pos.x) > 0.02:
				u.face = 0.0 if b.pos.x > u.pos.x else PI
		if not b.goes:
			u.face = 0.0
		u.walking = b.goes
		u.pos = b.pos
	if painter != null:
		painter.show(walked)


# --- where things are ---

## The middle of a group where it is now, in board units.
func _plot(i: int) -> Vector2:
	var mine: Array = run.bodies.get(i, [])
	if mine.is_empty():
		return px(run.houses[i].at) if run.houses.has(i) else Vector2.ZERO
	return px(mine.reduce(func(sum: Vector2, b: Dictionary) -> Vector2: return sum + b.pos, Vector2.ZERO) / mine.size())


## What a group takes up as drawn, in HUD units.
func plot_rect(i: int) -> Rect2:
	for g: Array in _groups(false):
		if g[0] == i:
			return Rect2(Vector2(g[2], g[4]) * zoom + pan, Vector2(g[3] - g[2], g[6] - g[4]) * zoom)
	return Rect2(_plot(i) * zoom + pan, Vector2.ZERO)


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
	var flag := flag_under(at, 0.0)
	if flag >= 0 or dragging(): # what is dragged goes among units, only banners take it
		return flag
	var p := board_at(at)
	var best := -1
	var front := -INF
	var near_by := -1
	var least: float = Hand.reach() / zoom / TILE
	for u: Dictionary in m.units:
		var i := int(u.get("plot", -1))
		if absf(u.pos.x - p.x) > 5.0 or absf(u.pos.y - p.y) > 6.0 or not run.houses.has(i): # nothing is drawn that far from where it stands
			continue
		var half := _unit_dims(u) * 0.42 / TILE
		var off := (p - _unit_drawn(u)).abs() - half
		if off.x <= 0.0 and off.y <= 0.0:
			if u.pos.y > front:
				front = u.pos.y
				best = i
		elif off.max(Vector2.ZERO).length() < least:
			least = off.max(Vector2.ZERO).length()
			near_by = i
	return best if best >= 0 else near_by


## The group whose banner is at a point of the HUD, or the nearest no further off than `more`, in HUD units. `but` is none of them.
func flag_under(at: Vector2, more := 6.0, but := -1) -> int:
	var best := -1
	var least := more + 0.01
	for g: Array in _groups(false):
		if g[0] == but or not run.houses.has(g[0]):
			continue
		var r := _cloth_at(g)
		var far := at.distance_to(at.clamp(r.position * zoom + pan, r.end * zoom + pan))
		if far < least:
			least = far
			best = g[0]
	return best


func plot_near(at: Vector2) -> int:
	if _over_ui(at) or not Ui.whole(screen).has_point(at):
		return -1
	var h := taken()
	var i := plot_under(at)
	if h.has("plot"):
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

## Nobody is carried: who is in the hand stays until he is let go.
func _in_hand() -> int:
	return -1


## Where a group goes if the pointer is at `at`: its middle, over the fingertip where a finger points.
func _goes(h: Dictionary, at: Vector2) -> Vector2:
	return _kept(["goes", at, pan, zoom, h.get("slot", -1), h.get("plot", -1)], _spot_for.bind(h, at))


func _spot_for(h: Dictionary, at: Vector2) -> Vector2:
	var g: Dictionary = {"makes": run.slot(h.slot).kind} if h.has("slot") else run.houses[h.plot]
	return Banners.settle_at(Banners.half_of(g.makes, run.crowd(g)), board_at(at - (Vector2(0, RAISED * Ui.point) if Hand.finger else Vector2.ZERO)))


## As in rounds, but with `at`, the place a group would stand at, in tiles. With a full army, somebody from the shop takes the place of whom he is held over (swap).
func target(at := _mouse) -> Dictionary:
	var h := taken()
	return _kept(["target", at, pan, zoom, h.get("slot", -1), h.get("plot", -1), dragging(), menu, _feeding.size(), run.copper, run.houses.size()], _find_target.bind(at))


func _find_target(at: Vector2) -> Dictionary:
	var out := {"to": "", "plot": -1, "tone": "", "at": Vector2.INF}
	var h := taken()
	if h.is_empty() or menu:
		return out
	var drags := dragging()
	if hud.pad_rect().grow(Hand.reach() if drags else 0.0).has_point(at):
		out.to = "sell" if h.has("plot") else "freeze"
		out.tone = out.to
		return out
	var i := flag_under(at, 6.0, h.get("plot", -1)) if drags else plot_under(at) # among others one can go too, so only a banner takes what is held over it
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
		if _sends.at == Vector2.INF or not run.shift(h.plot, _sends.at):
			return false
		_stand()
		return true
	var got := -1
	match _sends.tone:
		"swap":
			got = run.replace(h.slot, to)
		"eat", "merge":
			got = to if run.buy(h.slot, to) else -1
		_:
			got = run.place(h.slot, _sends.at) if _sends.at != Vector2.INF else -1
	return _bought(got, h.slot, _sends.tone in ["eat", "merge"])


func _bought(got: int, slot: int, joins := false) -> bool:
	if got < 0:
		hud.refuse(WHY.copper if run.copper < run.slot(slot).get("price", 0) else "Army full")
		return false
	_take([])
	rebuild()
	if joins:
		_hops[got] = [Motion.now, 9.0]
	else:
		_land_at(got)
	return true


## They come down on their places: a short fall, and dust where each lands.
func _land_at(i: int) -> void:
	_drop(i, Vector2(0, -1.0 * TILE))
	if atk is Flair:
		for b: Dictionary in run.bodies[i]:
			if not b.air:
				atk.dust(px(b.pos) + Vector2(0, 6.0), "earth", 4, 60.0, {"delay": LANDS, "life": 0.4, "dir": -PI / 2.0, "cone": PI * 1.2})


## Buys what is in slot `i` with nobody saying where.
func _buy_in_front(i: int) -> void:
	if i < 0 or run.slot(i).is_empty():
		return
	var mates := run.takers(run.slot(i).kind)
	var joins: bool = not mates.is_empty() and run.buy(i, mates[0])
	_bought(mates[0] if joins else run.place(i), i, joins)


## Who gains what if what is in the hand goes where the arrow points (`effects` in sim/banners.gd).
func _effects() -> Array:
	var h := taken()
	var over := target()
	if h.is_empty() or over.at == Vector2.INF or not dragging() or over.tone == "bad":
		return []
	return _kept(["effects", over.at, h.get("slot", -1), h.get("plot", -1)], func() -> Array:
		if h.has("slot"):
			var kind: String = run.slot(h.slot).kind
			return run.effects({"kind": kind, "makes": kind}, over.at)
		return run.effects(run.houses[h.plot], over.at, h.plot))


## The same arrow for who is in the shop and who is on the land.
func _draw_arrow() -> void:
	var h := taken()
	var over := target()
	if h.is_empty() or menu or over.to == "" and not dragging():
		arrow.let_go(false)
		arrow.draw(ui)
		return
	var from: Vector2
	if h.has("slot"):
		var r: Rect2 = hud.slot_rect(h.slot)
		var list: Rect2 = hud.list_rect()
		from = Vector2(r.end.x - 8.0, clampf(r.get_center().y, list.position.y + 8.0, list.end.y - 8.0))
	else:
		from = _plot(h.plot) * zoom + pan
	var goal := _mouse - Vector2(0, RAISED * Ui.point if Hand.finger else 0.0)
	if over.to in ["sell", "freeze"]:
		goal = _brink(hud.pad_rect(), from)
	elif over.at != Vector2.INF:
		goal = hud_at_tile(over.at)
	elif run.houses.has(over.plot):
		# Its tip touches the banner and leaves it to be read.
		var r := _cloth(over.plot)
		r = Rect2(r.get_center() - r.size * TAKES / 2.0, r.size * TAKES)
		var off := from - r.get_center()
		goal = r.get_center() + off * minf(r.size.x / 2.0 / maxf(0.01, absf(off.x)), r.size.y / 2.0 / maxf(0.01, absf(off.y)))
	arrow.aim(from, goal, over.tone)
	arrow.draw(ui)


## The shapes of those who would come there, faintly, where the arrow points.
func _draw_goal() -> void:
	var h := taken()
	var over := target()
	if h.is_empty() or over.at == Vector2.INF or not dragging():
		return
	var g: Dictionary = {"makes": run.slot(h.slot).kind} if h.has("slot") else run.houses[h.plot]
	var one := {"kind": g.makes, "air": D.stats(g.makes).get("air", false)} # all that its size and height ask for
	var art := Sprites.pixel(g.makes)
	if art == null:
		return
	var size := _unit_dims(one)
	var n: int = run.crowd(g)
	var up := Vector2(0, rise(one) + _lift(one.air, 0))
	var spots: Array = range(n).map(func(k: int) -> Vector2: return over.at + R.in_rank(k, n, D.stats(g.makes).r))
	spots.sort_custom(func(a: Vector2, b: Vector2) -> bool: return a.y < b.y)
	for at: Vector2 in spots:
		draw_texture_rect(art, Rect2(Pix.snap(px(at) - up - size / 2.0), size), false, Color(1.35, 1.35, 1.35, 0.6))


# --- what is drawn ---

## A level says nothing here.
func unit_tags(u: Dictionary) -> Array:
	return super(u).filter(func(t: String) -> bool: return not t.begins_with("Lv. 1") and not "to Lv." in t)


func _draw_unknown() -> void:
	pass


## Nothing lies on the ground but, while somebody is dragged, lines between who gains and whom he gains by.
func _draw_plots() -> void:
	if phase != "build":
		return
	var h := taken()
	var over := target()
	var me: int = h.get("plot", -1)
	for e: Dictionary in _effects():
		var ends := [e.from, e.to].map(func(i: int) -> Vector2: return px(over.at) if i == me else _plot(i))
		Pix.line(self, ends[0], ends[1], AMBER if e.sort == "line" else Ui.UP)


## On the banner of whoever would gain, what he would; at the tip of the arrow for who is in the hand himself. Over a banner that would take him, what comes of that.
func _draw_gains() -> void:
	if phase != "build" or not dragging() or menu:
		return
	var h := taken()
	var over := target()
	var at := {} # group -> how many chips it has
	for e: Dictionary in _effects():
		var me: bool = e.to == h.get("plot", -1)
		var foot: Vector2 = hud_at_tile(over.at) + Vector2(0, 30) if me else Vector2(_cloth(e.to).get_center().x, _cloth(e.to).end.y + 14.0)
		_chip(foot + Vector2(0, 24.0 * at.get(e.to, 0)), CHIPS[e.sort], "+%d%%" % e.by, AMBER if e.sort == "line" else Ui.UP)
		at[e.to] = at.get(e.to, 0) + 1
	if over.to != "plot" or over.at != Vector2.INF or not run.houses.has(over.plot):
		return
	var r := _cloth(over.plot)
	var foot := Vector2(r.get_center().x, r.end.y + r.size.y * (TAKES - 1.0) + 14.0)
	match over.tone:
		"eat":
			_chip(foot, CHIPS.eat, "+%d%%" % run.meal(over.plot, run.slot(h.slot).kind), Arrow.TONES.eat)
		"merge":
			_chip(foot, "", "x%d" % ((run.houses[over.plot].parts + (run.houses[h.plot].parts if h.has("plot") else Banners.PARTS)) / Banners.PARTS), Arrow.TONES.merge)
		"swap":
			_chip(foot, "", "+%d%s" % [run.worth(over.plot), Ui.COPPER], Arrow.TONES.swap)


## A small dark plate with a sign and a number, its middle at `at`.
func _chip(at: Vector2, icon: String, says: String, col: Color) -> void:
	var wide := Ui.text_w(says) + (22.0 if icon != "" else 0.0) + 12.0
	var r := Rect2(Ui.snap(at - Vector2(wide, 22.0) / 2.0), Vector2(wide, 22.0))
	Ui.slab(ui, r.grow(Ui.P), col.darkened(0.25))
	Ui.slab(ui, r, Ui.INK)
	if icon != "":
		_pixel_icon(ui, Sprites.pixel(icon), r.position + Vector2(14.0, 11.0), 16.0)
	Ui.text(ui, Vector2(r.end.x - 6.0, r.get_center().y), says, Ui.BODY, col, HORIZONTAL_ALIGNMENT_RIGHT)


## Banners are in place of the labels of a grid.
func _draw_labels(_base: Transform2D) -> void:
	pass


func _draw_signs(base: Transform2D) -> void:
	super(base)
	if phase == "build":
		_draw_goal()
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
	if theirs_ and phase == "build": # nobody over there stirs, but for flyers that bob: a look now and then will do
		var now := Engine.get_process_frames()
		if _them_at[0] != m.rival.get_instance_id() or now - _them_at[1] >= 12 or now < _them_at[1]:
			_them_at = [m.rival.get_instance_id(), now, _gather(true)]
		return _them_at[2]
	return _kept(["groups", theirs_], _gather.bind(theirs_))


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
			var cost := 0.04 * i - (0.25 if i == _hanging[side].get(all[k][0], -1) else 0.0) + 8.0 * _covers(r, head) + (8.0 if r.position.y < top else 0.0)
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
	var lit: bool = ours and phase == "build" and (i == taken().get("plot", -1) or i == _over_plot and not dragging())
	var aim := target() if ours and phase == "build" and not taken().is_empty() else {}
	var tone: Color = Arrow.TONES[aim.tone] if aim.get("to", "") == "plot" and aim.at == Vector2.INF and aim.plot == i else Color.TRANSPARENT
	var col: Color = TIERS[R.tier_of(run.who, g[1])].darkened(0.3) if ours else Color("b8382e")
	var takes := tone.a > 0.0
	if takes: # one that would take what is held over it stands out, and shows who comes in his place
		r = Rect2(r.get_center() - r.size * TAKES / 2.0, r.size * TAKES)
		p *= 1.5
		if aim.tone == "swap":
			g = g.duplicate()
			g[1] = run.slot(taken().slot).kind
			col = TIERS[R.tier_of(run.who, g[1])].darkened(0.3)
	lit = lit or takes
	var ink := Color(tone if takes else Ui.TEXT if lit else Ui.INK, seen)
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
