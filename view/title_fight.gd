extends RefCounted
## The fight behind the title in the rich style: a squad holds a room of the ship against zombies
## that never stop coming. Only a show, with no sim: it plays the same sheets, effects and floor as
## a run and is deterministic but for its own dice.

const Rich := preload("res://view/rich.gd")
const RichFloor := preload("res://view/rich_floor.gd")
const Anim := preload("res://view/anim.gd")
const Pix := preload("res://view/pix.gd")
const Ui := preload("res://view/ui.gd")
const Humans := preload("res://view/looks/humans.gd")
const Beasts := preload("res://view/looks/beasts.gd")

const TILE := 48.0
const T := Pix.T
const FRONT := 11.6 # where the zombies meet the guards, in tiles from the left
const HORDE := 34
const WIND := 0.3 # seconds of wind-up before a blow
const PARTS := 420 # loose effect pieces at most
## The squad: kind, what it does, place in tiles from the room's top left corner, seconds between
## attacks, reach in tiles.
const SQUAD := [
	["hive", "shot", Vector2(1.6, 2.2), 2.6, 99.0], ["dragon", "cone", Vector2(4.6, 1.5), 3.0, 5.4], ["howitzer", "shot", Vector2(4.3, 4.1), 2.8, 99.0],
	["medic", "heal", Vector2(6.0, 3.3), 1.6, 9.0], ["archer", "shot", Vector2(7.5, 2.2), 0.9, 99.0], ["archer", "shot", Vector2(6.9, 4.2), 1.1, 99.0],
	["flamer", "cone", Vector2(8.6, 4.2), 2.2, 3.4], ["mammoth", "melee", Vector2(9.2, 2.6), 1.9, 2.9],
	["guard", "melee", Vector2(10.8, 1.5), 1.0, 2.1], ["berserker", "melee", Vector2(10.8, 3.6), 0.8, 2.2],
]
const FLYERS := ["dragon"]
const BLAST := {"howitzer": 1.3, "hive": 0.7} # how far these shots burst, in tiles

var rows := 5 # the room's height in tiles
var _time := 0.0
var _rng := RandomNumberGenerator.new()
var _anim := Anim.new()
var _look := {}
var _squad: Array = [] # {id, kind, role, pos, rate, reach, cool, face, burn, foe}
var _foes: Array = [] # {id, kind, pos, row, off (its place in the crowd), hp, walk, cool}
var _shots: Array = [] # {kind, a, b, t, life, foe, lob}
var _fxs: Array = [] # {sheet, row, at, t, life, angle}
var _parts: Array = [] # {sheet, row, p, v, t, life, g, drag, k}
var _bits: Array = [] # {row, p, v, z, vz, turn, spin, t, life}
var _marks: Array = [] # {p, r, col, t, life}
var _ids := 100
var _spawn := 0.0
var _floor: Texture2D
var _floor_key := ""
var _corner := Vector2.ZERO # the floor texture's corner, board units


func _init() -> void:
	_rng.seed = 5
	_look.merge(Humans.LOOK)
	_look.merge(Beasts.LOOK)
	for i in SQUAD.size():
		var s: Array = SQUAD[i]
		_squad.append({"id": i, "kind": s[0], "role": s[1], "pos": s[2], "rate": s[3], "reach": s[4], "cool": _rng.randf() * float(s[3]), "face": 0.0, "burn": 0.0, "foe": {}})


# --- the fight ---

