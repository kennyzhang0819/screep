extends RefCounted
## How the units of sim/kit_plants_heroes.gd look beyond their sprites and attacks. View only: it reads the sim through
## `v` (the squad view) and never writes to it. view/kits.gd calls the hooks.

const Pix := preload("res://view/pix.gd")
const Rich := preload("res://view/rich.gd")
const D := preload("res://sim/squad_defs.gd")
const Kit := preload("res://sim/kit_plants_heroes.gd")
const TILE := 48.0
const T := Pix.T
const OPEN := 0.55 # seconds a bud takes to open by the lotus
const LASH := 0.7 # seconds the stolen life takes to reach its new owner
const PEARL := Color("d9cdec")
const TIGER := Color("f97f22")
const SAP := Color("ffb92e")
const WINE := Color("cf2c40")
const BUDS := 6 # a bud's last frame, shut

var v: Node2D
var _time := 0.0
var _opening: Array = [] # {id, t}: called units whose buds open
var _lives: Array = [] # {id (the lord), a (board px), t}
var _courts := {} # lord id -> his court when last looked at


func clear() -> void:
	_opening.clear()
	_lives.clear()
	_courts.clear()


func tick(dt: float) -> void:
	_time += dt
	for l: Array in [_opening, _lives]:
		for x: Dictionary in l:
			x.t += dt
	_opening = _opening.filter(func(x: Dictionary) -> bool: return x.t < OPEN)
	_lives = _lives.filter(func(x: Dictionary) -> bool: return x.t < LASH)
	if not Rich.on:
		return
	var room: float = minf(1.0, v.atk._room())
	for z: Dictionary in v.sim.zones:
		var c: Vector2 = v.px(z.pos)
		var r: float = float(z.get("radius", 0.0)) * TILE
		if z.kind == "discord" and v.atk._seen(c) and randf() < 26.0 * dt * room:
			var a := randf() * TAU
			v.atk._part("dust", c + Vector2.from_angle(a) * r * randf_range(0.3, 1.0), Vector2.from_angle(a + 1.9) * 60.0, 0.8, {"drag": 0.6, "rot": Rich.fx_row("dust", "orange" if randf() < 0.7 else "gold"), "s": 0})
		elif z.kind == "recall" and v.atk._seen(c) and randf() < 50.0 * dt * room:
			var a := randf() * TAU
			v.atk._part("dust", c + Vector2.from_angle(a) * r, -Vector2.from_angle(a) * 110.0, 0.5, {"drag": 0.4, "rot": Rich.fx_row("dust", "white" if randf() < 0.6 else "purple"), "s": 0})
	for t: Dictionary in v.sim.turrets:
		if t.get("haste", 0.0) > 0.0 and not t.has("hasty") and randf() < 5.0 * dt * room and v.atk._seen(v.px(t.pos)):
			v.atk.dust(v.px(t.pos) + Vector2(0, 12), "gold", 1, 12.0, {"life": 0.7, "lift": -60.0, "wide": 16.0})
	for u: Dictionary in v.special():
		if u.has("court") and u.kind != "glaive_fern":
			if u.court > _courts.get(u.id, 0):
				v.atk.dust(v.px(u.pos) + Vector2(0, 40), "red", 6, 80.0, {"life": 0.5, "lift": -60.0, "wide": 30.0})
			_courts[u.id] = u.court


## True when the look of this event is done here.
func event(e: Dictionary) -> bool:
	match e.type:
		"cast":
			if e.ability == "recall":
				v.fx.ring(v.px(e.pos), PEARL, TILE, _reach(e.kind), 0.4, 3.0)
				if Rich.on:
					v.atk._fxs("column", v.px(e.from), 0.6, {"name": "gold", "s": 6.0})
					v.atk.star(v.px(e.from) - Vector2(0, 14 * T), "gold", true)
				return true
			if e.ability == "discord":
				var from: Vector2 = v.px(e.from) - Vector2(0, 8 * T)
				v.fx.ring(v.px(e.pos), TIGER, 8.0, _reach(e.kind), 0.35, 3.0)
				if Rich.on:
					v.atk.dust(v.px(e.pos), "orange", 30, 260.0, {"life": 0.7, "drag": 3.0})
					for i in 14:
						var k := i / 14.0
						v.atk.dust(from.lerp(v.px(e.pos), k) - Vector2(0, sin(k * PI) * TILE * 0.8), "orange" if i % 3 else "gold", 1, 30.0, {"life": 0.5, "delay": i * 0.012})
				return true
		"recall":
			for id: int in e.ids:
				_opening.append({"id": id, "t": 0.0})
			for p: Vector2 in e.from:
				_petals(v.px(p), 9)
			v.fx.ring(v.px(e.at), PEARL, 12.0, TILE * 3.0, 0.5, 3.0)
			if Rich.on:
				v.atk.star(v.px(e.at) - Vector2(0, 14 * T), "gold", true)
				_petals(v.px(e.at), 24)
			return true
		"usurp":
			_lives.append({"id": e.id, "a": v.px(e.from), "t": 0.0})
			var at: Vector2 = v.px(e.pos)
			v.fx.ring(at, WINE, 12.0, TILE * 1.6, 0.45, 4.0)
			if Rich.on:
				v.atk._fxs("pop", at, 0.35, {"name": "red"})
				v.atk.dust(at, "red", 26, 220.0, {"life": 0.8, "drag": 2.6, "lift": -40.0})
				v.atk.dust(v.px(e.from), "red", 16, 140.0, {"life": 0.7, "g": 260.0, "lift": -90.0})
				v._shake = maxf(v._shake, 4.0)
			return true
	return false


