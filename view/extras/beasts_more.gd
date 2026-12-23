extends RefCounted
## How the units of sim/kit_beasts_more.gd look beyond their sprites and attacks. View only: it reads the sim through
## `v` (the squad view) and never writes to it. view/kits.gd calls the hooks.

const Pix := preload("res://view/pix.gd")
const Rich := preload("res://view/rich.gd")
const D := preload("res://sim/squad_defs.gd")
const TILE := 48.0
const T := Pix.T
const SWING := 0.2 # seconds a lash is out: as long as the blow in its picture has none
const SCAR := 0.45 # and that its track stays on the floor
const SHELL := 1.4 # as in the kit
const BRANDS := [Color("ffcf4a"), Color("ff5a47"), Color("fff3d8"), Color("ff9d5c")] # a Tunnel Worm's colour, the same on both mouths
const MURK := Color("20161b")

var v: Node2D
var _time := 0.0
var _swings: Array = [] # {u (id), dir, reach (board px), half, side, t}
var _spent := {} # ids of wasps that burst this frame: they do not also fall


func clear() -> void:
	_swings.clear()
	_spent.clear()


func tick(dt: float) -> void:
	_time += dt
	for s: Dictionary in _swings:
		s.t += dt
	_swings = _swings.filter(func(s: Dictionary) -> bool: return s.t < SCAR)
	_spent.clear()
	if not Rich.on:
		return
	var room: float = minf(1.0, v.atk._room())
	for u: Dictionary in v.sim.units:
		if u.kind == "dart_wasp" and u.order.type == "attack" and randf() < 60.0 * dt * room:
			v.atk.dust(v.px(v._unit_drawn(u)) - Vector2.from_angle(u.face) * 8 * T, "gold", 1, 30.0, {"life": 0.35})
		elif u.kind == "brood_egg" and _warmth(u) > 0.5 and randf() < 14.0 * dt * room:
			v.atk.dust(v.px(u.pos) - Vector2(0, 4 * T), "gold", 1, 60.0, {"life": 0.4, "lift": -50.0, "g": 160.0, "wide": 14.0})
	for z: Dictionary in v.sim.zones:
		if z.kind == "murk" and randf() < 22.0 * dt * room:
			v.atk.dust(v.px(z.pos) + Vector2.from_angle(randf() * TAU) * z.radius * TILE * sqrt(randf()) * Vector2(1.0, 0.8), "smoke" if randf() < 0.8 else "orange", 1, 12.0, {"life": 1.0, "lift": -34.0, "drag": 0.6})


## True when the look of this event is done here.
func event(e: Dictionary) -> bool:
	var at: Vector2 = v.px(e.pos) if e.has("pos") else Vector2.ZERO
	match e.type:
		"strike":
			if e.kind != "whip_worm" or not e.has("reach"):
				return false
			var side: float = -1.0 if Rich.left(e.dir) else 1.0
			_swings.append({"u": e.id, "p": v.px(v.sim.find(e.id).get("pos", e.pos)), "dir": e.dir, "reach": e.reach * TILE, "half": e.half, "side": side, "t": 0.0})
			if Rich.on:
				for i in 9:
					var a: float = e.dir + side * lerpf(-e.half, e.half, i / 8.0)
					v.atk.dust(_swings[-1].p + Vector2.from_angle(a) * e.reach * TILE * 0.94 + Vector2(0, 8), "leather" if i % 3 else "stone", 2, 140.0, {"dir": a, "cone": 1.4, "life": 0.5, "g": 360.0, "lift": -90.0, "delay": 0.05 + i * 0.014})
				v.atk.star(at, "white", true)
			v._shake = maxf(v._shake, 1.5)
			return true
		"dive":
			if Rich.on:
				v.atk.star(v.px(v._unit_drawn(v.sim.find(e.id))) if v.sim.find(e.id).has("face") else at, "gold")
			return true
		"spent":
			_spent[e.id] = true
			var b: Dictionary = v.sim.bugs.filter(func(q: Dictionary) -> bool: return q.pos == e.pos).front() if not v.sim.bugs.is_empty() and v.sim.bugs.any(func(q: Dictionary) -> bool: return q.pos == e.pos) else {}
			var p: Vector2 = v._middle(b, v._bug_air(b)) if not b.is_empty() else at
			v.fx.ring(p, Color("fff0a0"), 6.0, TILE * 0.9, 0.25, 3.0)
			if Rich.on:
				v.atk._fxs("boom_s", p, 0.34, {"name": "fire"})
				v.atk.star(p, "gold", true)
				v.atk.dust(p, "gold", 22, 260.0, {"life": 0.5, "g": 300.0, "lift": -70.0})
				v.atk.dust(p, "red", 6, 190.0, {"life": 0.5, "g": 380.0, "lift": -80.0})
			v._shake = maxf(v._shake, 2.5)
			return true
		"down":
			return _spent.has(e.id)
		"cast":
			return _cast(e, at)
		"mouthful":
			if not e.back:
				# The worm's blow is a swallow.
				v.anim.event({"type": "shoot", "id": e.id, "kind": e.kind, "dir": 0.0}, at, at)
			if Rich.on:
				v.atk.dust(at - Vector2(0, 6 * T if not e.back else 0.0), "orange", 8, 120.0, {"life": 0.4, "lift": -60.0})
			return true
		"join":
			return v.sim.zones.any(func(z: Dictionary) -> bool: return z.kind == "eggshell" and z.t > SHELL - 0.1 and z.pos.distance_to(e.pos) < 1.2)
		"hatch":
			if e.kind != "brood_egg":
				return false
			v._texts.append({"pos": at, "text": v._name(e.born), "col": BRANDS[0], "t": 0.0})
			v.fx.ring(at, BRANDS[0], 6.0, TILE * 1.2, 0.35, 3.0)
			if Rich.on:
				v.atk._fxs("pop", at, 0.3, {"name": "gold"})
				v.atk.dust(at, "gold", 20, 190.0, {"life": 0.7, "g": 420.0, "lift": -140.0})
				v.atk.dust(at, "leather", 8, 170.0, {"life": 0.6, "g": 460.0, "lift": -130.0})
			return true
	return false


