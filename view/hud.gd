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
const SLOT := Vector2(82, 84)
const SLOT_GAP := 8.0
const SIDE_COLS := 3
const SIDE_PAD := 14.0
const HEAD := 26.0 # height of a group label
const CARD_H := 66.0 # stat cards and top buttons
const PILL := Vector2(200, 46) # upgrade and sell buttons
const PILL_GAP := 18.0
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
	return Rect2(s.end.x - 20.0 - w, s.position.y + 18.0 + CARD_H + 14.0, w, _layout().h)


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
	Ui.box(self, Rect2(x, y, 144, CARD_H), 16, Ui.CARD, Ui.LINE, 1.0, SHADE, 14, Vector2(0, 4))
	Ui.text(self, Vector2(x + 18, y + 19), label.to_upper(), 13, Ui.FAINT, 600, LEFT)
	Ui.text(self, Vector2(x + 18, y + 44), value, 26, Ui.TEXT, 700, LEFT)


func _button(r: Rect2, label: String, action: String) -> void:
	Ui.box(self, r, 16, Ui.CARD, Ui.LINE, 1.0, SHADE, 14, Vector2(0, 4))
	Ui.text(self, r.get_center(), label, 20, Ui.TEXT, 600)
	_hits.append([r, action])


func _draw_header(sim) -> void:
	var s: Rect2 = game.screen
	_stat(s.position.x + 20, "Balance", "¤%d" % sim.money)
	_stat(s.position.x + 176, "Lives", str(sim.lives))
	_stat(s.position.x + 332, "Wave", "%d / %d" % [sim.wave, sim.waves.size()])
	_button(Rect2(s.end.x - 20 - 130, s.position.y + 18, 130, CARD_H), "Resume" if game.paused else "Pause", "pause")
	_button(Rect2(s.end.x - 20 - 130 - 12 - 76, s.position.y + 18, 76, CARD_H), "%d×" % game.speed, "speed")


func _draw_side(sim) -> void:
	var panel := side_rect()
	Ui.box(self, panel, 20, Color(Ui.CARD, 0.94), Ui.LINE, 1.0, SHADE, 18, Vector2(0, 6))
	_hits.append([panel, "panel"])
	var held: String = game.drag.get("kind", "")
	var heads: Dictionary = _layout().heads
	for group: Array in Defs.CATEGORIES:
		var at := panel.position + Vector2(SIDE_PAD + 2.0, heads[group[0]] + HEAD / 2.0)
		Ui.text(self, at, group[1].to_upper(), 13, Ui.MUTED, 700, LEFT)
	for i in Defs.TOWER_ORDER.size():
		var kind: String = Defs.TOWER_ORDER[i]
		var alpha := 1.0 if sim.can_buy(kind) else 0.4
		if kind == held:
			alpha *= 0.4
		_draw_tile(kind, slot_rect(i), alpha, "¤%d" % sim.price(kind))


## A tower tile: icon and its price under it.
func _draw_tile(kind: String, r: Rect2, alpha: float, caption: String) -> void:
	Ui.box(self, r, 16, Color(Ui.BG, 0.5 * alpha), Color(Ui.LINE, alpha), 1.0)
	Ui.emoji(self, kind, r.get_center() - Vector2(0, 11), 44.0, Color(1, 1, 1, alpha))
	Ui.text(self, Vector2(r.get_center().x, r.end.y - 14.0), caption, 15, Color(Ui.TEXT, alpha), 700)


## Where the upgrade and sell buttons for the selected tower go: stacked, upgrade nearest the
## tower and sell a clear gap further out, so repeated upgrade taps never land on sell. The
## upgrade slot stays put at the top level too.
func pill_rects() -> Dictionary:
	var t: Dictionary = game.sim.find(game.selected_tower)
	if t.is_empty():
		return {}
	var c: Vector2 = game.to_hud(game.px(t.pos))
	var half: float = game.TILE * game.zoom * 0.5
	var need := PILL.y * 2.0 + PILL_GAP + 14.0
	var down: bool = c.y + half + need < game.screen.end.y - 10.0
	var sign := 1.0 if down else -1.0
	var first := c.y + sign * (half + 14.0 + PILL.y / 2.0)
	var second := first + sign * (PILL.y + PILL_GAP)
	var x := c.x - PILL.x / 2.0
	return {
		"upgrade": Rect2(x, first - PILL.y / 2.0, PILL.x, PILL.y),
		"sell": Rect2(x, second - PILL.y / 2.0, PILL.x, PILL.y),
	}


