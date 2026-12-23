extends RefCounted
## How the units of sim/kit_humans_heroes.gd look beyond their sprites and attacks. View only: it reads the sim through
## `v` (the squad view) and never writes to it. view/kits.gd calls the hooks.

const Pix := preload("res://view/pix.gd")
const Rich := preload("res://view/rich.gd")
const Ui := preload("res://view/ui.gd")
const Card := preload("res://view/card.gd")
const Kit := preload("res://sim/kit_humans_heroes.gd")
const D := preload("res://sim/squad_defs.gd")
const TILE := 48.0
const T := Pix.T
const ARM := 0.34 # seconds a throw takes, the follow-through too
const LANDED := 0.26 # seconds the harpooner stays crouched where he came down
const FLAMES := 18
const PAY := 1.1 # seconds the fence holds his coat open
const SUM := 1.7 # and the sum stands over him
const RED := Color("ea5a47")

var v: Node2D
var _time := 0.0
var _pools := {} # where a pool lies -> {age, lit}: seconds since it hit the floor, and since it caught
var _bombs := {} # bug id -> its bomb's zone
var _swell := {} # bug id -> {more, flash}: the charge last seen, and seconds left of the flash as it grew
var _arms := {} # unit id -> seconds into a throw
var _down := {} # harpooner id -> seconds left of his landing
var _up := {} # harpooners in the air
var _paid := {} # fence id -> seconds left
var _sums: Array = [] # {p, text, t}: what was paid, over his head
var _gems: Array = [] # {p, v, t, life, floor, big, ph}


func clear() -> void:
	for d: Dictionary in [_pools, _bombs, _swell, _arms, _down, _up, _paid]:
		d.clear()
	_gems.clear()
	_sums.clear()


func tick(dt: float) -> void:
	_time += dt
	var room: float = minf(1.0, v.atk._room()) if Rich.on else 0.0
	for d: Dictionary in [_down, _paid]:
		for id: int in d.keys():
			d[id] -= dt
			if d[id] <= 0.0:
				d.erase(id)
	for id: int in _arms.keys():
		_arms[id] += dt
		if _arms[id] > ARM:
			_arms.erase(id)
	for id: int in _paid:
		v.anim._act[id] = {"t": 0.12, "dir": 0.0, "ranged": true}
	_bombs.clear()
	var live := {}
	for z: Dictionary in v.sim.zones:
		if z.kind == "oil":
			live[_key(z)] = true
			_pool_tick(z, dt, room)
		elif z.kind == "fuse":
			_bombs[z.bug] = z
			_bomb_tick(z, dt, room)
	for k: Vector3 in _pools.keys():
		if not live.has(k):
			_pools.erase(k)
	for id: int in _swell.keys():
		if not _bombs.has(id):
			_swell.erase(id)
	var flying := {}
	for u: Dictionary in v.sim.units:
		if u.has("reel") and u.air:
			flying[u.id] = true
			v.kits._high[u.id] = 0.15 + 0.85 * sin(PI * clampf((u.reel.t - u.reel.out) / u.reel.fly, 0.0, 1.0))
			if room > 0.0 and randf() < 60.0 * dt * room:
				var c: Vector2 = v.px(v._unit_drawn(u))
				v.atk.dust(c + Vector2(0, randf_range(-20, 24)), "ice" if randf() < 0.7 else "steel", 1, 30.0, {"dir": u.aim + PI, "cone": 0.6, "life": 0.35})
	for id: int in _up:
		if not flying.has(id):
			v.kits._high.erase(id)
	_up = flying
	for q: Dictionary in _sums:
		q.t += dt
	_sums = _sums.filter(func(q: Dictionary) -> bool: return q.t < SUM)
	for g: Dictionary in _gems:
		g.t += dt
		g.v.y += 620.0 * dt
		g.p += g.v * dt
		if g.p.y > g.floor and g.v.y > 0.0:
			g.p.y = g.floor
			g.v = Vector2(g.v.x * 0.5, -g.v.y * 0.4 if g.v.y > 80.0 else 0.0)
	_gems = _gems.filter(func(g: Dictionary) -> bool: return g.t < g.life)


