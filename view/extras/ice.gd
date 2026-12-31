extends RefCounted
## The hunters from under the ice, on the board: ice that breaks and flies, what is left of a Lantern, and lamps that burn while they hold
## somebody or draw him in. View only; view/kits.gd calls the hooks.

const Pix := preload("res://view/pix.gd")
const Rich := preload("res://view/rich.gd")
const Flair := preload("res://view/flair.gd")
const Anim := preload("res://view/anim.gd")
const D := preload("res://sim/squad_defs.gd")
const Wild := preload("res://sim/kit_beasts_wild.gd")
const TILE := 48.0
const T := Pix.T
const FALLS := 520.0 # board units a second, each second
const BITS := 140 # at once
const LIES := 9.0 # seconds a broken Lantern is there
const FLOW := 0.8 # seconds a spark is on its way to the lamp
const SPARKS := 46.0 # a second

var v: Node2D
var _time := 0.0
var _bits: Array = [] # {p, v, z, vz, row, spin, t, life}
var _lands: Array = [] # {at, t}: arms that are still coming down
var _wrecks: Array = [] # {id, p, face, t}


func clear() -> void:
	_bits.clear()
	_lands.clear()
	_wrecks.clear()


static func _look(kind: String) -> Dictionary:
	return Flair.LOOK.get(kind, {})


## Ice breaks at `at` (board units): `n` pieces that fly `wide` board units, bounce once and lie for a moment.
func shatter(at: Vector2, n: int, wide: float) -> void:
	if not Rich.on or not Rich.has_fx("bits_ice"):
		return
	for i in mini(n, BITS - _bits.size()):
		var way := Vector2.from_angle(randf() * TAU)
		_bits.append({"p": at + way * Vector2(1.0, 0.5) * wide * randf_range(0.0, 0.35), "v": way * Vector2(1.0, 0.5) * wide * randf_range(0.7, 1.9), "z": randf_range(4.0, 14.0) + wide * randf_range(0.0, 0.5),
			"vz": randf_range(90.0, 230.0), "row": i % 3, "spin": randf_range(8.0, 16.0), "t": 0.0, "life": randf_range(0.7, 1.3)})
	v.atk.dust(at, "ice", n, wide * 3.4, {"life": 0.45, "g": 260.0, "lift": -60.0})
	v.atk.puffs(at, 1 + n / 5, wide * 1.2, {"col": "ice", "small": wide < TILE, "wide": wide * 0.35, "life": 0.6})


## Where its lamp is as it is drawn now.
func lamp(u: Dictionary) -> Vector2:
	var k: Array = v.clip_of(u)
	var off := Rich.eye(u.kind, k[0], k[1], u.face)
	return v.px(v._unit_drawn(u)) + (off if off != Vector2.INF else Vector2.ZERO)


## Those whose lamp has somebody on its thread.
func _holders() -> Array:
	var out: Array = []
	for z: Dictionary in v.sim.zones:
		if z.kind == "leash":
			var u: Dictionary = v.sim.find(z.owner)
			if u.has("face") and u.kind == "ice_lampling" and u.hp > 0.0 and v._on_screen(u):
				out.append(u)
	return out


func tick(dt: float) -> void:
	_time += dt
	for b: Dictionary in _bits:
		b.t += dt
		b.p += b.v * dt
		b.z += b.vz * dt
		b.vz -= FALLS * dt
		if b.z <= 0.0:
			b.z = 0.0
			b.vz = absf(b.vz) * 0.3 if absf(b.vz) > 60.0 else 0.0
			b.v *= 0.35
			b.spin *= 0.3
	_bits = _bits.filter(func(b: Dictionary) -> bool: return b.t < b.life)
	for l: Dictionary in _lands:
		l.t -= dt
		if l.t <= 0.0:
			shatter(l.at, 30, TILE * 2.0)
	_lands = _lands.filter(func(l: Dictionary) -> bool: return l.t > 0.0)
	for w: Dictionary in _wrecks:
		w.t += dt
	_wrecks = _wrecks.filter(func(w: Dictionary) -> bool: return w.t < LIES)
	if not Rich.on:
		return
	var room: float = minf(1.0, v.atk._room())
	for u: Dictionary in _holders():
		if not v.anim._shows.has(u.id):
			v.anim.play(u.id, u.kind, "call") # its lamp held out, for as long as it lasts
	for u: Dictionary in v.special():
		var pulls: Array = _look(u.kind).get("pulls", [])
		if pulls.is_empty() or u.hp <= 0.0 or not v._on_screen(u) or not Wild.drags(v.sim, u):
			continue
		var to := lamp(u)
		for i in int(SPARKS * dt * room + randf()):
			var from: Vector2 = v.px(u.pos) + Vector2.from_angle(randf() * TAU) * sqrt(randf_range(0.15, 1.0)) * float(D.stats(u.kind).passive.drags.radius) * TILE
			v.atk.dust(from, pulls[0] if randf() < 0.6 else pulls[1], 1, from.distance_to(to) / FLOW * 0.9, {"dir": (to - from).angle(), "cone": 0.1, "life": FLOW, "drag": 0.0})


