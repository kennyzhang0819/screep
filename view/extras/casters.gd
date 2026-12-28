extends RefCounted
## How the abilities of sim/kit_casters.gd look, whoever has them: by the ability alone, never by the unit. View only: it reads
## the sim through `v` (the squad view) and never writes to it. view/kits.gd calls the hooks.

const Pix := preload("res://view/pix.gd")
const Rich := preload("res://view/rich.gd")
const D := preload("res://sim/squad_defs.gd")
const Words := preload("res://view/words.gd")
const TILE := 48.0
const T := Pix.T
const LEASH := Color("ff8c68")
const LEASH_DARK := Color("982846")
const AIM := Color("ff5a47")
const VOID := Color("cba2f8")
const SPARK := Color("8fe9ff")
const FOG := Color("56624f")
const FOG_EDGE := Color("a9b894")
const SWARM := Color("b6e05a")
const LOCK := Color("64dcea")
const RUST := Color("afe070")
const LAMP := Color("ffe88a")
const FADE := 0.5 # seconds a fog takes to roll in, and to thin out

var v: Node2D
var _time := 0.0


func clear() -> void:
	pass


func tick(dt: float) -> void:
	_time += dt
	if not Rich.on:
		return
	var room: float = minf(1.0, v.atk._room())
	for z: Dictionary in v.sim.zones:
		var c: Vector2 = v.px(z.pos)
		if not v.atk._seen(c):
			continue
		var r: float = z.get("radius", 1.0) * TILE
		match z.kind:
			"haze":
				if randf() < 14.0 * dt * room:
					v.atk.puffs(c + Vector2.from_angle(randf() * TAU) * r * sqrt(randf()) * 0.85, 1, 14.0, {"col": "leather", "life": 1.3, "wide": 6.0})
			"cling":
				if randf() < 26.0 * dt * room:
					v.atk.dust(_mid(z) + Vector2.from_angle(randf() * TAU) * r * sqrt(randf()), "leaf", 1, 60.0, {"life": 0.5, "drag": 1.0})
			"leash":
				if randf() < 20.0 * dt * room:
					v.atk.dust(_hand(z.owner, z.from).lerp(_body(z.target, z.pos), randf()), "pink", 1, 20.0, {"life": 0.5, "lift": -20.0})
			"deadeye":
				if randf() < 30.0 * dt * room:
					v.atk.dust(_hand(z.owner, z.from), "red", 1, 40.0, {"life": 0.3})


## Where somebody holds what he casts, or the spot it came from when he is gone.
func _hand(id: int, from: Vector2) -> Vector2:
	var u: Dictionary = v.sim.find(id)
	return v.kits.tip(u) if u.has("face") else v.px(from)


## The middle of a body as it is drawn, ours or theirs.
func _body(id: int, at: Vector2) -> Vector2:
	var x: Dictionary = v.sim.find(id)
	return v.middle(x) if not x.is_empty() else v.px(at)


## The middle of a swarm: on whom it sticks to, or in the air where he was.
func _mid(z: Dictionary) -> Vector2:
	var b: Dictionary = v.sim.find(z.target)
	return v.middle(b) if not b.is_empty() else v.px(z.pos) - Vector2(0, 10 * T)


## True when the look of this event is done here.
func event(e: Dictionary) -> bool:
	var at: Vector2 = v.px(e.pos) if e.has("pos") else Vector2.ZERO
	match e.type:
		"cast":
			return _cast(e, at)
		"boom":
			return _boom(e, at)
		"deadeye":
			var from := _hand(e.id, e.pos)
			var to: Vector2 = v.px(e.to)
			v.fx.ring(to, AIM, TILE * 0.9, 4.0, 0.22, 3.0)
			if Rich.on:
				v.atk._fxs("ray", from, 0.28, {"b": to, "cols": v.kits.RAYS.gold, "w": 4})
				v.atk._fxs("boom_s", to, 0.4, {"name": "red"})
				v.atk.star(to, "white", true)
				v.atk.dust(to, "red", 16, 260.0, {"dir": (to - from).angle(), "cone": 1.4, "life": 0.5, "g": 300.0, "lift": -60.0})
			v._shake = maxf(v._shake, 2.0)
			return true
		"missed":
			if Rich.on:
				v.atk.puffs(_hand(e.id, e.pos), 3, 40.0, {"small": true, "life": 0.5})
			return true
		"freed":
			v.fx.ring(at, LEASH, TILE * 0.9, 6.0, 0.3, 3.0)
			if Rich.on:
				v.atk._fxs("pop", at, 0.28, {"name": "pink"})
				v.atk.dust(at, "pink", 14, 170.0, {"life": 0.5, "g": 260.0, "lift": -70.0})
			return true
		"join":
			return e.kind == "sporeling" # they come up out of the floor
	return false


