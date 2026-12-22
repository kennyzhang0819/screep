extends RefCounted
## View-only effects in board pixels: crisp shapes, no blur. Each effect is a short timeline
## whose shapes are a function of its progress (`fin` 0..1, `fout` 1..0), and its scatter is
## seeded so a particle keeps its place from frame to frame. Nothing here touches the sim.
## Every shape is drawn as pixel art by view/pix.gd.

const Pix := preload("res://view/pix.gd")

const WHITE := Color(1, 1, 1)
const HOT := Color("fff3c4")
const FLAME := Color("ffb347")
const EMBER := Color("e8501e")
const ASH := Color("8f8a86")
const SMOKE := Color("b9b4ae")
const MAX := 1800

## Timed effects: {k, p, t, life, rot, seed, col, s, delay, ...extra}
var effects: Array = []
## Free particles that move: {k, p, v, t, life, col, col2, s, g, drag, rot, spin, w}
var parts: Array = []
## Ground marks: {p, r, t, life, seed}
var marks: Array = []
## The board's draw transform (it carries the screen shake).
var base := Transform2D.IDENTITY


func clear() -> void:
	effects.clear()
	parts.clear()
	marks.clear()


# --- building blocks ---

func add(k: String, p: Vector2, life: float, o := {}) -> Dictionary:
	var e := o.duplicate()
	e.k = k
	e.p = p
	e.t = 0.0
	e.life = life
	e.rot = float(o.get("rot", randf() * TAU))
	e.seed = randi()
	e.col = o.get("col", WHITE)
	e.s = float(o.get("s", 10.0))
	e.delay = float(o.get("delay", 0.0))
	effects.append(e)
	return e


func part(k: String, p: Vector2, v: Vector2, life: float, o := {}) -> void:
	parts.append({
		"k": k, "p": p, "v": v, "t": 0.0, "life": life,
		"col": o.get("col", WHITE), "col2": o.get("col2", o.get("col", WHITE)),
		"s": float(o.get("s", 2.0)), "g": float(o.get("g", 0.0)), "drag": float(o.get("drag", 3.0)),
		"rot": float(o.get("rot", randf() * TAU)), "spin": float(o.get("spin", 0.0)), "w": float(o.get("w", 1.5)),
	})


func ring(p: Vector2, col: Color, from: float, to: float, life: float, w := 2.5, o := {}) -> void:
	var q := o.duplicate()
	q.col = col
	q.from = from
	q.to = to
	q.w = w
	add("ring", p, life, q)


# --- recipes ---

## Two flat triangles on the firing axis, long forward and short back, plus a puff of smoke.
func muzzle(p: Vector2, aim: float, col: Color, heavy := false, k := 1.0) -> void:
	var m := p + Vector2.from_angle(aim) * (20.0 if heavy else 15.0)
	add("flash", m, 0.15 if heavy else 0.13, {"rot": aim, "col": col, "len": (28.0 if heavy else 17.0) * k, "wid": (8.0 if heavy else 5.0) * k})
	add("puff", m, 0.34 if heavy else 0.28, {"rot": aim, "col": col, "n": 6 if heavy else 4, "reach": 13.0 if heavy else 7.0, "r": 2.6 if heavy else 1.6, "cone": 0.45})
	if heavy:
		add("sparks", m, 0.22, {"rot": aim, "col": FLAME, "n": 7, "reach": 26.0, "len": 6.0, "cone": 0.5})


## A thin ring and a spray of streaks that race out and shrink to nothing.
func impact(p: Vector2, dir: float, col: Color, scale := 1.0) -> void:
	add("burst", p, 0.24, {"rot": dir + PI, "col": col, "n": 6, "reach": 17.0 * scale, "len": 5.0 * scale, "ring": 7.0 * scale, "cone": 2.4})
	add("dots", p, 0.34, {"col": col, "n": 4, "reach": 11.0 * scale, "r": 1.8})