static func _key(z: Dictionary) -> Vector3:
	return Vector3(z.pos.x, z.pos.y, z.owner)


func _pool_tick(z: Dictionary, dt: float, room: float) -> void:
	if z.fly > 0.0:
		return
	var c: Vector2 = v.px(z.pos)
	var k := _key(z)
	if not _pools.has(k):
		_pools[k] = {"age": 0.0, "lit": 0.0}
		if Rich.on:
			v.atk.dust(c, "smoke", 22, z.radius * TILE * 2.4, {"life": 0.5, "g": 380.0, "lift": -110.0})
			v.atk.dust(c, "gold", 5, 120.0, {"life": 0.4, "g": 300.0, "lift": -80.0})
	_pools[k].age += dt
	if not z.lit:
		return
	_pools[k].lit += dt
	if room <= 0.0 or not v.atk._seen(c):
		return
	var r: float = z.radius * TILE
	if randf() < 34.0 * dt * room:
		v.atk.dust(c + Vector2.from_angle(randf() * TAU) * r * sqrt(randf()) * 0.9, "fire", 1, 24.0, {"life": 0.8, "lift": -80.0, "drag": 0.7})
	if randf() < 5.0 * dt * room:
		v.atk.puffs(c + Vector2.from_angle(randf() * TAU) * r * 0.6 - Vector2(0, 26), 1, 24.0, {"life": 0.9, "small": true})


func _bomb_tick(z: Dictionary, dt: float, room: float) -> void:
	var s: Dictionary = _swell.get(z.bug, {"more": 0.0, "flash": 0.0})
	s.flash -= dt
	if z.more >= s.more + 12.0:
		s.more = z.more
		s.flash = 0.09
	_swell[z.bug] = s
	if room > 0.0 and z.fly <= 0.0 and randf() < (10.0 + 40.0 * z.more / z.most) * dt * room:
		var b: Dictionary = v.sim.find(z.bug)
		if b.has("fused"):
			v.atk.dust(_seat(b, v._middle(b, v._bug_air(b))) - Vector2(0, 14), "fire", 1, 70.0, {"dir": -PI / 2.0, "cone": 2.0, "life": 0.35, "lift": -30.0})


## True when the look of this event is done here.
func event(e: Dictionary) -> bool:
	if not Rich.on:
		if e.type == "dues":
			_pay(e, v.px(e.pos))
		return false
	var at: Vector2 = v.px(e.pos) if e.has("pos") else Vector2.ZERO
	match e.type:
		"cast":
			if e.ability in ["oil", "fuse_bomb"]:
				_arms[e.id] = 0.0
				v.anim._act.erase(e.id)
				return true
			if e.ability == "harpoon":
				v.anim._act.erase(e.id)
				var u: Dictionary = v.sim.find(e.id)
				var dir: float = (e.pos - e.from).angle()
				var from: Vector2 = v.kits.tip(u, "s_tip") if u.has("face") else at
				v.atk._fxs("muzzle_l", from, 0.14, {"name": "cyan", "rot": dir})
				v.atk.puffs(from, 4, 120.0, {"dir": dir, "cone": 1.2, "wide": 4.0, "life": 0.6})
				v._shake = maxf(v._shake, 2.0)
				return true
		"reel":
			var to: Vector2 = v.px(e.to)
			v.atk.star(to, "white", true)
			v.atk.dust(to, "stone", 12, 190.0, {"life": 0.5, "g": 420.0, "lift": -110.0})
			v.atk.puffs(at + Vector2(0, 28), 5, 130.0, {"col": "leather", "wide": 12.0, "life": 0.6})
			return true
		"ignite":
			var r: float = e.radius * TILE
			v.fx.ring(at, Color("ffdd5c"), r * 0.15, r * 1.05, 0.3, 4.0)
			v.atk.dust(at, "fire", 40, r * 3.4, {"life": 0.7, "lift": -60.0})
			v.atk.star(at, "fire", true)
			v._shake = maxf(v._shake, 3.0)
			return true
		"boom":
			var r: float = e.radius * TILE
			if e.kind == "harpooner":
				for u: Dictionary in v.sim.units:
					if u.kind == "harpooner" and u.pos.distance_to(e.pos) < 0.6:
						_down[u.id] = LANDED
				v.atk._quake(at + Vector2(0, TILE * 0.35), r)
				v.fx.ring(at, Color("b5f8f5"), r * 0.2, r, 0.28, 4.0)
				v.atk.dust(at, "steel", 14, 260.0, {"life": 0.5, "g": 360.0, "lift": -110.0})
				v.atk.star(at + Vector2(0, 16), "white", true)
				v._shake = maxf(v._shake, 7.0)
				return true
			if e.kind == "fuse":
				v.atk.blast(at, r, "fire")
				v.fx.ring(at, RED, r * 0.3, r * 1.1, 0.4, 3.0)
				if r > 2.2 * TILE:
					v.atk._quake(at + Vector2(0, TILE * 0.3), r)
					v._shake = maxf(v._shake, 9.0)
				return true
		"dues":
			_pay(e, at)
			return true
	return false


