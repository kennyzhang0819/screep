extends RefCounted
## The settings page, a drawer over the title page and the pause menu alike. Its owner draws it in every frame, for it slides
## in and out, hands it the action under a click, and closes it on "close".

const Ui := preload("res://view/ui.gd")
const Settings := preload("res://view/settings.gd")
const Sprites := preload("res://view/sprites.gd")
const Motion := preload("res://view/motion.gd")

const WIDE := 640.0 # of the drawer it is
const ROW := 42.0
const FIELD := 270.0 # the width of a setting's control
const KNOB := Vector2(18, 24) # of a slider
const OF_A_COMPUTER := ["monitor", "resolution", "vsync", "fps_cap"] # a phone has none of these, nor the mouse and the keys of the last tab
const CELL := 67.0 # on a phone a setting is under its name, in two columns

var open := false
var tab := "Video"
var dark := 0.62 # how much what is behind is dimmed
var _held := "" # the setting whose knob is held
var _way := 1.0 # the arrow pressed last
var _grip: Array = [] # and where the pointer moves it, over all else on the page
var keys: Array = [] # [what, key] pairs to list under Controls in place of a run's own


func tabs() -> Array:
	return Settings.TABS.filter(func(t: String) -> bool: return not Ui.low or t != "Controls")


## Runs a button of the page; false when `action` is not one of its own.
func act(action: String) -> bool:
	var parts := action.split(":")
	match parts[0]:
		"settings": open = true
		"close": open = false
		"tab": tab = parts[1]
		"reset": Settings.reset(tab)
		"pick":
			_way = float(parts[2])
			Settings.cycle(parts[1], int(parts[2]))
		"dial":
			_held = parts[1]
			# Dragging along a slider asks for the same step many times over.
			if Settings.get_value(parts[1]) != int(parts[2]):
				Settings.put(parts[1], int(parts[2]))
		_: return false
	return true


## How far it is in, 0 to 1.
func shown() -> float:
	return Motion.to(["settings", get_instance_id()], float(open), Motion.GLIDE)


func draw(ci: CanvasItem, screen: Rect2, mouse: Vector2, hits: Array) -> void:
	_grip.clear()
	if not Input.is_mouse_button_pressed(MOUSE_BUTTON_LEFT):
		_held = ""
	var k := shown()
	if not open:
		if k < 0.004:
			return
		hits = [] # on its way out nothing on it can be pressed
	hits.append([screen, "modal"])
	var wide := minf(860.0, screen.size.x - 100.0) if Ui.low else WIDE
	var box := Ui.drawer(ci, screen, wide, k, dark)
	var x := box.position.x + 28
	var w := wide - 56
	var lies := Rect2(x, box.position.y + 84, w, 40)
	if Ui.low:
		x = box.position.x + 22
		w = wide - 34
		lies = Rect2(x + 34.0, box.position.y + 6, w - 34.0, Ui.thick())
	else:
		Ui.text(ci, Vector2(x + Ui.LEAN * screen.size.y * 0.42, box.position.y + 46), "Settings", 2.0, Ui.TEXT, HORIZONTAL_ALIGNMENT_LEFT)
	var names := tabs()
	if not tab in names:
		tab = names[0]
	var tw := (lies.size.x - (names.size() - 1) * 4) / names.size()
	Ui.slab(ci, lies, Ui.BG, 6.0, Ui.LEAN)
	var at := Motion.to(["tab", ci.get_instance_id()], float(names.find(tab)), Motion.SOFT)
	var lit := Rect2(lies.position.x + at * (tw + 4), lies.position.y, tw, lies.size.y)
	Ui.slab(ci, lit, Ui.ACCENT, 6.0, Ui.LEAN)
	Ui.bands(ci, lit, Color(1, 1, 1, 0.06), 18.0)
	for i in names.size():
		var name: String = names[i]
		var r := Rect2(lies.position.x + i * (tw + 4), lies.position.y, tw, lies.size.y)
		Ui.press(ci, r, Color(1, 1, 1, 0.0 if name == tab or not r.has_point(mouse) else 0.07), r.has_point(mouse))
		Ui.text(ci, r.get_center(), name, Ui.BODY, Color.WHITE if name == tab else Ui.MUTED)
		Ui.pop(ci)
		hits.append([r, "tab:" + name])
	var y := box.position.y + (84.0 if Ui.low else 164.0)
	var turned := Motion.since(["page", ci.get_instance_id()], tab)
	var list: Array = Settings.ALL.keys().filter(func(key: String) -> bool: return Settings.ALL[key].tab == tab and Settings.here(key) and not (Ui.low and key in OF_A_COMPUTER))
	var half := ceili(list.size() / 2.0)
	for n in list.size():
		Ui.shift(ci, Ui.arriving(turned, n % half if Ui.low else n, 1.0, 60.0))
		if Ui.low:
			var cw := (w - 28.0) / 2.0
			var at_cell := Vector2(x + (n / half) * (cw + 28.0), y + (n % half) * CELL)
			_row(ci, list[n], at_cell, Rect2(at_cell + Vector2(0, 11), Vector2(cw, 44)), screen, mouse, hits)
		else:
			_row(ci, list[n], Vector2(x, y + n * ROW), Rect2(x + w - FIELD, y + n * ROW - 16, FIELD, 32), screen, mouse, hits)
		Ui.pop(ci)
	y += (half * CELL if Ui.low else list.size() * ROW)
	if tab == "Game":
		_sample(ci, Vector2(box.get_center().x, y + (20.0 if Ui.low else 24.0)))
	if tab == "Controls":
		_keys(ci, Rect2(x, y - 8, w, 0))
	var high := Ui.thick() if Ui.low else 44.0
	var by := box.end.y - (5.0 if Ui.low else 28.0) - high
	_button(ci, Rect2(x, by, 150, high), "Defaults", "reset", mouse, hits)
	_button(ci, Rect2(x + w - 170, by, 170, high), "Back", "close", mouse, hits, true)
	Ui.pop(ci)
	hits.append_array(_grip)


