extends RefCounted
## The fight behind the title: the giants of two packs against each other, with small fry that keep running in from either side. Only a show, with
## no sim: it plays the same sheets and effects as a run, on one of its lands (view/title.gd puts that up). Places are in tiles from the middle
## of the window, and down from the row of the stage that is farthest back.

const Rich := preload("res://view/rich.gd")
const Anim := preload("res://view/anim.gd")
const Pix := preload("res://view/pix.gd")
const LOOKS := [preload("res://view/looks/humans.gd"), preload("res://view/looks/beasts.gd"), preload("res://view/looks/plants.gd"), preload("res://view/looks/late.gd")]

const TILE := 48.0
const T := Pix.T
const WIND := 0.3 # seconds of wind-up before a blow
const PARTS := 420 # loose effect pieces at most
const RUN := 2.6 # tiles a second the small ones run in
## Who fights for a pack: kind, what it does, its place (out from the middle, and down), seconds between attacks. Those who are far out are only seen
## in a wide window. SMALL are the ones who fall and come again.
const CAST := {
	"beasts": [["dragon", "cone", Vector2(7.6, 0.9), 3.0], ["titan", "melee", Vector2(3.7, 1.7), 2.6], ["mammoth", "melee", Vector2(5.9, 4.0), 2.2], ["pack_alpha", "melee", Vector2(3.0, 4.0), 1.3],
		["quillback", "shot", Vector2(8.6, 4.4), 1.3], ["rhino", "shot", Vector2(9.8, 3.4), 0.0], ["eagle", "shot", Vector2(12.4, 1.2), 1.2], ["bear", "shot", Vector2(12.6, 3.8), 0.0]],
	"humans": [["cruiser", "shot", Vector2(6.6, 0.8), 1.5], ["thunderer", "shot", Vector2(3.4, 1.9), 1.1], ["war_engine", "shot", Vector2(6.6, 3.5), 2.0], ["walker", "shot", Vector2(3.0, 4.0), 0.7],
		["howitzer", "shot", Vector2(9.2, 2.4), 2.4], ["archer", "shot", Vector2(4.9, 3.0), 0.9], ["archer", "shot", Vector2(9.0, 4.2), 1.1], ["battle_bus", "shot", Vector2(12.6, 3.2), 0.0], ["arbalest", "shot", Vector2(12.0, 1.4), 1.0]],
	"plants": [["canopy_ark", "shot", Vector2(6.7, 0.8), 1.8], ["elder_bloom", "shot", Vector2(3.7, 1.8), 1.7], ["everoak_4", "melee", Vector2(2.6, 3.8), 1.9], ["ironbark", "shot", Vector2(5.4, 3.7), 1.5],
		["storm_lotus", "shot", Vector2(8.8, 3.0), 1.6], ["longthorn", "shot", Vector2(7.2, 4.4), 1.2], ["heartwood", "shot", Vector2(12.2, 1.8), 1.4], ["pollen_mother", "shot", Vector2(12.8, 3.8), 1.6]],
}
const SMALL := {"beasts": ["wolf", "wolf", "wolf", "hound"], "humans": ["guard", "guard", "guard", "conscript"], "plants": ["thornblade", "thornblade", "thornblade", "bramble"]}
const MANY := 7 # small ones a side
const FLYERS := ["dragon", "cruiser", "canopy_ark", "eagle"]
const BLAST := {"howitzer": 1.3, "war_engine": 1.5, "elder_bloom": 1.2, "cruiser": 1.1} # how far these shots burst, in tiles
const PLAIN := {"shot": "shell", "dust": "fire", "flash": "fire", "big": true, "star": "gold", "pop": "fire", "boom": "fire"} # for whoever has no look of a shot

