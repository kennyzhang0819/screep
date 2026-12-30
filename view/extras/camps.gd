extends RefCounted
## What the rules of the enemies' factions look like on the board (sim/kit_camps.gd): crystals that climb up whoever they have hit, ice that shuts round
## him, and the curse that flies from a dead one to his killer and hangs over him. All of it is on the units, nothing on the land; whoever burns
## is drawn by dragons.gd. View only; view/kits.gd calls the hooks.

const Pix := preload("res://view/pix.gd")
const Rich := preload("res://view/rich.gd")
const TILE := 48.0
const T := Pix.T
const FLIGHT := 0.35 # seconds a curse is under way
const SHUTS := 0.15 # seconds until ice has closed
const ICE := [Color("5b87ad"), Color("a6d8f6"), Color("eefaff")]
const CURSE := [Color("20132c"), Color("6d3f8f"), Color("c79bea")]
const WATER := [Color("2f7d8c"), Color("8fd6dc"), Color("eafcf8")]

var v: Node2D
var _time := 0.0
var _curses: Array = [] # {a, id, t}
var _whole := {} # the same -> for how long in all
var _ice := {} # stand-in's id -> seconds he is frozen for still


func clear() -> void:
	_curses.clear()
	_ice.clear()


func tick(dt: float) -> void:
	_time += dt
	for x: Dictionary in _curses:
		x.t += dt
	_curses = _curses.filter(func(x: Dictionary) -> bool: return x.t < FLIGHT)
	for id: int in _ice.keys():
		_ice[id] -= dt
		if _ice[id] <= 0.0:
			_ice.erase(id)
			var b: Dictionary = v.sim.find(id)
			if Rich.on and not b.is_empty():
				var big: float = v._unit_dims(b.body).x if b.has("body") else v._bug_dims(b).x
				v.kits.ice.shatter(v.px(b.pos), 8 + int(big / (8.0 * T)), big * 0.4)


func tints(_u: Dictionary) -> bool:
	return false


func tint(_u: Dictionary) -> Color:
	return Color.WHITE


func event(e: Dictionary) -> bool:
	match e.type:
		"freeze":
			_ice[e.bug] = e.time
			_whole[e.bug] = e.time
			v.fx.ring(v.px(e.pos), ICE[1], 6.0, TILE * 0.8, 0.3, 3.0)
			return true
		"curse":
			_curses.append({"a": v.px(e.pos), "id": e.id, "t": 0.0})
			return true
		"renew":
			v.fx.ring(v.px(e.pos), WATER[2], TILE, TILE * 6.0, 0.5, 4.0)
			return true
	return false


func draw_zone(_ci: CanvasItem, _z: Dictionary) -> bool:
	return false


func draw_floor(_ci: CanvasItem) -> void:
	pass


## The set of a sheet for a body so wide: _s, _m or _l.
static func _size(wide: float) -> String:
	return "_s" if wide <= 27.0 * T else "_m" if wide <= 58.0 * T else "_l"


## Where a sheet goes whose feet are at three quarters of its cells, for a body drawn at `c`.
static func _about(c: Vector2, d: Vector2, sheet: String) -> Vector2:
	return c + Vector2(0, d.y * 0.5 - T - Rich.fx_cell(sheet) * 0.25 * T)


## The shield of the deep is water round them: a thin film with a gleam, thicker the more of it is left.
func _film(ci: CanvasItem, u: Dictionary) -> void:
	var c: Vector2 = v.middle(u)
	var d: Vector2 = v._unit_dims(u)
	var k: float = u.bark / u.max_bark
	var r := maxf(d.x, d.y) * 0.46 + sin(_time * 2.4 + u.id) * 0.6 * T
	Pix.ring(ci, c, r, Color(WATER[1], 0.25 + 0.45 * k), 2 if k > 0.66 else 1)
	for i in 3:
		var a := -2.5 + i * 0.22
		Pix.dot(ci, c + Vector2(cos(a), sin(a)) * (r - 3 * T), 2 if i == 1 else 1, Color(WATER[2], 0.4 + 0.5 * k))


