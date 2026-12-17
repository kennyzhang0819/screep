extends Node2D
## Floating HUD drawn over the board: stats, speed and pause, the tower sidebar on the right,
## the upgrade and sell pills by a selected tower, and the end screen.
## It only emits signals and answers hit tests; main.gd turns them into sim commands.

signal speed_pressed
signal pause_pressed
signal upgrade_pressed
signal sell_pressed
signal restart_pressed
signal resume_pressed
signal quit_pressed
signal theme_pressed(index: int)

const Defs := preload("res://sim/defs.gd")
const Ui := preload("res://view/ui.gd")

const LEFT := HORIZONTAL_ALIGNMENT_LEFT
const SLOT := Vector2(66, 72)
const SLOT_GAP := 8.0
const SIDE_COLS := 2
const SIDE_PAD := 12.0
const HEAD := 22.0 # height of a group label
const SHADE := Color(0.06, 0.09, 0.16, 0.1)

var game: Node2D
var _hits: Array = [] # [Rect2, action]
var _time := 0.0


func clock() -> float:
	return _time


func advance(delta: float) -> void:
	_time += delta


# --- layout and hit tests ---

## The tower sidebar, pinned to the right edge under the buttons: each group's label, then its
## towers in two columns. Layout offsets are from the panel's top-left corner.
func _layout() -> Dictionary:
	var heads := {}
	var slots := {}
	var y := SIDE_PAD
	for group: Array in Defs.CATEGORIES:
		var kinds: Array = Defs.TOWER_ORDER.filter(func(k: String) -> bool: return Defs.TOWERS[k].cat == group[0])
		heads[group[0]] = y
		y += HEAD
		for j in kinds.size():
			slots[kinds[j]] = Vector2(SIDE_PAD + (j % SIDE_COLS) * (SLOT.x + SLOT_GAP), y + (j / SIDE_COLS) * (SLOT.y + SLOT_GAP))
		y += ceili(kinds.size() / float(SIDE_COLS)) * (SLOT.y + SLOT_GAP) + 4.0
	return {"heads": heads, "slots": slots, "h": y - 4.0 - SLOT_GAP + SIDE_PAD}


func side_rect() -> Rect2:
	var w := SIDE_COLS * SLOT.x + (SIDE_COLS - 1) * SLOT_GAP + SIDE_PAD * 2.0
	var s: Rect2 = game.screen
	return Rect2(s.end.x - 20.0 - w, s.position.y + 84.0, w, _layout().h)


func slot_rect(i: int) -> Rect2:
	var at: Vector2 = _layout().slots[Defs.TOWER_ORDER[i]]
	return Rect2(side_rect().position + at, SLOT)


func slot_at(at: Vector2) -> int:
	for i in Defs.TOWER_ORDER.size():
		if slot_rect(i).grow(SLOT_GAP / 2.0).has_point(at):
			return i
	return -1


## True where a drop should not land on the board: over the sidebar.
func blocks(at: Vector2) -> bool:
	return side_rect().grow(4.0).has_point(at)


## Returns true if the tap landed on a HUD button.
func tap(at: Vector2) -> bool:
	for i in range(_hits.size() - 1, -1, -1):
		var h: Array = _hits[i]
		if not h[0].has_point(at):
			continue
		var action: String = h[1]
		if action.begins_with("theme:"):
			theme_pressed.emit(int(action.substr(6)))
			return true
		match action:
			"speed": speed_pressed.emit()
			"pause": pause_pressed.emit()
			"upgrade": upgrade_pressed.emit()
			"sell": sell_pressed.emit()
			"restart": restart_pressed.emit()
			"resume": resume_pressed.emit()
			"quit": quit_pressed.emit()
		return true
	return false


# --- drawing ---

func _draw() -> void:
	_hits.clear()
	var sim = game.sim
	_draw_header(sim)
	_draw_side(sim)
	_draw_tower_pills(sim)
	_draw_chip()
	if sim.over():
		_draw_end(sim)
	if game.menu:
		_draw_menu()


