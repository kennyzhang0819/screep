extends RefCounted
## How the units of sim/kit_specials.gd look beyond their sprites and attacks. View only: it reads the sim through
## `v` (the squad view) and never writes to it. view/kits.gd calls the hooks.

const Pix := preload("res://view/pix.gd")
const Rich := preload("res://view/rich.gd")
const Ui := preload("res://view/ui.gd")
const Kit := preload("res://sim/kit_specials.gd")
const D := preload("res://sim/squad_defs.gd")
const TILE := 48.0
const T := Pix.T
const ROSE := Color("f09ad0")
const SEA := Color("7fd6d8")
const GOLD := Color("f2bf45")
const PALE := Color("f8f3ea")
const DARK := Color("1f1824")
const LEAP := 0.42 # seconds a Keystone takes to reach its tile
const PULSE := 0.3 # seconds a hit lights the thread it runs down

var v: Node2D
var _time := 0.0
var _plays: Array = [] # effect sheets running once: {sheet, at (board px), t, life}
var _leaps := {} # cell of a wall block still on its way -> seconds since it set out
var _hits := {} # unit id -> seconds since a Scapegoat last bore a hit for it
var _asked: Array = [] # the last tile the pointer asked about, and the answer


func clear() -> void:
	_plays.clear()
	_leaps.clear()
	_hits.clear()
	_asked.clear()


func tick(dt: float) -> void:
	_time += dt
	for x: Dictionary in _plays:
		x.t += dt
	_plays = _plays.filter(func(x: Dictionary) -> bool: return x.t < x.life)
	for c: Vector2i in _leaps.keys():
		_leaps[c] += dt
		if _leaps[c] >= LEAP:
			_leaps.erase(c)
			_slam(v.px(Vector2(c) + Vector2(0.5, 0.5)))
	for id: int in _hits.keys():
		_hits[id] += dt
		if _hits[id] > PULSE:
			_hits.erase(id)
	for u: Dictionary in v.sim.units:
		if u.get("borne", -9) >= v.sim.tick - 1:
			_hits[u.id] = 0.0


## True when the look of this event is done here.
func event(e: Dictionary) -> bool:
	match e.type:
		"cast":
			if not e.ability in ["duplicate", "wall_in", "hone"]:
				return false
			if Rich.on and e.ability != "wall_in":
				var a: Vector2 = v.px(e.from)
				var b: Vector2 = v.px(e.pos)
				var col := "cyan" if e.ability == "duplicate" else "gold"
				for i in 2:
					v.atk._fxs("arc", a, 0.32, {"b": b, "name": col, "delay": i * 0.06})
				for i in 10:
					v.atk.dust(a.lerp(b, i / 10.0), "pink" if i % 2 else col, 1, 40.0, {"life": 0.6, "delay": i * 0.015})
				v.atk.star(b, col, true)
			return true
		"spent":
			if e.kind != "keystone":
				_plays.append({"sheet": "crumble_specials", "at": v.px(e.pos), "t": 0.0, "life": 0.75})
				if Rich.on:
					v.atk.puffs(v.px(e.pos) + Vector2(0, 14), 3, 60.0, {"wide": 12.0, "life": 0.6})
			return true
		"down":
			if not Rich.on or D.UNITS.get(e.kind, {}).get("pack", "") != "specials":
				return false
			var at: Vector2 = v.px(e.pos)
			_plays.append({"sheet": "crumble_specials", "at": at, "t": 0.0, "life": 0.75})
			v.atk.dust(at, "white", 12, 190.0, {"life": 0.7, "g": 420.0, "lift": -130.0})
			v.atk.puffs(at + Vector2(0, 14), 4, 90.0, {"wide": 14.0, "life": 0.7})
			v._shake = maxf(v._shake, 3.0)
			return true
		"twin":
			var at: Vector2 = v.px(e.pos)
			if Rich.on:
				v.atk._fxs("column", at, 0.45, {"name": "cyan", "s": 7.0})
				v.atk.dust(at, "pink", 14, 130.0, {"life": 0.7, "lift": -50.0})
				v.atk.dust(at, "ice", 14, 130.0, {"life": 0.7, "lift": -50.0})
			v.fx.ring(v.px(e.from), SEA, 6.0, TILE * 0.8, 0.35, 3.0)
			v.fx.ring(at, ROSE, 6.0, TILE * 0.8, 0.45, 3.0)
			return true
		"keystone":
			_leaps[Vector2i(e.pos.floor())] = 0.0
			return true
		"egg":
			var at: Vector2 = v.px(e.pos)
			_plays.append({"sheet": "egg_burst", "at": at - Vector2(0, 4 * T), "t": 0.0, "life": 0.7})
			v.fx.ring(at, GOLD, 10.0, TILE * 2.2, 0.6, 4.0)
			if Rich.on:
				v.atk.star(at, "gold", true)
				v.atk.dust(at, "pink", 22, 220.0, {"life": 0.9, "lift": -70.0, "g": 160.0})
				v.atk.dust(at, "white", 16, 200.0, {"life": 0.8, "lift": -110.0, "g": 420.0})
				v.atk.dust(at, "gold", 14, 160.0, {"life": 1.0, "lift": -60.0})
			v._texts.append({"pos": at - Vector2(0, TILE * 0.6), "text": D.UNITS[e.kind].name, "col": GOLD, "t": 0.0})
			v._shake = maxf(v._shake, 5.0)
			return true
	return false


