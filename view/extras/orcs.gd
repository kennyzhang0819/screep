extends RefCounted
## The orcs of the forest, on the board: the camp cries out, and whoever is wild has paint and eyes that burn. View only; view/kits.gd calls the hooks.

const Pix := preload("res://view/pix.gd")
const Rich := preload("res://view/rich.gd")
const Flair := preload("res://view/flair.gd")
const TILE := 48.0
const RED := Color("d0412c")
const CRY := 0.18 # seconds into the clip at which the heads are back

var v: Node2D
var _time := 0.0
var _cries: Array = [] # {id, t}: whose cry is about to be heard


func clear() -> void:
	_cries.clear()


## Seconds one is wild for still.
static func wild(u: Dictionary) -> float:
	return u.get("wild", 0.0)


static func _flame(kind: String) -> String:
	return Flair.LOOK.get(kind, {}).get("wild", "")


func tick(dt: float) -> void:
	_time += dt
	if not Rich.on:
		return
	for c: Dictionary in _cries:
		c.t -= dt
		if c.t <= 0.0:
			_heard(c.id)
	_cries = _cries.filter(func(c: Dictionary) -> bool: return c.t > 0.0)
	var room: float = minf(1.0, v.atk._room())
	for u: Dictionary in v.special():
		if wild(u) > 0.0 and _flame(u.kind) != "" and v._on_screen(u) and randf() < 2.2 * dt * room:
			v.atk.dust(eye(u), "fire", 1, 26.0, {"life": 0.5, "lift": -60.0, "s": 1})


func _heard(id: int) -> void:
	var u: Dictionary = v.sim.find(id)
	if u.is_empty() or u.hp <= 0.0 or not v._on_screen(u):
		return
	var at: Vector2 = eye(u)
	v.atk.dust(at, "red", 2, 90.0, {"life": 0.35, "lift": -60.0, "g": 120.0})
	if _flame(u.kind) == "big": # his is the one that is heard over the field
		v.fx.ring(at, RED, 8.0, TILE * 2.6, 0.35, 2.0)
		v._shake = maxf(v._shake, 3.0)


## Where its eye is as it is drawn now, in board units.
func eye(u: Dictionary) -> Vector2:
	var k: Array = v.clip_of(u)
	var off := Rich.eye(u.kind, k[0], k[1], u.face)
	return v.px(v._unit_drawn(u)) + (off if off != Vector2.INF else Vector2.ZERO)


func event(e: Dictionary) -> bool:
	if e.type != "cry":
		return false
	var who: Array = e.ids if e.has("ids") else v.sim.units.filter(func(u: Dictionary) -> bool: return u.hp > 0.0).map(func(u: Dictionary) -> int: return u.id)
	for id: int in who:
		var u: Dictionary = v.sim.find(id)
		if not u.is_empty() and _flame(u.kind) != "" and v.anim.play(id, u.kind, "call"):
			_cries.append({"id": id, "t": CRY})
	return true


func draw_over(ci: CanvasItem) -> void:
	if not Rich.has_fx("wild"):
		return
	for u: Dictionary in v.special():
		var left := wild(u)
		if left <= 0.0 or u.hp <= 0.0 or _flame(u.kind) == "" or not v._on_screen(u):
			continue
		if left < 0.6 and fmod(left, 0.2) < 0.1: # it gutters before it goes out
			continue
		Rich.fx(ci, "wild", Rich.fx_row("wild", _flame(u.kind)), posmod(int(_time * 12.0) + int(u.id), 6), eye(u), v.fx.base, Rich.left(u.face))


func draw_zone(_ci: CanvasItem, _z: Dictionary) -> bool:
	return false


func draw_floor(_ci: CanvasItem) -> void:
	pass


func draw_air(_ci: CanvasItem) -> void:
	pass


func on_card(_u: Dictionary) -> Array:
	return []