## Flash, a fast thin shockwave, a slower heavy ring, fire streaks cooling to ash, debris, shards
## riding the wave, then smoke that rises and thins.
func explode(p: Vector2, r: float) -> void:
	add("disc", p, 0.1, {"col": WHITE, "s": r * 0.55})
	add("disc", p, 0.18, {"col": HOT, "s": r * 0.42, "delay": 0.03})
	ring(p, WHITE, r * 0.25, r * 1.3, 0.2, 3.0)
	ring(p, FLAME, r * 0.2, r * 1.0, 0.42, 5.0)
	add("burst", p, 0.5, {"col": FLAME, "fire": true, "n": 14, "reach": r * 1.15, "len": r * 0.32, "ring": 0.0, "cone": TAU})
	add("dots", p, 0.55, {"col": ASH, "n": 9, "reach": r * 0.85, "r": 4.0, "inner": true})
	add("blades", p, 0.55, {"col": FLAME, "n": 10, "s": r})
	for i in 7:
		var off := Vector2.from_angle(randf() * TAU) * randf() * r * 0.5
		part("smoke", p + off, off * 0.8 + Vector2(0, -randf_range(18, 34)), randf_range(0.9, 1.5), {"col": SMOKE, "col2": Color(SMOKE, 0.0), "s": randf_range(r * 0.18, r * 0.3), "drag": 1.5})
	for i in 10:
		part("spark", p, Vector2.from_angle(randf() * TAU) * randf_range(160, 380), randf_range(0.3, 0.55), {"col": HOT, "col2": EMBER, "g": 320.0, "drag": 2.5, "w": 1.4})
	marks.append({"p": p, "r": r * 0.7, "t": 0.0, "life": 4.0, "seed": randi()})


## The bolt holds one jagged shape for its short life and thins out; every joint gets a bead.
func zap(from: Vector2, to: Vector2, links: Array, col: Color) -> void:
	_bolt(from, to, col, 0.3, 3.2, 3)
	add("burst", to, 0.3, {"col": col, "n": 10, "reach": 34.0, "len": 9.0, "ring": 22.0, "cone": TAU})
	add("disc", to, 0.12, {"col": WHITE, "s": 14.0})
	ring(to, col, 8.0, 46.0, 0.32, 3.0)
	add("flash", from, 0.12, {"rot": (to - from).angle(), "col": col, "len": 16.0, "wid": 6.0})
	var prev := to
	for at: Vector2 in links:
		_bolt(prev, at, col, 0.26, 2.2, 1)
		add("burst", at, 0.24, {"col": col, "n": 6, "reach": 18.0, "len": 5.0, "ring": 9.0, "cone": TAU})
		prev = at
	marks.append({"p": to, "r": 12.0, "t": 0.0, "life": 2.0, "seed": randi()})


func _bolt(a: Vector2, b: Vector2, col: Color, life: float, w: float, branches: int) -> void:
	var rng := RandomNumberGenerator.new()
	rng.randomize()
	var main := _crack(a, b, rng, 0.18)
	var paths: Array = [main]
	for i in branches:
		if main.size() < 6:
			break
		var at: Vector2 = main[rng.randi_range(2, main.size() - 3)]
		var dir := (b - a).rotated(rng.randf_range(-0.9, 0.9)) * rng.randf_range(0.2, 0.4)
		paths.append(_crack(at, at + dir, rng, 0.25))
	add("bolt", a, life, {"col": col, "paths": paths, "w": w})


## The arc letting go: a white flash, a hard shockwave and spokes thrown off the coil.
func discharge(p: Vector2, col: Color) -> void:
	add("disc", p, 0.12, {"col": WHITE, "s": 30.0})
	ring(p, WHITE, 10.0, 70.0, 0.25, 4.0)
	ring(p, col, 8.0, 50.0, 0.4, 3.0, {"delay": 0.04})
	add("spokes", p, 0.3, {"col": col.lightened(0.4), "n": 10, "r0": 14.0, "len": 30.0})
	for i in 4:
		static_arc(p, col)


func static_arc(c: Vector2, col: Color) -> void:
	var off := Vector2.from_angle(randf() * TAU) * randf_range(12.0, 20.0)
	_bolt(c + off * 0.4, c + off, col, 0.1, 1.2, 0)


## Death: the body breaks into spinning triangles, a ring, and a few streaks.
func shatter(p: Vector2, col: Color, r: float, big := false) -> void:
	add("disc", p, 0.1, {"col": WHITE, "s": r * 1.1})
	ring(p, col.lightened(0.35), r * 0.8, r * (3.6 if big else 2.6), 0.3, 3.0)
	add("burst", p, 0.3, {"col": col, "n": 10 if big else 7, "reach": r * 2.6, "len": r * 0.6, "ring": 0.0, "cone": TAU})
	for i in (16 if big else 8):
		part("shard", p, Vector2.from_angle(randf() * TAU) * randf_range(70, 210 if big else 160), randf_range(0.45, 0.7),
			{"col": col, "col2": col.darkened(0.35), "s": r * randf_range(0.22, 0.38), "g": 420.0, "spin": randf_range(-16, 16), "drag": 2.2})
	if big:
		ring(p, WHITE, r, r * 5.0, 0.45, 4.0, {"delay": 0.05})


