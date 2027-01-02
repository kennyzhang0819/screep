extends RefCounted
## What the bosses do from far off (sim/kit_wrath.gd), on the board: cracks where spikes are about to come, rock and bone that break out of the
## ground and sink back, Slag's lumps on their way and Cinder's beam. Everything is drawn where and when it hits. View only; view/kits.gd calls the hooks.

const Pix := preload("res://view/pix.gd")
const Rich := preload("res://view/rich.gd")
const Wrath := preload("res://sim/kit_wrath.gd")
const TILE := 48.0
const T := Pix.T
const UP := 0.62 # seconds a spike is there
const OUT := [0.03, 0.07, 0.13, 0.22, 0.32, 0.42, 0.49, 0.56] # when each of its frames gives way to the next
const CRACK := Color("120d0b")
const CRACK_LIT := Color("8a7058")
const MARROW := Color("8d6a62")
const EMBER := Color("ff8f22")
const HIGH := 5.5 # tiles a lump flies over the middle of its way
const BEAM := [Color("8c1e10"), Color("dd4a10"), Color("ff8f22"), Color("ffd65c"), Color("fffbe2")]
const WIDE := [17, 13, 9, 5, 2] # art pixels of each, for half a tile on either side

var v: Node2D
var _time := 0.0
var _spikes: Array = [] # {p, t, kind, row, flip}


func clear() -> void:
	_time = 0.0
	_spikes.clear()


static func mine(z: Dictionary) -> bool:
	return z.kind in Wrath.NAMES


## Seconds since it began, as it is drawn now.
func _gone(z: Dictionary) -> float:
	return z.time - z.t - v.lag


func tick(dt: float) -> void:
	_time += dt
	for s: Dictionary in _spikes:
		s.t += dt
	_spikes = _spikes.filter(func(s: Dictionary) -> bool: return s.t < UP)
	if not Rich.on:
		return
	var room: float = minf(1.0, v.atk._room())
	for z: Dictionary in v.sim.zones:
		if not mine(z):
			continue
		var gone := _gone(z)
		match z.kind:
			"fissure", "spiral":
				if gone < z.lands and randf() < 26.0 * dt * room: # the ground stirs where it will break
					var n := int(randf() * _cracked(z, gone))
					v.atk.dust(v.px(z.spots[n]), "stone" if z.kind == "fissure" else "white", 1, 60.0, {"life": 0.4, "g": 260.0, "lift": -70.0, "s": 1})
			"lobs":
				for i in z.spots.size():
					var k: float = (gone - z.when[i] + z.fuse) / z.fuse
					if k > 0.0 and k < 1.0 and randf() < 30.0 * dt * room:
						v.atk.dust(_flies(z, i, k), "fire", 1, 30.0, {"life": 0.4, "lift": -20.0})
				if gone < z.lands and randf() < 40.0 * dt * room:
					_breathes_in(z)
			"swathe":
				if gone < z.lands:
					if randf() < 50.0 * dt * room:
						_breathes_in(z)
				else:
					var b: Vector2 = v.px(z.to)
					for i in int(60.0 * dt * room + randf()):
						v.atk.dust(b, "fire", 1, 190.0, {"life": 0.5, "lift": -90.0, "g": 160.0, "wide": 10.0})
					if randf() < 24.0 * dt * room:
						v.atk.puffs(b, 1, 60.0, {"small": true, "wide": 8.0, "life": 0.5})
					v._shake = maxf(v._shake, 1.5)


## Embers that are drawn into his mouth.
func _breathes_in(z: Dictionary) -> void:
	var to := _mouth(z)
	var from := to + Vector2.from_angle(randf() * TAU) * randf_range(0.8, 1.8) * TILE
	v.atk.dust(from, "fire", 1, from.distance_to(to) * 2.6, {"dir": (to - from).angle(), "cone": 0.1, "life": 0.34, "drag": 0.0})


func _mouth(z: Dictionary) -> Vector2:
	var u: Dictionary = v.sim.find(z.owner)
	return v.atk.unit_tip(u) if z.kind == "swathe" and u.has("face") else v.px(z.from)


func event(e: Dictionary) -> bool:
	if not e.type in ["cast", "erupt"]:
		return false
	if e.type == "cast":
		return e.ability in Wrath.NAMES # the pose and what the ground does tell it
	var at: Vector2 = v.px(e.pos)
	if e.kind == "lobs":
		if Rich.on:
			v.atk.blast(at, TILE * 1.5, "fire")
			v.atk.dust(at, "stone", 9, 260.0, {"life": 0.7, "g": 440.0, "lift": -150.0, "wide": 12.0})
		v._shake = maxf(v._shake, 3.5)
		return true
	_spikes.append({"p": at, "t": 0.0, "kind": "spike_rock" if e.kind == "fissure" else "spike_bone", "row": int(e.n) % 3, "flip": int(e.n) % 2 == 1})
	if Rich.on:
		v.atk.dust(at, "earth" if e.kind == "fissure" else "white", 4 if e.kind == "fissure" else 2, 170.0, {"life": 0.5, "g": 420.0, "lift": -120.0, "wide": 8.0})
		if e.kind == "fissure" or int(e.n) % 3 == 0:
			v.atk.puffs(at, 1, 70.0, {"col": "earth", "small": true, "wide": 10.0, "life": 0.5})
	v._shake = maxf(v._shake, 4.0 if e.kind == "fissure" and e.n == 0 else 1.5)
	return true


# --- what is about to come ---

