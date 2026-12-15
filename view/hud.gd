extends CanvasLayer
## Top bar, side panel (build / tower info) and the end screen. Built in code.
## Emits signals; main.gd turns them into sim commands.

const Defs := preload("res://sim/defs.gd")
const Sim := preload("res://sim/sim.gd")

signal start_pressed
signal speed_pressed
signal pause_pressed
signal build_pressed(kind: String)
signal upgrade_pressed
signal sell_pressed
signal close_pressed
signal restart_pressed

const BG := Color("17132a")
const PANEL := Color("201a38")
const ACCENT := Color("ffd166")
const TEXT := Color("ece6ff")
const MUTED := Color("9a90c0")

var money_label: Label
var lives_label: Label
var wave_label: Label
var next_label: Label
var start_button: Button
var speed_button: Button
var pause_button: Button
var side: VBoxContainer
var end_panel: PanelContainer
var end_title: Label
var end_stars: StarRow

var _side_key := ""
var _build_buttons := {}
var _upgrade_button: Button
var _sell_button: Button
var _tower_stats: Label


func _ready() -> void:
	var root := Control.new()
	root.set_anchors_preset(Control.PRESET_FULL_RECT)
	root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	root.theme = _make_theme()
	add_child(root)

	var top := Panel.new()
	top.position = Vector2.ZERO
	top.size = Vector2(1280, 80)
	top.add_theme_stylebox_override("panel", _box(BG, 0))
	root.add_child(top)
	var bar := HBoxContainer.new()
	bar.position = Vector2(20, 0)
	bar.size = Vector2(1240, 80)
	bar.add_theme_constant_override("separation", 28)
	top.add_child(bar)
	money_label = _label(bar, "", 30, ACCENT)
	lives_label = _label(bar, "", 26, Color("ff8fa3"))
	var mid := VBoxContainer.new()
	mid.alignment = BoxContainer.ALIGNMENT_CENTER
	mid.add_theme_constant_override("separation", 0)
	bar.add_child(mid)
	wave_label = _label(mid, "", 24, TEXT)
	next_label = _label(mid, "", 16, MUTED)
	var spacer := Control.new()
	spacer.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	bar.add_child(spacer)
	start_button = _button(bar, "Start", func() -> void: start_pressed.emit())
	start_button.custom_minimum_size = Vector2(170, 56)
	speed_button = _button(bar, "x1", func() -> void: speed_pressed.emit())
	speed_button.custom_minimum_size = Vector2(70, 56)
	pause_button = _button(bar, "Pause", func() -> void: pause_pressed.emit())
	pause_button.custom_minimum_size = Vector2(110, 56)
	for b in [start_button, speed_button, pause_button]:
		b.size_flags_vertical = Control.SIZE_SHRINK_CENTER

	var side_bg := Panel.new()
	side_bg.position = Vector2(960, 80)
	side_bg.size = Vector2(320, 640)
	side_bg.add_theme_stylebox_override("panel", _box(PANEL, 0))
	root.add_child(side_bg)
	side = VBoxContainer.new()
	side.position = Vector2(16, 16)
	side.size = Vector2(288, 608)
	side.add_theme_constant_override("separation", 5)
	side_bg.add_child(side)

	end_panel = PanelContainer.new()
	end_panel.add_theme_stylebox_override("panel", _box(Color(0.08, 0.06, 0.15, 0.95), 18, ACCENT))
	end_panel.position = Vector2(290, 220)
	end_panel.size = Vector2(380, 280)
	end_panel.visible = false
	root.add_child(end_panel)
	var ev := VBoxContainer.new()
	ev.alignment = BoxContainer.ALIGNMENT_CENTER
	ev.add_theme_constant_override("separation", 18)
	end_panel.add_child(ev)
	end_title = _label(ev, "", 30, TEXT)
	end_title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	end_title.autowrap_mode = TextServer.AUTOWRAP_WORD
	end_stars = StarRow.new()
	end_stars.custom_minimum_size = Vector2(340, 60)
	ev.add_child(end_stars)
	var again := _button(ev, "Play again", func() -> void: restart_pressed.emit())
	again.custom_minimum_size = Vector2(200, 56)
	again.size_flags_horizontal = Control.SIZE_SHRINK_CENTER


