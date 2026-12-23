extends RefCounted
## How the units of sim/kit_specials_more.gd look beyond their sprites and attacks. View only: it reads the sim through
## `v` (the squad view) and never writes to it. view/kits.gd calls the hooks.

const Pix := preload("res://view/pix.gd")
const Rich := preload("res://view/rich.gd")
const Ui := preload("res://view/ui.gd")
const D := preload("res://sim/squad_defs.gd")
const Kit := preload("res://sim/kit_specials_more.gd")
const TILE := 48.0
const T := Pix.T
const KINDS := ["rewind_clock", "last_bell", "lodestone", "fate_die"]
const ROSE := Color("f09ad0")
const SEA := Color("7fd6d8")
const PALE := Color("fff3fb")
const GOLD := Color("f2bf45")
const ICE := Color("a6d8f6")
const GLOOM := Color("8a7a86")
const BACK := 0.55 # seconds a ghost takes to walk its last seconds backwards
const LINGER := 0.5 # and that its trail takes to go out
const SHOWN := 2.4 # seconds a die's face hangs over it
const HOPS := [[0.0, 0.46, 30.0], [0.46, 0.76, 15.0], [0.76, 0.93, 6.0], [0.93, 1.0, 0.0]] # a roll's bounces: from, to, art pixels high

var v: Node2D
var _time := 0.0
var _ghosts: Array = [] # {kind, way (board px, now to then), t, left}
var _dials: Array = [] # {p, t}: a clock's face on the floor, running backwards
var _rolls := {} # die id -> {t, time}
var _faces: Array = [] # {id, p, face, name, t}
var _hauled := {} # bug id -> the lodestone that drags it (board px)


func clear() -> void:
	_ghosts.clear()
	_dials.clear()
	_rolls.clear()
	_faces.clear()
	_hauled.clear()


func tick(dt: float) -> void:
	_time += dt
	for l: Array in [_ghosts, _dials, _faces]:
		for x: Dictionary in l:
			x.t += dt
	_ghosts = _ghosts.filter(func(g: Dictionary) -> bool: return g.t < BACK + LINGER)
	_dials = _dials.filter(func(d: Dictionary) -> bool: return d.t < 0.9)
	_faces = _faces.filter(func(f: Dictionary) -> bool: return f.t < SHOWN)
	for id: int in _rolls.keys():
		_rolls[id].t += dt
		if _rolls[id].t >= _rolls[id].time or v.sim.find(id).is_empty():
			_rolls.erase(id)
	_hauled.clear()
	var room: float = minf(1.0, v.atk._room()) if Rich.on else 0.0
	for u: Dictionary in v.sim.units:
		if u.has("hauls"):
			for id: int in u.hauls:
				_hauled[id] = v.px(u.pos)
		if u.has("fated") and randf() < 7.0 * dt * room:
			var good: bool = u.fated[-1].k > 0.0
			v.atk.dust(v.px(u.pos) + Vector2(randf_range(-14, 14), 16), "gold" if good else "smoke", 1, 10.0, {"life": 0.6, "lift": -70.0 if good else 12.0, "drag": 0.6})
	for z: Dictionary in v.sim.zones:
		if room <= 0.0:
			break
		if z.kind == "fate_cold" and randf() < 26.0 * dt * room:
			var q: Dictionary = v.sim.rooms[z.room]
			v.atk.dust(v.px(Vector2(randf_range(q.lo.x, q.hi.x), randf_range(q.lo.y, q.hi.y))) - Vector2(0, 30), "ice", 1, 14.0, {"life": 1.1, "lift": 34.0, "drag": 0.3})
		elif z.kind == "fate_clap" and randf() < 30.0 * dt * room:
			var a := randf() * TAU
			v.atk._part("dust", _orb_at(z) + Vector2.from_angle(a) * 70.0, -Vector2.from_angle(a) * 150.0, 0.42, {"drag": 0.0, "rot": Rich.fx_row("dust", "pink" if randf() < 0.5 else "cyan"), "s": 0})


