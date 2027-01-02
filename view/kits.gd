extends RefCounted
## How the abilities, modes and traits of docs/units/kits.md look: circles, fields and traps on the floor,
## rays, tongues and lifted or flung bugs, drones, the nuke. View only: it reads the sim through `v` (the
## squad view) and never writes to it. The effect sheets are drawn by tools/pixel/rich/icons_new.py.

const Pix := preload("res://view/pix.gd")
const Rich := preload("res://view/rich.gd")
const D := preload("res://sim/squad_defs.gd")
const Settings := preload("res://view/settings.gd")

const TILE := 48.0
const T := Pix.T
const FLOAT := 15.0 # art pixels a lifted bug hangs over the floor
const RISE := 0.5 # seconds to take off or land
const FALL := 0.75 # last seconds of a nuke's wait, while the bomb is in sight
const CLOUD := 1.5 # seconds its cloud stands
const DRONE := 13.0 # art pixels a drone flies over its shadow
const LASH := 0.12 # seconds a tongue takes to reach its bug, after the wind-up
const WIND := 0.16 # that wind-up, as long as Anim.CAST
const RAY_STARS := {"kite_bloom": "ice", "dew_lens": "cyan", "snapvine": "red", "prism": "cyan"}
const CIRCLE := Color("ffd45e")
const SIGHT := Color("ff9d2e")
const LIFT := Color("55a4f4")
const FIELD := Color("7fd8f0")
const LEAF := Color("afe070")
const DOOM := Color("ff5a47")
const SPORE := Color("ff8c78")
const NIGHT := Color("cba2f8")
const NOVA := Color("64dcea")
const CHRONO := Color("9d8bf4")
## A ray's halo, body and core: a kind's own, else by the material its look names (`ray`, else `dust`).
const RAYS := {
	"cyan": [Color("165f86"), Color("2aa2c0"), Color("b5f8f5")], "gold": [Color("c98426"), Color("f2bf45"), Color("fffbdc")],
	"leaf": [Color("1f5132"), Color("66b84e"), Color("ecf9ac")], "pink": [Color("8b2766"), Color("f58bb4"), Color("fff0f2")],
	"purple": [Color("3a2170"), Color("9563dc"), Color("f4e0ff")], "fire": [Color("a82a14"), Color("ff9d2e"), Color("fffbd2")],
	"kite_bloom": [Color("1f3a94"), Color("55a4f4"), Color("eefcff")], "dew_lens": [Color("12527c"), Color("45c3d8"), Color("ffffff")],
	"snapvine": [Color("77172f"), Color("dc4350"), Color("ffe88a")], "prism": [Color("e4609f"), Color("76e9f0"), Color("ffffff")],
	"red": [Color("77172f"), Color("ea5a47"), Color("ffe0bd")], "ice": [Color("3a6fae"), Color("a6d8f6"), Color("ffffff")],
}
const ZONES := ["fungus", "nuke", "yamato", "nova_ball", "stasis", "timewarp"] # drawn here, not in squad_view

const EXTRAS := [preload("res://view/extras/humans_more.gd"), preload("res://view/extras/humans_heroes.gd"), preload("res://view/extras/beasts_more.gd"), preload("res://view/extras/beasts_heroes.gd"), preload("res://view/extras/plants_more.gd"), preload("res://view/extras/plants_heroes.gd"), preload("res://view/extras/specials.gd"), preload("res://view/extras/specials_more.gd"), preload("res://view/extras/casters.gd"), preload("res://view/extras/finishers.gd"), preload("res://view/extras/scent.gd"), preload("res://view/extras/guns.gd"), preload("res://view/extras/grows.gd"), preload("res://view/extras/late.gd"), preload("res://view/extras/beasts_wild.gd"), preload("res://view/extras/humans_fort.gd"), preload("res://view/extras/plants_bonds.gd"), preload("res://view/extras/humans_blood.gd"), preload("res://view/extras/orcs.gd"), preload("res://view/extras/camps.gd"), preload("res://view/extras/ice.gd"), preload("res://view/extras/dragons.gd"), preload("res://view/extras/wrath.gd")]

const GUNS_AT := 11 # guns.gd in EXTRAS
const SCENT_AT := 10
const LATE_AT := 13
const ROLLS_AT := 7
const ICE_AT := 20

var v: Node2D:
	set(to):
		v = to
		for x: RefCounted in extras:
			x.v = to
		_markers = extras.filter(func(x: RefCounted) -> bool: return x.has_method("on_bug"))
		_tinters = extras.filter(func(x: RefCounted) -> bool: return x.has_method("tint"))
var _markers: Array = [] # the extras that draw something on bugs
var _guns: RefCounted:
	get: return extras[GUNS_AT]
var ice: RefCounted:
	get: return extras[ICE_AT]
var _tinters: Array = [] # and those that colour units
var extras: Array = EXTRAS.map(func(x: GDScript) -> RefCounted: return x.new()) # the later units' own looks
var _time := 0.0
var _high := {} # unit id -> 0 on the floor to 1 in the air, while it differs from where it belongs
var _aloft := {} # bug id -> the same for a bug held in the air
var _flung := {} # body id -> {from (tiles), t, life, wait, arc}: drawn on its way to where the sim already has it
var _moded := {} # unit id -> whether it stood in its mode last frame
var _tongues: Array = [] # {u, b (ids), t, life}
var _sweeps: Array = [] # {u (id), p, a, b (board px), t, life, kind}
var _clouds: Array = [] # {p, r, t}
var _flies := {} # Vector2i(carrier id, drone) -> where it was a tick ago (tiles)
var _yank := -1 # the unit whose tongue takes the next flung bug
var _charging := {} # ship id -> how far its great gun is charged, 0 to 1; 2 for a moment after it fires
var _recoil := {} # ship id -> seconds left of that moment
var _lance := Vector2.INF # where the last great shot left from (board px)


func clear() -> void:
	for x: RefCounted in extras:
		x.clear()
	for d: Dictionary in [_high, _aloft, _flung, _moded, _flies, _charging, _recoil]:
		d.clear()
	for l: Array in [_tongues, _sweeps, _clouds]:
		l.clear()
	_yank = -1
	_lance = Vector2.INF


# --- where bodies are drawn ---

## How far up a unit is, 0 to 1: a mode can lift it off or set it down.
func high(u: Dictionary) -> float:
	return smoothstep(0.0, 1.0, _high[u.id]) if _high.has(u.id) else 1.0 if u.air else 0.0


## Board units a flung or lifted body is drawn above its spot.
func over(id: int) -> float:
	var y := 0.0
	if _aloft.has(id):
		y += smoothstep(0.0, 1.0, _aloft[id]) * (FLOAT + 1.5 * sin(_time * 3.0 + id)) * T
	if _flung.has(id):
		y += sin(PI * _way(_flung[id])) * _flung[id].arc
	return y


## Whether a bug is off the floor and drawn with the flyers.
func raised(id: int) -> bool:
	return _aloft.has(id) or _flung.has(id)


## How far a ship's great gun is charged: -1 when it is not at it, 2 while it kicks after the shot.
func charge(id: int) -> float:
	return _charging.get(id, -1.0)


func lance(other: Vector2) -> Vector2:
	return _lance if _lance != Vector2.INF else other


## Where a unit's ray or tongue, or the sun it charges, leaves it.
func tip(u: Dictionary, what := "beam_tip") -> Vector2:
	if Rich.has(u.kind) and Rich.has_point(u.kind, what):
		return v.px(v._unit_drawn(u)) + Rich.point(u.kind, what, u.face)
	return v.atk.unit_tip(u)


## Where a body on its way stands, given the spot the sim has it on (tiles).
func glide(id: int, p: Vector2) -> Vector2:
	return (_flung[id].from as Vector2).lerp(p, _way(_flung[id])) if _flung.has(id) else p


func _way(f: Dictionary) -> float:
	return clampf((f.t - f.wait) / f.life, 0.0, 1.0)


