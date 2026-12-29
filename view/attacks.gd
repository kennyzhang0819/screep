extends RefCounted
## What every squad attack and heal looks like, view only: the projectile each kind fires (arrows,
## tracers, shells on an arc, bile, spines, bolts), its muzzle flash or bowstring twang, what it
## does where it lands, fire and frost streams that leave the nozzle and tumble out, melee rakes,
## bites, gores and stomps, and heal beams with rising crosses. Everything is drawn as pixel art.
## Fed by sim events, shots and unit state through `v` (the squad view); never writes sim
## state. Particles are capped, and nothing new is spawned off screen.

const Pix := preload("res://view/pix.gd")
const D := preload("res://sim/squad_defs.gd")
const Sprites := preload("res://view/sprites.gd")
const Fx := preload("res://view/fx.gd")

const TILE := 48.0
const T := Pix.T
const LIFT := 10 # art pixels a flyer hovers, as in squad_view
const KINDS := ["dust", "puff", "puff_s", "curl", "lick", "mist", "spore", "ice", "crystal", "spark", "dot", "drop", "chip", "casing", "shaft", "spine", "leaf", "feather", "cross", "mote"] # what flies in the rich style
const DRIFTS := {"fire": true, "mist": true, "spore": true} # particles that waver as they go
const CAP := 1200 # particles alive at most; emitters thin out well before it
const FEW := 250 # and at least, however slow the machine
const FRAME := 13000.0 # microseconds that the work of a frame may take before there are fewer
static var most := CAP # now
const INK := Color("1b1626")

## Fire from white-hot at the nozzle to dark smoke at the tip of the stream.
const FIRE := [Color("fffbe6"), Color("ffe07a"), Color("ffb347"), Color("f2702a"), Color("d9401e"), Color("8c2a1e"), Color(0.32, 0.27, 0.27, 0.75), Color(0.45, 0.42, 0.42, 0.0)]
const ICE := [Color("ffffff"), Color("e6f8ff"), Color("bfe8ff"), Color("7fd0f0"), Color(0.75, 0.9, 1.0, 0.55), Color(0.85, 0.95, 1.0, 0.0)]
const SPORE := [Color("f6ffd0"), Color("d9f07a"), Color("a6d65a"), Color("6fae4a"), Color(0.55, 0.7, 0.4, 0.5), Color(0.6, 0.7, 0.5, 0.0)]
const HEAL := Color("4ade80")
const HEAL_HI := Color("dcfce7")
const HOLY := Color("fde68a")
const COOL := Color("b5f8f5")
const WOOD := Color("b07a45")
const STEEL := Color("e2e8f0")
const BILE := Color("9ed46a")
const BILE_DARK := Color("4b8158")
const BONE := Color("f5e6c8")
const SAND := Color("e2c58f")
const DUST := Color(0.78, 0.71, 0.6, 0.85)

## What a kind's attack looks like. Paths not listed fall back to their base, then to their role.
const FAMILY := {
	"guard": "blade", "bulwark": "blade", "warden": "blade", "berserker": "axe",
	"archer": "arrow", "marksman": "arrow", "skirmisher": "arrow",
	"flamer": "fire", "incinerator": "fire", "strongarm": "fire", "buggy": "fire", "torcher": "fire", "outrider": "bullet",
	"igniter": "fire", "dragon": "fire", "flame": "fire",
	"frostcaller": "frost",
	"medic": "heal", "rigger": "heal", "angel": "heal",
	"combat_medic": "bullet", "spotter": "bullet", "bombardier": "bullet", "cadet": "bullet", "command_car": "bullet",
	"rover": "shell", "lancer": "shell", "iron_sergeant": "shell", "howitzer": "shell", "bastion": "shell", "breaker": "shell",
	"war_engine": "shell", "hive": "shell", "mortar": "shell",
	"lineman": "electric", "mechanic": "electric", "technician": "electric",
	"welder": "plasma", "forgemaster": "plasma",
	"astronaut": "energy", "lightsmith": "energy", "saucer": "energy",
	"chemist": "vial", "brewer": "vial", "herbalist": "dart",
	"sage": "magic",
	"sapper": "shell", "grenadier": "shell", "demolisher": "shell",
	"walker": "bullet", "aegis": "bullet", "thunderer": "shell",
	"wolf": "bite", "hound": "bite", "fox": "bite", "croc": "bite", "spearjaw": "bite", "sand_serpent": "bite",
	"bear": "claw", "polar_bear": "claw", "rot_panda": "claw", "pack_alpha": "claw",
	"rhino": "gore", "razorback": "gore", "buffalo": "gore",
	"mammoth": "stomp", "war_elephant": "stomp", "tyrant_bison": "stomp", "titan": "stomp",
	"toad": "bile", "hippo": "bile", "lobster": "bile",
	"quillback": "spine", "spinehunter": "spine", "wildquill": "spine",
	"snapper": "spit", "stinkback": "spit",
	"bat": "glaive", "night_owl": "glaive", "crow": "glaive", "eagle": "talon",
	"glue": "glue",
	"thornblade": "thorn", "ironthorn": "thorn", "bloodthorn": "thorn", "nightshade": "thorn",
	"bramble": "dart", "swift_bramble": "dart", "longthorn": "spike",
	"bulb": "seed", "sun_bulb": "seed", "stone_bulb": "seed", "heartwood": "seed", "deeproot": "seed", "bloomwood": "seed",
	"ironbark": "splinter", "splinterbark": "splinter", "burlbark": "splinter",
	"sporecaller": "pod", "puffcap": "pod", "blightcap": "pod",
	"pollen_mother": "pollen", "elder_bloom": "petal",
	"hatchling": "bite", "creeperling": "bite",
	"nurse": "heal", "bloom_nurse": "heal", "swift_nurse": "heal",
}
## Burrowed crocs shoot instead of biting.
const SHOT_FAMILY := {"croc": "spine", "spearjaw": "spike", "sand_serpent": "sand"}
## Bolt colours: [core, glow].
const BOLT := {
	"energy": [Color("e9fdff"), Color("38d6f0")], "plasma": [Color("fff3c4"), Color("ff8a3d")],
	"electric": [Color("fffde0"), Color("7cc8ff")], "magic": [Color("fbefff"), Color("b57cf0")],
	"lightsmith": [Color("fff0fb"), Color("f08ad8")], "saucer": [Color("efffe9"), Color("6ee06a")],
	"pollen": [Color("fffbe0"), Color("f5c84c")], "petal": [Color("fff0fb"), Color("f08ad8")],
}

var v: Node2D # the squad view: sim, px(), anim, _unit_drawn(), _shake
var view := Rect2(-1e6, -1e6, 2e6, 2e6) # board pixels on screen, padded; nothing spawns outside it
var parts: Array = [] # {k, p, v, t, life, s, g, drag, seed, col, rot, spin}
var swarm: RefCounted # RustSwarm, if the library has the particles; then `parts` is empty
var fxs: Array = [] # timed shapes: {k, p, t, life, seed, ...}
var marks: Array = [] # ground marks: {k, p, r, t, life, seed}
var _time := 0.0
var _tips := {} # kind -> weapon point from the sprite's centre, facing right
var _fuse := {} # zone key -> the fuse it started with


func clear() -> void:
	parts.clear()
	if swarm != null:
		swarm.clear()
	fxs.clear()
	marks.clear()
	_fuse.clear()


static var worn := {} # kind -> its family in the army on screen (view/looks/armies.gd)
static var lights := {} # healer -> the colour of its light there, a row of the dust sheet


## The light a healer gives.
static func heal_tone(kind: String) -> Color:
	return {"gold": HOLY, "cyan": COOL}.get(lights.get(kind, "gold" if kind == "angel" else ""), HEAL)


static func family(kind: String) -> String:
	if worn.has(kind):
		return worn[kind]
	if FAMILY.has(kind):
		return FAMILY[kind]
	var b := D.base_of(kind)
	if FAMILY.has(b):
		return FAMILY[b]
	if not D.UNITS.has(kind):
		return "bullet"
	var s: Dictionary = D.stats(kind)
	var plant: bool = s.get("pack", "") == "plants"
	match s.get("role", "melee"):
		"cone":
			return "spore" if plant else "fire"
		"heal":
			return "heal"
		"lob":
			return "pod" if plant else ("bile" if s.get("pack", "") == "beasts" else "bomb")
		"ranged":
			return "dart" if plant else "bullet"
	return "claw" if s.get("pack", "") != "humans" else "blade"


static func shot_family(kind: String) -> String:
	return SHOT_FAMILY.get(kind, family(kind))


# --- where the weapon is ---

