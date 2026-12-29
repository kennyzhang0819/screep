extends RefCounted
## How the later Humans look beyond their sprites and attacks: mines on the ground, and the plates that lie round buildings for as long as
## somebody shelters who stands there. View only; view/kits.gd calls the hooks.

const Pix := preload("res://view/pix.gd")
const Rich := preload("res://view/rich.gd")
const Ui := preload("res://view/ui.gd")
const D := preload("res://sim/squad_defs.gd")
const Fort := preload("res://sim/kit_humans_fort.gd")
const TILE := 48.0
const T := Pix.T
const LAID := 0.5 # seconds until all plates lie, from the building outwards

var v: Node2D
var _time := 0.0
var _plates := {} # cell -> how far it lies, 0 to 1


func clear() -> void:
	_plates.clear()


func tick(dt: float) -> void:
	_time += dt
	var now := {}
	var p := {}
	for u: Dictionary in v.special():
		p = D.stats(u.kind).get("passive", {}).get("shelter", p)
	if not p.is_empty():
		for at: Vector2 in Fort.buildings(v.sim):
			var c := Vector2i(at.floor())
			var r := ceili(p.radius)
			for y in range(-r, r + 1):
				for x in range(-r, r + 1):
					var q := c + Vector2i(x, y)
					if (Vector2(q) + Vector2(0.5, 0.5)).distance_to(at) <= p.radius and v.sim.walkable(q):
						now[q] = true
	for q: Vector2i in now:
		_plates[q] = minf(1.0, _plates.get(q, 0.0) + dt / LAID)
	for q: Vector2i in _plates.keys():
		if not now.has(q):
			_plates[q] -= dt / LAID
			if _plates[q] <= 0.0:
				_plates.erase(q)


func event(_e: Dictionary) -> bool:
	return false


func draw_zone(ci: CanvasItem, z: Dictionary) -> bool:
	if z.kind != "mine" or not Rich.on or not Rich.has_fx("mine_fort"):
		return false
	var c: Vector2 = v.px(z.pos)
	Rich.fx(ci, "mine_fort", 0, int(z.arm <= 0.0 and int(_time * 2.0 + z.pos.x) % 2 == 0), c, v.fx.base)
	return true


## Plates of the floor itself, a shade lighter, with a joint between them. They say nothing but where it is.
func draw_floor(ci: CanvasItem) -> void:
	for q: Vector2i in _plates:
		var k: float = _plates[q]
		var at: Vector2 = v.px(Vector2(q))
		var gap := T * (1.0 + 7.0 * (1.0 - k))
		ci.draw_rect(Rect2(at + Vector2.ONE * gap, Vector2.ONE * (TILE - gap - T)), Color(Ui.TEXT, 0.07 * k))
		ci.draw_rect(Rect2(at + Vector2(gap, gap), Vector2(TILE - gap - T, T)), Color(Ui.TEXT, 0.06 * k))


func draw_over(_ci: CanvasItem) -> void:
	pass


func draw_air(_ci: CanvasItem) -> void:
	pass


func on_card(_u: Dictionary) -> Array:
	return []