func _cast(e: Dictionary, at: Vector2) -> bool:
	var a := D.spell(D.stats(e.kind), e.ability)
	var from := _hand(e.id, e.from)
	match e.ability:
		"leash":
			v.fx.ring(at, LEASH, TILE * 1.2, 8.0, 0.35, 3.0)
			if Rich.on:
				v.atk._fxs("boom_s", at, 0.4, {"name": "pink"})
				v.atk.star(at, "pink", true)
		"sprout":
			if Rich.on:
				for i in int(a.get("n", 1)):
					v.atk._dig(at + Vector2.from_angle(i * 2.4) * TILE * 0.45 * sqrt(i))
				v.atk._burst(at, TILE, "pink")
				_trail(from, at, "pink")
		"deadeye":
			if Rich.on:
				v.atk.star(from, "red")
		"blackout", "corrode":
			if Rich.on:
				v.atk.star(from, "purple" if e.ability == "blackout" else "leaf", true)
		"backfire":
			v.fx.ring(at, VOID, 6.0, TILE, 0.3, 3.0)
			if Rich.on:
				for i in 3:
					v.atk._fxs("arc", from, 0.3, {"b": at, "name": "purple", "delay": i * 0.05})
				v.atk._fxs("boom_s", at, 0.45, {"name": "purple"})
				v.atk.dust(at, "cyan", 16, 220.0, {"life": 0.5, "drag": 3.0})
				v.atk.star(at, "purple", true)
			v._shake = maxf(v._shake, 2.0)
		"haze":
			v.fx.ring(at, FOG_EDGE, TILE * 0.4, float(a.radius) * TILE, 0.5, 3.0)
			if Rich.on:
				_trail(from, at, "leaf")
				v.atk.puffs(at, 8, 160.0, {"col": "leather", "life": 0.9, "wide": 12.0})
		"cling":
			if Rich.on:
				_trail(from, at, "leaf")
				v.atk._fxs("pop", at, 0.28, {"name": "leaf"})
		"jam":
			v.fx.ring(at, LOCK, TILE * 1.3, TILE * 0.5, 0.3, 3.0)
			if Rich.on:
				for i in 2:
					v.atk._fxs("arc", from, 0.3, {"b": at, "name": "cyan", "delay": i * 0.06})
				v.atk.star(at, "cyan", true)
		"mirage":
			if Rich.on:
				v.atk._fxs("column", at, 0.45, {"name": "cyan", "s": 7.0})
				v.atk.dust(at, "ice", 18, 170.0, {"life": 0.6, "lift": -40.0})
		"reveal":
			v.fx.ring(at, LAMP, 8.0, float(a.radius) * TILE, 0.45, 4.0)
			v.fx.ring(at, Color.WHITE, 4.0, float(a.radius) * TILE * 0.8, 0.3, 2.0)
			if Rich.on:
				v.atk._fxs("column", at, 0.6, {"name": "gold", "s": 12.0})
				for i in 20:
					v.atk.dust(at + Vector2.from_angle(i * TAU / 20.0) * float(a.radius) * TILE, "gold", 1, 14.0, {"life": 0.8, "lift": -50.0})
		_:
			return false
	return true