## The bars and statuses over a unit as they are set, on a piece of floor, about as big as in a fight.
func _sample(ci: CanvasItem, c: Vector2) -> void:
	Ui.slot(ci, Rect2(c - Vector2(110, 28), Vector2(220, 56)), Ui.INK, Ui.BG)
	var s := Sprites.screen_scale(ci)
	var p := maxf(1.0, roundf(2.0 * s)) / s # a line of a bar
	var seen := Settings.share("bar_opacity")
	var foot := c + Vector2(0, 18)
	var bars: Array = [] if Settings.get_value("hp_bars") == "off" else [[0.7, Color("22c55e")], [1.0, Color("60a5fa")]]
	if Settings.on("energy_bars"):
		bars.append([0.5, Color("d46bf5")])
	for bar: Array in bars:
		var wide := 40.0 * p
		var at := ((foot - Vector2(wide / 2.0, 3 * p)) * s).round() / s
		ci.draw_rect(Rect2(at, Vector2(wide, 3 * p)), Color(0, 0, 0, 0.6 * seen))
		ci.draw_rect(Rect2(at + Vector2(p, p), Vector2((wide - 2 * p) * bar[0], p)), Color(bar[1], seen))
		foot.y -= 2 * p
	if Settings.on("statuses"):
		var size := maxi(5, roundi(13.0 * s))
		for i in 3:
			var at := ((foot + Vector2((i - 1.5) * (size + 1) / s, -3 * p - size / s)) * s).round() / s
			ci.draw_texture_rect(Sprites.sized(["status_slowed", "status_armor", "status_taunted"][i], size), Rect2(at, Vector2.ONE * size / s), false, Color(1, 1, 1, seen))


func _button(ci: CanvasItem, r: Rect2, name: String, action: String, mouse: Vector2, hits: Array, main := false) -> void:
	Ui.button(ci, r, name, main, r.has_point(mouse))
	hits.append([r, action])


## One setting: its name from `at` on; a slider, or a value between two arrows, in `r`.
func _row(ci: CanvasItem, key: String, at: Vector2, r: Rect2, screen: Rect2, mouse: Vector2, hits: Array) -> void:
	var def: Dictionary = Settings.ALL[key]
	var on := Settings.usable(key)
	Ui.text(ci, at, def.name, Ui.BODY, Ui.TEXT if on else Ui.FAINT, HORIZONTAL_ALIGNMENT_LEFT)
	var y := r.get_center().y
	var more := 7.0 if Ui.low else 0.0 # a thumb may miss it by
	if def.has("dial"):
		_slider(ci, key, Rect2(r.position, Vector2(r.size.x - 76, r.size.y)), screen, mouse, hits)
		Ui.text(ci, Vector2(r.end.x, y), Settings.label(key), Ui.BODY, Ui.TEXT, HORIZONTAL_ALIGNMENT_RIGHT)
		return
	if def.get("pick", []) == Settings.OFF_ON:
		_switch(ci, key, Rect2(r.position.x + 3, r.position.y + 4, 80, 36) if Ui.low else Rect2(r.end.x - 62, r.position.y + 2, 62, 28), mouse)
		hits.append([r.grow_individual(0, more, 0, more), "pick:%s:1" % key])
		return
	var side := 60.0 if Ui.low else 32.0 # an arrow
	Ui.slot(ci, Rect2(r.position + Vector2(side + 4.0, 0), r.size - Vector2(2.0 * side + 8.0, 0)), Ui.INK, Ui.BG)
	# A new value hops in from the side it was asked from.
	var fresh := Motion.pop(Motion.since(["pick", key], Settings.label(key)), 0.32)
	Ui.shift(ci, Vector2((1.0 - fresh) * 22.0 * _way * Motion.amount(), 0))
	Ui.text(ci, r.get_center(), Settings.label(key), Ui.BODY, Ui.TEXT if on else Ui.FAINT)
	Ui.pop(ci)
	for dir: int in [-1, 1]:
		var b := Rect2(r.position.x if dir < 0 else r.end.x - side, r.position.y, side, r.size.y)
		Ui.press(ci, b, Ui.button_fill(false, false, on), on and b.has_point(mouse), false, 0.0)
		_arrow(ci, b.get_center(), dir, Ui.TEXT if on else Ui.FAINT)
		Ui.pop(ci)
		if on:
			hits.append([b.grow_individual(0, more, 0, more), "pick:%s:%d" % [key, dir]])
	if on:
		hits.append([Rect2(r.position + Vector2(side + 4.0, 0), r.size - Vector2(2.0 * side + 8.0, 0)).grow_individual(0, more, 0, more), "pick:%s:1" % key])


