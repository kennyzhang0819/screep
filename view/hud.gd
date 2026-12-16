extends Node2D
## Floating HUD drawn over the room: money, score/wave, round buttons, the build ring,
## the upgrade/sell bubbles next to a selected tower, and the end screen.
## It only emits signals; main.gd turns them into sim commands.

signal start_pressed
signal speed_pressed
signal pause_pressed
signal build_pressed(kind: String)
signal upgrade_pressed
signal sell_pressed
signal close_pressed
signal restart_pressed

const Defs := preload("res://sim/defs.gd")
const Art := preload("res://view/art.gd")

const CREAM := Color("fff1d6")
const GOLD := Color("ffd35a")
const RING_R := 102.0
const RING_BTN := 74.0

var game: Node2D
var _offset := Vector2.ZERO
var _hits: Array = [] # [Rect2, action, arg]
var _tray_t := 0.0
var _time := 0.0


func _ready() -> void:
	material = Art.ink_material()
	texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS


func _process(delta: float) -> void:
	_time += delta
	var open: bool = game.selected_cell != Vector2i(-1, -1)
	_tray_t = move_toward(_tray_t, 1.0 if open else 0.0, delta * 7.0)


## Returns true if the tap landed on the HUD.
func tap(at: Vector2) -> bool:
	for i in range(_hits.size() - 1, -1, -1):
		var h: Array = _hits[i]
		if not h[0].has_point(at):
			continue
		match h[1]:
			"edit": game.open_editor()
			"map": game.next_room()
			"start": start_pressed.emit()
			"speed": speed_pressed.emit()
			"pause": pause_pressed.emit()
			"build": build_pressed.emit(h[2])
			"upgrade": upgrade_pressed.emit()
			"sell": sell_pressed.emit()
			"restart": restart_pressed.emit()
		return true
	return false


func _hit(r: Rect2, action: String, arg := "") -> void:
	_hits.append([Rect2(r.position + _offset, r.size), action, arg])


func _icon(name: String, center: Vector2, size: float, tint := Color.WHITE) -> void:
	if name.begins_with("enemy_") or name.begins_with("tower_"):
		Art.inked(self,name,Rect2(center-Vector2.ONE*size/2,Vector2.ONE*size),tint)
		return
	var t := Art.tex(name)
	if t:
		draw_texture_rect(t, Rect2(center - Vector2(size, size) / 2, Vector2(size, size)), false, tint)


func _button(name: String, center: Vector2, size: float, action: String, enabled := true) -> void:
	var press := 1.0 + sin(_time * 4.0) * 0.03 if enabled and action == "start" else 1.0
	_icon(name, center, size * press, Color.WHITE if enabled else Color(0.55, 0.55, 0.6, 0.8))
	if enabled:
		_hit(Rect2(center - Vector2(size, size) / 2, Vector2(size, size)), action)


func _draw() -> void:
	_hits.clear()
	if game.editor:
		game.editor.draw(self)
		return
	var sim = game.sim
	_draw_top(sim)
	_draw_tower_bubbles(sim)
	_draw_ring(sim)
	if sim.state in ["won", "lost"]:
		_draw_end(sim)


func _triangle(c: Vector2) -> void:
	var pts := PackedVector2Array([c+Vector2(-14,-21), c+Vector2(20,0), c+Vector2(-14,21), c+Vector2(-14,-21)])
	draw_colored_polygon(pts, Color("65ed22"))
	draw_polyline(pts, Color.BLACK, 4, true)


func _draw_top(sim) -> void:
	var shrine: Vector2 = game.ORIGIN + Vector2(sim.bed_cells[0]) * game.TILE
	shrine.y = game.ORIGIN.y + (mini(sim.bed_cells[0].y, sim.bed_cells[-1].y) + sim.bed_cells.size() - 0.04) * game.TILE
	shrine.y = minf(704,shrine.y)
	shrine.x += game.TILE * 0.5
	Art.panel(self, Rect2(shrine - Vector2(30, 14), Vector2(60, 28)), Color(0,0,0,0.52), 14, 0)
	Art.text(self, shrine, str(sim.lives), 23, Color("35ff43"), 5)
	_offset.y = game.screen.position.y
	draw_set_transform(_offset)
	_icon("ui_coin", Vector2(54, 36), 48)
	Art.text(self, Vector2(86, 36), str(sim.money), 34, Color.WHITE, 8, HORIZONTAL_ALIGNMENT_LEFT)
	Art.text(self, Vector2(640, 19), "Score %d" % sim.score, 29, Color.WHITE, 7)
	Art.text(self, Vector2(640, 52), "Wave %d/%d" % [sim.wave, sim.waves.size()], 28, Color("f2e513"), 7)
	var edit_rect := Rect2(302,14,132,44)
	Art.panel(self,edit_rect,Color("544037"),12,2)
	Art.text(self,edit_rect.get_center(),"Edit map  E",18,CREAM,4)
	_hit(edit_rect,"edit")
	var map_rect := Rect2(302,66,132,40)
	Art.panel(self,map_rect,Color("544037"),12,2)
	Art.text(self,map_rect.get_center(),"Next map  M",18,CREAM,4)
	_hit(map_rect,"map")
	Art.text(self, Vector2(1158, 36), "X%d" % game.speed, 38, Color("ffee23"), 6)
	_hit(Rect2(1120, 0, 76, 76), "speed")
	# One button: start the next wave when idle, otherwise pause/resume.
	var can_start: bool = sim.state in ["build", "between"]
	if game.paused:
		_triangle(Vector2(1235, 37))
		_hit(Rect2(1196, 0, 84, 76), "pause")
	elif can_start:
		_triangle(Vector2(1235, 37))
		_hit(Rect2(1196, 0, 84, 76), "start")
	else:
		for x in [1220,1240]:
			draw_line(Vector2(x+5, 16), Vector2(x-2, 57), Color.BLACK, 18, true)
			draw_line(Vector2(x+5, 19), Vector2(x-2, 54), Color("f42b21"), 11, true)
		_hit(Rect2(1196, 0, 84, 76), "pause")
	if sim.state == "between" and not game.paused:
		Art.text(self, Vector2(1235, 84), "%d" % ceili(sim.gap_timer), 24, CREAM, 8)

	_offset = Vector2.ZERO
	draw_set_transform(Vector2.ZERO)


