extends RefCounted
## The fonts the HUD can be written in: the setting "Font" picks one. Each has two weights in art/fonts/, one for labels and
## one for sentences; "pixel" is the bitmap font in view/font.gd and has none. Where they come from: docs/motion.md.

const Settings := preload("res://view/settings.gd")
const DIR := "res://art/fonts/"
## Its file, how tall its capitals are for a size of 1, and how tall it is written next to the others.
const FACES := {
	"baloo": {"file": "baloo-2", "cap": 0.602, "fit": 1.0},
	"outfit": {"file": "outfit", "cap": 0.703, "fit": 1.0},
	"kanit": {"file": "kanit", "cap": 0.644, "fit": 0.95},
	"barlow": {"file": "barlow-condensed", "cap": 0.7, "fit": 1.1},
	"chakra": {"file": "chakra-petch", "cap": 0.7, "fit": 1.0},
}

static var _loaded := {} # file -> FontFile


## The face in use, empty for the bitmap font.
static func face() -> Dictionary:
	return FACES.get(Settings.get_value("font"), {})


static func label() -> Font:
	return _font(face().file + "-600.ttf")


static func prose() -> Font:
	return _font(face().file + "-500.ttf")


static func _font(file: String) -> Font:
	if not _loaded.has(file):
		var data := FontFile.new()
		data.data = FileAccess.get_file_as_bytes(DIR + file)
		data.subpixel_positioning = TextServer.SUBPIXEL_POSITIONING_ONE_QUARTER
		data.hinting = TextServer.HINTING_NONE
		_loaded[file] = data
	return _loaded[file]
