extends RefCounted
## How what plants do to others looks: vines round enemies tied together, dew on its way to somebody, and poison, which drips from whoever
## has it, the more the thicker (sim/kit_plants_bonds.gd, sim/kit_plants_venom.gd). View only; view/kits.gd calls the hooks.

const Pix := preload("res://view/pix.gd")
const Rich := preload("res://view/rich.gd")
const D := preload("res://sim/squad_defs.gd")
const Venom := preload("res://sim/kit_plants_venom.gd")
const TILE := 48.0
const T := Pix.T
const FLIGHT := 0.25 # seconds a drop is under way
const DROPS := 8 # that run down somebody at most, one for every
const EACH := 4.0 # stacks
const MUCH := 30.0 # stacks that make somebody as green as can be
const GREEN := Color(0.6, 1.3, 0.45)
const RUN := 1.1 # seconds one takes
const GOO := [Color("1c4a22"), Color("4fb03e"), Color("b9f27a")]
const DARK := Color("17301c")
const KNOT := Color("b5532a")

var v: Node2D
var _time := 0.0
var _drops: Array = [] # {a, id, t}


func clear() -> void:
	_drops.clear()


func tick(dt: float) -> void:
	_time += dt
	for x: Dictionary in _drops:
		x.t += dt
		var u: Dictionary = v.sim.find(x.id)
		if x.t >= FLIGHT and u.has("face") and Rich.on:
			v.atk.dust(v.middle(u), "cyan", 10, 130.0, {"life": 0.4, "drag": 3.0})
	_drops = _drops.filter(func(x: Dictionary) -> bool: return x.t < FLIGHT)


## Whoever is poisoned turns green, the more the greener (Kits.tint; tint in rust/gd/src/paint.rs).
func tints(u: Dictionary) -> bool:
	return u.get("venom", 0.0) > 0.0


func tint(u: Dictionary) -> Color:
	return Color.WHITE.lerp(GREEN, 0.05 * minf(MUCH / 2.0, ceilf(u.venom / 2.0)))


func event(e: Dictionary) -> bool:
	match e.type:
		"dew":
			if "dragon_horn" in [e.kind, v.D.UNITS.get(e.kind, {}).get("like", "")]: # view/extras/dragons.gd
				return false
			var u: Dictionary = v.sim.find(e.id)
			_drops.append({"a": v.atk.unit_tip(u) if u.has("face") else v.px(e.pos), "id": e.bug, "t": 0.0})
			return true
		"venom":
			# All of it leaves him at once, the more the wider.
			var at: Vector2 = v.px(e.pos)
			var k: float = minf(1.0, e.n / MUCH)
			v.fx.ring(at, GOO[2], 6.0, TILE * lerpf(0.5, 1.7, k), 0.3, 3.0)
			if Rich.on:
				v.atk._bile_splash(at, TILE * lerpf(0.4, 1.2, k))
				v.atk._spore_burst(at, TILE * lerpf(0.4, 1.3, k), 8 + int(26.0 * k))
				v.atk.dust(at, "leaf", 8 + int(24.0 * k), lerpf(160.0, 340.0, k), {"life": 0.6, "drag": 2.0, "g": 200.0, "lift": -80.0})
			return true
		"seeds":
			if Rich.on:
				for to: Vector2 in e.to:
					var way: Vector2 = v.px(to) - v.px(e.pos)
					v.atk.dust(v.px(e.pos), "leaf", 7, 40.0 + way.length() * 2.0, {"dir": way.angle(), "cone": 0.3, "life": 0.45, "lift": -40.0, "g": 120.0})
			return true
		"cast":
			if e.ability == "tangle":
				if Rich.on:
					v.atk.dust(v.px(e.pos), "leaf", 24, 240.0, {"life": 0.6, "drag": 3.0})
				return true
	return false


func draw_zone(_ci: CanvasItem, _z: Dictionary) -> bool:
	return false


func draw_floor(_ci: CanvasItem) -> void:
	pass


