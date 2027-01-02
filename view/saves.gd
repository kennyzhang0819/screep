extends RefCounted
## What the player has on disk, from when the game had another name: Godot keeps `user://` in a folder named after it. It is copied once, if there
## is nothing here yet, and the old folder stays as it is.

const WAS := "Pixel Bonk" # the game without this experiment, whose folder is only read
const FILES := ["settings.cfg", "towns.json", "best.cfg", "last.cfg"]


static func take_over(from := OS.get_user_data_dir().get_base_dir().path_join(WAS), to := OS.get_user_data_dir()) -> void:
	if FILES.any(func(f: String) -> bool: return FileAccess.file_exists(to.path_join(f))):
		return
	for f: String in FILES:
		if FileAccess.file_exists(from.path_join(f)):
			DirAccess.copy_absolute(from.path_join(f), to.path_join(f))
