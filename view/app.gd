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
	view.leave.connect(func() -> void: show_levels("squad"))
	view.finished.connect(func(won: bool, lives: int, max_lives: int) -> void: Levels.record("squad:" + id, won, lives, max_lives))
	_swap(view, "squad")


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
