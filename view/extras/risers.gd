extends RefCounted
## Whoever comes up from below the land, on the board: the sleepers and the Mega Beast (sim/clash_side.gd). The ground shakes and cracks
## before either. For the Mega Beast embers run together from wherever his army fell, he climbs out of the crack, and he goes down as
## he came. View only; view/kits.gd calls the hooks.

const Pix := preload("res://view/pix.gd")
const Rich := preload("res://view/rich.gd")
const R := preload("res://sim/rounds_defs.gd")
const TILE := 48.0
const T := Pix.T
const INK := Color("1e1218")
const EARTH := [Color("2a1a14"), Color("54301f"), Color("80502e")]
const EMBER := [Color("8f1f22"), Color("e8581c"), Color("ffb23c"), Color("fff0b0")]
const CLIMB := 0.8 # seconds of his rise in which he is seen climbing out
const FALL := 0.75 # seconds he takes to go down
const LIES := 0.9 # and lies there before he falls to ash
const LEAST := 0.12 # part of the way up at which embers start
const MOST := 90 # places that are remembered

var v: Node2D
var _time := 0.0
var _graves: Array = [] # where the units of this side fell, in board units
var _face := {} # id of a Mega Beast -> which way it looks
var _dying: Array = [] # {look, at, left, t}


func clear() -> void:
	_graves.clear()
	_face.clear()
	_dying.clear()


func tick(dt: float) -> void:
	_time += dt
	if not "asleep" in v.sim or not Rich.on:
		return
	var room: float = minf(1.0, v.atk._room())
	for r: Dictionary in v.sim.rising:
		var k: float = 1.0 - r.t / r.time
		var mega: bool = r.unit.has("mega")
		v._shake = maxf(v._shake, 1.0 + (6.0 if mega else 4.0) * k)
		if randf() < (20.0 + 70.0 * k) * dt * room:
			var at: Vector2 = v.px(r.pos) + Vector2.from_angle(randf() * TAU) * TILE * (0.4 + (2.6 if mega else 1.6) * k) * sqrt(randf()) * Vector2(1.0, 0.6)
			v.atk.dust(at, "stone" if randf() < 0.5 else "leather", 2, 90.0 + 120.0 * k, {"life": 0.5, "g": 420.0, "lift": -90.0 - 80.0 * k})
			if randf() < 0.4:
				v.atk.puffs(at, 1, 40.0, {"col": "leather", "small": true, "life": 0.6})
	for u: Dictionary in v.sim.units:
		if u.has("mega"):
			_face[u.id] = u.face
	for d: Dictionary in _dying:
		d.t += dt
		if d.t > FALL and randf() < 60.0 * dt * room:
			v.atk.dust(d.at + Vector2(randf_range(-2.2, 2.2), randf_range(0.2, 1.0)) * TILE, "fire" if randf() < 0.6 else "red", 2, 60.0, {"life": 0.8, "lift": -90.0})
	for d: Dictionary in _dying:
		if d.t >= FALL + LIES:
			_to_ash(d.at)
	_dying = _dying.filter(func(d: Dictionary) -> bool: return d.t < FALL + LIES)


func _to_ash(at: Vector2) -> void:
	v._shake = maxf(v._shake, 5.0)
	for col: String in ["fire", "red", "leather"]:
		v.atk.dust(at + Vector2(0, TILE * 0.5), col, 34, 230.0, {"life": 1.1, "g": 60.0, "lift": -120.0, "wide": TILE * 2.0})
	v.atk.puffs(at + Vector2(0, TILE * 0.6), 14, 130.0, {"col": "leather", "wide": TILE * 1.8, "life": 1.0})