## The block comes down on its tile.
func _slam(at: Vector2) -> void:
	v._shake = maxf(v._shake, 5.0)
	v.fx.ring(at + Vector2(0, 8 * T), PALE, TILE * 0.5, TILE * 1.3, 0.35, 3.0)
	if Rich.on:
		v.atk.dust(at + Vector2(0, 7 * T), "stone", 16, 190.0, {"life": 0.6, "g": 420.0, "lift": -90.0, "wide": 20.0})
		v.atk.dust(at + Vector2(0, 7 * T), "gold", 8, 150.0, {"life": 0.7, "g": 300.0, "lift": -110.0, "wide": 16.0})
		for s: float in [-1.0, 1.0]:
			v.atk.puffs(at + Vector2(s * 8 * T, 7 * T), 3, 90.0, {"dir": 0.0 if s > 0.0 else PI, "cone": 0.5, "life": 0.6})


## True when the zone is one of these units'.
func draw_zone(_ci: CanvasItem, _z: Dictionary) -> bool:
	return false


## Under every body, over them on the ground, and over the flyers.
func draw_floor(ci: CanvasItem) -> void:
	for b: Dictionary in v.sim.blocks:
		if not _leaps.has(b.cell):
			_block(ci, v.px(b.pos), Color.WHITE)
	for u: Dictionary in v.sim.units:
		if u.kind == "scapegoat" and u.id in v.selected:
			Pix.ring(ci, v.px(u.pos), D.stats(u.kind).passive.scapegoat.radius * TILE, Color(ROSE, 0.55))


func draw_over(ci: CanvasItem) -> void:
	for u: Dictionary in v.sim.units:
		if u.get("goat_t", -1) >= v.sim.tick:
			var goat: Dictionary = v.sim.find(u.goat)
			if not goat.is_empty() and goat.pos.distance_to(u.pos) <= D.stats("scapegoat").passive.scapegoat.radius:
				_thread(ci, u, goat)
		if u.kind == "hero_egg" and u.has("due"):
			_count(ci, u)
	for x: Dictionary in _plays:
		if Rich.on and Rich.has_fx(x.sheet):
			Rich.fx(ci, x.sheet, 0, int(x.t / x.life * Rich.fx_frames(x.sheet)), x.at, v.fx.base)


func draw_air(ci: CanvasItem) -> void:
	for b: Dictionary in v.sim.blocks:
		if _leaps.has(b.cell):
			var k: float = _leaps[b.cell] / LEAP
			var at: Vector2 = v.px((b.from as Vector2).lerp(b.pos, minf(1.0, k * 1.35)))
			Pix.oval(ci, at + Vector2(0, 5 * T), 7 * T, 3 * T, Color(0, 0, 0, 0.35))
			_block(ci, at - Vector2(0, sin(PI * pow(k, 0.8)) * TILE * 1.5), Color.WHITE)


## A wall block whose tile is centred on `at`.
func _block(ci: CanvasItem, at: Vector2, tint: Color) -> void:
	if not v.atk.view.has_point(at):
		return
	if Rich.on and Rich.has_fx("keystone_block"):
		Rich.fx(ci, "keystone_block", 0, int(_time * 4.0) % Rich.fx_frames("keystone_block"), at - Vector2(0, 4 * T), v.fx.base, false, tint)
		return
	var r := Rect2(at - Vector2(8, 14) * T, Vector2(16, 22) * T)
	Pix.box(ci, r, 1, GOLD * tint)
	Pix.box(ci, r.grow(-T), 0, PALE * tint)
	Pix.box(ci, Rect2(r.position + Vector2(T, 9 * T), Vector2(14, 12) * T), 0, PALE.darkened(0.25) * tint)


