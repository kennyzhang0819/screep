extends RefCounted
## How that looks which pays off late in a fight (sim/kit_late.gd): who gets stronger as it goes on, huts and their eggs, what a beacon
## has called and is on its way, structures somebody looks after, and who sleeps. View only; view/kits.gd calls the hooks.

const Pix := preload("res://view/pix.gd")
const Rich := preload("res://view/rich.gd")
const D := preload("res://sim/squad_defs.gd")
const Late := preload("res://sim/kit_late.gd")
const TILE := 48.0
const T := Pix.T
const WARM := Color("ffb347")
const HOT := Color(1.45, 1.12, 0.85) # what a machine that has risen all the way is coloured with
const SLEEP := Color("b79bff")
const DEEP := Color("3a2a66")
const CALL := Color("ff6a4d")
const INK := Color(0.09, 0.07, 0.08)
const SEEN_IN := 11.0 # art pixels: how big who is in an egg is shown over it
const HOLDS := {"wolf": "9db4e8", "puffer": "ffe14d", "quillback": "7fe08a", "bear": "d07a4a"} # the colour of an egg, by who is in it
const DRY := Color(0.5, 0.45, 0.5)
const COMES := 0.5 # last seconds of a pod's fall in which it is in sight
const HIGH := 11.0 * TILE

var v: Node2D
var _time := 0.0


func clear() -> void:
	pass


## The set of pictures a unit wears: one that gets bigger has several, `kind`, `kind_2` and so on, by how far it has risen.
static func art(u: Dictionary) -> String:
	if not u.get("risen", 0) is int or u.get("risen", 0) == 0: # a zombie that rose has a bool there
		return u.kind
	var n: int = u.risen
	var r: Dictionary = D.stats(u.kind).get("passive", {}).get("rise", {})
	var looks := int(r.get("looks", 1))
	var at := 1 + int(float(n) / Late.steps(r) * (looks - 1) + 0.001) if looks > 1 else 1
	return u.kind if at == 1 else "%s_%d" % [u.kind, at]


## How far one has risen, 0 to 1.
static func part(u: Dictionary) -> float:
	var n: int = u.get("risen", 0)
	return 0.0 if n == 0 else float(n) / Late.steps(D.stats(u.kind).passive.rise)


## Whoever attacks faster as he rises gets hotter, an egg has the colour of who is in it, a hut withers with every egg, and sleepers are dim.
## The picture of whoever grows says it by itself.
func tints(u: Dictionary) -> bool:
	return _own.get(u.kind, true) and _own_colour(u.kind) or u.has("holds") or _asleep(u)


static var _own := {} # kind -> whether tint() has anything to say of it by itself


static func _own_colour(kind: String) -> bool:
	if not _own.has(kind):
		var p: Dictionary = D.stats(kind).get("passive", {})
		_own[kind] = p.has("rise") or p.has("lays")
	return _own[kind]


func tint(u: Dictionary) -> Color:
	var out := Color.WHITE
	var p: Dictionary = D.stats(u.kind).get("passive", {})
	if u.get("risen", 0) > 0 and p.rise.get("rate", false):
		out = out.lerp(HOT, part(u))
	if u.has("holds"):
		out *= Color.WHITE.lerp(Color(HOLDS.get(p.egg.of.keys()[u.holds], "ffffff")), 0.75)
	if p.has("lays"):
		out *= Color.WHITE.lerp(DRY, float(u.get("laid", 0)) / p.lays.n)
	if _asleep(u):
		out *= Color(0.62, 0.52, 0.95)
	return out


func _asleep(u: Dictionary) -> bool:
	if not "asleep" in v.sim or v.sim.rival == null:
		return false
	var x: Variant = v.sim.rival.shades.get(u.id)
	return x != null and x.get("doze", 0.0) > 0.0


## The structures of ours, if somebody looks after them.
func _kept() -> bool:
	return v.sim.units.any(func(u: Dictionary) -> bool: return D.stats(u.kind).get("passive", {}).has("upkeep"))