func advance(dt: float, wide: float) -> void:
	_time += dt
	_anim.advance(dt)
	_spawn -= dt
	if _spawn <= 0.0 and _foes.size() < HORDE:
		_spawn = _rng.randf_range(0.08, 0.24)
		_ids += 1
		_foes.append({"id": _ids, "kind": Rich.look("basic", _ids), "pos": Vector2(wide + 0.8, _rng.randf_range(1.4, 3.4)), "row": _rng.randf_range(0.5, rows - 0.6),
			"hp": 3.0, "off": _rng.randf_range(-0.3, 0.8), "walk": true, "cool": _rng.randf_range(0.5, 2.0)})
	# The nearest hold the line and the rest press up behind, closing in as those fall.
	_foes.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return a.pos.x - a.off < b.pos.x - b.off)
	for i in _foes.size():
		var f: Dictionary = _foes[i]
		f.walk = f.pos.x > FRONT + f.off + floorf(i / 6.0) * 0.85
		if f.walk:
			f.pos.x -= 1.7 * dt
		if f.pos.x < wide - 4.0:
			f.pos.y = move_toward(f.pos.y, f.row, 0.8 * dt)
		f.cool -= dt
		if f.cool <= 0.0:
			_bite(f)
	for u: Dictionary in _squad:
		_act(u, dt)
	for s: Dictionary in _shots:
		s.t += dt
		if s.t >= s.life:
			_land(s)
		elif _rng.randf() < 50.0 * dt:
			var q := _flight(s)
			_dust(q[0] - q[1] * T * 4, _look[s.kind].dust, 1, 24.0, {"life": 0.32})
	for f: Dictionary in _foes:
		if f.hp <= 0.0:
			_die(f)
	_shots = _shots.filter(func(s: Dictionary) -> bool: return s.t < s.life)
	_foes = _foes.filter(func(f: Dictionary) -> bool: return f.hp > 0.0)
	for list: Array in [_fxs, _marks, _parts, _bits]:
		for e: Dictionary in list:
			e.t += dt
	for q: Dictionary in _parts:
		if q.t > 0.0:
			q.v = q.v * exp(-q.drag * dt) + Vector2(0, q.g * dt)
			q.p += q.v * dt
	for g: Dictionary in _bits:
		g.vz -= 520.0 * dt
		g.z += g.vz * dt
		if g.z <= 0.0:
			g.z = 0.0
			g.vz = -g.vz * 0.35 if g.vz < -60.0 else 0.0
			g.v *= 0.4
			g.spin *= 0.3
		g.p += g.v * dt
		g.turn += g.spin * dt
	var on := func(e: Dictionary) -> bool: return e.t < e.life
	_fxs = _fxs.filter(on)
	_marks = _marks.filter(on)
	_parts = _parts.filter(on)
	_bits = _bits.filter(on)


## One of ours for one step: it picks a foe, winds up and strikes, shoots, or pours fire for a while.
func _act(u: Dictionary, dt: float) -> void:
	u.cool -= dt
	if u.burn > 0.0:
		u.burn -= dt
		_pour(u, dt)
		return
	if u.cool > WIND:
		return
	if u.role == "heal":
		if u.cool <= 0.0:
			u.cool = u.rate + 1.5
			u.burn = 1.5
			u.foe = _squad[8 + _rng.randi() % 2]
		return
	if u.foe.is_empty() or u.foe.hp <= 0.0 or not _reaches(u, u.foe):
		var near := _foes.filter(func(f: Dictionary) -> bool: return _reaches(u, f))
		if near.is_empty():
			u.foe = {}
			u.cool = maxf(u.cool, WIND)
			return
		u.foe = near[_rng.randi() % mini(near.size(), 12)]
	var tip := _tip(u)
	u.face = clampf((u.foe.pos * TILE - (tip if u.role != "melee" else u.pos * TILE)).angle(), -1.0, 1.0)
	if u.cool > 0.0:
		return
	u.cool = u.rate * _rng.randf_range(0.85, 1.15)
	match u.role:
		"cone":
			u.burn = 1.5 if u.kind == "dragon" else 1.1
		"melee":
			_strike(u)
		"shot":
			_shoot(u, _tip(u))


func _reaches(u: Dictionary, f: Dictionary) -> bool:
	if u.role == "shot":
		return f.pos.x < FRONT + 6.0
	return f.pos.distance_to(u.pos) < u.reach + (2.4 if u.kind == "dragon" else 0.0)


