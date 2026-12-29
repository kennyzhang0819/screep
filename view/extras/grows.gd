extends RefCounted
## A plant that a Grave Bloom raises: petals fly up round it, on top of what view/flair.gd shows of any raising. View only; view/kits.gd
## calls the hooks. How far a unit has grown is told by the numbers of its card alone.

const Rich := preload("res://view/rich.gd")
const TILE := 48.0
const GHOST := Color("c9b2ff")
const SIZE := 0.25 # a unit twice as strong for what it has gained is 2 to the power of this as big

var v: Node2D


func clear() -> void:
	pass


func tick(_dt: float) -> void:
	pass


func event(e: Dictionary) -> bool:
	if e.type == "raise" and "town" in v.sim:
		var at: Vector2 = v.px(e.pos)
		v.fx.ring(at, GHOST, 6.0, TILE * 1.5, 0.5, 4.0)
		if Rich.on:
			v.atk.dust(at + Vector2(0, TILE * 0.3), "purple", 14, 130.0, {"life": 0.8, "lift": -120.0, "g": 120.0, "wide": TILE * 0.4})
			v.atk.dust(at + Vector2(0, TILE * 0.3), "pink", 10, 110.0, {"life": 0.9, "lift": -140.0, "g": 120.0, "wide": TILE * 0.4})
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
	return [v.card._fx("Risen", "Cannot be revived again.", 0)] if u.has("raised") else []