## How many of its spots the cracks have reached.
static func _cracked(z: Dictionary, gone: float) -> int:
	return clampi(int(z.spots.size() * gone / (z.lands * 0.8)), 0, z.spots.size())


func draw_zone(ci: CanvasItem, z: Dictionary) -> bool:
	if not mine(z):
		return false
	var gone := _gone(z)
	if z.kind in ["fissure", "spiral"]:
		for i in _cracked(z, gone):
			if gone < z.when[i] + UP * 0.8:
				_crack(ci, v.px(z.spots[i]), z.radius * TILE * (0.9 if z.kind == "fissure" else 0.7), i, CRACK_LIT if z.kind == "fissure" else MARROW)
	elif z.kind == "lobs":
		for i in z.spots.size():
			var left: float = z.when[i] - gone
			if left <= 0.0 or gone < z.lands * 0.3:
				continue
			var at: Vector2 = v.px(z.spots[i])
			var r: float = z.radius * TILE
			var k := clampf(1.0 - left / z.fuse, 0.0, 1.0)
			Pix.oval(ci, at, r * (0.25 + 0.45 * k), r * (0.18 + 0.32 * k), Color(0, 0, 0, 0.25 + 0.25 * k))
			Pix.ring(ci, at, r, EMBER, 1, 1.0, true)
	return true


## The ground split in three at one spot; always the same there.
func _crack(ci: CanvasItem, at: Vector2, r: float, n: int, lit: Color) -> void:
	for j in 3:
		var turn := n * 1.9 + j * TAU / 3.0
		var mid := at + Vector2.from_angle(turn) * r * 0.5
		var end := mid + Vector2.from_angle(turn + (0.7 if (n + j) % 2 == 0 else -0.7)) * r * 0.5
		Pix.line(ci, at + Vector2(0, T), mid + Vector2(0, T), lit)
		Pix.line(ci, at, mid, CRACK, 2)
		Pix.line(ci, mid, end, CRACK)


func draw_floor(_ci: CanvasItem) -> void:
	pass


func draw_over(_ci: CanvasItem) -> void:
	pass


# --- what hits ---

## Where a lump is, `k` of its way.
func _flies(z: Dictionary, i: int, k: float) -> Vector2:
	return v.px(z.from).lerp(v.px(z.spots[i]), k) - Vector2(0, sin(k * PI) * HIGH * TILE)


## Over the flyers too, for it hits them as well.
func draw_air(ci: CanvasItem) -> void:
	_spikes.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return a.p.y < b.p.y)
	for s: Dictionary in _spikes:
		if not v.atk.view.has_point(s.p):
			continue
		if not Rich.has_fx(s.kind):
			Pix.tri(ci, s.p, -PI / 2.0, T * 5, TILE * sin(s.t / UP * PI), CRACK_LIT)
			continue
		var f := 0
		while f < OUT.size() and s.t >= OUT[f]:
			f += 1
		Rich.fx(ci, s.kind, s.row, f, s.p - Vector2(0, 14 * T), v.fx.base, s.flip)
	for z: Dictionary in v.sim.zones:
		if z.kind == "lobs":
			_draw_lumps(ci, z)
		elif z.kind == "swathe":
			_draw_beam(ci, z)


func _draw_lumps(ci: CanvasItem, z: Dictionary) -> void:
	var gone := _gone(z)
	for i in z.spots.size():
		var k: float = (gone - z.when[i] + z.fuse) / z.fuse
		if k <= 0.0 or k >= 1.0:
			continue
		var at := _flies(z, i, k)
		if Rich.has_fx("slag_lump"):
			Rich.fx(ci, "slag_lump", 0, posmod(int(k * 13.0) + i * 3, 8), at, v.fx.base, z.side < 0.0)
		else:
			Pix.disc(ci, at, 8 * T, EMBER)


func _draw_beam(ci: CanvasItem, z: Dictionary) -> void:
	var gone := _gone(z)
	var a := _mouth(z)
	if gone < z.lands:
		# One thin line where it will begin, for the second half of the breath he draws.
		if gone > z.lands * 0.5:
			Pix.line(ci, a.lerp(v.px(z.to), 0.12), v.px(z.to), BEAM[2] if int(_time * 20.0) % 2 == 0 else BEAM[1])
		return
	var k := clampf((gone - z.lands) / (z.time - z.lands), 0.0, 1.0)
	var b: Vector2 = v.px(z.from + Wrath._way(z.aim + z.arc * (k - 0.5), z.side) * z.reach)
	var breath := minf(1.0, minf((gone - z.lands) / 0.1, (z.time - gone) / 0.12)) # it opens and shuts
	for i in BEAM.size():
		var w := int((WIDE[i] + (int(_time * 30.0) + i) % 2) * breath)
		if w > 0:
			Pix.line(ci, a, b, BEAM[i], w)
	var way := (b - a).normalized()
	var far := a.distance_to(b)
	for i in 7: # knots of fire that run along it
		var at := a + way * far * fmod(i / 7.0 + _time * 2.2, 1.0) + way.orthogonal() * sin(i * 2.4 + _time * 30.0) * 5 * T
		Pix.dot(ci, at, 3, BEAM[3] if i % 2 == 0 else BEAM[4])
	for i in BEAM.size():
		Pix.disc(ci, a, (WIDE[i] * 0.5 + 2.0) * T * breath, BEAM[i])
		Pix.oval(ci, b, WIDE[i] * 0.8 * T * breath, WIDE[i] * 0.55 * T * breath, BEAM[i])


func on_card(_u: Dictionary) -> Array:
	return []