## True when the look of this event is done here.
func event(e: Dictionary) -> bool:
	var at: Vector2 = v.px(e.pos) if e.has("pos") else Vector2.ZERO
	match e.type:
		"cast":
			return e.ability in ["rewind", "last_toll"]
		"rewind":
			_rewind(e, at)
			return true
		"toll":
			for i in 5:
				v.fx.ring(at, GOLD if i % 2 == 0 else PALE, 12.0, TILE * (3.0 + i * 1.6), 0.5 + i * 0.14, 5.0 - i * 0.6, {"delay": i * 0.07})
			if Rich.on:
				v.atk.star(at, "gold", true)
				v.atk._fxs("column", at, 0.6, {"name": "gold", "s": 14.0})
				v.atk.dust(at, "gold", 34, 380.0, {"life": 0.8, "drag": 2.6})
				v.atk.dust(at, "pink", 16, 260.0, {"life": 0.7, "drag": 2.6})
			v._shake = maxf(v._shake, 9.0)
			return true
		"fate_roll":
			_rolls[e.id] = {"t": 0.0, "time": float(e.time)}
			return true
		"fate":
			_fate(e, at)
			return true
		"fate_chill":
			if Rich.on:
				v.atk.star(at, "ice")
				v.atk.dust(at, "ice", 4, 110.0, {"life": 0.4})
			return true
		"fate_clap":
			_clap(e)
			return true
		"down":
			if Rich.on and e.kind in KINDS:
				_break(at, D.stats(e.kind).weight == "heavy")
				return true
	return false


## Marble does not bleed: it goes to pieces, and its light goes up.
func _break(at: Vector2, big: bool) -> void:
	v.atk.sheet("crumble_specials", at, 0.5)
	v.atk.star(at, "pink", big)
	v.atk.dust(at, "white", 26 if big else 14, 230.0, {"life": 0.7, "g": 460.0, "lift": -140.0, "wide": 10.0})
	v.atk.dust(at, "gold", 10, 200.0, {"life": 0.7, "g": 440.0, "lift": -150.0, "wide": 8.0})
	v.atk.dust(at, "pink", 10, 60.0, {"life": 1.1, "lift": -80.0, "wide": 10.0, "drag": 1.0})
	v.atk.dust(at, "cyan", 8, 60.0, {"life": 1.1, "lift": -80.0, "wide": 10.0, "drag": 1.0})
	v._shake = maxf(v._shake, 5.0 if big else 2.5)


# --- the rewind clock ---

func _rewind(e: Dictionary, at: Vector2) -> void:
	_dials.append({"p": at, "t": 0.0})
	for i in 3:
		v.fx.ring(at, SEA if i % 2 == 0 else ROSE, TILE * (5.0 + i * 1.5), 14.0, 0.45 + i * 0.1, 3.0)
	for r: Dictionary in e.back:
		var to: Vector2 = v.px(r.to)
		if r.from.distance_to(r.to) > 0.4:
			var way := PackedVector2Array()
			for p: Vector2 in r.way:
				if way.is_empty() or v.px(p).distance_to(way[-1]) > T * 2.0:
					way.append(v.px(p))
			way.append(to)
			_ghosts.append({"kind": r.kind, "way": way, "t": 0.0, "left": r.to.x > r.from.x})
		if Rich.on:
			v.atk._fxs("pop", to, 0.3, {"name": "ice"})
			if r.gain >= 1.0:
				v.atk.dust(to + Vector2(0, 14), "cyan", 7, 40.0, {"life": 0.8, "lift": -70.0, "wide": 14.0, "drag": 1.0})
				v.atk.dust(to + Vector2(0, 14), "pink", 5, 40.0, {"life": 0.8, "lift": -70.0, "wide": 14.0, "drag": 1.0})