func _cast(e: Dictionary, at: Vector2) -> bool:
	var from: Vector2 = v.px(e.from)
	match e.ability:
		"murk":
			v.fx.ring(at, Color("775c5a"), TILE * 0.4, float(D.stats(e.kind).ability.radius) * TILE, 0.5, 3.0)
			if Rich.on:
				for i in 12:
					var k := i / 12.0
					v.atk.puffs((from - Vector2(0, 12 * T)).lerp(at, k) - Vector2(0, sin(k * PI) * TILE * 0.8), 1, 24.0, {"life": 0.6, "delay": k * 0.2, "wide": 4.0})
			return true
		"bore":
			if Rich.on:
				v.atk._dig(at)
				v.atk._quake(at, TILE)
			v._shake = maxf(v._shake, 4.0)
			return true
	return false


# --- the floor ---

## True when the zone is one of these units'.
func draw_zone(ci: CanvasItem, z: Dictionary) -> bool:
	var c: Vector2 = v.px(z.pos)
	match z.kind:
		"murk":
			_murk(ci, z, c, false)
		"eggshell":
			if Rich.has_fx("shell_beasts") and Rich.on:
				Rich.fx(ci, "shell_beasts", 0, clampi(int((1.0 - z.t / SHELL) * 7.0), 0, 5), c, v.fx.base)
		"maw":
			_maw(ci, z, c)
		_:
			return false
	return true


func _maw(ci: CanvasItem, z: Dictionary, c: Vector2) -> void:
	if not v.atk.view.grow(TILE).has_point(c):
		return
	if Rich.on and Rich.has_fx("maw_beasts"):
		var rising: bool = z.open > 0.0
		Rich.fx(ci, "maw_beasts", 1 if rising else 0, clampi(int((1.0 - z.open / z.time) * 6.0), 0, 5) if rising else int(_time * 5.0) % 6, c - Vector2(0, 4 * T), v.fx.base)
	else:
		Pix.oval(ci, c, 13 * T, 8 * T, Color("5b4330"))
		Pix.oval(ci, c, 10 * T, 6 * T, MURK)