var packs: Array = [] # of the left and of the right side
var shake := 0.0 # what the heaviest blow of late shook
var _time := 0.0
var _rng := RandomNumberGenerator.new()
var _anim := Anim.new()
var _look := {}
var _units: Array = [] # {id, side: -1 or 1, kind, role, home, pos, rate, reach, cool, face, burn, foe, small, hp, walk, back: seconds until it comes again}
var _up := {-1: [], 1: []} # side -> who stands against it
var _shots: Array = [] # {kind, a, b, t, life, foe, side, lob}
var _fxs: Array = [] # {sheet, row, at, t, life, angle}
var _parts: Array = [] # {sheet, row, p, v, t, life, g, drag, k}
var _marks: Array = [] # {p, r, col, t, life}


func _init(left: String, right: String) -> void:
	_rng.seed = hash([left, right])
	packs = [left, right]
	for look: GDScript in LOOKS:
		_look.merge(look.LOOK)
	for i in 2:
		for c: Array in CAST[packs[i]]:
			_add(c[0], c[1], c[2], c[3], i * 2 - 1, false)
		for n in MANY:
			_add(SMALL[packs[i]][n % 4], "melee", Vector2(_rng.randf_range(0.5, 1.5), 0.7 + n * 4.0 / MANY), _rng.randf_range(0.8, 1.2), i * 2 - 1, true)


func _add(kind: String, role: String, at: Vector2, rate: float, side: int, small: bool) -> void:
	if not Rich.has(kind):
		return
	var home := Vector2(at.x * side, at.y)
	_units.append({"id": _units.size(), "side": side, "kind": kind, "role": role, "home": home, "pos": home, "rate": rate, "reach": _girth(kind) + 0.9, "cool": _rng.randf() * rate, "face": _ahead(side), "burn": 0.0, "foe": {},
		"small": small, "hp": 3.0, "walk": false, "back": 0.0})


static func _ahead(side: int) -> float:
	return 0.0 if side < 0 else PI


## Half of how wide a body is, in tiles.
static func _girth(kind: String) -> float:
	return Rich.dims(kind).x / TILE * 0.4


func _of(kind: String) -> Dictionary:
	return _look.get(kind.trim_suffix("_4"), PLAIN)


# --- the fight ---

func advance(dt: float, wide: float) -> void:
	_time += dt
	_anim.advance(dt)
	shake = maxf(0.0, shake - 30.0 * dt)
	for side: int in [-1, 1]:
		_up[side] = _units.filter(func(f: Dictionary) -> bool: return f.side != side and f.back <= 0.0 and f.hp > 0.0)
	for u: Dictionary in _units:
		if u.back > 0.0:
			u.back -= dt
			if u.back <= 0.0:
				u.hp = 3.0
				u.pos = Vector2(u.side * (wide / 2.0 + 1.0), clampf(u.home.y + _rng.randf_range(-0.6, 0.6), 0.6, 4.7))
			continue
		_act(u, dt)
	for s: Dictionary in _shots:
		s.t += dt
		if s.t >= s.life:
			_land(s)
		elif _rng.randf() < 50.0 * dt:
			var q := _flight(s)
			_dust(q[0] - q[1] * T * 4, _of(s.kind).get("dust", "fire"), 1, 24.0, {"life": 0.32})
	for u: Dictionary in _units:
		if u.small and u.hp <= 0.0 and u.back <= 0.0:
			_die(u)
	_shots = _shots.filter(func(s: Dictionary) -> bool: return s.t < s.life)
	for list: Array in [_fxs, _marks, _parts]:
		for e: Dictionary in list:
			e.t += dt
	for q: Dictionary in _parts:
		if q.t > 0.0:
			q.v = q.v * exp(-q.drag * dt) + Vector2(0, q.g * dt)
			q.p += q.v * dt
	var on := func(e: Dictionary) -> bool: return e.t < e.life
	_fxs = _fxs.filter(on)
	_marks = _marks.filter(on)
	_parts = _parts.filter(on)