func _throw(id: int, from: Vector2, to: Vector2, wait := 0.0) -> void:
	var span := from.distance_to(to)
	if span < 0.05:
		return
	_flung[id] = {"from": from, "t": 0.0, "life": clampf(span / 11.0, 0.16, 0.5), "wait": wait, "arc": minf(1.9, 0.3 + span * 0.28) * TILE}


# --- events ---

## Whether an aura for the whole army lifts a unit, which is told by a mark of its own.
func lifted(u: Dictionary) -> bool:
	return extras.any(func(x: RefCounted) -> bool: return x.has_method("lifts") and x.lifts(u))


## Whether the marks beside a unit's bars are drawn: they are statuses too, and go by the same setting.
func marks() -> bool:
	return Settings.on("statuses")


## What a unit's picture is tinted with by a rule of his side.
func tint(u: Dictionary) -> Color:
	var out := Color.WHITE
	for x: RefCounted in _tinters:
		if not x.tints(u):
			continue
		out *= x.tint(u)
	return out


## How far above its place a gun that is on its way down is drawn, and how it is coloured.
func gun_height(t: Dictionary) -> float:
	return _guns.height(t)


func gun_tint(t: Dictionary) -> Color:
	return _guns.heat(t)


## An ability being aimed at `p` (tiles); true when an extra draws what it would do itself.
func aim(ci: CanvasItem, u: Dictionary, a: Dictionary, p: Vector2) -> bool:
	return extras.any(func(x: RefCounted) -> bool: return x.has_method("aim") and x.aim(ci, u, a, p))


## Called before the attack effects; true when the event's look is done here.
func event(e: Dictionary) -> bool:
	for x: RefCounted in extras:
		if x.event(e):
			return true
	var at: Vector2 = v.px(e.pos) if e.has("pos") else Vector2.ZERO
	match e.type:
		"cast":
			return _cast(e, at)
		"fling":
			var u: Dictionary = v.sim.find(_yank)
			_throw(e.id, e.pos, e.to, WIND + LASH if not u.is_empty() else 0.0)
			if not u.is_empty():
				_tongues.append({"u": _yank, "b": e.id, "t": -WIND, "life": LASH + _flung.get(e.id, {"life": 0.2}).life})
				if Rich.on:
					v.atk.dust(at, "pink", 8, 120.0, {"life": 0.4, "delay": WIND + LASH})
			elif Rich.on:
				v.atk.dust(at + Vector2(0, 14), "earth", 3, 110.0, {"life": 0.35, "lift": -40.0, "g": 240.0})
			_yank = -1
			return true
		"sweep":
			_sweeps.append({"u": e.get("id", -1), "p": at, "a": v.px(e.a), "b": v.px(e.b), "t": 0.0, "life": 0.34, "kind": e.get("kind", "sun_reed")})
			return true
		"consume":
			_drain(at, v.px(e.to))
			return true
		"boom":
			return _boom(e, at)
		"yamato":
			var u: Dictionary = v.sim.find(e.id)
			_lance = tip(u, "s_tip") if u.has("face") else at
			_recoil[e.id] = 0.36
			if Rich.on:
				v.atk._fxs("muzzle_l", _lance, 0.18, {"name": "fire", "rot": (v.px(e.to) - _lance).angle()})
				v.atk.star(_lance, "fire", true)
				v.atk.puffs(_lance, 6, 110.0, {"wide": 8.0})
				v.atk.dust(_lance, "fire", 24, 260.0, {"life": 0.5})
			v._shake = maxf(v._shake, 6.0)
			return true
		"join":
			if e.kind in ["mothling", "changeling"]:
				return true # they hatch, they are not beamed in
			for u: Dictionary in v.sim.units if Rich.on else []:
				var p: Dictionary = v.sim.ustats(u).get("passive", {})
				if p.has("warp") and u.pos.distance_to(e.pos) <= _radius(p.warp, 2.0) + 0.5:
					for i in 2:
						v.atk._fxs("arc", tip(u, "s_tip"), 0.3, {"b": at + Vector2(0, 10), "name": "cyan", "delay": i * 0.06})
			return false
		"spat", "smash", "bile", "risen", "call":
			_horde(e, at)
			return true
		"uncloak":
			if Rich.on:
				var u: Dictionary = v.sim.find(e.id)
				var c: Vector2 = v.px(v._unit_drawn(u)) if u.has("face") else at
				v.atk._fxs("pop", c, 0.26, {"name": "ice"})
				v.atk.dust(c, "ice", 10, 90.0, {"life": 0.4, "wide": 14.0})
			return true
		"toss":
			if Rich.on:
				v.atk.dust(at - Vector2(0, 10), "orange", 4, 70.0, {"dir": (e.to - e.pos).angle(), "cone": 1.0, "life": 0.25})
			return true
		"shade":
			if Rich.on:
				for p: Vector2 in [at, v.px(e.to)]:
					v.atk.dust(p, "purple", 14, 130.0, {"life": 0.5, "wide": 8.0})
				v.atk._fxs("pop", v.px(e.to), 0.28, {"name": "purple"})
				v.atk.star(v.px(e.to), "purple", true)
			return true
		"hit":
			if e.kind == "bomber" and Rich.on:
				# Only its deployed gun hits a single bug: a pillar of light comes down on it.
				var tone: String = v.atk.LOOK.bomber.dust
				v.atk._fxs("column", at, 0.3, {"name": tone, "s": 9.0})
				v.atk.blast(at, TILE * 0.8, tone)
				return true
		"shoot":
			if e.get("drone", false):
				if Rich.on:
					v.atk._fxs("muzzle_s", at - Vector2(0, DRONE * T), 0.08, {"name": "fire", "rot": e.dir})
				return true
	return false


func _cast(e: Dictionary, at: Vector2) -> bool:
	var from: Vector2 = v.px(e.get("from", e.pos))
	match e.ability:
		"abduct":
			_yank = e.id
			return true
		"hop":
			if e.kind == "raider":
				_throw(e.id, e.from, e.pos)
				if Rich.on:
					v.atk.puffs(from + Vector2(0, 18), 6, 120.0, {"wide": 8.0, "life": 0.6})
					v.atk.dust(from + Vector2(0, 14), "fire", 16, 170.0, {"dir": PI / 2.0, "cone": 1.6, "life": 0.4})
				return true
			if e.kind == "nightthorn":
				if Rich.on:
					for p: Vector2 in [from, at]:
						v.atk.dust(p, "purple", 14, 120.0, {"life": 0.5, "wide": 8.0})
					v.atk._fxs("pop", at, 0.24, {"name": "purple"})
				return true
	if not Rich.on:
		return false
	var a: Dictionary = D.spell(D.stats(e.kind), e.ability)
	match e.ability:
		"cloak":
			v.atk._fxs("pop", at - Vector2(0, 10 * T * high(v.sim.find(e.id))) if not v.sim.find(e.id).is_empty() else at, 0.26, {"name": "cyan"})
			v.atk.dust(at - Vector2(0, 24), "cyan", 18, 100.0, {"life": 0.6, "wide": 18.0, "lift": -20.0})
			return true
		"yamato", "lift", "stasis", "nova_ball", "shade":
			# What follows is drawn from the sim's own state.
			v.atk.star(from - Vector2(0, 14), {"yamato": "fire", "stasis": "ice", "nova_ball": "cyan", "shade": "purple"}.get(e.ability, "cyan"))
			return true
		"nuke":
			v.fx.ring(at, DOOM, TILE * 2.0, 10.0, 0.4, 3.0)
			v.atk.star(at, "red", true)
			return true
		"align":
			v.atk._fxs("pop", at - Vector2(0, 30), 0.3, {"name": "fire"})
			v.atk.star(at - Vector2(0, 30), "fire", true)
			v.atk.dust(at - Vector2(0, 30), "fire", 18, 150.0, {"life": 0.5})
			return true
		"fungus":
			var r: float = float(a.get("radius", 2.0)) * TILE
			v.atk._burst(at, r, "red")
			v.atk.dust(at, "pink", 16, r * 3.0, {"life": 0.6, "g": 300.0, "lift": -80.0})
			for i in 10:
				v.atk.dust(from.lerp(at, i / 10.0) - Vector2(0, sin(i / 10.0 * PI) * TILE), "pink", 1, 30.0, {"life": 0.5, "delay": i * 0.012})
			return true
		"changeling":
			v.atk._fxs("pop", at, 0.28, {"name": "pink"})
			v.atk.dust(at, "pink", 14, 150.0, {"life": 0.5, "g": 300.0, "lift": -90.0})
			return true
		"timewarp":
			v.fx.ring(at, CHRONO, float(a.get("radius", 3.0)) * TILE, 8.0, 0.5, 3.0)
			v.atk.dust(at, "purple", 24, 220.0, {"life": 0.8, "drag": 2.4})
			return true
	return false