## The cloud: rolls of it that turn over one after another, most under the bodies, some at its rim over them.
func _murk(ci: CanvasItem, z: Dictionary, c: Vector2, over: bool) -> void:
	var r: float = z.radius * TILE
	if not v.atk.view.grow(r).has_point(c):
		return
	var k := minf(minf(1.0, (z.time - z.t) * 3.0), minf(1.0, z.t * 1.5))
	if not over:
		Pix.disc(ci, c, r * k, Color(MURK, 0.62 * k))
		Pix.ring(ci, c, r * k, Color("a38579", 0.55 * k))
	if not (Rich.on and Rich.has_fx("murk_beasts")):
		return
	var n := 7 if over else 13
	for i in n:
		var at := c + Vector2.from_angle(i * TAU / n + _time * 0.12) * r * 0.84 if over else c + Vector2.from_angle(i * 2.4 - _time * 0.1) * r * 0.86 * sqrt((i + 0.4) / n)
		var turn := fmod(_time * 0.55 + i * 0.37, 1.0)
		var f := clampi(int(turn * 6.0), 0, 5)
		if k < 1.0:
			f = clampi(int(k * 3.0), 0, f)
		Rich.fx(ci, "murk_beasts", i % 3, f, at - Vector2(0, (turn * 5.0 + (3.0 if over else 0.0)) * T), v.fx.base, i % 2 == 0, Color(1, 1, 1, 0.55 * k if over else 0.95 * k))


## Under every body, over them on the ground, and over the flyers.
func draw_floor(ci: CanvasItem) -> void:
	for u: Dictionary in v.sim.units:
		if u.kind == "brood_egg":
			var k := _warmth(u)
			if k > 0.1:
				# Its wind-up frames rock to and fro, two to a stage; drawn as if it drew back for a blow.
				var side := int(_time * (3.0 + 9.0 * k) + u.id) % 2
				v.kits._charging[u.id] = (int(k * 3.99) * 2 + side + 0.5) / 8.0
	for s: Dictionary in _swings:
		var from: float = s.dir - s.half * s.side
		var fade: float = 1.0 - s.t / SCAR
		var far: float = clampf(s.t / SWING * 1.3, 0.0, 1.0)
		for q: Array in [[0.98, 2, 0.6], [0.86, 1, 0.35]]:
			Pix.arc(ci, s.p + Vector2(0, 6 * T), s.reach * q[0], from, 2.0 * s.half * s.side * far, Color(0.93, 0.85, 0.75, q[2] * fade), q[1])
	for z: Dictionary in v.sim.zones:
		if z.kind == "maw":
			_pair(ci, z)


## What says which two mouths are one worm's: the same colour, the same number of marks, and a trail from one to the other.
func _pair(ci: CanvasItem, z: Dictionary) -> void:
	var w: Dictionary = v.sim.find(z.owner)
	if w.is_empty() or not w.has("brand"):
		return
	var col: Color = BRANDS[w.brand % BRANDS.size()]
	var a: Vector2 = v.px(w.pos) + Vector2(0, 8 * T)
	var b: Vector2 = v.px(z.pos)
	var p: Vector2 = v.board_at(v._mouse)
	var lit: bool = w.id in v.selected or p.distance_to(z.pos) < 1.0 or p.distance_to(w.pos) < 1.0
	var span := a.distance_to(b)
	var gap := 9.0 * T
	for i in int(span / gap):
		var q := a.lerp(b, fmod((i + _time * 0.8) * gap, span) / span)
		if v.atk.view.has_point(q):
			Pix.dot(ci, q, 2, Color(col, 0.9 if lit else 0.55))
	Pix.ring(ci, b - Vector2(0, 2 * T), 19 * T, Color(col, 0.9 if lit else 0.45), 1, 0.6)
	Pix.ring(ci, a + Vector2(0, 2 * T), 23 * T, Color(col, 0.9 if lit else 0.45), 1, 0.45)


func draw_over(ci: CanvasItem) -> void:
	for z: Dictionary in v.sim.zones:
		if z.kind == "murk":
			_murk(ci, z, v.px(z.pos), true)
		elif z.kind == "maw":
			var w: Dictionary = v.sim.find(z.owner)
			if w.has("brand"):
				var col: Color = BRANDS[w.brand % BRANDS.size()]
				_marks(ci, v.px(z.pos) + Vector2(0, 14 * T), w.brand + 1, col)
				_marks(ci, v.px(w.pos) + Vector2(0, 20 * T), w.brand + 1, col)
	for s: Dictionary in _swings:
		if s.t < SWING:
			_lash(ci, s)


func _marks(ci: CanvasItem, c: Vector2, n: int, col: Color) -> void:
	for i in mini(n, 6):
		var p := c + Vector2((i - (mini(n, 6) - 1) / 2.0) * 5 * T, 0)
		Pix.dot(ci, p, 4, Color("1a1420"))
		Pix.dot(ci, p, 2, col)


