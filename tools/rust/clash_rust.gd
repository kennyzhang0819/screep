extends "res://sim/clash.gd"
## A Clash whose fight is run by the library in rust/ (docs/rust.md). It is opened as ever, then after every tick what the library
## says is written into the same dictionaries, so whoever reads a fight cannot tell. Where there is no library, or a town has
## somebody it does not know, `why` says so and the fight is played by the scripts.

const EXTENSION := "res://rust/screep.gdextension"
const PACK_DIR := "res://data/squad/packs/"

static var _texts := {} # path -> text of what the library reads

var why := "" # it is played by the scripts after all
var core: RefCounted


## Whether the library is there. It is only ever looked for when asked, so the game runs without it.
static func there() -> bool:
	if not ClassDB.class_exists("RustClash") and FileAccess.file_exists(library()):
		GDExtensionManager.load_extension(EXTENSION)
	return ClassDB.class_exists("RustClash")


static func library() -> String:
	return "res://rust/target/release/" + {"Windows": "screep_gd.dll", "macOS": "libscreep_gd.dylib"}.get(OS.get_name(), "libscreep_gd.so")


static func _read() -> Dictionary:
	if _texts.is_empty():
		var paths: Array = Array(DirAccess.get_files_at(PACK_DIR)).filter(func(f: String) -> bool: return f.ends_with(".json")).map(func(f: String) -> String: return PACK_DIR.trim_prefix("res://") + f)
		for p: String in paths + Array(ClassDB.class_call_static("RustClash", "files")):
			_texts[p] = FileAccess.get_file_as_string("res://" + p)
	return _texts


func open(left: Dictionary, right: Dictionary, game_seed := 1) -> void:
	super(left, right, game_seed)
	if not there():
		why = "the library is not built: cargo build --release -p screep-gd in rust/"
		return
	core = ClassDB.instantiate("RustClash")
	why = core.open(_read(), JSON.stringify(left, "", true, true), JSON.stringify(right, "", true, true), game_seed)
	if why == "" and core.print_of() != print_of():
		why = "the towns are not set down alike"
	if why != "":
		core = null


func step() -> void:
	if core == null:
		super()
		return
	if over():
		return
	tick += 1
	var lost: String = core.step()
	if lost != "":
		push_error("the fight in Rust went astray: " + lost)
	for i in 2:
		_bodies(i)
	for i in 2:
		_stand_ins(i)
	_stopped = core.stopped()
	if core.decided():
		decided = true
		result = core.result()
		for i in 2:
			var s: Mission = sides[i]
			s.state = "won" if (result > 0) == (i == 0) and result != 0 else "lost"
			s.events.append({"type": "over", "won": s.state == "won", "pos": s.core.pos})


## What side `i` has, as the library says. Everything keeps its dictionary for as long as it is there, as the view expects.
func _bodies(i: int) -> void:
	var s: ClashSide = sides[i]
	s.tick += 1
	s.clock += D.DT
	core.write(i, s.units + s.taken)
	var there := {}
	for u: Dictionary in s.units + s.taken:
		there[u.id] = u
	var units: Array = []
	var new: Array = []
	for u: Array in core.units(i):
		if not there.has(u[0]):
			s._next_id = u[0] - 1
			there[u[0]] = s._add_unit(u[1], s.core.pos, u[2], 0)
			new.append(there[u[0]])
		units.append(there[u[0]])
	core.write(i, new)
	for u: Dictionary in new:
		if u.has("sham"):
			u.form = D.sham(u.kind)
	s.units = units
	s.taken = Array(core.taken(i)).map(func(id: int) -> Dictionary: return there[id])
	core.write(i, s.taken)
	var guns := {}
	for t: Dictionary in s.turrets:
		guns[t.id] = t
	var turrets: Array = []
	for t: Dictionary in core.turrets(i):
		var known: Dictionary = guns.get(t.id, {})
		known.merge(t, true)
		turrets.append(known)
	s.turrets = turrets
	var before := {}
	for z: Dictionary in s.zones:
		before[z.serial] = z
	var zones: Array = []
	for z: Dictionary in core.zones(i):
		var known: Dictionary = before.get(z.serial, {})
		known.merge(z, true)
		zones.append(known)
	s.zones = zones
	s.shots = core.shots(i)
	s.husks = core.husks(i)
	var stands: Array = core.standing(i)
	s.marching = stands[0]
	s._routed = stands[1]
	s._routed_at = s.tick
	s.rng.state = stands[2]
	s.events = core.events(i)
	s.kills = stands[3]
	s.gathered = stands[3]


## How side `i` has the bodies of the other.
func _stand_ins(i: int) -> void:
	var s: ClashSide = sides[i]
	var there := {}
	for id: int in core.known(i):
		there[id] = true
	for x: Dictionary in s.rival.units + s.rival.turrets:
		if there.has(x.id) and not s.shades.has(x.id):
			s.shades[x.id] = {"id": x.id, "kind": x.kind, "pos": x.pos, "was": x.pos, "seen_at": x.pos, "hp": x.hp, "max_hp": x.max_hp, "cd": 0.0, "stun": 0.0, "slow": 0.0, "slow_t": 0.0, "target": -1,
				"taunt": -1, "taunt_t": 0.0, "passed": 0, "aim": 0.0, "look": 0, "biting": true, "body": x}
	core.write_shades(i, s.shades)
	s.bugs = Array(core.bugs(i)).filter(func(id: int) -> bool: return s.shades.has(id)).map(func(id: int) -> Dictionary: return s.shades[id])
	s._index()
	for id: int in s.shades.keys(): # forget(): whoever is gone stays among the bugs until the next tick, as ever
		if not there.has(id):
			s.shades.erase(id)
			s._ids.erase(id)
	s._fill_buckets() # near(), which the view asks as well