func _strike(u: Dictionary) -> void:
	var f: Dictionary = u.foe
	var L: Dictionary = _look[u.kind]
	var at: Vector2 = f.pos * TILE
	var big: bool = L.get("big", false)
	_anim.event({"type": "strike", "id": u.id, "dir": u.face, "target": f.id}, u.pos * TILE, at)
	if L.has("slash"):
		_play("slash_l" if big else "slash_s", L.slash, u.pos * TILE + Vector2.from_angle(u.face) * 7.0, 0.24, u.face)
		_dust(at, "fire", 5, 230.0, {"dir": u.face - PI / 2.0, "cone": 0.9, "life": 0.3})
	if L.has("stomp"):
		var foot: Vector2 = (u.pos * TILE).lerp(at, 0.6) + Vector2(0, TILE * 0.4)
		for i in 12:
			var a := i * TAU / 12.0
			_part("puff_s", _row("puff_s", "leather") * 3 + i % 3, foot + Vector2(cos(a), sin(a) * 0.5) * 14.0, Vector2(cos(a), sin(a) * 0.5) * 130.0, _rng.randf_range(0.4, 0.65), {"drag": 3.4})
		_dust(foot, "stone", 12, 200.0, {"life": 0.6, "g": 480.0, "lift": -150.0, "wide": 16.0})
		for o: Dictionary in _foes:
			if o != f and o.pos.distance_to(f.pos) < 1.3:
				_hurt(o, 1.5, u.face)
	_play("star" if big else "star_s", L.star, at, 0.2)
	_dust(at, L.dust, 7, 190.0, {"dir": u.face, "cone": 1.6, "life": 0.35, "g": 160.0})
	_hurt(f, 2.0, u.face)


func _shoot(u: Dictionary, tip: Vector2) -> void:
	var L: Dictionary = _look[u.kind]
	var to: Vector2 = u.foe.pos * TILE
	var big: bool = L.get("big", false)
	_anim.event({"type": "shoot", "id": u.id, "kind": u.kind, "dir": u.face}, tip, to)
	if L.has("flash"):
		_play("muzzle_l" if big else "muzzle_s", L.flash, tip, 0.13 if big else 0.1, u.face)
		_dust(tip, L.dust, 8 if big else 4, 210.0, {"dir": u.face, "cone": 0.9, "life": 0.28})
		if big:
			_puffs(tip, "smoke", 3, 60.0)
	else:
		_dust(tip, L.dust, 4, 90.0, {"dir": u.face, "cone": 1.2, "life": 0.25})
	_shots.append({"kind": u.kind, "a": tip, "b": to, "t": 0.0, "life": tip.distance_to(to) / (430.0 if u.kind == "howitzer" else 760.0), "foe": u.foe, "lob": u.kind == "howitzer"})


func _land(s: Dictionary) -> void:
	var L: Dictionary = _look[s.kind]
	var dir: float = (s.b - s.a).angle()
	if not BLAST.has(s.kind):
		_play("star_s", L.star, s.b, 0.2)
		_play("pop", L.pop, s.b, 0.24)
		_dust(s.b, L.dust, 6, 170.0, {"dir": dir + PI, "cone": 2.4, "life": 0.35})
		_hurt(s.foe, 1.0, dir)
		return
	var r: float = BLAST[s.kind] * TILE
	_play("boom_m" if r > TILE else "boom_s", L.boom, s.b, 0.62 if r > TILE else 0.45)
	_dust(s.b, L.boom, 12 + int(r / T), r * 4.0, {"life": 0.6, "g": 240.0, "lift": -70.0})
	_dust(s.b, "stone", 8, r * 3.0, {"life": 0.6, "g": 420.0, "lift": -120.0})
	_puffs(s.b, "smoke", 3 + int(r / TILE * 3.0), r * 1.2)
	_marks.append({"p": s.b, "r": r * 0.62, "col": Color(0.05, 0.03, 0.04, 0.34), "t": 0.0, "life": 3.5})
	for f: Dictionary in _foes:
		if f.pos.distance_to(s.b / TILE) < BLAST[s.kind]:
			_hurt(f, 3.0, (f.pos * TILE - s.b).angle())