func _trail(from: Vector2, to: Vector2, col: String) -> void:
	for i in 10:
		v.atk.dust(from.lerp(to, i / 10.0) - Vector2(0, sin(i / 10.0 * PI) * TILE), col, 1, 30.0, {"life": 0.5, "delay": i * 0.012})


func _boom(e: Dictionary, at: Vector2) -> bool:
	var r: float = e.radius * TILE if e.has("radius") else TILE
	match e.kind:
		"blackout":
			v.fx.ring(at, Color.WHITE, 6.0, r * 1.05, 0.2, 4.0)
			v.fx.ring(at, VOID, 10.0, r, 0.45, 4.0)
			if Rich.on:
				v.atk._fxs("boom_m", at, 0.45, {"name": "purple"})
				for i in 8:
					v.atk._fxs("arc", at, 0.3, {"b": at + Vector2.from_angle(i * TAU / 8.0 + randf() * 0.4) * r * 0.95, "name": "cyan", "delay": randf() * 0.1})
				v.atk.dust(at, "cyan", 22, r * 3.4, {"life": 0.6, "drag": 3.0})
			v._shake = maxf(v._shake, 3.0)
			return true
		"corrode":
			v.fx.ring(at, RUST, 8.0, r, 0.35, 3.0)
			if Rich.on:
				v.atk._burst(at, r, "leaf")
				v.atk.dust(at, "orange", 16, r * 3.4, {"life": 0.6, "g": 320.0, "lift": -90.0})
			v._shake = maxf(v._shake, 2.0)
			return true
	return false


# --- the floor ---

## True when the zone is one of these abilities'.
func draw_zone(ci: CanvasItem, z: Dictionary) -> bool:
	var c: Vector2 = v.px(z.pos)
	var r: float = z.get("radius", 1.0) * TILE
	match z.kind:
		"haze":
			if v.atk.view.grow(r).has_point(c):
				var k := _dense(z)
				Pix.disc(ci, c, r * k, Color(FOG, 0.6 * k))
				Pix.ring(ci, c, r * k, Color(FOG_EDGE, 0.8 * k), 2)
		"blackout", "corrode":
			# Where it is about to go off.
			var col := VOID if z.kind == "blackout" else RUST
			Pix.ring(ci, c, r, Color(col, 0.6))
			Pix.ring(ci, c, r * clampf(1.0 - z.t / z.time, 0.05, 1.0), Color(col, 0.8), 2, 1.0, true)
		"cling":
			Pix.ring(ci, c, r, Color(SWARM, 0.35), 1, 0.8)
		"leash", "deadeye":
			pass
		_:
			return false
	return true


## How thick a fog lies, 0 to 1.
static func _dense(z: Dictionary) -> float:
	return clampf(minf((z.time - z.t) / FADE, z.t / FADE), 0.05, 1.0)


func draw_floor(ci: CanvasItem) -> void:
	for z: Dictionary in v.sim.zones:
		if z.kind == "leash":
			var u: Dictionary = v.sim.find(z.target)
			if u.has("face"):
				# Whose he is now shows at his feet.
				var d: Vector2 = v._unit_dims(u)
				var feet: Vector2 = v.stands(u) + Vector2(0, d.y * 0.5 - 2 * T)
				Pix.oval(ci, feet, d.x * 0.6 + 2 * T, (d.x * 0.6 + 2 * T) * 0.45, Color(LEASH_DARK, 0.45))
				Pix.ring(ci, feet, d.x * 0.6 + 2 * T, LEASH, 2, 0.45)


## Rolls of fog over whoever stands in it, so that one sees he does not see.
func draw_over(ci: CanvasItem) -> void:
	for z: Dictionary in v.sim.zones:
		if z.kind != "haze":
			continue
		var c: Vector2 = v.px(z.pos)
		var r: float = z.get("radius", 1.0) * TILE
		if not v.atk.view.grow(r).has_point(c):
			continue
		var k := _dense(z)
		for i in 9:
			var turn := i * 2.4 + _time * (0.25 if i % 2 == 0 else -0.2)
			var at := c + Vector2.from_angle(turn) * r * 0.8 * sqrt((i + 0.5) / 9.0) - Vector2(0, 6 * T)
			if Rich.on and Rich.has_fx("murk_beasts"):
				Rich.fx(ci, "murk_beasts", i % 3, int(_time * 3.0 + i * 1.7) % 6, at, v.fx.base, i % 2 == 0, Color(2.0, 2.0, 1.75, 0.7 * k))
			else:
				Pix.oval(ci, at, 12 * T, 6 * T, Color(FOG_EDGE, 0.3 * k))