## The fence throws his coat open, and what he owes flies out of it.
func _pay(e: Dictionary, at: Vector2) -> void:
	_sums.append({"p": at - Vector2(0, TILE * 1.1), "text": "+%d %s" % [e.chips, Ui.CHIP], "t": 0.0})
	if not Rich.on:
		return
	_paid[e.id] = PAY
	v.atk.star(at, "gold", true)
	v.atk.dust(at, "gold", 16, 170.0, {"life": 0.6, "lift": -60.0})
	for i in 18:
		_gems.append({"p": at + Vector2(randf_range(-16, 16), randf_range(-6, 14)), "v": Vector2(randf_range(-130, 130), randf_range(-330, -170)), "t": -0.02 * i, "life": randf_range(0.9, 1.5),
			"floor": at.y + randf_range(14, 40), "big": randf() < 0.6, "ph": randf() * 4.0})


## True when the zone is one of these units'.
func draw_zone(ci: CanvasItem, z: Dictionary) -> bool:
	if not z.kind in ["oil", "fuse"]:
		return false
	var c: Vector2 = v.px(z.pos)
	var r: float = z.radius * TILE
	if not v.atk.view.grow(r).has_point(c):
		return true
	if z.kind == "fuse":
		if z.fly <= 0.0:
			var b: Dictionary = v.sim.find(z.bug)
			if b.has("fused"):
				c = v.stands(b)
			var k: float = z.more / z.most
			Pix.disc(ci, c, r, Color(RED, 0.05 + 0.08 * k))
			Pix.ring(ci, c, r, Color(RED, 0.45 + 0.4 * k))
			Pix.ring(ci, c, r * clampf(z.t / z.time, 0.05, 1.0), Color(RED, 0.35), 1, 1.0, true)
		return true
	if z.fly > 0.0:
		Pix.ring(ci, c, r, Color("7d7796", 0.5))
		return true
	var p: Dictionary = _pools.get(_key(z), {"age": 9.0, "lit": 9.0})
	if not Rich.has_fx("hh_oil"):
		Pix.disc(ci, c, r, Color("a82a14", 0.6) if z.lit else Color("16141e", 0.8))
		return true
	# It spreads as it lands and draws in again at its end.
	var grown := mini(3, int(minf(p.age / 0.08, z.t / 0.12)))
	if z.lit and grown == 3:
		Rich.fx(ci, "hh_oil", 1, int(_time * 9.0) % 7, c, v.fx.base)
		_flames(ci, z, c, r, p.lit, false)
	else:
		Rich.fx(ci, "hh_oil", 0, 3 + int(_time * 3.5) % 4 if grown == 3 else grown, c, v.fx.base)
	return true


