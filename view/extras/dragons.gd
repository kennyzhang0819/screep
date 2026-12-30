extends RefCounted
## The dragons of the inferno, on the board: fire that sits on whoever they have lit (`ablaze`, seconds left), the pair of whom each gets the
## other up again, the nest that stays there broken, the Wyvern's cry and the barrier the Horned Drake stamps up. View only; view/kits.gd calls the hooks.

const Pix := preload("res://view/pix.gd")
const Rich := preload("res://view/rich.gd")
const Anim := preload("res://view/anim.gd")
const TILE := 48.0
const T := Pix.T
const FALL := 0.8 # seconds one of the pair takes to go down
const RISE := 0.9 # and to get up, the last of those it lies there
const FLIGHT := 0.22 # seconds a barrier is on its way
const LEAP := 0.36 # and a flame that goes over to the next: longer than the blast of who has died
const STOMP := 1.2 # seconds between two stamps of one Horned Drake
const CROWD := 14 # how many may burn before each has fewer flames
const HORN := [Color("6d5852"), Color("dac8a5"), Color("fffdf4")]

var v: Node2D
var _time := 0.0
var _gifts: Array = [] # {a, id, t}: barriers on their way
var _leaps: Array = [] # {a, b, t}
var _wrecks: Array = [] # {kind, p, face, t, clip}: what stays there
var _stamped := {} # Horned Drake's id -> when he last did
var _faces := {} # id -> the way one who will leave something looked


func clear() -> void:
	_time = 0.0
	for l: Array in [_gifts, _leaps, _wrecks]:
		l.clear()
	for d: Dictionary in [_stamped, _faces]:
		d.clear()


## Seconds one burns for still.
static func ablaze(u: Dictionary) -> float:
	return u.get("ablaze", 0.0)


func tick(dt: float) -> void:
	_time += dt
	for x: Dictionary in _gifts + _leaps + _wrecks:
		x.t += dt
	_gifts = _gifts.filter(func(x: Dictionary) -> bool: return x.t < FLIGHT or not _given(x))
	_leaps = _leaps.filter(func(x: Dictionary) -> bool: return x.t < LEAP or not _caught(x))
	if not Rich.on:
		return
	for u: Dictionary in v.sim.units:
		if u.kind in ["dragon_nest", "dragon_near", "dragon_far"]:
			_faces[u.id] = u.face
	var room: float = minf(1.0, v.atk._room())
	for h: Dictionary in v.m.husks if "m" in v and v.m != null and "husks" in v.m else []:
		if h.has("twin"):
			_call_back(h, dt * room)


## The one who stands calls the other back: embers run over the ground to who lies there, the more the nearer the time.
func _call_back(h: Dictionary, dt: float) -> void:
	var k: float = 1.0 - h.t / h.time
	if h.time - h.t < FALL:
		return
	for u: Dictionary in v.sim.units:
		if u.kind == h.twin and u.hp > 0.0:
			var a: Vector2 = v.px(u.pos) + Vector2(0, 8 * T)
			var b: Vector2 = v.px(h.pos) + Vector2(0, 8 * T)
			if randf() < (8.0 + 26.0 * k) * dt:
				var way := b - a
				v.atk.dust(a.lerp(b, randf() * 0.35), "fire", 1, way.length() * 1.5, {"dir": way.angle(), "cone": 0.12, "life": 0.6, "lift": -14.0, "drag": 0.4, "s": 1})
			break
	if randf() < (4.0 + 22.0 * k) * dt:
		v.atk.dust(v.px(h.pos) + Vector2(randf_range(-1.2, 1.2) * TILE, randf_range(-6, 10) * T), "fire", 1, 24.0, {"life": 0.7, "lift": -80.0 * (0.4 + k), "s": 1})


## The next one flares up. Always true: it is done.
func _caught(x: Dictionary) -> bool:
	if Rich.on:
		v.atk.dust(x.b, "fire", 7, 110.0, {"life": 0.45, "lift": -70.0, "s": 1})
	return true


## Where the shield of a barrier shuts round him. Always true: it is done.
func _given(x: Dictionary) -> bool:
	var u: Dictionary = v.sim.find(x.id)
	if not u.is_empty() and Rich.on:
		var at: Vector2 = v.middle(u)
		v.fx.ring(at, HORN[1], v._unit_dims(u).x * 0.75, v._unit_dims(u).x * 0.45, 0.22, 2.0)
		v.atk.star(at, "gold")
	return true