func tick(dt: float) -> void:
	_time += dt
	if not Rich.on:
		return
	var room: float = minf(1.0, v.atk._room())
	for u: Dictionary in v.sim.units:
		if not _own_colour(u.kind):
			pass
		elif u.get("risen", 0) > 0 and D.stats(u.kind).passive.rise.get("rate", false) and v._on_screen(u):
			# Smoke and sparks off the winch, more with every step.
			var k := part(u)
			var at: Vector2 = v.kits.tip(u, "drum_tip")
			if randf() < 16.0 * k * dt * room:
				v.atk.dust(at, "fire", 1, 60.0 + 80.0 * k, {"life": 0.4, "lift": -60.0, "g": 160.0, "s": 1})
			if randf() < 7.0 * k * k * dt * room:
				v.atk.dust(at - Vector2(0, 3 * T), "smoke", 1, 14.0, {"life": 0.9, "lift": -70.0, "drag": 0.8})
		elif D.stats(u.kind).get("passive", {}).has("lays") and v._on_screen(u) and randf() < 3.0 * dt * room:
			v.atk.dust(v.kits.tip(u, "door_tip"), "fire", 1, 16.0, {"life": 0.8, "lift": -40.0, "wide": 10.0, "s": 1})
		if randf() < 2.5 * dt * room and _asleep(u) and v._on_screen(u):
			v.atk.dust(v.px(v._unit_drawn(u)) - Vector2(0, 8 * T), "purple", 1, 10.0, {"life": 1.1, "lift": -50.0, "wide": 8.0})
	var kept := _kept()
	for t: Dictionary in v.sim.turrets:
		if kept and t.has("owner") and randf() < 3.0 * dt * room:
			v.atk.dust(v.px(t.pos) + Vector2(randf_range(-10, 10), 4) * T, "gold", 1, 14.0, {"life": 0.7, "lift": -70.0})
		if t.kind == "repair" and t.firing and randf() < 9.0 * dt * room:
			v.atk.dust(v.px(t.pos) + Vector2(randf_range(-9, 9), -5) * T, "cyan", 1, 20.0, {"life": 0.7, "lift": -60.0})


func event(e: Dictionary) -> bool:
	var at: Vector2 = v.px(e.pos) if e.has("pos") else Vector2.ZERO
	match e.type:
		"rise":
			_rises(e, at)
			return true
		"laid":
			var u: Dictionary = v.sim.find(e.by)
			v.fx.ring(at, WARM, 4.0, TILE * 0.8, 0.3, 3.0)
			if Rich.on:
				if u.has("face"):
					v.atk._fxs("pop", v.kits.tip(u, "door_tip"), 0.28, {"name": "fire"})
				v.atk.dust(at + Vector2(0, 4 * T), "gold", 8, 110.0, {"life": 0.5, "g": 360.0, "lift": -90.0})
			return true
		"join":
			return e.kind == "hive_egg"
		"beacon":
			v.fx.ring(v.px(e.from), CALL, 6.0, TILE * 1.4, 0.45, 3.0)
			if Rich.on:
				v.anim.event({"type": "shoot", "id": e.id, "kind": e.kind, "dir": 0.0}, at, at)
				v.atk.star(v.px(e.from) - Vector2(0, 26 * T), "red", true)
			return true
		"place":
			if e.kind in ["rocket", "repair", "barricade"] and "asleep" in v.sim:
				v._texts.append({"pos": at - Vector2(0, 12 * T), "text": v.card.turret_name({"kind": e.kind}), "col": CALL if e.kind == "rocket" else Color("8fe6ff") if e.kind == "repair" else WARM, "t": 0.0})
		"cast":
			if e.ability == "lull":
				var r: float = D.spell(D.stats(e.kind), "lull").radius * TILE
				var from: Vector2 = v.px(e.from) - Vector2(0, 6 * T)
				for i in 3:
					v.fx.ring(from, Color(SLEEP, 0.9 - i * 0.2), 4.0, TILE * (0.8 + i * 0.4), 0.3 + i * 0.12, 2.0)
				v.fx.ring(at, SLEEP, r * 0.2, r, 0.5, 4.0)
				if Rich.on:
					for i in 12:
						v.atk.dust(from.lerp(at, i / 12.0) - Vector2(0, sin(i / 12.0 * PI) * TILE), "purple", 1, 24.0, {"life": 0.6, "delay": i * 0.016})
					for i in 16:
						v.atk.dust(at + Vector2.from_angle(i * 2.4) * r * sqrt(i / 16.0), "pink" if i % 3 == 0 else "purple", 1, 20.0, {"life": 1.0, "lift": -30.0, "delay": 0.15})
				return true
	return false