## Dust kicked out low to both sides of a unit's feet as it plants them on Hold, most ahead.
func plant(p: Vector2, rx: float, side: float) -> void:
	var dust := Color(0.8, 0.74, 0.64, 0.9)
	for i in 8:
		var s := side if i < 5 else -side
		var v := Vector2(s * randf_range(45, 110), randf_range(-40, -10))
		part("dot", p + Vector2(s * rx * randf_range(0.5, 1.0), randf_range(-2, 2)), v, randf_range(0.25, 0.45),
			{"col": dust, "col2": Color(dust, 0.0), "s": randf_range(1.5, 3.0), "g": 160.0, "drag": 7.0})


# --- continuous emitters, called each frame ---


func chilled(p: Vector2, r: float, dt: float) -> void:
	# Frost flaking off a slowed enemy and trailing behind it.
	if randf() < 10.0 * dt:
		part("flake", p + Vector2.from_angle(randf() * TAU) * r * 0.6, Vector2(randf_range(-6, 6), randf_range(6, 18)), 0.7, {"col": Color("a5f3fc"), "col2": WHITE, "s": randf_range(1.4, 2.4), "spin": randf_range(-3, 3), "drag": 1.0})


func portal(c: Vector2, col: Color, busy: bool, dt: float) -> void:
	if randf() < (22.0 if busy else 7.0) * dt:
		var p := c + Vector2.from_angle(randf() * TAU) * randf_range(24.0, 40.0)
		part("dot", p, (c - p).orthogonal() * 2.2 + (c - p) * 1.6, 0.5, {"col": col.lightened(0.2), "s": 2.0, "drag": 0.2})


# --- update ---

func advance(dt: float) -> void:
	for e: Dictionary in effects:
		if e.delay > 0.0:
			e.delay -= dt
		else:
			e.t += dt
	effects = effects.filter(func(e: Dictionary) -> bool: return e.t < e.life)
	for q: Dictionary in parts:
		q.t += dt
		q.v.y += q.g * dt
		q.v *= exp(-q.drag * dt)
		q.p += q.v * dt
		q.rot += q.spin * dt
	parts = parts.filter(func(q: Dictionary) -> bool: return q.t < q.life)
	if parts.size() > MAX:
		parts = parts.slice(parts.size() - MAX)
	for m: Dictionary in marks:
		m.t += dt
	marks = marks.filter(func(m: Dictionary) -> bool: return m.t < m.life)


# --- drawing ---

func draw_over(ci: CanvasItem) -> void:
	for q: Dictionary in parts:
		if q.k == "smoke":
			_part(ci, q)
	for e: Dictionary in effects:
		if e.delay <= 0.0:
			_effect(ci, e)
	for q: Dictionary in parts:
		if q.k != "smoke":
			_part(ci, q)


## Fire colour cools from white-hot through orange to ash as the effect ages.
static func _fire(k: float) -> Color:
	if k < 0.35:
		return HOT.lerp(FLAME, k / 0.35)
	if k < 0.7:
		return FLAME.lerp(EMBER, (k - 0.35) / 0.35)
	return EMBER.lerp(ASH, (k - 0.7) / 0.3)


## Art pixels for a size in board units, at least one.
static func _n(v: float) -> int:
	return maxi(1, roundi(v / Pix.T))


func draw_ground(ci: CanvasItem) -> void:
	for m: Dictionary in marks:
		var a: float = (1.0 - m.t / m.life) * 0.28
		var rng := RandomNumberGenerator.new()
		rng.seed = m.seed
		var col := Color(0.2, 0.17, 0.15, a)
		Pix.disc(ci, m.p, m.r * 0.55, col)
		for i in 7:
			var off: Vector2 = Vector2.from_angle(rng.randf() * TAU) * m.r * rng.randf_range(0.3, 0.8)
			Pix.dot(ci, m.p + off, _n(m.r * rng.randf_range(0.2, 0.4)), col)