func _boom(e: Dictionary, at: Vector2) -> bool:
	if not Rich.on:
		return false
	var r: float = e.radius * TILE
	match e.kind:
		"quake", "nova": # of a cast that takes a while to come down, which has shown it all
			return true
		"nuke":
			_clouds.append({"p": at, "r": r, "t": 0.0})
			v.atk._quake(at, r)
			v.fx.ring(at, Color.WHITE, r * 0.2, r * 1.3, 0.35, 5.0)
			v.fx.ring(at, Color("ff9d2e"), r * 0.1, r * 1.1, 0.6, 4.0)
			v.atk.dust(at, "fire", 60, r * 4.6, {"life": 1.0, "g": 200.0, "lift": -120.0})
			v.atk.dust(at, "grit", 26, r * 3.4, {"life": 0.9, "g": 460.0, "lift": -170.0})
			for i in 22:
				var out := Vector2.from_angle(i * TAU / 22.0) * Vector2(1.0, 0.6)
				v.atk.puffs(at + out * r * 0.5, 1, r * 1.6, {"dir": out.angle(), "cone": 0.3, "life": 1.0, "delay": 0.05})
			v.atk.marks.append({"k": "scorch", "p": at, "r": r * 0.9, "t": 0.0, "life": 6.0, "seed": randi()})
			v._shake = maxf(v._shake, 16.0)
			return true
		"yamato":
			_shell(_lance if _lance != Vector2.INF else at - Vector2(0, TILE), at, maxf(r, TILE * 1.1))
			return true
		"bomber":
			var tone: String = v.atk.LOOK.bomber.dust
			v.atk._fxs("boom_s", at, 0.4, {"name": tone})
			v.atk.dust(at, tone, 8, 180.0, {"life": 0.4})
			return true
		"raider":
			v.atk.blast(at, r * 0.8, "fire")
			return true
		"nova_ball":
			v.atk.blast(at, r, "cyan")
			v.atk._quake(at + Vector2(0, TILE * 0.3), r)
			v.fx.ring(at, Color.WHITE, r * 0.1, r * 1.1, 0.25, 6.0)
			v.fx.ring(at, NOVA, r * 0.2, r * 1.2, 0.45, 4.0)
			for i in 36:
				v.atk._part("dust", at, Vector2.from_angle(i * TAU / 36.0) * r * 3.6, 0.6, {"drag": 3.4, "rot": Rich.fx_row("dust", "cyan" if i % 3 > 0 else "ice"), "s": 0})
			v._shake = maxf(v._shake, 8.0)
			return true
		"stasis":
			v.fx.ring(at, Color("d9f3ff"), 6.0, r, 0.3, 4.0)
			v.atk._fxs("pop", at, 0.3, {"name": "ice"})
			v.atk.star(at, "ice", true)
			v.atk.dust(at, "ice", 30, r * 3.4, {"life": 0.6, "drag": 3.0})
			return true
		"puffer":
			v.atk._burst(at, r, "leaf")
			v.atk.dust(at, "leaf", 14, r * 4.0, {"life": 0.6, "g": 420.0, "lift": -130.0})
			v.fx.ring(at, LEAF, 6.0, r, 0.25, 3.0)
			return true
	return false


## The great shot itself: a shaft from muzzle to target, and what it does there.
func _shell(a: Vector2, b: Vector2, r: float) -> void:
	v.atk._fxs("ray", a, 0.5, {"b": b, "cols": RAYS.fire, "w": 13})
	v.atk._fxs("muzzle_l", a, 0.16, {"name": "fire", "rot": (b - a).angle()})
	v.atk.blast(b, r, "fire")
	v.atk.dust(b, "fire", 30, 330.0, {"dir": (b - a).angle(), "cone": 1.8, "life": 0.7, "g": 200.0})
	for i in 18:
		v.atk.dust(a.lerp(b, i / 18.0), "gold", 1, 70.0, {"life": 0.6})
	v._shake = maxf(v._shake, 9.0)


## Red drops drawn out of `b` into `a`.
func _drain(a: Vector2, b: Vector2) -> void:
	if not Rich.on:
		return
	a.y -= 10 * T
	for i in 12:
		var life := randf_range(0.3, 0.5)
		v.atk._part("dust", b + Vector2(randf_range(-8, 8), randf_range(-8, 8)), (a - b) / life, life, {"drag": 0.0, "rot": Rich.fx_row("dust", "red"), "s": i % 2, "delay": i * 0.025})
	v.atk.star(b, "red")


# --- the clock ---

## Before each sim tick: where the drones are, so they glide between ticks.
func mark() -> void:
	_flies.clear()
	for u: Dictionary in v.sim.units:
		var ds: Array = u.get("drones", [])
		for i in ds.size():
			_flies[Vector2i(u.id, i)] = ds[i].pos


func tick(dt: float) -> void:
	for x: RefCounted in extras:
		x.tick(dt)
	_time += dt
	var room: float = minf(1.0, v.atk._room()) if Rich.on else 0.0
	for id: int in _flung.keys():
		_flung[id].t += dt
		if _flung[id].t >= _flung[id].wait + _flung[id].life:
			_flung.erase(id)
	for l: Array in [_tongues, _sweeps, _clouds]:
		for x: Dictionary in l:
			x.t += dt
	_tongues = _tongues.filter(func(x: Dictionary) -> bool: return x.t < x.life)
	_sweeps = _sweeps.filter(func(x: Dictionary) -> bool: return x.t < x.life)
	_clouds = _clouds.filter(func(x: Dictionary) -> bool: return x.t < CLOUD)
	_charging.clear()
	for id: int in _recoil.keys():
		_recoil[id] -= dt
		_charging[id] = 2.0
		if _recoil[id] <= 0.0:
			_recoil.erase(id)
	var held := {}
	for b: Dictionary in v.sim.bugs:
		if b.get("lift", 0.0) > 0.0:
			held[b.id] = true
			_aloft[b.id] = minf(1.0, _aloft.get(b.id, 0.0) + dt / 0.35)
	for id: int in _aloft.keys():
		if not held.has(id):
			_aloft[id] -= dt / 0.18
			if _aloft[id] <= 0.0:
				_aloft.erase(id)
	for u: Dictionary in v.special():
		if _stirs(u.kind) or u.veil > 0.0 or u.has("form") or u.has("shade") or u.has("aligned") or u.get("holding", -1) >= 0 or _flung.has(u.id): # most units have nothing of this to show
			_unit_tick(u, dt, room)
	for d: Dictionary in [_moded, _high]:
		for id: int in d.keys():
			if v.sim.find(id).is_empty():
				d.erase(id)
	for z: Dictionary in v.sim.zones:
		if z.kind in ZONES:
			_zone_tick(z, dt, room)
	for s: Dictionary in _sweeps:
		if room > 0.0:
			var p: Vector2 = (s.a as Vector2).lerp(s.b, s.t / s.life)
			var tone := _ray_name({"kind": s.kind}, "fire")
			v.atk.dust(p, RAY_STARS.get(tone, tone), 3, 110.0, {"life": 0.5, "lift": -60.0, "wide": 5.0})
			if randf() < 0.5:
				v.atk._part("curl", p, Vector2(randf_range(-20, 20), -50), 0.35, {"drag": 1.0, "g": -20.0, "rot": Rich.fx_row("curl", "fire") * 3 + randi() % 3})


static var _stirring := {} # kind -> whether _unit_tick has anything to do for it by itself


