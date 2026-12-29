extends SceneTree
## Films the screens as a player goes through them, for judging motion: a PNG for every frame of 1/60 s.
## godot --path . --fixed-fps 60 -s tools/motion_shot.gd -- OUT_DIR SCENE [every=2: keep each second frame] [win=WxH] [SETTING=VALUE]
## Scenes: title, pages, shop, merge, menu, fight. Then: ffmpeg -framerate 30 -i OUT_DIR/%04d.png out.mp4

const App := preload("res://view/app.gd")
const Settings := preload("res://view/settings.gd")
const Ui := preload("res://view/ui.gd")
const Rich := preload("res://view/rich.gd")
const Offer := preload("res://view/offer.gd")
const Towns := preload("res://view/towns.gd")
const Brief := preload("res://view/rounds_brief.gd")
const Bot := preload("res://sim/rounds_bot.gd")

var app: App
var out := ""
var every := 2
var filming := true
var _n := 0
var _kept := 0
var _at := Vector2(640, 700)
var _pointer := Node2D.new()
var _down := false


func _initialize() -> void:
	var args: Array = []
	var opts := {}
	for a: String in OS.get_cmdline_user_args():
		if "=" in a:
			opts[a.get_slice("=", 0)] = a.get_slice("=", 1)
		else:
			args.append(a)
	out = args[0]
	every = int(opts.get("every", "2"))
	DirAccess.make_dir_recursive_absolute(out)
	Settings.path = "user://motion_shot.cfg"
	DirAccess.remove_absolute(Settings.path)
	Offer.path = "user://motion_shot_offer.cfg"
	Brief.path = "user://motion_shot_last.cfg"
	Towns.path = "user://motion_shot_towns.json"
	root.mode = Window.MODE_WINDOWED
	root.size = Vector2i(1280, 720)
	if opts.has("win"):
		await process_frame
		root.size = Vector2i(int(opts.win.get_slice("x", 0)), int(opts.win.get_slice("x", 1)))
	seed(4)
	app = load("res://scenes/app.tscn").instantiate()
	root.add_child(app)
	var top := CanvasLayer.new()
	top.layer = 20
	root.add_child(top)
	top.add_child(_pointer)
	_pointer.draw.connect(func() -> void:
		var p := PackedVector2Array([Vector2.ZERO, Vector2(0, 21), Vector2(5, 16), Vector2(9, 24), Vector2(12, 22), Vector2(9, 15), Vector2(15, 15)])
		_pointer.draw_colored_polygon(p, Color("ffd34d") if _down else Color.WHITE)
		_pointer.draw_polyline(p + PackedVector2Array([Vector2.ZERO]), Color.BLACK, 1.5))
	for i in 3:
		await process_frame
	for k: String in opts:
		if Settings.ALL.has(k):
			Settings._values[k] = type_convert(opts[k], typeof(Settings.ALL[k].default))
	await call("_" + args[1])
	print("%d frames in %s" % [_kept, out])
	quit()


# --- what a player does ---

func wait(seconds: float) -> void:
	for i in roundi(seconds * 60.0):
		_pointer.position = _at
		_pointer.queue_redraw()
		if not filming:
			await process_frame
			continue
		await RenderingServer.frame_post_draw
		if _n % every == 0:
			root.get_texture().get_image().save_png("%s/%04d.png" % [out, _kept])
			_kept += 1
		_n += 1


func _send(e: InputEventMouse) -> void:
	e.position = root.get_final_transform() * _at
	e.global_position = e.position
	e.button_mask = MOUSE_BUTTON_MASK_LEFT if _down else 0
	Input.parse_input_event(e)
	Input.flush_buffered_events()


func go(to: Vector2, seconds := 0.25) -> void:
	var from := _at
	var steps := maxi(1, roundi(seconds * 60.0))
	for i in steps:
		_at = from.lerp(to, smoothstep(0.0, 1.0, (i + 1.0) / steps))
		_send(InputEventMouseMotion.new())
		await wait(1.0 / 60.0)


func press(down: bool) -> void:
	_down = down
	var e := InputEventMouseButton.new()
	e.button_index = MOUSE_BUTTON_LEFT
	e.pressed = down
	_send(e)


func click(hold := 0.09) -> void:
	press(true)
	await wait(hold)
	press(false)


func key(code: Key) -> void:
	for down in [true, false]:
		var e := InputEventKey.new()
		e.keycode = code
		e.physical_keycode = code
		e.pressed = down
		Input.parse_input_event(e)
	Input.flush_buffered_events()