func _along(way: PackedVector2Array, k: float) -> Vector2:
	var x := clampf(k, 0.0, 1.0) * (way.size() - 1)
	var i := mini(int(x), way.size() - 2)
	return way[i].lerp(way[i + 1], x - i)


func _ghost(ci: CanvasItem, g: Dictionary) -> void:
	var k: float = g.t / BACK
	var out := clampf(1.0 - (g.t - BACK) / LINGER, 0.0, 1.0)
	var n: int = g.way.size()
	# The thread it is wound back along, drawn as far as it has come.
	var end := clampf(k, 0.0, 1.0)
	for i in n - 1:
		if float(i) / (n - 1) < end:
			Pix.line(ci, g.way[i] + Vector2(0, 5 * T), g.way[i + 1] + Vector2(0, 5 * T), Color(SEA if i % 2 == 0 else ROSE, 0.75 * out), 2)
	if not Rich.has(g.kind):
		return
	var anim := "walk" if Rich.count(g.kind, "walk") > 0 else "idle"
	var far: bool = g.way[0].distance_to(g.way[-1]) > TILE * 1.6 # a short way has no room for more than one
	for i in 4:
		var u := (i + 0.5) / 4.0
		if u < end and far:
			Rich.draw(ci, g.kind, anim, 40 - i * 2, _along(g.way, u), g.left, v.fx.base, Color(0.75, 0.95, 1.0, 0.45 * out) if i % 2 == 0 else Color(1.0, 0.8, 0.95, 0.45 * out))
	if k < 1.0:
		Rich.draw(ci, g.kind, anim, 40 - int(g.t * 24.0), _along(g.way, k), g.left, v.fx.base, Color(0.85, 1.0, 1.0, 0.85))


## A great dial laid on the floor whose hand runs the wrong way round.
func _dial(ci: CanvasItem, d: Dictionary) -> void:
	var k: float = d.t / 0.9
	var a := 1.0 - k * k
	var r := TILE * 2.1
	Pix.disc(ci, d.p, r, Color(0.35, 0.22, 0.42, 0.35 * a))
	Pix.ring(ci, d.p, r, Color(GOLD, 0.9 * a), 2)
	Pix.ring(ci, d.p, r * 0.7, Color(SEA, 0.5 * a))
	for i in 12:
		var q := Vector2.from_angle(i * TAU / 12.0)
		Pix.line(ci, d.p + q * r * 0.8, d.p + q * r * 0.93, Color(PALE, 0.9 * a), 2 if i % 3 == 0 else 1)
	var turn := -PI / 2.0 - TAU * 1.5 * (1.0 - (1.0 - k) * (1.0 - k))
	for i in 6:
		Pix.line(ci, d.p, d.p + Vector2.from_angle(turn + i * 0.13) * r * 0.74, Color(ROSE if i % 2 == 0 else SEA, a * (0.9 - i * 0.14)), 2)
	Pix.line(ci, d.p, d.p + Vector2.from_angle(turn) * r * 0.78, Color(PALE, a), 2)


# --- the fate die ---