func _stat(x: float, label: String, value: String) -> void:
	var y: float = game.screen.position.y + 18.0
	Ui.box(self, Rect2(x, y, 104, 50), 14, Ui.CARD, Ui.LINE, 1.0, SHADE, 14, Vector2(0, 4))
	Ui.text(self, Vector2(x + 14, y + 15), label.to_upper(), 10, Ui.FAINT, 600, LEFT)
	Ui.text(self, Vector2(x + 14, y + 33), value, 19, Ui.TEXT, 700, LEFT)


func _button(r: Rect2, label: String, action: String) -> void:
	Ui.box(self, r, 14, Ui.CARD, Ui.LINE, 1.0, SHADE, 14, Vector2(0, 4))
	Ui.text(self, r.get_center(), label, 15, Ui.TEXT, 600)
	_hits.append([r, action])


func _draw_header(sim) -> void:
	var s: Rect2 = game.screen
	_stat(s.position.x + 20, "Balance", "¤%d" % sim.money)
	_stat(s.position.x + 134, "Lives", str(sim.lives))
	_stat(s.position.x + 248, "Wave", "%d / %d" % [sim.wave, sim.waves.size()])
	_button(Rect2(s.end.x - 20 - 100, s.position.y + 18, 100, 50), "Resume" if game.paused else "Pause", "pause")
	_button(Rect2(s.end.x - 20 - 100 - 10 - 58, s.position.y + 18, 58, 50), "%d×" % game.speed, "speed")


func _draw_side(sim) -> void:
	var panel := side_rect()
	Ui.box(self, panel, 20, Color(Ui.CARD, 0.94), Ui.LINE, 1.0, SHADE, 18, Vector2(0, 6))
	_hits.append([panel, "panel"])
	var held: String = game.drag.get("kind", "")
	var heads: Dictionary = _layout().heads
	for group: Array in Defs.CATEGORIES:
		var at := panel.position + Vector2(SIDE_PAD + 2.0, heads[group[0]] + HEAD / 2.0)
		Ui.text(self, at, group[1].to_upper(), 10, Ui.MUTED, 700, LEFT)
	for i in Defs.TOWER_ORDER.size():
		var kind: String = Defs.TOWER_ORDER[i]
		var alpha := 1.0 if sim.can_buy(kind) else 0.4
		if kind == held:
			alpha *= 0.4
		_draw_tile(kind, slot_rect(i), alpha, "¤%d" % sim.price(kind))


## A tower tile: icon and its price under it.
func _draw_tile(kind: String, r: Rect2, alpha: float, caption: String) -> void:
	Ui.box(self, r, 14, Color(Ui.BG, 0.5 * alpha), Color(Ui.LINE, alpha), 1.0)
	Ui.emoji(self, kind, r.get_center() - Vector2(0, 9), 36.0, Color(1, 1, 1, alpha))
	Ui.text(self, Vector2(r.get_center().x, r.end.y - 13.0), caption, 12, Color(Ui.TEXT, alpha), 700)


func _draw_tower_pills(sim) -> void:
	var t: Dictionary = sim.find(game.selected_tower)
	if t.is_empty():
		return
	var pills: Array = []
	var cost: int = sim.upgrade_cost(t)
	if cost >= 0:
		pills.append(["Upgrade  ¤%d" % cost, "upgrade", sim.money >= cost])
	pills.append(["Sell  ¤%d" % sim.sell_value(t), "sell", true])
	var widths: Array = pills.map(func(p: Array) -> float: return Ui.text_w(p[0], 12, 600) + 24.0)
	var total: float = widths.reduce(func(a: float, b: float) -> float: return a + b, 0.0) + 8.0 * (pills.size() - 1)
	var c: Vector2 = game.to_hud(game.px(t.pos))
	var half: float = game.TILE * game.zoom * 0.5
	var floor_y: float = game.screen.end.y - 10.0
	var below: bool = c.y + half + 40.0 < floor_y
	c.y += (half + 22.0) * (1.0 if below else -1.0)
	var x := c.x - total / 2.0
	for i in pills.size():
		var p: Array = pills[i]
		var r := Rect2(x, c.y - 14.0, widths[i], 28)
		var main: bool = p[1] == "upgrade"
		var ok: bool = p[2]
		var fill := (Ui.ACCENT if ok else Color("b4b0f0")) if main else Ui.CARD
		Ui.box(self, r, 14, fill, Ui.CLEAR if main else Ui.LINE, 1.0, Color(0.06, 0.09, 0.16, 0.12), 12, Vector2(0, 4))
		Ui.text(self, r.get_center(), p[0], 12, Color.WHITE if main else Ui.MUTED, 600)
		_hits.append([r.grow(4), p[1]])
		x += widths[i] + 8.0