func where(action: String) -> Vector2:
	for h: Array in app.screen._hits:
		if h[1] == action:
			return h[0].get_center()
	push_error("no button " + action)
	return _at


func tap(action: String, seconds := 0.25) -> void:
	await go(where(action), seconds)
	await wait(0.1)
	await click()


# --- the scenes ---

func _title() -> void:
	await wait(1.0)
	for a: String in ["start", "freeplay", "settings", "quit", "start"]:
		await go(where(a), 0.22)
		await wait(0.35)
	await go(Vector2(480, 60), 0.3)
	await go(Vector2(800, 60), 0.5)
	await tap("settings")
	await wait(0.7)
	await tap("tab:Game")
	await wait(0.4)
	await tap("pick:energy_bars:1")
	await wait(0.3)
	await tap("pick:hp_bars:1")
	await wait(0.4)
	await go(where("dial:shake:10"))
	press(true)
	await go(where("dial:shake:3"), 0.4)
	press(false)
	await wait(0.3)
	await tap("close")
	await wait(0.7)


func _pages() -> void:
	filming = false
	await wait(0.6)
	filming = true
	await wait(0.2)
	await tap("start")
	await wait(0.8)
	for i in [1, 2, 1]:
		await go(app.screen.card_rect(i).get_center(), 0.25)
		await wait(0.3)
	await click()
	await wait(0.5)
	await tap("back")
	await wait(0.8)
	await tap("freeplay")
	await wait(0.8)
	for i in [4, 5, 8]:
		await go(app.screen.face_rect(i).get_center(), 0.2)
		await wait(0.12)
		await click()
		await wait(0.45)
	await tap("start")
	await wait(1.0)


## A run in its sixth round, off camera until it is up.
func _in_a_run() -> void:
	filming = false
	app.play_rounds("marshal", "freeplay")
	await wait(0.2)
	var v: Node = app.screen
	var bot := Bot.new(7)
	for i in 5:
		bot.build(v.run)
		v.run.settle(1 if i % 3 != 1 else -1, {})
	v.restart()
	v.run.copper = 14
	v.run.events.clear()
	await wait(0.9)
	filming = true


func _shop() -> void:
	await _in_a_run()
	var v: Node = app.screen
	var plot := func(i: int) -> Vector2: return v.hud_at_tile(v.m.spot(v.R.plot_at(i)))
	await wait(0.2)
	for i in 4:
		await go(v.hud.slot_rect(i, v.run.shop.size() + v.run.gifts.size()).get_center(), 0.14)
		await wait(0.22)
	var free: Array = v.run.free_plots()
	press(true)
	await go(plot.call(free[2]) + Vector2(18, 8), 0.45)
	await wait(0.15)
	press(false)
	await wait(0.7)
	await tap("r_reroll")
	await wait(0.6)
	var houses: Array = v.run.houses.keys()
	for i in 3:
		await go(plot.call(houses[i]), 0.2)
		await wait(0.4)
	press(true)
	await go(plot.call(free[0]) + Vector2(30, 30), 0.35)
	await go(plot.call(free[0]), 0.2)
	await wait(0.25)
	press(false)
	await wait(0.7)
	await go(Vector2(60, 610))
	await wait(0.6)
	await tap("r_reroll", 0.15)
	await wait(0.7)


## A third copy makes a level, which brings a free unit.
func _merge() -> void:
	await _in_a_run()
	var v: Node = app.screen
	var plot: int = v.run.houses.keys()[0]
	v.run.houses[plot].merge({"kind": "guard", "makes": "guard", "level": 1, "parts": 2}, true)
	v.run.shop[2] = {"kind": "guard", "price": 3}
	v.rebuild()
	await go(v.hud.slot_rect(2, v.run.shop.size() + v.run.gifts.size()).get_center(), 0.14)
	press(true)
	await go(v.hud_at_tile(v.m.spot(v.R.plot_at(plot))), 0.45)
	await wait(0.4)
	press(false)
	await wait(1.4)


func _menu() -> void:
	await _in_a_run()
	await tap("menu")
	await wait(0.7)
	await tap("settings")
	await wait(0.8)
	await tap("tab:Controls")
	await wait(0.4)
	await tap("close")
	await wait(0.6)
	await tap("resume")
	await wait(0.7)


func _fight() -> void:
	await _in_a_run()
	var v: Node = app.screen
	await tap("r_ready")
	await wait(2.2)
	await tap("speed:5")
	await wait(0.8)
	filming = false
	while v.phase == "fight":
		await wait(1.0 / 60.0)
		if v.duel.over():
			filming = true
	filming = true
	await wait(1.3)
	await tap("r_next")
	await wait(1.2)