## A step up. What grows throws off leaves, and shoots up whenever it changes its picture.
func _rises(e: Dictionary, at: Vector2) -> void:
	var r: Dictionary = D.stats(e.kind).passive.rise
	if r.get("rate", false):
		if e.n == Late.steps(r):
			v.fx.ring(at, WARM, 8.0, TILE * 1.3, 0.35, 3.0)
			if Rich.on:
				v.atk._fxs("pop", at, 0.3, {"name": "fire"})
		return
	var grown: bool = art({"kind": e.kind, "risen": e.n}) != art({"kind": e.kind, "risen": e.n - 1})
	if grown:
		v.fx.ring(at, Color("b0e070"), TILE * 0.5, TILE * 1.6, 0.45, 4.0)
	if Rich.on:
		v.atk.dust(at - Vector2(0, 12 * T), "leaf", 16 if grown else 3, 170.0 if grown else 60.0, {"life": 0.9, "g": 180.0, "lift": -110.0, "wide": 24.0})
		if grown:
			v.atk.dust(at + Vector2(0, 8 * T), "stone", 8, 150.0, {"life": 0.5, "g": 420.0, "lift": -110.0, "wide": 20.0})
			v._shake = maxf(v._shake, 1.0)


func draw_zone(ci: CanvasItem, z: Dictionary) -> bool:
	if z.kind == "clutch":
		return true
	if z.kind != "pod":
		return false
	# Where it will come down, and what: its picture as light over a mark on the floor.
	var c: Vector2 = v.px(z.pos)
	var k := clampf(1.0 - z.t / z.time, 0.0, 1.0)
	Pix.oval(ci, c, 14 * T, 8 * T, Color(INK, 0.5))
	Pix.ring(ci, c, 15 * T, Color(CALL, 0.9), 1, 0.55)
	Pix.ring(ci, c, lerpf(30.0, 15.0, k) * T, Color(CALL, 0.4 + 0.5 * k), 1, 0.55)
	for i in 4:
		var way := Vector2.from_angle(i * PI / 2.0 + PI / 4.0) * Vector2(1.0, 0.55)
		Pix.line(ci, c + way * 12 * T, c + way * 18 * T, CALL, 1)
	return true


func draw_floor(ci: CanvasItem) -> void:
	for u: Dictionary in v.sim.units:
		var egg: Dictionary = D.stats(u.kind).get("passive", {}).get("egg", {})
		if not egg.has("of") or not v._on_screen(u):
			continue
		# Its wind-up frames rock to and fro, two to a stage, as those of any egg.
		var k := clampf(u.get("warm", 0.0) / float(egg.time), 0.0, 1.0)
		v.kits._charging[u.id] = (int(k * 3.99) * 2 + int(_time * (3.0 + 9.0 * k) + u.id) % 2 + 0.5) / 8.0


func draw_over(ci: CanvasItem) -> void:
	for z: Dictionary in v.sim.zones:
		if z.kind == "pod" and Rich.has(z.holds):
			var c: Vector2 = v.px(z.pos)
			var on := 0.35 + 0.2 * sin(_time * 11.0) + 0.25 * clampf(1.0 - z.t / z.time, 0.0, 1.0)
			Rich.draw(ci, z.holds, "idle", 0, c - Vector2(0, 2 * T), v.sim.ahead.x < 0.0, v.fx.base, Color(1.3, 0.75, 0.6, on))


## The eggs a hut still has, at its foot.
func _left(ci: CanvasItem, u: Dictionary, n: int) -> void:
	var at: Vector2 = v.stands(u) + Vector2(0, v._unit_dims(u).y * 0.5 + 3 * T)
	for i in n:
		var c := at + Vector2((i - (n - 1) / 2.0) * 5 * T, 0)
		var on := i < n - int(u.get("laid", 0))
		Pix.dot(ci, c, 4, Color(INK, v._bar_seen))
		Pix.dot(ci, c, 2, Color(WARM if on else Color("4a3a40"), v._bar_seen))


