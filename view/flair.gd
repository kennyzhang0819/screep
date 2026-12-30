extends "res://view/attacks.gd"
## Attack effects for the rich style: the same events as attacks.gd, shown with sprites from
## art/rich/fx/. Shots are small shaded sprites turned to their heading with ghosts and dust behind;
## blades leave a crescent; flames are balls that open into hooks and break up; every burst is dozens
## of tiny dust shapes that shrink away; the dead come apart. Kinds with no rich art keep their old look.

const Rich := preload("res://view/rich.gd")
const Anim := preload("res://view/anim.gd")
const Armies := preload("res://view/looks/armies.gd")

const Words := preload("res://view/words.gd")
const M := preload("res://sim/mission_defs.gd")
const LOOKS := [preload("res://view/looks/humans.gd"), preload("res://view/looks/beasts.gd"), preload("res://view/looks/plants.gd"),
	preload("res://view/looks/humans_new.gd"), preload("res://view/looks/humans_air.gd"), preload("res://view/looks/beasts_new.gd"),
	preload("res://view/looks/beasts_air.gd"), preload("res://view/looks/plants_new.gd"), preload("res://view/looks/plants_air.gd"),
	preload("res://view/looks/humans_more.gd"), preload("res://view/looks/humans_heroes.gd"), preload("res://view/looks/beasts_more.gd"), preload("res://view/looks/beasts_heroes.gd"), preload("res://view/looks/beasts_wild.gd"), preload("res://view/looks/humans_fort.gd"), preload("res://view/looks/plants_bonds.gd"), preload("res://view/looks/plants_more.gd"), preload("res://view/looks/plants_heroes.gd"), preload("res://view/looks/specials.gd"), preload("res://view/looks/specials_more.gd"), preload("res://view/looks/late.gd"), preload("res://view/looks/zombies.gd"), preload("res://view/looks/orcs.gd"), preload("res://view/looks/dragons.gd")]
static var LOOK := _looks() # kind -> its look, from view/looks/
const HEAVY := ["howitzer", "bastion", "breaker", "iron_sergeant", "war_engine", "walker", "thunderer", "aegis"] # shakes dust loose as it moves
const WHEELS := ["buggy", "outrider", "torcher", "rover"]
const HOVER := ["lancer", "command_car"]
const JETS := {"hauler": "ice", "skiff": "fire", "freighter": "ice", "pollen_mother": "gold", "hacker": "ice", "ambulance": "ice", "skyhawk": "fire", "bomber": "ice", "cruiser": "fire",
	"kite_bloom": "ice", "dew_lens": "cyan", "snapvine": "red", "seed_gate": "cyan", "storm_lotus": "ice", "canopy_ark": "gold"}
const LAYER := {"puff": 0, "puff_s": 0, "smoke": 0, "curl": 1, "fire": 1, "mist": 1} # which particles go under which; the rest on top
const HEAL_ROW := {HOLY: "gold", COOL: "cyan"} # the sprites for a healing light
const BITS := 220 # pieces of the dead lying about at most

var bits: Array = [] # {row, p (ground, board px), v, z, vz, turn, spin, t, life}
var _later: Array = [] # {t, at, r}: a foot that is still coming down
var _steps := {} # body id -> the half stride it last put down
var _cam := Transform2D.IDENTITY


var seats := {} # rider on a deck -> how far from its place on the ground it is drawn (extras/humans_more.gd)


func clear() -> void:
	super()
	bits.clear()
	_steps.clear()
	_later.clear()
	seats.clear()


## Dresses everybody as `army`: their art, the colours of their shots, and how they strike. "" is as they come.
## A match goes from one side to the other many times a frame, so what was worked out for an army is kept.
static func dress(army: String) -> void:
	Rich.army = army
	Words.who = M.COMMANDERS.get(army, {})
	if not _closet.has(army):
		_sew(army)
		_closet[army] = [LOOK, worn, lights]
	LOOK = _closet[army][0]
	worn = _closet[army][1]
	lights = _closet[army][2]


static var _closet := {} # army -> its [LOOK, worn, lights]


static func _sew(army: String) -> void:
	LOOK = _looks()
	worn = {}
	lights = {}
	for kind: String in Armies.LOOK.get(army, {}):
		var its: Dictionary = Armies.LOOK[army][kind]
		if its.has("family"):
			worn[kind] = its.family
		if its.has("light"):
			lights[kind] = its.light
		LOOK[kind] = its if its.has("shot") or its.has("cut") or its.has("slash") else (LOOK.get(kind, {}) as Dictionary).merged(its, true)


## What keeps a flyer up, a colour of dust, or "" when it needs nothing: `jet` in its look, else its kind's.
static func _jet(kind: String, other := "") -> String:
	return LOOK.get(kind, {}).get("jet", JETS.get(kind, other))


static func _looks() -> Dictionary:
	var d := {}
	for f: GDScript in LOOKS:
		d.merge(f.LOOK)
	for k: String in D.UNITS:
		if D.UNITS[k].has("like") and not d.has(k):
			d[k] = d[D.UNITS[k].like]
	return d


## A kind's look, with what differs in its second mode laid over it while `moded`.
static func _look(kind: String, moded: bool) -> Dictionary:
	var L: Dictionary = LOOK[kind]
	return L.merged(L.s, true) if moded and L.has("s") else L


func _shot_look(s: Dictionary) -> Dictionary:
	return _look(s.kind, LOOK[s.kind].has("s") and v.sim.find(s.get("by", -1)).get("moded", false))


static func _rich(kind: String) -> bool:
	return Rich.has(kind) and LOOK.has(kind)


# --- where things leave ---

func unit_tip(u: Dictionary) -> Vector2:
	if not Rich.has(u.kind):
		return super(u)
	return v.px(v._unit_drawn(u)) + Rich.tip(u.kind, u.face, u.moded)


func _turret_tip(kind: String, pos: Vector2, aim: float) -> Vector2:
	if not Rich.has(kind):
		return super(kind, pos, aim)
	return v.px(pos) + Rich.tip(kind, aim) - Vector2(0, 0.0 if kind == "hive" else 2 * T)


# --- recipes ---

## The old effects' loose shapes come out as sprites too: flame as curls, smoke and embers as dust.
func _part(k: String, p: Vector2, vel: Vector2, life: float, o := {}) -> void:
	if Rich.on:
		match k:
			"fire":
				o = o.merged({"rot": randi() % 3}, true)
				k = "curl"
			"smoke", "ember":
				o = o.merged({"rot": Rich.fx_row("dust", "fire" if k == "ember" else "smoke"), "s": randi() % 2}, true)
				k = "dust"
	super(k, p, vel, life, o)


## A spray of dust: `n` shapes thrown from `p` along `dir` within `cone`, shrinking as they go.
func dust(p: Vector2, col: String, n: int, speed: float, o := {}) -> void:
	if swarm != null:
		swarm.dust(p, Rich.fx_row("dust", col), n, speed, o)
		return
	var row := float(Rich.fx_row("dust", col))
	var many := ceili(n * minf(1.0, _room()))
	if many <= 0:
		return
	# Most particles are born here, so this is _part() written out.
	var dir: float = o.get("dir", 0.0)
	var cone: float = o.get("cone", TAU)
	var wide: float = o.get("wide", 3.0)
	var lift := Vector2(0, o.get("lift", 0.0))
	var life: float = o.get("life", 0.45)
	var size: int = o.get("s", 0)
	var falls: float = o.get("g", 0.0)
	var drag: float = o.get("drag", 3.0)
	var delay: float = o.get("delay", 0.0)
	for i in many:
		var a := dir + randf_range(-0.5, 0.5) * cone
		var q := {"k": "dust", "p": p + Vector2(randf_range(-1, 1), randf_range(-1, 1)) * wide, "v": Vector2.from_angle(a) * speed * randf_range(0.25, 1.0) + lift, "t": 0.0,
			"life": life * randf_range(0.6, 1.2), "s": size + int(randf() < 0.4), "g": falls, "drag": drag, "rot": row, "spin": 0.0, "delay": delay}
		if parts.size() >= most:
			return
		q.seed = randi() % 997
		parts.append(q)


