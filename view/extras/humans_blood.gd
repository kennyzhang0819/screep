extends RefCounted
## How blood price looks (sim/kit_humans_blood.gd): drops off whoever pays, and one who has fallen and still stands, in his own steam.
## View only; view/kits.gd calls the hooks.

const Rich := preload("res://view/rich.gd")
const D := preload("res://sim/squad_defs.gd")
const DEAR := 60.0 # health that is much to pay at once

var v: Node2D


func clear() -> void:
	pass


func tick(dt: float) -> void:
	if not Rich.on:
		return
	for u: Dictionary in v.sim.units:
		if u.get("last_stand", -9) >= v.sim.tick and v._on_screen(u) and randf() < 40.0 * dt * minf(1.0, v.atk._room()):
			var wide: Vector2 = v._unit_dims(u)
			v.atk.dust(v.middle(u) + Vector2(randf_range(-0.4, 0.4) * wide.x, randf_range(-0.3, 0.3) * wide.y), "red" if randf() < 0.6 else "fire", 2, 90.0, {"life": 0.5, "lift": -110.0})


func event(e: Dictionary) -> bool:
	match e.type:
		"pay":
			var u: Dictionary = v.sim.find(e.id)
			if Rich.on and u.has("face") and v._on_screen(u):
				v.atk.dust(v.middle(u), "red", 3 + int(14.0 * minf(1.0, e.n / DEAR)), 110.0, {"life": 0.45, "g": 260.0, "lift": -60.0})
			return true
		"stand":
			var at: Vector2 = v.px(e.pos)
			if Rich.on:
				v.atk.dust(at, "red", 26, 260.0, {"life": 0.6, "drag": 2.0})
			return true
	return false


func draw_zone(_ci: CanvasItem, _z: Dictionary) -> bool:
	return false


func draw_floor(_ci: CanvasItem) -> void:
	pass


func draw_over(_ci: CanvasItem) -> void:
	pass


func draw_air(_ci: CanvasItem) -> void:
	pass


func on_card(u: Dictionary) -> Array:
	var left: float = (u.get("last_stand", -9) - v.sim.tick) * D.DT
	return [v.card._fx.call("Last Stand", "Cannot be hurt. Falls after that unless it is healed.", 1, left)] if left > 0.0 else []
