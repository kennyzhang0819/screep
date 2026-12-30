extends RefCounted
## How the units of sim/kit_beasts_wild.gd look beyond their sprites and attacks: sand that runs to an Antlion, what a rat eats, and a leech on
## whomever it has taken over. View only; view/kits.gd calls the hooks.

const Pix := preload("res://view/pix.gd")
const Rich := preload("res://view/rich.gd")
const Flair := preload("res://view/flair.gd")
const D := preload("res://sim/squad_defs.gd")
const Wild := preload("res://sim/kit_beasts_wild.gd")
const TILE := 48.0
const T := Pix.T
const FLOW := 0.8 # seconds a grain of sand is on its way
const GRAINS := 70.0 # a second

var v: Node2D
var _time := 0.0


func clear() -> void:
	pass


func tick(dt: float) -> void:
	_time += dt
	if not Rich.on:
		return
	var room: float = minf(1.0, v.atk._room())
	for u: Dictionary in v.special():
		var p: Dictionary = D.stats(u.kind).get("passive", {}).get("drags", {})
		if p.is_empty() or Flair.LOOK.get(u.kind, {}).has("pulls") or not v._on_screen(u) or not Wild.drags(v.sim, u):
			continue
		# Sand runs over the floor to its jaws, from as far as it pulls.
		for i in int(GRAINS * dt * room + randf()):
			var off: Vector2 = Vector2.from_angle(randf() * TAU) * sqrt(randf_range(0.1, 1.0)) * p.radius * TILE
			v.atk.dust(v.px(u.pos) + off, "leather" if randf() < 0.7 else "gold", 1, off.length() / FLOW * 0.9, {"dir": (-off).angle(), "cone": 0.15, "life": FLOW, "drag": 0.0})


func event(e: Dictionary) -> bool:
	match e.type:
		"feast":
			if Rich.on:
				var from: Vector2 = v.px(e.pos)
				var to: Vector2 = v.px(e.to)
				v.atk.dust(from, "red", 5, 60.0 + from.distance_to(to), {"dir": (to - from).angle(), "cone": 0.7, "life": 0.4, "lift": -60.0, "g": 160.0})
			return true
		"laid":
			return _walker(v.sim.find(e.by))
		"join":
			return e.kind == "maggot"
	return false


## Whoever lays eggs on the way makes no show of it.
func _walker(u: Dictionary) -> bool:
	return u.has("rank") and D.stats(u.kind).get("passive", {}).get("lays", {}).get("walks", false)


func draw_zone(_ci: CanvasItem, _z: Dictionary) -> bool:
	return false


func draw_floor(_ci: CanvasItem) -> void:
	pass


## A leech sits on the head of whom it has taken.
func draw_over(ci: CanvasItem) -> void:
	for z: Dictionary in v.sim.zones:
		if z.kind != "leash" or not z.get("free", false) or not Rich.has("mind_leech"):
			continue
		var u: Dictionary = v.sim.find(z.target)
		if u.has("face"):
			Rich.draw(ci, "mind_leech", "idle", int(_time * 6.0) % 4, v.middle(u) - Vector2(0, v._unit_dims(u).y * 0.5 + 2 * T), Rich.left(u.face), v.fx.base)


func draw_air(_ci: CanvasItem) -> void:
	pass


func on_card(u: Dictionary) -> Array:
	var n: int = u.get("ate", 0)
	return [v.card._fx.call("Fed", "Has eaten %d of the dead: +%d%% damage." % [n, roundi(n * D.stats(u.kind).passive.feasts.dmg * 100.0)], 1, -1.0, str(n))] if n > 0 else []