func puffs(p: Vector2, n: int, speed: float, o := {}) -> void:
	if swarm != null:
		swarm.puffs(p, Rich.fx_row("puff", o.get("col", "smoke")), n, speed, o.get("small", false), o)
		return
	for i in n:
		_part("puff_s" if o.get("small", false) else "puff", p + Vector2(randf_range(-1, 1), randf_range(-1, 1)) * float(o.get("wide", 6.0)), Vector2.from_angle(float(o.get("dir", 0.0)) + randf_range(-0.5, 0.5) * float(o.get("cone", TAU))) * speed * randf_range(0.4, 1.0),
			float(o.get("life", 0.7)) * randf_range(0.75, 1.2), {"g": -26.0, "drag": 3.0, "rot": Rich.fx_row("puff", o.get("col", "smoke")) * 3 + randi() % 3, "delay": o.get("delay", 0.0)})


func _fxs(k: String, p: Vector2, life: float, o := {}) -> void:
	var e := {"k": k, "p": p, "t": 0.0, "life": life, "seed": randi()}
	e.merge(o)
	fxs.append(e)


## A one-row effect sheet played once.
func sheet(name: String, p: Vector2, life: float) -> void:
	if Rich.has_fx(name):
		_fxs("sheet", p, life, {"sheet": name})


## The acid a bloater leaves.
func pool(p: Vector2) -> void:
	if Rich.has_fx("zb_pool") and marks.size() < 90:
		marks.append({"k": "pool", "p": p + Vector2(0, 16), "r": 0.0, "t": 0.0, "life": 3.0, "seed": randi()})


func star(p: Vector2, col: String, big := false) -> void:
	_fxs("star" if big else "star_s", p, 0.2, {"name": col})


## A blast of radius `r` board units: a white star, a fireball that burns down to smoke, embers that
## fall, smoke that climbs, and a scorched floor.
func blast(p: Vector2, r: float, col: String) -> void:
	var sheet := "boom_s" if r < 1.05 * TILE else "boom_m" if r < 1.7 * TILE else "boom_l"
	_fxs(sheet, p, 0.5 if sheet == "boom_s" else 0.62, {"name": col})
	v.fx.ring(p, Color.WHITE, r * 0.3, r * 1.15, 0.2, 2.0)
	dust(p, col, 14 + int(r / T), r * 4.2, {"life": 0.6, "g": 240.0, "lift": -70.0})
	dust(p, "gold" if col == "fire" else "white", 8, r * 5.0, {"life": 0.35, "drag": 4.0})
	dust(p, "stone", 8, r * 3.0, {"life": 0.6, "g": 420.0, "lift": -120.0})
	puffs(p, 3 + int(r / TILE * 2.0), r * 1.3, {"wide": r * 0.4, "delay": 0.12, "life": 0.9})
	marks.append({"k": "scorch", "p": p, "r": r * 0.62, "t": 0.0, "life": 3.5, "seed": randi()})
	v._shake = maxf(v._shake, 1.5 + r / TILE * 1.8)


## A wet or gritty splash `r` board units wide: no fire, no scorch, just the stuff itself flying and
## falling, and a puddle or drift of it left behind.
func _burst(p: Vector2, r: float, col: String) -> void:
	_fxs("pop", p, 0.26, {"name": {"leather": "gold", "wood": "gold", "stone": "white", "steel": "white", "orange": "fire"}.get(col, col)})
	for i in 14 + int(r / T):
		var a := randf() * TAU
		_part("dust", p + Vector2(cos(a), sin(a) * 0.6) * r * 0.15, Vector2(cos(a), sin(a) * 0.7) * r * randf_range(1.6, 3.6) + Vector2(0, -90), randf_range(0.4, 0.75), {"drag": 2.6, "g": 380.0, "rot": Rich.fx_row("dust", col), "s": randi() % 2})
	puffs(p, 4 + int(r / TILE * 2.0), r * 1.4, {"col": {"leaf": "leaf", "cyan": "ice", "ice": "ice", "white": "ice"}.get(col, "leather"), "small": true, "wide": r * 0.4, "life": 0.55})
	marks.append({"k": "wet", "p": p, "r": r * 0.55, "t": 0.0, "life": 2.6, "seed": randi(), "col": Color(Rich.INKS.get(col, "3d3a2c"))})
	v._shake = maxf(v._shake, 1.0 + r / TILE * 0.5)


# --- events ---

func event(e: Dictionary) -> bool:
	if not Rich.on:
		return super(e)
	match e.type:
		"kill":
			_die(e)
			return true
		"down":
			if Rich.has(e.kind):
				_fall(e)
				return true
		"zap":
			var a := _turret_tip("lightning", e.pos, 0.0)
			_fxs("arc", a, 0.24, {"b": v.px(e.to), "name": "cyan"})
			_fxs("pop", v.px(e.to), 0.26, {"name": "cyan"})
			star(v.px(e.to), "cyan")
			dust(v.px(e.to), "cyan", 14, 190.0, {"life": 0.45, "drag": 4.0})
			dust(a, "cyan", 5, 110.0, {"life": 0.3})
			v._shake = maxf(v._shake, 1.5)
			return true
		"laser":
			var a := _turret_tip("laser", e.pos, (e.to - e.pos).angle())
			var b: Vector2 = v.px(e.to)
			_fxs("beam", a, 0.34, {"b": b})
			star(a, "pink")
			for i in 14:
				dust(a.lerp(b, randf()), "pink", 1, 50.0, {"life": 0.5, "lift": -15.0})
			_fxs("pop", b, 0.26, {"name": "pink"})
			return true
		"join", "place", "summon", "merge":
			var at: Vector2 = v.px(e.pos)
			var col := "gold" if e.type in ["merge", "summon"] else "cyan"
			_fxs("column", at, 0.55 if e.type == "summon" else 0.38, {"name": col, "s": 13.0 if e.type == "summon" else 7.0})
			dust(at + Vector2(0, 18), col, 26 if e.type == "summon" else 12, 130.0, {"life": 0.6, "lift": -40.0})
			puffs(at + Vector2(0, 20), 3, 60.0, {"col": "leather", "small": true, "wide": 10.0, "life": 0.5})
			if e.type == "summon":
				v._shake = maxf(v._shake, 6.0)
				v.fx.ring(at, Color("ffe88a"), 10.0, TILE * 2.5, 0.6, 3.0)
			return true
		"burrow", "surface":
			_dig(v.px(e.pos))
		"mode":
			puffs(v.px(e.pos) + Vector2(0, 26), 6, 90.0, {"col": "leather", "small": true, "wide": 22.0, "life": 0.6})
			return true
		"line":
			_line(e)
			return true
		"charge":
			dust(v.px(e.pos) + Vector2(0, 20), "leather", 14, 210.0, {"dir": (e.pos - e.to).angle(), "cone": 1.0, "life": 0.45, "g": 240.0, "lift": -60.0})
			puffs(v.px(e.pos) + Vector2(0, 20), 4, 110.0, {"col": "leather", "dir": (e.pos - e.to).angle(), "cone": 1.0, "wide": 8.0, "life": 0.5})
			return true
		"land":
			_quake(v.px(e.pos) + Vector2(0, TILE * 0.3), e.radius * TILE)
			v._shake = maxf(v._shake, 2.5)
			return true
		"barrier":
			_fxs("pop", v.px(e.pos), 0.3, {"name": "cyan"})
			star(v.px(e.pos), "cyan", true)
			return true
		"raise":
			var at: Vector2 = v.px(e.pos)
			_fxs("column", at, 0.6, {"name": "cyan", "s": 7.0})
			dust(at + Vector2(0, 18), "ice", 18, 110.0, {"life": 0.9, "lift": -70.0, "wide": 14.0})
			for i in 12:
				dust((v.px(e.from) as Vector2).lerp(at, i / 12.0), "ice", 1, 30.0, {"life": 0.6, "delay": i * 0.015})
			return true
		"hatch":
			_thrown(e)
			var col := "cyan" if e.kind in ["creeper_nest", "seed_gate"] else "gold"
			_fxs("pop", v.px(e.pos), 0.28, {"name": col})
			dust(v.px(e.pos), col, 16, 170.0, {"life": 0.6, "g": 380.0, "lift": -120.0})
			return true
		"lunge":
			dust(v.px(e.pos) + Vector2(0, 24), "leather", 5, 90.0, {"life": 0.35, "lift": -20.0})
			return true
		"bite":
			if not e.ranged and e.get("target", -1) >= 0:
				star(v.px(e.to), "red")
				dust(v.px(e.to), "steel", 4, 130.0, {"life": 0.3, "g": 260.0, "lift": -40.0})
	return super(e)


