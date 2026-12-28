extends Node
## The shell around the game: the title page, the page where a commander is picked, and a run of rounds.
## Only one screen lives at a time; each tells the shell where to go next by signal. The shell loads the settings
## (view/settings.gd) and holds what lies over every screen.

const Ui := preload("res://view/ui.gd")
const Title := preload("res://view/title.gd")
const RoundsBrief := preload("res://view/rounds_brief.gd")
const RoundsView := preload("res://view/rounds_view.gd")
const Rich := preload("res://view/rich.gd")
const Settings := preload("res://view/settings.gd")
const Native := preload("res://native/native.gd")

var screen: Node # the current screen's root
var current := "" # title, rounds_brief or rounds
var _fps := Node2D.new()
var _light := ColorRect.new() # over everything, only while the brightness is not 100%
var _away := false # another window has the focus


func _ready() -> void:
	RenderingServer.set_default_clear_color(Ui.BG)
	# The rich style, unless `-- style=old`; F10 flips it in play.
	Rich.enable(not "style=old" in OS.get_cmdline_user_args())
	Settings.load_file()
	Settings.apply_all()
	Native.why_not() # now, while the files are those the scripts came from
	_add_overlays()
	show_title()


## The frame counter and the brightness, above every screen.
func _add_overlays() -> void:
	var layer := CanvasLayer.new()
	layer.layer = 10
	add_child(layer)
	_fps.draw.connect(func() -> void:
		var s := get_viewport().get_visible_rect()
		Ui.text(_fps, Vector2(s.end.x - 20, s.position.y + 9), "%d FPS" % Engine.get_frames_per_second(), Ui.TINY, Ui.TEXT, HORIZONTAL_ALIGNMENT_RIGHT))
	layer.add_child(_fps)
	var top := CanvasLayer.new()
	top.layer = 11
	add_child(top)
	var shader := Shader.new()
	shader.code = """shader_type canvas_item;
uniform sampler2D seen : hint_screen_texture, filter_nearest;
uniform float gamma = 1.0;
void fragment() { COLOR = vec4(pow(texture(seen, SCREEN_UV).rgb, vec3(1.0 / gamma)), 1.0); }"""
	_light.material = ShaderMaterial.new()
	_light.material.shader = shader
	_light.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_light.set_anchors_preset(Control.PRESET_FULL_RECT)
	top.add_child(_light)


func _process(_delta: float) -> void:
	_fps.visible = Settings.on("show_fps")
	_fps.queue_redraw()
	var bright: int = Settings.get_value("brightness")
	_light.visible = bright != Settings.ALL.brightness.default
	_light.material.set_shader_parameter("gamma", bright / 10.0)
	AudioServer.set_bus_mute(0, _away and Settings.on("mute_away") or Settings.get_value("master") == 0)
	var lock: String = Settings.get_value("lock_mouse")
	var held: bool = current == "rounds" and not screen.menu and not _away and (lock == "on" or lock == "full" and Settings.is_full())
	var want := Input.MOUSE_MODE_CONFINED if held else Input.MOUSE_MODE_VISIBLE
	if Input.mouse_mode != want:
		Input.mouse_mode = want


func _notification(what: int) -> void:
	if what == NOTIFICATION_APPLICATION_FOCUS_OUT:
		_away = true
	elif what == NOTIFICATION_APPLICATION_FOCUS_IN:
		_away = false


func _unhandled_key_input(event: InputEvent) -> void:
	if event.pressed and not event.echo and event.keycode == KEY_F11:
		Settings.toggle_fullscreen()


func _swap(node: Node, name: String) -> void:
	if screen:
		screen.queue_free()
	screen = node
	current = name
	add_child(node)


func show_title() -> void:
	var title := Title.new()
	title.chose.connect(_chose)
	_swap(title, "title")


func _chose(action: String) -> void:
	if action == "quit":
		get_tree().quit()
	else:
		show_rounds()


## The commanders, to pick one for a run of rounds against other players' towns.
func show_rounds() -> void:
	var brief := RoundsBrief.new()
	brief.back.connect(show_title)
	brief.start.connect(play_rounds)
	_swap(brief, "rounds_brief")


func play_rounds(commander: String, game_seed: int) -> void:
	var view := RoundsView.new()
	view.picked = commander
	view.run_seed = game_seed
	view.leave.connect(show_rounds)
	_swap(view, "rounds")