## The weapon point of a kind's sprite, from its centre, facing right: the front-most coloured
## pixel above its feet (the barrel, nozzle, bow, snout), read once from the art.
func tip(kind: String) -> Vector2:
	if _tips.has(kind):
		return _tips[kind]
	var off := Vector2(TILE * 0.3, -TILE * 0.05)
	var t := Sprites.frame_tex(kind, Sprites.ATK)
	if t is CanvasTexture and (t as CanvasTexture).diffuse_texture != null:
		var img: Image = (t as CanvasTexture).diffuse_texture.get_image()
		var w := img.get_width()
		var h := img.get_height()
		if kind == "lightning" or kind == "hive":
			# The coil's (and the keep's) top.
			for y in h:
				var xs: Array = []
				for x in w:
					if _solid(img.get_pixel(x, y)):
						xs.append(x)
				if not xs.is_empty():
					off = (Vector2((xs[0] + xs[-1]) / 2.0 + 0.5, y + 1.0) - Vector2(w, h) / 2.0) * T
					break
		else:
			for x in range(w - 1, -1, -1):
				var sum := 0.0
				var n := 0
				for y in int(h * 0.8):
					if _solid(img.get_pixel(x, y)):
						sum += y
						n += 1
				if n > 0:
					off = (Vector2(x + 1.0, sum / n + 0.5) - Vector2(w, h) / 2.0) * T
					break
	_tips[kind] = off
	return off


static func _solid(c: Color) -> bool:
	return c.a > 0.5 and not (c.r < 0.15 and c.g < 0.12 and c.b < 0.2)


static func _mirror(face: float) -> float:
	return -1.0 if cos(face) < -0.2 else 1.0


## Where a unit's weapon is on screen this frame, in board pixels.
func unit_tip(u: Dictionary) -> Vector2:
	var c: Vector2 = v.px(v._unit_drawn(u))
	var o := tip(u.kind)
	o.x *= _mirror(u.face)
	var ready := 0.0
	if u.wind > 0.0:
		ready = u.wind / D.WINDUP.get(v.sim.ustats(u).role, 0.1)
	return c + o + v.anim.pose(u.id, u.face, ready, TILE).off


func _turret_tip(kind: String, pos: Vector2, aim: float) -> Vector2:
	var o := tip(kind) * (0.78 if kind == "hive" else 1.0)
	o.x *= _mirror(aim)
	return v.px(pos) + o


func _seen(p: Vector2) -> bool:
	return view.has_point(p)


## A frame's work took so many microseconds: where that is too long for a smooth picture there are fewer particles, down to FEW, and more
## again once there is time.
static func fit(took: int) -> void:
	most = clampi(int(most * (0.94 if took > FRAME * 1.15 else 1.02 if took < FRAME * 0.85 else 1.0)), FEW, CAP)


func _room() -> float:
	# Share of the particle budget left: emitters thin out as it fills.
	return clampf(1.0 - float(parts.size() if swarm == null else swarm.many()) / most, 0.0, 1.0) * 1.4


# --- events ---

## Called for each sim event after anim has seen it. Returns true when the event's look is fully
## handled here, so the view skips its generic effect.
func event(e: Dictionary) -> bool:
	match e.type:
		"shoot":
			_shoot(e)
			return true
		"strike":
			_strike(e)
			return true
		"hit":
			return _hit(e)
		"boom":
			return _boom(e)
		"laser":
			var a := _turret_tip("laser", e.pos, (e.to - e.pos).angle())
			fxs.append({"k": "laser", "p": a, "b": v.px(e.to), "t": 0.0, "life": 0.32, "seed": randi()})
			_flash(a, (e.to - e.pos).angle(), Color("ff6b8a"), 1.2)
			return true
		"zap":
			var a := _turret_tip("lightning", e.pos, (e.to - e.pos).angle())
			v.fx.discharge(a, Color("7cc8ff"))
			v.fx.zap(a, v.px(e.to), [], Color("7cc8ff"))
			for i in 5:
				_part("spark", v.px(e.to), Vector2.from_angle(randf() * TAU) * randf_range(90, 200), 0.25, {"col": Color("e9f6ff"), "col2": Color("7cc8ff"), "drag": 4.0})
			v._shake = maxf(v._shake, 1.5)
			return true
		"cast":
			_cast(e)
	return false


func _shoot(e: Dictionary) -> void:
	var fam := shot_family(e.kind)
	var u: Dictionary = v.sim.find(e.get("id", -1)) if not (D.TURRETS.has(e.kind) or e.kind == "hive") else {}
	var at: Vector2
	if not u.is_empty() and u.has("face"):
		at = unit_tip(u)
	else:
		at = _turret_tip(e.kind, e.pos, e.dir)
	if not _seen(at):
		return
	var dir: float = e.dir
	match fam:
		"arrow":
			fxs.append({"k": "twang", "p": at - Vector2(_mirror(dir) * T, 0), "t": 0.0, "life": 0.18, "seed": 0})
			_part("dot", at, Vector2.from_angle(dir) * 60.0, 0.1, {"col": Color(1, 1, 1, 0.8), "s": 1})
		"bullet":
			_flash(at, dir, Color("ffd166"), 1.0)
			_puff(at, dir, 2, 2.0)
			_part("casing", at - Vector2.from_angle(dir) * T * 2, Vector2(-_mirror(dir) * randf_range(40, 70), randf_range(-110, -80)), 0.45, {"col": Color("f5c84c"), "g": 520.0, "drag": 1.0})
		"shell":
			var heavy: bool = u.get("moded", false) or e.kind == "mortar"
			_flash(at, dir if not heavy else -PI / 2.0 + 0.4 * _mirror(dir), Color("ffb347"), 1.7 if heavy else 1.4)
			_puff(at, dir, 5 if heavy else 3, 3.0)
			v._shake = maxf(v._shake, 2.5 if heavy else 1.0)
		"energy", "plasma", "electric", "magic", "pollen", "petal":
			var c: Array = _bolt_cols(e.kind, fam)
			fxs.append({"k": "glow", "p": at, "t": 0.0, "life": 0.16, "seed": randi(), "col": c[1], "col2": c[0]})
			for i in 3:
				_part("spark", at, Vector2.from_angle(dir + randf_range(-0.7, 0.7)) * randf_range(60, 140), 0.16, {"col": c[0], "col2": c[1], "drag": 5.0})
		"spine", "spike", "sand":
			_puff(at, dir, 2, 1.5, DUST)
		"spit", "bile":
			for i in 3:
				_part("drop", at, Vector2.from_angle(dir + randf_range(-0.5, 0.5)) * randf_range(40, 90), 0.3, {"col": _goo(e.kind), "g": 300.0, "drag": 2.0, "s": 1})
		"splinter":
			_puff(at, dir, 2, 2.0, DUST)
			_part("chip", at, Vector2.from_angle(dir + randf_range(-0.6, 0.6)) * 90.0, 0.3, {"col": Color("9a6440"), "g": 300.0})
		"bomb", "grenade", "dynamite", "vial", "dart", "glaive", "talon", "glue", "seed", "pod":
			_part("dot", at, Vector2.from_angle(dir) * 50.0, 0.12, {"col": Color(1, 1, 1, 0.6), "s": 1})


func _strike(e: Dictionary) -> void:
	var at: Vector2 = v.px(e.pos)
	if not _seen(at):
		return
	var u: Dictionary = v.sim.find(e.id)
	var big: float = 1.3 if u.get("champion", false) else 1.0
	var dir: float = e.dir
	var col: Color = v._col(e.kind)
	match family(e.kind):
		"blade":
			fxs.append({"k": "cut", "p": at, "t": 0.0, "life": 0.2, "seed": randi(), "rot": dir, "s": 1.0 * big, "col": Color.WHITE})
			_sparks(at, dir, STEEL, 4)
		"axe":
			fxs.append({"k": "cut", "p": at, "t": 0.0, "life": 0.24, "seed": randi(), "rot": dir, "s": 1.4 * big, "col": Color("ffe4d0")})
			_sparks(at, dir, STEEL, 5)
			for i in 3:
				_part("chip", at, Vector2.from_angle(dir + randf_range(-1.0, 1.0)) * randf_range(70, 140), 0.4, {"col": Color("7e3a2a"), "g": 420.0, "drag": 2.0})
		"thorn":
			fxs.append({"k": "cut", "p": at, "t": 0.0, "life": 0.22, "seed": randi(), "rot": dir, "s": 1.15 * big, "col": Color("c8f5a0")})
			for i in 3:
				_part("leaf", at, Vector2.from_angle(dir + randf_range(-1.2, 1.2)) * randf_range(50, 110) + Vector2(0, -40), randf_range(0.4, 0.6), {"col": Color("62c46a") if i % 2 == 0 else Color("2e6e3c"), "g": 120.0, "drag": 3.0, "spin": randf_range(-8, 8)})
			_sparks(at, dir, Color("c8f5a0"), 3)
		"claw":
			fxs.append({"k": "rake", "p": at, "t": 0.0, "life": 0.26, "seed": randi(), "rot": dir, "s": big * (1.25 if e.kind == "pack_alpha" else 1.0)})
			_sparks(at, dir, Color("ffd0d0"), 3)
		"bite":
			fxs.append({"k": "jaws", "p": at, "t": 0.0, "life": 0.24, "seed": randi(), "rot": dir, "s": big})
			_sparks(at, dir, Color("ffe0e0"), 3)
		"gore":
			fxs.append({"k": "gore", "p": at, "t": 0.0, "life": 0.24, "seed": randi(), "rot": dir, "s": big})
			if not u.is_empty():
				_dust(v.px(u.pos) + Vector2(0, TILE * 0.35), dir + PI, 4)
		"stomp":
			var feet: Vector2 = at if u.is_empty() else v.px(u.pos).lerp(at, 0.55) + Vector2(0, TILE * 0.3)
			stomp(feet, TILE * (0.9 if e.kind != "titan" else 1.3) * big, 0.32)
			v._shake = maxf(v._shake, 2.5)
		"mech":
			fxs.append({"k": "clang", "p": at, "t": 0.0, "life": 0.16, "seed": randi(), "rot": dir})
			_sparks(at, dir, Color("ffcf7a"), 6)
			v._shake = maxf(v._shake, 1.0)
		_:
			v.fx.impact(at, dir, col, big)


