extends RefCounted
## The player's settings: what there is to set, what it is set to, and the parts that act on the
## engine (window, frame rate, sound). Everything else reads get_value() when it needs it.
## Only view/app.gd loads the file, so tests and tools run on the defaults.

const TABS := ["Video", "Audio", "Game", "Controls"]
const OFF_ON := [[0, "Off"], [1, "On"]]
## Per setting: its tab, name, place in the file and default. `pick` lists [value, label] pairs,
## `dial` is [lowest, highest, percent per step] (no percent: the plain number). Monitor and
## resolution depend on the machine: see choices().
const ALL := {
	"display": {"tab": "Video", "name": "Display", "section": "video", "default": "window", "pick": [["window", "Window"], ["borderless", "Borderless"], ["fullscreen", "Fullscreen"]]},
	"monitor": {"tab": "Video", "name": "Monitor", "section": "video", "default": -1},
	"resolution": {"tab": "Video", "name": "Resolution", "section": "video", "default": Vector2i(1280, 720)},
	"vsync": {"tab": "Video", "name": "V-Sync", "section": "video", "default": 1, "pick": OFF_ON},
	"fps_cap": {"tab": "Video", "name": "Frame limit", "section": "video", "default": 0, "pick": [[30, "30"], [60, "60"], [120, "120"], [144, "144"], [240, "240"], [0, "None"]]},
	"show_fps": {"tab": "Video", "name": "Show FPS", "section": "video", "default": 0, "pick": OFF_ON},
	"font": {"tab": "Video", "name": "Font", "section": "video", "default": "pixel", "pick": [["pixel", "Pixel"], ["baloo", "Baloo"], ["outfit", "Outfit"], ["kanit", "Kanit"], ["barlow", "Barlow"], ["chakra", "Chakra"]]},
	"motion": {"tab": "Video", "name": "Interface motion", "section": "video", "default": "full", "pick": [["full", "Full"], ["reduced", "Reduced"]]},
	"living_maps": {"tab": "Video", "name": "Living maps", "section": "video", "default": 1, "pick": OFF_ON},
	"brightness": {"tab": "Video", "name": "Brightness", "section": "video", "default": 10, "dial": [5, 15, 10]},
	"master": {"tab": "Audio", "name": "Master", "section": "audio", "default": 8, "dial": [0, 10, 10]},
	"music": {"tab": "Audio", "name": "Music", "section": "audio", "default": 8, "dial": [0, 10, 10]},
	"effects": {"tab": "Audio", "name": "Effects", "section": "audio", "default": 10, "dial": [0, 10, 10]},
	"interface": {"tab": "Audio", "name": "Interface", "section": "audio", "default": 10, "dial": [0, 10, 10]},
	"mute_away": {"tab": "Audio", "name": "Mute in background", "section": "audio", "default": 1, "pick": OFF_ON},
	"shake": {"tab": "Game", "name": "Screen shake", "section": "game", "default": 10, "dial": [0, 10, 10]},
	"hp_bars": {"tab": "Game", "name": "Health bars", "section": "game", "default": "hurt", "pick": [["all", "Always"], ["hurt", "Damaged only"], ["off", "Off"]]},
	"energy_bars": {"tab": "Game", "name": "Energy bars", "section": "game", "default": 0, "pick": OFF_ON},
	"statuses": {"tab": "Game", "name": "Status icons", "section": "game", "default": 0, "pick": OFF_ON},
	"bar_opacity": {"tab": "Game", "name": "Bar and icon opacity", "section": "game", "default": 20, "dial": [2, 20, 5]},
	"pause_away": {"tab": "Game", "name": "Pause in background", "section": "game", "default": 0, "pick": OFF_ON},
	"scheme": {"tab": "Controls", "name": "Camera", "section": "controls", "default": "edge", "pick": [["edge", "Screen edge"], ["wasd", "WASD"]]},
	"scroll_speed": {"tab": "Controls", "name": "Scroll speed", "section": "controls", "default": 5, "dial": [1, 9]},
	"zoom_speed": {"tab": "Controls", "name": "Zoom speed", "section": "view", "default": 5, "dial": [1, 9]},
	"invert_zoom": {"tab": "Controls", "name": "Invert zoom", "section": "controls", "default": 0, "pick": OFF_ON},
	"lock_mouse": {"tab": "Controls", "name": "Lock mouse to window", "section": "controls", "default": "full", "pick": [["off", "Off"], ["full", "Fullscreen"], ["on", "Always"]]},
}
const NOT_IN_A_BROWSER := ["display", "monitor", "resolution", "vsync", "fps_cap", "lock_mouse"] # which has these in its own hands
const SIZES := [Vector2i(1280, 720), Vector2i(1366, 768), Vector2i(1600, 900), Vector2i(1920, 1080), Vector2i(1920, 1200),
	Vector2i(2560, 1440), Vector2i(2560, 1600), Vector2i(3440, 1440), Vector2i(3840, 2160)]