## A blow along a whole line: a jet of flame from a nozzle, or the ground giving way in a row.
func _line(e: Dictionary) -> void:
	var a: Vector2 = v.px(e.pos)
	var b: Vector2 = v.px(e.to)
	if not (_seen(a) or _seen(b)):
		return
	var n := int(a.distance_to(b) / (TILE * 0.5))
	if D.stats(e.kind).get("pack", "") == "beasts":
		var sand: bool = e.kind == "sand_serpent"
		for i in range(1, n + 1):
			var p := a.lerp(b, float(i) / n) + Vector2(randf_range(-4, 4), TILE * 0.25 + randf_range(-3, 3))
			_fxs("spikes", p, 0.42, {"delay": i * 0.018, "s": randf_range(0.8, 1.15), "sand": sand})
			dust(p, "gold" if sand else "leather", 3, 130.0, {"life": 0.5, "g": 380.0, "lift": -110.0, "delay": i * 0.018})
			if sand:
				puffs(p, 1, 40.0, {"col": "leather", "small": true, "delay": i * 0.018, "life": 0.6})
		v._shake = maxf(v._shake, 1.5)
		return
	var u: Dictionary = v.sim.find(e.id)
	if u.has("face"):
		a = unit_tip(u)
	var dir := (b - a).angle()
	var row := Rich.fx_row("curl", "fire") * 3
	_fxs("muzzle_l", a, 0.13, {"name": "fire", "rot": dir})
	for i in int(34 * minf(1.0, _room())):
		var k := randf()
		var life := randf_range(0.28, 0.46)
		var end := a.lerp(b, 0.25 + 0.75 * k) + Vector2(randf_range(-1, 1), randf_range(-1, 1)) * T * 3.0
		_part("curl", a, (end - a) * 3.0 / (1.0 - exp(-3.0 * life)), life, {"drag": 3.0, "g": -30.0, "rot": row + randi() % 3})
	for i in n:
		dust(a.lerp(b, float(i + 1) / n), "fire", 2, 60.0, {"life": 0.6, "lift": -40.0, "delay": i * 0.012})
	puffs(b, 2, 40.0, {"life": 0.6})


## One of ours goes down: machines and armour blow their reactors, beasts and plants burst into what
## they were made of.
func _fall(e: Dictionary) -> void:
	var at: Vector2 = v.px(e.pos) - Vector2(0, v.rise(e))
	var s: Dictionary = D.UNITS.get(e.kind, {}) # a turret is no unit
	var big: bool = s.get("r", 0.0) >= 0.6
	if s.get("r", 0.0) >= 0.85:
		# It comes down like a house.
		if not s.get("air", false):
			_quake(v.px(e.pos) + Vector2(0, TILE * 0.4), TILE * s.r * 1.5)
		puffs(at, 10, 150.0, {"col": "leather", "wide": 34.0 * s.r, "life": 0.9})
		dust(at, "stone", 16, 260.0, {"life": 0.8, "g": 440.0, "lift": -150.0, "wide": 30.0 * s.r})
		v._shake = maxf(v._shake, 6.0 * s.r)
	match s.get("pack", "humans"):
		"beasts":
			_fxs("pop", at, 0.24, {"name": "red"})
			dust(at, "red", 22 if big else 12, 200.0, {"life": 0.7, "g": 420.0, "lift": -120.0, "wide": 10.0})
			dust(at, "white", 8 if big else 5, 170.0, {"life": 0.7, "g": 460.0, "lift": -140.0})
			puffs(at + Vector2(0, 14), 8 if big else 4, 110.0, {"col": "leather", "wide": 14.0, "life": 0.7})
			v._shake = maxf(v._shake, 5.0 if big else 2.5)
		"plants":
			star(at, "leaf", big)
			dust(at, "leaf", 26 if big else 14, 170.0, {"life": 1.0, "g": 130.0, "lift": -110.0, "wide": 12.0, "drag": 2.0})
			dust(at, "wood", 14 if big else 8, 200.0, {"life": 0.7, "g": 440.0, "lift": -130.0})
			dust(at, "gold", 8, 90.0, {"life": 0.9, "lift": -50.0, "wide": 10.0})
			puffs(at + Vector2(0, 14), 6 if big else 3, 90.0, {"col": "leaf", "wide": 14.0, "life": 0.7})
			v._shake = maxf(v._shake, 4.0 if big else 2.0)
		_:
			blast(at, TILE * (1.2 if big else 0.7), "cyan")
			dust(at, "steel", 10, 170.0, {"life": 0.7, "g": 420.0, "lift": -130.0})


## Earth thrown up where something goes under or comes out.
func _dig(at: Vector2) -> void:
	dust(at + Vector2(0, 14), "leather", 18, 190.0, {"dir": -PI / 2.0, "cone": 2.2, "life": 0.7, "g": 480.0, "lift": -60.0, "wide": 12.0})
	dust(at + Vector2(0, 14), "stone", 8, 170.0, {"dir": -PI / 2.0, "cone": 2.0, "life": 0.6, "g": 480.0, "lift": -60.0})
	puffs(at + Vector2(0, 16), 6, 90.0, {"col": "leather", "wide": 16.0, "life": 0.7})


## A great foot coming down: a flat ring, cracks, dust and thrown stone, `r` board units across.
func _quake(at: Vector2, r: float) -> void:
	_fxs("quake", at, 0.36, {"s": r})
	marks.append({"k": "cracks", "p": at, "r": r * 0.7, "t": 0.0, "life": 1.8, "seed": randi()})
	for i in 5 + int(r / TILE * 4.0):
		var a := randf() * TAU
		_part("puff_s", at + Vector2(cos(a), sin(a) * 0.5) * r * 0.5, Vector2(cos(a), sin(a) * 0.5) * r * 2.2, randf_range(0.45, 0.7), {"g": -20.0, "drag": 3.6, "rot": Rich.fx_row("puff", "leather") * 3 + randi() % 3})
	dust(at, "stone", 8 + int(r / TILE * 4.0), 200.0, {"life": 0.65, "g": 480.0, "lift": -150.0, "wide": r * 0.4})


## Young that are thrown leave a trail of dust through the air, from who threw them to where they land.
func _thrown(e: Dictionary) -> void:
	var u: Dictionary = v.sim.find(e.get("id", -1))
	if u.is_empty() or not D.spell(D.stats(e.kind), "sprout").get("behind", false):
		return
	var from: Vector2 = v.px(v._unit_drawn(u))
	var to: Vector2 = v.px(e.pos)
	for i in 12:
		var k := i / 11.0
		dust(from.lerp(to, k) - Vector2(0, sin(PI * k) * TILE * 3.0), "rot", 3, 40.0, {"life": 0.3 + 0.35 * k, "s": 0})
	_quake(to + Vector2(0, TILE * 0.3), TILE * 1.2)


## The ground breaks open from where a long arm comes down to whom it hits, and quakes there.
func _rift(from: Vector2, to: Vector2, r: float) -> void:
	for i in 3:
		var p := from.lerp(to, 0.3 * i)
		marks.append({"k": "cracks", "p": p, "r": r * (0.25 + 0.1 * i), "t": 0.0, "life": 1.4, "seed": randi()})
		dust(p, "stone", 4, 160.0, {"dir": (to - from).angle(), "cone": 1.4, "life": 0.5, "g": 480.0, "lift": -110.0})
	_quake(to, r)
	v._shake = maxf(v._shake, 2.5)


## A bug comes apart: its own head, an arm, a leg, bone, and a burst of what it was full of.
func _die(e: Dictionary) -> void:
	var at: Vector2 = v.px(e.pos) - Vector2(0, v.rise(e))
	if not _seen(at):
		return
	var look := int(e.get("id", randi())) % 3
	if e.kind == "bloater":
		return # its burst is the whole show
	if D.BUGS.get(e.kind, {}).get("weight", "") == "heavy":
		# It goes down like a wall: scrap, smoke and a shake.
		_quake(v.px(e.pos) + Vector2(0, TILE * 0.4), TILE * (1.3 if e.kind == "brute" else 2.4))
		dust(at, "steel", 14, 230.0, {"life": 0.7, "g": 440.0, "lift": -130.0, "wide": 14.0})
		dust(at, "rot", 18, 210.0, {"life": 0.7, "g": 380.0, "lift": -110.0, "wide": 12.0})
		v._shake = maxf(v._shake, 3.0)
	_fxs("pop", at, 0.22, {"name": "leaf"})
	dust(at, "rot", 12, 170.0, {"life": 0.6, "g": 380.0, "lift": -90.0})
	dust(at, "purple", 5, 130.0, {"life": 0.5, "g": 300.0, "lift": -70.0})
	if bits.size() < BITS:
		for i in 5:
			if i > 1 and randf() < 0.35:
				continue
			bits.append({"row": look * 5 + i, "p": at + Vector2(randf_range(-6, 6), 14), "v": Vector2.from_angle(randf() * TAU) * randf_range(20, 90) * Vector2(1, 0.55), "z": randf_range(10, 26),
				"vz": randf_range(90, 210), "turn": randf() * 8.0, "spin": randf_range(-22, 22), "t": 0.0, "life": randf_range(1.0, 1.7)})
	if marks.size() < 90:
		marks.append({"k": "splat", "p": at + Vector2(0, 14), "r": randf_range(9, 16), "t": 0.0, "life": 3.0, "seed": randi()})