## Whom it can fight, as they stood when the step began.
func _foes_of(u: Dictionary) -> Array:
	return _up[u.side]


## One of them for one step: the small run to their place, then all pick a foe, wind up and strike, shoot, or pour fire for a while.
func _act(u: Dictionary, dt: float) -> void:
	u.cool -= dt
	u.walk = false
	if u.burn > 0.0:
		u.burn -= dt
		_pour(u, dt)
		return
	if u.small and u.pos.distance_to(u.home) > 0.1 and not _foes_of(u).any(func(f: Dictionary) -> bool: return _reaches(u, f)):
		u.walk = true
		u.face = _ahead(u.side)
		u.pos = u.pos.move_toward(u.home, RUN * dt)
		return
	if u.rate <= 0.0 or u.cool > WIND:
		return
	if u.foe.is_empty() or u.foe.hp <= 0.0 or u.foe.back > 0.0 or not _reaches(u, u.foe):
		var near := _foes_of(u).filter(func(f: Dictionary) -> bool: return _reaches(u, f))
		if near.is_empty():
			u.foe = {}
			u.cool = maxf(u.cool, WIND)
			return
		u.foe = near[_rng.randi() % near.size()]
	var tip := _tip(u)
	var to: float = (u.foe.pos * TILE - (tip if u.role != "melee" else u.pos * TILE)).angle()
	u.face = _ahead(u.side) + clampf(angle_difference(_ahead(u.side), to), -1.0, 1.0)
	if u.cool > 0.0:
		return
	u.cool = u.rate * _rng.randf_range(0.85, 1.15)
	match u.role:
		"cone":
			u.burn = 1.5
		"melee":
			_strike(u)
		"shot":
			_shoot(u, _tip(u))


func _reaches(u: Dictionary, f: Dictionary) -> bool:
	if u.role == "shot":
		return absf(f.pos.x) < 9.0
	return f.pos.distance_to(u.pos) < u.reach + _girth(f.kind) + (3.4 if u.role == "cone" else 0.0)


func _strike(u: Dictionary) -> void:
	var f: Dictionary = u.foe
	var L := _of(u.kind)
	var dir: float = (f.pos - u.pos).angle()
	# Where the two meet, not in the middle of a giant.
	var at: Vector2 = f.pos * TILE - Vector2.from_angle(dir) * _girth(f.kind) * TILE * 0.7
	var big: bool = L.get("big", false)
	_anim.event({"type": "strike", "id": u.id, "dir": u.face, "target": f.id}, u.pos * TILE, at)
	if L.has("slash"):
		_play("slash_l" if big else "slash_s", L.slash, u.pos * TILE + Vector2.from_angle(u.face) * 7.0, 0.24, u.face)
	if L.has("stomp"):
		var foot: Vector2 = (u.pos * TILE).lerp(at, 0.7) + Vector2(0, Rich.dims(u.kind).y * 0.36)
		shake = maxf(shake, 9.0 if u.kind == "titan" else 6.0)
		for i in 16:
			var a := i * TAU / 16.0
			_part("puff_s", _row("puff_s", "leather") * 3 + i % 3, foot + Vector2(cos(a), sin(a) * 0.5) * 18.0, Vector2(cos(a), sin(a) * 0.5) * 170.0, _rng.randf_range(0.4, 0.65), {"drag": 3.4})
		_dust(foot, "stone", 16, 230.0, {"life": 0.6, "g": 480.0, "lift": -170.0, "wide": 24.0})
		for o: Dictionary in _foes_of(u):
			if o != f and o.pos.distance_to(foot / TILE) < 1.6:
				_hurt(o, 2.0, u.face)
	_play("star" if big else "star_s", L.get("star", "gold"), at, 0.2)
	_dust(at, L.get("dust", "gold"), 7, 190.0, {"dir": dir, "cone": 1.6, "life": 0.35, "g": 160.0})
	_hurt(f, 3.0 if big else 1.0, dir)