static func _reach(kind: String) -> float:
	return float(D.stats(kind).ability.radius) * TILE


func _petals(at: Vector2, n: int) -> void:
	if Rich.on:
		v.atk.dust(at, "white", n, 150.0, {"life": 0.8, "g": 90.0, "lift": -60.0, "drag": 2.2})
		v.atk.dust(at, "purple", n / 3, 120.0, {"life": 0.7, "g": 90.0, "lift": -50.0, "drag": 2.2})


## True when the zone is one of these units'.
func draw_zone(ci: CanvasItem, z: Dictionary) -> bool:
	var c: Vector2 = v.px(z.pos)
	match z.kind:
		"recall":
			var r: float = z.radius * TILE
			var k := clampf(1.0 - z.t / z.time, 0.0, 1.0)
			Pix.disc(ci, c, r, Color(PEARL, 0.1 + 0.12 * k))
			Pix.ring(ci, c, r, Color(PEARL, 0.9), 2)
			for i in 14:
				# The rim's petals fold inward as time runs out.
				var a := i * TAU / 14.0 + k * 0.5
				Pix.tri(ci, c + Vector2.from_angle(a) * r, a + PI, 11 * T, (6 + 26 * k) * T, Color(PEARL, 0.45))
		"discord":
			var r: float = z.radius * TILE
			var k := minf(1.0, z.t * 2.0)
			Pix.disc(ci, c, r, Color(0.55, 0.16, 0.04, 0.3 * k))
			Pix.ring(ci, c, r, Color(TIGER, 0.85 * k))
			for i in 3:
				Pix.arc(ci, c, r * (0.35 + 0.22 * i), _time * (2.6 - 0.5 * i) + i * 2.1, 2.4, Color(TIGER, 0.5 * k), 2)
		"tend":
			pass
		_:
			return false
	return true


## Under every body, over them on the ground, and over the flyers.
func draw_floor(ci: CanvasItem) -> void:
	for q: Array in _buds():
		_bud(ci, q, "far")
	for u: Dictionary in v.special():
		if u.has("court") and u.kind != "glaive_fern":
			_court(ci, u)


func draw_over(ci: CanvasItem) -> void:
	for t: Dictionary in v.sim.turrets:
		if t.get("haste", 0.0) > 0.0 and not t.has("hasty"): # one that a War Engine drives on has a look of its own (guns.gd)
			var c: Vector2 = v.px(t.pos)
			if Rich.has_fx("tended"):
				Rich.fx(ci, "tended", 0, posmod(int(_time * 12.0) + int(t.id), 8), c - Vector2(0, 3 * T), v.fx.base)
			else:
				Pix.ring(ci, c + Vector2(0, 5 * T), 11 * T, SAP, 1, 0.5)
	for z: Dictionary in v.sim.zones:
		if z.kind == "discord" and Rich.has_fx("mad_cloud"):
			var c: Vector2 = v.px(z.pos)
			var k := minf(1.0, z.t * 2.0)
			var n := int(z.radius * 5.0)
			for i in n:
				# Thick at its rim, thin where the biting is.
				var a := i * TAU / n + _time * 0.8
				var far: float = z.radius * TILE * (0.92 - 0.16 * (i % 3))
				Rich.fx(ci, "mad_cloud", i % 3, posmod(int(_time * 7.0) + i, 6), c + Vector2.from_angle(a) * far, v.fx.base, i % 2 == 0, Color(1, 1, 1, 0.6 * k))
	for b: Dictionary in v.sim.bugs:
		if b.get("mad", 0) > v.sim.tick:
			_swirl(ci, b)
	for x: Dictionary in _lives:
		_life(ci, x)


func draw_air(ci: CanvasItem) -> void:
	for q: Array in _buds():
		_bud(ci, q, "near")


## Every bud there is now: [unit, frame].
func _buds() -> Array:
	var out: Array = []
	for z: Dictionary in v.sim.zones:
		if z.kind == "recall":
			var u: Dictionary = v.sim.find(z.owner)
			for x: Dictionary in Kit.called(v.sim, z.owner, z.pos, z.radius) if not u.is_empty() else []:
				out.append([x, mini(BUDS, int((1.0 - z.t / z.time) * (BUDS + 2)))])
	for o: Dictionary in _opening:
		var x: Dictionary = v.sim.find(o.id)
		if x.has("rank"):
			out.append([x, BUDS - int(o.t / OPEN * (BUDS + 1))])
	return out