func _shoot(e: Dictionary) -> void:
	if not _rich(e.kind):
		super(e)
		return
	var turret: bool = D.TURRETS.has(e.kind) or e.kind == "hive"
	var u: Dictionary = {} if turret else v.sim.find(e.get("id", -1))
	var L := _look(e.kind, u.get("moded", false))
	var at: Vector2 = unit_tip(u) if u.has("face") else _turret_tip(e.kind, e.pos, e.dir) + seats.get(e.get("id", -1), Vector2.ZERO)
	if not _seen(at):
		return
	var dir: float = e.dir
	# Guns that lob from their siege, and a mine's missile, leave upward.
	var up: bool = u.get("moded", false) and (D.stats(e.kind).mode.name == "siege" or e.kind == "snapmine")
	if up or e.kind == "mortar":
		dir = -PI / 2.0 + 0.5 * _mirror(e.dir)
	if L.has("slash"):
		_fxs("slash_s", v.px(e.pos), 0.24, {"name": L.slash, "rot": e.dir})
	if L.has("flash"):
		var big: bool = L.get("big", false)
		_fxs("muzzle_l" if big else "muzzle_s", at, 0.13 if big else 0.1, {"name": L.flash, "rot": dir})
		dust(at, L.dust, 8 if big else 4, 220.0 if big else 150.0, {"dir": dir, "cone": 0.9, "life": 0.28, "s": 0 if big else 1})
		if big:
			puffs(at, 3, 70.0, {"dir": dir, "cone": 1.2, "wide": 3.0, "life": 0.55})
			puffs(at - Vector2.from_angle(dir) * 24.0, 1, 40.0, {"small": true, "dir": dir + PI, "cone": 1.0, "life": 0.5})
			v._shake = maxf(v._shake, 2.5 if up or turret else 1.2)
	else:
		dust(at, L.dust, 4, 90.0, {"dir": dir, "cone": 1.2, "life": 0.25, "s": 1})
	if L.has("casing"):
		_part("casing", at - Vector2.from_angle(dir) * T * 7, Vector2(-_mirror(dir) * randf_range(40, 80), randf_range(-140, -90)), 0.5, {"col": Color("f2bf45"), "g": 560.0, "drag": 1.0})


func _strike(e: Dictionary) -> void:
	if not _rich(e.kind):
		super(e)
		return
	var at: Vector2 = v.struck(e.pos)
	if not _seen(at):
		return
	var L: Dictionary = LOOK[e.kind]
	var u: Dictionary = v.sim.find(e.id)
	var from: Vector2 = v.px(v._unit_drawn(u)) if u.has("face") else at
	var big: bool = L.get("big", false)
	if L.has("slash"):
		_fxs("slash_l" if big else "slash_s", from + Vector2.from_angle(e.dir) * (8.0 if big else 6.0), 0.26 if big else 0.22, {"name": L.slash, "rot": e.dir})
		dust(at, L.dust, 9 if big else 5, 190.0, {"dir": e.dir + 0.6 * _mirror(e.dir), "cone": 1.6, "life": 0.35, "g": 160.0})
		if e.kind == "guard" or e.kind == "berserker":
			# Chain teeth throw sparks along the cut.
			dust(at, "fire", 5, 240.0, {"dir": e.dir - PI / 2.0 * _mirror(e.dir), "cone": 0.9, "life": 0.3, "s": 1})
	elif not L.has("cut") and not L.has("stomp"):
		_fxs("pop", at, 0.26, {"name": L.star})
		v.fx.ring(at, Color.WHITE, 6.0, TILE * 0.8, 0.2, 2.0)
		dust(at, L.dust, 12, 220.0, {"dir": e.dir, "cone": 1.8, "life": 0.4, "g": 200.0})
		puffs(at + Vector2(0, 14), 3, 80.0, {"col": "leather", "small": true, "dir": e.dir, "cone": 2.2, "life": 0.5})
		v._shake = maxf(v._shake, 2.0)
	if L.has("cut"):
		_fxs("cut_sheet", at, 0.24, {"sheet": L.cut[0], "name": L.cut[1], "rot": e.dir})
	if L.has("stomp"):
		var fists: Vector2 = from + Rich.tip(e.kind, e.dir) if L.get("fists", false) else from.lerp(at, 0.55) + Vector2(0, TILE * 0.3)
		if D.stats(e.kind).range > 1.0:
			_rift(fists, at + Vector2(0, TILE * 0.3), TILE * float(L.stomp))
		else:
			_quake(fists, TILE * float(L.stomp))
		v._shake = maxf(v._shake, 2.5)
	star(at, L.get("star", "white"), big)
	dust(at, "rot", 4, 150.0, {"dir": e.dir, "cone": 1.4, "life": 0.45, "g": 320.0, "lift": -50.0})


func _hit(e: Dictionary) -> bool:
	if not _rich(e.kind):
		return super(e)
	var at: Vector2 = v.struck(e.pos)
	if not _seen(at):
		return true
	var L: Dictionary = LOOK[e.kind]
	if L.has("boom"):
		_fxs("boom_s", at, 0.42, {"name": L.boom})
		dust(at, L.dust, 9, 190.0, {"life": 0.4, "g": 200.0})
	if L.has("star"):
		star(at, L.star)
	if L.has("pop"):
		_fxs("pop", at, 0.24, {"name": L.pop})
	if L.has("splash"):
		dust(at, L.splash, 14, 150.0, {"life": 0.6, "g": 340.0, "lift": -70.0})
		dust(at, "steel", 4, 150.0, {"life": 0.4, "g": 380.0, "lift": -60.0, "s": 1})
	else:
		dust(at, L.dust, 6, 170.0, {"dir": e.dir + PI, "cone": 2.4, "life": 0.35})
	if L.has("arc"):
		for i in 2:
			_fxs("arc", at, 0.16, {"b": at + Vector2.from_angle(randf() * TAU) * randf_range(16, 30), "name": "cyan"})
	dust(at, "rot", 3, 120.0, {"dir": e.dir, "cone": 1.2, "life": 0.4, "g": 320.0, "lift": -40.0})
	return true


func _boom(e: Dictionary) -> bool:
	if not Rich.on:
		return super(e)
	var at: Vector2 = v.px(e.pos)
	var r: float = e.radius * TILE
	match e.kind:
		"hive":
			sheet("crystal_pop", at, 0.35)
			dust(at, "cyan", 5, 120.0, {"life": 0.3})
			return true
		"volley":
			for i in 8:
				var p := at + Vector2.from_angle(randf() * TAU) * r * sqrt(randf()) * 0.85
				star(p, "cyan")
				dust(p, "cyan", 4, 120.0, {"life": 0.4})
			return true
		"barrage":
			for i in 5:
				_fxs("boom_s", at + Vector2.from_angle(i * TAU / 5.0 + randf() * 0.5) * r * randf_range(0.3, 0.7), 0.5, {"name": "fire", "delay": i * 0.05})
			blast(at, r * 0.75, "fire")
			v._shake = maxf(v._shake, 7.0)
			return true
		"charge":
			blast(at, r, "leaf")
			return true
		"mine":
			blast(at, r, "fire")
			return true
		"creeper":
			_burst(at, r, "cyan")
			return true
		"meteor":
			blast(at, r * 1.1, "fire")
			_quake(at, r)
			dust(at, "fire", 30, 330.0, {"life": 0.9, "g": 300.0, "lift": -140.0})
			v._shake = maxf(v._shake, 9.0)
			return true
	if LOOK.has(e.kind) and LOOK[e.kind].has("burst") and Rich.has(e.kind):
		_burst(at, r, LOOK[e.kind].burst)
		return true
	if LOOK.has(e.kind) and LOOK[e.kind].has("boom") and (Rich.has(e.kind) or e.kind == "mortar"):
		blast(at, r, LOOK[e.kind].boom)
		return true
	return super(e)


