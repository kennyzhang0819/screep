extends RefCounted
## Blood Scent and those who sleep below the land (sim/clash_side.gd), on the board: a drop beside whoever attacks faster for it, that
## grows with every step, and the ground that shakes before a sleeper comes up. View only; view/kits.gd calls the hooks.

const Pix := preload("res://view/pix.gd")
const Rich := preload("res://view/rich.gd")
const R := preload("res://sim/rounds_defs.gd")
const TILE := 48.0
const T := Pix.T
const INK := Color("1e1218")
const BLOOD := [Color("bd2d39"), Color("d63a3e"), Color("ea4b43"), Color("ff6247"), Color("ff7d52")] # by step
const HOWL := 0.7 # seconds all of them flare up at a new step
const EARTH := [Color("2a1a14"), Color("54301f"), Color("80502e")]
const STEPS := 5

var v: Node2D
var _time := 0.0
var _howl := INF # seconds since the last step


func clear() -> void:
	_howl = INF


func tick(dt: float) -> void:
	_time += dt
	_howl += dt
	if not "asleep" in v.sim or not Rich.on:
		return
	var room: float = minf(1.0, v.atk._room())
	for r: Dictionary in v.sim.rising:
		var k: float = 1.0 - r.t / r.time
		v._shake = maxf(v._shake, 1.0 + 4.0 * k)
		if randf() < (20.0 + 70.0 * k) * dt * room:
			var at: Vector2 = v.px(r.pos) + Vector2.from_angle(randf() * TAU) * TILE * (0.4 + 1.6 * k) * sqrt(randf()) * Vector2(1.0, 0.6)
			v.atk.dust(at, "stone" if randf() < 0.5 else "leather", 2, 90.0 + 120.0 * k, {"life": 0.5, "g": 420.0, "lift": -90.0 - 80.0 * k})
			if randf() < 0.4:
				v.atk.puffs(at, 1, 40.0, {"col": "leather", "small": true, "life": 0.6})
	if v.sim.scent <= 0:
		return
	for u: Dictionary in v.sim.units:
		if u.hp > 0.0 and v.sim.keen(u) and v._on_screen(u) and randf() < 1.2 * v.sim.scent * dt * room:
			v.atk.dust(v.px(v._unit_drawn(u)) + Vector2(0, v._unit_dims(u).y * 0.2), "red", 1, 30.0, {"life": 0.7, "lift": -70.0, "wide": v._unit_dims(u).x * 0.35})


func tints(u: Dictionary) -> bool:
	return "asleep" in v.sim and v.sim.scent > 0 and v.sim.keen(u)


## How much redder one who has the scent is drawn, and for a moment brighter as it gets stronger.
func tint(_u: Dictionary) -> Color:
	var k: float = v.sim.scent / float(STEPS)
	var hot := maxf(0.0, 1.0 - _howl / HOWL)
	return Color(1.0 + 0.22 * k + 1.2 * hot, 1.0 - 0.2 * k + 0.3 * hot, 1.0 - 0.22 * k + 0.2 * hot)


func event(e: Dictionary) -> bool:
	match e.type:
		"scent":
			_howl = 0.0
			for u: Dictionary in v.sim.units:
				if u.hp <= 0.0 or not v.sim.keen(u) or not v._on_screen(u):
					continue
				var at: Vector2 = v.px(v._unit_drawn(u))
				v.fx.ring(at, BLOOD[mini(e.step, STEPS) - 1], 6.0, TILE * (0.7 + 0.12 * e.step), 0.4, 3.0)
				if Rich.on:
					v.atk.dust(at, "red", 3 + e.step, 150.0, {"life": 0.5, "lift": -60.0, "g": 160.0})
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


func _breach(e: Dictionary) -> void:
	var at: Vector2 = v.px(e.pos)
	v._shake = maxf(v._shake, 12.0)
	v._texts.append({"pos": at - Vector2(0, TILE * 2.3), "text": v._name(e.kind), "col": Color("ffcb6b"), "t": 0.0})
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
	if v.sim.scent <= 0:
		return
	if v.drawer != null:
		v.drawer.glow()
		return
	var k: float = v.sim.scent / float(STEPS)
	var hot := maxf(0.0, 1.0 - _howl / HOWL)
	for u: Dictionary in v.sim.units:
		if u.hp <= 0.0 or not v._on_screen(u) or not v.sim.keen(u):
			continue
		var d: Vector2 = v._unit_dims(u)
		var c: Vector2 = v.stands(u) + Vector2(0, d.y * 0.5 - 3 * T)
		var col: Color = BLOOD[v.sim.scent - 1]
		Pix.oval(ci, c, d.x * (0.42 + 0.12 * k), d.x * (0.2 + 0.06 * k), Color(col, 0.16 + 0.26 * k + 0.3 * hot))
		Pix.ring(ci, c, d.x * (0.44 + 0.12 * k), Color(col, 0.35 + 0.45 * k), 1 + v.sim.scent / 3, 0.48)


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


func draw_over(_ci: CanvasItem) -> void:
	pass


## Beside the bars: a drop that grows with every step.
func draw_air(ci: CanvasItem) -> void:
	if not "asleep" in v.sim or v.sim.scent <= 0 or not v.kits.marks():
		return
	var n: int = mini(v.sim.scent, STEPS)
	var big := maxf(0.0, 1.0 - _howl / 0.35)
	for u: Dictionary in v.sim.units:
		if u.hp <= 0.0 or not v._on_screen(u) or not v.sim.keen(u):
			continue
		var d: Vector2 = v._unit_dims(u)
		var top: Vector2 = v.px(v._unit_drawn(u)) - Vector2(0, d.y * 0.5 + 2 * T + Rich.head(u.kind))
		_drop(ci, top + Vector2(maxf(10 * T, d.x * 0.7) * 0.5 + (3 + n / 2) * T, T), n, 1.0 + big)


static var _drawn := {} # n -> picture


## A drop of blood round `at`, 3 art pixels wide at the first step and 5 or 7 later.
func _drop(ci: CanvasItem, at: Vector2, n: int, s: float) -> void:
	if not _drawn.has(n):
		var half := 1 + n / 2 # of its round part
		var tail := 1 + (n + 1) / 2
		var img := Image.create_empty(half * 2 + 3, half * 2 + tail + 3, false, Image.FORMAT_RGBA8)
		for pass_by in 2:
			for y in half * 2 + 1 + tail:
				var wide := y * half / tail if y < tail else half if absi(y - tail - half) < half else half - 1
				if pass_by == 0:
					img.fill_rect(Rect2i(half - wide, y, wide * 2 + 3, 3), INK)
				else:
					img.fill_rect(Rect2i(half - wide + 1, y + 1, wide * 2 + 1, 1), BLOOD[n - 1])
		if n > 1:
			img.set_pixel(half, tail + half, BLOOD[n - 1].lightened(0.6))
		_drawn[n] = ImageTexture.create_from_image(img)
	var size: Vector2 = _drawn[n].get_size() * T * s
	ci.draw_texture_rect(_drawn[n], Rect2(Pix.snap(at - size / 2.0), size), false, Color(1, 1, 1, v._bar_seen))


func on_card(u: Dictionary) -> Array:
	if not "asleep" in v.sim or v.sim.scent <= 0 or not v.sim.keen(u):
		return []
	var more := "+%d%%" % roundi(v.sim.scented() * 100.0)
	return [v.card._fx("Blood Scent", "%s attack speed: %d of %d units are gone." % [more, v.sim.lost, v.sim.began], 1, -1.0, more)]