## On or off: a knob that slides over.
func _switch(ci: CanvasItem, key: String, r: Rect2, mouse: Vector2) -> void:
	var k := Motion.to(["switch", key], float(Settings.on(key)), Motion.SOFT)
	var hot := Motion.to(["over", key], float(r.has_point(mouse)))
	Ui.slab(ci, r, Ui.BG.lerp(Ui.ACCENT, clampf(k, 0.0, 1.0)), 6.0, Ui.LEAN)
	var half := roundf(r.size.x * 0.45)
	var knob := Rect2(r.position.x + 3 + k * (r.size.x - half - 6.0), r.position.y + 3, half, r.size.y - 6)
	Ui.slab(ci, knob.grow(hot * Motion.amount()), Ui.TEXT if Settings.on(key) else Ui.FAINT, 4.0, Ui.LEAN)


## A knob on a track. While it is held it follows the pointer sideways, wherever that is on the screen.
func _slider(ci: CanvasItem, key: String, r: Rect2, screen: Rect2, mouse: Vector2, hits: Array) -> void:
	var lo: int = Settings.ALL[key].dial[0]
	var hi: int = Settings.ALL[key].dial[1]
	var from := r.position.x + KNOB.x / 2.0
	var knob := KNOB * (1.4 if Ui.low else 1.0)
	var step := (r.size.x - KNOB.x) / (hi - lo)
	var held := _held == key
	var at := Vector2(Motion.to(["knob", key], from + (Settings.get_value(key) - lo) * step, Motion.SOFT), r.get_center().y)
	Ui.slab(ci, Rect2(r.position.x, at.y - 4, r.size.x, 8), Ui.BG, 4.0)
	Ui.slab(ci, Rect2(r.position.x, at.y - 4, maxf(8.0, at.x - r.position.x), 8), Ui.ACCENT, 4.0)
	var more := Motion.to(["grip", key], 1.0 if held else 0.6 if r.has_point(mouse) else 0.0) * Motion.amount()
	Ui.slab(ci, Rect2(at - knob / 2.0, knob).grow_individual(3.0 * more, 2.0 * more, 3.0 * more, 2.0 * more), Color.WHITE if held else Ui.TEXT.darkened(0.12), 4.0, Ui.LEAN)
	var span := Rect2(screen.position.x, screen.position.y, screen.size.x, screen.size.y) if held else r.grow_individual(0, 7.0, 0, 7.0) if Ui.low else r
	for v in range(lo, hi + 1):
		var left := span.position.x if v == lo else from + (v - lo - 0.5) * step
		var right := span.end.x if v == hi else from + (v - lo + 0.5) * step
		(_grip if held else hits).append([Rect2(left, span.position.y, right - left, span.size.y), "dial:%s:%d" % [key, v]])


func _arrow(ci: CanvasItem, c: Vector2, dir: int, col: Color) -> void:
	for i in 4:
		var h := (2 * i + 1) * Ui.P
		ci.draw_rect(Ui.snapped_rect(Rect2(c.x + dir * (1.5 - i) * Ui.P - Ui.P / 2.0, c.y - h / 2.0, Ui.P, h)), col)


## The keys of the picked scheme, in two columns.
func _keys(ci: CanvasItem, at: Rect2) -> void:
	var list: Array = Settings.keys() if keys.is_empty() else keys
	var half := ceili(list.size() / 2.0)
	var cw := (at.size.x - 32) / 2.0
	for i in list.size():
		var p := at.position + Vector2((i / half) * (cw + 32), (i % half) * 24 + 12)
		Ui.text(ci, p, list[i][0], Ui.BODY, Ui.MUTED, HORIZONTAL_ALIGNMENT_LEFT)
		Ui.text(ci, p + Vector2(cw, 0), list[i][1], Ui.BODY, Ui.TEXT, HORIZONTAL_ALIGNMENT_RIGHT)