const BUSES := {"master": "Master", "music": "Music", "effects": "Effects", "interface": "Interface"}
const MODES := {"window": Window.MODE_WINDOWED, "borderless": Window.MODE_FULLSCREEN, "fullscreen": Window.MODE_EXCLUSIVE_FULLSCREEN}

static var path := "user://settings.cfg"
static var _values := {} # only what differs from the defaults or was set


static func get_value(key: String) -> Variant:
	return _values.get(key, ALL[key].default)


## A dial of percents, as a share: 100% is 1.
static func share(key: String) -> float:
	return get_value(key) * ALL[key].dial[2] / 100.0


static func on(key: String) -> bool:
	return get_value(key) == 1


## Forgets what is in memory and reads the file; values it can't use fall back to the default.
static func load_file() -> void:
	_values.clear()
	var cfg := ConfigFile.new()
	cfg.load(path)
	for key: String in ALL:
		if cfg.has_section_key(ALL[key].section, key) and _fits(key, cfg.get_value(ALL[key].section, key)):
			_values[key] = cfg.get_value(ALL[key].section, key)


static func _fits(key: String, value: Variant) -> bool:
	var def: Dictionary = ALL[key]
	if typeof(value) != typeof(def.default):
		return false
	if def.has("dial"):
		return value >= def.dial[0] and value <= def.dial[1]
	if def.has("pick"):
		return def.pick.any(func(o: Array) -> bool: return o[0] == value)
	return key != "resolution" or value.x >= 640 and value.y >= 360


## Sets, applies and saves one setting.
static func put(key: String, value: Variant) -> void:
	_values[key] = value
	apply(key)
	var cfg := ConfigFile.new()
	cfg.load(path)
	cfg.set_value(ALL[key].section, key, value)
	cfg.save(path)


## Puts one tab back to the defaults.
static func reset(tab: String) -> void:
	for key: String in ALL:
		# The game stays on the monitor it is on: there is no default one to go back to.
		if ALL[key].tab == tab and here(key) and key != "monitor" and get_value(key) != ALL[key].default:
			put(key, ALL[key].default)


# --- the engine's share ---

## Whether the setting means anything where the game runs.
static func here(key: String) -> bool:
	return not (OS.has_feature("web") and key in NOT_IN_A_BROWSER)


static func window() -> Window:
	return (Engine.get_main_loop() as SceneTree).root


static func is_full() -> bool:
	return window().mode in [Window.MODE_FULLSCREEN, Window.MODE_EXCLUSIVE_FULLSCREEN]


static func apply_all() -> void:
	for key: String in ALL:
		# An untouched window stays as the system opened it.
		if here(key) and (not ALL[key].tab == "Video" or _values.has(key)):
			apply(key)