## Over everything: who is in an egg, a pod about to hit the ground, and who sleeps.
func draw_air(ci: CanvasItem) -> void:
	for u: Dictionary in v.sim.units if v.kits.marks() else []:
		var hut: Dictionary = D.stats(u.kind).get("passive", {}).get("lays", {})
		if not hut.is_empty() and v._on_screen(u):
			_left(ci, u, int(hut.n))
		if not u.has("holds") or u.hp <= 0.0 or not v._on_screen(u):
			continue
		var who: String = D.stats(u.kind).passive.egg.of.keys()[u.holds]
		var pic := Rich.still(who) if Rich.has(who) else null
		if pic == null:
			continue
		var c: Vector2 = v.px(v._unit_drawn(u)) - Vector2(0, 16 * T)
		var size: Vector2 = pic.get_size() * (SEEN_IN * T / maxf(pic.get_width(), 1.0))
		Pix.disc(ci, c, 8 * T, Color(INK, 0.8 * v._bar_seen))
		Pix.ring(ci, c, 8 * T, Color(WARM, v._bar_seen), 1)
		ci.draw_texture_rect(pic, Rect2(Pix.snap(c - size / 2.0), Vector2(-size.x, size.y) if v.sim.ahead.x < 0.0 else size), false, Color(1, 1, 1, v._bar_seen))
	for z: Dictionary in v.sim.zones:
		if z.kind == "pod" and z.t < COMES and z.t > 0.0:
			var c: Vector2 = v.px(z.pos) - Vector2(0, HIGH * z.t / COMES)
			for i in 3:
				Pix.line(ci, c + Vector2((i - 1) * 5 * T, 0), c + Vector2((i - 1) * 5 * T, -(60 - 18 * absi(i - 1)) * T), Color(CALL.lightened(0.3), 0.8), 3 if i == 1 else 1)
			if Rich.has(z.holds):
				Rich.draw(ci, z.holds, "idle", 0, c - Vector2(0, 2 * T), v.sim.ahead.x < 0.0, v.fx.base)


## What the other side has laid on a body, `c` where it is drawn: a veil of sleep, and a Z that rises.
func on_bug(ci: CanvasItem, b: Dictionary, c: Vector2) -> void:
	if b.get("doze", 0.0) <= 0.0 or not v.kits.marks():
		return
	var d: Vector2 = v._bug_dims(b)
	Pix.oval(ci, c + Vector2(0, d.y * 0.5 - 2 * T), d.x * 0.55 + 2 * T, (d.x * 0.55 + 2 * T) * 0.42, Color(DEEP, 0.6))
	Pix.ring(ci, c + Vector2(0, d.y * 0.5 - 2 * T), d.x * 0.55 + 2 * T, SLEEP, 1, 0.42)
	for i in 2:
		var k := fmod(_time * 0.55 + b.id * 0.37 + i * 0.5, 1.0)
		var at := c + Vector2((4 + 5 * k + sin(k * 6.0) * 2.0) * T, -d.y * 0.4 - (3 + 13 * k) * T)
		_zed(ci, at, 2 + int(k * 2.99), Color(SLEEP.lightened(0.35), minf(1.0, 3.0 * (1.0 - k))))


func _zed(ci: CanvasItem, at: Vector2, n: int, col: Color) -> void:
	at = Pix.snap(at)
	for i in n + 1:
		for p: Vector2 in [Vector2(i, 0), Vector2(n - i, i), Vector2(i, n)]:
			ci.draw_rect(Rect2(at + p * T, Vector2(T, T)), col)


func on_card(u: Dictionary) -> Array:
	var out: Array = []
	var fx: Callable = v.card._fx
	var p: Dictionary = D.stats(u.kind).get("passive", {})
	if p.has("rise"):
		var r: Dictionary = p.rise
		var n: int = u.get("risen", 0)
		var now := "+%d%%" % roundi(r.step * n * 100.0)
		var what := "attack speed" if r.get("rate", false) else "health and damage"
		out.append(fx.call("Winding Up" if r.get("rate", false) else "Surging", "%s %s. +%d%% every %d s, up to +%d%%." % [now, what, roundi(r.step * 100.0), roundi(r.every), roundi(r.most * 100.0)], 1 if n > 0 else 0, -1.0, now))
	if p.has("lays"):
		var left: int = int(p.lays.n) - u.get("laid", 0)
		out.append(fx.call("Laying", "%d eggs left. Dies with the last." % left, 1, p.lays.every - u.get("lay_t", 0.0), str(left)))
	if p.has("calls"):
		out.append(fx.call("Calling", "Calls down the next structure.", 1, p.calls.every - u.get("call_t", 0.0)))
	if p.has("egg") and v.sim.units.any(func(x: Dictionary) -> bool: return D.stats(x.kind).get("passive", {}).has("warms")):
		out.append(fx.call("Warm", "Hatches faster while the Nurse Bee lives.", 1))
	return out