func _hit(e: Dictionary) -> bool:
	var at: Vector2 = v.px(e.pos)
	if not _seen(at):
		return true
	var dir: float = e.dir
	match shot_family(e.kind):
		"arrow":
			fxs.append({"k": "tick", "p": at, "t": 0.0, "life": 0.12, "seed": 0, "rot": dir})
			for i in 2:
				_part("shaft", at, Vector2.from_angle(dir + PI + randf_range(-1.0, 1.0)) * randf_range(60, 120) + Vector2(0, -60), 0.5,
					{"col": WOOD, "g": 520.0, "drag": 1.5, "spin": randf_range(-18, 18), "s": 2})
			_part("chip", at, Vector2.from_angle(randf() * TAU) * 80.0, 0.3, {"col": Color("e8d5b0"), "g": 300.0})
		"bullet":
			_sparks(at, dir + PI, Color("ffd166"), 4)
			_puff(at, dir + PI, 1, 1.5)
		"shell":
			_sparks(at, dir + PI, Color("ffb347"), 6)
			_puff(at, dir + PI, 3, 2.5)
		"seed", "splinter":
			for i in (3 if shot_family(e.kind) == "seed" else 5):
				_part("chip", at, Vector2.from_angle(dir + PI + randf_range(-1.2, 1.2)) * randf_range(50, 120), 0.35, {"col": Color("9a6440") if i % 2 == 0 else Color("d9a05a"), "g": 400.0})
			_sparks(at, dir + PI, Color("f5e6c8"), 2)
		"pod":
			_spore_burst(at, TILE * 0.5, 6)
		"energy", "plasma", "electric", "magic", "pollen", "petal":
			var c: Array = _bolt_cols(e.kind, shot_family(e.kind))
			fxs.append({"k": "pop", "p": at, "t": 0.0, "life": 0.22, "seed": randi(), "col": c[1], "col2": c[0]})
			_sparks(at, dir + PI, c[1], 5)
			if shot_family(e.kind) == "electric":
				v.fx.static_arc(at, c[1])
		"spine", "spike":
			for i in (3 if shot_family(e.kind) == "spine" else 5):
				_part("chip", at, Vector2.from_angle(dir + PI + randf_range(-1.2, 1.2)) * randf_range(50, 120), 0.35, {"col": BONE, "g": 400.0})
			_sparks(at, dir + PI, Color.WHITE, 2)
		"sand":
			_spray(at, SAND, 8, 90.0)
		"spit", "vial", "bile":
			_spray(at, _goo(e.kind), 7, 100.0)
			fxs.append({"k": "pop", "p": at, "t": 0.0, "life": 0.2, "seed": randi(), "col": _goo(e.kind), "col2": Color.WHITE})
		"dart":
			_spray(at, Color("7bd88f"), 4, 70.0)
			for i in 2:
				_part("ice", at + Vector2(randf_range(-6, 6), randf_range(-8, 2)), Vector2(0, -20), 0.4, {"col": Color("e6f8ff")})
		"glaive":
			_sparks(at, dir + PI, STEEL, 5)
		"talon":
			_sparks(at, dir + PI, Color("fde68a"), 5)
		"glue":
			v.fx.impact(at, dir, Color("facc15"), 0.8)
			v.fx.ring(at, Color("facc15"), 4.0, 18.0, 0.3, 3.0)
		_:
			return false
	return true


func _boom(e: Dictionary) -> bool:
	var at: Vector2 = v.px(e.pos)
	var r: float = e.radius * TILE
	match e.kind:
		"hive":
			v.fx.explode(at, r * 0.8)
			v._shake = maxf(v._shake, 2.0)
			return true
		"volley":
			for i in 7:
				var p := at + Vector2.from_angle(randf() * TAU) * r * sqrt(randf()) * 0.85
				fxs.append({"k": "tick", "p": p, "t": 0.0, "life": 0.14, "seed": 0, "rot": PI / 2.0 + randf_range(-0.3, 0.3)})
				_part("shaft", p, Vector2(randf_range(-60, 60), -randf_range(60, 120)), 0.5, {"col": WOOD, "g": 520.0, "drag": 1.5, "spin": randf_range(-18, 18), "s": 2})
			_dust_ring(at, r, 10)
			return true
		"meteor":
			v.fx.explode(at, r * 1.1)
			stomp(at, r, 0.5)
			for i in 14:
				_part("ember", at, Vector2.from_angle(randf() * TAU) * randf_range(80, 260) + Vector2(0, -80), randf_range(0.5, 0.9), {"g": 260.0, "drag": 1.5})
			v._shake = maxf(v._shake, 9.0)
			return true
		"barrage":
			for i in 4:
				var p := at + Vector2.from_angle(i * TAU / 4.0 + randf() * 0.6) * r * randf_range(0.25, 0.6)
				v.fx.explode(p, r * 0.45)
			v.fx.explode(at, r * 0.6)
			v._shake = maxf(v._shake, 7.0)
			return true
	match shot_family(e.kind):
		"bile":
			_bile_splash(at, r)
			return true
		"spine", "spike":
			for i in 12:
				var a := i * TAU / 12.0 + randf_range(-0.15, 0.15)
				_part("spine", at, Vector2.from_angle(a) * randf_range(150, 230), 0.28, {"col": BONE, "drag": 3.0, "rot": a})
			_dust_ring(at, r, 6)
			return true
		"sand":
			_spray(at, SAND, 16, r * 3.0)
			_dust_ring(at, r, 10)
			v.fx.ring(at, SAND, 4.0, r, 0.3, 2.0)
			return true
		"pod":
			_spore_burst(at, r, 16)
			return true
		"splinter":
			for i in 10:
				_part("chip", at, Vector2.from_angle(randf() * TAU) * randf_range(80, 200) + Vector2(0, -60), randf_range(0.35, 0.55), {"col": Color("9a6440") if i % 2 == 0 else Color("d9a05a"), "g": 420.0})
			_dust_ring(at, r, 8)
			v.fx.ring(at, Color("d9a05a"), 4.0, r, 0.3, 2.0)
			return true
		"pollen", "petal":
			var c: Array = _bolt_cols(e.kind, shot_family(e.kind))
			v.fx.ring(at, c[1], 4.0, r, 0.35, 2.0)
			for i in 12:
				_part("leaf" if shot_family(e.kind) == "petal" else "dot", at, Vector2.from_angle(randf() * TAU) * randf_range(40, 120) * (r / TILE) + Vector2(0, -20), randf_range(0.5, 0.8), {"col": c[1] if i % 2 == 0 else c[0], "drag": 2.5, "g": 40.0, "s": 1, "spin": randf_range(-6, 6)})
			return true
		"talon":
			stomp(at, r, 0.3)
			for i in 6:
				_part("feather", at, Vector2.from_angle(randf() * TAU) * randf_range(40, 110) + Vector2(0, -40), randf_range(0.6, 0.9), {"col": Color("f4f0e8") if i % 2 == 0 else Color("9a6440"), "g": 60.0, "drag": 2.5, "spin": randf_range(-6, 6)})
			_sparks(at, PI / 2.0, Color("fde68a"), 6)
			return true
	return false


