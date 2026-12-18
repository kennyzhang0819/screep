extends Node2D
## The level editor: draw the lane by dragging (or clicking a cell to run it there), paint props,
## erase, clear all, undo and redo, set money and lives, then play-test or save.
## The board pans with WASD or a right-drag and zooms with the wheel; a right-click erases.

const Ui := preload("res://view/ui.gd")
const Levels := preload("res://view/levels.gd")
const Thumb := preload("res://view/thumb.gd")
const Main := preload("res://view/main.gd")

signal back
signal play(room: Dictionary)

const TILE := 52.0
const TOOL := Vector2(64, 64)
const GAP := 8.0
const CARD_H := 66.0
const PROPS := ["bush", "rock", "tree", "crate", "crystal", "vault"]
const ZOOM_MIN := 0.35
const ZOOM_MAX := 2.0
const PAN_SPEED := 700.0
const MONEY_STEP := 20
const SHADE := Color(0.06, 0.09, 0.16, 0.1)

var level_id := ""
var room := {}
var tool := "path"
var cells: Array[Vector2i] = []
var props := {} # Vector2i -> kind
var zoom := 1.0
var pan := Vector2.ZERO
var screen := Rect2()
var ui: Node2D
var name_edit: LineEdit

var _undo: Array = []
var _redo: Array = []
var _stroke := {} # the snapshot taken when the press began, while a press is drawing
var _last_cell := Vector2i(1 << 30, 0)
var _hover := Vector2i(1 << 30, 0)
var _right := {} # a right press: where it began and whether it has panned
var _hits: Array = []
var _dirty := false
var _toast := ""
var _toast_t := 0.0
var _ground: Texture2D


func open(id: String) -> void:
	level_id = id
	room = Levels.load_level(id) if id != "" else {}
	if room.is_empty():
		room = Levels.blank()
		level_id = Levels.new_id() if id == "" else id
	cells = Levels.cells(room.get("path", []))
	props = {}
	for p: Array in room.get("props", []):
		props[Vector2i(int(p[1]), int(p[2]))] = p[0]
	_undo.clear()
	_redo.clear()
	_dirty = false


func _ready() -> void:
	texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	_ground = Main._make_ground()
	var layer := CanvasLayer.new()
	add_child(layer)
	ui = Node2D.new()
	ui.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	ui.draw.connect(_draw_ui)
	layer.add_child(ui)
	name_edit = LineEdit.new()
	name_edit.text = room.get("name", "")
	name_edit.max_length = 32
	name_edit.add_theme_font_override("font", Ui.font(700))
	name_edit.add_theme_font_size_override("font_size", 22)
	name_edit.add_theme_color_override("font_color", Ui.TEXT)
	name_edit.add_theme_color_override("caret_color", Ui.ACCENT)
	for state in ["normal", "focus"]:
		var box := StyleBoxFlat.new()
		box.bg_color = Ui.CARD
		box.set_corner_radius_all(16)
		box.set_border_width_all(1 if state == "normal" else 2)
		box.border_color = Ui.LINE if state == "normal" else Ui.ACCENT
		box.content_margin_left = 18
		box.content_margin_right = 18
		name_edit.add_theme_stylebox_override(state, box)
	name_edit.text_changed.connect(func(_t: String) -> void: _dirty = true)
	name_edit.text_submitted.connect(func(_t: String) -> void: name_edit.release_focus())
	layer.add_child(name_edit)
	get_viewport().size_changed.connect(_layout)
	_layout()
	fit_view()


func _layout() -> void:
	screen = get_viewport().get_visible_rect()
	name_edit.position = screen.position + Vector2(128, 18)
	name_edit.size = Vector2(260, CARD_H)


## Frames the lane and props in the open board right of the tool panel.
func fit_view() -> void:
	var area := Rect2(Vector2.ZERO, Vector2(20, 11))
	var first := true
	for c: Vector2i in cells + props.keys():
		area = Rect2(Vector2(c), Vector2.ONE) if first else area.expand(Vector2(c)).expand(Vector2(c) + Vector2.ONE)
		first = false
	area = area.grow(2.0)
	var open := Rect2(screen.position + Vector2(tools_rect().end.x + 10, 100), screen.size - Vector2(tools_rect().end.x + 30, 120))
	zoom = clampf(minf(open.size.x / (area.size.x * TILE), open.size.y / (area.size.y * TILE)), ZOOM_MIN, 1.2)
	pan = open.get_center() - area.get_center() * TILE * zoom
	_apply()