func _cast(e: Dictionary) -> void:
	if not Rich.has(e.kind):
		super(e)
		return
	var at: Vector2 = v.px(e.pos)
	match e.ability:
		"mend":
			var col: String = HEAL_ROW.get(heal_tone(e.kind), "leaf")
			var r: float = D.spell(D.stats(e.kind), e.ability).get("radius", 3.0) * TILE
			v.fx.ring(at, Color("ffe88a") if col == "gold" else Color("afe070"), 8.0, r, 0.5, 2.0)
			star(at, col)
			for i in 26:
				dust(at + Vector2.from_angle(i * TAU / 26.0) * r * randf_range(0.5, 1.0), col, 1, 20.0, {"life": 0.8, "lift": -55.0, "drag": 1.0, "delay": randf() * 0.2})
		"nova":
			var r: float = D.spell(D.stats(e.kind), e.ability).get("radius", 3.0) * TILE
			var bloom: bool = D.stats(e.kind).get("pack", "") == "plants"
			_fxs("boom_l", at, 0.6, {"name": "pink" if bloom else "purple"})
			v.fx.ring(at, Color("ffc4d6") if bloom else Color("cba2f8"), 10.0, r, 0.4, 3.0)
			for i in 40:
				_part("dust", at, Vector2.from_angle(i * TAU / 40.0) * r * 3.4, 0.55, {"drag": 3.4, "rot": Rich.fx_row("dust", ("pink" if i % 2 == 0 else "gold") if bloom else "purple"), "s": 0})
			v._shake = maxf(v._shake, 5.0)
		"quake":
			var r: float = D.spell(D.stats(e.kind), e.ability).get("radius", 2.5) * TILE
			_later.append({"t": Anim.LANDS if Rich.count(e.kind, "cast") > 0 else 0.0, "at": at + Vector2(0, TILE * 0.4), "r": r})
		"dominate":
			# A rope of thought from her to it.
			for i in 3:
				_fxs("arc", v.px(e.from), 0.3, {"b": at, "name": "cyan", "delay": i * 0.05})
			_fxs("boom_s", at, 0.45, {"name": "purple"})
			dust(at, "purple", 18, 150.0, {"life": 0.7, "lift": -50.0})
			star(at, "purple", true)
		"copy":
			_fxs("column", at, 0.45, {"name": "cyan", "s": 7.0})
			dust(at, "leaf", 16, 140.0, {"life": 0.7, "lift": -40.0})
			for i in 10:
				dust((v.px(e.from) as Vector2).lerp(at, i / 10.0), "ice", 1, 30.0, {"life": 0.5, "delay": i * 0.015})
		"dig":
			for p: Vector2 in [v.px(e.from), at]:
				_dig(p)
			_quake(v.px(e.from), TILE * 1.6)
		"shield":
			var r: float = float(D.spell(D.stats(e.kind), e.ability).radius) * TILE
			v.fx.ring(at, Color("8fe9ff"), 8.0, r, 0.45, 3.0)
			star(at, "cyan", true)
			for i in 24:
				dust(at + Vector2.from_angle(i * TAU / 24.0) * r * 0.9, "cyan", 1, 20.0, {"life": 0.7, "lift": -40.0})
		"fear":
			# A shriek: ring after ring, and feathers.
			var r: float = float(D.spell(D.stats(e.kind), e.ability).radius) * TILE
			for i in 4:
				v.fx.ring(at, Color("ffb067") if i % 2 == 0 else Color("fff0c8"), 10.0 + i * 14.0, r * (0.7 + i * 0.1), 0.3 + i * 0.09, 3.0)
			dust(at, "orange", 22, 240.0, {"life": 0.8, "drag": 2.4, "lift": -30.0})
			v._shake = maxf(v._shake, 5.0)
		"stim":
			_fxs("pop", at, 0.24, {"name": "red"})
			dust(at, "red", 8, 90.0, {"life": 0.5, "lift": -60.0})
		"storm":
			v.fx.ring(at, Color("ffe88a"), 6.0, float(D.spell(D.stats(e.kind), e.ability).radius) * TILE, 0.35, 2.0)
			for i in 10:
				dust((v.px(e.from) as Vector2).lerp(at, i / 10.0) - Vector2(0, sin(i / 10.0 * PI) * TILE), _storm_col(e.kind), 1, 30.0, {"life": 0.6, "delay": i * 0.015})
		"hop":
			for p: Vector2 in [v.px(e.from), at]:
				dust(p, "leaf", 14, 130.0, {"life": 0.7, "lift": -30.0, "wide": 10.0})
				dust(p, "gold", 8, 100.0, {"life": 0.6, "lift": -50.0, "wide": 10.0})
			_fxs("column", at, 0.3, {"name": "gold", "s": 6.0})
			for i in 12:
				dust((v.px(e.from) as Vector2).lerp(at, i / 12.0), "leaf", 1, 30.0, {"life": 0.6, "delay": i * 0.012})
		"rampart", "build":
			puffs(at, 5, 80.0, {"col": "leather", "small": true, "wide": 20.0, "life": 0.6})
			dust(at, "stone", 12, 150.0, {"life": 0.6, "g": 420.0, "lift": -130.0})
		_:
			super(e)


# --- the running clock ---

func tick(dt: float) -> void:
	super(dt)
	if not Rich.on:
		return
	for q: Dictionary in _later:
		q.t -= dt
		if q.t <= 0.0:
			_quake(q.at, q.r)
			v._shake = maxf(v._shake, 7.0)
	_later = _later.filter(func(q: Dictionary) -> bool: return q.t > 0.0)
	var room := minf(1.0, _room())
	var at := _shots_at()
	for i in at.size():
		var s: Dictionary = v.sim.shots[i]
		if not _rich(s.kind):
			continue
		var q: Array = at[i]
		if _seen(q[0]) and randf() < 55.0 * dt * room:
			var L := _shot_look(s)
			dust(q[0] - q[1] * T * 4, L.dust, 1, 26.0, {"life": 0.32, "s": 1})
			if L.has("boom") and randf() < 0.45:
				puffs(q[0] - q[1] * T * 5, 1, 12.0, {"life": 0.4, "wide": 2.0, "small": true})
	if not v.stirs(dt):
		for u: Dictionary in v.sim.units:
			if Rich.has(u.kind):
				_moving(u, dt, room)
	for z: Dictionary in v.sim.zones:
		if z.kind == "storm" and _seen(v.px(z.pos)):
			_storm(v.px(z.pos), z.radius * TILE, "leaf" if z.slow > 0.0 else "cyan" if z.radius > 2.2 else "gold", dt * room)
	for b: Dictionary in v.walkers():
		# One in four scuffs the floor, so a horde raises dust without filling the budget.
		if b.biting:
			continue
		var big: bool = D.BUGS[b.kind].weight == "heavy"
		if D.BUGS[b.kind].get("air", false):
			continue
		if big or b.id % 4 == 0:
			_heavy_step(b, D.BUGS[b.kind], b.aim) if big else _step(b.kind, b.id, _feet(b), D.BUGS[b.kind].speed, b.aim, 1)
	for g: Dictionary in bits:
		g.t += dt
		g.vz -= 520.0 * dt
		g.z += g.vz * dt
		if g.z <= 0.0:
			g.z = 0.0
			g.vz = -g.vz * 0.35 if g.vz < -60.0 else 0.0
			g.v *= 0.4
			g.spin *= 0.3
		g.p += g.v * dt
		g.turn += g.spin * dt
	bits = bits.filter(func(g: Dictionary) -> bool: return g.t < g.life)


static func _storm_col(kind: String) -> String:
	return {"puffcap": "cyan", "blightcap": "leaf"}.get(kind, "gold")


## A storm of spores: they swirl round, burst, and spit sparks between them.
func _storm(c: Vector2, r: float, col: String, dt: float) -> void:
	var area := r * r / (TILE * TILE)
	for i in int(area * 26.0 * dt + randf()):
		var a := randf() * TAU
		var p := c + Vector2(cos(a), sin(a) * 0.8) * r * sqrt(randf())
		_part("dust", p, Vector2(-sin(a), cos(a)) * 90.0 + Vector2(0, -40), randf_range(0.4, 0.8), {"drag": 1.2, "rot": Rich.fx_row("dust", col if randf() < 0.75 else "white"), "s": 0})
	if randf() < area * 2.6 * dt:
		puffs(c, 1, 50.0, {"col": "leaf" if col == "leaf" else "ice" if col == "cyan" else "leather", "wide": r * 0.7, "life": 0.8})
	if randf() < area * 3.4 * dt:
		var p := c + Vector2.from_angle(randf() * TAU) * r * sqrt(randf()) * 0.85
		star(p, col)
		_fxs("arc", p - Vector2(randf_range(-10, 10), TILE * randf_range(0.7, 1.3)), 0.16, {"b": p, "name": "cyan"})