static func _stirs(kind: String) -> bool:
	var got: Variant = _stirring.get(kind)
	if got == null:
		var s := D.stats(kind)
		got = s.has("mode") or s.role == "beam" or s.get("passive", {}).has("warp")
		_stirring[kind] = got
	return got


func _unit_tick(u: Dictionary, dt: float, room: float) -> void:
	var s: Dictionary = v.sim.ustats(u)
	var md: Dictionary = s.get("mode", {})
	if not md.is_empty():
		# While it changes over it already climbs or sinks toward the form it is taking.
		var up: bool = u.air
		if u.shift > 0.0:
			up = D.stats(u.kind, u.mode_to).get("air", false)
		var goal := 1.0 if up else 0.0
		var h := move_toward(_high.get(u.id, 1.0 if u.air else 0.0), goal, dt / minf(RISE, maxf(0.05, md.get("time", RISE))))
		_high[u.id] = h
		if _moded.has(u.id) and _moded[u.id] != u.moded and Rich.on:
			_changed(u, md.name)
		_moded[u.id] = u.moded
		if u.shift > 0.0 and md.name == "siege" and randf() < 9.0 * dt * room:
			v.atk.puffs(v.px(u.pos) + Vector2(randf_range(-34, 34), 26), 1, 40.0, {"small": true, "life": 0.5})
		if u.shift > 0.0 and md.name == "burrow" and randf() < 26.0 * dt * room:
			v.atk.dust(v.px(u.pos) + Vector2(randf_range(-14, 14), 18), "earth", 2, 130.0, {"dir": -PI / 2.0, "cone": 1.8, "life": 0.5, "g": 420.0, "lift": -50.0})
	var sh: Dictionary = u.get("shade", {})
	if not sh.is_empty() and sh.get("t", 1.0) > 0.0:
		if randf() < 24.0 * dt * room:
			v.atk.dust(v.px(sh.pos) + Vector2(randf_range(-6, 6), randf_range(-4, 18)), "purple", 1, 20.0, {"life": 0.5, "lift": -20.0})
	if room <= 0.0 or not (_flung.has(u.id) or u.veil > 0.0 or u.get("aligned", 0.0) > 0.0 or s.role == "beam" or s.get("passive", {}).has("warp") or u.get("holding", -1) >= 0):
		return
	var c: Vector2 = v.px(v._unit_drawn(u))
	if not v.atk._seen(c):
		return
	if _flung.has(u.id) and randf() < 70.0 * dt:
		v.atk.dust(c + Vector2(-6 * cos(u.face), 12), "fire", 2, 60.0, {"dir": PI / 2.0, "cone": 1.0, "life": 0.35})
		v.atk.puffs(c + Vector2(0, 16), 1, 20.0, {"small": true, "life": 0.4})
	if u.veil > 0.0 and randf() < 2.5 * dt * room:
		v.atk.dust(c, "ice", 1, 14.0, {"life": 0.5, "wide": 16.0, "s": 1})
	if u.get("aligned", 0.0) > 0.0 and randf() < 16.0 * dt * room:
		v.atk.dust(c, "fire", 1, 40.0, {"life": 0.4, "wide": 16.0})
	if s.role == "beam" and u.firing:
		var foe: Dictionary = v.sim.find(u.beam)
		if not foe.is_empty() and randf() < (18.0 + 30.0 * _heat(u, s)) * dt * room:
			var p: Vector2 = v.middle(foe)
			v.atk.dust(p, RAY_STARS.get(_ray_name(u), _ray_name(u)), 1, 150.0, {"dir": (p - c).angle(), "cone": 2.6, "life": 0.35, "g": 200.0, "lift": -40.0})
	var p: Dictionary = s.get("passive", {})
	if p.has("warp") and randf() < 9.0 * dt * room:
		var r: float = _radius(p.warp, 2.0) * TILE
		v.atk.dust(v.px(u.pos) + Vector2.from_angle(randf() * TAU) * r * sqrt(randf()) * Vector2(1.0, 0.7), "cyan", 1, 6.0, {"life": 0.9, "lift": -50.0, "drag": 0.5})
	if u.get("holding", -1) >= 0 and randf() < 22.0 * dt * room:
		var b: Dictionary = v.sim.find(u.holding)
		if not b.is_empty():
			v.atk.dust(v.stands(b) + Vector2(randf_range(-16, 16), 16), "cyan", 1, 6.0, {"life": 0.6, "lift": -80.0, "drag": 0.4})


## The moment a unit is through with changing over.
func _changed(u: Dictionary, name: String) -> void:
	var at: Vector2 = v.px(u.pos)
	match name:
		"burrow":
			v.atk._dig(at)
		"land":
			if u.air:
				v.atk.puffs(at + Vector2(0, 24), 6, 120.0, {"col": "earth", "wide": 14.0, "life": 0.6})
			else:
				v.atk._quake(at + Vector2(0, TILE * 0.35), TILE * 1.1)
				v._shake = maxf(v._shake, 3.0)
		"defend":
			if u.moded:
				v.fx.ring(v.px(u.mark), CIRCLE, 10.0, _radius(u_circle(u), 2.0) * TILE, 0.4, 3.0)
		"phase":
			v.atk._fxs("pop", at - Vector2(0, 30), 0.3, {"name": "cyan"})
			if u.moded:
				v.fx.ring(at, FIELD, 10.0, _radius(v.sim.ustats(u).get("passive", {}).get("warp", {}), 2.0) * TILE, 0.45, 3.0)
		"watch":
			v.atk.star(v.px(v._unit_drawn(u)), "leaf", true)


## Kinds the loops here and in extras/ name, or whose traits they ask for. A new one has to be told here.
const NAMED := ["dart_wasp", "brood_egg", "herald", "science_balloon", "prowler", "battle_bus", "scapegoat", "harpooner"]
const TRAITS := ["warp", "sight", "canopy", "rise", "lays", "egg", "battery", "drags", "mine", "shelter"]
const MARKS := ["frenzy", "blast", "trick", "sewn", "husk", "reel", "borne", "goat_t", "hauls", "fated", "form", "shade", "aligned", "drones", "seen", "fed_tick"] # what only some units have, for the same loops
static var _noted := {} # kind -> notes()


## Whether a kind has anything of its own that the scripts draw or stir.
static func notes(kind: String) -> bool:
	var got: Variant = _noted.get(kind)
	if got == null:
		got = kind in NAMED or _stirs(kind) or kind.begins_with("sea_") or [D.stats(kind), D.stats(kind, true)].any(func(s: Dictionary) -> bool:
			var p: Dictionary = s.get("passive", {})
			return TRAITS.any(func(t: String) -> bool: return p.has(t)) or p.get("aura", {}).has("for"))
		_noted[kind] = got
	return got


## Whether the loops over units here and in extras/ may have something for this one: they ask v.special() for them. The library says the
## same after a tick (`noted` in rust/gd/src/lib.rs), and tools/paint_check.gd and tests/rust_check.gd that it leaves nobody out.
static func special(u: Dictionary) -> bool:
	return notes(u.kind) or u.firing or u.veil > 0.0 or u.get("holding", -1) >= 0 or u.get("ember", -1) >= 0 or u.get("court", 0) > 0 or u.get("wild", 0.0) > 0.0 or u.get("ablaze", 0.0) > 0.0 or u.get("frost", 0.0) > 0.0 or u.get("curse", 0) > 0 or not u.cargo.is_empty() or not u.get("links", []).is_empty() or MARKS.any(func(k: String) -> bool: return u.has(k))


## Whom an extra keeps in motion, by id.
func rolling() -> Dictionary:
	return extras[ROLLS_AT]._rolls


## Whom something hangs on that on_bug() draws, besides what the sim has laid on them.
func gripped() -> Array:
	var out: Array = []
	for x: RefCounted in extras:
		if x.has_method("gripped"):
			out.append_array(x.gripped())
	return out


