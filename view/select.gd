extends Node2D
## The level list: a card per campaign level with its layout drawn small, its stars, and a lock
## until the level before is beaten. In "edit" mode every level is open, a tap opens the editor,
## and a last card makes a new level. The wheel scrolls when there are more than fit.

const Ui := preload("res://view/ui.gd")
const Levels := preload("res://view/levels.gd")
const Thumb := preload("res://view/thumb.gd")
const Sprites := preload("res://view/sprites.gd")
const Fluent := preload("res://view/fluent.gd")
const SquadDefs := preload("res://sim/squad_defs.gd")

signal back
signal picked(id: String) # "" in edit mode means a new level

const CARD := Vector2(280, 232)
const GAP := 24.0
const SHADE := Color(0.06, 0.09, 0.16, 0.1)

var mode := "play" # play, edit or squad
var screen := Rect2()
var _hits: Array = []
var _rooms := {}
var _scroll := 0.0
var _hover := Vector2.INF
var _time := 0.0


func _ready() -> void:
	texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	for id: String in _ids():
		_rooms[id] = Levels.squad_map(id) if mode == "squad" else Levels.load_level(id)


func _ids() -> Array:
	return Levels.squad_ids() if mode == "squad" else Levels.ids()


func _key(id: String) -> String:
	return ("squad:" + id) if mode == "squad" else id


func _process(delta: float) -> void:
	_time += delta
	screen = get_viewport().get_visible_rect()
	queue_redraw()


func cards() -> Array:
	var list: Array = _ids()
	if mode == "edit":
		list.append("")
	return list


func _grid() -> Dictionary:
	var cols := maxi(1, int((screen.size.x - 80 + GAP) / (CARD.x + GAP)))
	var w := cols * CARD.x + (cols - 1) * GAP
	return {"cols": cols, "x": screen.get_center().x - w / 2.0, "y": screen.position.y + 128}


func card_rect(i: int) -> Rect2:
	var g := _grid()
	return Rect2(Vector2(g.x + (i % g.cols) * (CARD.x + GAP), g.y + (i / g.cols) * (CARD.y + GAP) - _scroll), CARD)


func _unhandled_input(event: InputEvent) -> void:
	var at: Vector2 = get_global_transform_with_canvas().affine_inverse() * (event.position if event is InputEventMouse else Vector2.ZERO)
	if event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT:
		tap(at)
	elif event is InputEventMouseButton and event.pressed and event.button_index in [MOUSE_BUTTON_WHEEL_UP, MOUSE_BUTTON_WHEEL_DOWN]:
		var last := card_rect(cards().size() - 1)
		var most := maxf(0.0, last.end.y + _scroll + 40 - screen.end.y)
		_scroll = clampf(_scroll + (60.0 if event.button_index == MOUSE_BUTTON_WHEEL_DOWN else -60.0), 0.0, most)
	elif event is InputEventMouseMotion:
		_hover = at
	elif event is InputEventKey and event.pressed and event.keycode == KEY_ESCAPE:
		back.emit()


func tap(at: Vector2) -> void:
	for h: Array in _hits:
		if h[0].has_point(at):
			if h[1] == "back":
				back.emit()
			else:
				picked.emit(h[1])
			return


func _draw() -> void:
	_hits.clear()
	draw_rect(screen, Ui.BG)
	var top := screen.position.y + 18
	var b := Rect2(screen.position.x + 20, top, 96, 66)
	Ui.box(self, b, 16, Ui.CARD, Ui.LINE, 1.0, SHADE, 14, Vector2(0, 4))
	Ui.text(self, b.get_center(), "Back", 20, Ui.TEXT, 600)
	Ui.text(self, Vector2(screen.get_center().x, top + 33), {"edit": "Create", "squad": "Squad"}.get(mode, "Levels"), 32, Ui.TEXT, 700)
	var list := cards()
	for i in list.size():
		var r := card_rect(i)
		if r.end.y < screen.position.y + 100 or r.position.y > screen.end.y:
			continue
		_card(r, list[i], i)
	_hits.append([b, "back"])