static var _ways := {} # kind -> [whether it or its other form charges others, whether it has a chimney, 1 for hovering and 2 for wheels, tracks and heavy machines]


static func _way(kind: String) -> Array:
	var charges := [D.stats(kind), D.stats(kind, true)].any(func(s: Dictionary) -> bool: return s.get("passive", {}).get("aura", {}).has("charge"))
	_ways[kind] = [charges, Rich.has_point(kind, "stack_tip"), 1 if kind in HOVER else 2 if kind in WHEELS or kind in HEAVY else 0]
	return _ways[kind]


## What a body stirs up as it goes: footfalls in step with its walk, track dust, jets, chimney smoke.
func _moving(u: Dictionary, dt: float, room: float) -> void:
	var c: Vector2 = v.px(v._unit_drawn(u))
	if not _seen(c):
		return
	var s: Dictionary = v.sim.ustats(u)
	var its: Variant = _ways.get(u.kind)
	if its == null:
		its = _way(u.kind)
	if its[0] and s.get("passive", {}).get("aura", {}).get("charge", 0.0) > 0.0 and randf() < 3.0 * dt * room:
		# A spark jumps from the tinkerer to someone he is charging.
		for w: Dictionary in v.sim.units:
			if w.aura_charge > 0.0 and w.id != u.id and randf() < 0.3 and w.pos.distance_to(u.pos) < 5.0:
				_fxs("arc", c - Vector2(0, 14), 0.16, {"b": v.px(v._unit_drawn(w)), "name": "cyan"})
				dust(v.px(v._unit_drawn(w)), "cyan", 3, 60.0, {"life": 0.4, "s": 1})
				break
	v.kits.fumes(u, c, dt * room)
	if u.stim > 0.0 and randf() < 9.0 * dt * room:
		dust(c + Vector2(randf_range(-10, 10), 6), "red", 1, 20.0, {"life": 0.45, "lift": -60.0, "s": 1})
	if u.dash > 0.0 and randf() < 50.0 * dt * room:
		puffs(v.px(u.pos) + Vector2(0, 22), 1, 30.0, {"col": "leather", "small": true, "wide": 6.0, "life": 0.4})
	var back := -_mirror(u.face)
	if u.air:
		var fuel := _jet(u.kind)
		if Rich.has_point(u.kind, "jet_tip"):
			# Jets push, so their flame trails behind, but not of one that hangs in its place; a cruiser has three nozzles.
			if not u.moded and randf() < (40.0 if u.kind == "cruiser" else 20.0) * dt * room:
				var jet := c + Rich.point(u.kind, "jet_tip", u.face) + Vector2(0, (randi() % 3 - 1) * 5 * T if u.kind == "cruiser" else 0.0)
				dust(jet, _jet(u.kind, "fire"), 1, 90.0, {"dir": PI if back < 0 else 0.0, "cone": 0.5, "life": 0.35, "wide": 2.0})
		elif fuel != "" and randf() < 16.0 * dt * room:
			dust(c + Vector2(randf_range(-26, 26), 24), fuel, 1, 20.0, {"life": 0.35, "lift": 70.0})
		if randf() < (7.0 if fuel != "" or u.champion else 2.0) * dt * room:
			puffs(v.px(u.pos) + Vector2(randf_range(-18, 18), 34), 1, 60.0, {"col": "leather", "small": true, "life": 0.45})
		return
	if its[1] and randf() < (12.0 if u.walking else 4.0) * dt * room:
		puffs(c + Rich.point(u.kind, "stack_tip", u.face), 1, 14.0, {"wide": 2.0, "life": 1.1})
	if not u.walking:
		return
	var feet := _feet(u)
	if its[2] == 1:
		if randf() < 26.0 * dt * room:
			dust(feet + Vector2(randf_range(-26, 26), 0), LOOK[u.kind].dust, 1, 50.0, {"dir": PI if back < 0 else 0.0, "cone": 1.0, "life": 0.35, "s": 1})
	elif its[2] == 2:
		if randf() < (20.0 if u.kind in WHEELS else 12.0) * dt * room:
			puffs(feet + Vector2(back * 26.0, 2), 1, 50.0, {"col": "leather", "small": true, "dir": PI if back < 0 else 0.0, "cone": 1.0, "wide": 5.0, "life": 0.5})
			dust(feet + Vector2(back * 20.0, 0), "leather", 2, 110.0, {"dir": PI if back < 0 else 0.0, "cone": 1.2, "life": 0.35, "g": 300.0, "lift": -60.0, "s": 1})
		if u.kind in ["walker", "thunderer", "aegis"]:
			_heavy_step(u, s, u.face)
	else:
		if s.r < 0.65:
			_step(u.kind, u.id, feet, s.speed, u.face, 3)
		else:
			_heavy_step(u, s, u.face)


## Where a body's feet are drawn, in board units.
func _feet(b: Dictionary) -> Vector2:
	return v.px(b.pos) + Vector2(0, Rich.dims(b.kind).y * 0.5 - 2 * T - v.rise(b)) if Rich.has(b.kind) else v.px(b.pos) + Vector2(0, 26)


## The tread of something big: the more it weighs the more dust, and the biggest are felt.
func _heavy_step(b: Dictionary, s: Dictionary, face: float) -> void:
	var feet := _feet(b)
	if not _step(b.kind, b.id, feet, s.speed, face, 4 + int(s.r * 6.0)) or not _seen(feet):
		return
	if s.r >= 0.85:
		puffs(feet, 2 + int(s.r * 2.0), 80.0, {"col": "leather", "small": s.r < 1.1, "wide": 26.0 * s.r, "life": 0.55})
	if s.r >= 1.1:
		dust(feet, "stone", 5, 130.0, {"life": 0.45, "g": 460.0, "lift": -90.0, "wide": 22.0, "s": 1})
		v._shake = maxf(v._shake, 1.0)


## Dust where a foot comes down, twice a stride; true on the frame one does.
func _step(kind: String, id: int, feet: Vector2, speed: float, face: float, n: int) -> bool:
	var half := floori(Anim.gait(kind, id, _time, speed) * 2.0)
	if _steps.get(id, half) == half:
		_steps[id] = half
		return false
	_steps[id] = half
	if _seen(feet):
		dust(feet, "leather", n, 60.0, {"dir": PI if _mirror(face) > 0 else 0.0, "cone": 1.4, "life": 0.32, "lift": -18.0, "s": 1})
	return true


## A stream from a nozzle: balls of fire (or frost) that swell, open into hooks and break up as they go,
## brightest and tightest at the muzzle, with loose dust carried along.
func _stream(at: Vector2, ground: Vector2, aim: float, reach: float, fam: String, budget: float, air: bool) -> void:
	if not Rich.on:
		super(at, ground, aim, reach, fam, budget, air)
		return
	var name: String = {"fire": "fire", "frost": "ice"}.get(fam, "leaf")
	var row := Rich.fx_row("curl", name) * 3
	var rate := minf(100.0, 23.0 * reach) * budget
	for i in int(rate) + int(randf() < fmod(rate, 1.0)):
		var end := ground + Vector2.from_angle(aim + randf_range(-0.36, 0.36)) * reach * TILE * randf_range(0.7, 1.08)
		var life := randf_range(0.34, 0.5)
		var vel := (end - at) * 2.4 / (1.0 - exp(-2.4 * life))
		_part("curl", at, vel, life, {"drag": 2.4, "g": -40.0, "rot": row + randi() % 3})
		if randf() < 0.55:
			_part("dust", at, vel * randf_range(0.7, 1.15) + Vector2(0, randf_range(-60, 20)), life * randf_range(0.8, 1.5), {"drag": 2.0, "g": 60.0 if fam == "fire" else 10.0,
				"rot": Rich.fx_row("dust", name if name != "fire" or randf() < 0.6 else "gold"), "s": randi() % 2})
	if randf() < 22.0 * budget:
		_fxs("muzzle_s", at, 0.07, {"name": "fire" if fam == "fire" else "cyan", "rot": aim})
	if fam == "fire" and randf() < 5.0 * budget:
		puffs(ground + Vector2.from_angle(aim) * reach * TILE * 0.9, 1, 40.0, {"life": 0.6})


func _burn(p: Vector2, fam: String, dt: float) -> void:
	if not Rich.on:
		super(p, fam, dt)
		return
	if _seen(p) and randf() < 22.0 * dt:
		var name: String = {"fire": "fire", "frost": "ice"}.get(fam, "leaf")
		dust(p + Vector2(randf_range(-9, 9), randf_range(-8, 8)), name, 1, 20.0, {"life": 0.45, "lift": -70.0, "drag": 1.0})