func event(e: Dictionary) -> bool:
	if not Rich.on:
		return false
	match e.type:
		"dew":
			if e.kind != "dragon_horn":
				return false
			var u: Dictionary = v.sim.find(e.id)
			_gifts.append({"a": v.middle(u) if u.has("face") else v.px(e.pos), "id": e.bug, "t": 0.0})
			if u.has("face") and _time - _stamped.get(e.id, -9.0) > STOMP and u.wind <= 0.0 and v.anim.calm(e.id):
				_stamped[e.id] = _time
				v.anim.play(e.id, e.kind, "cast")
			return true
		"ignite_leap":
			_leaps.append({"a": v.px(e.pos), "b": v.px(e.to), "t": 0.0})
			return true
		"down":
			if e.kind == "dragon_nest":
				_wrecks.append({"kind": e.kind, "p": v.px(e.pos), "face": _faces.get(e.id, 0.0), "t": 0.0, "clip": "broke"})
				v.atk._quake(v.px(e.pos) + Vector2(0, TILE * 0.4), TILE * 1.4)
				v.atk.puffs(v.px(e.pos), 10, 150.0, {"col": "leather", "wide": 34.0, "life": 0.9})
				v.atk.dust(v.px(e.pos), "stone", 26, 270.0, {"life": 0.8, "g": 440.0, "lift": -170.0, "wide": 34.0})
				v.atk.dust(v.px(e.pos), "white", 12, 210.0, {"life": 0.8, "g": 460.0, "lift": -160.0, "wide": 20.0})
				v.atk.dust(v.px(e.pos), "fire", 14, 170.0, {"life": 0.7, "lift": -60.0, "wide": 24.0})
				v._shake = maxf(v._shake, 5.0)
				return true
			if Rich.has(e.kind) and Rich.count(e.kind, "fall") > 0:
				_wrecks.append({"kind": e.kind, "p": v.px(e.pos), "face": _faces.get(e.id, 0.0), "t": 0.0, "clip": "fall"})
				return true
		"join":
			return Rich.has(e.kind) and Rich.count(e.kind, "rise") > 0 # no light from above: `relit` comes with it
		"relit":
			if Rich.has(e.kind) and Rich.count(e.kind, "rise") > 0: # the embers have told it
				v.atk.dust(v.px(e.pos) + Vector2(0, 8 * T), "fire", 26, 240.0, {"life": 0.8, "lift": -90.0, "g": 120.0, "wide": 40.0})
				v.atk.puffs(v.px(e.pos) + Vector2(0, 14 * T), 8, 130.0, {"col": "leather", "wide": 50.0, "life": 0.7})
				v._shake = maxf(v._shake, 4.0)
				return true
		"cast":
			if e.kind == "dragon_wyvern" and e.ability == "fear":
				_cry(e)
				return true
	return false


## Rings that leave its mouth one after another and open over all who hear it.
func _cry(e: Dictionary) -> void:
	var u: Dictionary = v.sim.find(e.id)
	var at: Vector2 = v.px(v._unit_drawn(u)) if u.has("face") else v.px(e.pos)
	var ahead := Vector2(-1.0 if Rich.left(u.get("face", 0.0)) else 1.0, 0.0)
	var r: float = float(v.D.spell(v.D.stats(e.kind), e.ability).radius) * TILE
	var many: int = v.sim.units.filter(func(x: Dictionary) -> bool: return x.kind == e.kind).size()
	for i in 3 if many < 4 else 1: # a flock cries as one
		v.fx.ring(at + ahead * 26 * T, HORN[1], 6.0, r * (0.5 + 0.2 * i), Anim.LANDS + 0.16 + i * 0.1, 2.0 if many < 4 else 1.0)
	v.atk.dust(at + ahead * 28 * T, "fire", 10, 260.0, {"dir": ahead.angle(), "cone": 0.9, "life": 0.5, "delay": Anim.LANDS})
	v._shake = maxf(v._shake, 4.0)


# --- what lies there ---

## Its frame while it goes down, lies and gets up: `left` seconds until it stands, `lain` since it fell.
static func lying(kind: String, lain: float, left: float) -> Array:
	var up := Rich.count(kind, "rise")
	if left < RISE and up > 0:
		return ["rise", mini(up - 1, int((1.0 - left / RISE) * up))]
	var n := Rich.count(kind, "fall")
	return ["fall", mini(n - 1, int(lain / FALL * n))]


## One of the pair, who gets up again when the clock over him is full.
static func draw_husk(view: Node2D, h: Dictionary) -> void:
	var at: Vector2 = Pix.snap(view.px(h.pos) - Vector2(0, view.rise(h)))
	var k := lying(h.kind, h.time - h.t, h.t)
	var d := Rich.dims(h.kind)
	Pix.oval(view, at + Vector2(0, d.y * 0.5 - T), d.x * 0.62, 6 * T, Color(0, 0, 0, 0.3))
	Rich.draw(view, h.kind, k[0], k[1], at, Rich.left(h.face))
	if h.time - h.t > FALL:
		view._hp_bar(at - Vector2(0, d.y * 0.18), d.x * 0.6, 1.0 - h.t / h.time, view.AMBER)


