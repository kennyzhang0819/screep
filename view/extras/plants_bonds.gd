extends RefCounted
## How the plants of sim/kit_plants_bonds.gd look beyond their sprites and attacks: the vines between those who share what they take, those
## round enemies tied together, and dew on its way to somebody. View only; view/kits.gd calls the hooks.

const Pix := preload("res://view/pix.gd")
const Rich := preload("res://view/rich.gd")
const D := preload("res://sim/squad_defs.gd")
const TILE := 48.0
const T := Pix.T
const FLIGHT := 0.25 # seconds a drop is under way
const DARK := Color("17301c")
const BINE := Color("4d8a3c")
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


func event(e: Dictionary) -> bool:
	match e.type:
		"dew":
			var u: Dictionary = v.sim.find(e.id)
			_drops.append({"a": v.atk.unit_tip(u) if u.has("face") else v.px(e.pos), "id": e.bug, "t": 0.0})
			return true
		"cast":
			if e.ability == "tangle":
				if Rich.on:
					v.atk.dust(v.px(e.pos), "leaf", 24, 240.0, {"life": 0.6, "drag": 3.0})
				return true
	return false


func draw_zone(_ci: CanvasItem, _z: Dictionary) -> bool:
	return false


## Vines over the floor, from a Bindweed to each it looks after.
func draw_floor(ci: CanvasItem) -> void:
	for u: Dictionary in v.sim.units:
		if u.has("bond") and u.bond_to >= v.sim.tick - 1 and u.bond != u.id:
			var by: Dictionary = v.sim.find(u.bond)
			if by.has("face"):
				_vine(ci, _feet(by), _feet(u), u.id, BINE, false)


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
			_vine(ci, v.middle(near), v.middle(u), u.id, KNOT, true)
		before.append(u)


func draw_air(ci: CanvasItem) -> void:
	for x: Dictionary in _drops:
		var u: Dictionary = v.sim.find(x.id)
		if u.has("face") and Rich.has_fx("dew_bond"):
			var b: Vector2 = v.middle(u)
			Rich.fx_dir(ci, "dew_bond", "dew", int(_time * 16.0) % 3, (x.a as Vector2).lerp(b, x.t / FLIGHT), (b - x.a).angle(), v.fx.base)


func on_card(u: Dictionary) -> Array:
	var Card: GDScript = v.card.get_script()
	var out: Array = []
	if u.has("bond") and u.bond_to >= v.sim.tick - 1:
		out.append(Card._fx("Bound", "Allies near the Bindweed share the damage it takes.", 1))
	if u.has("knot") and u.knot_to >= v.sim.tick - 1:
		out.append(Card._fx("Tangled", "Takes part of the damage dealt to those it is linked with.", -1))
	return out


func _feet(u: Dictionary) -> Vector2:
	return v.stands(u) + Vector2(0, v._unit_dims(u).y * 0.5 - 2 * T)


## Slack, with a leaf every so often and now and then a bloom.
func _vine(ci: CanvasItem, a: Vector2, b: Vector2, id: int, col: Color, taut: bool) -> void:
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
	Pix.polyline(ci, pts, col, 1)
	for i in range(3, n - 2, 5):
		var leaf := pts[i] + side.normalized() * (1.0 if i % 2 else -1.0) * 2 * T
		Pix.dot(ci, leaf, 2, Color("e08a4a") if taut else Color("86c25a"))
