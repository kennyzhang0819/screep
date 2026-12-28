extends RefCounted
## The guns that builders set down in a fight of rounds: one drops from above and lands hard, stands in a ring of its side's colour whose
## pips go out as its time does, glows while a War Engine drives it on, and folds up in smoke. View only; view/kits.gd calls the hooks.

const Pix := preload("res://view/pix.gd")
const Rich := preload("res://view/rich.gd")
const D := preload("res://sim/squad_defs.gd")
const TILE := 48.0
const T := Pix.T
const DROP := 0.2 # seconds one is in the air
const HIGH := 7.0 * TILE # where that begins
const SHOOK := 0.35 # seconds the ring flares after it has landed
const PIPS := 16
const LATE := 3.0 # seconds before its end in which the last pips blink
const INK := Color(0.09, 0.07, 0.08)
const HOT := Color(1.5, 1.06, 0.78) # how a gun is coloured that a War Engine drives on

var v: Node2D
var _time := 0.0
var _age := {} # id -> seconds since it was thrown
var _pips := PackedVector2Array() # round a ring one tile in radius, from the top clockwise


func _init() -> void:
	for i in PIPS:
		var a := i * TAU / PIPS - PI / 2.0
		_pips.append(Vector2(cos(a), sin(a) * 0.52))


func clear() -> void:
	_age.clear()


static func _is(x: Dictionary) -> bool:
	return x.has("owner") and D.TURRETS.has(x.kind)


## Only in rounds: elsewhere turrets are set down by hand.
func _on() -> bool:
	return "asleep" in v.sim


func tick(dt: float) -> void:
	_time += dt
	if not _on():
		return
	for t: Dictionary in v.sim.turrets:
		if not _age.has(t.id):
			continue
		var was: float = _age[t.id]
		_age[t.id] = was + dt
		if was < DROP and was + dt >= DROP:
			_lands(t)
		elif was > DROP + SHOOK:
			_age.erase(t.id)
	if not Rich.on:
		return
	var room: float = minf(1.0, v.atk._room())
	for t: Dictionary in v.sim.turrets:
		if t.get("haste", 0.0) > 0.0 and randf() < 7.0 * dt * room and v.atk._seen(v.px(t.pos)):
			v.atk.dust(v.px(t.pos) + Vector2(randf_range(-12, 12), 8), "fire", 1, 20.0, {"life": 0.5, "lift": -90.0, "s": 1})


func event(e: Dictionary) -> bool:
	if not _on() or not D.TURRETS.has(e.get("kind", "")):
		return false
	match e.type:
		"place":
			_age[e.id] = 0.0
			return true
		"gone":
			var at: Vector2 = v.px(e.pos)
			if not Rich.on:
				return false
			if e.expired:
				v.atk.puffs(at, 5, 60.0, {"col": "leather", "wide": 12.0, "life": 0.7})
				v.atk.dust(at, "steel", 6, 90.0, {"life": 0.5, "g": 340.0, "lift": -90.0})
			else:
				v.atk._burst(at, TILE * 0.6, "fire")
			return true
	return false


func _lands(t: Dictionary) -> void:
	var at: Vector2 = v.px(t.pos)
	var col: Color = v._health(1.0)
	v.fx.ring(at + Vector2(0, 6 * T), col, 8.0, TILE * 1.5, 0.32, 4.0)
	if not Rich.on or not v.atk._seen(at):
		return
	v._shake = maxf(v._shake, 2.5)
	v.atk.star(at + Vector2(0, 4 * T), "gold")
	v.atk.dust(at + Vector2(0, 6 * T), "stone", 12, 210.0, {"life": 0.5, "g": 420.0, "lift": -120.0, "wide": 14.0})
	v.atk.puffs(at + Vector2(0, 8 * T), 6, 130.0, {"col": "leather", "small": true, "wide": 18.0, "life": 0.5})


## How far above its place a gun is drawn, in board units.
func height(t: Dictionary) -> float:
	var k: float = _age.get(t.id, DROP) / DROP
	return HIGH * (1.0 - k) if k < 1.0 else 0.0


func heat(t: Dictionary) -> Color:
	return HOT if t.get("haste", 0.0) > 0.0 and _on() else Color.WHITE


func draw_zone(_ci: CanvasItem, _z: Dictionary) -> bool:
	return false


func draw_floor(ci: CanvasItem) -> void:
	if not _on():
		return
	var col: Color = v._health(1.0)
	for t: Dictionary in v.sim.turrets:
		if not _is(t) or not v.atk._seen(v.px(t.pos)):
			continue
		var c: Vector2 = v.px(t.pos) + Vector2(0, 5 * T)
		var age: float = _age.get(t.id, DROP + SHOOK)
		if age < DROP: # only its shadow, as it comes down
			Pix.oval(ci, c, lerpf(3.0, 11.0, age / DROP) * T, lerpf(1.5, 5.0, age / DROP) * T, Color(0, 0, 0, 0.5))
			continue
		var flare: float = clampf(1.0 - (age - DROP) / SHOOK, 0.0, 1.0)
		Pix.oval(ci, c, 13 * T, 7 * T, Color(INK, 0.55))
		Pix.oval(ci, c, 12 * T, 6 * T, Color(col, 0.16 + 0.5 * flare))
		var left: float = clampf(t.life / t.max_life, 0.0, 1.0) if t.get("max_life", 0.0) > 0.0 else 1.0
		var lit := ceili(left * PIPS)
		var dim: bool = t.life < LATE and int(_time * 7.0) % 2 == 0
		for i in PIPS: # those that are out first, from the top round to the right
			var on := i >= PIPS - lit
			Pix.dot(ci, c + _pips[i] * 13 * T, 2, Color(col if not dim else Color.WHITE, 1.0) if on else Color(INK, 0.9))


func draw_over(_ci: CanvasItem) -> void:
	pass


## The streak a gun comes down on.
func draw_air(ci: CanvasItem) -> void:
	if not _on() or _age.is_empty():
		return
	for t: Dictionary in v.sim.turrets:
		var up := height(t)
		if up > 0.0:
			var c: Vector2 = v.px(t.pos) - Vector2(0, up + 8 * T)
			for i in 3:
				Pix.line(ci, c + Vector2((i - 1) * 4 * T, 0), c + Vector2((i - 1) * 4 * T, -(26 - 8 * absi(i - 1)) * T), Color(v._health(1.0).lightened(0.35), 0.75), 2 if i == 1 else 1)


func on_card(_u: Dictionary) -> Array:
	return []