## The thread from an ally to the goat that bears its hits: faint, and lit while one runs down it.
func _thread(ci: CanvasItem, u: Dictionary, goat: Dictionary) -> void:
	var a: Vector2 = v.px(v._unit_drawn(u))
	var b: Vector2 = v.px(v._unit_drawn(goat)) - Vector2(2 * T, 7 * T)
	if not v.atk.view.has_point(a) and not v.atk.view.has_point(b):
		return
	var col := ROSE if u.id % 2 == 0 else SEA
	var mid := (a + b) * 0.5 + Vector2(0, (5.0 + 2.0 * sin(_time * 1.7 + u.id)) * T)
	var pts := PackedVector2Array()
	for i in 7:
		var k := i / 6.0
		pts.append(a.lerp(mid, k).lerp(mid.lerp(b, k), k))
	var lit: bool = _hits.has(u.id)
	Pix.polyline(ci, pts, Color(col, 0.85 if lit else 0.28))
	if lit:
		var k: float = clampf(_hits[u.id] / PULSE, 0.0, 1.0)
		var p := a.lerp(mid, k).lerp(mid.lerp(b, k), k)
		Pix.dot(ci, p, 4, Color(col, 0.6))
		Pix.dot(ci, p, 2, Color.WHITE)


## Over an egg: a stone for every wave it still has to live through, the next one beating.
func _count(ci: CanvasItem, u: Dictionary) -> void:
	var n: int = D.stats("hero_egg").passive.incubate.waves
	var left := Kit.waves_left(v.sim, u)
	var top: Vector2 = v.px(v._unit_drawn(u)) - Vector2(0, (12 + 4 + 8) * T)
	if not v.atk.view.has_point(top):
		return
	Pix.box(ci, Rect2(top - Vector2(n * 3 + 1, 4) * T, Vector2(n * 6 + 2, 8) * T), 1, DARK)
	for i in n:
		var c := top + Vector2((i - (n - 1) / 2.0) * 6 * T, 0)
		var on := i < left
		var beat: bool = i == left - 1 and fmod(_time * 1.6, 1.0) < 0.5
		for q: Array in [[Vector2(0, -1.5), Vector2(2, 1)], [Vector2(0, 0), Vector2(4, 2)], [Vector2(0, 1.5), Vector2(2, 1)]]:
			var size: Vector2 = q[1] * T
			ci.draw_rect(Rect2(Pix.snap(c + q[0] * T - size / 2.0), size), (Color.WHITE if beat else ROSE) if on else Color("6d5f6c"))


## Where the pointer would set a wall block: the tile, red where it may not go. True when `a` is that ability.
func aim(ci: CanvasItem, u: Dictionary, a: Dictionary, p: Vector2) -> bool:
	if a.get("name", "") != "wall_in":
		return false
	var c := Vector2i((u.pos + (p - u.pos).limit_length(a.reach)).floor())
	var ask := [c, v.sim.blocks.size(), v.sim.turrets.size()]
	if _asked.is_empty() or _asked[0] != ask:
		_asked = [ask, Kit.can_wall(v.sim, c)]
	var ok: bool = _asked[1]
	var col := Color(v.SELECT if ok else Ui.BAD, 0.9)
	var at: Vector2 = v.px(Vector2(c) + Vector2(0.5, 0.5))
	var wide := 1 if v.zoom >= 0.7 else ceili(1.0 / v.zoom)
	Pix.ring(ci, v.px(u.pos), a.reach * TILE, Color(col, 0.4), wide)
	_block(ci, at, Color(1, 1, 1, 0.65) if ok else Color(1.0, 0.35, 0.3, 0.55))
	var side := maxf(TILE, 16.0 / v.zoom)
	var cell := Rect2(at - Vector2.ONE * side * 0.5, Vector2.ONE * side)
	Pix.box_line(ci, cell, 1, col, wide)
	if not ok:
		Pix.line(ci, cell.position, cell.end, col, wide + 1)
		Pix.line(ci, Vector2(cell.end.x, cell.position.y), Vector2(cell.position.x, cell.end.y), col, wide + 1)
	return true


## Marks on one bug whose body is drawn at `c` (board px).
func on_bug(_ci: CanvasItem, _b: Dictionary, _c: Vector2) -> void:
	pass


## More chips for a unit's card: Card._fx(name, tip, good, left, strong) dictionaries.
func on_card(u: Dictionary) -> Array:
	var out: Array = []
	if u.kind == "hero_egg" and u.has("due"):
		var n := Kit.waves_left(v.sim, u)
		out.append(v.card._fx("Hatches", "A random hero hatches when this many more waves have been called.", 1, -1.0, "in %d wave%s" % [n, "" if n == 1 else "s"]))
	if u.get("goat_t", -1) >= v.sim.tick:
		out.append(v.card._fx("Spared", "A Scapegoat near it takes every hit in its place.", 1))
	return out