func _cast(e: Dictionary) -> void:
	match e.ability:
		"mend":
			var a: Dictionary = D.spell(D.stats(e.kind), e.ability)
			var r: float = a.get("radius", 3.0)
			var col := heal_tone(e.kind)
			for u: Dictionary in v.sim.units:
				if u.pos.distance_to(e.pos) <= r:
					for i in 2:
						_cross(v.px(v._unit_drawn(u)) + Vector2(randf_range(-10, 10), randf_range(-12, 4)), col, randf() * 0.2)
			v.fx.add("dots", v.px(e.pos), 0.6, {"col": col, "n": 14, "reach": r * TILE, "r": 2.0})
		"quake":
			var r: float = D.spell(D.stats(e.kind), e.ability).get("radius", 2.5) * TILE
			stomp(v.px(e.pos) + Vector2(0, TILE * 0.3), r, 0.55)


# --- recipes ---

func _part(k: String, p: Vector2, vel: Vector2, life: float, o := {}) -> void:
	if swarm != null and swarm.add(k, p, vel, life, o) or parts.size() >= most:
		return
	parts.append({"k": k, "p": p, "v": vel, "t": 0.0, "life": life, "s": int(o.get("s", 1)), "g": float(o.get("g", 0.0)),
		"drag": float(o.get("drag", 2.0)), "seed": randi() % 997, "col": o.get("col", Color.WHITE), "col2": o.get("col2", o.get("col", Color.WHITE)),
		"rot": float(o.get("rot", randf() * TAU)), "spin": float(o.get("spin", 0.0)), "delay": float(o.get("delay", 0.0)), "max": float(o.get("max", 3.0))})


func _flash(p: Vector2, dir: float, col: Color, k: float) -> void:
	fxs.append({"k": "flash", "p": p, "t": 0.0, "life": 0.09 + 0.03 * k, "seed": randi(), "rot": dir, "col": col, "s": k})


func _puff(p: Vector2, dir: float, n: int, s: float, col := Color(0.72, 0.7, 0.68, 0.7)) -> void:
	for i in n:
		_part("smoke", p, Vector2.from_angle(dir + randf_range(-0.6, 0.6)) * randf_range(20, 50) + Vector2(0, -15), randf_range(0.4, 0.7), {"col": col, "s": int(s), "drag": 3.0, "g": -20.0})


func _sparks(p: Vector2, dir: float, col: Color, n: int) -> void:
	for i in n:
		_part("spark", p, Vector2.from_angle(dir + randf_range(-1.1, 1.1)) * randf_range(90, 200), randf_range(0.12, 0.22), {"col": Color.WHITE, "col2": col, "drag": 5.0})


func _spray(p: Vector2, col: Color, n: int, speed: float) -> void:
	for i in n:
		_part("drop", p, Vector2.from_angle(randf() * TAU) * randf_range(0.4, 1.0) * speed + Vector2(0, -50), randf_range(0.3, 0.5), {"col": col, "g": 420.0, "drag": 1.5, "s": 1 + int(i % 3 == 0)})


func _dust(p: Vector2, dir: float, n: int) -> void:
	for i in n:
		_part("smoke", p, Vector2.from_angle(dir + randf_range(-0.8, 0.8)) * randf_range(40, 90), randf_range(0.3, 0.5), {"col": DUST, "s": 2, "drag": 5.0, "g": -30.0})


func _dust_ring(p: Vector2, r: float, n: int) -> void:
	for i in n:
		var a := i * TAU / n + randf_range(-0.2, 0.2)
		_part("smoke", p + Vector2.from_angle(a) * r * 0.5, Vector2.from_angle(a) * r * 1.6 + Vector2(0, -10), randf_range(0.35, 0.55), {"col": DUST, "s": 2, "drag": 4.0})


func _cross(p: Vector2, col: Color, delay := 0.0) -> void:
	_part("cross", p, Vector2(randf_range(-6, 6), -randf_range(28, 40)), randf_range(0.7, 0.9), {"col": col, "drag": 0.8, "delay": delay})


## A ground stomp: a flat shockwave, cracks that stay a moment, dust thrown out and grit.
func stomp(p: Vector2, r: float, life: float) -> void:
	fxs.append({"k": "quake", "p": p, "t": 0.0, "life": life, "seed": randi(), "s": r})
	marks.append({"k": "cracks", "p": p, "r": r * 0.7, "t": 0.0, "life": 1.6, "seed": randi()})
	_dust_ring(p, r * 0.8, 10)
	for i in 6:
		_part("chip", p, Vector2.from_angle(randf() * TAU) * randf_range(60, 150) + Vector2(0, -120), 0.5, {"col": Color("8a7f72"), "g": 520.0})


## A spore pod bursting into a cloud that billows out and drifts up.
func _spore_burst(p: Vector2, r: float, n: int) -> void:
	for i in n:
		var a := randf() * TAU
		_part("spore", p + Vector2.from_angle(a) * r * 0.2, Vector2.from_angle(a) * r * randf_range(1.5, 3.0) + Vector2(0, -20), randf_range(0.6, 0.9), {"drag": 3.0, "g": -15.0, "max": 4.0})
	v.fx.ring(p, Color("a6d65a"), 4.0, r, 0.35, 2.0)


func _bile_splash(p: Vector2, r: float) -> void:
	v.fx.ring(p, BILE, 4.0, r, 0.3, 2.0)
	_spray(p, BILE, 14, r * 3.2)
	for i in 4:
		_part("drop", p, Vector2.from_angle(randf() * TAU) * r * 1.5 + Vector2(0, -90), 0.5, {"col": BILE_DARK, "g": 380.0, "s": 2})
	marks.append({"k": "puddle", "p": p, "r": r * 0.6, "t": 0.0, "life": 2.5, "seed": randi()})


func _goo(kind: String) -> Color:
	match shot_family(kind):
		"vial":
			return Color("b4f06a")
		"spit":
			if D.base_of(kind) == "nest":
				return Color("d4e157")
			return Color("c9d86a") if kind == "stinkback" else Color("8ccf96")
	return BILE


func _bolt_cols(kind: String, fam: String) -> Array:
	return BOLT.get(kind, BOLT.get(fam, BOLT.energy))


# --- continuous: streams, heals, zones ---

func tick(dt: float) -> void:
	_time += dt
	var sim = v.sim
	var room := _room()
	for u: Dictionary in sim.units:
		if not u.firing:
			continue
		var s: Dictionary = sim.ustats(u)
		if s.role == "cone":
			var at := unit_tip(u)
			if _seen(at):
				_stream(at, v.px(u.pos), u.aim, s.range, family(u.kind), dt * room, u.air)
				var foe: Dictionary = sim.find(u.target)
				if not foe.is_empty() and foe.has("slow"):
					_burn(v.px(foe.pos), family(u.kind), dt)
		elif s.role == "heal":
			var to: Dictionary = sim.find(u.target)
			if not to.is_empty() and to.has("face") and randf() < 5.0 * dt:
				_cross(v.px(v._unit_drawn(to)) + Vector2(randf_range(-9, 9), randf_range(-10, 4)), heal_tone(u.kind))
	for t: Dictionary in sim.turrets:
		if t.firing and t.kind == "flame":
			var at := _turret_tip("flame", t.pos, t.aim)
			if _seen(at):
				_stream(at, v.px(t.pos), t.aim, D.TURRETS.flame.range, "fire", dt * room, false)
	# Shells and globs leave a trail; the meteor and rockets of a zone streak in.
	for s: Dictionary in sim.shots:
		var fam := shot_family(s.kind)
		if fam in ["shell", "bomb", "dynamite", "grenade"] and randf() < (40.0 if s.lob else 25.0) * dt * room:
			var q := shot_pos(s)
			if _seen(q[0]):
				_part("smoke", q[0], Vector2(0, -12), 0.4, {"col": Color(0.7, 0.68, 0.66, 0.55), "s": 1, "drag": 1.0})
				if fam in ["bomb", "dynamite"]:
					_part("ember", q[0] - q[1] * T * 2, Vector2.from_angle(randf() * TAU) * 40.0, 0.2, {"g": 100.0})
		elif fam in ["magic", "energy", "plasma", "pollen", "petal"] and randf() < 30.0 * dt * room:
			var q := shot_pos(s)
			var c: Array = _bolt_cols(s.kind, fam)
			_part("dot", q[0], -q[1] * 20.0, 0.18, {"col": c[1], "s": 1})
		elif fam in ["bile", "spit", "vial", "pod"] and randf() < 14.0 * dt * room:
			var q := shot_pos(s)
			_part("drop", q[0], Vector2(0, 20), 0.25, {"col": _goo(s.kind), "g": 300.0})
	for z: Dictionary in sim.zones:
		var c: Vector2 = v.px(z.pos)
		if not _seen(c):
			continue
		match z.kind:
			"napalm":
				var r: float = z.radius * TILE
				if randf() < r / TILE * 22.0 * dt * room:
					var p := c + Vector2.from_angle(randf() * TAU) * r * sqrt(randf()) * 0.9
					_part("fire", p, Vector2(randf_range(-8, 8), -randf_range(30, 55)), randf_range(0.35, 0.55), {"drag": 1.0, "max": 3.0})
			"meteor":
				var k := _zone_k(z)
				var rock := _meteor_at(c, k)
				for i in 2:
					_part("fire", rock + Vector2(randf_range(-4, 4), randf_range(-4, 4)), Vector2(-80, -160) * randf_range(0.3, 0.6), randf_range(0.25, 0.4), {"drag": 2.0, "max": 4.0})
			"barrage":
				var k := _zone_k(z)
				for i in 5:
					var p := _rocket_at(c, z.radius * TILE, k, i)
					if randf() < 20.0 * dt * room:
						_part("smoke", p - Vector2(0, 6), Vector2(randf_range(-6, 6), -10), 0.45, {"col": Color(0.75, 0.73, 0.7, 0.6), "s": 1, "drag": 1.0})
			"charge":
				if randf() < 14.0 * dt:
					_part("ember", c + Vector2(4, -10), Vector2.from_angle(-PI / 2.0 + randf_range(-1.0, 1.0)) * 50.0, 0.25, {"g": 160.0})
	# Shrines mend whoever stands hurt beside them.
	if randf() < 6.0 * dt:
		for u: Dictionary in sim.units:
			if u.hp >= u.max_hp or u.room < 0 or u.room >= sim.rooms.size():
				continue
			for at: Vector2 in sim.rooms[u.room].get("shrines", []):
				if u.pos.distance_to(at) <= D.FEATURES.shrine.radius and randf() < 0.35:
					var p: Vector2 = v.px(v._unit_drawn(u))
					if _seen(p):
						_cross(p + Vector2(randf_range(-8, 8), randf_range(-8, 4)), HEAL)
						_part("mote", v.px(at) + Vector2(0, -8), (p - v.px(at) - Vector2(0, -8)) * 2.2, 0.45, {"col": HEAL_HI, "drag": 0.0})
	if sim.zones.is_empty():
		_fuse.clear()
	_advance(dt)