func _fate(e: Dictionary, at: Vector2) -> void:
	_faces.append({"id": e.id, "p": at, "face": e.face, "name": e.name, "t": 0.0})
	var mid: Vector2 = v.px(v.sim.rooms[e.room].centre)
	if not Rich.on:
		v.fx.ring(at, GOLD, 6.0, TILE * 1.2, 0.35, 3.0)
		return
	v.atk._quake(at + Vector2(0, 18), TILE * 0.7)
	v.atk.dust(at + Vector2(0, 14), "gold" if e.face > 1 else "smoke", 16, 190.0, {"life": 0.5, "lift": -40.0})
	v.atk.star(at, "gold" if e.face > 1 else "white", true)
	var ours: Array = v.sim.units.filter(func(u: Dictionary) -> bool: return Kit.room_of(v.sim, u) == e.room)
	match int(e.face):
		1:
			for u: Dictionary in ours:
				v.atk.puffs(v.px(u.pos) + Vector2(0, 14), 2, 40.0, {"small": true, "life": 0.7})
		2:
			for u: Dictionary in ours:
				v.atk._fxs("column", v.px(u.pos), 0.45, {"name": "gold", "s": 5.0})
				v.atk.dust(v.px(u.pos) + Vector2(0, 16), "pink", 9, 40.0, {"life": 0.9, "lift": -80.0, "wide": 14.0, "drag": 1.0})
		3:
			v.fx.ring(mid, ICE, 10.0, TILE * 8.0, 0.6, 4.0)
		4:
			for u: Dictionary in ours:
				v.atk.star(v.px(u.pos), "gold")
				v.atk.dust(v.px(u.pos) + Vector2(0, 16), "gold", 7, 90.0, {"life": 0.5, "lift": -120.0})
		5:
			v.atk._fxs("column", mid, 0.6, {"name": "gold", "s": 13.0})
			v.fx.ring(mid, GOLD, 10.0, TILE * 2.0, 0.5, 3.0)
			v.atk.dust(mid, "gold", 24, 170.0, {"life": 0.7, "lift": -40.0})


func _clap(e: Dictionary) -> void:
	var from: Vector2 = v.px(e.pos) - Vector2(0, TILE * 1.4)
	v.fx.ring(v.px(e.pos), PALE, 20.0, TILE * 9.0, 0.45, 6.0)
	v.fx.ring(v.px(e.pos), ROSE, 10.0, TILE * 7.0, 0.6, 4.0)
	v._shake = maxf(v._shake, 9.0)
	if not Rich.on:
		return
	v.atk._fxs("boom_l", from, 0.5, {"name": "pink"})
	for i in e.hits.size():
		var p: Vector2 = v.px(e.hits[i])
		if i < 26:
			v.atk._fxs("arc", from, 0.3, {"b": p, "name": "cyan"})
		v.atk._fxs("column", p, 0.32, {"name": "cyan", "s": 6.0})
		v.atk.dust(p, "pink" if i % 2 == 0 else "cyan", 6, 190.0, {"life": 0.45})


## A die in the air: it bounces lower each time and turns slower.
func _tumble(ci: CanvasItem, u: Dictionary, r: Dictionary) -> void:
	var k := clampf(r.t / r.time, 0.0, 1.0)
	var up := 0.0
	for h: Array in HOPS:
		if k >= h[0] and k < h[1]:
			up = sin((k - h[0]) / (h[1] - h[0]) * PI) * h[2]
	var c: Vector2 = v.px(v._unit_drawn(u))
	Pix.oval(ci, c + Vector2(0, 8 * T), (7.0 - up * 0.1) * T, 2 * T, Color(0, 0, 0, 0.35))
	if Rich.has("fate_die_roll"):
		Rich.draw(ci, "fate_die_roll", "roll", int((1.0 - (1.0 - k) * (1.0 - k)) * 47.0), c - Vector2(0, up * T), false, v.fx.base)


## The face it landed on, held up large over it with its name.
func _face(ci: CanvasItem, f: Dictionary) -> void:
	var u: Dictionary = v.sim.find(f.id)
	if u.has("rank"):
		f.p = v.px(v._unit_drawn(u))
	var p: Vector2 = f.p - Vector2(0, (32.0 + 7.0 * minf(1.0, f.t / 0.35) + f.t * 2.0) * T)
	var a := clampf((SHOWN - f.t) * 3.0, 0.0, 1.0)
	if Rich.has_fx("fate_face"):
		Rich.fx(ci, "fate_face", f.face - 1, mini(3, int(f.t / 0.07)), p, v.fx.base, false, Color(1, 1, 1, a))
	if f.t > 0.14:
		var at := p - Vector2(0, 16 * T + 8.0 / v.zoom)
		Ui.text_sharp(ci, at + Vector2(2, 2) / v.zoom, f.name, Ui.HEAD, Color(0, 0, 0, 0.8 * a), v.zoom, v.fx.base)
		Ui.text_sharp(ci, at, f.name, Ui.HEAD, Color(Ui.BAD if f.face == 1 else Color("ffe88a"), a), v.zoom, v.fx.base)