func _shoot(u: Dictionary, tip: Vector2) -> void:
	var L := _of(u.kind)
	var off := Vector2(_rng.randf_range(-0.3, 0.3), _rng.randf_range(-0.3, 0.3)) * _girth(u.foe.kind)
	var to: Vector2 = (u.foe.pos + off) * TILE - Vector2(0, _lift(u.foe.kind))
	var big: bool = L.get("big", false)
	_anim.event({"type": "shoot", "id": u.id, "kind": u.kind, "dir": u.face}, tip, to)
	if L.has("flash"):
		_play("muzzle_l" if big else "muzzle_s", L.flash, tip, 0.13 if big else 0.1, u.face)
		_dust(tip, L.dust, 8 if big else 4, 210.0, {"dir": u.face, "cone": 0.9, "life": 0.28})
		if big:
			_puffs(tip, "smoke", 2, 60.0)
	else:
		_dust(tip, L.get("dust", "gold"), 4, 90.0, {"dir": u.face, "cone": 1.2, "life": 0.25})
	_shots.append({"kind": u.kind, "a": tip, "b": to, "t": 0.0, "life": tip.distance_to(to) / (430.0 if BLAST.has(u.kind) else 760.0), "foe": u.foe, "side": u.side, "lob": u.kind in ["howitzer", "elder_bloom"]})


func _land(s: Dictionary) -> void:
	var L := _of(s.kind)
	var dir: float = (s.b - s.a).angle()
	if not BLAST.has(s.kind):
		_play("star_s", L.get("star", "gold"), s.b, 0.2)
		_play("pop", L.get("pop", "fire"), s.b, 0.24)
		_dust(s.b, L.get("dust", "gold"), 6, 170.0, {"dir": dir + PI, "cone": 2.4, "life": 0.35})
		_hurt(s.foe, 1.0, dir)
		return
	var r: float = BLAST[s.kind] * TILE
	shake = maxf(shake, 4.0)
	_play("boom_m", L.get("boom", "fire"), s.b, 0.62)
	_dust(s.b, L.get("boom", "fire"), 12 + int(r / T), r * 4.0, {"life": 0.6, "g": 240.0, "lift": -70.0})
	_dust(s.b, "stone", 8, r * 3.0, {"life": 0.6, "g": 420.0, "lift": -120.0})
	_puffs(s.b, "smoke", 3 + int(r / TILE * 2.0), r * 1.2)
	if not s.foe.kind in FLYERS:
		_marks.append({"p": s.b, "r": r * 0.5, "col": Color(0.05, 0.03, 0.04, 0.34), "t": 0.0, "life": 3.5})
	for f: Dictionary in _units:
		if f.side != s.side and f.back <= 0.0 and f.pos.distance_to(s.b / TILE) < BLAST[s.kind]:
			_hurt(f, 3.0, (f.pos * TILE - s.b).angle())


## A stream of fire while it lasts, that swells and opens into hooks.
func _pour(u: Dictionary, dt: float) -> void:
	var tip := _tip(u)
	var reach: float = 5.2 * TILE
	var wide := 0.36
	var n := 90.0 * dt
	for i in int(n) + int(_rng.randf() < fmod(n, 1.0)):
		var life := _rng.randf_range(0.36, 0.54)
		var vel := Vector2.from_angle(u.face + _rng.randf_range(-wide, wide)) * reach * _rng.randf_range(0.7, 1.08) * 2.4 / (1.0 - exp(-2.4 * life))
		_part("curl", _rng.randi() % 3, tip, vel, life, {"drag": 2.4, "g": -40.0})
		_part("dust", _row("dust", "fire" if i % 2 else "gold"), tip, vel * _rng.randf_range(0.7, 1.15) + Vector2(0, _rng.randf_range(-60, 20)), life * _rng.randf_range(0.8, 1.5), {"drag": 2.0, "g": 60.0})
	if _rng.randf() < 5.0 * dt:
		_puffs(tip + Vector2.from_angle(u.face) * reach * 0.9, "smoke", 1, 40.0)
	for f: Dictionary in _foes_of(u):
		var d: Vector2 = f.pos * TILE - tip
		if d.length() < reach and absf(angle_difference(d.angle(), u.face)) < wide + 0.1:
			if f.small:
				f.hp -= 2.6 * dt
			if _rng.randf() < 9.0 * dt:
				_dust(f.pos * TILE, "fire", 1, 20.0, {"life": 0.45, "lift": -70.0, "wide": 9.0})