# --- drawing ---

func draw_shot(ci: CanvasItem, s: Dictionary, q: Array) -> void:
	if not _rich(s.kind):
		super(ci, s, q)
		return
	var p: Vector2 = q[0]
	if not view.has_point(p):
		return
	var L := _shot_look(s)
	if s.get("yamato", false):
		# The cruiser's one great shot: a lance of fire behind a white head.
		var tail: Vector2 = p - q[1] * TILE * 2.2
		Pix.line(ci, tail, p, Color("a82a14", 0.5), 13)
		Pix.line(ci, tail, p, Color("ff9d2e"), 9)
		Pix.line(ci, tail, p, Color("fffbd2"), 5)
		Pix.disc(ci, p, 8 * T, Color("ffdd5c"))
		Pix.disc(ci, p, 5 * T, Color.WHITE)
		return
	if q[3] > TILE * 0.3:
		var hk: float = clampf(q[3] / (TILE * 3.0), 0.0, 1.0)
		Pix.oval(ci, q[2] + Vector2(0, TILE * 0.3), T * (3.0 - hk), T * (1.4 - hk * 0.4), Color(0, 0, 0, 0.3 - hk * 0.1))
	if s.has("toss") and Rich.has_fx("spin_humans_new"):
		Rich.fx(ci, "spin_humans_new", 0, posmod(int(_time * 22.0), 8), p, v.fx.base, q[1].x < 0.0)
		return
	if L.has("spin"):
		Rich.fx(ci, L.get("sheet", "tumble"), Rich.fx_row(L.get("sheet", "tumble"), L.spin), posmod(int(_time * 22.0), 8), p, v.fx.base, q[1].x < 0.0)
		return
	if not L.has("shot"): # a mirage of one that never shoots
		return
	var a: float = (q[1] as Vector2).angle()
	var f := posmod(int(_time * 18.0), 3)
	for i in [2, 1]:
		Rich.fx_dir(ci, L.get("sheet", "shot"), L.shot, f, p - q[1] * T * 4.0 * i, a, v.fx.base, Color(1, 1, 1, 0.5 / i))
	Rich.fx_dir(ci, L.get("sheet", "shot"), L.shot, f, p, a, v.fx.base)


## Where a unit's or turret's shot is: it leaves the drawn muzzle.
func shot_pos(s: Dictionary) -> Array:
	if not Rich.has(s.kind):
		return super(s)
	var to: Vector2 = v.struck(s.to)
	var from: Vector2 = v.px(s.from)
	var ang := (to - from).angle()
	var start: Vector2 = from if s.get("hop", false) else _turret_tip(s.kind, s.from, ang) if D.TURRETS.has(s.kind) or s.kind == "hive" else from + Rich.tip(s.kind, ang, s.lob and not D.UNITS[s.kind].get("role", "") == "lob") - Vector2(0, v.rise(s))
	var u: Dictionary = v.sim.find(s.get("by", -1))
	if s.get("yamato", false):
		start = v.kits.lance(start)
	elif s.kind == "pollen_mother":
		start = from - Vector2(0, v.kits.DRONE * T) # a drone's own shot
	elif u.has("face") and not s.get("hop", false):
		start = from + unit_tip(u) - v.px(u.pos)
	elif seats.has(s.get("by", -1)):
		start += seats[s.by]
	elif D.UNITS.get(s.kind, {}).get("air", false) and not s.get("hop", false):
		start.y -= LIFT * T
	var k := clampf((s.t - v.lag) / s.flight, 0.0, 1.0)
	var span := start.distance_to(to)
	var h := maxf(TILE * 1.2, span * 0.45) if s.lob else span * 0.16 if LOOK.get(s.kind, {}).has("spin") else 0.0
	var tangent := (to - start) + Vector2(0, -cos(PI * k) * PI * h)
	return [start.lerp(to, k) - Vector2(0, sin(PI * k) * h), tangent.normalized() if tangent.length() > 0.01 else Vector2.RIGHT, start.lerp(to, k), h * sin(PI * k)]


func draw_ground(ci: CanvasItem) -> void:
	super(ci)
	if not Rich.on:
		return
	for m: Dictionary in marks:
		var fout: float = minf(1.0, (1.0 - m.t / m.life) * 2.0)
		match m.k:
			"pool":
				Rich.fx(ci, "zb_pool", 0, 0 if m.t < 0.1 else 6 if fout < 0.3 else 5 if fout < 0.6 else 1 + int(m.t * 6.0) % 4, m.p, v.fx.base)
			"scorch":
				Pix.oval(ci, m.p, m.r, m.r * 0.6, Color(0.05, 0.03, 0.04, 0.32 * fout))
				Pix.oval(ci, m.p, m.r * 0.6, m.r * 0.34, Color(0.05, 0.03, 0.04, 0.3 * fout))
			"wet":
				var rng := RandomNumberGenerator.new()
				rng.seed = m.seed
				Pix.oval(ci, m.p, m.r, m.r * 0.55, Color(m.col, 0.5 * fout))
				for i in 5:
					Pix.dot(ci, m.p + Vector2(rng.randf_range(-1.4, 1.4) * m.r, rng.randf_range(-0.8, 0.8) * m.r * 0.6), 1 + i % 2, Color(m.col, 0.7 * fout))
			"splat":
				var rng := RandomNumberGenerator.new()
				rng.seed = m.seed
				Pix.oval(ci, m.p, m.r, m.r * 0.5, Color(0.17, 0.3, 0.2, 0.55 * fout))
				for i in 4:
					Pix.dot(ci, m.p + Vector2(rng.randf_range(-1.5, 1.5) * m.r, rng.randf_range(-0.8, 0.8) * m.r * 0.6), 1 + i % 2, Color(0.3, 0.48, 0.28, 0.6 * fout))
	for g: Dictionary in bits:
		if view.has_point(g.p) and (g.life - g.t > 0.35 or int(g.t * 24.0) % 2 == 0):
			if g.z > 3.0:
				Pix.dot(ci, g.p, 2, Color(0, 0, 0, 0.25))
			Rich.fx(ci, "gore", g.row, posmod(int(g.turn), 8), g.p - Vector2(0, g.z), v.fx.base)


func draw(ci: CanvasItem) -> void:
	if not Rich.on:
		super(ci)
		return
	# Cloud, then fire, then sparks, so a burst keeps its bright edge.
	var sim = v.sim
	for u: Dictionary in sim.units:
		if u.firing and sim.ustats(u).role == "heal":
			var to: Dictionary = sim.find(u.target)
			if not to.is_empty() and to.has("face"):
				_heal_beam(ci, unit_tip(u), v.px(v._unit_drawn(to)), heal_tone(u.kind))
	for z: Dictionary in sim.zones:
		_zone_over(ci, z)
	var layers: Array = [[], [], []]
	var top: Array = layers[2]
	var ours: bool = swarm != null and v.by_library()
	for q: Dictionary in parts if swarm == null or ours else swarm.list():
		if q.delay <= 0.0 and view.has_point(q.p):
			if q.k == "dust":
				top.append(q)
			else:
				layers[LAYER.get(q.k, 2)].append(q)
	# Dust is most of what flies, so it goes straight to the canvas.
	var specks := Rich.fx_tex("dust")
	var cell := Rich.fx_cell("dust")
	var side := Vector2.ONE * cell * T
	var half := side / 2.0
	var step := Pix.step
	var quarter := Vector2(0.25, 0.25)
	for pass_no in 3:
		if ours:
			swarm.draw(ci.get_canvas_item(), pass_no, step, view)
		for q: Dictionary in layers[pass_no]:
			if q.k == "dust":
				var s: int = q.s
				var shape: int = (q.seed % 3) * 3 + mini(2, s + int(minf(0.999, q.t / q.life) * (3 - s)))
				var at: Vector2 = q.p - half
				ci.draw_texture_rect_region(specks, Rect2((at / step + quarter).floor() * step, side), Rect2(shape * cell, int(q.rot) * cell, cell, cell))
			else:
				_draw_part(ci, q)
		if pass_no == 1:
			for e: Dictionary in fxs:
				if not e.k in ["star", "star_s", "muzzle_s", "muzzle_l"]:
					_draw_fx(ci, e)
	for e: Dictionary in fxs:
		if e.k in ["star", "star_s", "muzzle_s", "muzzle_l"]:
			_draw_fx(ci, e)