## Over everything: the thread to whoever is led astray, the line of a sniper, swarms, and what flies on its way.
func draw_air(ci: CanvasItem) -> void:
	for z: Dictionary in v.sim.zones:
		match z.kind:
			"leash":
				_thread(ci, _hand(z.owner, z.from), _body(z.target, z.pos))
				var u: Dictionary = v.sim.find(z.target)
				if u.has("face"):
					_strings(ci, v.middle(u), v._unit_dims(u))
			"deadeye":
				var a := _hand(z.owner, z.from)
				var b := _body(z.target, z.pos)
				var k := clampf(1.0 - z.t / z.time, 0.0, 1.0)
				Pix.line(ci, a, b, Color(AIM, 0.35 + 0.5 * k), 1)
				var r := lerpf(TILE * 1.1, TILE * 0.35, k)
				Pix.ring(ci, b, r, AIM, 1, 1.0, true)
				for i in 4:
					var q := Vector2.from_angle(i * PI / 2.0)
					Pix.line(ci, b + q * r * 0.7, b + q * r * 1.35, AIM, 1)
			"blackout", "corrode":
				var k := clampf(1.0 - z.t / z.time, 0.0, 1.0)
				var a: Vector2 = v.px(z.from) - Vector2(0, 10 * T)
				var p: Vector2 = a.lerp(v.px(z.pos), k) - Vector2(0, sin(k * PI) * TILE * 0.6)
				var col := VOID if z.kind == "blackout" else RUST
				Pix.disc(ci, p, 4 * T, col)
				Pix.disc(ci, p, 2 * T, Color.WHITE)
				Pix.line(ci, p, a.lerp(p, 0.75), Color(col, 0.5), 3)
			"cling":
				var c := _mid(z)
				var r: float = z.get("radius", 1.0) * TILE
				var k := clampf(z.t / 0.4, 0.2, 1.0)
				Pix.disc(ci, c, 9 * T * k, Color("3f6b1f", 0.45))
				for i in 14:
					var far := r * (0.25 + 0.7 * fmod(i * 0.37, 1.0)) * k
					var turn := i * 2.4 + _time * (3.4 if i % 2 == 0 else -2.6)
					var p := c + Vector2.from_angle(turn) * Vector2(far, far * 0.75)
					Pix.dot(ci, p, 2, SWARM)
					Pix.dot(ci, p - Vector2.from_angle(turn + PI / 2.0) * (4.0 if i % 2 == 0 else -4.0), 1, Color(SWARM, 0.6))


## A slack, beating cord from one to the other.
func _thread(ci: CanvasItem, a: Vector2, b: Vector2) -> void:
	var n := maxi(4, int(a.distance_to(b) / 14.0))
	var side := (b - a).normalized().orthogonal()
	var pts := PackedVector2Array()
	for i in n + 1:
		var k := i / float(n)
		pts.append(a.lerp(b, k) + side * sin(k * PI * 3.0 - _time * 7.0) * 5.0 * sin(k * PI))
	Pix.polyline(ci, pts, Color(LEASH_DARK, 0.8), 3)
	Pix.polyline(ci, pts, LEASH, 1)
	for i in 3:
		Pix.dot(ci, pts[int(fmod(_time * 1.3 + i / 3.0, 1.0) * n)], 2, Color("fff4d0"))