## Fire standing on a pool, the same flames as long as it burns; it runs out from the middle. The front ones cover whoever is in it.
func _flames(ci: CanvasItem, z: Dictionary, c: Vector2, r: float, lit: float, front: bool) -> void:
	if not Rich.has_fx("hh_blaze"):
		return
	var h := int(z.pos.x * 97.0 + z.pos.y * 131.0)
	for i in FLAMES:
		var y := (i + 0.5) / FLAMES * 2.0 - 1.0 # from the back of the pool to its front
		if (i % 3 == 0) != front:
			continue
		var x := fposmod(i * 0.618 + h * 0.13, 1.0) * 2.0 - 1.0
		var q := Vector2(x * sqrt(maxf(0.0, 1.0 - y * y)), y) * r * 0.9
		if q.length() / r > lit * 4.0 or z.t < 0.5 and i % 5 > int(z.t * 10.0):
			continue
		Rich.fx(ci, "hh_blaze", (i * 7 + h) % 3, posmod(int(_time * 12.0) + i * 3, 8), c + q, v.fx.base, i % 2 == 0)


## Under every body: also the moment to say which frame of a throw or a flight each unit is in.
func draw_floor(_ci: CanvasItem) -> void:
	if not Rich.on:
		return
	for id: int in _arms:
		v.kits._charging[id] = minf(0.99, _arms[id] / ARM)
	for id: int in _down:
		v.kits._charging[id] = 7.5 / 8.0
	for u: Dictionary in v.sim.units:
		if u.has("reel"):
			var r: Dictionary = u.reel
			v.anim._act.erase(u.id)
			v.kits._charging[u.id] = (3.5 + int(_time * 11.0) % 4) / 8.0 if u.air else (0.5 if r.t < 0.05 else 1.5 if r.t < 0.14 else 2.5) / 8.0


func draw_over(ci: CanvasItem) -> void:
	for z: Dictionary in v.sim.zones:
		if z.kind == "oil":
			if z.fly > 0.0:
				_thrown(ci, z, "jug", v.px(z.pos))
			elif z.lit and z.t > 0.3:
				var r: float = z.radius * TILE
				if v.atk.view.grow(r).has_point(v.px(z.pos)):
					_flames(ci, z, v.px(z.pos), r, _pools.get(_key(z), {"lit": 9.0}).lit, true)
		elif z.kind == "fuse" and z.fly > 0.0:
			var b: Dictionary = v.sim.find(z.bug)
			_thrown(ci, z, "limpet", _seat(b, v._middle(b, v._bug_air(b))) if b.has("fused") else v.px(z.pos))
	for u: Dictionary in v.sim.units:
		if u.has("reel"):
			_cable(ci, u)


## A jug or a bomb on its way, turning over, once the arm has let go of it.
func _thrown(ci: CanvasItem, z: Dictionary, what: String, to: Vector2) -> void:
	var k: float = (z.span - z.fly - Kit.THROW) / (z.span - Kit.THROW)
	if k < 0.0:
		return
	var u: Dictionary = v.sim.find(z.owner)
	var a: Vector2 = v.kits.tip(u, "s_tip") if u.has("face") else v.px(z.from)
	var p := a.lerp(to, k) - Vector2(0, sin(PI * k) * minf(70.0, 16.0 + a.distance_to(to) * 0.22))
	if Rich.has_fx("spin_humans_heroes"):
		Rich.fx(ci, "spin_humans_heroes", Rich.fx_row("spin_humans_heroes", what), int(_time * 20.0) % 8, p, v.fx.base, to.x < a.x)
	else:
		Pix.disc(ci, p, 4 * T, Ui.INK)