## A stream of fire (or frost, or spores) from the nozzle at `at` over the ground cone that starts
## at `ground` and reaches `reach` tiles along `aim`: each puff tumbles out, swells, cools and
## turns to smoke at the far end.
func _stream(at: Vector2, ground: Vector2, aim: float, reach: float, fam: String, budget: float, air: bool) -> void:
	var big := reach >= 3.0 or air
	var rate := minf(240.0, 42.0 * reach) if fam == "fire" else minf(160.0, 26.0 * reach)
	var n := int(rate * budget) + int(randf() < fmod(rate * budget, 1.0))
	for i in n:
		var spread := randf_range(-0.42, 0.42)
		var end := ground + Vector2.from_angle(aim + spread) * reach * TILE * randf_range(0.6, 1.02)
		end.y -= TILE * 0.2 if not air else 0.0
		var life := randf_range(0.3, 0.42) if fam == "fire" else randf_range(0.4, 0.6)
		var drag := 2.6
		var vel := (end - at) * drag / (1.0 - exp(-drag * life))
		var start := at + Vector2(randf_range(-1, 1), randf_range(-1, 1)) * T * 0.5
		match fam:
			"fire":
				_part("fire", start, vel, life, {"drag": drag, "g": -50.0, "max": 5.0 if big else 4.0})
				if randf() < 0.12:
					_part("ember", start, vel * randf_range(0.7, 1.1) + Vector2(0, -40), randf_range(0.35, 0.6), {"drag": 2.0, "g": 120.0})
			"frost":
				_part("mist", start, vel, life, {"drag": drag, "g": -10.0, "col": ICE[0], "max": 3.0})
				if randf() < 0.3:
					_part("ice", start, vel * randf_range(0.8, 1.05), life * 0.9, {"drag": drag, "col": Color.WHITE})
			_:
				_part("spore", start, vel, life, {"drag": drag, "g": -15.0, "max": 3.0})


## Licks of flame (or frost crystals) on the bug the stream is on.
func _burn(p: Vector2, fam: String, dt: float) -> void:
	if not _seen(p):
		return
	if fam == "fire" and randf() < 16.0 * dt:
		_part("lick", p + Vector2(randf_range(-9, 9), randf_range(-6, 8)), Vector2(randf_range(-8, 8), -randf_range(40, 70)), randf_range(0.22, 0.32), {"drag": 1.0})
	elif fam == "frost" and randf() < 7.0 * dt:
		_part("crystal", p + Vector2(randf_range(-10, 10), randf_range(-10, 6)), Vector2.ZERO, 0.5, {"col": Color("bfe8ff")})
	elif fam == "spore" and randf() < 7.0 * dt:
		_part("spore", p + Vector2(randf_range(-8, 8), randf_range(-8, 6)), Vector2(0, -20), 0.5, {"max": 2.0})


func _zone_k(z: Dictionary) -> float:
	var key := "%s:%.2f:%.2f" % [z.kind, z.pos.x, z.pos.y]
	_fuse[key] = maxf(_fuse.get(key, 0.0), z.t)
	return clampf(1.0 - (z.t + v.lag) / maxf(0.01, _fuse[key]), 0.0, 1.0)


func _meteor_at(c: Vector2, k: float) -> Vector2:
	return c + Vector2(-1.0, -2.6) * TILE * 2.6 * (1.0 - k)


func _rocket_at(c: Vector2, r: float, k: float, i: int) -> Vector2:
	var a := i * 2.4 + 0.7
	var spot := c + Vector2.from_angle(a) * r * (0.2 + 0.15 * (i % 3))
	var kk := clampf(k * 1.25 - i * 0.05, 0.0, 1.0)
	return spot + Vector2(-0.4, -1.0) * TILE * 4.0 * (1.0 - kk)


func _advance(dt: float) -> void:
	if swarm != null:
		swarm.limit(most)
		swarm.advance(dt)
	# There are up to 1200 of these a side, so each is looked up as little as can be.
	var left: Array = []
	for q: Dictionary in parts:
		if q.delay > 0.0:
			q.delay -= dt
			left.append(q)
			continue
		var t: float = q.t + dt
		if t >= q.life:
			continue
		q.t = t
		var vel: Vector2 = q.v
		vel.y += q.g * dt
		vel *= exp(-q.drag * dt)
		q.v = vel
		q.p += vel * dt
		var spin: float = q.spin
		if spin != 0.0:
			q.rot += spin * dt
		if q.k in DRIFTS:
			q.p += Vector2(sin(t * 31.0 + q.seed), cos(t * 27.0 + q.seed * 1.7)) * 55.0 * dt
		left.append(q)
	parts = left
	for e: Dictionary in fxs:
		e.t += dt
	fxs = fxs.filter(func(e: Dictionary) -> bool: return e.t < e.life)
	for m: Dictionary in marks:
		m.t += dt
	marks = marks.filter(func(m: Dictionary) -> bool: return m.t < m.life)


# --- drawing ---

func draw_shots(ci: CanvasItem) -> void:
	var at := _shots_at()
	for i in at.size():
		draw_shot(ci, v.sim.shots[i], at[i])


var _placed: Array = [] # shot_pos() of every shot, for as long as _placed_at says
var _placed_at := []


## shot_pos() of all shots, worked out once a frame.
func _shots_at() -> Array:
	var now := [_time, v.lag, v.sim.tick, v.sim.shots.size()]
	if now != _placed_at:
		_placed_at = now
		_placed = v.sim.shots.map(shot_pos)
	return _placed


## Where a shot is drawn: [point, heading]. It leaves the weapon and rides an arc when lobbed
## (arrows a slight one), landing where the sim lands it.
func shot_pos(s: Dictionary) -> Array:
	var from: Vector2 = v.px(s.from)
	var to: Vector2 = v.px(s.to)
	var d := to - from
	var start := from
	if D.TURRETS.has(s.kind) or s.kind == "hive":
		start = _turret_tip(s.kind, s.from, d.angle())
	else:
		var o := tip(s.kind)
		o.x *= _mirror(d.angle())
		start += o
		if D.UNITS.has(s.kind) and D.stats(s.kind).get("air", false):
			start.y -= LIFT * T
	var k := clampf((s.t - v.lag) / s.flight, 0.0, 1.0)
	var span := start.distance_to(to)
	var h := 0.0
	if s.lob:
		h = maxf(TILE * 1.2, span * 0.45)
	elif shot_family(s.kind) in ["arrow", "vial", "grenade", "bomb", "dynamite", "seed"]:
		h = span * (0.08 if shot_family(s.kind) == "arrow" else 0.18)
	var p := start.lerp(to, k)
	p.y -= sin(PI * k) * h
	var tangent := (to - start) + Vector2(0, -cos(PI * k) * PI * h)
	return [p, tangent.normalized() if tangent.length() > 0.01 else Vector2.RIGHT, start.lerp(to, k) + Vector2(0, h * 0.0), h * sin(PI * k)]