func _apply() -> void:
	position = pan
	scale = Vector2.ONE * zoom


func cell_at(board: Vector2) -> Vector2i:
	return Vector2i((board / TILE).floor())


func centre(c: Vector2i) -> Vector2:
	return (Vector2(c) + Vector2(0.5, 0.5)) * TILE


func to_room() -> Dictionary:
	var list: Array = []
	var keys: Array = props.keys()
	keys.sort_custom(func(a: Vector2i, b: Vector2i) -> bool: return a.y < b.y or (a.y == b.y and a.x < b.x))
	for c: Vector2i in keys:
		list.append([props[c], c.x, c.y])
	var name := name_edit.text.strip_edges() if name_edit else String(room.get("name", ""))
	return {"name": name if name != "" else "Untitled", "money": int(room.money), "lives": int(room.lives),
		"path": Levels.corners(cells), "props": list, "waves": room.waves}


func valid() -> bool:
	return cells.size() >= 2


func save() -> bool:
	if not valid():
		_say("Draw a lane first")
		return false
	if not Levels.save_level(level_id, to_room()):
		_say("Could not save")
		return false
	_dirty = false
	_say("Saved")
	return true


func _say(s: String) -> void:
	_toast = s
	_toast_t = 1.6


# --- editing ---

func _snap() -> Dictionary:
	return {"cells": cells.duplicate(), "props": props.duplicate()}


func _restore(s: Dictionary) -> void:
	cells = s.cells.duplicate()
	props = s.props.duplicate()
	_dirty = true


func _same(s: Dictionary) -> bool:
	return s.cells == cells and s.props == props


func undo() -> void:
	if _undo.is_empty():
		return
	_redo.append(_snap())
	_restore(_undo.pop_back())


func redo() -> void:
	if _redo.is_empty():
		return
	_undo.append(_snap())
	_restore(_redo.pop_back())


func clear_all() -> void:
	if cells.is_empty() and props.is_empty():
		return
	_undo.append(_snap())
	_redo.clear()
	cells.clear()
	props.clear()
	_dirty = true


func _begin(c: Vector2i, erase := false) -> void:
	_stroke = _snap()
	_last_cell = c
	_apply_tool(c, true, erase)


func _continue(c: Vector2i) -> void:
	if _stroke.is_empty() or c == _last_cell:
		return
	_last_cell = c
	_apply_tool(c, false, _stroke.get("erase", false))


func _end() -> void:
	if _stroke.is_empty():
		return
	var before := _stroke
	_stroke = {}
	if not _same(before):
		_undo.append({"cells": before.cells, "props": before.props})
		_redo.clear()
		_dirty = true


func _apply_tool(c: Vector2i, pressed: bool, erase: bool) -> void:
	if erase or tool == "erase":
		_stroke.erase = erase
		if props.has(c):
			props.erase(c)
		elif c in cells:
			cells.resize(cells.find(c))
		return
	if tool == "path":
		_draw_path(c, pressed)
	elif not c in cells:
		props[c] = tool


## Pressing a lane cell cuts the lane back to it; dragging back over the last cell steps back;
## anywhere else the lane runs on to the cell, turning at most once.
func _draw_path(c: Vector2i, pressed: bool) -> void:
	if cells.is_empty():
		cells.append(c)
		props.erase(c)
		return
	var at := cells.find(c)
	if at >= 0:
		if pressed:
			cells.resize(at + 1)
		elif at == cells.size() - 2:
			cells.pop_back()
		return
	for step: Vector2i in route(cells[-1], c):
		cells.append(step)
		props.erase(step)


## Cells from `from` (not included) to `to`, straight across then down or the other way round,
## whichever does not cross the lane; if both do, as far as the first one gets.
func route(from: Vector2i, to: Vector2i) -> Array[Vector2i]:
	var best: Array[Vector2i] = []
	for x_first in [true, false]:
		var out: Array[Vector2i] = []
		var c := from
		var blocked := false
		while c != to:
			var d := Vector2i(signi(to.x - c.x), 0) if (x_first and c.x != to.x) or c.y == to.y else Vector2i(0, signi(to.y - c.y))
			c += d
			if c in cells or c in out:
				blocked = true
				break
			out.append(c)
		if not blocked:
			return out
		if out.size() > best.size():
			best = out
	return best