func _draw_part(ci: CanvasItem, q: Dictionary) -> void:
	var fin: float = minf(0.999, q.t / q.life)
	match q.k:
		"puff", "puff_s":
			Rich.fx(ci, q.k, int(q.rot), int(fin * 6.0), q.p, v.fx.base)
		"curl":
			Rich.fx(ci, "curl", int(q.rot), int(fin * 6.0), q.p, v.fx.base, q.seed % 2 == 0)
		_:
			super(ci, q)


func _draw_fx(ci: CanvasItem, e: Dictionary) -> void:
	if e.get("delay", 0.0) > 0.0:
		return
	var fin: float = minf(0.999, e.t / e.life)
	match e.k:
		"boom_s", "boom_m", "boom_l", "star", "star_s", "pop":
			Rich.fx(ci, e.k, Rich.fx_row(e.k, e.name), int(fin * Rich.fx_frames(e.k)), e.p, v.fx.base)
		"slash_s", "slash_l", "muzzle_s", "muzzle_l":
			Rich.fx_dir(ci, e.k, e.name, int(fin * Rich.fx_frames(e.k)), e.p, e.rot, v.fx.base)
		"sheet":
			Rich.fx(ci, e.sheet, 0, int(fin * Rich.fx_frames(e.sheet)), e.p, v.fx.base)
		"cut_sheet":
			Rich.fx_dir(ci, e.sheet, e.name, int(fin * Rich.fx_frames(e.sheet)), e.p, e.rot, v.fx.base)
		"arc":
			# A bolt that jumps to a new path every other frame, white inside, lit outside.
			var rng := RandomNumberGenerator.new()
			rng.seed = e.seed + int(e.t * 30.0)
			var d: Vector2 = e.b - e.p
			var n := maxi(3, int(d.length() / 16.0))
			var pts := PackedVector2Array([e.p])
			for i in range(1, n):
				pts.append(e.p + d * i / n + d.orthogonal().normalized() * rng.randf_range(-1, 1) * minf(14.0, d.length() * 0.16))
			pts.append(e.b)
			if fin < 0.7:
				Pix.polyline(ci, pts, Color(0.16, 0.63, 0.75, 0.75), 3)
			Pix.polyline(ci, pts, Color("64dcea") if fin > 0.5 else Color.WHITE)
			if fin < 0.6 and d.length() > 60.0:
				var m := pts[n / 2]
				Pix.line(ci, m, m + Vector2.from_angle(rng.randf() * TAU) * 26.0, Color("b5f8f5"))
		"spikes":
			# Three spines out of the floor, up fast and back down slowly.
			var up := minf(1.0, fin * 5.0) * (1.0 - maxf(0.0, (fin - 0.45) / 0.55))
			for i in [-1, 1, 0]:
				var h: float = TILE * (0.62 - absi(i) * 0.2) * e.s * up
				var foot: Vector2 = e.p + Vector2(i * T * 3, 0)
				Pix.tri(ci, foot, -PI / 2.0 + i * 0.35, T * 4, h, Color("472c1a") if e.sand else Color("4b3a35"))
				Pix.tri(ci, foot, -PI / 2.0 + i * 0.35, T * 2, h - T, Color("e9c574") if e.sand else Color("f5e6c8"))
		"ray":
			# One great shot along a line: full width at once, then it thins out.
			var w := maxi(1, int(e.w * (1.0 - fin)))
			Pix.line(ci, e.p, e.b, Color(e.cols[0], 0.5), w + 6)
			Pix.line(ci, e.p, e.b, e.cols[1], w + 2)
			Pix.line(ci, e.p, e.b, e.cols[2] if fin > 0.3 else Color.WHITE, maxi(1, w - 3))
		"beam":
			var w: int = [9, 7, 5, 3, 1][int(fin * 5.0)]
			Pix.line(ci, e.p, e.b, Color(0.81, 0.3, 0.56, 0.45), w + 4)
			Pix.line(ci, e.p, e.b, Color("f58bb4"), w)
			Pix.line(ci, e.p, e.b, Color.WHITE, maxi(1, w - 4))
		"column":
			# Teleport light: a tall shaft that narrows to nothing.
			var half: float = e.s * (1.0 - fin) * T
			var cols: Array = [Color("2aa2c0"), Color("64dcea"), Color.WHITE] if e.name == "cyan" else [Color("c98426"), Color("f2bf45"), Color("fffbdc")]
			for i in 3:
				var w: float = half * [1.0, 0.62, 0.28][i]
				ci.draw_rect(Rect2(Pix.snap(e.p + Vector2(-w, 26.0 - TILE * 4.5)), Vector2(maxf(T, w * 2.0), TILE * 4.5)), Color(cols[i], [0.35, 0.6, 0.95][i]))
			Pix.oval(ci, e.p + Vector2(0, 26), half * 1.5, half * 0.6, Color(cols[1], 0.5))
		_:
			super(ci, e)


## Healing as two strands of light that wind round each other to the patient.
func _heal_beam(ci: CanvasItem, a: Vector2, b: Vector2, col: Color) -> void:
	if not Rich.on:
		super(ci, a, b, col)
		return
	if not (view.has_point(a) or view.has_point(b)):
		return
	var d := b - a
	var n := d.orthogonal().normalized()
	var row := Rich.fx_row("dust", HEAL_ROW.get(col, "leaf"))
	Pix.line(ci, a, b, Color(col, 0.35))
	var steps := maxi(4, int(d.length() / 9.0))
	if swarm != null and v.by_library():
		swarm.strands(ci.get_canvas_item(), a, b, row, _time, Pix.step)
		steps = 0
	for i in steps:
		var k := fmod((i + _time * 9.0) / steps, 1.0)
		var w := sin(k * PI) * T * 3.5
		for sgn in [-1.0, 1.0]:
			var ph := k * d.length() * 0.055 - _time * 7.0
			Rich.fx(ci, "dust", row, (i % 3) * 3 + (0 if cos(ph) * sgn > 0.0 else 1), a + d * k + n * sin(ph) * sgn * w, v.fx.base)
	Rich.fx(ci, "star_s", Rich.fx_row("star_s", HEAL_ROW.get(col, "leaf")), [4, 3, 2, 3][int(_time * 14.0) % 4], a, v.fx.base)
	Rich.fx(ci, "star_s", Rich.fx_row("star_s", HEAL_ROW.get(col, "leaf")), [3, 4, 3, 2][int(_time * 14.0) % 4], b, v.fx.base)


func _zone_over(ci: CanvasItem, z: Dictionary) -> void:
	if not Rich.on or not z.has("radius"):
		super(ci, z)
		return
	var c: Vector2 = v.px(z.pos)
	if not view.has_point(c):
		return
	var k := _zone_k(z)
	var r: float = z.radius * TILE
	match z.kind:
		"volley":
			var rng := RandomNumberGenerator.new()
			rng.seed = int(z.pos.x * 97.0 + z.pos.y * 131.0)
			for i in 9:
				var spot := c + Vector2.from_angle(rng.randf() * TAU) * r * sqrt(rng.randf()) * 0.85
				var kk := clampf(k * 1.3 - rng.randf() * 0.3, 0.0, 1.0)
				Rich.fx_dir(ci, "shot", "ray", posmod(int(_time * 18.0), 3), spot + Vector2(-0.3, -1.0) * TILE * 3.2 * (1.0 - kk), 1.28, v.fx.base)
		"barrage":
			for i in 5:
				Rich.fx_dir(ci, "shot", "rocket", posmod(int(_time * 18.0) + i, 3), _rocket_at(c, r, k, i), 1.18, v.fx.base)
		"meteor":
			if not Rich.has_fx("meteor"):
				super(ci, z)
				return
			Pix.oval(ci, c, r * 0.3 * (0.4 + k), r * 0.15 * (0.4 + k), Color(0, 0, 0, 0.35 * k))
			Rich.fx(ci, "meteor", 0, posmod(int(_time * 18.0), Rich.fx_frames("meteor")), _meteor_at(c, k), v.fx.base)
		"charge":
			Rich.fx(ci, "tumble", 0, 0, c, v.fx.base)
			if int(_time * (6.0 + 20.0 * k)) % 2 == 0:
				Rich.fx(ci, "star_s", Rich.fx_row("star_s", "leaf"), 2, c, v.fx.base)
		_:
			super(ci, z)


func _advance(dt: float) -> void:
	# Delayed shapes wait before their clock starts.
	for e: Dictionary in fxs:
		if e.get("delay", 0.0) > 0.0:
			e.delay -= dt
			e.t -= dt
	super(dt)