## A stream while it lasts: fire that swells and opens into hooks, or a medic's light.
func _pour(u: Dictionary, dt: float) -> void:
	var tip := _tip(u)
	if u.role == "heal":
		var to: Vector2 = u.foe.pos * TILE
		if _rng.randf() < 40.0 * dt:
			_dust(tip.lerp(to, _rng.randf()), "leaf", 1, 26.0, {"life": 0.5, "lift": -30.0})
		if _rng.randf() < 5.0 * dt:
			_play("star_s", "leaf", to + Vector2(_rng.randf_range(-14, 14), _rng.randf_range(-16, 10)), 0.24)
		return
	var reach: float = u.reach * TILE
	var wide := 0.42 if u.kind == "dragon" else 0.34
	var n := (90.0 if u.kind == "dragon" else 55.0) * dt
	for i in int(n) + int(_rng.randf() < fmod(n, 1.0)):
		var life := _rng.randf_range(0.36, 0.54)
		var vel := Vector2.from_angle(u.face + _rng.randf_range(-wide, wide)) * reach * _rng.randf_range(0.7, 1.08) * 2.4 / (1.0 - exp(-2.4 * life))
		_part("curl", _rng.randi() % 3, tip, vel, life, {"drag": 2.4, "g": -40.0})
		_part("dust", _row("dust", "fire" if i % 2 else "gold"), tip, vel * _rng.randf_range(0.7, 1.15) + Vector2(0, _rng.randf_range(-60, 20)), life * _rng.randf_range(0.8, 1.5), {"drag": 2.0, "g": 60.0})
	if _rng.randf() < 5.0 * dt:
		_puffs(tip + Vector2.from_angle(u.face) * reach * 0.9, "smoke", 1, 40.0)
	for f: Dictionary in _foes:
		var d: Vector2 = f.pos * TILE - tip
		if d.length() < reach and absf(angle_difference(d.angle(), u.face)) < wide + 0.1:
			f.hp -= 2.6 * dt
			if _rng.randf() < 9.0 * dt:
				_dust(f.pos * TILE, "fire", 1, 20.0, {"life": 0.45, "lift": -70.0, "wide": 9.0})


## A zombie at the line claws at whoever stands before it.
func _bite(f: Dictionary) -> void:
	f.cool = _rng.randf_range(1.0, 2.2)
	for u: Dictionary in _squad:
		if u.role == "melee" and u.pos.distance_to(f.pos) < 1.9:
			var at: Vector2 = u.pos * TILE + Vector2(10, 4)
			_anim.event({"type": "bite", "id": f.id, "ranged": false, "target": u.id}, f.pos * TILE, at)
			_play("star_s", "red", at, 0.2)
			_dust(at, "steel", 4, 130.0, {"life": 0.3, "g": 260.0, "lift": -40.0})
			return


func _hurt(f: Dictionary, n: float, dir: float) -> void:
	f.hp -= n
	_dust(f.pos * TILE, "rot", 4, 150.0, {"dir": dir, "cone": 1.4, "life": 0.45, "g": 320.0, "lift": -50.0})


## It comes apart: head, arm, leg and bone, and a burst of what it was full of.
func _die(f: Dictionary) -> void:
	var at: Vector2 = f.pos * TILE
	_play("pop", "leaf", at, 0.22)
	_dust(at, "rot", 11, 170.0, {"life": 0.6, "g": 380.0, "lift": -90.0})
	_dust(at, "purple", 5, 130.0, {"life": 0.5, "g": 300.0, "lift": -70.0})
	for i in 5:
		if i > 1 and _rng.randf() < 0.4 or _bits.size() > 90:
			continue
		_bits.append({"row": int(f.id) % 3 * 5 + i, "p": at + Vector2(_rng.randf_range(-6, 6), 14), "v": Vector2.from_angle(_rng.randf() * TAU) * _rng.randf_range(20, 90) * Vector2(1, 0.55), "z": _rng.randf_range(10, 26),
			"vz": _rng.randf_range(90, 210), "turn": _rng.randf() * 8.0, "spin": _rng.randf_range(-22, 22), "t": 0.0, "life": _rng.randf_range(1.0, 1.7)})
	if _marks.size() < 60:
		_marks.append({"p": at + Vector2(0, 14), "r": _rng.randf_range(9, 16), "col": Color(0.17, 0.3, 0.2, 0.55), "t": 0.0, "life": 3.0})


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


## The room and its hall, `up` tiles of hull above them, as one texture; rebuilt when the window's
## shape or the theme changes. `side` is the column the room ends at.
func _ground(ci: CanvasItem, side: int, wide: int, up: int) -> void:
	var key := "%d %d %d %d" % [side, wide, up, Ui.theme]
	if key != _floor_key:
		_floor_key = key
		var off := Vector2i(4, up + 2)
		var p := RichFloor.stage(Vector2i(wide, rows) + off + Vector2i(6, 6), off, Rect2i(-4, 0, side + 4, rows), Rect2i(side, 1, wide - side + 6, 3), SQUAD[0][2])
		_floor = RichFloor.texture(RichFloor.paint(p))
		_corner = -Vector2(off) * TILE
	ci.draw_texture_rect(_floor, Rect2(_corner, _floor.get_size() * T), false)