func _draw_tower_pills(sim) -> void:
	var rects := pill_rects()
	if rects.is_empty():
		return
	var t: Dictionary = sim.find(game.selected_tower)
	var cost: int = sim.upgrade_cost(t)
	var up: Rect2 = rects.upgrade
	var shade := Color(0.06, 0.09, 0.16, 0.14)
	if cost >= 0:
		var ok: bool = sim.money >= cost
		Ui.box(self, up, 16, Ui.ACCENT if ok else Color("b4b0f0"), Ui.CLEAR, 0.0, shade, 12, Vector2(0, 4))
		Ui.text(self, up.get_center(), "Upgrade  ¤%d" % cost, 17, Color.WHITE, 700)
	else:
		Ui.box(self, up, 16, Ui.CARD, Ui.LINE, 1.0, shade, 12, Vector2(0, 4))
		Ui.text(self, up.get_center(), "Max level", 17, Ui.FAINT, 700)
	_hits.append([up.grow(4), "upgrade"])
	var sell: Rect2 = rects.sell
	Ui.box(self, sell, 16, Ui.CARD, Ui.LINE, 1.0, shade, 12, Vector2(0, 4))
	Ui.text(self, sell.get_center(), "Sell  ¤%d" % sim.sell_value(t), 17, Ui.MUTED, 700)
	_hits.append([sell.grow(4), "sell"])


## Off the board, the tower being bought rides under the pointer as a small chip.
func _draw_chip() -> void:
	var d: Dictionary = game.drag
	if d.is_empty() or d.cell != game.NONE:
		return
	var at: Vector2 = game.to_hud(d.at)
	Ui.box(self, Rect2(at - Vector2(32, 32), Vector2(64, 64)), 16, Ui.CARD, Ui.LINE, 1.5, Color(0.06, 0.09, 0.16, 0.2), 20, Vector2(0, 8))
	Ui.emoji(self, d.kind, at, 50.0)


func _draw_end(sim) -> void:
	var b: Rect2 = game.screen
	draw_rect(b, Color(Ui.BG, 0.8))
	_hits.append([b, "modal"])
	var c := b.get_center()
	var won: bool = sim.state == "won"
	Ui.box(self, Rect2(c - Vector2(210, 110), Vector2(420, 220)), 20, Ui.CARD, Ui.LINE, 1.0, Color(0.06, 0.09, 0.16, 0.16), 34, Vector2(0, 16))
	Ui.text(self, c + Vector2(0, -58), "All waves cleared" if won else "Base overrun", 30, Ui.TEXT, 700)
	Ui.text(self, c + Vector2(0, -18), "%d lives left" % sim.lives if won else "Reached wave %d" % sim.wave, 18, Ui.MUTED, 500)
	var again := Rect2(c + Vector2(-90, 26), Vector2(180, 54))
	if game.in_app:
		again.position.x -= 98
		var back := Rect2(c + Vector2(8, 26), Vector2(180, 54))
		Ui.box(self, back, 14, Ui.CARD, Ui.LINE, 1.0)
		Ui.text(self, back.get_center(), game.exit_label, 18, Ui.TEXT, 600)
		_hits.append([back, "quit"])
	Ui.box(self, again, 14, Ui.ACCENT)
	Ui.text(self, again.get_center(), "Play again", 18, Color.WHITE, 600)
	_hits.append([again, "restart"])


func _draw_menu() -> void:
	var s: Rect2 = game.screen
	draw_rect(s, Color(Ui.BG, 0.82))
	_hits.append([s, "modal"])
	var c := s.get_center()
	Ui.box(self, Rect2(c - Vector2(190, 180), Vector2(380, 420)), 24, Ui.CARD, Ui.LINE, 1.0, Color(0.06, 0.09, 0.16, 0.16), 34, Vector2(0, 16))
	Ui.text(self, c + Vector2(0, -132), "Paused", 32, Ui.TEXT, 700)
	var rows := [["Resume", "resume", true], ["Restart", "restart", false], [game.exit_label if game.in_app else "Quit", "quit", false]]
	for i in rows.size():
		var r := Rect2(c + Vector2(-140, -86 + i * 76), Vector2(280, 60))
		var main: bool = rows[i][2]
		Ui.box(self, r, 16, Ui.ACCENT if main else Ui.CARD, Ui.CLEAR if main else Ui.LINE, 1.0)
		Ui.text(self, r.get_center(), rows[i][0], 21, Color.WHITE if main else Ui.TEXT, 600)
		_hits.append([r, rows[i][1]])
	# One swatch per theme, showing its background and card colours.
	for i in Ui.THEMES.size():
		var t: Dictionary = Ui.THEMES[i]
		var at := c + Vector2((i - (Ui.THEMES.size() - 1) / 2.0) * 68.0, 186)
		draw_circle(at, 23, Color(t.CARD), true, -1.0, true)
		draw_circle(at, 12, Color(t.BG), true, -1.0, true)
		draw_arc(at, 23, 0.0, TAU, 40, Ui.ACCENT if i == Ui.theme else Ui.LINE, 3.5 if i == Ui.theme else 1.5, true)
		_hits.append([Rect2(at - Vector2(28, 28), Vector2(56, 56)), "theme:%d" % i])
