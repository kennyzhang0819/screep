extends Node
## The shell around the game: title page, level select, editor and a level being played.
## Only one screen lives at a time; each tells the shell where to go next by signal.

const Ui := preload("res://view/ui.gd")
const Levels := preload("res://view/levels.gd")
const Title := preload("res://view/title.gd")
const Select := preload("res://view/select.gd")
const Editor := preload("res://view/editor.gd")
const SquadView := preload("res://view/squad_view.gd")
const GAME := preload("res://scenes/main.tscn")
const D := preload("res://sim/squad_defs.gd")

const FREE_MAP := "hive" # free play runs on the longest squad map
const FREE_ALL := true # free play offers every pack, unlocked or not, while the game is being built

const SETTINGS := "user://settings.cfg"

var screen: Node # the current screen's root
var current := "" # title, levels, create, editor or game


func _ready() -> void:
	var cfg := ConfigFile.new()
	cfg.load(SETTINGS)
	Ui.set_theme(int(cfg.get_value("view", "theme", Ui.DEFAULT_THEME)))
	RenderingServer.set_default_clear_color(Ui.BG)
	Ui.bake_emoji(self)
	show_title()


func _swap(node: Node, name: String) -> void:
	if screen:
		screen.queue_free()
	screen = node
	current = name
	add_child(node)


func show_title() -> void:
	var root := Node.new()
	var ids := Levels.ids()
	var backdrop: Node2D = GAME.instantiate()
	backdrop.attract = true
	backdrop.room = Levels.load_level(ids[0]) if not ids.is_empty() else {}
	root.add_child(backdrop)
	var layer := CanvasLayer.new()
	layer.layer = 2
	var title := Title.new()
	title.chose.connect(_on_title)
	layer.add_child(title)
	root.add_child(layer)
	_swap(root, "title")


func _on_title(action: String) -> void:
	if action == "quit":
		get_tree().quit()
	elif action == "squad":
		show_levels("squad")
	elif action == "free":
		play_free()
	else:
		show_levels("edit" if action == "create" else "play")


func show_levels(mode: String) -> void:
	var list := Select.new()
	list.mode = mode
	list.back.connect(show_title)
	list.picked.connect(func(id: String) -> void:
		if mode == "squad":
			play_squad(id)
		elif mode == "edit":
			open_editor(id)
		else:
			play_level(id, Levels.load_level(id), false))
	_swap(list, {"edit": "create", "squad": "squads"}.get(mode, "levels"))


func open_editor(id: String) -> void:
	var ed := Editor.new()
	ed.open(id)
	ed.back.connect(func() -> void: show_levels("edit"))
	ed.play.connect(func(room: Dictionary) -> void: play_level(ed.level_id, room, true))
	_swap(ed, "editor")


func play_squad(id: String) -> void:
	var view := SquadView.new()
	view.map_id = id
	view.map_data = Levels.squad_map(id)
	# The campaign teaches one pack at a time: a map that brings a new pack names it as it opens.
	var ids := Levels.squad_ids()
	var i := ids.find(id)
	var before: Array = Levels.squad_map(ids[i - 1]).get("packs", []) if i > 0 else []
	for p: String in view.map_data.get("packs", []):
		if not p in before and D.PACKS.has(p):
			view.intro = "New: %s. %s" % [D.PACKS[p].name, D.PACKS[p].blurb]
			break
	view.leave.connect(func() -> void: show_levels("squad"))
	view.finished.connect(func(won: bool, lives: int, max_lives: int) -> void: Levels.record("squad:" + id, won, lives, max_lives))
	_swap(view, "squad")


## Free play: the longest map with every pack the player has opened (every pack while FREE_ALL).
func play_free() -> void:
	var data := Levels.squad_map(FREE_MAP).duplicate(true)
	data.packs = D.PACK_IDS.duplicate() if FREE_ALL else unlocked_packs()
	var view := SquadView.new()
	view.map_id = FREE_MAP
	view.map_data = data
	view.leave.connect(show_title)
	_swap(view, "squad")


## Packs of every campaign map the player has opened.
func unlocked_packs() -> Array:
	var ids := Levels.squad_ids()
	var out: Array = []
	for i in ids.size():
		if Levels.opened(ids, i, "squad:"):
			for p: String in Levels.squad_map(ids[i]).get("packs", []):
				if not p in out:
					out.append(p)
	return out


## Plays a level; from the editor, leaving goes back to editing it.
func play_level(id: String, room: Dictionary, testing: bool) -> void:
	var game: Node2D = GAME.instantiate()
	game.room = room
	game.in_app = true
	game.exit_label = "Editor" if testing else "Levels"
	game.leave.connect(func() -> void:
		if testing:
			open_editor(id)
		else:
			show_levels("play"))
	game.finished.connect(func(won: bool, lives: int, max_lives: int) -> void:
		if not testing:
			Levels.record(id, won, lives, max_lives))
	_swap(game, "game")