func _card(r: Rect2, id: String, i: int) -> void:
	var open := mode == "edit" or Levels.opened(_ids(), i, "squad:" if mode == "squad" else "")
	var hot := open and r.has_point(_hover)
	var lift := Vector2(0, -3) if hot else Vector2.ZERO
	r.position += lift
	Ui.box(self, r, 20, Ui.CARD, Ui.ACCENT if hot else Ui.LINE, 2.0 if hot else 1.0, SHADE, 18, Vector2(0, 6))
	var pic := Rect2(r.position + Vector2(12, 12), Vector2(r.size.x - 24, 156))
	Ui.box(self, pic, 14, Ui.GROUND_LO.lerp(Ui.GROUND_HI, 0.5))
	if id == "":
		var c := pic.get_center()
		draw_line(c - Vector2(22, 0), c + Vector2(22, 0), Ui.ACCENT, 5.0, true)
		draw_line(c - Vector2(0, 22), c + Vector2(0, 22), Ui.ACCENT, 5.0, true)
		Ui.text(self, Vector2(r.get_center().x, r.end.y - 34), "New level", 20, Ui.TEXT, 700)
		_hits.append([r, ""])
		return
	var room: Dictionary = _rooms.get(id, {})
	if mode == "squad":
		Thumb.rows(self, room.get("rows", []), pic.grow(-10))
		_packs(pic, room.get("packs", SquadDefs.PACK_IDS))
	else:
		Thumb.draw(self, room, pic.grow(-10))
	if not open:
		Ui.box(self, pic, 14, Color(Ui.BG, 0.6))
		_lock(pic.get_center())
	Ui.text(self, Vector2(r.position.x + 18, r.end.y - 42), "%d  %s" % [i + 1, room.get("name", id)], 19, Ui.TEXT if open else Ui.FAINT, 700, HORIZONTAL_ALIGNMENT_LEFT)
	var got := Levels.stars(_key(id))
	for k in 3:
		_star(Vector2(r.end.x - 74 + k * 24, r.end.y - 20), 10, k < got)
	if open:
		_hits.append([r, id])


## A squad map's unit packs: one small tile each, with the pack's emoji, along the picture's top.
func _packs(pic: Rect2, packs: Array) -> void:
	for i in packs.size():
		var p: Dictionary = SquadDefs.PACKS.get(packs[i], {})
		var r := Rect2(pic.end.x - 8 - (packs.size() - i) * 34, pic.position.y + 8, 30, 30)
		Ui.box(self, r, 8, Ui.CARD, Ui.LINE, 1.0)
		var t := Fluent.texture(Sprites.glyph(p.get("icon", "")), 22.0 * Sprites.screen_scale(self))
		if t != null:
			draw_texture_rect(t, Rect2(r.get_center() - Vector2(11, 11), Vector2(22, 22)), false)


func _star(c: Vector2, rad: float, on: bool) -> void:
	var pts := PackedVector2Array()
	for k in 10:
		var a := -PI / 2.0 + k * PI / 5.0
		pts.append(c + Vector2(cos(a), sin(a)) * (rad if k % 2 == 0 else rad * 0.45))
	if on:
		draw_colored_polygon(pts, Color("fbbf24"))
	pts.append(pts[0])
	draw_polyline(pts, Color("d97706") if on else Ui.LINE, 1.5, true)


func _lock(c: Vector2) -> void:
	draw_arc(c + Vector2(0, -6), 11, PI, TAU, 20, Ui.MUTED, 4.0, true)
	draw_line(c + Vector2(-11, -6), c + Vector2(-11, 2), Ui.MUTED, 4.0)
	draw_line(c + Vector2(11, -6), c + Vector2(11, 2), Ui.MUTED, 4.0)
	Ui.box(self, Rect2(c + Vector2(-17, 0), Vector2(34, 26)), 6, Ui.MUTED)
	draw_circle(c + Vector2(0, 12), 3.5, Ui.BG)