static func apply(key: String) -> void:
	match key:
		"display":
			_set_display()
		"monitor":
			var n: int = get_value("monitor")
			if n >= 0 and n < DisplayServer.get_screen_count() and n != window().current_screen:
				window().current_screen = n
		"resolution":
			_set_size()
		"vsync":
			DisplayServer.window_set_vsync_mode(DisplayServer.VSYNC_ENABLED if on("vsync") else DisplayServer.VSYNC_DISABLED)
		"fps_cap":
			Engine.max_fps = get_value("fps_cap")
		"master", "music", "effects", "interface":
			var bus := AudioServer.get_bus_index(BUSES[key])
			if bus < 0:
				bus = AudioServer.bus_count
				AudioServer.add_bus(bus)
				AudioServer.set_bus_name(bus, BUSES[key])
			AudioServer.set_bus_volume_db(bus, linear_to_db(get_value(key) / 10.0))


static func _set_display() -> void:
	var want: Window.Mode = MODES[get_value("display")]
	var was_full := is_full()
	if window().mode != want:
		window().mode = want
	if was_full and want == Window.MODE_WINDOWED:
		_set_size()


static func _set_size() -> void:
	if get_value("display") != "window":
		return
	var win := window()
	if win.mode != Window.MODE_WINDOWED:
		win.mode = Window.MODE_WINDOWED
	win.size = get_value("resolution")
	win.move_to_center()


static func toggle_fullscreen() -> void:
	put("display", "window" if is_full() else "borderless")


# --- what the menu shows ---

## The [value, label] pairs a setting can take on this machine.
static func choices(key: String) -> Array:
	if key == "monitor":
		var out: Array = []
		for i in DisplayServer.get_screen_count():
			var s := DisplayServer.screen_get_size(i)
			out.append([i, "%d: %d×%d" % [i + 1, s.x, s.y]])
		return out
	if key == "resolution":
		var most := DisplayServer.screen_get_size(window().current_screen)
		return SIZES.filter(func(s: Vector2i) -> bool: return s.x <= most.x and s.y <= most.y).map(func(s: Vector2i) -> Array: return [s, "%d×%d" % [s.x, s.y]])
	return ALL[key].pick


## What a setting reads as; the window's own state wins, as the system or a drag can change it.
static func label(key: String) -> String:
	if key == "resolution":
		var s := window().size
		return "%d×%d" % [s.x, s.y]
	var def: Dictionary = ALL[key]
	if def.has("dial"):
		return "%d%%" % (get_value(key) * def.dial[2]) if def.dial.size() > 2 else str(get_value(key))
	var now: Variant = window().current_screen if key == "monitor" else get_value(key)
	for o: Array in choices(key):
		if o[0] == now:
			return o[1]
	return "-"


## Whether there is anything to choose: a window's size means nothing in fullscreen.
static func usable(key: String) -> bool:
	return not (key == "resolution" and is_full()) and (key != "monitor" or DisplayServer.get_screen_count() > 1)


## The next choice (`dir` 1) or the one before (-1), round and round.
static func cycle(key: String, dir: int) -> void:
	if not usable(key):
		return
	var all := choices(key).map(func(o: Array) -> Variant: return o[0])
	if all.is_empty():
		return
	var now: Variant = window().current_screen if key == "monitor" else window().size if key == "resolution" else get_value(key)
	var i := all.find(now)
	if i < 0: # a window dragged to a size of its own
		i = -1 if dir > 0 else 0
	put(key, all[posmod(i + dir, all.size())])


# --- the control schemes ---

static func edge_scroll() -> bool:
	return get_value("scheme") == "edge"


## A, unless A moves the camera.
static func attack_key() -> Key:
	return KEY_A if edge_scroll() else KEY_F


## The keys of the scheme in use, for the menu.
static func keys() -> Array:
	return [["Attack", OS.get_keycode_string(attack_key())], ["Hold", "H"], ["Ability", "Q"], ["Mode", "E"], ["Load", "L"], ["Ready, cross", "R"],
		["Camera", "Edge" if edge_scroll() else "WASD"], ["Select all", "F2"], ["Next room", "Tab"], ["Busiest room", "Space"], ["Pause", "P"], ["Fullscreen", "F11"]]