func refresh(game: Node2D) -> void:
	var sim: Sim = game.sim
	money_label.text = "$ %d" % sim.money
	lives_label.text = "Lives %d" % sim.lives
	wave_label.text = "Wave %d / %d" % [sim.wave, sim.waves.size()]
	var nxt := sim.wave + (1 if sim.state in ["build", "between"] else 0)
	var preview := sim.wave_preview(nxt)
	next_label.text = ("Next: " + ", ".join(preview.map(func(g: Array) -> String:
		return "%d %s" % [int(g[1]), Defs.ENEMIES[g[0]].name]))) if not preview.is_empty() and nxt > sim.wave else ""
	match sim.state:
		"build":
			start_button.text = "Start wave"
			start_button.disabled = false
		"between":
			start_button.text = "Next (%d)" % ceili(sim.gap_timer)
			start_button.disabled = false
		_:
			start_button.text = "Wave %d" % sim.wave
			start_button.disabled = true
	speed_button.text = "x%d" % game.speed
	pause_button.text = "Play" if game.paused else "Pause"
	end_panel.visible = sim.state in ["won", "lost"]
	if end_panel.visible:
		end_title.text = "The kid slept through the night!" if sim.state == "won" else "The kid woke up!"
		end_stars.count = sim.stars()
		end_stars.queue_redraw()
	_refresh_side(game, sim)


func _refresh_side(game: Node2D, sim: Sim) -> void:
	var t := sim.find(game.selected_tower)
	var key := "help"
	if not t.is_empty():
		key = "tower:%d" % t.id
	elif game.selected_cell != Vector2i(-1, -1):
		key = "build"
	if key != _side_key:
		_side_key = key
		for c in side.get_children():
			c.queue_free()
		_build_buttons.clear()
		match key:
			"help": _show_help()
			"build": _show_build()
			_: _show_tower(t)
	if key == "build":
		for kind in _build_buttons:
			_build_buttons[kind].disabled = sim.money < Defs.TOWERS[kind].cost[0]
	elif not t.is_empty():
		var def: Dictionary = Defs.TOWERS[t.kind]
		var up := sim.upgrade_cost(t)
		_upgrade_button.text = "Max level" if up < 0 else "Upgrade  $%d" % up
		_upgrade_button.disabled = up < 0 or sim.money < up
		_sell_button.text = ("Cash out  $%d" if t.kind == "piggy" else "Sell  $%d") % sim.sell_value(t)
		_tower_stats.text = _stats(t, def)


func _show_help() -> void:
	_label(side, "Lights Out", 26, ACCENT)
	var l := _label(side, "Nightmares crawl out of the closet and head for the bed.\n\n" +
		"Tap an empty floor tile to build a toy.\n\nTap clutter or a monster to focus fire on it. " +
		"Clutter pays out when it breaks and frees the floor.\n\nSpace pauses.", 18, TEXT)
	l.autowrap_mode = TextServer.AUTOWRAP_WORD
	l.custom_minimum_size.x = 288


func _show_build() -> void:
	_label(side, "Build", 24, ACCENT)
	for kind in Defs.TOWER_ORDER:
		var def: Dictionary = Defs.TOWERS[kind]
		var b := _button(side, "%s   $%d" % [def.name, def.cost[0]], func() -> void: build_pressed.emit(kind))
		b.alignment = HORIZONTAL_ALIGNMENT_LEFT
		b.custom_minimum_size = Vector2(288, 42)
		_build_buttons[kind] = b
		var d := _label(side, def.desc, 13, MUTED)
		d.autowrap_mode = TextServer.AUTOWRAP_WORD
		d.custom_minimum_size.x = 288
	_button(side, "Close", func() -> void: close_pressed.emit()).custom_minimum_size = Vector2(288, 40)


