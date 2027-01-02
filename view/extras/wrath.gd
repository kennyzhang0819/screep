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
const SPLIT := Color("f2c98c") # the same over whoever stands on it
const SPLIT_BONE := Color("f0a79c")
const EMBER := Color("ff8f22")
const HIGH := 5.5 # tiles a lump flies over the middle of its way
const BEAM := [Color("8c1e10"), Color("dd4a10"), Color("ff8f22"), Color("ffd65c"), Color("fffbe2")]
const WIDE := [18, 14, 10, 6, 3] # art pixels of each, for half a tile on either side
const DARK := Color("1c0508") # round all that burns, so that it stands out from a crowd
const CAUGHT := 0.34 # seconds of the flash on whom the beam gets to
const LANDS := 0.5 # and of the burst of a lump

var v: Node2D
var _time := 0.0
var _spikes: Array = [] # {p, t, kind, row, flip}
var _bursts: Array = [] # {p, t}: lumps that have just landed
var _flashes: Array = [] # {p, t}: whom the beam has got to
var _rows := {} # one attack -> _next_of it
var _been := {} # id of who burns with it -> the ids of those his beam has flashed on


func clear() -> void:
	_time = 0.0
	_spikes.clear()
	_bursts.clear()
	_flashes.clear()
	_been.clear()
	_rows.clear()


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
	for s: Dictionary in _bursts + _flashes:
		s.t += dt
	_bursts = _bursts.filter(func(s: Dictionary) -> bool: return s.t < LANDS)
	_flashes = _flashes.filter(func(s: Dictionary) -> bool: return s.t < CAUGHT)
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
					_been.erase(z.owner)
					if randf() < 50.0 * dt * room:
						_breathes_in(z)
				else:
					_catch(z)
					var b: Vector2 = v.px(z.to)
					for i in int(60.0 * dt * room + randf()):
						v.atk.dust(b, "fire", 1, 190.0, {"life": 0.5, "lift": -90.0, "g": 160.0, "wide": 10.0})
					if randf() < 24.0 * dt * room:
						v.atk.puffs(b, 1, 60.0, {"small": true, "wide": 8.0, "life": 0.5})
					v._shake = maxf(v._shake, 1.5)


## A flash on everybody the beam has got to since the last frame.
func _catch(z: Dictionary) -> void:
	if not _been.has(z.owner):
		_been[z.owner] = {}
	var been: Dictionary = _been[z.owner]
	for b: Dictionary in v.sim.bugs:
		if not been.has(b.id) and Geometry2D.get_closest_point_to_segment(b.pos, z.from, z.to).distance_to(b.pos) <= z.radius + v.D.BUGS[b.kind].r:
			been[b.id] = true
			_flashes.append({"p": v.px(b.pos), "t": 0.0})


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
		_bursts.append({"p": at, "t": 0.0})
		if Rich.on:
			v.atk.dust(at, "fire", 14, 300.0, {"life": 0.6, "g": 300.0, "lift": -120.0, "wide": 14.0})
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
		match z.kind:
			"fissure", "spiral":
				_draw_tips(ci, z)
			"lobs":
				_draw_lumps(ci, z)
			"swathe":
				_draw_beam(ci, z)
	for s: Dictionary in _bursts:
		if Rich.has_fx("slag_burst"):
			Rich.fx(ci, "slag_burst", 0, mini(7, int(s.t / LANDS * 8.0)), s.p, v.fx.base)
		else:
			Pix.ring(ci, s.p, TILE * 1.5 * s.t / LANDS, EMBER, 3)
	for s: Dictionary in _flashes:
		var k: float = s.t / CAUGHT
		if Rich.has_fx("boom_s"):
			Rich.fx(ci, "boom_s", Rich.fx_row("boom_s", "fire"), int(k * Rich.fx_frames("boom_s")), s.p, v.fx.base)
		if k < 0.35:
			Pix.disc(ci, s.p, 5 * T, BEAM[4])