func draw(ci: CanvasItem, wide: float, up: float) -> void:
	ci.draw_rect(Rect2(-TILE * 4.0, -up * 2.0, (wide + 8.0) * TILE, up * 4.0), RichFloor.rock_col())
	_ground(ci, int(wide) - 3, ceili(wide), ceili(up / TILE))
	for m: Dictionary in _marks:
		var k: float = minf(1.0, (1.0 - m.t / m.life) * 2.0)
		Pix.oval(ci, m.p, m.r, m.r * 0.55, Color(m.col, m.col.a * k))
		Pix.oval(ci, m.p, m.r * 0.6, m.r * 0.32, Color(m.col, m.col.a * k * 0.7))
	for g: Dictionary in _bits:
		if g.life - g.t > 0.35 or int(g.t * 24.0) % 2 == 0:
			Rich.fx(ci, "gore", g.row, posmod(int(g.turn), 8), g.p - Vector2(0, g.z))
	var bodies: Array = []
	for u: Dictionary in _squad:
		bodies.append([u.pos.y * TILE + Rich.dims(u.kind).y * 0.5 + (900.0 if u.kind in FLYERS else 0.0), u])
	for f: Dictionary in _foes:
		bodies.append([f.pos.y * TILE + Rich.dims(f.kind).y * 0.5, f])
	bodies.sort_custom(func(a: Array, b: Array) -> bool: return a[0] < b[0])
	for b: Array in bodies:
		var d := Rich.dims(b[1].kind)
		if b[1].kind != "hive":
			Pix.oval(ci, b[1].pos * TILE + Vector2(0, d.y * 0.5 - 2 * T), d.x * (0.28 if b[1].kind in FLYERS else 0.36), 2 * T, Color(0, 0, 0, 0.3 if Ui.dark() else 0.16))
	for b: Array in bodies:
		if b[1].kind in FLYERS:
			_loose(ci)
		_body(ci, b[1])
	for u: Dictionary in _squad:
		if u.role == "heal" and u.burn > 0.0:
			var a := _tip(u)
			Pix.line(ci, a, u.foe.pos * TILE, Color("66b84e", 0.55), 3)
			Pix.line(ci, a, u.foe.pos * TILE, Color("ecf9ac"))
	for s: Dictionary in _shots:
		var q := _flight(s)
		var L: Dictionary = _look[s.kind]
		var a: float = q[1].angle()
		for i in [2, 1, 0]:
			Rich.fx_dir(ci, "shot", L.shot, posmod(int(_time * 18.0), 3), q[0] - q[1] * T * 4.0 * i, a, Transform2D.IDENTITY, Color(1, 1, 1, 1.0 if i == 0 else 0.5 / i))
	_loose(ci, "curl")


func _body(ci: CanvasItem, b: Dictionary) -> void:
	var foe: bool = b.has("off")
	var face: float = PI if foe else b.face
	var ready := 0.0
	if not foe and b.role in ["melee", "shot"] and not b.foe.is_empty():
		ready = clampf(1.0 - b.cool / WIND, 0.0, 1.0)
	elif foe and not b.walk:
		ready = clampf(1.0 - b.cool / WIND, 0.0, 1.0)
	var k := _anim.clip(b.kind, b.id, {"face": face, "ready": ready, "walking": foe and b.walk, "busy": not foe and b.role == "shot" and b.kind != "hive", "loop": not foe and b.burn > 0.0,
		"flying": b.kind in FLYERS, "time": _time, "speed": 2.7})
	var pose := _anim.pose(b.id, face, ready, TILE)
	Rich.draw(ci, b.kind, k[0], k[1], b.pos * TILE - Vector2(0, _lift(b.kind)) + (pose.off if b.kind != "hive" else Vector2.ZERO), foe, Transform2D.IDENTITY, pose.tint)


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