func _show_tower(t: Dictionary) -> void:
	var def: Dictionary = Defs.TOWERS[t.kind]
	_label(side, "%s  L%d" % [def.name, t.level + 1], 26, ACCENT)
	var d := _label(side, def.desc, 16, MUTED)
	d.autowrap_mode = TextServer.AUTOWRAP_WORD
	d.custom_minimum_size.x = 288
	_tower_stats = _label(side, "", 18, TEXT)
	_upgrade_button = _button(side, "", func() -> void: upgrade_pressed.emit())
	_upgrade_button.custom_minimum_size = Vector2(288, 52)
	_sell_button = _button(side, "", func() -> void: sell_pressed.emit())
	_sell_button.custom_minimum_size = Vector2(288, 44)
	_button(side, "Close", func() -> void: close_pressed.emit()).custom_minimum_size = Vector2(288, 40)


func _stats(t: Dictionary, def: Dictionary) -> String:
	var lv: int = t.level
	match t.kind:
		"piggy":
			return "Holds $%d\nInterest %d%% per wave\nCap $%d" % [int(t.bank), int(def.interest[lv] * 100), def.cap[lv]]
		"nightlight":
			return "Burn %d / s\nRange %.1f" % [def.dps[lv], def.range[lv]]
		_:
			var s := "Damage %d\nShots %.1f / s\nRange %.1f" % [def.dmg[lv], def.rate[lv], def.range[lv]]
			if def.has("slow"):
				s += "\nSlow %d%%" % int(def.slow[lv] * 100)
			if def.has("splash"):
				s += "\nSplash %.1f" % def.splash[lv]
			return s


# --- widgets ---

func _label(parent: Node, text: String, size: int, col: Color) -> Label:
	var l := Label.new()
	l.text = text
	l.add_theme_font_size_override("font_size", size)
	l.add_theme_color_override("font_color", col)
	l.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	parent.add_child(l)
	return l


func _button(parent: Node, text: String, on_press: Callable) -> Button:
	var b := Button.new()
	b.text = text
	b.focus_mode = Control.FOCUS_NONE
	b.pressed.connect(on_press)
	parent.add_child(b)
	return b


func _box(col: Color, radius: int, border := Color.TRANSPARENT) -> StyleBoxFlat:
	var s := StyleBoxFlat.new()
	s.bg_color = col
	s.set_corner_radius_all(radius)
	if border.a > 0.0:
		s.set_border_width_all(3)
		s.border_color = border
	s.content_margin_left = 14
	s.content_margin_right = 14
	s.content_margin_top = 10
	s.content_margin_bottom = 10
	return s


func _make_theme() -> Theme:
	var th := Theme.new()
	th.default_font_size = 20
	th.set_stylebox("normal", "Button", _box(Color("3b3166"), 12))
	th.set_stylebox("hover", "Button", _box(Color("4d4183"), 12))
	th.set_stylebox("pressed", "Button", _box(Color("2c2450"), 12))
	th.set_stylebox("disabled", "Button", _box(Color("2a2442"), 12))
	th.set_color("font_color", "Button", TEXT)
	th.set_color("font_hover_color", "Button", Color.WHITE)
	th.set_color("font_pressed_color", "Button", ACCENT)
	th.set_color("font_disabled_color", "Button", Color("6a6290"))
	return th


class StarRow:
	extends Control
	var count := 0

	func _draw() -> void:
		for i in 3:
			var c := Vector2(size.x / 2 + (i - 1) * 70, size.y / 2)
			var pts := PackedVector2Array()
			for k in 10:
				var a := -PI / 2 + k * PI / 5
				pts.append(c + Vector2(cos(a), sin(a)) * (28.0 if k % 2 == 0 else 12.0))
			draw_colored_polygon(pts, Color("ffd166") if i < count else Color("3b3166"))