func event(e: Dictionary) -> bool:
	match e.type:
		"down":
			if e.kind == _mega():
				_go_down(e)
				return false
			if _graves.size() < MOST:
				_graves.append(v.px(e.pos))
		"gather":
			v.fx.ring(v.px(e.pos), EMBER[2], TILE * 6.0, 10.0, float(e.time) * 0.8, 4.0)
			v._shake = maxf(v._shake, 5.0)
			return true
		"sleep":
			if Rich.on:
				v.atk._dig(v.px(e.pos))
				v.atk._quake(v.px(e.pos) + Vector2(0, TILE * 0.3), TILE * 1.2)
			return true
		"stir":
			v.fx.ring(v.px(e.pos), Color("ffcb6b"), TILE * 3.2, 10.0, float(e.time) * 0.8, 3.0)
			v._shake = maxf(v._shake, 3.0)
			return true
		"breach":
			_breach(e)
			return true
	return false


## The kind of the Mega Beast of the side at hand, "" for none.
func _mega() -> String:
	return R.PACKS[v.sim.who.pack].get("mega", {}).get("kind", "") if "asleep" in v.sim and v.sim.who.has("pack") else ""


func _go_down(e: Dictionary) -> void:
	if not Rich.on:
		return
	var look := R.mega_look(R.PACKS[v.sim.who.pack].mega, v.sim.points)
	_dying.append({"look": look, "at": v.px(e.pos), "left": Rich.left(_face.get(e.id, v.sim.ahead.angle())), "t": 0.0})
	v._shake = maxf(v._shake, 14.0)


func _breach(e: Dictionary) -> void:
	var at: Vector2 = v.px(e.pos)
	var mega: bool = e.kind == _mega()
	v._shake = maxf(v._shake, 18.0 if mega else 12.0)
	if mega:
		v.fx.ring(at, EMBER[3], 20.0, TILE * 8.0, 0.8, 7.0)
	v._texts.append({"pos": at - Vector2(0, TILE * (4.0 if mega else 2.3)), "text": v._name(e.kind), "col": Color("ffcb6b"), "t": 0.0})
	for i in 2:
		v.fx.ring(at, [Color("ffe88a"), Color("d6a566")][i], 12.0, TILE * (4.6 - 1.6 * i), 0.55 + 0.15 * i, 5.0)
	if not Rich.on:
		return
	v.atk._quake(at + Vector2(0, TILE * 0.4), TILE * 3.4)
	for i in 10: # the ground stands up round him
		var a := i * TAU / 10.0
		v.atk._fxs("spikes", at + Vector2(cos(a), sin(a) * 0.55) * TILE * 1.7, 0.5, {"delay": i % 3 * 0.03, "s": randf_range(1.1, 1.5), "sand": false})
	v.atk.dust(at, "leather", 40, 330.0, {"life": 0.9, "g": 460.0, "lift": -190.0, "wide": TILE})
	v.atk.dust(at, "stone", 26, 300.0, {"life": 0.9, "g": 480.0, "lift": -210.0, "wide": TILE})
	v.atk.puffs(at, 14, 190.0, {"col": "leather", "wide": TILE, "life": 1.0})


func draw_zone(_ci: CanvasItem, _z: Dictionary) -> bool:
	return false


func draw_floor(ci: CanvasItem) -> void:
	if not "asleep" in v.sim:
		return
	for u: Dictionary in v.sim.asleep:
		_mound(ci, u)
	for r: Dictionary in v.sim.rising:
		_crack(ci, r)
	for d: Dictionary in _dying:
		var n := Rich.count(d.look, "die")
		Rich.draw(ci, d.look, "die", mini(n - 1, int(d.t / FALL * n)), _stand(d.look, d.at), d.left, v.fx.base, Color.WHITE.lerp(Color(0.62, 0.42, 0.4), clampf((d.t - FALL) / LIES, 0.0, 1.0)))


## The middle of his picture when he stands at `at`.
func _stand(look: String, at: Vector2) -> Vector2:
	return at - Vector2(0, v.rise({"kind": _mega(), "look": look, "mega": true}))