func draw_shot(ci: CanvasItem, s: Dictionary, q: Array) -> void:
	var p := Pix.snap(q[0])
	if not view.has_point(p):
		return
	var dir: Vector2 = q[1]
	var fam := shot_family(s.kind)
	if q[3] > TILE * 0.3:
		# Its shadow on the ground under it, smaller the higher it is.
		var ground: Vector2 = q[2] + Vector2(0, TILE * 0.3)
		var hk: float = clampf(q[3] / (TILE * 3.0), 0.0, 1.0)
		Pix.oval(ci, ground, T * (2.5 - hk), T * (1.2 - hk * 0.4), Color(0, 0, 0, 0.28 - hk * 0.1), true)
	var side := dir.orthogonal()
	match fam:
		"arrow":
			var long := 7.0 if s.kind == "marksman" else 5.0
			var tail := p - dir * long * T
			Pix.line(ci, tail + Vector2(0, T), p + Vector2(0, T), Color(0, 0, 0, 0.18))
			Pix.line(ci, tail, p - dir * T, WOOD)
			Pix.line(ci, p - dir * T * 1.5, p, STEEL)
			Pix.dot(ci, p, 1, Color.WHITE)
			var fl: Color = v._col(s.kind).lightened(0.2)
			Pix.dot(ci, tail + side * T, 1, fl)
			Pix.dot(ci, tail - side * T, 1, fl)
		"bullet":
			Pix.line(ci, p - dir * T * 6.0, p - dir * T * 3.0, Color(1.0, 0.82, 0.4, 0.45))
			Pix.line(ci, p - dir * T * 3.0, p, Color("ffd166"))
			Pix.dot(ci, p, 1, Color.WHITE)
		"shell":
			if not s.lob:
				Pix.line(ci, p - dir * T * 7.0, p - dir * T * 2.0, Color(1.0, 0.6, 0.25, 0.5))
			Pix.dot(ci, p, 3 if s.lob else 2, INK)
			Pix.dot(ci, p + Vector2(-0.5, -0.5) * T, 1, Color("9aa3b5"))
			if not s.lob:
				Pix.dot(ci, p + dir * T, 1, Color("ffe07a"))
		"energy", "plasma", "magic":
			var c: Array = _bolt_cols(s.kind, fam)
			if fam == "magic":
				Pix.dot(ci, p, 3, Color(c[1], 0.85))
				Pix.dot(ci, p, 1, c[0])
				var tw := Vector2.from_angle(_time * 14.0) * T * 2.0
				Pix.dot(ci, p + tw, 1, c[0])
				Pix.dot(ci, p - tw, 1, c[0])
			else:
				Pix.line(ci, p - dir * T * 6.0, p - dir * T * 3.0, Color(c[1], 0.45))
				Pix.line(ci, p - dir * T * 4.0, p, c[1], 2)
				Pix.line(ci, p - dir * T * 3.0, p, c[0])
		"pollen", "petal":
			var c: Array = _bolt_cols(s.kind, fam)
			var big := 3 if s.kind == "elder_bloom" else 2
			Pix.dot(ci, p, big, c[1])
			Pix.dot(ci, p, 1, c[0])
			var tw := Vector2.from_angle(_time * 12.0) * T * (big + 0.5)
			Pix.dot(ci, p + tw, 1, c[1])
			Pix.dot(ci, p - tw, 1, c[1])
		"seed":
			Pix.dot(ci, p, 2, Color("5a3824"))
			Pix.dot(ci, p + Vector2(-0.5, -0.5) * T, 1, Color("d9a05a"))
		"splinter":
			var long := 8.0 if s.kind == "splinterbark" else 5.0
			Pix.line(ci, p - dir * T * long, p, Color("9a6440"), 2)
			Pix.line(ci, p - dir * T * long, p, Color("d9a05a"))
			Pix.dot(ci, p, 1, Color("f5e6c8"))
		"pod":
			var big := 4.0 if s.kind == "puffcap" else 3.0
			Pix.disc(ci, p, big * T * 0.6, Color("8a6a4a"), true)
			Pix.disc(ci, p + Vector2(0, -T * 0.5), big * T * 0.45, Color("c8a2d8") if s.kind == "blightcap" else Color("d9a05a"), true)
			Pix.dot(ci, p + Vector2(-1, -1) * T, 1, Color("f6ffd0"))
		"electric":
			var c: Array = _bolt_cols(s.kind, fam)
			var pts := PackedVector2Array()
			var sd := int(_time * 30.0)
			for i in 5:
				var j := (((sd + i * 7) % 5) - 2) * T * 0.6 if i > 0 and i < 4 else 0.0
				pts.append(p - dir * T * 2.0 * i + side * j)
			Pix.polyline(ci, pts, c[1])
			Pix.dot(ci, p, 2, c[0])
		"spine", "spike":
			if fam == "spike":
				Pix.line(ci, p - dir * T * 9.0, p, BONE, 1)
				Pix.line(ci, p - dir * T * 9.0, p - dir * T * 6.0, Color("8a6a4a"))
				Pix.dot(ci, p, 1, Color.WHITE)
			else:
				var k: float = minf(1.0, s.t / s.flight)
				for i in 3:
					var o: Vector2 = side * (i - 1) * T * (1.0 + 2.0 * k) - dir * T * absf(i - 1) * 2.0
					Pix.line(ci, p + o - dir * T * 3.0, p + o - dir * T, Color("6b4a32"))
					Pix.dot(ci, p + o, 1, BONE)
		"sand":
			var k: float = minf(1.0, s.t / s.flight)
			for i in 6:
				var o := side * (float(i % 3) - 1.0) * T * (1.0 + 3.0 * k) - dir * T * floorf(i / 3.0) * 3.0
				Pix.dot(ci, p + o, 1, SAND if i % 2 == 0 else Color("b8955a"))
		"spit":
			var g := _goo(s.kind)
			Pix.dot(ci, p - dir * T * 2.5, 1, Color(g, 0.6))
			Pix.dot(ci, p, 2, g)
			Pix.dot(ci, p + Vector2(-0.5, -0.5) * T, 1, Color.WHITE)
		"bile":
			var big: float = 4.0 if s.kind == "hippo" else (2.0 if s.kind == "lobster" else 3.0)
			Pix.disc(ci, p, big * T * 0.6, BILE_DARK, true)
			Pix.disc(ci, p + Vector2(-0.3, -0.3) * T, big * T * 0.45, BILE, true)
			Pix.dot(ci, p + Vector2(-1, -1) * T, 1, Color("e9ffd0"))
		"vial":
			var spin := _time * 18.0
			var a := Vector2.from_angle(spin) * T
			Pix.dot(ci, p, 2, Color("b4f06a"))
			Pix.dot(ci, p + a * 1.5, 1, Color("d9f6ff"))
			Pix.dot(ci, p - a * 1.5, 1, Color("8a5a32"))
		"dart":
			Pix.line(ci, p - dir * T * 4.0, p - dir * T, Color("3f8f4a"))
			Pix.dot(ci, p, 1, Color("b6f5a0"))
			Pix.dot(ci, p - dir * T * 2.0 + side * T, 1, Color("7bd88f"))
		"bomb":
			Pix.dot(ci, p, 3, INK)
			Pix.dot(ci, p + Vector2(-0.6, -0.6) * T, 1, Color("6b6f78"))
			Pix.dot(ci, p + Vector2(1, -2) * T, 1, Color("ffe07a") if int(_time * 20.0) % 2 == 0 else Color("f2702a"))
		"grenade":
			Pix.dot(ci, p, 2, Color("4b5a2a"))
			Pix.dot(ci, p + Vector2(-0.5, -0.5) * T, 1, Color("7f8f4a"))
			Pix.dot(ci, p + Vector2(0, -1.5) * T, 1, Color("aab6c6"))
		"dynamite":
			var a := Vector2.from_angle(_time * 14.0)
			Pix.line(ci, p - a * T * 1.5, p + a * T * 1.5, Color("d03a2a"), 2)
			Pix.dot(ci, p + a * T * 2.5, 1, Color("ffe07a") if int(_time * 20.0) % 2 == 0 else Color.WHITE)
		"glaive":
			var a := Vector2.from_angle(_time * 22.0) * T * 2.0
			var b := a.orthogonal()
			Pix.line(ci, p - a, p + a, STEEL)
			Pix.line(ci, p - b, p + b, Color("aab6c6"))
			Pix.dot(ci, p, 1, INK)
		"talon":
			Pix.line(ci, p - dir * T * 8.0, p - dir * T * 3.0, Color(1, 1, 1, 0.35))
			Pix.line(ci, p - dir * T * 3.0 + side * T * 2.0, p, Color("fde68a"))
			Pix.line(ci, p - dir * T * 3.0 - side * T * 2.0, p, Color("fde68a"))
			Pix.dot(ci, p, 1, Color.WHITE)
		"glue":
			Pix.disc(ci, p, 6.0, Color("facc15"))
			Pix.dot(ci, p - dir * 3.0, 1, Color("fde68a"))
		_:
			Pix.line(ci, p - dir * T * 4.0, p, Color(v._col(s.kind), 0.6))
			Pix.dot(ci, p, 1, Color.WHITE)