## The giants only shed a few sparks.
func _hurt(f: Dictionary, n: float, dir: float) -> void:
	if f.small:
		f.hp -= n
	_dust(f.pos * TILE - Vector2(0, _lift(f.kind)), _of(f.kind).get("dust", "stone"), 4, 150.0, {"dir": dir, "cone": 1.4, "life": 0.45, "g": 320.0, "lift": -50.0, "wide": Rich.dims(f.kind).x * 0.2})


func _die(f: Dictionary) -> void:
	var at: Vector2 = f.pos * TILE
	f.back = _rng.randf_range(0.6, 2.2)
	f.foe = {}
	_puffs(at, "smoke", 3, 70.0)
	_dust(at, _of(f.kind).get("dust", "stone"), 14, 190.0, {"life": 0.6, "g": 380.0, "lift": -100.0})


# --- effects ---

func _row(sheet: String, name: String) -> int:
	return Rich.fx_row(sheet, name)


func _play(sheet: String, name: String, at: Vector2, life: float, angle := NAN) -> void:
	_fxs.append({"sheet": sheet, "name": name, "at": at, "t": 0.0, "life": life, "angle": angle})


func _part(sheet: String, row: int, p: Vector2, v: Vector2, life: float, o := {}) -> void:
	if _parts.size() < PARTS:
		_parts.append({"sheet": sheet, "row": row, "p": p, "v": v, "t": 0.0, "life": life, "g": o.get("g", 0.0), "drag": o.get("drag", 3.0), "k": _rng.randi() % 6})


func _dust(p: Vector2, col: String, n: int, speed: float, o := {}) -> void:
	var w: float = o.get("wide", 3.0)
	for i in n:
		var a: float = o.get("dir", 0.0) + _rng.randf_range(-0.5, 0.5) * float(o.get("cone", TAU))
		_part("dust", _row("dust", col), p + Vector2(_rng.randf_range(-w, w), _rng.randf_range(-w, w)), Vector2.from_angle(a) * speed * _rng.randf_range(0.25, 1.0) + Vector2(0, o.get("lift", 0.0)),
			float(o.get("life", 0.45)) * _rng.randf_range(0.6, 1.2), o)


func _puffs(p: Vector2, col: String, n: int, speed: float) -> void:
	for i in n:
		_part("puff", _row("puff", col) * 3 + i % 3, p + Vector2(_rng.randf_range(-8, 8), _rng.randf_range(-8, 8)), Vector2.from_angle(_rng.randf() * TAU) * speed * _rng.randf_range(0.4, 1.0), _rng.randf_range(0.6, 1.0), {"g": -30.0})


# --- drawing ---

func _lift(kind: String) -> float:
	return (10.5 + 0.5 * sin(_time * 0.8 * PI)) * T if kind in FLYERS else 0.0


func _tip(u: Dictionary) -> Vector2:
	return u.pos * TILE - Vector2(0, _lift(u.kind)) + Rich.tip(u.kind, u.face)


## Where a shot is and which way it heads.
func _flight(s: Dictionary) -> Array:
	var k: float = clampf(s.t / s.life, 0.0, 1.0)
	var h: float = s.a.distance_to(s.b) * 0.16 if s.lob else 0.0
	var d: Vector2 = (s.b - s.a) + Vector2(0, -cos(PI * k) * PI * h)
	return [s.a.lerp(s.b, k) - Vector2(0, sin(PI * k) * h), d.normalized()]