## The cable from his gun to the hook: it runs out, bites, and he comes in along it.
func _cable(ci: CanvasItem, u: Dictionary) -> void:
	var r: Dictionary = u.reel
	var a: Vector2 = v.kits.tip(u, "s_tip") if Rich.has(u.kind) else v.px(v._unit_drawn(u))
	if not u.air:
		a += Vector2(4 if Rich.left(u.face) else -4, 3) * T # braced, he holds the gun lower
	var goal: Vector2 = v.px(r.to) + Vector2(0, 5 * T)
	var k: float = clampf(r.t / r.out, 0.0, 1.0)
	var end := a.lerp(goal, k)
	if not u.air:
		end.y -= sin(PI * k) * 26.0
	if not (v.atk.view.has_point(a) or v.atk.view.has_point(end)):
		return
	var way := (goal - a).angle()
	var pts := PackedVector2Array()
	for i in 9:
		var q := i / 8.0
		# Loose while it runs out, humming once he hangs on it.
		var off := sin(q * PI * 3.0 + _time * 30.0) * sin(PI * q) * (7.0 * (1.0 - k) if not u.air else 1.5)
		pts.append(a.lerp(end, q) + Vector2(0, off + sin(PI * q) * 10.0 * (1.0 - k)))
	Pix.polyline(ci, pts, Color("181a22"), 3)
	Pix.polyline(ci, pts, Color("c5cad0"), 1)
	if Rich.has_fx("shot_humans_heroes"):
		Rich.fx_dir(ci, "shot_humans_heroes", "hook", 0, end, way, v.fx.base)
	else:
		Pix.tri(ci, end, way, 5 * T, 6 * T, Color("e8eae9"))


func draw_air(ci: CanvasItem) -> void:
	for id: int in _bombs:
		var b: Dictionary = v.sim.find(id)
		if b.has("fused") and _bombs[id].fly <= 0.0:
			_bomb(ci, b, _bombs[id])
	for g: Dictionary in _gems:
		if g.t > 0.0 and (g.life - g.t > 0.3 or int(g.t * 24.0) % 2 == 0) and Rich.has_fx("hh_gem"):
			Rich.fx(ci, "hh_gem", 0 if g.big else 1, int(g.t * 14.0 + g.ph) % 4, g.p, v.fx.base)

	for q: Dictionary in _sums:
		var k: float = q.t / SUM
		Ui.text_sharp(ci, q.p - Vector2(0, 26.0 * (1.0 - (1.0 - k) * (1.0 - k))), q.text, Ui.HEAD, Color(Color("ffdd5c"), 1.0 - pow(k, 4.0)), v.zoom, v.fx.base)


## Where a bomb sits on a bug drawn at `c`: high on its back, clear of what hits its front.
func _seat(b: Dictionary, c: Vector2) -> Vector2:
	var d: Vector2 = v._bug_dims(b)
	return c + Vector2(d.x * (0.24 if Rich.left(b.aim) else -0.24), -d.y * 0.2)


## The bomb on its zombie, over everything that is thrown at it: bigger as it fills, its lamp beating faster and faster.
func _bomb(ci: CanvasItem, b: Dictionary, z: Dictionary) -> void:
	var k: float = z.more / z.most
	var size := 0 if k <= 0.0 else mini(3, int(k * 3.0) + 1)
	var on := fmod(_time * (2.0 + 9.0 * (1.0 - z.t / z.time)), 1.0) < 0.5
	var p := _seat(b, v._middle(b, v._bug_air(b)))
	if not v.atk.view.has_point(p):
		return
	if Rich.has_fx("hh_limpet"):
		Rich.fx(ci, "hh_limpet", size, 2 if _swell.get(b.id, {"flash": 0.0}).flash > 0.0 else int(on), p, v.fx.base)
	else:
		Pix.disc(ci, p, (4 + 2 * size) * T, Ui.INK)
		Pix.disc(ci, p, (2 + size) * T, RED if on else Color("77172f"))


## Marks on one bug whose body is drawn at `c` (board px).
func on_bug(_ci: CanvasItem, _b: Dictionary, _c: Vector2) -> void:
	pass


## More chips for a unit's card: Card._fx(name, tip, good, left, strong) dictionaries.
func on_card(u: Dictionary) -> Array:
	var owed: float = D.stats(u.kind).get("passive", {}).get("dues", {}).get("chips", 0)
	return [Card._fx("Payday", "Pays %d chips if he is alive when the round ends." % int(owed), 1, -1.0, "%d%s" % [int(owed), Ui.CHIP])] if owed > 0.0 else []