func event(e: Dictionary) -> bool:
	if not Rich.on or not e.get("kind") is String:
		return false
	var L := _look(e.kind)
	if not L.has("breaks"):
		return false
	match e.type:
		"down":
			_gone(e, float(L.breaks))
			return true
		"cast":
			if e.ability == "quake":
				var lands: float = e.get("lands", Anim.LANDS)
				var at: Vector2 = v.px(e.pos)
				v.fx.ring(at, Color("ff7f56"), TILE * 4.0, 10.0, lands, 3.0) # the lamp draws all light to it
				var u: Dictionary = v.sim.find(e.id)
				if u.has("face"):
					v.atk.star(lamp(u), "fire", true)
					_lands.append({"at": v.px(v._unit_drawn(u)) + Rich.tip(e.kind, u.face), "t": lands})
		"strike":
			if L.has("stomp"):
				var u: Dictionary = v.sim.find(e.id)
				if u.has("face"):
					shatter(v.px(v._unit_drawn(u)) + Rich.tip(e.kind, e.dir), 16 if e.kind == "ice_hunter" else 5, TILE * float(L.stomp) * 0.6)
		"boom":
			shatter(v.px(e.pos), 9, e.radius * TILE * 0.7)
	return false


## One of them is dead: what was ice about it breaks, its light goes out.
func _gone(e: Dictionary, big: float) -> void:
	var at: Vector2 = v.px(e.pos)
	var body: Vector2 = at - Vector2(0, v.rise(e))
	shatter(body, 7 + int(big * 11.0), TILE * big)
	v.atk._fxs("pop", body, 0.26, {"name": "ice"})
	v.atk.dust(body, "pink", 5 + int(big * 6.0), 90.0, {"life": 0.8, "lift": -70.0, "wide": 8.0 * big})
	v.atk.dust(body, "fire", 3 + int(big * 3.0), 60.0, {"life": 0.9, "lift": -90.0, "wide": 6.0 * big})
	if big > 1.0:
		v.atk._quake(at + Vector2(0, TILE * 0.4), TILE * big * 0.9)
		v._shake = maxf(v._shake, 3.0 * big)
	if e.kind == "ice_lantern":
		_wrecks.append({"p": v.px(e.pos) - Vector2(0, v.rise(e)), "face": e.get("face", PI if v.sim.ahead.x < 0.0 else 0.0) if "ahead" in v.sim else 0.0, "t": 0.0})


func draw_floor(ci: CanvasItem) -> void:
	for w: Dictionary in _wrecks:
		Rich.draw(ci, "ice_lantern", "broken", 0, w.p, Rich.left(w.face), Transform2D.IDENTITY, Color(1, 1, 1, clampf((LIES - w.t) / 1.5, 0.0, 1.0)))


func draw_over(ci: CanvasItem) -> void:
	if Rich.has_fx("lamp_ice"):
		for u: Dictionary in _holders():
			Rich.fx(ci, "lamp_ice", 0, posmod(int(_time * 12.0) + int(u.id), 6), lamp(u), v.fx.base)


func draw_air(ci: CanvasItem) -> void:
	for b: Dictionary in _bits:
		if b.t > b.life - 0.25 and fmod(b.t, 0.1) < 0.05: # it is gone in flickers, never see-through
			continue
		Rich.fx(ci, "bits_ice", b.row, posmod(int(b.t * b.spin), 4), b.p - Vector2(0, b.z), v.fx.base)


func draw_zone(_ci: CanvasItem, _z: Dictionary) -> bool:
	return false


func on_card(_u: Dictionary) -> Array:
	return []