## All of it, with the middle of the window at x 0.
func draw(ci: CanvasItem) -> void:
	for m: Dictionary in _marks:
		var k: float = minf(1.0, (1.0 - m.t / m.life) * 2.0)
		Pix.oval(ci, m.p, m.r, m.r * 0.55, Color(m.col, m.col.a * k))
		Pix.oval(ci, m.p, m.r * 0.6, m.r * 0.32, Color(m.col, m.col.a * k * 0.7))
	var bodies: Array = []
	for u: Dictionary in _units:
		if u.back <= 0.0:
			bodies.append([u.pos.y * TILE + Rich.dims(u.kind).y * 0.5 + (900.0 if u.kind in FLYERS else 0.0), u])
	bodies.sort_custom(func(a: Array, b: Array) -> bool: return a[0] < b[0])
	for b: Array in bodies:
		var d := Rich.dims(b[1].kind)
		Pix.oval(ci, b[1].pos * TILE + Vector2(0, d.y * 0.5 - 2 * T), d.x * (0.28 if b[1].kind in FLYERS else 0.36), 2 * T, Color(0, 0, 0, 0.3))
	for b: Array in bodies:
		_body(ci, b[1])
	for s: Dictionary in _shots:
		var q := _flight(s)
		var L := _of(s.kind)
		if not L.has("shot"):
			L = PLAIN
		var a: float = q[1].angle()
		for i in [2, 1, 0]:
			Rich.fx_dir(ci, L.get("sheet", "shot"), L.shot, posmod(int(_time * 18.0), 3), q[0] - q[1] * T * 4.0 * i, a, Transform2D.IDENTITY, Color(1, 1, 1, 1.0 if i == 0 else 0.5 / i))
	_loose(ci)
	_loose(ci, "curl")


func _body(ci: CanvasItem, b: Dictionary) -> void:
	var ready := clampf(1.0 - b.cool / WIND, 0.0, 1.0) if b.role in ["melee", "shot"] and not b.foe.is_empty() and not b.walk else 0.0
	var k := _anim.clip(b.kind, b.id, {"face": b.face, "ready": ready, "walking": b.walk, "busy": b.role == "shot" and b.rate > 0.0, "loop": b.burn > 0.0,
		"flying": b.kind in FLYERS, "time": _time, "speed": RUN})
	var pose := _anim.pose(b.id, b.face, ready, TILE)
	Rich.draw(ci, b.kind, k[0], k[1], b.pos * TILE - Vector2(0, _lift(b.kind)) + pose.off, Rich.left(b.face), Transform2D.IDENTITY, pose.tint)


## The loose pieces and played effects: smoke, then the bursts, then sparks. With `only`, just that sheet.
func _loose(ci: CanvasItem, only := "") -> void:
	for sheet: Array in [["puff", "puff_s"], ["curl"], ["dust"]]:
		if only == "" and "curl" in sheet or only != "" and not only in sheet:
			continue
		if "dust" in sheet:
			for e: Dictionary in _fxs:
				var f := int(e.t / e.life * Rich.fx_frames(e.sheet))
				if is_nan(e.angle):
					Rich.fx(ci, e.sheet, _row(e.sheet, e.name), f, e.at)
				else:
					Rich.fx_dir(ci, e.sheet, e.name, f, e.at, e.angle)
		for q: Dictionary in _parts:
			if q.sheet in sheet:
				var fin: float = minf(0.999, q.t / q.life)
				Rich.fx(ci, q.sheet, q.row, q.k % 3 * 3 + mini(2, q.k / 3 + int(fin * 2.5)) if q.sheet == "dust" else int(fin * 6.0), q.p, Transform2D.IDENTITY, q.k % 2 == 1 and q.sheet == "curl")