func _effect(ci: CanvasItem, e: Dictionary) -> void:
	var fin: float = e.t / e.life
	var fout := 1.0 - fin
	var finpow := 1.0 - pow(fout, 3.0)
	var col: Color = e.col
	var rng := RandomNumberGenerator.new()
	rng.seed = e.seed
	match e.k:
		"ring":
			Pix.ring(ci, e.p, lerpf(e.from, e.to, finpow), Color(col, minf(1.0, fout * 2.0)), _n(e.w * fout * 0.8), 1.0, true)
		"disc":
			Pix.disc(ci, e.p, e.s * (0.5 + 0.5 * fout), Color(col, fout), true)
		"flash":
			var c := col.lightened(0.6).lerp(col, fin)
			Pix.tri(ci, e.p, e.rot, Pix.T + e.wid * fout, e.len * fout, c)
			Pix.tri(ci, e.p, e.rot + PI / 2.0, Pix.T + e.wid * 0.5 * fout, e.len * 0.25 * fout, c)
			Pix.tri(ci, e.p, e.rot - PI / 2.0, Pix.T + e.wid * 0.5 * fout, e.len * 0.25 * fout, c)
		"puff":
			var c := col.lightened(0.5).lerp(SMOKE, fin)
			for i in int(e.n):
				var d: Vector2 = Vector2.from_angle(e.rot + rng.randf_range(-e.cone, e.cone)) * e.reach * rng.randf_range(0.4, 1.0)
				var n := _n(e.r * 1.6 * fout * rng.randf_range(0.7, 1.3))
				if fout > 0.15:
					Pix.dot(ci, e.p + d * finpow, n, c)
		"sparks", "burst":
			var c: Color = _fire(fin) if e.get("fire", false) else WHITE.lerp(col, minf(1.0, fin * 1.6))
			var ring_r: float = e.get("ring", 0.0)
			if ring_r > 0.0 and fin < 0.5:
				var k := fin / 0.5
				Pix.ring(ci, e.p, ring_r * k + Pix.T, Color(c, 1.0 - k), 1, 1.0, true)
			for i in int(e.n):
				var a: float = rng.randf() * TAU if e.cone >= TAU else e.rot + rng.randf_range(-e.cone / 2.0, e.cone / 2.0)
				var d := Vector2.from_angle(a)
				var start: Vector2 = e.p + d * e.reach * finpow * rng.randf_range(0.6, 1.0)
				Pix.line(ci, start, start + d * e.len * fout, c)
		"dots":
			var c := col.lightened(0.2).lerp(col, fin)
			for i in int(e.n):
				var d: Vector2 = Vector2.from_angle(rng.randf() * TAU) * e.reach * rng.randf_range(0.3, 1.0)
				var n := _n(e.r * 1.4 * fout + 1.0)
				Pix.dot(ci, e.p + d * (0.2 + finpow), n, c)
				if e.get("inner", false):
					Pix.dot(ci, e.p + d * finpow * 0.5, n, c)
		"blades":
			var c := _fire(fin * 0.8)
			var r: float = e.s * (0.25 + 0.8 * finpow)
			for i in int(e.n):
				var a := rng.randf() * TAU
				var at: Vector2 = e.p + Vector2.from_angle(a) * r
				var l: float = (e.s * 0.35 * rng.randf_range(0.5, 1.0) + 4.0) * fout
				var side := Vector2.from_angle(a + PI / 2.0) * l
				Pix.line(ci, at - side, at + side, c)
		"bolt":
			var c: Color = col.lerp(WHITE, fin)
			var main := true
			for pts: PackedVector2Array in e.paths:
				Pix.polyline(ci, pts, c, 2 if main and fin < 0.5 else 1)
				main = false
		"spokes":
			for i in int(e.n):
				var d := Vector2.from_angle(i * TAU / e.n + fin * 0.6)
				var start: Vector2 = e.p + d * (e.r0 + finpow * 16.0)
				Pix.line(ci, start, start + d * e.len * fout, col.lightened(0.3))


func _part(ci: CanvasItem, q: Dictionary) -> void:
	var fin: float = q.t / q.life
	var fout := 1.0 - fin
	var col: Color = q.col.lerp(q.col2, fin)
	match q.k:
		"dot", "flake":
			Pix.dot(ci, q.p, _n(q.s * 1.5 * fout + 1.0), col)
		"smoke":
			Pix.disc(ci, q.p, maxf(Pix.T, q.s * (0.6 + 0.6 * fin)), Color(col, col.a * 0.55), true)
		"spark":
			Pix.line(ci, q.p - q.v * 0.025, q.p, col)
		"shard":
			Pix.dot(ci, q.p, _n(q.s * (0.6 + 0.6 * fout)), col)


func _crack(a: Vector2, b: Vector2, rng: RandomNumberGenerator, rough: float) -> PackedVector2Array:
	var pts := PackedVector2Array([a, b])
	var off := a.distance_to(b) * rough
	for gen in 3:
		var next := PackedVector2Array()
		for i in pts.size() - 1:
			var side := (pts[i + 1] - pts[i]).orthogonal().normalized()
			next.append(pts[i])
			next.append((pts[i] + pts[i + 1]) / 2.0 + side * rng.randf_range(-off, off))
		next.append(pts[-1])
		pts = next
		off *= 0.5
	return pts
