extends RefCounted
## What the rules of the enemies' factions look like on the board (sim/kit_camps.gd): ice that climbs up whoever they have hit and shuts round
## him, the curse that flies from a dead one to his killer and hangs over him, a bubble round each of the deep, and flames on whoever is alight.
## All of it is on the units, nothing on the land. View only; view/kits.gd calls the hooks.

const Pix := preload("res://view/pix.gd")
const Rich := preload("res://view/rich.gd")
const TILE := 48.0
const T := Pix.T
const FLIGHT := 0.35 # seconds a curse is under way
const ICE := [Color("5b87ad"), Color("a6d8f6"), Color("eefaff")]
const CURSE := [Color("20132c"), Color("6d3f8f"), Color("c79bea")]
const WATER := [Color("2f7d8c"), Color("8fd6dc"), Color("eafcf8")]
const FLAME := [Color("b8321e"), Color("f08a2c"), Color("ffe07a")]

var v: Node2D
var _time := 0.0
var _curses: Array = [] # {a, id, t}
var _ice := {} # stand-in's id -> seconds he is frozen for still
var _leaps: Array = [] # {a, b, t}: fire on its way to the next


func clear() -> void:
	_curses.clear()
	_ice.clear()
	_leaps.clear()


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
				v.atk.dust(v.px(b.pos), "cyan", 10, 150.0, {"life": 0.4, "g": 300.0})
	for x: Dictionary in _leaps:
		x.t += dt
	_leaps = _leaps.filter(func(x: Dictionary) -> bool: return x.t < FLIGHT)


func tints(_u: Dictionary) -> bool:
	return false


func tint(_u: Dictionary) -> Color:
	return Color.WHITE


func event(e: Dictionary) -> bool:
	match e.type:
		"freeze":
			_ice[e.bug] = e.time
			v.fx.ring(v.px(e.pos), ICE[1], 6.0, TILE * 0.8, 0.3, 3.0)
			return true
		"curse":
			_curses.append({"a": v.px(e.pos), "id": e.id, "t": 0.0})
			return true
		"pop":
			var at: Vector2 = v.px(e.pos)
			var b: Dictionary = v.sim.find(e.bug)
			var r: float = TILE * 0.4 if b.is_empty() else _round(v._bug_dims(b))
			v.fx.ring(at, WATER[1], r, r * 1.35, 0.18, 2.0)
			if Rich.on:
				v.atk.dust(at, "cyan", 6, 120.0, {"life": 0.3, "g": 380.0, "lift": -60.0})
			return true
		"renew":
			v.fx.ring(v.px(e.pos), WATER[2], TILE, TILE * 6.0, 0.5, 4.0)
			return true
		"kindle":
			_leaps.append({"a": v.px(e.pos), "b": v.px(e.to), "t": 0.0})
			return true
	return false


func draw_zone(_ci: CanvasItem, _z: Dictionary) -> bool:
	return false


func draw_floor(_ci: CanvasItem) -> void:
	pass


## How wide a bubble round somebody of this size is.
static func _round(d: Vector2) -> float:
	return maxf(d.x, d.y) * 0.46


## A thin film with a gleam at the top left, breathing a little.
func _film(ci: CanvasItem, u: Dictionary) -> void:
	var c: Vector2 = v.middle(u)
	var r := _round(v._unit_dims(u)) + sin(_time * 2.4 + u.id) * 0.6 * T
	Pix.ring(ci, c, r, Color(WATER[1], 0.5))
	for i in 3:
		var a := -2.5 + i * 0.22
		Pix.dot(ci, c + Vector2(cos(a), sin(a)) * (r - 3 * T), 2 if i == 1 else 1, Color(WATER[2], 0.85))


