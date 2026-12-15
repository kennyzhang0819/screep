extends Node2D
## Floating HUD drawn over the room: money/lives, wave pill, round buttons, the build tray,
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
const CARD := Vector2(104, 116)

var game: Node2D
var _hits: Array = [] # [Rect2, action, arg]
var _tray_t := 0.0
var _time := 0.0


func _ready() -> void:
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
	_hits.append([r, action, arg])


func _icon(name: String, center: Vector2, size: float, tint := Color.WHITE) -> void:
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
	var sim = game.sim
	_draw_top(sim)
	_draw_tower_bubbles(sim)
	_draw_tray(sim)
	if sim.towers.is_empty() and sim.wave == 0 and _tray_t == 0.0:
		var r := Rect2(640 - 190, 650, 380, 50)
		Art.panel(self, r, Color(0.11, 0.08, 0.16, 0.85), 25, 4)
		Art.text(self, r.get_center(), "Tap the floor to build a toy", 24, CREAM, 8)
	if sim.state in ["won", "lost"]:
		_draw_end(sim)


func _draw_top(sim) -> void:
	_icon("ui_coin", Vector2(40, 38), 54)
	Art.text(self, Vector2(72, 38), str(sim.money), 36, GOLD, 11, HORIZONTAL_ALIGNMENT_LEFT)
	_icon("ui_heart", Vector2(40, 94), 48)
	Art.text(self, Vector2(72, 94), str(sim.lives), 32, Color("ff9fb0"), 10, HORIZONTAL_ALIGNMENT_LEFT)

	var pill := Rect2(640 - 105, 10, 210, 48)
	Art.panel(self, pill, Color(0.11, 0.08, 0.16, 0.85), 24, 4)
	Art.text(self, pill.get_center(), "Wave %d / %d" % [sim.wave, sim.waves.size()], 26, CREAM, 8)

	_button("ui_btn_resume" if game.paused else "ui_btn_pause", Vector2(1236, 44), 72, "pause")
	_button("ui_btn_speed%d" % game.speed, Vector2(1158, 44), 72, "speed")
	var can_start: bool = sim.state in ["build", "between"]
	_button("ui_btn_play", Vector2(1066, 48), 90, "start", can_start)
	if sim.state == "between":
		Art.text(self, Vector2(1066, 92), "%d" % ceili(sim.gap_timer), 24, CREAM, 8)
	var nxt: int = sim.wave + (1 if can_start else 0)
	var preview: Array = sim.wave_preview(nxt) if can_start else []
	for i in preview.size():
		var g: Array = preview[i]
		var c := Vector2(984 - i * 74, 48)
		_icon("enemy_" + g[0], c, 62)
		Art.text(self, c + Vector2(18, 22), "x%d" % int(g[1]), 20, CREAM, 7)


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
	if up_at.y < 70 or sell_at.y > 680:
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


func _draw_tray(sim) -> void:
	if _tray_t <= 0.0:
		return
	var kinds: Array = Defs.TOWER_ORDER
	var w: float = kinds.size() * (CARD.x + 10) + 30
	var h := CARD.y + 30
	var cell: Vector2i = game.selected_cell
	var at_top := cell != Vector2i(-1, -1) and cell.y >= 5
	var k := 1.0 - pow(1.0 - _tray_t, 3.0)
	var y: float = lerpf(-h, 74, k) if at_top else lerpf(720, 720 - h - 10, k)
	var panel := Rect2(640 - w / 2, y, w, h)
	Art.panel(self, panel, Color(0.16, 0.11, 0.22, 0.94), 26, 5)
	_hit(panel, "tray")
	for i in kinds.size():
		var kind: String = kinds[i]
		var cost: int = Defs.TOWERS[kind].cost[0]
		var ok: bool = sim.money >= cost
		var r := Rect2(panel.position + Vector2(20 + i * (CARD.x + 10), 15), CARD)
		var tint := Color.WHITE if ok else Color(0.6, 0.55, 0.65)
		draw_texture_rect(Art.tex("ui_card"), r, false, tint)
		var c := r.position + Vector2(CARD.x / 2, 46)
		_icon("plate_1", c + Vector2(0, 4), 78, tint)
		_icon("tower_" + kind, c + Vector2(0, -10), 74, tint)
		_icon("ui_coin", r.position + Vector2(24, CARD.y - 20), 26)
		Art.text(self, r.position + Vector2(40, CARD.y - 20), str(cost), 22, GOLD if ok else Color("ff7a8a"), 7, HORIZONTAL_ALIGNMENT_LEFT)
		if not ok:
			_icon("ui_no", r.position + Vector2(CARD.x - 20, 20), 30)
		else:
			_hit(r, "build", kind)


func _draw_end(sim) -> void:
	draw_rect(Rect2(0, 0, 1280, 720), Color(0.05, 0.03, 0.08, 0.55))
	var r := Rect2(640 - 240, 170, 480, 340)
	Art.panel(self, r, Color("2a1f3d"), 30, 6)
	var won: bool = sim.state == "won"
	Art.text(self, r.position + Vector2(240, 60), "Sweet dreams!" if won else "The kid woke up!", 40, GOLD if won else Color("ff9fb0"), 12)
	for i in 3:
		var lit: bool = i < sim.stars()
		var pop := 1.0 + (0.08 * sin(_time * 5.0 + i) if lit else 0.0)
		_icon("ui_star" if lit else "ui_star_empty", r.position + Vector2(240 + (i - 1) * 110, 160 - (16 if i == 1 else 0)), 100 * pop)
	_hit(Rect2(0, 0, 1280, 720), "modal")
	_button("ui_btn_again", r.position + Vector2(240, 270), 96, "restart")
