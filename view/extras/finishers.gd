extends RefCounted
## Who is lifted by an aura for the whole army (`aura` with `army`), and by whom: a colour for each sort, worn as a chevron by
## everybody it lifts and as a crest and a slow pulse by who gives it. View only; view/kits.gd calls the hooks.

const Pix := preload("res://view/pix.gd")
const Rich := preload("res://view/rich.gd")
const D := preload("res://sim/squad_defs.gd")
const TILE := 48.0
const T := Pix.T
const PULSE := 2.4 # seconds from one pulse to the next
const COLOURS := {"air": Color("76c4ff"), "light": Color("ffd45e"), "plants": Color("f58bb4"), "melee": Color("ff9d5c"), "guns": Color("ff5f38")}
const OTHER := Color("fff0c8")
const INK := Color(0.16, 0.12, 0.14)

var v: Node2D
var _time := 0.0
var _givers := {} # id -> whom it lifts, as they were in the last frame
var _who := {} # id -> itself


func clear() -> void:
	_givers.clear()


func tick(dt: float) -> void:
	_time += dt
	_givers.clear()
	_who.clear()
	for u: Dictionary in v.sim.units:
		var a := _gives(u)
		if not a.is_empty():
			_givers[u.id] = a["for"]
			_who[u.id] = u


func _gives(u: Dictionary) -> Dictionary:
	var p: Dictionary = v.sim.ustats(u).get("passive", {})
	if p.has("battery") and u.hp > 0.0: # it is for guns, not for units
		return {"for": "guns"}
	var a: Dictionary = p.get("aura", {})
	return a if a.get("army", false) and a.has("for") and u.hp > 0.0 else {}


## Whether somebody lifts this one: his chevron tells it, so no icon over his head has to.
func lifts(u: Dictionary) -> bool:
	return _givers.keys().any(func(id: int) -> bool: return id != u.id and v.sim.lifts(_who[id], _givers[id], u))


## When one falls, all it lifted lose their mark at once: a ring falls in on it, and a few sparks go out at each of them.
func event(e: Dictionary) -> bool:
	if e.type == "down" and _givers.has(e.id):
		var col: Color = COLOURS.get(_givers[e.id], OTHER)
		v.fx.ring(v.px(e.pos), col, TILE * 4.0, 8.0, 0.5, 4.0)
		if Rich.on and not _givers.keys().any(func(id: int) -> bool: return id != e.id and _givers[id] == _givers[e.id]):
			for u: Dictionary in v.sim.units:
				if u.id != e.id and v.sim.lifts(_who[e.id], _givers[e.id], u) and v.atk._seen(v.px(u.pos)):
					v.atk.dust(v.px(v._unit_drawn(u)), "smoke", 2, 50.0, {"life": 0.4})
	return false


func draw_zone(_ci: CanvasItem, _z: Dictionary) -> bool:
	return false


func draw_floor(ci: CanvasItem) -> void:
	for u: Dictionary in v.sim.units:
		if not _givers.has(u.id):
			continue
		var col: Color = COLOURS.get(_givers[u.id], OTHER)
		var c: Vector2 = v.stands(u) + Vector2(0, v._unit_dims(u).y * 0.5 - 3 * T)
		var k := fmod(_time, PULSE) / PULSE
		Pix.ring(ci, c, v._unit_dims(u).x * 0.55, Color(col, 0.8), 2, 0.45)
		Pix.ring(ci, c, lerpf(v._unit_dims(u).x * 0.55, TILE * 3.0, k), Color(col, 0.5 * (1.0 - k)), 2, 0.45)


func draw_over(_ci: CanvasItem) -> void:
	pass


func draw_air(ci: CanvasItem) -> void:
	if _givers.is_empty() or not v.kits.marks():
		return
	for u: Dictionary in v.sim.units:
		if u.hp <= 0.0 or not v._on_screen(u):
			continue
		var d: Vector2 = v._unit_dims(u)
		var top: Vector2 = v.px(v._unit_drawn(u)) - Vector2(0, d.y * 0.5 + 2 * T + Rich.head(u.kind)) # where its bars are
		var side := maxf(10 * T, d.x * 0.7) * 0.5 + 4 * T
		if _givers.has(u.id):
			var col: Color = COLOURS.get(_givers[u.id], OTHER)
			for i in 3:
				_chevron(ci, top - Vector2(0, (13 + i * 4) * T), 5, col)
			continue
		for id: int in _givers:
			if v.sim.lifts(_who[id], _givers[id], u):
				_chevron(ci, top - Vector2(side, 2 * T), 2, COLOURS.get(_givers[id], OTHER))
				break
	if "guns" in _givers.values():
		for t: Dictionary in v.sim.turrets:
			if t.get("haste", 0.0) > 0.0 and v.atk._seen(v.px(t.pos)) and v.kits.gun_height(t) <= 0.0:
				_chevron(ci, v.px(t.pos) - Vector2(13, 6) * T, 3, COLOURS.guns)


static var _drawn := {} # n -> the stroke in white with its outline, tinted as it is drawn: one picture for each body


## An upward stroke, `n` art pixels to each side of its point.
func _chevron(ci: CanvasItem, at: Vector2, n: int, col: Color) -> void:
	if not _drawn.has(n):
		var img := Image.create_empty(n * 2 + 3, n + 4, false, Image.FORMAT_RGBA8)
		for pass_by in 2:
			for x in range(-n, n + 1):
				if pass_by == 0:
					img.fill_rect(Rect2i(x + n, absi(x), 3, 4), INK)
				else:
					img.fill_rect(Rect2i(x + n + 1, absi(x) + 1, 1, 2), Color.WHITE)
		_drawn[n] = ImageTexture.create_from_image(img)
	var size: Vector2 = _drawn[n].get_size() * T
	ci.draw_texture_rect(_drawn[n], Rect2(Pix.snap(at - Vector2(n + 1, 1) * T), size), false, Color(col, v._bar_seen))


func on_card(_u: Dictionary) -> Array:
	return [] # what it gives is a chip of its own already