# --- input ---

func _ui_at(at: Vector2) -> Vector2:
	return ui.get_global_transform_with_canvas().affine_inverse() * at


func _board_at(at: Vector2) -> Vector2:
	return get_global_transform_with_canvas().affine_inverse() * at


func _over_ui(at: Vector2) -> bool:
	for h: Array in _hits:
		if h[0].has_point(at):
			return true
	return tools_rect().has_point(at) or Rect2(name_edit.position, name_edit.size).has_point(at)


func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT:
		var at := _ui_at(event.position)
		if event.pressed:
			name_edit.release_focus()
			if _tap_ui(at):
				return
			if not _over_ui(at):
				_begin(cell_at(_board_at(event.position)))
		else:
			_end()
	elif event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_RIGHT:
		if event.pressed:
			_right = {"from": _ui_at(event.position), "panned": false}
		elif not _right.is_empty():
			if not _right.panned and not _over_ui(_right.from):
				_begin(cell_at(_board_at(event.position)), true)
				_end()
			_right = {}
	elif event is InputEventMouseButton and event.pressed and event.button_index in [MOUSE_BUTTON_WHEEL_UP, MOUSE_BUTTON_WHEEL_DOWN]:
		var at := _ui_at(event.position)
		var under := (at - pan) / zoom
		zoom = clampf(zoom * (1.12 if event.button_index == MOUSE_BUTTON_WHEEL_UP else 1.0 / 1.12), ZOOM_MIN, ZOOM_MAX)
		pan = at - under * zoom
		_apply()
	elif event is InputEventMouseMotion:
		var at := _ui_at(event.position)
		if not _right.is_empty():
			if _right.panned or at.distance_to(_right.from) > 6.0:
				pan += at - _right.from if not _right.panned else event.relative
				_right.panned = true
				_right.from = at
				_apply()
		_hover = Vector2i(1 << 30, 0) if _over_ui(at) else cell_at(_board_at(event.position))
		if not _stroke.is_empty() and not _over_ui(at):
			_continue(cell_at(_board_at(event.position)))
	elif event is InputEventKey and event.pressed:
		if event.keycode == KEY_Z and event.ctrl_pressed:
			if event.shift_pressed:
				redo()
			else:
				undo()
		elif event.keycode == KEY_Y and event.ctrl_pressed:
			redo()
		elif event.keycode == KEY_S and event.ctrl_pressed:
			save()
		elif event.keycode == KEY_ESCAPE and not event.echo:
			leave()


func leave() -> void:
	if _dirty and valid():
		save()
	back.emit()


func _tap_ui(at: Vector2) -> bool:
	for i in range(_hits.size() - 1, -1, -1):
		var h: Array = _hits[i]
		if not h[0].has_point(at):
			continue
		var action: String = h[1]
		if action.begins_with("tool:"):
			tool = action.substr(5)
		match action:
			"undo": undo()
			"redo": redo()
			"clear": clear_all()
			"back": leave()
			"save": save()
			"play":
				if valid():
					if _dirty:
						save()
					play.emit(to_room())
				else:
					_say("Draw a lane first")
			"money-": _bump("money", -MONEY_STEP, 0)
			"money+": _bump("money", MONEY_STEP, 0)
			"lives-": _bump("lives", -1, 1)
			"lives+": _bump("lives", 1, 1)
		return true
	return false


func _bump(key: String, by: int, low: int) -> void:
	room[key] = maxi(low, int(room[key]) + by)
	_dirty = true


func _process(delta: float) -> void:
	var keys := Vector2(
		float(Input.is_key_pressed(KEY_A)) - float(Input.is_key_pressed(KEY_D)),
		float(Input.is_key_pressed(KEY_W)) - float(Input.is_key_pressed(KEY_S)))
	if keys != Vector2.ZERO and not name_edit.has_focus() and not Input.is_key_pressed(KEY_CTRL):
		pan += keys * PAN_SPEED * delta
		_apply()
	_toast_t = maxf(0.0, _toast_t - delta)
	queue_redraw()
	ui.queue_redraw()


# --- drawing: the board ---