## Off the board, the tower being bought rides under the pointer as a small chip.
func _draw_chip() -> void:
	var d: Dictionary = game.drag
	if d.is_empty() or d.cell != game.NONE:
		return
	var at: Vector2 = game.to_hud(d.at)
	Ui.box(self, Rect2(at - Vector2(26, 26), Vector2(52, 52)), 14, Ui.CARD, Ui.LINE, 1.5, Color(0.06, 0.09, 0.16, 0.2), 20, Vector2(0, 8))
	Ui.emoji(self, d.kind, at, 40.0)


func _draw_end(sim) -> void:
	var b: Rect2 = game.screen
	draw_rect(b, Color(Ui.BG, 0.8))
	_hits.append([b, "modal"])
	var c := b.get_center()
	var won: bool = sim.state == "won"
	Ui.box(self, Rect2(c - Vector2(160, 84), Vector2(320, 168)), 16, Ui.CARD, Ui.LINE, 1.0, Color(0.06, 0.09, 0.16, 0.16), 34, Vector2(0, 16))
	Ui.text(self, c + Vector2(0, -44), "All waves cleared" if won else "Base overrun", 22, Ui.TEXT, 700)
	Ui.text(self, c + Vector2(0, -14), "%d lives left" % sim.lives if won else "Reached wave %d" % sim.wave, 13, Ui.MUTED, 500)
	var again := Rect2(c + Vector2(-64, 18), Vector2(128, 38))
	Ui.box(self, again, 10, Ui.ACCENT)
	Ui.text(self, again.get_center(), "Play again", 13, Color.WHITE, 600)
	_hits.append([again, "restart"])


func _draw_menu() -> void:
	var s: Rect2 = game.screen
	draw_rect(s, Color(Ui.BG, 0.82))
	_hits.append([s, "modal"])
	var c := s.get_center()
	Ui.box(self, Rect2(c - Vector2(150, 132), Vector2(300, 320)), 20, Ui.CARD, Ui.LINE, 1.0, Color(0.06, 0.09, 0.16, 0.16), 34, Vector2(0, 16))
	Ui.text(self, c + Vector2(0, -94), "Paused", 24, Ui.TEXT, 700)
	var rows := [["Resume", "resume", true], ["Restart", "restart", false], ["Quit", "quit", false]]
	for i in rows.size():
		var r := Rect2(c + Vector2(-110, -58 + i * 58), Vector2(220, 46))
		var main: bool = rows[i][2]
		Ui.box(self, r, 14, Ui.ACCENT if main else Ui.CARD, Ui.CLEAR if main else Ui.LINE, 1.0)
		Ui.text(self, r.get_center(), rows[i][0], 16, Color.WHITE if main else Ui.TEXT, 600)
		_hits.append([r, rows[i][1]])
	# One swatch per theme, showing its background and card colours.
	for i in Ui.THEMES.size():
		var t: Dictionary = Ui.THEMES[i]
		var at := c + Vector2((i - (Ui.THEMES.size() - 1) / 2.0) * 52.0, 140)
		draw_circle(at, 17, Color(t.CARD), true, -1.0, true)
		draw_circle(at, 9, Color(t.BG), true, -1.0, true)
		draw_arc(at, 17, 0.0, TAU, 40, Ui.ACCENT if i == Ui.theme else Ui.LINE, 3.0 if i == Ui.theme else 1.5, true)
		_hits.append([Rect2(at - Vector2(21, 21), Vector2(42, 42)), "theme:%d" % i])