## What rises from a body whatever it does: sleep, and the scent of blood.
func fumes(u: Dictionary, c: Vector2, odds: float) -> void:
	if randf() < 2.5 * odds and extras[LATE_AT]._asleep(u):
		v.atk.dust(c - Vector2(0, 8 * T), "purple", 1, 10.0, {"life": 1.1, "lift": -50.0, "wide": 8.0})
	if extras[SCENT_AT].tints(u) and u.hp > 0.0 and randf() < 1.2 * v.sim.scent * odds:
		var d: Vector2 = v._unit_dims(u)
		v.atk.dust(c + Vector2(0, d.y * 0.2), "red", 1, 30.0, {"life": 0.7, "lift": -70.0, "wide": d.x * 0.35})


## Seconds since the last step of Blood Scent.
func howl() -> float:
	return extras[SCENT_AT]._howl


static var _floored := {} # kind -> whether anything of its is ever drawn on the floor by draw_floor


static func _has_floor(kind: String) -> bool:
	var got: Variant = _floored.get(kind)
	if got == null:
		var p: Dictionary = D.stats(kind).get("passive", {})
		var q: Dictionary = D.stats(kind, true).get("passive", {})
		got = D.stats(kind).has("mode") or ["sight", "canopy", "warp"].any(func(k: String) -> bool: return p.has(k) or q.has(k))
		_floored[kind] = got
	return got


static func u_circle(u: Dictionary) -> Dictionary:
	return D.stats(u.kind).get("mode", {}).get("circle", {})


## A trait's radius: it is written {radius} or as a bare number.
static func _radius(p: Variant, other: float) -> float:
	return float(p.get("radius", other)) if p is Dictionary else float(p) if (p is float or p is int) else other


func _zone_tick(z: Dictionary, dt: float, room: float) -> void:
	var c: Vector2 = v.px(z.pos)
	if z.kind == "yamato":
		_charging[z.owner] = clampf(1.0 - z.t / maxf(0.1, z.charge), 0.0, 1.0)
		var from := _muzzle(z)
		if room > 0.0 and randf() < 60.0 * dt:
			var a := randf() * TAU
			v.atk._part("dust", from + Vector2.from_angle(a) * 44.0, -Vector2.from_angle(a) * 150.0, 0.28, {"drag": 0.0, "rot": Rich.fx_row("dust", "fire" if randf() < 0.6 else "gold"), "s": 0})
		return
	if room <= 0.0 or not v.atk._seen(c):
		return
	var r: float = float(z.get("radius", 1.0)) * TILE
	match z.kind:
		"nova_ball":
			if randf() < 60.0 * dt * room:
				v.atk.dust(c + Vector2(randf_range(-10, 10), randf_range(4, 14)), "cyan" if randf() < 0.7 else "ice", 1, 40.0, {"life": 0.5, "lift": -20.0})
		"fungus":
			if randf() < r / TILE * 7.0 * dt * room:
				v.atk.dust(c + Vector2.from_angle(randf() * TAU) * r * sqrt(randf()) * 0.9, "pink", 1, 14.0, {"life": 0.9, "lift": -28.0, "drag": 0.6})
		"timewarp":
			if randf() < r / TILE * 5.0 * dt * room:
				var a := randf() * TAU
				v.atk._part("dust", c + Vector2.from_angle(a) * r * randf_range(0.3, 0.95), Vector2.from_angle(a + PI / 2.0) * 22.0, 1.1, {"drag": 0.2, "rot": Rich.fx_row("dust", "purple"), "s": 0})
		"nuke":
			if z.t < FALL and randf() < 40.0 * dt * room:
				v.atk.puffs(_bomb(c, z.t) - Vector2(0, 30), 1, 14.0, {"small": true, "life": 0.6})


## Where a charge-up sits: the tip of the ship that is charging.
func _muzzle(z: Dictionary) -> Vector2:
	var u: Dictionary = v.sim.find(z.owner)
	return tip(u, "s_tip") if u.has("face") else v.px(z.from) - Vector2(0, 10 * T)


func _bomb(c: Vector2, left: float) -> Vector2:
	return c - Vector2(0, TILE * 11.0 * clampf(left / FALL, 0.0, 1.0) + 14 * T)


# --- drawing: under the bodies ---

func draw_floor(ci: CanvasItem) -> void:
	for x: RefCounted in extras:
		x.draw_floor(ci)
	for u: Dictionary in v.special():
		if not u.has("form") and not u.has("shade") and not _has_floor(u.kind):
			continue
		var s: Dictionary = v.sim.ustats(u)
		var p: Dictionary = s.get("passive", {})
		var picked: bool = u.id in v.selected
		var ring := u_circle(u)
		if not ring.is_empty() and (u.mode_to if u.shift > 0.0 else u.moded):
			circle(ci, v.px(u.mark), _radius(ring, 2.0) * TILE, picked, 1.0 if u.shift <= 0.0 else 0.5)
			if picked:
				Pix.line(ci, v.px(v._unit_drawn(u)), v.px(u.mark), Color(CIRCLE, 0.3))
		if p.has("sight") and (picked or u.moded):
			var r: float = _radius(p.sight, 3.0) * TILE
			Pix.ring(ci, v.px(u.pos), r, Color(SIGHT, 0.55 if picked else 0.3))
			var pulse := fmod(_time * 0.45 + u.id * 0.13, 1.0)
			Pix.ring(ci, v.px(u.pos), r * pulse, Color(SIGHT, 0.4 * (1.0 - pulse)), 1, 1.0, true)
		if p.has("canopy"):
			_canopy(ci, v.stands(u), _radius(p.canopy, 4.0) * TILE, picked)
		if p.has("warp"):
			_field(ci, v.px(u.pos), _radius(p.warp, 2.0) * TILE)
		var sh: Dictionary = u.get("shade", {})
		if not sh.is_empty() and sh.get("t", 1.0) > 0.0:
			var to: Vector2 = v.px(sh.get("to", sh.pos)) + Vector2(0, 7 * T)
			Pix.ring(ci, to, 7 * T, Color(NIGHT, 0.8), 1, 0.5)
			Pix.ring(ci, to, 4 * T, Color(NIGHT, 0.4 + 0.3 * sin(_time * 9.0)), 1, 0.5)
	for s: Dictionary in _sweeps:
		# The scorched track behind the ray.
		var p: Vector2 = (s.a as Vector2).lerp(s.b, minf(1.0, s.t / s.life * 1.4))
		Pix.line(ci, s.a, p, Color("5a1410"), 4)
		Pix.line(ci, s.a, p, Color("e8581c"), 2)


## A bomber's circle: a thin gold ring with four marks turned inward, a wash inside it.
func circle(ci: CanvasItem, c: Vector2, r: float, bright: bool, k := 1.0) -> void:
	var col := Color(CIRCLE, (0.85 if bright else 0.4) * k)
	Pix.disc(ci, c, r, Color(CIRCLE, (0.09 if bright else 0.045) * k))
	Pix.ring(ci, c, r, col)
	for i in 4:
		var d := Vector2.from_angle(i * PI / 2.0 + PI / 4.0)
		Pix.tri(ci, c + d * (r - T), d.angle() + PI, 5 * T, 4 * T, col)


func _canopy(ci: CanvasItem, c: Vector2, r: float, bright: bool) -> void:
	if not v.atk.view.grow(r).has_point(c):
		return
	Pix.disc(ci, c, r, Color(0.35, 0.75, 0.55, 0.07 if bright else 0.045))
	Pix.ring(ci, c, r, Color(LEAF, 0.6 if bright else 0.24))
	for i in 12:
		# Leaves drifting round its edge.
		var a := i * TAU / 12.0 + _time * 0.12
		Pix.tri(ci, c + Vector2.from_angle(a) * (r - 2 * T), a + PI * 0.62, 3 * T, 5 * T, Color(LEAF, 0.7 if bright else 0.4))