## For each spot the next one of its row, or -1: a spiral has more rows than one, and the land may cut them.
func _next_of(z: Dictionary) -> PackedInt32Array:
	var key := "%s %s %s" % [z.owner, z.from, z.aim]
	if not _rows.has(key):
		if _rows.size() > 8:
			_rows.clear()
		var out := PackedInt32Array()
		var step: float = z.radius * Wrath.TURN * 1.2
		for i in z.spots.size():
			var to := -1
			for j in range(i + 1, mini(i + 7, z.spots.size())):
				if z.when[j] > z.when[i] and z.spots[i].distance_to(z.spots[j]) <= step:
					to = j
					break
			out.append(to)
		_rows[key] = out
	return _rows[key]


## Where spikes are about to break out, over whoever stands there: the ground is split from one to the next, and their points are out.
func _draw_tips(ci: CanvasItem, z: Dictionary) -> void:
	var gone := _gone(z)
	var rock: bool = z.kind == "fissure"
	var kind := "spike_rock" if rock else "spike_bone"
	var lit: Color = SPLIT if rock else SPLIT_BONE
	var next := _next_of(z)
	var some := _cracked(z, gone)
	for pass_no in 2:
		var col: Color = DARK if pass_no == 0 else lit
		var w := (5 if pass_no == 0 else 2) + int(rock)
		for i in some:
			if gone >= z.when[i]:
				continue
			var at: Vector2 = v.px(z.spots[i])
			if next[i] >= 0 and next[i] < some:
				var to: Vector2 = v.px(z.spots[next[i]])
				var kink := at.lerp(to, 0.5) + (to - at).orthogonal() * (0.22 if i % 4 < 2 else -0.22)
				Pix.line(ci, at, kink, col, w)
				Pix.line(ci, kink, to, col, w)
			if rock or i % 3 == 0:
				var branch: Vector2 = Vector2.from_angle(i * 1.9) * z.radius * TILE * 0.55
				Pix.line(ci, at, at + branch, col, w)
	if Rich.has_fx(kind):
		for i in some:
			if gone < z.when[i]:
				var shakes: bool = z.when[i] - gone < 0.3 and int(_time * 30.0) % 2 == 0 # it trembles before it comes
				Rich.fx(ci, kind, i % 3, 0, v.px(z.spots[i]) - Vector2(T if shakes else 0.0, 14 * T), v.fx.base, i % 2 == 1)


func _draw_lumps(ci: CanvasItem, z: Dictionary) -> void:
	var gone := _gone(z)
	var r: float = z.radius * TILE
	for i in z.spots.size():
		var left: float = z.when[i] - gone
		if left <= 0.0 or gone < z.lands * 0.3:
			continue
		var at: Vector2 = v.px(z.spots[i])
		var k := clampf(1.0 - left / z.fuse, 0.0, 1.0)
		Pix.oval(ci, at, r * (0.3 + 0.45 * k), r * (0.22 + 0.33 * k), Color(DARK, 0.3 + 0.3 * k), true)
		Pix.ring(ci, at, r + T, DARK, 4)
		Pix.ring(ci, at, r, BEAM[3] if k > 0.6 and int(_time * 16.0) % 2 == 0 else EMBER, 2)
	for i in z.spots.size():
		var k: float = (gone - z.when[i] + z.fuse) / z.fuse
		if k <= 0.0 or k >= 1.0:
			continue
		var at := _flies(z, i, k)
		for n in [4, 3, 2, 1]: # its tail of fire, where it has just been
			var was := _flies(z, i, maxf(0.0, k - n * 0.035))
			Pix.disc(ci, was, (12 - n * 2) * T, BEAM[4 - n])
		if Rich.has_fx("slag_lump"):
			Rich.fx(ci, "slag_lump", 0, posmod(int(k * 13.0) + i * 3, 8), at, v.fx.base, z.side < 0.0)
		else:
			Pix.disc(ci, at, 11 * T, EMBER)