## Puddles and cracks, under the bodies.
func draw_ground(ci: CanvasItem) -> void:
	for m: Dictionary in marks:
		var fout: float = 1.0 - m.t / m.life
		var rng := RandomNumberGenerator.new()
		rng.seed = m.seed
		match m.k:
			"puddle":
				var col := Color(BILE_DARK, 0.45 * minf(1.0, fout * 2.0))
				Pix.oval(ci, m.p, m.r, m.r * 0.5, col)
				for i in 4:
					var o := Vector2(rng.randf_range(-1, 1) * m.r, rng.randf_range(-0.5, 0.5) * m.r * 0.6)
					Pix.dot(ci, m.p + o, 2, Color(BILE, 0.5 * fout))
			"cracks":
				var col := Color(0, 0, 0, 0.45 * minf(1.0, fout * 2.0))
				for i in 6:
					var a := i * TAU / 6.0 + rng.randf_range(-0.3, 0.3)
					var p0: Vector2 = m.p
					for j in 3:
						var p1: Vector2 = p0 + Vector2.from_angle(a + rng.randf_range(-0.5, 0.5)) * m.r * 0.35 * Vector2(1.0, 0.55)
						Pix.line(ci, p0, p1, col)
						p0 = p1


## Streams, heal beams, effects and particles over the bodies.
func draw(ci: CanvasItem) -> void:
	var sim = v.sim
	for u: Dictionary in sim.units:
		if u.firing and sim.ustats(u).role == "heal":
			var to: Dictionary = sim.find(u.target)
			if not to.is_empty() and to.has("face"):
				_heal_beam(ci, unit_tip(u), v.px(v._unit_drawn(to)), heal_tone(u.kind))
	for z: Dictionary in sim.zones:
		_zone_over(ci, z)
	for q: Dictionary in parts:
		if q.k == "smoke" and q.delay <= 0.0:
			_draw_part(ci, q)
	for q: Dictionary in parts:
		if q.k != "smoke" and q.delay <= 0.0:
			_draw_part(ci, q)
	for e: Dictionary in fxs:
		_draw_fx(ci, e)


func _heal_beam(ci: CanvasItem, a: Vector2, b: Vector2, col: Color) -> void:
	if not (view.has_point(a) or view.has_point(b)):
		return
	var flick := 0.75 + 0.25 * sin(_time * 25.0)
	Pix.line(ci, a, b, Color(col, 0.45 * flick), 3)
	Pix.line(ci, a, b, Color(col.lightened(0.55), 0.95 * flick))
	var d := b - a
	var n := d.orthogonal().normalized()
	for i in 3:
		var k := fmod(_time * 1.8 + i / 3.0, 1.0)
		var p := a + d * k + n * sin(k * PI * 2.0 + _time * 6.0) * T
		_plus(ci, p, col, Color.WHITE)
	Pix.dot(ci, b, 2, Color(col, 0.5 * flick))


func _plus(ci: CanvasItem, p: Vector2, col: Color, mid: Color) -> void:
	for o: Vector2 in [Vector2.ZERO, Vector2.LEFT, Vector2.RIGHT, Vector2.UP, Vector2.DOWN]:
		Pix.dot(ci, p + o * T, 1, mid if o == Vector2.ZERO else col)


## What falls on an aimed ability before it lands: arrows, a meteor, rockets, a lit charge.
func _zone_over(ci: CanvasItem, z: Dictionary) -> void:
	var c: Vector2 = v.px(z.pos)
	if not z.has("radius") or not view.has_point(c):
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
				var tipp := spot + Vector2(0.25, -1.0) * TILE * 3.0 * (1.0 - kk)
				var dir := Vector2(0.25, 1.0).normalized()
				Pix.dot(ci, spot, 1, Color(0, 0, 0, 0.25 * kk))
				Pix.line(ci, tipp - dir * T * 5.0, tipp - dir * T, WOOD)
				Pix.line(ci, tipp - dir * T * 1.5, tipp, STEEL)
				Pix.dot(ci, tipp - dir * T * 5.0, 1, Color("8fd67a"))
		"meteor":
			var rock := _meteor_at(c, k)
			var sz := 3.0 + 3.0 * k
			Pix.oval(ci, c, r * 0.3 * (0.4 + k), r * 0.15 * (0.4 + k), Color(0, 0, 0, 0.3 * k), true)
			Pix.disc(ci, rock, sz * T, Color("5a3824"), true)
			Pix.disc(ci, rock + Vector2(-1, -1) * T, (sz - 1.5) * T, Color("a8501e"), true)
			Pix.dot(ci, rock + Vector2(1, 1) * T, 2, Color("ffe07a"))
		"barrage":
			for i in 5:
				var p := _rocket_at(c, r, k, i)
				var dir := Vector2(0.4, 1.0).normalized()
				Pix.line(ci, p - dir * T * 5.0, p, Color("aab6c6"), 2)
				Pix.dot(ci, p, 1, Color("e0453f"))
				Pix.dot(ci, p - dir * T * 6.0, 2, Color("ffb347") if int(_time * 30.0 + i) % 2 == 0 else Color("ffe07a"))
		"charge":
			Pix.dot(ci, c, 4, INK)
			Pix.dot(ci, c + Vector2(-1, -1) * T, 1, Color("6b6f78"))
			var blink := int(_time * (6.0 + 20.0 * k)) % 2 == 0
			Pix.dot(ci, c + Vector2(2, -3) * T, 1, Color("ff4d3d") if blink else Color("ffe07a"))


func _fire_col(ramp: Array, k: float) -> Color:
	var f := clampf(k, 0.0, 0.999) * (ramp.size() - 1)
	var i := int(f)
	return (ramp[i] as Color).lerp(ramp[i + 1], f - i)


func _draw_part(ci: CanvasItem, q: Dictionary) -> void:
	var fin: float = q.t / q.life
	var fout := 1.0 - fin
	match q.k:
		"fire":
			var flick := 1 if (int(_time * 40.0) + q.seed) % 4 == 0 else 0
			var grow := minf(1.0, fin * 2.0)
			var n := maxi(1, roundi(1.0 + (q.max - 1.0) * grow) - flick)
			if n < 3:
				Pix.dot(ci, q.p, n, _fire_col(FIRE, fin))
			else:
				Pix.disc(ci, q.p, n * T * 0.5, _fire_col(FIRE, minf(0.99, fin + 0.16)), true)
				if fin < 0.7:
					Pix.disc(ci, q.p + Vector2(0, T * 0.5), (n - 2) * T * 0.5 + T * 0.4, _fire_col(FIRE, maxf(0.0, fin - 0.12)), true)
		"lick":
			var col := _fire_col(FIRE, 0.1 + fin * 0.6)
			Pix.dot(ci, q.p, 2 if fin < 0.5 else 1, col)
			Pix.dot(ci, q.p + Vector2(0, -T * 1.5), 1, _fire_col(FIRE, fin * 0.5))
		"ember":
			var col := Color("ffe07a") if (int(_time * 25.0) + q.seed) % 3 != 0 else Color("f2702a")
			Pix.dot(ci, q.p, 1, Color(col, minf(1.0, fout * 2.0)))
		"mist", "spore":
			var ramp: Array = ICE if q.k == "mist" else SPORE
			var n := maxi(1, roundi(1.0 + (q.max - 1.0) * minf(1.0, fin * 1.6)))
			Pix.dot(ci, q.p, n, _fire_col(ramp, fin))
		"ice":
			var col := Color(1, 1, 1, minf(1.0, fout * 2.0))
			Pix.dot(ci, q.p, 1, col)
			if fin < 0.6:
				Pix.dot(ci, q.p + Vector2(T, 0), 1, Color(0.6, 0.85, 1.0, col.a))
				Pix.dot(ci, q.p - Vector2(T, 0), 1, Color(0.6, 0.85, 1.0, col.a))
				Pix.dot(ci, q.p + Vector2(0, T), 1, Color(0.6, 0.85, 1.0, col.a))
				Pix.dot(ci, q.p - Vector2(0, T), 1, Color(0.6, 0.85, 1.0, col.a))
		"crystal":
			var a := minf(1.0, fout * 2.5)
			var s := 1 if fin < 0.2 else 2
			Pix.dot(ci, q.p, 1, Color(1, 1, 1, a))
			for d: Vector2 in [Vector2.LEFT, Vector2.RIGHT, Vector2.UP, Vector2.DOWN]:
				for j in range(1, s + 1):
					Pix.dot(ci, q.p + d * T * j, 1, Color(0.62, 0.86, 1.0, a))
			if s > 1:
				for d: Vector2 in [Vector2(1, 1), Vector2(-1, 1), Vector2(1, -1), Vector2(-1, -1)]:
					Pix.dot(ci, q.p + d * T, 1, Color(0.85, 0.95, 1.0, a * 0.8))
		"smoke":
			var n := maxi(1, roundi(q.s + fin * 2.0))
			Pix.dot(ci, q.p, n, Color(q.col, q.col.a * fout))
		"spark":
			Pix.line(ci, q.p - q.v * 0.03, q.p, q.col.lerp(q.col2, fin))
		"dot":
			Pix.dot(ci, q.p, q.s, Color(q.col, q.col.a * fout))
		"drop":
			Pix.dot(ci, q.p, q.s, Color(q.col, minf(1.0, fout * 2.0)))
		"chip", "casing":
			Pix.dot(ci, q.p, 1, Color(q.col, minf(1.0, fout * 2.5)))
		"shaft":
			var a := Vector2.from_angle(q.rot) * T * 1.5
			Pix.line(ci, q.p - a, q.p + a, Color(q.col, minf(1.0, fout * 2.5)))
		"spine":
			var a := Vector2.from_angle(q.rot)
			Pix.line(ci, q.p - a * T * 3.0, q.p - a * T, Color("6b4a32"))
			Pix.dot(ci, q.p, 1, q.col)
		"leaf":
			var a := Vector2.from_angle(q.rot) * T * 0.7
			Pix.dot(ci, q.p + a, 1, Color(q.col, minf(1.0, fout * 2.0)))
			Pix.dot(ci, q.p - a, 1, Color(q.col, minf(1.0, fout * 2.0)))
		"feather":
			var a := Vector2.from_angle(q.rot) * T
			Pix.line(ci, q.p - a, q.p + a, Color(q.col, minf(1.0, fout * 2.0)))
		"cross":
			var a := minf(1.0, fout * 2.0) * minf(1.0, fin * 8.0)
			_plus(ci, q.p, Color(q.col, a), Color(1, 1, 1, a))
		"mote":
			Pix.dot(ci, q.p, 1, Color(q.col, fout))


