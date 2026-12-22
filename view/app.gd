extends Node
## The shell around the game: the title page and squad runs. Only one screen lives at a time; each
## tells the shell where to go next by signal. The shell keeps the theme and the unlocks on disk.

const Ui := preload("res://view/ui.gd")
const Progress := preload("res://view/progress.gd")
const Title := preload("res://view/title.gd")
const SquadView := preload("res://view/squad_view.gd")
const D := preload("res://sim/squad_defs.gd")
const Rich := preload("res://view/rich.gd")

const UNLOCK_ALL := true # every run gets every unit, unlocked or not, while the game is being built

static var settings := "user://settings.cfg"

var screen: Node # the current screen's root
var current := "" # title or squad


func _ready() -> void:
	var cfg := ConfigFile.new()
	cfg.load(settings)
	Ui.set_theme(int(cfg.get_value("view", "theme", Ui.DEFAULT_THEME)))
	# The rich style, unless `-- style=old`; F10 flips it in play.
	Rich.enable(not "style=old" in OS.get_cmdline_user_args())
	show_title()


func _swap(node: Node, name: String) -> void:
	if screen:
		screen.queue_free()
	screen = node
	current = name
	add_child(node)


func show_title() -> void:
	var title := Title.new()
	title.chose.connect(func(action: String) -> void:
		if action == "quit":
			get_tree().quit()
		else:
			play_run())
	_swap(title, "title")


## A squad defense run: it opens in its first build phase. Unit picks after the run are kept for the next.
func play_run() -> void:
	var view := SquadView.new()
	view.unlocked = D.base_kinds() if UNLOCK_ALL else Progress.unlocks()
	view.leave.connect(show_title)
	view.unlock.connect(Progress.unlock)
	var cfg := ConfigFile.new()
	cfg.load(settings)
	view.zoom_speed = clampi(int(cfg.get_value("view", "zoom_speed", SquadView.ZOOM_SPEED)), 1, SquadView.ZOOM_SPEEDS)
	view.themed.connect(_keep.bind("theme"))
	view.zoom_picked.connect(_keep.bind("zoom_speed"))
	_swap(view, "squad")


## Saves one of the menu's settings.
func _keep(value: int, key: String) -> void:
	var cfg := ConfigFile.new()
	cfg.load(settings)
	cfg.set_value("view", key, value)
	cfg.save(settings)