func draw_over(ci: CanvasItem) -> void:
	for u: Dictionary in v.special():
		if u.hp > 0.0 and u.bark > 0.0 and u.kind.begins_with("sea_") and v._on_screen(u):
			_film(ci, u)
		var cold: float = u.get("frost", 0.0)
		var dark: int = u.get("curse", 0)
		if (cold <= 0.0 and dark <= 0) or u.hp <= 0.0 or not v._on_screen(u):
			continue
		var c: Vector2 = v.middle(u)
		var d: Vector2 = v._unit_dims(u)
		if cold > 0.0 and Rich.has_fx("rime_s"): # crystals from the feet up, more with every second hit
			Rich.fx(ci, "rime" + _size(d.x), u.id % 3, clampi(ceili(cold / 2.0) - 1, 0, 4), _about(c, d, "rime" + _size(d.x)), v.fx.base, u.id % 2 == 0)
		for i in mini(dark, 5): # one wisp for every two over his head
			if i * 2 >= dark:
				break
			var a: float = _time * 1.7 + i * TAU / 5.0 + u.id
			var at := c + Vector2(cos(a) * d.x * 0.32, -d.y * 0.48 + sin(a) * 3.0 * T)
			Pix.dot(ci, at, 4, CURSE[0])
			Pix.dot(ci, at, 2, CURSE[1])
			Pix.dot(ci, at - Vector2(0, T), 1, CURSE[2])


## Whom on_bug() draws something on.
func gripped() -> Array:
	return _ice.keys()


## Ice shut round one of theirs whose body is drawn at `c`: it closes, light runs over it, it breaks (tick).
func on_bug(ci: CanvasItem, b: Dictionary, c: Vector2) -> void:
	if not _ice.has(b.id) or not b.has("body") or b.body.hp <= 0.0 or not Rich.has_fx("frozen_s"):
		return
	var d: Vector2 = v._unit_dims(b.body)
	var sheet := "frozen" + _size(d.x)
	var at := _about(c, d, sheet)
	var since: float = _whole[b.id] - _ice[b.id]
	if since > SHUTS * 0.66:
		Rich.fx(ci, sheet, 1, 0, at, v.fx.base, false, Color(1, 1, 1, 0.42))
	Rich.fx(ci, sheet, 0, int(since / SHUTS * 3.0) if since < SHUTS else 3 + int(_time * 2.5 + b.id) % 3, at, v.fx.base)


func draw_air(ci: CanvasItem) -> void:
	for x: Dictionary in _curses:
		var u: Dictionary = v.sim.find(x.id)
		if not u.has("face"):
			continue
		var k: float = x.t / FLIGHT
		for i in 4:
			var at := (x.a as Vector2).lerp(v.middle(u), maxf(0.0, k - i * 0.07)) - Vector2(0, sin(k * PI) * TILE * 0.5)
			Pix.dot(ci, at, 5 - i, CURSE[0])
			Pix.dot(ci, at, 3 - i / 2, CURSE[1] if i > 0 else CURSE[2])


func on_card(u: Dictionary) -> Array:
	var Card: GDScript = v.card.get_script()
	var foes: Dictionary = v.sim.rival.town.get("foes", {}).get("camp", {}) if "rival" in v.sim and v.sim.rival != null and "town" in v.sim.rival else {}
	var out: Array = []
	if u.get("wild", 0.0) > 0.0:
		out.append(Card._fx("War Cry", "Attacks and moves faster.", 1, u.wild))
	if u.get("ablaze", 0.0) > 0.0 and foes.has("ignite"):
		out.append(Card._fx("Burning", "Takes %s damage per second." % Card.Words.num(foes.ignite.dps), -1, u.ablaze))
	if u.get("curse", 0) > 0 and foes.has("curse"):
		var less := "-%s%%" % Card.Words.num(foes.curse.less * u.curse * 100.0)
		out.append(Card._fx("Cursed", "%s damage for the rest of the fight." % less, -1, -1.0, less))
	if u.get("frost", 0.0) > 0.0 and foes.has("frost"):
		var less := "-%s%%" % Card.Words.num(roundf(foes.frost.less * u.frost * 100.0))
		out.append(Card._fx("Frost", "%s attack speed. Freezes at %d hits." % [less, foes.frost.most], -1, -1.0, str(ceili(u.frost))))
	return out