## A seed gate's field: lit floor in squares that come and go, a bright rim turning round it.
func _field(ci: CanvasItem, c: Vector2, r: float) -> void:
	if not v.atk.view.grow(r).has_point(c):
		return
	Pix.disc(ci, c, r, Color(FIELD, 0.1))
	var n := int(r / (8 * T))
	for y in range(-n, n + 1):
		for x in range(-n, n + 1):
			var o := Vector2(x, y) * 8 * T
			var h := absi(hash(Vector2i(x, y)))
			if o.length() < r - 5 * T and fmod(_time * 0.7 + h % 100 * 0.01, 1.0) < 0.3:
				Pix.box_line(ci, Rect2(c + o - Vector2.ONE * 3 * T, Vector2.ONE * 6 * T), 1, Color(FIELD, 0.55))
	Pix.ring(ci, c, r, Color(FIELD, 0.8))
	Pix.ring(ci, c, r - 3 * T, Color(FIELD, 0.3))
	for i in 6:
		Pix.dot(ci, c + Vector2.from_angle(i * TAU / 6.0 + _time * 0.9) * r, 3, Color.WHITE)


## What the horde does: hooks landing, a hulk's fists, a bloater's burst, the dead getting up.
func _horde(e: Dictionary, at: Vector2) -> void:
	if not Rich.on:
		v.fx.ring(at, Color("9ad04a"), 6.0, float(e.get("radius", 0.6)) * TILE, 0.3, 3.0)
		return
	var a: RefCounted = v.atk
	match e.type:
		"spat":
			a.star(at, "white")
			a.dust(at, "steel", 6, 140.0, {"life": 0.3, "g": 260.0})
		"smash":
			a._quake(at + Vector2(0, TILE * 0.3), e.radius * TILE)
			a.dust(at, "grit", 16, 260.0, {"life": 0.6, "g": 420.0, "lift": -120.0, "wide": 20.0})
			v._shake = maxf(v._shake, 5.0)
		"bile":
			a.sheet("zb_burst", at, 0.45)
			a.pool(at)
			a.dust(at, "leaf", 26, e.radius * TILE * 3.4, {"life": 0.6, "g": 340.0, "lift": -110.0})
			v._shake = maxf(v._shake, 3.0)
		"risen":
			if Rich.has_fx("grave_open"):
				a.sheet("grave_open", at + Vector2(0, 6 * T), 0.9)
			a.dust(at + Vector2(0, 20), "earth", 10, 120.0, {"life": 0.6, "g": 320.0, "lift": -110.0})
		"call":
			a.star(at - Vector2(0, TILE * 0.5), "purple", true)
			a.dust(at, "purple", 14, 110.0, {"life": 0.7, "lift": -40.0, "wide": 14.0})


## A hook in the air trails its chain.
func _flying(ci: CanvasItem, z: Dictionary) -> void:
	var k: float = 1.0 - z.t / z.time
	var a: Vector2 = v.px(z.from) - Vector2(0, 8 * T)
	var to: Vector2 = v.px(z.to)
	if v.sim.find(z.target).get("air", false):
		to.y -= v.LIFT * T
	var span := a.distance_to(to)
	var h := span * 0.12
	var p := a.lerp(to, k) - Vector2(0, sin(PI * k) * h)
	var n := maxi(2, int(a.distance_to(p) / (3 * T)))
	for i in n:
		var q := float(i) / n
		Pix.dot(ci, a.lerp(to, k * q) - Vector2(0, sin(PI * k * q) * h), 1, Color("8f8a86") if i % 2 == 0 else Color("4c4846"))
	var way := (to - a).normalized()
	for o: Array in [[0.0, 2], [2.5, 2], [5.0, 1]]:
		Pix.dot(ci, p + way * o[0] * T, o[1], Color("e8dfd2"))
	Pix.dot(ci, p + way * 3.0 * T + way.orthogonal() * 2.5 * T, 1, Color("e8dfd2"))
	Pix.dot(ci, p + way * 3.0 * T - way.orthogonal() * 2.5 * T, 1, Color("e8dfd2"))


## A zone's mark on the floor; false when it is none of these.
func draw_zone(ci: CanvasItem, z: Dictionary) -> bool:
	for x: RefCounted in extras:
		if x.draw_zone(ci, z):
			return true
	if z.kind in ["puffer", "hook", "bile"]:
		return true # it bursts within the tick or two its blast waits
	if not z.kind in ZONES:
		return false
	var c: Vector2 = v.px(z.pos)
	var r: float = float(z.get("radius", 1.0)) * TILE
	if not v.atk.view.grow(r).has_point(c):
		return true
	match z.kind:
		"fungus":
			_patch(ci, z, c, r)
		"timewarp":
			_dial(ci, c, r, minf(1.0, z.t * 2.0))
		"nuke":
			_target(ci, z, c, r)
		"stasis":
			var armed: bool = _armed(z)
			if armed:
				Pix.ring(ci, c, r, Color("a6d8f6", 0.16 + 0.1 * sin(_time * 3.0)))
			if Rich.has_fx("stasis_pod"):
				Rich.fx(ci, "stasis_pod", 1 if armed else 0, int(_time * 4.0) % 4, c, v.fx.base)
			else:
				Pix.disc(ci, c, 4 * T, Color("a6d8f6", 0.4 if armed else 0.9))
		"nova_ball":
			var to: Vector2 = v.px(z.get("to", z.pos))
			Pix.ring(ci, to, r, Color(NOVA, 0.6))
			Pix.ring(ci, to, r * fmod(_time * 1.6, 1.0), Color(NOVA, 0.35), 1, 1.0, true)
			Pix.oval(ci, c + Vector2(0, 7 * T), 8 * T, 3 * T, Color("b5f8f5", 0.35))
	return true


static func _armed(z: Dictionary) -> bool:
	var a: Variant = z.get("armed", false)
	return a if a is bool else float(a) <= 0.0


## Threads over the floor and caps standing in it, the same ones as long as the patch lasts.
func _patch(ci: CanvasItem, z: Dictionary, c: Vector2, r: float) -> void:
	var fade := minf(1.0, z.t * 2.5)
	Pix.disc(ci, c, r, Color(0.42, 0.1, 0.16, 0.3 * fade))
	Pix.ring(ci, c, r, Color(SPORE, 0.6 * fade))
	var rng := RandomNumberGenerator.new()
	rng.seed = int(z.pos.x * 97.0 + z.pos.y * 131.0)
	var n := int(r / TILE * 7.0)
	for i in n:
		var a := i * 2.4
		var q := c + Vector2.from_angle(a) * r * sqrt((i + 0.6) / n) * 0.92
		var kind := rng.randi() % 3
		if not Rich.has_fx("fungus"):
			Pix.dot(ci, q, 2, SPORE)
			continue
		Pix.line(ci, q + Vector2(0, 5 * T), q + Vector2(rng.randf_range(-9, 9), 5 + rng.randf_range(-2, 2)) * T, Color("bd9f84", 0.5 * fade))
		Rich.fx(ci, "fungus", kind, clampi(int(z.t * 12.0), 0, 3), q, v.fx.base, rng.randf() < 0.5)


## Slowed time: a still field with motes that hang in it, hardly rising.
func _dial(ci: CanvasItem, c: Vector2, r: float, k: float) -> void:
	Pix.disc(ci, c, r, Color(0.36, 0.28, 0.72, 0.2 * k))
	Pix.ring(ci, c, r, Color(CHRONO, 0.55 * k))
	for i in 14:
		var rise := fmod(_time * 0.12 + i * 0.37, 1.0)
		var at := Vector2.from_angle(i * 2.4) * r * sqrt((i + 0.5) / 14.0) * 0.9
		Pix.dot(ci, c + at - Vector2(0, (rise - 0.5) * 9.0 * T), 2 if i % 3 == 0 else 1, Color("cba2f8", 0.8 * k * sin(rise * PI)))