## Those round the tied go from each to the nearest.
func draw_over(ci: CanvasItem) -> void:
	var tied := {} # who tied them -> those so far
	for u: Dictionary in v.sim.units:
		if not u.has("knot") or u.knot_to < v.sim.tick - 1:
			continue
		var before: Array = tied.get_or_add(u.knot, [])
		var near := {}
		for o: Dictionary in before:
			if near.is_empty() or o.pos.distance_squared_to(u.pos) < near.pos.distance_squared_to(u.pos):
				near = o
		if not near.is_empty():
			_vine(ci, v.middle(near), v.middle(u), u.id)
		before.append(u)
	for u: Dictionary in v.sim.units:
		if u.get("venom", 0.0) > 0.0 and v._on_screen(u):
			_drip(ci, u)


## Drops run down somebody who is poisoned, each in a place of its own.
func _drip(ci: CanvasItem, u: Dictionary) -> void:
	var c: Vector2 = v.middle(u)
	var d: Vector2 = v._unit_dims(u)
	for i in clampi(ceili(u.venom / EACH), 1, DROPS):
		var way := _time / RUN + fmod(u.id * 0.37 + i * 0.618, 1.0)
		var k := fmod(way, 1.0)
		var x := fmod((floorf(way) + i * 3.0 + u.id) * 0.618, 1.0) - 0.5
		var at := c + Vector2(x * d.x * 0.7, lerpf(-0.3, 0.45, k * k) * d.y)
		var big := 3 if k < 0.85 else 2
		Pix.dot(ci, at - Vector2(0, 2 * T), big - 1, GOO[0])
		Pix.dot(ci, at, big + 1, GOO[0])
		Pix.dot(ci, at, big, GOO[1])
		Pix.dot(ci, at - Vector2(T, T) * 0.5, 1, GOO[2])


func draw_air(ci: CanvasItem) -> void:
	for x: Dictionary in _drops:
		var u: Dictionary = v.sim.find(x.id)
		if u.has("face") and Rich.has_fx("dew_bond"):
			var b: Vector2 = v.middle(u)
			Rich.fx_dir(ci, "dew_bond", "dew", int(_time * 16.0) % 3, (x.a as Vector2).lerp(b, x.t / FLIGHT), (b - x.a).angle(), v.fx.base)


func on_card(u: Dictionary) -> Array:
	var Card: GDScript = v.card.get_script()
	var out: Array = []
	if u.get("venom", 0.0) > 0.0:
		var n := maxi(1, roundi(u.venom))
		out.append(Card._fx("Poisoned", "Loses %s health per second until healed. Ignores armor and shields." % Card.Words.num(n * Venom.BITE), -1, -1.0, str(n)))
	if u.has("knot") and u.knot_to >= v.sim.tick - 1:
		out.append(Card._fx("Tangled", "Takes part of the damage dealt to those it is linked with.", -1))
	return out


## Slack, with a leaf every so often and now and then a bloom.
func _vine(ci: CanvasItem, a: Vector2, b: Vector2, id: int) -> void:
	if not (v.atk.view.has_point(a) or v.atk.view.has_point(b)):
		return
	var far := a.distance_to(b)
	var side := (b - a).orthogonal().normalized() * minf(TILE * 0.3, far * 0.14)
	var n := maxi(4, int(far / 5.0))
	var pts := PackedVector2Array()
	for i in n + 1:
		var s := float(i) / n
		pts.append(a.lerp(b, s) + side * sin(s * TAU * maxf(1.0, roundf(far / 70.0)) + id * 2.0) * sin(s * PI))
	Pix.polyline(ci, pts, DARK, 3)
	Pix.polyline(ci, pts, KNOT, 1)
	for i in range(3, n - 2, 5):
		var leaf := pts[i] + side.normalized() * (1.0 if i % 2 else -1.0) * 2 * T
		Pix.dot(ci, leaf, 2, Color("e08a4a"))
