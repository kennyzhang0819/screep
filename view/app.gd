extends Node
## The shell around the game: the title page, the page of either mode where a commander is picked, and a run of rounds.
## Only one screen lives at a time; each tells the shell where to go next by signal. The shell loads the settings
## (view/settings.gd) and holds what lies over every screen.

const Ui := preload("res://view/ui.gd")
const Title := preload("res://view/title.gd")
const RoundsBrief := preload("res://view/rounds_brief.gd")
const RoundsStart := preload("res://view/rounds_start.gd")
const RoundsView := preload("res://view/rounds_view.gd")
const Rich := preload("res://view/rich.gd")
const Settings := preload("res://view/settings.gd")
const Saves := preload("res://view/saves.gd")
const Native := preload("res://native/native.gd")
const Motion := preload("res://view/motion.gd")
const Swap := preload("res://view/swap.gd")
const Sound := preload("res://view/sound.gd")
const Fit := preload("res://view/fit.gd")
const Web := preload("res://view/web.gd")
const Perf := preload("res://view/perf.gd")

var screen: Node # the current screen's root
var current := "" # title, rounds_start, rounds_brief or rounds
var _fps := Node2D.new()
var _light := ColorRect.new() # over everything, only while the brightness is not 100%
var _going: Swap # the screen before this one, on its way out
var _away := false # another window has the focus


func _ready() -> void:
	RenderingServer.set_default_clear_color(Ui.BG)
	Fit.apply(get_window())
	# The rich style, unless `-- style=old`; F10 flips it in play.
	Rich.enable(not "style=old" in OS.get_cmdline_user_args())
	Saves.take_over()
	Settings.load_file()
	Settings.apply_all()
	Sound.open(self)
	Native.why_not() # now, while the files are those the scripts came from
	_add_overlays()
	if Web.on():
		_turned()
		get_viewport().size_changed.connect(_turned)
	if Perf.asked().has("prints"):
		Perf.prints(int(Perf.asked().prints))
	if Perf.asked().has("perf"):
		_swap(Perf.new(), "perf")
	else:
		show_title()
	if Web.on():
		await RenderingServer.frame_post_draw
		Web.ready()


## A phone that is turned tells of its notch a little later than of its size.
func _turned() -> void:
	Web.look()
	get_tree().create_timer(0.6).timeout.connect(Web.look)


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


func _process(delta: float) -> void:
	Fit.apply(get_window())
	Motion.frame(delta)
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
	if what == NOTIFICATION_APPLICATION_FOCUS_OUT or what == NOTIFICATION_WM_WINDOW_FOCUS_OUT: # a browser only tells of the window
		_away = true
	elif what == NOTIFICATION_APPLICATION_FOCUS_IN or what == NOTIFICATION_WM_WINDOW_FOCUS_IN:
		_away = false


## A press means that the window is in use, even if a browser did not say so.
func _input(event: InputEvent) -> void:
	if _away and (event is InputEventMouseButton or event is InputEventScreenTouch) and event.pressed:
		_away = false


func _unhandled_key_input(event: InputEvent) -> void:
	if event.pressed and not event.echo and event.keycode == KEY_F11:
		Settings.toggle_fullscreen()


## Puts another screen up at once; the one before it slides off over it, to the left when it goes on (`way` 1) and to the right when
## it goes back (-1).
func _swap(node: Node, name: String, way := 1.0) -> void:
	get_viewport().canvas_transform = Transform2D.IDENTITY
	if _going != null and is_instance_valid(_going):
		_going.queue_free()
	if screen != null:
		_going = Swap.new(screen, way)
		add_child(_going)
		_going.take.call_deferred()
	Web.tint(Ui.BG)
	screen = node
	current = name
	if "way" in node:
		node.way = way
	add_child(node)


func show_title() -> void:
	var title := Title.new()
	title.chose.connect(_chose)
	_swap(title, "title", -1.0)


func _chose(action: String) -> void:
	if action == "quit":
		get_tree().quit()
	else:
		show_mode(action)


## The commanders of a mode, to pick one for a run of rounds: "start" offers three, "freeplay" has them all.
func show_mode(mode: String, way := 1.0) -> void:
	var page: RoundsBrief = RoundsStart.new() if mode == "start" else RoundsBrief.new()
	page.back.connect(show_title)
	page.start.connect(func(who: String, pack: String) -> void: play_rounds(who, mode, pack))
	_swap(page, "rounds_start" if mode == "start" else "rounds_brief", way)


## `pack` is the one he plays, nothing for that of his entry.
func play_rounds(commander: String, mode: String, pack := "") -> void:
	var view := RoundsView.new()
	view.picked = commander
	view.pack = pack
	view.mode_of_run = mode
	view.run_seed = randi() % 1000000000 + 1
	view.leave.connect(show_mode.bind(mode, -1.0))
	# In Start whoever plays again picks a pack, and from a new offer.
	view.again.connect(show_mode.bind(mode, -1.0) if mode == "start" else play_rounds.bind(commander, mode, pack))
	_swap(view, "rounds")
