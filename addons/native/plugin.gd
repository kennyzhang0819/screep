@tool
extends EditorPlugin
## Packs the library of native/bin/ for the system that is exported to, and the scripts of sim/ as texts: the game compares them with those the
## library was built for, and in an exported game they cannot be read (native/native.gd).

const Native := preload("res://native/native.gd")


class Packer extends EditorExportPlugin:
	func _get_name() -> String:
		return "native"

	func _export_begin(features: PackedStringArray, _debug: bool, _path: String, _flags: int) -> void:
		for system: String in Native.LIBRARIES:
			var at: String = Native.BIN + Native.LIBRARIES[system]
			if system.to_lower() in features and FileAccess.file_exists(at):
				add_file(at, FileAccess.get_file_as_bytes(at), false)
		add_file(Native.BUILT, FileAccess.get_file_as_bytes(Native.BUILT), false)
		if "web" in features:
			add_file(Native.WEB_NOTE, (Native.HEAD + 'web.wasm32 = "%s"\n' % Native.WEB).to_utf8_buffer(), false)
		var texts := {}
		for f in DirAccess.get_files_at(Native.SCRIPTS):
			if f.get_extension() == "gd":
				texts[(Native.SCRIPTS + f).trim_prefix("res://")] = FileAccess.get_file_as_string(Native.SCRIPTS + f)
		add_file(Native.PACKED, JSON.stringify(texts).to_utf8_buffer(), false)


var _packer := Packer.new()


func _enter_tree() -> void:
	add_export_plugin(_packer)


func _exit_tree() -> void:
	remove_export_plugin(_packer)