func _draw() -> void:
	var view := Rect2((screen.position - pan) / zoom, screen.size / zoom)
	var size := _ground.get_size()
	var from := (view.position / size).floor() * size
	var y := from.y
	while y < view.end.y:
		var x := from.x
		while x < view.end.x:
			draw_texture(_ground, Vector2(x, y))
			x += size.x
		y += size.y
	# A faint grid so cells are easy to hit.
	var lo := (view.position / TILE).floor()
	var hi := (view.end / TILE).ceil()
	var grid := PackedVector2Array()
	for gx in range(int(lo.x), int(hi.x) + 1):
		grid.append_array([Vector2(gx * TILE, lo.y * TILE), Vector2(gx * TILE, hi.y * TILE)])
	for gy in range(int(lo.y), int(hi.y) + 1):
		grid.append_array([Vector2(lo.x * TILE, gy * TILE), Vector2(hi.x * TILE, gy * TILE)])
	draw_multiline(grid, Color(Ui.LINE, 0.55), 1.0 / zoom)
	var pts := PackedVector2Array()
	for c in Levels.corners(cells):
		pts.append(centre(Vector2i(c[0], c[1])))
	Thumb.lane(self, pts, TILE * 0.8)
	# Chevrons along the lane show which way bugs walk.
	for i in range(1, cells.size() - 1, 2):
		if cells[i + 1] - cells[i] != cells[i] - cells[i - 1]:
			continue
		var d := Vector2(cells[i + 1] - cells[i - 1]).normalized()
		var c := centre(cells[i])
		var n := d.orthogonal() * TILE * 0.12
		draw_polyline(PackedVector2Array([c - d * TILE * 0.1 + n, c + d * TILE * 0.06, c - d * TILE * 0.1 - n]), Color(Ui.FAINT, 0.8), 2.0, true)
	for c: Vector2i in props:
		Ui.emoji(self, props[c], centre(c), TILE * 0.78)
	if not pts.is_empty():
		Thumb.ends(self, pts[0], pts[-1], TILE)
	_draw_hover()


func _draw_hover() -> void:
	if _hover.x == 1 << 30 or not _right.is_empty():
		return
	var r := Rect2(Vector2(_hover) * TILE, Vector2.ONE * TILE).grow(-3.0)
	if tool == "erase":
		Ui.box(self, r, 10, Color(Ui.BAD, 0.12), Ui.BAD, 2.0)
	elif tool == "path":
		if _stroke.is_empty() and not cells.is_empty() and not _hover in cells:
			for c: Vector2i in route(cells[-1], _hover):
				Ui.box(self, Rect2(Vector2(c) * TILE, Vector2.ONE * TILE).grow(-8.0), 8, Color(Ui.ACCENT, 0.16))
		Ui.box(self, r, 10, Color(Ui.ACCENT, 0.1), Ui.ACCENT, 2.0)
	elif not _hover in cells:
		Ui.emoji(self, tool, centre(_hover), TILE * 0.78, Color(1, 1, 1, 0.5))
		Ui.box(self, r, 10, Ui.CLEAR, Color(Ui.ACCENT, 0.6), 2.0)
	else:
		Ui.box(self, r, 10, Color(Ui.BAD, 0.1), Ui.BAD, 2.0)


# --- drawing: the panels ---

func tools_rect() -> Rect2:
	var rows := ceili((PROPS.size() + 2) / 2.0)
	return Rect2(screen.position + Vector2(20, 18 + CARD_H + 14), Vector2(TOOL.x * 2 + GAP + 28, 14 + rows * (TOOL.y + GAP) + 4 + 52 + GAP + 52 + 14))