func _tower_center(t: Dictionary) -> Vector2:
	return game.ORIGIN + t.pos * game.TILE


func _draw_tower_bubbles(sim) -> void:
	var t: Dictionary = sim.find(game.selected_tower)
	if t.is_empty():
		return
	var c := _tower_center(t)
	var off: float = game.TILE * 0.98
	var up_at := c + Vector2(0, -off)
	var sell_at := c + Vector2(0, off)
	if up_at.y < game.screen.position.y + 80 or sell_at.y > game.screen.end.y - 40:
		up_at = c + Vector2(-off, 0)
		sell_at = c + Vector2(off, 0)
	var cost: int = sim.upgrade_cost(t)
	if cost < 0:
		_icon("ui_btn_max", up_at, 66, Color(1, 1, 1, 0.9))
	else:
		var ok: bool = sim.money >= cost
		_button("ui_btn_up", up_at, 70, "upgrade", ok)
		_price(up_at + Vector2(0, -44), cost, ok)
	_button("ui_btn_sell", sell_at, 62, "sell")
	_price(sell_at + Vector2(0, 40), sim.sell_value(t), true)


func _price(center: Vector2, amount: int, ok: bool) -> void:
	var s := str(amount)
	var w := ThemeDB.fallback_font.get_string_size(s, HORIZONTAL_ALIGNMENT_LEFT, -1, 22).x
	var r := Rect2(center - Vector2((w + 40) / 2, 15), Vector2(w + 40, 30))
	Art.panel(self, r, Color(0.11, 0.08, 0.16, 0.9), 15, 3)
	_icon("ui_coin", r.position + Vector2(16, 15), 24)
	Art.text(self, r.position + Vector2(29, 15), s, 22, GOLD if ok else Color("ff7a8a"), 6, HORIZONTAL_ALIGNMENT_LEFT)


## Tower choices in a ring around the tapped tile, pulled inward near screen edges.
func _draw_ring(sim) -> void:
	if _tray_t <= 0.0 or game.selected_cell == Vector2i(-1, -1):
		return
	var tile: float = game.TILE
	var cell := Vector2(game.selected_cell) + Vector2(0.5, 0.5)
	var c: Vector2 = game.ORIGIN + cell * tile
	var reach := RING_R + RING_BTN * 0.5 + 30.0
	var area: Rect2 = game.screen.grow(-reach)
	var hub := c.clamp(area.position, area.end) if area.has_area() else c
	var k := 1.0 - pow(1.0 - _tray_t, 3.0)
	var kinds: Array = Defs.TOWER_ORDER
	draw_arc(hub, RING_R * k, 0, TAU, 64, Color(0.1, 0.06, 0.08, 0.35), RING_BTN * 0.9)
	for i in kinds.size():
		var kind: String = kinds[i]
		var cost: int = Defs.TOWERS[kind].cost[0]
		var ok: bool = sim.money >= cost
		var a := -PI / 2.0 + TAU * i / kinds.size()
		var at := hub + Vector2.from_angle(a) * RING_R * k
		var size := RING_BTN * k
		var tint := Color.WHITE if ok else Color(0.6, 0.55, 0.65)
		Art.panel(self, Rect2(at - Vector2.ONE * size / 2, Vector2.ONE * size), Color("a77552") * tint, size / 2, 3)
		_icon("tower_%s_1_base" % kind, at, size * 1.15, tint)
		_icon("tower_%s_1_head" % kind, at, size * 1.15, tint)
		if _tray_t < 1.0:
			continue
		var side := -1.0 if sin(a) < -0.1 else 1.0
		_price(at + Vector2(0, side * (size * 0.5 + 6)), cost, ok)
		if ok:
			_hit(Rect2(at - Vector2.ONE * size / 2, Vector2.ONE * size), "build", kind)


func _draw_end(sim) -> void:
	draw_rect(game.screen, Color(0.05, 0.03, 0.08, 0.55))
	var r := Rect2(640 - 240, 170, 480, 340)
	Art.panel(self, r, Color("2a1f3d"), 30, 6)
	var won: bool = sim.state == "won"
	Art.text(self, r.position + Vector2(240, 60), "Grove saved!" if won else "Shrine fallen!", 40, GOLD if won else Color("ff9fb0"), 12)
	for i in 3:
		var lit: bool = i < sim.stars()
		var pop := 1.0 + (0.08 * sin(_time * 5.0 + i) if lit else 0.0)
		_icon("ui_star" if lit else "ui_star_empty", r.position + Vector2(240 + (i - 1) * 110, 160 - (16 if i == 1 else 0)), 100 * pop)
	_hit(game.screen, "modal")
	_button("ui_btn_again", r.position + Vector2(240, 270), 96, "restart")
