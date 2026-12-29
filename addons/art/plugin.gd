@tool
extends EditorPlugin
## Packs the files that the game reads as bytes and Godot does not know of (art/ is under a .gdignore), but only those the game draws.

const FOLDERS := ["res://art/rich/", "res://art/pixel/", "res://art/fonts/", "res://art/sound/"]
const EMOJI := "res://art/fluent/"
const TOLD := ["res://view/", "res://sim/", "res://data/"] # where an emoji has to be named to be drawn


class Packer extends EditorExportPlugin:
	func _get_name() -> String:
		return "art"

	func _export_begin(_features: PackedStringArray, _debug: bool, _path: String, _flags: int) -> void:
		for at: String in FOLDERS:
			for f: String in _under(at):
				if not f.get_file().begins_with("_"): # sheets to look at
					_pack(f)
		var index: String = EMOJI + "index.json"
		_pack(index)
		var texts := ""
		for at: String in TOLD:
			for f: String in _under(at):
				if f.get_extension() in ["gd", "json"]:
					texts += FileAccess.get_file_as_string(f)
		var emoji: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(index))
		for e: String in emoji:
			if e in texts:
				_pack(EMOJI + emoji[e].file + ".svg")

	func _pack(path: String) -> void:
		add_file(path, FileAccess.get_file_as_bytes(path), false)

	func _under(at: String) -> Array:
		var out := Array(DirAccess.get_files_at(at)).filter(func(f: String) -> bool: return f != ".gdignore").map(func(f: String) -> String: return at + f)
		for d: String in DirAccess.get_directories_at(at):
			out.append_array(_under(at + d + "/"))
		return out


var _packer := Packer.new()


func _enter_tree() -> void:
	add_export_plugin(_packer)


func _exit_tree() -> void:
	remove_export_plugin(_packer)