func _orb_at(z: Dictionary) -> Vector2:
	return v.px(z.pos) - Vector2(0, TILE * 1.4 + sin(_time * 3.0) * 2.0 * T)


# --- zones ---

## True when the zone is one of these units'.
func draw_zone(ci: CanvasItem, z: Dictionary) -> bool:
	match z.kind:
		"toll":
			_room_glow(ci, z.room, GOLD, minf(1.0, z.t * 2.0))
			var u: Dictionary = v.sim.find(z.owner)
			var c: Vector2 = v.px(u.pos if u.has("rank") else z.pos)
			for i in 3:
				var k := fmod(_time * 0.8 + i / 3.0, 1.0)
				Pix.ring(ci, c, TILE * (0.6 + 6.0 * k), Color(GOLD if i % 2 == 0 else PALE, (1.0 - k) * 0.55 * minf(1.0, z.t * 2.0)), 2, 1.0, true)
		"fate_cold":
			_room_glow(ci, z.room, ICE, minf(1.0, z.t * 1.5))
		"fate_clap":
			var c: Vector2 = v.px(z.pos)
			Pix.oval(ci, c, 11 * T, 5 * T, Color(0, 0, 0, 0.35))
			Pix.ring(ci, c, TILE * (0.8 + 0.1 * sin(_time * 6.0)), Color(ROSE, 0.7), 1, 0.5)
		"fate_friend":
			pass
		_:
			return false
	return true


## Light along the edge of a room's floor.
func _room_glow(ci: CanvasItem, r: int, col: Color, k: float) -> void:
	var a: Vector2 = v.px(v.sim.rooms[r].lo)
	var box := Rect2(a, v.px(v.sim.rooms[r].hi) - a)
	if not v.atk.view.intersects(box):
		return
	ci.draw_rect(box, Color(col, 0.07 * k))
	for i in 3:
		Pix.box_line(ci, box.grow(-(i + 1) * T), 3, Color(col, [0.7, 0.35, 0.15][i] * k * (0.85 + 0.15 * sin(_time * 5.0))))


# --- drawing ---

## Under every body, over them on the ground, and over the flyers.
func draw_floor(ci: CanvasItem) -> void:
	for d: Dictionary in _dials:
		_dial(ci, d)
	for u: Dictionary in v.sim.units:
		if u.has("hauls"):
			_pull(ci, u)
		if u.has("fated"):
			_luck(ci, u)
		if u.get("spared", -1) >= v.sim.tick:
			var d: Vector2 = v._unit_dims(u)
			Pix.ring(ci, v.stands(u) + Vector2(0, d.y * 0.5 - 2 * T), d.x * 0.45 + T, Color(GOLD, 0.85), 1, 0.5)
		if u.kind == "rewind_clock" and u.id in v.selected and u.ab <= 0.0:
			_foresee(ci, u)