## Where the bomb comes down: a ring of twelve lights that go out one by one, and arrows closing in.
func _target(ci: CanvasItem, z: Dictionary, c: Vector2, r: float) -> void:
	var fuse: float = maxf(0.1, z.get("fuse", 5.0))
	var k := clampf(1.0 - z.t / fuse, 0.0, 1.0)
	var beat := int(_time * (3.0 + 9.0 * k)) % 2 == 0
	Pix.disc(ci, c, r, Color(DOOM, 0.07 + 0.09 * k))
	Pix.ring(ci, c, r, Color(DOOM, 0.9), 2)
	Pix.ring(ci, c, r * 0.5, Color(DOOM, 0.35))
	for i in 12:
		var on := i >= int(k * 12.0)
		Pix.dot(ci, c + Vector2.from_angle(i * TAU / 12.0 - PI / 2.0) * (r - 5 * T), 3, Color("ffe0bd") if on else Color(DOOM, 0.4))
	for i in 4:
		var d := Vector2.from_angle(i * PI / 2.0 + PI / 4.0 + _time * 0.5)
		Pix.tri(ci, c + d * lerpf(r * 0.72, 10 * T, k), d.angle() + PI, 7 * T, 6 * T, Color(DOOM, 0.95))
	Pix.disc(ci, c, 4 * T, Color("ffe0bd") if beat else DOOM)
	if z.t < FALL:
		var near: float = 1.0 - z.t / FALL
		Pix.oval(ci, c, (4 + 10 * near) * T, (2 + 5 * near) * T, Color(0, 0, 0, 0.5))


# --- drawing: over the ground bodies ---

func draw_over(ci: CanvasItem) -> void:
	for x: RefCounted in extras:
		x.draw_over(ci)
	for z: Dictionary in v.sim.zones:
		if z.kind == "hook":
			_flying(ci, z)
	var amplified: bool = v.sim.crystal.has_area()
	for u: Dictionary in v.special():
		if amplified and v.sim.amplified(u):
			var over: Vector2 = v.px(v._unit_drawn(u)) - Vector2(0, v._unit_dims(u).y * 0.5 + 12 * T)
			if Rich.has_fx("amp_mark"):
				Rich.fx(ci, "amp_mark", 0, posmod(int(_time * 8.0) + int(u.id), 6), over, v.fx.base)
			else:
				Pix.tri(ci, over, -PI / 2.0, 5 * T, 4 * T, Color("7fe6f5"))
		# A seer has found it out: a red eye over its head.
		if u.get("seen", 0.0) > 0.0 and (u.veil > 0.0 or v.sim.ustats(u).get("passive", {}).get("hidden", false)):
			var top: Vector2 = v.px(v._unit_drawn(u)) - Vector2(0, v._unit_dims(u).y * 0.5 + 5 * T)
			if Rich.has_fx("seen"):
				Rich.fx(ci, "seen", 0, 0, top, v.fx.base, false, Color(1.0, 0.45, 0.5))
			else:
				Pix.dot(ci, top, 2, DOOM)
	for u: Dictionary in v.special():
		var sh: Dictionary = u.get("shade", {})
		if not sh.is_empty() and sh.get("t", 1.0) > 0.0:
			_shade(ci, u, sh)
		if u.firing and v.sim.ustats(u).role == "beam":
			var foe: Dictionary = v.sim.find(u.beam)
			if not foe.is_empty():
				var s: Dictionary = v.sim.ustats(u)
				var hot := _heat(u, s)
				var red: bool = u.get("aligned", 0.0) > 0.0
				ray(ci, tip(u), v.middle(foe), _ray_name(u), 2 + roundi(hot * 4.0) + (2 if red else 0), hot)
		if u.get("holding", -1) >= 0:
			_hoist(ci, u)
	for t: Dictionary in _tongues:
		if t.t > 0.0:
			_tongue(ci, t)
	for s: Dictionary in _sweeps:
		var u: Dictionary = v.sim.find(s.u)
		var from: Vector2 = v.atk.unit_tip(u) if u.has("face") else s.p - Vector2(0, TILE)
		ray(ci, from, (s.a as Vector2).lerp(s.b, s.t / s.life), _ray_name({"kind": s.kind}, "fire"), 3, 0.7)
	for z: Dictionary in v.sim.zones:
		if z.kind == "nova_ball":
			var c: Vector2 = v.px(z.pos) - Vector2(0, (4.0 + absf(sin(_time * 7.0)) * 2.0) * T)
			var u: Dictionary = v.sim.find(z.get("owner", -1))
			if u.has("face"):
				# It drops from the pod's mouth to the floor over its first tile.
				c = c.lerp(v.atk.unit_tip(u), clampf(1.0 - z.pos.distance_to(u.pos), 0.0, 1.0))
			if Rich.has_fx("ball_plants"):
				Rich.fx(ci, "ball_plants", 0, int(_time * 16.0) % 8, c, v.fx.base)
			else:
				Pix.disc(ci, c, 8 * T, NOVA)


static func _heat(u: Dictionary, s: Dictionary) -> float:
	var most: float = s.get("passive", {}).get("ramp", {}).get("max", 0.0)
	return clampf(u.heat / most, 0.0, 1.0) if most > 0.0 else 0.35


static func _ray_name(u: Dictionary, other := "cyan") -> String:
	var L: Dictionary = preload("res://view/flair.gd").LOOK.get(u.kind, {})
	var name: String = L.get("ray", u.kind if RAYS.has(u.kind) else L.get("dust", other))
	return "fire" if u.get("aligned", 0.0) > 0.0 else name if RAYS.has(name) else other


## A steady ray `w` art pixels wide, knots of light running down it, hotter as `k` goes to 1.
func ray(ci: CanvasItem, a: Vector2, b: Vector2, name: String, w: int, k: float) -> void:
	if not (v.atk.view.has_point(a) or v.atk.view.has_point(b)):
		return
	var cols: Array = RAYS[name]
	var beat := int(_time * 30.0) % 2
	Pix.line(ci, a, b, Color(cols[0], 0.5), w + 3 + beat)
	Pix.line(ci, a, b, cols[1], w)
	Pix.line(ci, a, b, (cols[2] as Color).lerp(Color.WHITE, k), maxi(1, w - 2))
	var n := maxi(2, int(a.distance_to(b) / 40.0))
	for i in n:
		Pix.dot(ci, a.lerp(b, fmod((i + _time * 7.0) / n, 1.0)), w + 1, Color(cols[2], 0.9))
	if Rich.on:
		var row := Rich.fx_row("star_s", "white" if k > 0.7 and name != "fire" else RAY_STARS.get(name, name))
		Rich.fx(ci, "star_s", row, [3, 2, 3, 4][int(_time * 18.0) % 4], a, v.fx.base)
		Rich.fx(ci, "star" if k > 0.55 else "star_s", row, [2, 1, 2, 3][int(_time * 22.0) % 4], b, v.fx.base)


## The beam that holds a bug up: two lit edges from the bloom to it, and a shaft of light under it.
func _hoist(ci: CanvasItem, u: Dictionary) -> void:
	var b: Dictionary = v.sim.find(u.holding)
	if b.is_empty() or not b.has("stun"):
		return
	var top := tip(u)
	var c: Vector2 = v._middle(b, false)
	var d: Vector2 = v._bug_dims(b)
	var foot: Vector2 = v.stands(b) + Vector2(0, d.y * 0.5 - 2 * T)
	var half := d.x * 0.42
	for i in 3:
		var w: float = half * [1.0, 0.62, 0.26][i]
		ci.draw_rect(Rect2(Pix.snap(Vector2(foot.x - w, c.y)), Vector2(w * 2.0, foot.y - c.y)), Color(LIFT, [0.16, 0.16, 0.22][i]))
	Pix.ring(ci, foot, half + 2 * T, Color(LIFT, 0.8), 1, 0.5)
	for side in [-1.0, 1.0]:
		var edge: Vector2 = c + (c - top).orthogonal().normalized() * half * side
		Pix.line(ci, top, edge, Color("1f3a94", 0.6), 3)
		Pix.line(ci, top, edge, Color("eefcff"))
	var n := 5
	for i in n:
		# Rungs of light climbing from the bug to the bloom.
		var k := fmod((i + _time * 2.2) / n, 1.0)
		var m := c.lerp(top, k)
		var o := (c - top).orthogonal().normalized() * half * (1.0 - k)
		Pix.line(ci, m - o, m + o, Color(LIFT, 0.55))