## Board units of a point `far` tiles from where the beam comes out, `k` of the way round its arc.
func _swept(z: Dictionary, k: float, far: float) -> Vector2:
	return v.px(z.from + Wrath._way(z.aim + z.arc * (k - 0.5), z.side) * far)


func _draw_beam(ci: CanvasItem, z: Dictionary) -> void:
	var gone := _gone(z)
	var a := _mouth(z)
	if gone < z.lands:
		# The land he is about to burn: its first edge, then the far end of it from there to the last one.
		var so := clampf(gone / (z.lands * 0.7), 0.0, 1.0)
		var rim := PackedVector2Array()
		for i in 25:
			if i / 24.0 <= so:
				rim.append(_swept(z, i / 24.0, z.reach))
		var near := _swept(z, 0.0, z.reach * 0.1)
		for pass_no in 2:
			var col: Color = DARK if pass_no == 0 else BEAM[3] if gone > z.lands * 0.7 and int(_time * 16.0) % 2 == 0 else EMBER
			var w := 5 if pass_no == 0 else 2
			Pix.line(ci, near, rim[0], col, w)
			Pix.polyline(ci, rim, col, w)
			if so >= 1.0:
				Pix.line(ci, _swept(z, 1.0, z.reach * 0.1), rim[-1], col, w)
		Pix.disc(ci, a, (2.0 + 7.0 * so) * T, DARK)
		for i in range(1, 5):
			Pix.disc(ci, a, maxf(1.0, (9.0 - i * 2.0) * so) * T, BEAM[i])
		return
	var k := clampf((gone - z.lands) / (z.time - z.lands), 0.0, 1.0)
	var b := _swept(z, k, z.reach)
	var breath := minf(1.0, minf((gone - z.lands) / 0.1, (z.time - gone) / 0.12)) # it opens and shuts
	if breath <= 0.0:
		return
	var way := (b - a).normalized()
	var ahead := way.orthogonal() * (-1.0 if z.side > 0.0 else 1.0) # the side it sweeps to
	var far := a.distance_to(b)
	# Tongues of fire that trail behind, on the side it has come from.
	for i in 15:
		var at := a + way * far * (i + 1.0) / 16.0
		var long := (9.0 + 7.0 * sin(i * 2.7 + _time * 21.0)) * T * breath
		Pix.tri(ci, at - ahead * WIDE[0] * 0.4 * T * breath, (-ahead - way * 0.5).angle(), 9 * T, WIDE[0] * 0.3 * T + long, BEAM[1])
		Pix.tri(ci, at - ahead * WIDE[1] * 0.4 * T * breath, (-ahead - way * 0.5).angle(), 6 * T, WIDE[0] * 0.2 * T + long * 0.6, BEAM[2])
	Pix.line(ci, a, b, DARK, int((WIDE[0] + 4) * breath))
	for i in BEAM.size():
		var w := int((WIDE[i] + (int(_time * 30.0) + i) % 2) * breath)
		if w > 0:
			Pix.line(ci, a, b, BEAM[i], w)
	for i in 9: # knots of fire that run along it
		var at := a + way * far * fmod(i / 9.0 + _time * 2.2, 1.0) + way.orthogonal() * sin(i * 2.4 + _time * 30.0) * 5 * T
		Pix.dot(ci, at, 3, BEAM[3] if i % 2 == 0 else BEAM[4])
	var edge := ahead * WIDE[0] * 0.5 * T * breath # what cuts
	Pix.line(ci, a + edge, b + edge, BEAM[4], 2)
	for i in BEAM.size():
		Pix.disc(ci, a, (WIDE[i] * 0.5 + 2.0) * T * breath, BEAM[i])
		Pix.disc(ci, b, WIDE[i] * 0.75 * T * breath, BEAM[i])


func on_card(_u: Dictionary) -> Array:
	return []