func _draw_fx(ci: CanvasItem, e: Dictionary) -> void:
	var fin: float = e.t / e.life
	var fout := 1.0 - fin
	match e.k:
		"flash":
			# A pixel star on the barrel: long ray forward, short ones aside, gone in a few frames.
			var d := Vector2.from_angle(e.rot)
			var n := d.orthogonal()
			var len: float = (4.0 if fin < 0.5 else 2.0) * e.s
			var col: Color = Color.WHITE if fin < 0.34 else e.col
			Pix.dot(ci, e.p + d * T, 2 if e.s > 1.2 else 1, Color.WHITE)
			Pix.line(ci, e.p, e.p + d * T * len, col, 2 if e.s > 1.2 and fin < 0.5 else 1)
			Pix.line(ci, e.p + d * T, e.p + d * T + n * T * len * 0.45, e.col)
			Pix.line(ci, e.p + d * T, e.p + d * T - n * T * len * 0.45, e.col)
			if fin < 0.5:
				Pix.line(ci, e.p + d * T, e.p + d * T * len * 0.7 + n * T * len * 0.4, Color(e.col, 0.8))
				Pix.line(ci, e.p + d * T, e.p + d * T * len * 0.7 - n * T * len * 0.4, Color(e.col, 0.8))
		"twang":
			# The bowstring snapping back: it shivers either side of the bow and settles.
			var off := sin(fin * PI * 6.0) * fout * 1.5
			var a: Vector2 = e.p + Vector2(off * T, -T * 3.0)
			var b: Vector2 = e.p + Vector2(off * T, T * 3.0)
			Pix.line(ci, a, b, Color(1, 1, 1, 0.9 * fout))
		"glow":
			var r := T * (1.0 + 2.5 * fin)
			Pix.ring(ci, e.p, r + T, Color(e.col, fout), 1, 1.0, true)
			Pix.dot(ci, e.p, 2 if fin < 0.5 else 1, e.col2)
		"pop":
			Pix.ring(ci, e.p, T * (1.5 + 4.0 * fin) + T, Color(e.col, fout), 1, 1.0, true)
			if fin < 0.4:
				Pix.dot(ci, e.p, 2, e.col2)
		"tick":
			# Where an arrow struck: a short bright dash along its flight.
			var d := Vector2.from_angle(e.rot)
			Pix.line(ci, e.p - d * T * 2.0, e.p + d * T * 1.0, Color(1, 1, 1, fout))
			Pix.dot(ci, e.p - d * T * 3.0, 1, Color(WOOD, fout))
		"cut":
			# One clean cut across the target, thick in the middle.
			var d := Vector2.from_angle(e.rot + 0.9)
			var l: float = TILE * 0.35 * e.s * minf(1.0, fin * 4.0)
			var a: Vector2 = e.p - d * TILE * 0.35 * e.s
			Pix.line(ci, a, a + d * l * 2.0, Color(e.col, fout), 2 if fin < 0.5 else 1)
			Pix.line(ci, a + d * l * 0.6, a + d * l * 1.4, Color(1, 0.35, 0.35, fout * 0.8))
		"rake":
			var d := Vector2.from_angle(e.rot + 0.8)
			var side := d.orthogonal()
			var grow := minf(1.0, fin * 4.0)
			for i in 3:
				var mid: Vector2 = e.p + side * (i - 1) * TILE * 0.16 * e.s
				var half: float = TILE * 0.32 * e.s * (1.0 - absf(i - 1) * 0.2)
				var a := mid - d * half
				var b := a + d * half * 2.0 * grow
				Pix.line(ci, a, b, Color(0.6, 0.05, 0.05, 0.9 * fout), 2)
				Pix.line(ci, a, b, Color(1, 0.95, 0.9, fout))
		"jaws":
			# Two rows of teeth snapping shut on the target.
			var d := Vector2.from_angle(e.rot)
			var n := d.orthogonal()
			var gap: float = TILE * 0.3 * e.s * (1.0 - minf(1.0, fin * 3.0))
			var w: float = TILE * 0.28 * e.s
			for sgn in [-1.0, 1.0]:
				var c: Vector2 = e.p + n * sgn * (gap + T)
				Pix.arc(ci, c + n * sgn * w * 0.6, w, (-n * sgn).angle() - 0.9, 1.8, Color(1, 1, 1, fout))
				for j in 3:
					var tt: Vector2 = c + d * (j - 1) * w * 0.55
					Pix.dot(ci, tt - n * sgn * T * 0.5, 1, Color(1, 1, 1, fout))
		"gore":
			var d := Vector2.from_angle(e.rot)
			var n := d.orthogonal()
			var k := minf(1.0, fin * 3.0)
			for i in 3:
				var o: Vector2 = n * (i - 1) * T * 2.5
				var a: Vector2 = e.p - d * TILE * 0.35 + o
				Pix.line(ci, a, a + d * TILE * 0.7 * e.s * k, Color(1, 1, 1, fout * (1.0 if i == 1 else 0.6)), 2 if i == 1 and fin < 0.5 else 1)
			Pix.tri(ci, e.p + d * TILE * 0.2, e.rot, T * 3.0, TILE * 0.3 * e.s * k, Color(1, 0.9, 0.8, fout * 0.8))
		"clang":
			var s := 2.0 + 3.0 * fin
			Pix.box_line(ci, Rect2(e.p - Vector2.ONE * s * T, Vector2.ONE * s * T * 2.0), 0, Color(1, 0.85, 0.5, fout))
			Pix.dot(ci, e.p, 2, Color(1, 1, 1, fout))
		"quake":
			var r: float = e.s * (0.2 + 0.8 * (1.0 - pow(fout, 3.0)))
			Pix.ring(ci, e.p, r, Color(DUST, fout), 2 if fin < 0.5 else 1, 0.5, true)
			Pix.ring(ci, e.p, r * 0.65, Color(1, 1, 1, fout * 0.6), 1, 0.5, true)
		"laser":
			var flick := 1 if int(_time * 60.0 + e.seed) % 2 == 0 else 0
			var wide := maxi(1, roundi(5.0 * fout)) + flick
			Pix.line(ci, e.p, e.b, Color(1.0, 0.25, 0.45, 0.35 * fout), wide + 2)
			Pix.line(ci, e.p, e.b, Color(1.0, 0.42, 0.55, fout), maxi(1, wide))
			Pix.line(ci, e.p, e.b, Color(1, 1, 1, fout), 1)
			Pix.dot(ci, e.p, 3 if fin < 0.5 else 2, Color(1, 1, 1, fout))