## Rings of runes that close in on a lodestone, bright while it has hold of something.
func _pull(ci: CanvasItem, u: Dictionary) -> void:
	var c: Vector2 = v.px(u.pos)
	var r: float = D.stats(u.kind).passive.lodestone.radius * TILE
	if not v.atk.view.grow(r).has_point(c):
		return
	var on: bool = not u.hauls.is_empty()
	var a := 1.0 if on else 0.3
	Pix.ring(ci, c, r, Color(ROSE, 0.4 * a if not u.id in v.selected else 0.8))
	for i in 3:
		var k := fmod(_time * (0.42 if on else 0.16) + i / 3.0, 1.0)
		var q := r * (1.0 - k)
		if q < TILE * 0.7:
			continue
		var lit := a * minf(1.0, k * 5.0) * (0.45 + 0.45 * k)
		Pix.ring(ci, c, q, Color(SEA if i % 2 == 0 else ROSE, lit), 1, 1.0, true)
		if not Rich.has_fx("lode_rune"):
			continue
		for j in 8:
			var d := Vector2.from_angle(j * TAU / 8.0 + i * 0.4 - _time * 0.25)
			Rich.fx(ci, "lode_rune", (i * 2 + j) % 6, 2 if on and k > 0.5 else 1, c + d * q, v.fx.base, false, Color(1, 1, 1, minf(1.0, lit * 1.4)))


## What a die has done to one of ours: gold arrows rising, or a dull weight at its feet.
func _luck(ci: CanvasItem, u: Dictionary) -> void:
	var c: Vector2 = v.stands(u)
	var d: Vector2 = v._unit_dims(u)
	for g: Dictionary in u.fated:
		var a := minf(1.0, g.t * 2.0)
		var feet := c + Vector2(0, d.y * 0.5 - 2 * T)
		if g.k < 0.0:
			Pix.oval(ci, feet, d.x * 0.5 + 2 * T, 4 * T, Color(0.24, 0.16, 0.28, 0.55 * a))
			Pix.ring(ci, feet, d.x * 0.5 + 2 * T, Color(GLOOM, 0.9 * a), 2, 0.45)
		else:
			Pix.ring(ci, feet, d.x * 0.5 + 2 * T, Color(GOLD, 0.8 * a), 1, 0.45)


func _foresee(ci: CanvasItem, u: Dictionary) -> void:
	for r: Dictionary in Kit._returns(v.sim, u, D.stats(u.kind).ability):
		if r.from.distance_to(r.to) > 0.5:
			var to: Vector2 = v.px(r.to) + Vector2(0, 6 * T)
			Pix.line(ci, v.px(r.from) + Vector2(0, 6 * T), to, Color(SEA, 0.35))
			Pix.ring(ci, to, 5 * T, Color(SEA, 0.8), 1, 0.5)


func draw_over(ci: CanvasItem) -> void:
	for g: Dictionary in _ghosts:
		_ghost(ci, g)
	var spared := {}
	for z: Dictionary in v.sim.zones:
		if z.kind == "toll":
			spared[z.room] = maxf(spared.get(z.room, 0.0), z.t)
	for u: Dictionary in v.sim.units:
		if _rolls.has(u.id):
			_tumble(ci, u, _rolls[u.id])
		for g: Dictionary in u.get("fated", []):
			var c: Vector2 = v.px(v._unit_drawn(u))
			var w: float = v._unit_dims(u).x * 0.5 + T
			for i in 2:
				# Up beside one that is quick, down beside one that is slow.
				var k := fmod(_time * 1.6 + i * 0.5, 1.0)
				var up: bool = g.k > 0.0
				Pix.tri(ci, c + Vector2(w * (i * 2 - 1), (8.0 - 16.0 * (k if up else 1.0 - k)) * T), -PI / 2.0 if up else PI / 2.0, 5 * T, 3 * T, Color(GOLD if up else GLOOM, 1.0 - k))
		var left: float = spared.get(Kit.room_of(v.sim, u), 0.0)
		if left > 0.0:
			_spare(ci, u, left)