func _bud(ci: CanvasItem, q: Array, part: String) -> void:
	var d: Vector2 = v._unit_dims(q[0])
	var big: bool = d.x > 24 * T
	var sheet := "lotus_%s_%s" % ["l" if big else "s", part]
	var c: Vector2 = v.px(v._unit_drawn(q[0])) + Vector2(0, d.y * 0.5 - (15 if big else 9) * T)
	if Rich.has_fx(sheet):
		Rich.fx(ci, sheet, 0, clampi(q[1], 0, BUDS), c, v.fx.base)
	elif part == "near":
		Pix.ring(ci, c, d.x * 0.6, PEARL, 2)


## One bloom for each of his court on a ring round his feet, the nearest places first; the rest stay shut.
func _court(ci: CanvasItem, u: Dictionary) -> void:
	var c: Vector2 = v.stands(u) + Vector2(0, v._unit_dims(u).y * 0.5 - 2 * T)
	if not v.atk.view.has_point(c):
		return
	var n: int = int(v.sim.ustats(u).passive.court.max)
	Pix.ring(ci, c, 22 * T, Color(WINE, 0.25 + 0.05 * u.court), 1, 0.42)
	for i in n:
		var a := PI / 2.0 + (i + 1) / 2 * (TAU / n) * (1.0 if i % 2 else -1.0)
		var p := c + Vector2(cos(a) * 22.0, sin(a) * 9.0) * T
		if Rich.has_fx("court_bud"):
			Rich.fx(ci, "court_bud", 1 if i < u.court else 0, 0, p - Vector2(0, float(i < u.court) * T * roundf(0.5 + 0.5 * sin(_time * 3.0 + i))), v.fx.base)
		else:
			Pix.dot(ci, p, 3, WINE if i < u.court else Color("352d37"))


## A stolen life on its way: a thorned vine from the fallen to him, drawn in as it empties.
func _life(ci: CanvasItem, x: Dictionary) -> void:
	var u: Dictionary = v.sim.find(x.id)
	if u.is_empty():
		return
	var b: Vector2 = v.px(v._unit_drawn(u))
	var k: float = x.t / LASH
	var side: Vector2 = (b - x.a).orthogonal().normalized()
	var pts := PackedVector2Array()
	for i in 13:
		var s := lerpf(k * k, 1.0, i / 12.0)
		pts.append((x.a as Vector2).lerp(b, s) + side * sin(s * TAU + x.t * 9.0) * sin(s * PI) * TILE * 0.3)
	Pix.polyline(ci, pts, Color("22040f"), 5)
	Pix.polyline(ci, pts, WINE, 3)
	Pix.polyline(ci, pts, Color("ffb072"))
	for i in 4:
		Pix.dot(ci, pts[clampi(int(fmod(i / 4.0 + x.t * 2.2, 1.0) * 12.0), 0, 12)], 3, Color("ffc6a4"))
	if Rich.on:
		Rich.fx(ci, "star", Rich.fx_row("star", "red"), [1, 2, 3, 2][int(_time * 16.0) % 4], pts[0], v.fx.base)


## The madness turning over a zombie's head.
func _swirl(ci: CanvasItem, b: Dictionary) -> void:
	var top: Vector2 = v._middle(b, v._bug_air(b)) - Vector2(0, v._bug_dims(b).y * 0.5 + 7 * T)
	if not v.atk.view.has_point(top):
		return
	if Rich.has_fx("mad_swirl"):
		Rich.fx(ci, "mad_swirl", 0, posmod(int(_time * 14.0) + int(b.id), 8), top, v.fx.base, b.id % 2 == 0)
	else:
		Pix.ring(ci, top, 5 * T, TIGER, 1, 0.5)


## More chips for a unit's card: Card._fx(name, tip, good, left, strong) dictionaries.
func on_card(u: Dictionary) -> Array:
	var Card: GDScript = v.card.get_script()
	var p: Dictionary = D.stats(u.kind).get("passive", {})
	var out: Array = []
	if p.has("court") and u.has("court"):
		out.append(Card._fx("Court", "%d allies nearby: +%s damage. Max %d." % [u.court, Card._pct(u.court * p.court.step), int(p.court.max)], 1 if u.court > 0 else 0, -1.0, "%d/%d" % [u.court, int(p.court.max)]))
	if p.has("tend"):
		var n: int = v.sim.turrets.filter(func(t: Dictionary) -> bool: return t.get("room", -1) == u.room and t.get("haste", 0.0) > 0.0).size()
		out.append(Card._fx("Tending", "Turrets in his room: +%s attack speed." % Card._pct(p.tend.more), 1 if n > 0 else 0, -1.0, str(n)))
	return out