## Flames that lick up from whoever is alight.
func _burning(ci: CanvasItem, u: Dictionary) -> void:
	var c: Vector2 = v.middle(u)
	var d: Vector2 = v._unit_dims(u)
	for i in clampi(int(d.x / T / 4.0), 4, 9):
		var k := fmod(_time * 1.9 + i * 0.618 + u.id * 0.37, 1.0)
		var at := c + Vector2((fmod(i * 0.618 + u.id * 0.21, 1.0) - 0.5) * d.x * 0.75, d.y * lerpf(0.36, -0.42, k))
		var big := 4 if k < 0.35 else 3 if k < 0.7 else 2
		Pix.dot(ci, at, big, FLAME[0])
		Pix.dot(ci, at + Vector2(0, T * 0.5), big - 1, FLAME[1])
		if k < 0.6:
			Pix.dot(ci, at + Vector2(0, T), 1, FLAME[2])


func draw_over(ci: CanvasItem) -> void:
	for u: Dictionary in v.special():
		if u.hp > 0.0 and v._on_screen(u):
			if u.get("alight", 0.0) > 0.0:
				_burning(ci, u)
			if u.get("film", false):
				_film(ci, u)
		var cold: float = u.get("frost", 0.0)
		var dark: int = u.get("curse", 0)
		if (cold <= 0.0 and dark <= 0) or u.hp <= 0.0 or not v._on_screen(u):
			continue
		var c: Vector2 = v.middle(u)
		var d: Vector2 = v._unit_dims(u)
		for i in ceili(cold): # from the feet up
			var at := c + Vector2((fmod(i * 0.618 + u.id * 0.37, 1.0) - 0.5) * d.x * 0.7, d.y * (0.42 - 0.05 * i))
			Pix.dot(ci, at, 3, ICE[0])
			Pix.dot(ci, at, 2, ICE[1])
			Pix.dot(ci, at - Vector2(T, T) * 0.5, 1, ICE[2])
		for i in mini(dark, 5): # one wisp for every two over his head
			if i * 2 >= dark:
				break
			var a: float = _time * 1.7 + i * TAU / 5.0 + u.id
			var at := c + Vector2(cos(a) * d.x * 0.32, -d.y * 0.48 + sin(a) * 3.0 * T)
			Pix.dot(ci, at, 4, CURSE[0])
			Pix.dot(ci, at, 2, CURSE[1])
			Pix.dot(ci, at - Vector2(0, T), 1, CURSE[2])


## Ice shut round one of theirs.
func on_bug(ci: CanvasItem, b: Dictionary, c: Vector2) -> void:
	if not _ice.has(b.id) or b.stun <= 0.0:
		return
	var sheet := "stasis_l" if v._bug_dims(b).x > 20 * T else "stasis_s"
	if Rich.has_fx(sheet):
		Rich.fx(ci, sheet, 0, clampi(int(_ice[b.id] * 20.0), 0, 2) if _ice[b.id] < 0.15 else 3 + int(_time * 3.0 + b.id) % 3, c, v.fx.base)


func draw_air(ci: CanvasItem) -> void:
	for x: Dictionary in _leaps:
		var k: float = x.t / FLIGHT
		for i in 3:
			var at := (x.a as Vector2).lerp(x.b, maxf(0.0, k - i * 0.08)) - Vector2(0, sin(k * PI) * TILE * 0.4)
			Pix.dot(ci, at, 4 - i, FLAME[0])
			Pix.dot(ci, at, 2, FLAME[2 - mini(i, 1)])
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
	if u.get("film", false):
		out.append(Card._fx("Bubble", "Takes the next hit whole.", 1))
	if u.get("alight", 0.0) > 0.0 and foes.has("ignite"):
		out.append(Card._fx("Burning", "Takes %s damage per second." % Card.Words.num(foes.ignite.dps), -1, u.alight))
	if u.get("curse", 0) > 0 and foes.has("curse"):
		var less := "-%s%%" % Card.Words.num(foes.curse.less * u.curse * 100.0)
		out.append(Card._fx("Cursed", "%s damage for the rest of the fight." % less, -1, -1.0, less))
	if u.get("frost", 0.0) > 0.0 and foes.has("frost"):
		var less := "-%s%%" % Card.Words.num(roundf(foes.frost.less * u.frost * 100.0))
		out.append(Card._fx("Frost", "%s attack speed. Freezes at %d hits." % [less, foes.frost.most], -1, -1.0, str(ceili(u.frost))))
	return out