func _draw_ui() -> void:
	_hits.clear()
	var s := screen
	var top := s.position.y + 18
	_button(Rect2(s.position.x + 20, top, 96, CARD_H), "Back", "back")
	_stepper(Rect2(s.position.x + 400, top, 196, CARD_H), "Money", "¤%d" % int(room.money), "money")
	_stepper(Rect2(s.position.x + 608, top, 170, CARD_H), "Lives", str(int(room.lives)), "lives")
	var play := Rect2(s.end.x - 20 - 130, top, 130, CARD_H)
	Ui.box(ui, play, 16, Ui.ACCENT if valid() else Color(Ui.ACCENT, 0.35), Ui.CLEAR, 0.0, SHADE, 14, Vector2(0, 4))
	Ui.text(ui, play.get_center(), "Play", 20, Color.WHITE, 600)
	_hits.append([play, "play"])
	_button(Rect2(play.position.x - 12 - 110, top, 110, CARD_H), "Save", "save")
	# The tool panel: lane and eraser, the props, then undo, redo and clear.
	var p := tools_rect()
	Ui.box(ui, p, 20, Ui.CARD, Ui.LINE, 1.0, SHADE, 14, Vector2(0, 4))
	var kinds := ["path", "erase"] + PROPS
	for i in kinds.size():
		var r := Rect2(p.position + Vector2(14, 14) + Vector2(i % 2, i / 2) * (TOOL + Vector2(GAP, GAP)), TOOL)
		var on: bool = tool == kinds[i]
		Ui.box(ui, r, 14, Color(Ui.ACCENT, 0.16) if on else Ui.EMPTY, Ui.ACCENT if on else Ui.CLEAR, 2.0)
		_tool_icon(kinds[i], r.get_center())
		_hits.append([r, "tool:" + kinds[i]])
	var y := p.position.y + 14 + ceili(kinds.size() / 2.0) * (TOOL.y + GAP) + 4
	var half := (p.size.x - 28 - GAP) / 2.0
	_small(Rect2(p.position.x + 14, y, half, 52), "Undo", "undo", not _undo.is_empty())
	_small(Rect2(p.position.x + 14 + half + GAP, y, half, 52), "Redo", "redo", not _redo.is_empty())
	_small(Rect2(p.position.x + 14, y + 52 + GAP, p.size.x - 28, 52), "Clear", "clear", not (cells.is_empty() and props.is_empty()), Ui.BAD)
	if _toast_t > 0.0:
		var a := minf(1.0, _toast_t / 0.3)
		var w := Ui.text_w(_toast, 18) + 40
		var r := Rect2(Vector2(s.get_center().x - w / 2.0, s.end.y - 80), Vector2(w, 48))
		Ui.box(ui, r, 14, Color(Ui.CARD, a), Color(Ui.LINE, a), 1.0)
		Ui.text(ui, r.get_center(), _toast, 18, Color(Ui.TEXT, a), 600)


func _tool_icon(kind: String, c: Vector2) -> void:
	match kind:
		"path":
			Thumb.lane(ui, PackedVector2Array([c + Vector2(-20, 14), c + Vector2(-20, -8), c + Vector2(14, -8), c + Vector2(14, 16)]), 14)
			ui.draw_circle(c + Vector2(-20, 14), 5, Ui.ACCENT, true, -1.0, true)
		"erase":
			var k := 13.0
			ui.draw_line(c + Vector2(-k, -k), c + Vector2(k, k), Ui.BAD, 5.0, true)
			ui.draw_line(c + Vector2(k, -k), c + Vector2(-k, k), Ui.BAD, 5.0, true)
		_:
			Ui.emoji(ui, kind, c, 46)


func _button(r: Rect2, label: String, action: String) -> void:
	Ui.box(ui, r, 16, Ui.CARD, Ui.LINE, 1.0, SHADE, 14, Vector2(0, 4))
	Ui.text(ui, r.get_center(), label, 20, Ui.TEXT, 600)
	_hits.append([r, action])


func _small(r: Rect2, label: String, action: String, on: bool, col := Ui.TEXT) -> void:
	Ui.box(ui, r, 12, Ui.EMPTY)
	Ui.text(ui, r.get_center(), label, 17, col if on else Color(Ui.FAINT, 0.6), 600)
	_hits.append([r, action])


func _stepper(r: Rect2, label: String, value: String, key: String) -> void:
	Ui.box(ui, r, 16, Ui.CARD, Ui.LINE, 1.0, SHADE, 14, Vector2(0, 4))
	Ui.text(ui, r.position + Vector2(18, 19), label.to_upper(), 13, Ui.FAINT, 600, HORIZONTAL_ALIGNMENT_LEFT)
	Ui.text(ui, r.position + Vector2(18, 44), value, 24, Ui.TEXT, 700, HORIZONTAL_ALIGNMENT_LEFT)
	for i in 2:
		var b := Rect2(r.end.x - 12 - 36 - (1 - i) * 42, r.position.y + 15, 36, 36)
		Ui.box(ui, b, 10, Ui.EMPTY)
		var c := b.get_center()
		ui.draw_line(c - Vector2(8, 0), c + Vector2(8, 0), Ui.TEXT, 2.5, true)
		if i == 1:
			ui.draw_line(c - Vector2(0, 8), c + Vector2(0, 8), Ui.TEXT, 2.5, true)
		_hits.append([b, key + ("+" if i == 1 else "-")])