func _risen(w: Dictionary) -> bool:
	return "m" in v and v.m != null and "husks" in v.m and v.m.husks.any(func(h: Dictionary) -> bool: return h.kind == w.kind and h.has("twin")) or v.sim.units.any(func(u: Dictionary) -> bool: return u.kind == w.kind and u.hp > 0.0)


func draw_floor(ci: CanvasItem) -> void:
	for w: Dictionary in _wrecks:
		if w.clip == "fall" and _risen(w):
			continue
		var at: Vector2 = Pix.snap(w.p - Vector2(0, v.rise({"kind": w.kind})))
		if not v.atk.view.has_point(at):
			continue
		var d := Rich.dims(w.kind)
		Pix.oval(ci, at + Vector2(0, d.y * 0.5 - T), d.x * 0.62, 6 * T, Color(0, 0, 0, 0.3))
		var n := Rich.count(w.kind, w.clip)
		Rich.draw(ci, w.kind, w.clip, mini(n - 1, int(w.t / FALL * n)), at, Rich.left(w.face))


func draw_zone(_ci: CanvasItem, _z: Dictionary) -> bool:
	return false


# --- fire on a body ---

## Tongues at its feet, and on a bigger one at its shoulders too; in a crowd one for each.
func draw_over(ci: CanvasItem) -> void:
	for h: Dictionary in v.m.husks if "m" in v and v.m != null and "husks" in v.m else []:
		if Rich.on and Rich.has(h.kind) and Rich.count(h.kind, "fall") > 0 and v.atk.view.has_point(v.px(h.pos)):
			draw_husk(v, h)
	_flames(ci, false)


func _flames(ci: CanvasItem, air: bool) -> void:
	if not Rich.has_fx("ablaze"):
		return
	var lit: Array = v.special().filter(func(u: Dictionary) -> bool: return ablaze(u) > 0.0 and u.hp > 0.0 and (v.kits.high(u) > 0.0) == air and v._on_screen(u))
	var few := lit.size() <= CROWD
	for u: Dictionary in lit:
		var left := ablaze(u)
		var c: Vector2 = v.middle(u)
		var d: Vector2 = v._unit_dims(u)
		var big := d.x > 30 * T
		var spots: Array = [Vector2(-0.24, 0.47), Vector2(0.2, 0.5)] if few else [Vector2(0.05, 0.48)]
		if big and not few:
			spots = [Vector2(0.0, 0.49)] if lit.size() > CROWD * 3 else [Vector2(-0.2, 0.47), Vector2(0.22, 0.5)]
		elif big:
			spots = [Vector2(-0.3, 0.46), Vector2(0.02, 0.5), Vector2(0.3, 0.46), Vector2(-0.12, 0.02)]
		elif few:
			spots.append(Vector2(-0.14, 0.05))
		if not few and not big and (int(u.id) + int(_time * 1.5)) % 2 == 0: # it goes round among the small ones
			continue
		for i in spots.size():
			if left < 0.5 and i >= ceili(spots.size() * left / 0.5): # they go out one by one
				continue
			var at := Pix.snap(c + (spots[i] as Vector2) * d)
			var row := Rich.fx_row("ablaze", "big" if big and i % 2 == 0 else "small")
			Rich.fx(ci, "ablaze", row, posmod(int(_time * 11.0) + int(u.id) * 3 + i * 3, 8), at - Vector2(0, Rich.fx_cell("ablaze") * T * 0.5), v.fx.base, (int(u.id) + i) % 2 == 0)


func draw_air(ci: CanvasItem) -> void:
	_flames(ci, true)
	for x: Dictionary in _gifts:
		var u: Dictionary = v.sim.find(x.id)
		if u.is_empty():
			continue
		var k: float = x.t / FLIGHT
		for i in 4:
			var at := (x.a as Vector2).lerp(v.middle(u), maxf(0.0, k - i * 0.08)) - Vector2(0, sin(k * PI) * TILE * 0.6)
			Pix.dot(ci, at, 5 - i, HORN[0])
			Pix.dot(ci, at, 3 - i / 2, HORN[2] if i == 0 else HORN[1])
	for x: Dictionary in _leaps if Rich.has_fx("ablaze") else []:
		for i in [2, 1, 0]:
			var k: float = x.t / LEAP - i * 0.12
			if k >= 0.0:
				var at := (x.a as Vector2).lerp(x.b, k) - Vector2(0, sin(k * PI) * TILE * 0.7)
				Rich.fx(ci, "ablaze", Rich.fx_row("ablaze", "big" if i == 0 else "small"), posmod(int(_time * 16.0) + i * 3, 8), at - Vector2(0, 5 * T), v.fx.base, x.b.x < x.a.x)


func on_card(_u: Dictionary) -> Array:
	return []
