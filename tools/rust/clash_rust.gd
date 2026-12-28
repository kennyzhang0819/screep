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
		var s: ClashSide = sides[i]
		s.tick += 1
		s.clock += D.DT
		core.write(i, s.units)
		s.marching = core.marching(i)
		s.shots = core.shots(i)
		s.events.append_array(core.events(i))
		var fell: int = s.units.reduce(func(n: int, u: Dictionary) -> int: return n + int(u.hp <= 0.0), 0)
		sides[1 - i].kills += fell
		sides[1 - i].gathered += fell
		s.units = s.units.filter(func(u: Dictionary) -> bool: return u.hp > 0.0)
	_watch()
	for i in 2:
		sides[i]._index()
	for i in 2:
		sides[i].forget()
		sides[i]._fill_buckets() # near(), which the view asks as well
		core.write_shades(i, sides[i].shades)
	if core.decided():
		_judge()