## The part of the lash that is out: a bow of it from the stub in the worm's own picture to the hook, which goes round.
func _lash(ci: CanvasItem, s: Dictionary) -> void:
	var u: Dictionary = v.sim.find(s.u)
	if not u.has("face"):
		return
	var k: float = s.t / SWING
	var out := smoothstep(0.0, 0.3, k) * (1.0 - smoothstep(0.72, 1.0, k))
	var a: Vector2 = v.atk.unit_tip(u)
	var turn: float = s.dir + s.side * lerpf(-s.half, s.half, clampf(k * 1.3, 0.0, 1.0))
	var end: Vector2 = a.lerp(s.p + Vector2.from_angle(turn) * s.reach * 0.96, out)
	var bow: Vector2 = a.lerp(end, 0.55) - Vector2.from_angle(turn + s.side * PI / 2.0) * s.reach * 0.3 * (1.0 - k)
	var n := 24
	var pts := PackedVector2Array()
	for i in n + 1:
		var q := float(i) / n
		pts.append(a.lerp(bow, q).lerp(bow.lerp(end, q), q))
	if not (Rich.on and Rich.has_fx("lash_beasts_more")):
		Pix.polyline(ci, pts, Color("362c34"), 4)
		Pix.polyline(ci, pts, Color("b8a5a0"), 2)
		return
	var step: float = float(Rich._fx.lash_beasts_more.step) * T
	var whole := 0.0
	for i in n:
		whole += pts[i].distance_to(pts[i + 1])
	var went := 0.0
	var next := 0.0
	var j := 0
	for i in n:
		var d := pts[i + 1] - pts[i]
		while next <= went + d.length() and next < whole - step * 0.5:
			Rich.fx_dir(ci, "lash_beasts_more", "fat" if next < whole * 0.45 else "thin", j % 3, pts[i] + d.normalized() * (next - went), d.angle(), v.fx.base)
			next += step
			j += 1
		went += d.length()
	Rich.fx_dir(ci, "lash_beasts_more", "tip", 0, end, (pts[n] - pts[n - 2]).angle(), v.fx.base)


func draw_air(ci: CanvasItem) -> void:
	for u: Dictionary in v.sim.units:
		if u.kind != "dart_wasp" or u.order.type != "attack":
			continue
		var b: Dictionary = v.sim.find(u.order.target)
		if not b.has("stun"):
			continue
		# Four teeth closing on the one it is after.
		var c: Vector2 = v._middle(b, v._bug_air(b))
		var d: float = v._bug_dims(b).x * 0.5 + (2.0 + minf(12.0, u.pos.distance_to(b.pos) * 2.0)) * T
		for i in 4:
			var q := Vector2.from_angle(i * PI / 2.0 + PI / 4.0)
			Pix.tri(ci, c + q * d, q.angle() + PI, 4 * T, 4 * T, BRANDS[0])


## Marks on one bug whose body is drawn at `c` (board px).
func on_bug(_ci: CanvasItem, _b: Dictionary, _c: Vector2) -> void:
	pass


## How far along a hatching egg is, 0 to 1.
func _warmth(u: Dictionary) -> float:
	return clampf(u.get("warm", 0.0) / float(D.stats(u.kind).passive.egg.time), 0.0, 1.0)


## More chips for a unit's card: Card._fx(name, tip, good, left, strong) dictionaries.
func on_card(u: Dictionary) -> Array:
	var sim: RefCounted = v.sim
	var out: Array = []
	if u.get("murk_until", -1) >= sim.tick:
		var left := 0.0
		for z: Dictionary in sim.zones:
			if z.kind == "murk" and z.pos.distance_to(u.pos) <= z.radius:
				left = maxf(left, z.t)
		out.append(v.card._fx("Shrouded", "A dark cloud takes %d%% off every bite." % roundi(u.murk * 100.0), 1, left, "-%d%%" % roundi(u.murk * 100.0)))
	if u.kind == "brood_egg":
		var time: float = D.stats(u.kind).passive.egg.time
		out.append(v.card._fx("Hatching", "Something is about to come out.", 1, time - u.warm) if u.get("warm", 0.0) > 0.0 else v.card._fx("Brooding", "Hatches %s s into the next wave." % v.card.Words.num(time), 0))
	if u.kind == "tunnel_worm":
		var z: Dictionary = u.get("far_mouth", {})
		if z.is_empty():
			out.append(v.card._fx("One mouth", "Its second mouth is not open yet: Q opens it.", 0))
		else:
			out.append(v.card._fx("Two mouths", "Right-click either to send ground troops to the other.", 1, z.open))
	return out