## Where one of them went under: broken earth that breathes.
func _mound(ci: CanvasItem, u: Dictionary) -> void:
	var c: Vector2 = v.px(u.pos) + Vector2(0, 8 * T)
	var wide: float = Rich.dims(u.kind).x * 0.36 if Rich.has(u.kind) else TILE
	var rise: float = (0.5 + 0.5 * sin(_time * 1.6 + u.id)) * 1.5 * T
	Pix.oval(ci, c, wide, wide * 0.5, Color(EARTH[0], 0.75))
	Pix.oval(ci, c - Vector2(0, 2 * T + rise), wide * 0.84, wide * 0.38, Color(EARTH[1], 0.95))
	Pix.oval(ci, c - Vector2(wide * 0.08, 4 * T + rise), wide * 0.58, wide * 0.22, Color(EARTH[2], 0.9))
	for i in 5:
		var a: float = i * 1.3 + u.id
		Pix.line(ci, c - Vector2(0, 3 * T + rise) + Vector2(cos(a), sin(a) * 0.4) * wide * 0.2, c - Vector2(0, 2 * T + rise) + Vector2(cos(a + 0.3), sin(a + 0.3) * 0.42) * wide * 0.72, Color(EARTH[0], 0.9), 1)


## The ground gives way over one on his way up: cracks that run out and glow, wider the nearer he is.
func _crack(ci: CanvasItem, r: Dictionary) -> void:
	var k: float = clampf(1.0 - r.t / r.time, 0.0, 1.0)
	var c: Vector2 = v.px(r.pos) + Vector2(0, 6 * T) + Vector2(sin(_time * 71.0), 0) * T * k
	var far := TILE * (0.9 + 2.3 * sqrt(k))
	Pix.oval(ci, c, far * 0.72, far * 0.38, Color(EARTH[0], 0.4 + 0.45 * k))
	Pix.oval(ci, c, far * 0.34 * k, far * 0.18 * k, Color("ff9d2e", 0.75 * k))
	Pix.ring(ci, c, TILE * 3.2 * (1.0 - 0.75 * fmod(k * 2.0, 1.0)), Color("ffcb6b", 0.7), 2, 0.5)
	for i in 9:
		var a: float = i * TAU / 9.0 + fmod(r.unit.id * 0.7 + i * 1.7, 0.5)
		var mid := c + Vector2(cos(a), sin(a) * 0.5) * far * 0.55
		var end := c + Vector2(cos(a + 0.35), sin(a + 0.35) * 0.5) * far * (0.85 + 0.2 * (i % 3))
		for w: Array in [[7, INK, 1.0], [3, Color("ffb23c"), minf(1.0, 0.3 + k)]]:
			Pix.line(ci, c, mid, Color(w[1], w[2]), w[0])
			Pix.line(ci, mid, end, Color(w[1], w[2]), maxi(1, w[0] - 2))


## Embers run together over the land, and he climbs out of the crack.
func draw_over(ci: CanvasItem) -> void:
	if not "asleep" in v.sim:
		return
	for r: Dictionary in v.sim.rising:
		if not r.unit.has("mega"):
			continue
		var k: float = clampf(1.0 - r.t / r.time, 0.0, 1.0)
		var at: Vector2 = v.px(r.pos)
		for i in _graves.size():
			var start: float = LEAST + 0.3 * fmod(i * 0.618, 1.0)
			var go := clampf((k - start * 0.5) / (0.92 - start * 0.5), 0.0, 1.0)
			if go <= 0.0 or go >= 1.0:
				continue
			for j in 4:
				var back := maxf(0.0, go - j * 0.035)
				var p: Vector2 = (_graves[i] as Vector2).lerp(at, back * back) - Vector2(sin(back * PI * 2.0 + i) * TILE * 0.5, sin(back * PI) * TILE * (1.0 + fmod(i * 0.37, 1.0)))
				Pix.dot(ci, p, 3 - j / 2, EMBER[3 - j])
		if r.t < CLIMB and Rich.on:
			var look: String = r.unit.get("look", r.unit.kind)
			var n := Rich.count(look, "rise")
			Rich.draw(ci, look, "rise", mini(n - 1, int((1.0 - r.t / CLIMB) * n)), _stand(look, at) + Vector2(sin(_time * 83.0) * T, 0), Rich.left(v.sim.most_of_them(r.pos)), v.fx.base)


func draw_air(_ci: CanvasItem) -> void:
	pass


func on_card(_u: Dictionary) -> Array:
	return []