## A crossbar over the head of a puppet, and its strings.
func _strings(ci: CanvasItem, c: Vector2, d: Vector2) -> void:
	var up := c - Vector2(0, d.y * 0.5 + 9 * T)
	var wide := maxf(5 * T, d.x * 0.35)
	for x: float in [-wide, 0.0, wide]:
		Pix.line(ci, up + Vector2(x, 0), c + Vector2(x * 0.7, -d.y * 0.25), Color(LEASH, 0.8), 1)
	Pix.line(ci, up - Vector2(wide + 2 * T, 0), up + Vector2(wide + 2 * T, 0), LEASH_DARK, 3)
	Pix.line(ci, up - Vector2(wide + 2 * T, 0), up + Vector2(wide + 2 * T, 0), LEASH, 1)


## What the other side has laid on a body, `c` where it is drawn.
func on_bug(ci: CanvasItem, b: Dictionary, c: Vector2) -> void:
	var d: Vector2 = v._bug_dims(b)
	var half := d * 0.5
	if b.get("jam", 0.0) > 0.0:
		# A cage of light: four corners and a bar that runs down through him.
		var box := half + Vector2(2, 2) * T
		var long := minf(box.x, box.y) * 0.6
		for sx: float in [-1.0, 1.0]:
			for sy: float in [-1.0, 1.0]:
				var q := c + Vector2(box.x * sx, box.y * sy)
				Pix.line(ci, q, q - Vector2(long * sx, 0), LOCK, 2)
				Pix.line(ci, q, q - Vector2(0, long * sy), LOCK, 2)
		var y := c.y - box.y + fmod(_time * 0.8 + b.id * 0.1, 1.0) * box.y * 2.0
		Pix.line(ci, Vector2(c.x - box.x, y), Vector2(c.x + box.x, y), Color(LOCK, 0.7), 1)
	var top := c - Vector2(0, half.y + 5 * T)
	if b.get("rend_t", 0.0) > 0.0:
		# A shield with a crack down its middle.
		Pix.box(ci, Rect2(top - Vector2(3, 3) * T, Vector2(6, 4) * T), 0, Color("5f4b39"))
		Pix.tri(ci, top + Vector2(0, 3 * T), PI / 2.0, 6 * T, 3 * T, Color("5f4b39"))
		Pix.line(ci, top + Vector2(-T, -3 * T), top + Vector2(T, 0), RUST, 1)
		Pix.line(ci, top + Vector2(T, 0), top + Vector2(-T, 3 * T), RUST, 1)
	if b.get("spotted", 0.0) > 0.0:
		Pix.ring(ci, c + Vector2(0, half.y - 2 * T), half.x + T, Color(LAMP, 0.8), 1, 0.45)
		v.kits.mark_bug(ci, b, top + Vector2(0, 4 * T))


## More chips for a unit's card: Card._fx(name, tip, good, left, strong) dictionaries.
func on_card(u: Dictionary) -> Array:
	var out: Array = []
	var fx: Callable = v.card._fx
	if u.has("sham"):
		out.append(fx.call("Mirage", "Deals no damage. %sx damage taken." % Words.num(u.sham), -1))
	for z: Dictionary in v.sim.zones:
		if z.kind == "leash" and z.target == u.id:
			out.append(fx.call("Controlled", "Fights for this side until the time is up or its captor is stunned or dies.", 0, z.t))
	var b: Dictionary = v.sim._grip(u.id) if v.sim.has_method("_grip") else {}
	if b.get("jam", 0.0) > 0.0:
		out.append(fx.call("Shut down", "Cannot move, attack or cast.", -1, b.jam))
	if b.get("blind", 0.0) > 0.0 and not u.air:
		out.append(fx.call("Blinded", "%s range." % Words.num(b.blind_to), -1))
	if b.get("rend_t", 0.0) > 0.0:
		out.append(fx.call("Corroded", "-%s armor." % Words.num(b.rend), -1, b.rend_t, "-" + Words.num(b.rend)))
	if b.get("spotted", 0.0) > 0.0:
		out.append(fx.call("Exposed", "+%d%% damage taken. Cannot be invisible." % roundi(b.expose * 100.0), -1, b.spotted, "+%d%%" % roundi(b.expose * 100.0)))
	return out