## Whoever cannot die stands in gold light, a hoop of it over the head, that flickers in the last second.
func _spare(ci: CanvasItem, u: Dictionary, left: float) -> void:
	if left < 1.0 and fmod(left, 0.2) < 0.08:
		return
	var c: Vector2 = v.px(v._unit_drawn(u))
	var d: Vector2 = v._unit_dims(u)
	var w: float = d.x * 0.5
	for i in 3:
		# Shafts of light at its back and sides.
		var x: float = w * (i - 1)
		ci.draw_rect(Rect2(Pix.snap(c + Vector2(x - T, -d.y * 0.4)), Vector2(2 * T, d.y * 0.85)), Color(1.0, 0.92, 0.6, 0.16 + 0.1 * sin(_time * 7.0 + i * 2.0 + u.id)))
	var top := c - Vector2(0, d.y * 0.5 + (9 + v.HEADROOM.get(u.get("look", u.kind), 0)) * T)
	if Rich.has_fx("bell_halo"):
		Rich.fx(ci, "bell_halo", 0, int(_time * 10.0 + u.id) % 8, top + Vector2(0, 4 * T), v.fx.base)
	else:
		Pix.ring(ci, top, 6 * T, GOLD, 1, 0.4)


func draw_air(ci: CanvasItem) -> void:
	for z: Dictionary in v.sim.zones:
		if z.kind == "fate_clap":
			var p := _orb_at(z)
			if Rich.has_fx("fate_orb"):
				Rich.fx(ci, "fate_orb", 0, int(_time * 12.0) % 8, p, v.fx.base)
			else:
				Pix.disc(ci, p, 8 * T, ROSE)
	for f: Dictionary in _faces:
		_face(ci, f)


## Marks on one bug whose body is drawn at `c` (board px).
func on_bug(ci: CanvasItem, b: Dictionary, c: Vector2) -> void:
	if not _hauled.has(b.id) or b.get("hauled", -9) < v.sim.tick - 2:
		return
	# Threads of light from it toward the stone, longest in the middle.
	var way: Vector2 = (_hauled[b.id] - c).normalized()
	var side := way.orthogonal()
	var k := fmod(_time * 2.2 + b.id * 0.37, 1.0)
	for i in 3:
		var p: Vector2 = c + side * (i - 1) * 6 * T + way * (4.0 + 9.0 * k) * T
		Pix.line(ci, p, p + way * (5.0 if i == 1 else 3.0) * T, Color(ROSE if (i + b.id) % 2 == 0 else SEA, 1.0 - k))


## More chips for a unit's card: Card._fx(name, tip, good, left, strong) dictionaries.
func on_card(u: Dictionary) -> Array:
	var Card: GDScript = v.card.get_script()
	var out: Array = []
	if u.kind == "last_bell":
		if u.get("look", "") == Kit.RINGING:
			out.append(Card._fx("Ringing", "None of your troops in this room can die.", 1))
		elif Kit.fresh(v.sim, u):
			out.append(Card._fx("Whole", "It has not rung this round.", 1))
		else:
			out.append(Card._fx("Cracked", "It has rung this round, and is whole again in the next.", -1))
	for z: Dictionary in v.sim.zones:
		if z.kind == "toll" and z.room == Kit.room_of(v.sim, u):
			out.append(Card._fx("Cannot die", "A bell rings here: its health stops at 1.", 1, z.t))
			break
	for g: Dictionary in u.get("fated", []):
		var pct := "%d%%" % roundi(absf(g.k) * 100.0)
		if g.k < 0.0:
			out.append(Card._fx(Kit.FATES[0], "A Fate Die makes it walk %s slower." % pct, -1, g.t, "-" + pct))
		else:
			out.append(Card._fx(Kit.FATES[3], "A Fate Die makes it %s." % ("attack %s faster" % pct if g.key == "rate" else "do %s more" % pct), 1, g.t, "+" + pct))
	if u.get("fate", {}).get("face", 0) > 0 and u.fate.t <= 0.0:
		out.append(Card._fx("Rolled %d" % u.fate.face, Kit.FATES[u.fate.face - 1] + ". It rolls again when the next wave starts.", 0))
	if u.has("hauls"):
		out.append(Card._fx("Drags", "Zombies it is dragging toward it now.", 0, -1.0, str(u.hauls.size())))
	return out
