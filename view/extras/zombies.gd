extends RefCounted
## The dead of the autumn land, on the board: who `returns` falls on his back, lies there and gets up again. He lies there as a husk of his side
## (sim/kit_bosses.gd). View only; view/kits.gd calls the hooks.

const D := preload("res://sim/squad_defs.gd")
const Pix := preload("res://view/pix.gd")
const Rich := preload("res://view/rich.gd")
const TILE := 48.0
const T := Pix.T
const FALL := 0.3 # seconds he takes to go down
const RISE := 0.7 # and to get up, the last of those he lies there
const STIRS := 1.2 # seconds before that from which on the earth about him moves
const PALE := Color(0.62, 0.66, 0.62)

var v: Node2D


static func returns(kind: String) -> bool:
	return D.UNITS.has(kind) and D.stats(kind).get("passive", {}).has("returns")


func clear() -> void:
	pass


func _lying() -> Array:
	if not Rich.on or not "m" in v or v.m == null or not "husks" in v.m:
		return []
	return v.m.husks.filter(func(h: Dictionary) -> bool: return returns(h.kind) and h.has("hp") and v.atk.view.has_point(v.px(h.pos)))


func tick(dt: float) -> void:
	var room: float = minf(1.0, v.atk._room())
	for h: Dictionary in _lying():
		if h.t < STIRS and randf() < 9.0 * dt * room:
			v.atk.dust(v.px(h.pos) + Vector2(randf_range(-0.5, 0.5) * Rich.dims(h.kind).x, 8 * T), "earth", 2, 80.0, {"life": 0.45, "lift": -70.0, "g": 260.0, "s": 1})


func event(e: Dictionary) -> bool:
	if not Rich.on or not e.get("kind") is String or not returns(e.kind):
		return false
	match e.type:
		"down":
			if not _lying().any(func(h: Dictionary) -> bool: return h.kind == e.kind and h.pos.distance_squared_to(e.pos) < 0.25 and h.time - h.t < 0.2):
				return false
			v.atk.dust(v.px(e.pos), "rot", 7, 130.0, {"life": 0.5, "g": 340.0, "lift": -70.0})
			v.atk.puffs(v.px(e.pos) + Vector2(0, 10 * T), 2, 60.0, {"col": "earth", "small": true, "wide": 14.0, "life": 0.5})
			return true
		"join":
			return v.sim.find(e.id).has("relit") # no light from above
		"relit":
			v.atk.puffs(v.px(e.pos) + Vector2(0, 8 * T), 3, 70.0, {"col": "earth", "small": true, "wide": 16.0, "life": 0.5})
			return true
	return false


## How far over he is, from standing (0) to flat on his back (1): `left` seconds until he stands, `lain` since he fell.
static func over(lain: float, left: float) -> float:
	return minf(pow(minf(1.0, lain / FALL), 2.0), smoothstep(0.0, 1.0, minf(1.0, left / RISE)))


## On the ground while he lies there, but over everybody while he falls and gets up, or nobody would see it in a crowd.
func _draw(ci: CanvasItem, flat: bool) -> void:
	for h: Dictionary in _lying():
		var k := over(h.time - h.t, h.t)
		if (k >= 1.0) != flat:
			continue
		var back := 1.0 if Rich.left(h.face) else -1.0
		var d := Rich.dims(h.kind)
		var foot: Vector2 = v.px(h.pos) - Vector2(0, v.rise(h)) + Vector2(0, d.y * 0.5)
		# He turns about his feet, which slide, so that the middle of him lies where he fell.
		var at := Pix.snap(foot + Vector2(-back * d.y * 0.4, -d.x * 0.2) * k)
		if flat:
			Pix.oval(ci, foot + Vector2(0, -2 * T), d.y * 0.42, 4 * T, Color(0, 0, 0, 0.3))
		ci.draw_set_transform_matrix(v.fx.base * Transform2D(back * k * PI / 2.0, at))
		Rich.draw(ci, h.kind, "idle", 0, Vector2(0, -d.y * 0.5), Rich.left(h.face), v.fx.base, Color.WHITE.lerp(PALE, k))
		ci.draw_set_transform_matrix(v.fx.base)


func draw_floor(ci: CanvasItem) -> void:
	_draw(ci, true)


func draw_over(ci: CanvasItem) -> void:
	_draw(ci, false)


func draw_zone(_ci: CanvasItem, _z: Dictionary) -> bool:
	return false


func draw_air(_ci: CanvasItem) -> void:
	pass


func on_card(_u: Dictionary) -> Array:
	return []
