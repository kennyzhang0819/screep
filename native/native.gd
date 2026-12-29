extends RefCounted
## Who plays a fight of rounds: the library in native/bin/, which is rust/ built for this system (docs/rust.md), or the scripts. The library
## is only taken when it was built for the very scripts that are here, so a fight never goes by old rules. Fights are opened with `clash`.

const Clash := preload("res://sim/clash.gd")
const NativeClash := preload("res://native/clash.gd")

const BIN := "res://native/bin/"
const BUILT := BIN + "built.json" # what each is good for (tools/rust/build.py)
const LIBRARIES := {"Windows": "screep.windows.x86_64.dll", "macOS": "screep.macos.dylib", "Linux": "screep.linux.x86_64.so"}
const WEB := "screep.web.wasm" # in a browser it lies beside the page, which loads it before the game starts (tools/web/build.py)
const WEB_NOTE := "res://native/web.gdextension"
const SCRIPTS := "res://sim/"
const PACKS := "res://data/squad/packs/"
const PACKED := "res://native/scripts.json" # only in an exported game, where scripts are no texts: those that count (addons/native)
const HOME := "user://native/" # the library is loaded from a copy, or nobody could pull another while the game runs
const KEPT := 86400.0 # seconds that copies of other versions stay there
const HEAD := """[configuration]
entry_symbol = "gdext_rust_init"
compatibility_minimum = "4.6"

[libraries]
"""

const ASKED := "As asked."

static var by_scripts := "fight=scripts" in OS.get_cmdline_user_args() # for comparing
static var _why := "?" # why the library cannot be taken, "?" until somebody asks


## A fight of two towns, opened.
static func clash(left: Dictionary, right: Dictionary, game_seed: int) -> Clash:
	var c: Clash = NativeClash.new() if why_not() == "" and not by_scripts else Clash.new()
	c.open(left, right, game_seed)
	return c


## Why this fight is played by the scripts, or nothing.
static func why_so(c: Clash) -> String:
	return c.why if c is NativeClash else why_not() if why_not() != "" else ASKED


## Why fights are played by the scripts, or nothing. Looked up once; the game asks as it starts, so that the library reads the same
## rules and units as the game did.
static func why_not() -> String:
	if _why == "?":
		_why = _load()
		if _why == "":
			_why = _learn()
	return _why


static func library() -> String:
	if OS.has_feature("web"):
		return BIN + WEB
	return BIN + LIBRARIES.get(OS.get_name(), "") if OS.get_name() == "macOS" or Engine.get_architecture_name() == "x86_64" else ""


static func _load() -> String:
	if ClassDB.class_exists("RustClash"):
		return ""
	var at := library()
	if OS.has_feature("web"):
		if _made().is_empty():
			return "There is no library for this system."
		GDExtensionManager.load_extension(WEB_NOTE)
		return "" if ClassDB.class_exists("RustClash") else "The library does not load."
	if at == "" or not FileAccess.file_exists(at):
		return "There is no library for this system."
	var name: String = _made().get("md5", "")
	if name != FileAccess.get_md5(at): # half a library would take the game with it
		return "The library is not the one that was built: run tools/rust/build.py."
	var here := HOME + name + "." + at.get_extension()
	var note := HOME + name + ".gdextension"
	var there := func() -> bool: return FileAccess.file_exists(here) and FileAccess.get_md5(here) == name and FileAccess.file_exists(note)
	if not there.call():
		_copy(at, here, note)
	if there.call():
		GDExtensionManager.load_extension(note)
	return "" if ClassDB.class_exists("RustClash") else "The library does not load."


static func _copy(at: String, here: String, note: String) -> void:
	DirAccess.make_dir_recursive_absolute(HOME)
	for old: String in DirAccess.get_files_at(HOME):
		if Time.get_unix_time_from_system() - FileAccess.get_modified_time(HOME + old) > KEPT:
			DirAccess.remove_absolute(HOME + old)
	# Written beside it first, so that nobody finds half of it.
	var half := "%s.%d" % [here, OS.get_process_id()]
	var f := FileAccess.open(half, FileAccess.WRITE)
	if f == null:
		return
	f.store_buffer(FileAccess.get_file_as_bytes(at))
	f.close()
	DirAccess.rename_absolute(half, here)
	f = FileAccess.open(note, FileAccess.WRITE)
	if f != null:
		f.store_string(HEAD + '%s = "%s"\n' % [{"Windows": "windows.x86_64", "macOS": "macos", "Linux": "linux.x86_64"}[OS.get_name()], here.get_file()])


static func _learn() -> String:
	var texts := texts()
	if not fits(texts):
		return "The library is for other rules: run tools/rust/build.py."
	return ClassDB.class_call_static("RustClash", "learn", texts)


## Whether the library is for the rules in these texts. Comments do not count, nor do numbers that it reads each time.
static func fits(texts: Dictionary) -> bool:
	return _made().get("scripts", "") == ClassDB.class_call_static("RustClash", "word", texts)


## What tools/rust/build.py has noted of the library of this system.
static func _made() -> Dictionary:
	var built: Variant = JSON.parse_string(FileAccess.get_file_as_string(BUILT)) if FileAccess.file_exists(BUILT) else null
	return built.get(library().get_file(), {}) if built is Dictionary else {}


## Path -> text of all that the library reads and all that it has to have been built for.
static func texts() -> Dictionary:
	var out := {}
	if FileAccess.file_exists(PACKED):
		out = JSON.parse_string(FileAccess.get_file_as_string(PACKED))
	var paths := Array(ClassDB.class_call_static("RustClash", "files"))
	for at: String in [SCRIPTS, PACKS]:
		for f: String in DirAccess.get_files_at(at):
			if f.get_extension() in ["gd", "json"]:
				paths.append((at + f).trim_prefix("res://"))
	for p: String in paths:
		if not out.has(p):
			out[p] = FileAccess.get_file_as_string("res://" + p)
	return out
