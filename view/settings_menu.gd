extends RefCounted
## The settings page, drawn over the title page and the pause menu alike. Its owner draws it, hands
## it the action under a click, and closes it on "close".

const Ui := preload("res://view/ui.gd")
const Settings := preload("res://view/settings.gd")
const Sprites := preload("res://view/sprites.gd")

const SIZE := Vector2(660, 580)
const ROW := 42.0
const FIELD := 270.0 # the width of a setting's control

var open := false
var tab := "Video"
var keys: Array = [] # [what, key] pairs to list under Controls in place of a run's own


## Runs a button of the page; false when `action` is not one of its own.
func act(action: String) -> bool:
	var parts := action.split(":")
	match parts[0]:
		"settings": open = true
		"close": open = false
		"tab": tab = parts[1]
		"reset": Settings.reset(tab)
		"pick": Settings.cycle(parts[1], int(parts[2]))
		"dial":
			# Dragging along a dial asks for the same step many times over.
			if Settings.get_value(parts[1]) != int(parts[2]):
				Settings.put(parts[1], int(parts[2]))
		_: return false
	return true


func draw(ci: CanvasItem, screen: Rect2, mouse: Vector2, hits: Array) -> void:
	ci.draw_rect(screen, Color(Ui.BG, 0.82))
	hits.append([screen, "modal"])
	var box := Rect2(screen.get_center() - SIZE / 2.0, SIZE)
	Ui.panel(ci, box)
	Ui.text(ci, Vector2(box.get_center().x, box.position.y + 32), "Settings", Ui.HEAD, Ui.TEXT)
	var x := box.position.x + 28
	var w := SIZE.x - 56
	var tw := (w - 3 * 8) / Settings.TABS.size()
	for i in Settings.TABS.size():
		var name: String = Settings.TABS[i]
		_button(ci, Rect2(x + i * (tw + 8), box.position.y + 60, tw, 40), name, "tab:" + name, mouse, hits, name == tab)
	var y := box.position.y + 136
	for key: String in Settings.ALL:
		if Settings.ALL[key].tab == tab:
			_row(ci, key, x, y, w, mouse, hits)
			y += ROW
	if tab == "Game":
		_sample(ci, Vector2(box.get_center().x, box.end.y - 48))
	if tab == "Controls":
		_keys(ci, Rect2(x, y - 8, w, 0))
	var by := box.end.y - 28 - 40
	_button(ci, Rect2(x, by, 140, 40), "Defaults", "reset", mouse, hits)
	_button(ci, Rect2(x + w - 140, by, 140, 40), "Back", "close", mouse, hits, true)


## The bars and statuses over a unit as they are set, on a piece of floor, about as big as in a fight.
func _sample(ci: CanvasItem, c: Vector2) -> void:
	Ui.slot(ci, Rect2(c - Vector2(110, 28), Vector2(220, 56)), Ui.INK, Color("3a3431"))
	var s := Sprites.screen_scale(ci)
	var p := maxf(1.0, roundf(2.0 * Settings.share("bar_size") * s)) / s # a line of a bar
	var seen := Settings.share("bar_opacity")
	var foot := c + Vector2(0, 18)
	if Settings.get_value("hp_bars") != "off":
		for bar: Array in [[0.7, Color("22c55e")], [1.0, Color("60a5fa")]]:
			var wide := 40.0 * p
			var at := ((foot - Vector2(wide / 2.0, 3 * p)) * s).round() / s
			ci.draw_rect(Rect2(at, Vector2(wide, 3 * p)), Color(0, 0, 0, 0.6 * seen))
			ci.draw_rect(Rect2(at + Vector2(p, p), Vector2((wide - 2 * p) * bar[0], p)), Color(bar[1], seen))
			foot.y -= 2 * p
	if Settings.on("statuses"):
		var size := maxi(5, roundi(13.0 * Settings.share("status_size") * s))
		for i in 3:
			var at := ((foot + Vector2((i - 1.5) * (size + 1) / s, -3 * p - size / s)) * s).round() / s
			ci.draw_texture_rect(Sprites.sized(["status_slowed", "status_armor", "status_taunted"][i], size), Rect2(at, Vector2.ONE * size / s), false, Color(1, 1, 1, Settings.share("status_opacity")))


func _button(ci: CanvasItem, r: Rect2, name: String, action: String, mouse: Vector2, hits: Array, main := false) -> void:
	Ui.button(ci, r, name, main, r.has_point(mouse))
	hits.append([r, action])


## One setting: its name on the left; a dial, or a value between two arrows, on the right.
func _row(ci: CanvasItem, key: String, x: float, y: float, w: float, mouse: Vector2, hits: Array) -> void:
	var def: Dictionary = Settings.ALL[key]
	var on := Settings.usable(key)
	Ui.text(ci, Vector2(x, y), def.name, Ui.BODY, Ui.TEXT if on else Ui.FAINT, HORIZONTAL_ALIGNMENT_LEFT)
	var r := Rect2(x + w - FIELD, y - 16, FIELD, 32)
	if def.has("dial"):
		var now: int = Settings.get_value(key)
		var lo: int = def.dial[0]
		# A dial that goes down to nothing has no step for it: the space before the first one is 0.
		var first := maxi(1, lo)
		var n: int = def.dial[1] - first + 1
		var step := (FIELD - 78) / n
		if lo == 0:
			hits.append([Rect2(r.position.x - 24, r.position.y, 24, r.size.y), "dial:%s:0" % key])
		for i in n:
			var s := Rect2(r.position + Vector2(i * step, 4), Vector2(step - 3, 24))
			Ui.slot(ci, s, Ui.INK, Ui.ACCENT if first + i <= now else Ui.EMPTY)
			hits.append([Rect2(s.position.x, r.position.y, step, r.size.y), "dial:%s:%d" % [key, first + i]])
		Ui.text(ci, Vector2(r.end.x, y), Settings.label(key), Ui.BODY, Ui.TEXT, HORIZONTAL_ALIGNMENT_RIGHT)
		return
	Ui.slot(ci, Rect2(r.position + Vector2(36, 0), r.size - Vector2(72, 0)))
	Ui.text(ci, r.get_center(), Settings.label(key), Ui.BODY, Ui.TEXT if on else Ui.FAINT)
	for dir: int in [-1, 1]:
		var b := Rect2(r.position.x if dir < 0 else r.end.x - 32, r.position.y, 32, 32)
		Ui.button(ci, b, "", false, on and b.has_point(mouse), on)
		_arrow(ci, b.get_center() - Vector2(0, Ui.P if on else 0.0), dir, Ui.TEXT if on else Ui.FAINT)
		if on:
			hits.append([b, "pick:%s:%d" % [key, dir]])
	if on:
		hits.append([Rect2(r.position + Vector2(36, 0), r.size - Vector2(72, 0)), "pick:%s:1" % key])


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