## Out to the bug in a flash, then in again with it.
func _tongue(ci: CanvasItem, t: Dictionary) -> void:
	var u: Dictionary = v.sim.find(t.u)
	var b: Dictionary = v.sim.find(t.b)
	if u.is_empty() or b.is_empty() or not b.has("stun"):
		return
	var a := tip(u)
	var end: Vector2 = v._middle(b, false)
	var out := clampf(t.t / LASH, 0.0, 1.0)
	end = a.lerp(end, out)
	var pts := PackedVector2Array()
	for i in 7:
		var k := i / 6.0
		pts.append(a.lerp(end, k) + Vector2(0, sin(k * PI) * TILE * 0.35 * out))
	if Rich.has_fx("tongue_beasts"):
		var step: float = float(Rich._fx.tongue_beasts.step) * T
		for i in pts.size() - 1:
			var d := pts[i + 1] - pts[i]
			var n := maxi(1, ceili(d.length() / step))
			for j in n:
				Rich.fx_dir(ci, "tongue_beasts", "seg", (int(_time * 14.0) + j) % 3, pts[i] + d * (j + 0.5) / n, d.angle(), v.fx.base)
		Rich.fx_dir(ci, "tongue_beasts", "tip", 2 if out >= 1.0 else int(_time * 20.0) % 2, end, (pts[-1] - pts[-2]).angle(), v.fx.base)
		return
	Pix.polyline(ci, pts, Color("431236"), 4)
	Pix.polyline(ci, pts, Color("cf4d8e"), 2)
	Pix.polyline(ci, pts, Color("ffc4d6"))
	Pix.disc(ci, end, 4 * T, Color("431236"))
	Pix.disc(ci, end, 3 * T, Color("f58bb4"))


## A shade: the unit's own figure in night colours, walking to where it was sent.
func _shade(ci: CanvasItem, u: Dictionary, sh: Dictionary) -> void:
	var at: Vector2 = v.px(sh.pos)
	var to: Vector2 = v.px(sh.get("to", sh.pos))
	var going := at.distance_to(to) > T
	var face: float = (to - at).angle() if going else u.face
	var tint := Color(0.62, 0.45, 1.0, 0.72 + 0.12 * sin(_time * 12.0))
	Pix.oval(ci, at + Vector2(0, v._unit_dims(u).y * 0.5 - 2 * T), 5 * T, 2 * T, Color(0.23, 0.13, 0.44, 0.5))
	if Rich.has(u.kind):
		var n := Rich.count(u.kind, "walk")
		var anim := "walk" if going and n > 0 else "idle"
		var k := int(_time * 9.0)
		for i in ([2, 1] if going else []):
			Rich.draw(ci, u.kind, anim, k - i, at - Vector2.from_angle(face) * i * 5 * T, Rich.left(face), v.fx.base, Color(tint, 0.2 / i))
		Rich.draw(ci, u.kind, anim, k, at, Rich.left(face), v.fx.base, tint)
	else:
		v.Sprites.draw(ci, u.kind, 0, at, v.sim.ustats(u).r * TILE * 2.6, face, v.fx.base, tint)


# --- drawing: on one bug ---

## Roots, ice: what holds this bug, laid over it where it is drawn (`c`).
func on_bug(ci: CanvasItem, b: Dictionary, c: Vector2) -> void:
	for x: RefCounted in _markers:
		x.on_bug(ci, b, c)
	if b.get("stasis", 0.0) > 0.0:
		var big: bool = v._bug_dims(b).x > 20 * T
		var sheet := "stasis_l" if big else "stasis_s"
		if Rich.has_fx(sheet):
			Rich.fx(ci, sheet, 0, clampi(int(b.stasis * 20.0), 0, 2) if b.stasis < 0.15 else 3 + int(_time * 3.0 + b.id) % 3, c, v.fx.base)
		else:
			Pix.box_line(ci, Rect2(c - v._bug_dims(b) * 0.5, v._bug_dims(b)), 3, Color("a6d8f6"))
	elif b.get("pin", 0.0) > 0.0:
		var feet: Vector2 = c + Vector2(0, v._bug_dims(b).y * 0.5 - 4 * T)
		if Rich.has_fx("roots"):
			Rich.fx(ci, "roots", 0, clampi(int(b.pin * 10.0), 0, 2), feet, v.fx.base, b.id % 2 == 0)
		else:
			Pix.ring(ci, feet, 6 * T, SPORE, 1, 0.5)


## The eye over a bug that is seen.
func mark_bug(ci: CanvasItem, b: Dictionary, top: Vector2) -> void:
	if Rich.has_fx("seen"):
		Rich.fx(ci, "seen", 0, 1 if fmod(_time * 0.6 + b.id * 0.23, 1.0) > 0.93 else 0, top - Vector2(0, 5 * T), v.fx.base)
	else:
		Pix.dot(ci, top - Vector2(0, 4 * T), 2, SIGHT)


# --- drawing: over everything ---

func draw_air(ci: CanvasItem) -> void:
	for x: RefCounted in extras:
		x.draw_air(ci)
	for u: Dictionary in v.special():
		var ds: Array = u.get("drones", [])
		for i in ds.size():
			_drone(ci, u, ds[i], i)
	for z: Dictionary in v.sim.zones:
		match z.kind:
			"yamato":
				_charge(ci, z)
			"nuke":
				if z.t < FALL and Rich.has_fx("nuke_fall"):
					Rich.fx(ci, "nuke_fall", 0, int(_time * 18.0) % 3, _bomb(v.px(z.pos), z.t), v.fx.base)
	for c: Dictionary in _clouds:
		var k: float = c.t / CLOUD
		if c.t < 0.07:
			Pix.disc(ci, c.p, c.r, Color.WHITE)
		elif Rich.has_fx("nuke_cloud"):
			var foot: float = Rich._fx.nuke_cloud.foot - Rich._fx.nuke_cloud.cell / 2.0
			Rich.fx(ci, "nuke_cloud", 0, mini(Rich.fx_frames("nuke_cloud") - 1, int(k * Rich.fx_frames("nuke_cloud"))), c.p - Vector2(0, foot * T), v.fx.base)


func _drone(ci: CanvasItem, u: Dictionary, d: Dictionary, i: int) -> void:
	var now: Vector2 = d.pos
	var was: Vector2 = _flies.get(Vector2i(u.id, i), now)
	var p: Vector2 = v.px(now.lerp(was, v.lag / v.Squad.DT) if was.distance_squared_to(now) < 1.0 else now)
	if not v.atk.view.has_point(p):
		return
	Pix.dot(ci, p + Vector2(0, 4 * T), 3, Color(0, 0, 0, 0.3))
	p -= Vector2(0, (DRONE + sin(_time * 5.0 + i * 1.7)) * T)
	if Rich.has_fx("drone_plants"):
		Rich.fx_dir(ci, "drone_plants", "drone", (int(_time * 20.0) + i) % 3, p, d.get("aim", 0.0), v.fx.base)
	else:
		Pix.dot(ci, p, 3, Color("f2bf45"))


## The great gun filling: a growing sun at the muzzle, and a line to whoever it is for.
func _charge(ci: CanvasItem, z: Dictionary) -> void:
	var a := _muzzle(z)
	var foe: Dictionary = v.sim.find(z.get("target", -1))
	var b: Vector2 = v._middle(foe, v._bug_air(foe)) if foe.has("stun") else v.px(z.pos)
	var k: float = maxf(0.0, charge(z.owner))
	Pix.line(ci, a, b, Color(DOOM, 0.35 + 0.45 * k))
	var r := (2.0 + 9.0 * k + float(int(_time * 24.0) % 2)) * T
	Pix.disc(ci, a, r + 3 * T, Color("a82a14", 0.55), true)
	Pix.disc(ci, a, r + T, Color("ff9d2e"), true)
	Pix.disc(ci, a, r * 0.75, Color("ffdd5c"), true)
	Pix.disc(ci, a, r * 0.45, Color.WHITE, true)
	if Rich.on:
		Rich.fx(ci, "star", Rich.fx_row("star", "fire"), [1, 2, 3, 2][int(_time * 16.0) % 4], a, v.fx.base)
