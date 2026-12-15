extends Node2D
## Runs the sim at a fixed tick, draws the room, and turns taps into sim commands.
## Never mutates sim state directly.

const Defs := preload("res://sim/defs.gd")
const Sim := preload("res://sim/sim.gd")
const Hud := preload("res://view/hud.gd")

const ROOM := "res://data/rooms/lights_out.json"
const TILE := 80.0
const ORIGIN := Vector2(0, 80)

const C_FLOOR_A := Color("261f3b")
const C_FLOOR_B := Color("2b2343")
const C_RUG := Color("5a3f6e")
const C_RUG_EDGE := Color("7a5a90")
const C_SELECT := Color(1, 1, 1, 0.18)
const C_FOCUS := Color("ff4d5e")
const C_MONEY := Color("ffd166")

var sim: Sim
var speed := 1
var paused := false
var selected_cell := Vector2i(-1, -1)
var selected_tower := -1
var font: Font
var hud: Hud

var _acc := 0.0
var _time := 0.0
var _floaters: Array = [] # {pos, text, color, t}
var _rings: Array = [] # {pos, radius, color, t}
var _punches: Array = [] # {from, to, t}


func _ready() -> void:
	font = ThemeDB.fallback_font
	hud = Hud.new()
	add_child(hud)
	hud.start_pressed.connect(func() -> void: sim.start_wave())
	hud.speed_pressed.connect(func() -> void: speed = speed % 3 + 1)
	hud.pause_pressed.connect(func() -> void: paused = not paused)
	hud.build_pressed.connect(_on_build)
	hud.upgrade_pressed.connect(func() -> void: sim.upgrade(selected_tower))
	hud.sell_pressed.connect(_on_sell)
	hud.close_pressed.connect(_deselect)
	hud.restart_pressed.connect(restart)
	restart()


func restart() -> void:
	sim = Sim.new()
	sim.load_file(ROOM)
	speed = 1
	paused = false
	_deselect()
	_floaters.clear()
	_rings.clear()
	_punches.clear()


func _process(delta: float) -> void:
	_time += delta
	if not paused:
		_acc += delta * speed
		var steps := 0
		while _acc >= Sim.DT and steps < 12:
			sim.step()
			_acc -= Sim.DT
			steps += 1
		_acc = minf(_acc, Sim.DT)
		_take_events()
		var fx_dt := delta * speed
		for f in _floaters:
			f.t += fx_dt
			f.pos.y -= fx_dt * 0.6
		for r in _rings:
			r.t += fx_dt
		for p in _punches:
			p.t += fx_dt
		_floaters = _floaters.filter(func(f: Dictionary) -> bool: return f.t < 1.0)
		_rings = _rings.filter(func(r: Dictionary) -> bool: return r.t < 0.35)
		_punches = _punches.filter(func(p: Dictionary) -> bool: return p.t < 0.12)
	if selected_tower != -1 and sim.find(selected_tower).is_empty():
		_deselect()
	if selected_cell != Vector2i(-1, -1) and not sim.cell_free(selected_cell):
		_deselect()
	hud.refresh(self)
	queue_redraw()


func _take_events() -> void:
	for e in sim.events:
		match e.type:
			"kill", "payout":
				_floaters.append({"pos": e.pos, "text": "+%d" % e.amount, "color": C_MONEY, "t": 0.0})
			"interest":
				_floaters.append({"pos": e.pos, "text": "+%d saved" % e.amount, "color": Color("ff9fc0"), "t": 0.0})
			"leak":
				_floaters.append({"pos": e.pos, "text": "-%d" % e.amount, "color": C_FOCUS, "t": 0.0})
			"boom":
				var col := Color("9fdcff") if e.slow else Color("ffb36b")
				_rings.append({"pos": e.pos, "radius": e.radius, "color": col, "t": 0.0})
			"punch":
				_punches.append({"from": e.from, "to": e.to, "t": 0.0})
			"build":
				_rings.append({"pos": e.pos, "radius": 0.6, "color": Color.WHITE, "t": 0.0})
	sim.events.clear()


# --- input ---

func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT:
		_tap(event.position)
		get_viewport().set_input_as_handled()
	elif event is InputEventKey and event.pressed and not event.echo:
		match event.keycode:
			KEY_SPACE:
				paused = not paused
			KEY_ESCAPE:
				_deselect()


func _tap(screen: Vector2) -> void:
	var local := (get_global_transform_with_canvas().affine_inverse() * screen - ORIGIN) / TILE
	var cell := Vector2i(floori(local.x), floori(local.y))
	if not sim.in_bounds(cell):
		_deselect()
		return
	for e in sim.enemies:
		if e.revealed and e.pos.distance_to(local) <= Defs.ENEMIES[e.kind].radius + 0.25:
			sim.set_focus(e.id)
			return
	var t := sim.tower_at(cell)
	if not t.is_empty():
		selected_tower = -1 if selected_tower == t.id else t.id
		selected_cell = Vector2i(-1, -1)
		return
	var p := sim.prop_at(cell)
	if not p.is_empty():
		sim.set_focus(p.id)
		_deselect()
		return
	if sim.cell_free(cell):
		selected_tower = -1
		selected_cell = Vector2i(-1, -1) if selected_cell == cell else cell
		return
	_deselect()


func _deselect() -> void:
	selected_cell = Vector2i(-1, -1)
	selected_tower = -1


func _on_build(kind: String) -> void:
	if sim.build(kind, selected_cell):
		selected_tower = sim.tower_at(selected_cell).id
		selected_cell = Vector2i(-1, -1)


func _on_sell() -> void:
	sim.sell(selected_tower)
	_deselect()


# --- drawing ---

func px(v: Vector2) -> Vector2:
	return ORIGIN + v * TILE


func _draw() -> void:
	_draw_floor()
	_draw_path()
	_draw_bed()
	_draw_closet()
	if selected_cell != Vector2i(-1, -1):
		draw_rect(Rect2(px(Vector2(selected_cell)), Vector2(TILE, TILE)), C_SELECT)
		draw_rect(Rect2(px(Vector2(selected_cell)), Vector2(TILE, TILE)), Color(1, 1, 1, 0.6), false, 2.0)
	for p in sim.props:
		_draw_prop(p)
	for t in sim.towers:
		if t.kind == "nightlight":
			_draw_glow(t)
	var sel := sim.find(selected_tower)
	if not sel.is_empty() and sim.tower_range(sel) > 0.0:
		draw_circle(px(sel.pos), sim.tower_range(sel) * TILE, Color(0.6, 1, 0.6, 0.12))
		draw_arc(px(sel.pos), sim.tower_range(sel) * TILE, 0, TAU, 64, Color(0.6, 1, 0.6, 0.6), 2.0)
	for t in sim.towers:
		_draw_tower(t, t.id == selected_tower)
	for e in sim.enemies:
		_draw_enemy(e)
	for s in sim.shots:
		_draw_shot(s)
	for p in _punches:
		draw_line(px(p.from), px(p.to), Color(1, 0.9, 0.5, 1.0 - p.t / 0.12), 5.0)
	for r in _rings:
		var k: float = r.t / 0.35
		draw_arc(px(r.pos), r.radius * TILE * (0.5 + 0.5 * k), 0, TAU, 32, Color(r.color, 1.0 - k), 4.0)
	_draw_focus()
	for f in _floaters:
		var a: float = 1.0 - f.t
		_text(px(f.pos) + Vector2(0, -20), f.text, 20, Color(f.color, a), true)


func _text(at: Vector2, s: String, size: int, col: Color, outline := false) -> void:
	var w := font.get_string_size(s, HORIZONTAL_ALIGNMENT_LEFT, -1, size).x
	var p := at - Vector2(w / 2.0, -size * 0.35)
	if outline:
		draw_string_outline(font, p, s, HORIZONTAL_ALIGNMENT_LEFT, -1, size, 6, Color(0, 0, 0, col.a * 0.8))
	draw_string(font, p, s, HORIZONTAL_ALIGNMENT_LEFT, -1, size, col)


func _draw_floor() -> void:
	draw_rect(Rect2(ORIGIN, Vector2(sim.cols, sim.rows) * TILE), C_FLOOR_A)
	for y in sim.rows * 2:
		if y % 2 == 1:
			draw_rect(Rect2(ORIGIN + Vector2(0, y * TILE / 2.0), Vector2(sim.cols * TILE, TILE / 2.0)), C_FLOOR_B)
		var off := (y * 3 % 5) * TILE * 0.7
		var x := off
		while x < sim.cols * TILE:
			draw_line(ORIGIN + Vector2(x, y * TILE / 2.0), ORIGIN + Vector2(x, (y + 1) * TILE / 2.0), Color(0, 0, 0, 0.25), 2.0)
			x += TILE * 3.1
	# moonlight from a window off the top-right
	var moon := PackedVector2Array([px(Vector2(7.5, 0)), px(Vector2(10.5, 0)), px(Vector2(8.5, 8)), px(Vector2(4.0, 8))])
	draw_colored_polygon(moon, Color(0.7, 0.75, 1.0, 0.05))


func _draw_path() -> void:
	for pass_i in 3:
		var half: float = [TILE * 0.44, TILE * 0.38, TILE * 0.30][pass_i]
		var col: Color = [C_RUG_EDGE, C_RUG, C_RUG.lightened(0.08)][pass_i]
		for i in range(1, sim.path.size()):
			var a := px(sim.path[i - 1])
			var b := px(sim.path[i])
			var r := Rect2(a, Vector2.ZERO).expand(b).grow(half)
			draw_rect(r, col)
	for i in range(1, sim.path.size()):
		draw_dashed_line(px(sim.path[i - 1]), px(sim.path[i]), Color(1, 1, 1, 0.1), 3.0, 12.0)


func _draw_bed() -> void:
	var head: Vector2i = sim.bed_cells[1]
	var foot: Vector2i = sim.bed_cells[0]
	var r := Rect2(px(Vector2(mini(head.x, foot.x), mini(head.y, foot.y))), Vector2.ONE * TILE).merge(
		Rect2(px(Vector2(maxi(head.x, foot.x), maxi(head.y, foot.y))), Vector2.ONE * TILE)).grow(-6)
	draw_rect(r, Color("8a6248"))
	draw_rect(r.grow(-6), Color("6f8fd8"))
	var hp := px(Vector2(head) + Vector2(0.5, 0.5))
	draw_rect(Rect2(hp - Vector2(26, 18), Vector2(52, 30)), Color("eef0ff"))
	draw_circle(hp + Vector2(0, 2), 13, Color("f4c7a1"))
	draw_arc(hp + Vector2(0, 2), 13, PI, TAU, 12, Color("5a3a2a"), 7.0)
	draw_line(hp + Vector2(-6, 6), hp + Vector2(-2, 6), Color("3a2a2a"), 2.0)
	draw_line(hp + Vector2(2, 6), hp + Vector2(6, 6), Color("3a2a2a"), 2.0)
	for i in 3:
		var z := hp + Vector2(24 + i * 8, -4 - i * 9 - sin(_time * 2 + i) * 2)
		_text(z, "z", 14 + i * 3, Color(1, 1, 1, 0.5))
	draw_rect(Rect2(r.position + Vector2(6, r.size.y * 0.55), Vector2(r.size.x - 12, 8)), Color("5876c0"))


func _draw_closet() -> void:
	var r := Rect2(px(Vector2(sim.spawn_cell)), Vector2(TILE, TILE)).grow(-4)
	draw_rect(r.grow(4), Color("2a1d18"))
	draw_rect(r, Color("6b4a3a"))
	var glow := 0.55 + 0.3 * sin(_time * 3.0)
	var gap := Rect2(r.position + Vector2(r.size.x * 0.46, 6), Vector2(r.size.x * 0.12, r.size.y - 12))
	draw_rect(gap.grow(6), Color(0.75, 0.3, 1.0, glow * 0.3))
	draw_rect(gap, Color(0.8, 0.4, 1.0, glow))
	draw_rect(Rect2(r.position + Vector2(6, 6), Vector2(r.size.x * 0.4 - 6, r.size.y - 12)), Color("7d5a47"))
	draw_rect(Rect2(r.position + Vector2(r.size.x * 0.6, 6), Vector2(r.size.x * 0.4 - 6, r.size.y - 12)), Color("7d5a47"))
	draw_circle(gap.position + Vector2(-6, gap.size.y / 2), 3, Color("d8b46a"))
	draw_circle(gap.end + Vector2(6, -gap.size.y / 2), 3, Color("d8b46a"))


func _bar(center: Vector2, frac: float, w: float) -> void:
	var r := Rect2(center - Vector2(w / 2, 0), Vector2(w, 6))
	draw_rect(r.grow(1), Color(0, 0, 0, 0.7))
	draw_rect(Rect2(r.position, Vector2(w * clampf(frac, 0, 1), 6)), Color("7ee081").lerp(Color("ff5d5d"), 1.0 - frac))


func _draw_prop(p: Dictionary) -> void:
	var c := px(p.pos)
	var s := TILE
	match p.kind:
		"sock":
			var col := Color("e07a8f")
			draw_rect(Rect2(c + Vector2(-8, -22), Vector2(16, 28)), col)
			draw_rect(Rect2(c + Vector2(-8, -2), Vector2(28, 14)), col)
			draw_rect(Rect2(c + Vector2(-8, -22), Vector2(16, 6)), Color.WHITE)
			draw_rect(Rect2(c + Vector2(-8, -10), Vector2(16, 4)), Color("f6d36b"))
		"books":
			var cols := [Color("c0504d"), Color("4f81bd"), Color("9bbb59"), Color("f2b84b")]
			for i in 4:
				var w := s * (0.62 - i * 0.06)
				var r := Rect2(c + Vector2(-w / 2 + (i % 2) * 4 - 2, 16 - i * 11), Vector2(w, 10))
				draw_rect(r, cols[i])
				draw_line(r.position + Vector2(4, 5), r.position + Vector2(r.size.x - 4, 5), Color(1, 1, 1, 0.35), 1.0)
		"toybox":
			var r := Rect2(c - Vector2(s * 0.36, s * 0.26), Vector2(s * 0.72, s * 0.56))
			draw_rect(r, Color("c46f3c"))
			draw_rect(Rect2(r.position - Vector2(4, 8), Vector2(r.size.x + 8, 12)), Color("e08a4f"))
			_star(c + Vector2(0, 6), 11, Color("ffe17a"))
		"laundry":
			var blobs := [[-0.45, 0.2, 0.42, "7aa2d8"], [0.35, 0.25, 0.45, "e8e2d0"], [-0.1, -0.3, 0.42, "d98c6a"],
				[0.45, -0.35, 0.3, "8fcf9a"], [-0.5, -0.4, 0.28, "c79ad6"], [0.0, 0.45, 0.35, "f0c75e"]]
			for b in blobs:
				draw_circle(c + Vector2(b[0], b[1]) * s, b[2] * s, Color(b[3]).darkened(0.25))
				draw_circle(c + Vector2(b[0], b[1]) * s + Vector2(-3, -3), b[2] * s * 0.88, Color(b[3]))
	if p.hp < p.max_hp:
		_bar(c + Vector2(0, -p.size.y * s / 2.0 + 2), p.hp / p.max_hp, 46 * p.size.x)


func _star(c: Vector2, r: float, col: Color) -> void:
	var pts := PackedVector2Array()
	for i in 10:
		var a := -PI / 2 + i * PI / 5
		pts.append(c + Vector2(cos(a), sin(a)) * (r if i % 2 == 0 else r * 0.45))
	draw_colored_polygon(pts, col)


func _draw_glow(t: Dictionary) -> void:
	var r := sim.tower_range(t) * TILE
	var flick := 0.06 + (0.03 * sin(_time * 5.0) if t.active else 0.0)
	draw_circle(px(t.pos), r, Color(1, 0.85, 0.45, flick))
	draw_circle(px(t.pos), r * 0.55, Color(1, 0.85, 0.45, flick * 0.8))


func _draw_tower(t: Dictionary, selected: bool) -> void:
	var c := px(t.pos)
	draw_circle(c + Vector2(0, 6), 30, Color(0, 0, 0, 0.35))
	draw_circle(c, 30, Color("4a4066") if not selected else Color("6a5c94"))
	draw_arc(c, 30, 0, TAU, 32, Color("8a7bb8"), 2.0)
	match t.kind:
		"slingshot":
			draw_line(c + Vector2(0, 18), c + Vector2(0, 2), Color("8b5a2b"), 6.0)
			draw_line(c + Vector2(0, 4), c + Vector2(-12, -16), Color("8b5a2b"), 6.0)
			draw_line(c + Vector2(0, 4), c + Vector2(12, -16), Color("8b5a2b"), 6.0)
			var pull := 6.0 if t.cd > 0.4 else 0.0
			draw_polyline(PackedVector2Array([c + Vector2(-12, -16), c + Vector2(0, -8 + pull), c + Vector2(12, -16)]), Color("e05a5a"), 3.0)
		"bubble":
			draw_line(c + Vector2(-10, 16), c + Vector2(6, -6), Color("d8d0f0"), 4.0)
			draw_arc(c + Vector2(10, -11), 11, 0, TAU, 20, Color("d8d0f0"), 3.0)
			draw_circle(c + Vector2(10, -11), 9, Color(0.6, 0.85, 1.0, 0.35))
			draw_circle(c + Vector2(-12, -14), 5, Color(0.6, 0.85, 1.0, 0.5))
		"mortar":
			draw_circle(c, 20, Color("6d7280"))
			draw_circle(c + Vector2(0, -4), 12, Color("22252c"))
			draw_circle(c + Vector2(-5, -9), 4, Color(1, 1, 1, 0.35))
		"robot":
			var bob := sin(_time * 10.0) * 2.0 if t.active else 0.0
			var r := Rect2(c + Vector2(-15, -16 + bob), Vector2(30, 30))
			draw_rect(r, Color("b9c3cf"))
			draw_rect(Rect2(r.position + Vector2(5, 7), Vector2(20, 9)), Color("2a2f3a"))
			draw_circle(r.position + Vector2(10, 11), 3, Color("ff6b6b"))
			draw_circle(r.position + Vector2(20, 11), 3, Color("ff6b6b"))
			draw_line(c + Vector2(15, 0 + bob), c + Vector2(24, 0 + bob), Color("d8b46a"), 4.0)
			draw_line(c + Vector2(24, -6 + bob), c + Vector2(24, 6 + bob), Color("d8b46a"), 4.0)
		"nightlight":
			draw_rect(Rect2(c + Vector2(-8, 6), Vector2(16, 10)), Color("e8e2d0"))
			draw_circle(c + Vector2(0, -4), 15, Color("fff0a8") if t.active else Color("f2df8a"))
			draw_circle(c + Vector2(0, -4), 22, Color(1, 0.9, 0.5, 0.25))
		"piggy":
			draw_circle(c + Vector2(0, 2), 19, Color("f7a8c4"))
			draw_circle(c + Vector2(15, 0), 8, Color("f48fb1"))
			draw_circle(c + Vector2(13, -1), 2, Color("b55d7c"))
			draw_circle(c + Vector2(17, -1), 2, Color("b55d7c"))
			draw_circle(c + Vector2(5, -6), 2.5, Color("3a2a3a"))
			draw_colored_polygon(PackedVector2Array([c + Vector2(-6, -16), c + Vector2(2, -24), c + Vector2(4, -14)]), Color("f48fb1"))
			draw_rect(Rect2(c + Vector2(-6, -18), Vector2(10, 3)), Color("8a4a60"))
			_text(c + Vector2(0, -42), "%d" % int(t.bank), 16, Color("ffc6dc"), true)
	for i in t.level + 1:
		draw_circle(c + Vector2((i - t.level / 2.0) * 10, 24), 4, Color("ffd166"))


func _draw_enemy(e: Dictionary) -> void:
	var def: Dictionary = Defs.ENEMIES[e.kind]
	var c := px(e.pos)
	var r: float = def.radius * TILE
	var wob := sin(_time * 8.0 + e.id) * 2.0
	var alpha := 1.0 if e.revealed else 0.22
	var col := Color.WHITE
	match e.kind:
		"crawler": col = Color("7bd389")
		"skitter": col = Color("f2c14e")
		"shellback": col = Color("8d99ae")
		"shade": col = Color("6b4c9a")
		"splitter": col = Color("ef6f6c")
		"moth": col = Color("c9b6e4")
		"boogeyman": col = Color("3d2c5e")
	col.a = alpha
	if def.get("flying", false):
		c.y -= 10 + wob
		draw_circle(px(e.pos) + Vector2(0, 8), r * 0.7, Color(0, 0, 0, 0.25 * alpha))
		var flap := absf(sin(_time * 16.0 + e.id)) * 0.6 + 0.4
		draw_colored_polygon(PackedVector2Array([c, c + Vector2(-r * 1.5, -r * flap), c + Vector2(-r * 1.2, r * 0.6)]), Color(col, alpha * 0.8))
		draw_colored_polygon(PackedVector2Array([c, c + Vector2(r * 1.5, -r * flap), c + Vector2(r * 1.2, r * 0.6)]), Color(col, alpha * 0.8))
	else:
		draw_circle(c + Vector2(0, r * 0.6), r * 0.9, Color(0, 0, 0, 0.25 * alpha))
	if e.kind == "shellback":
		draw_circle(c, r, col)
		draw_arc(c, r * 0.7, PI * 1.1, PI * 1.9, 12, Color(0.3, 0.33, 0.4, alpha), 5.0)
		draw_arc(c, r, 0, TAU, 24, Color(0.25, 0.28, 0.35, alpha), 4.0)
	elif e.kind == "boogeyman":
		draw_circle(c, r, col)
		for i in 7:
			var a := PI + i * PI / 6.0
			draw_line(c + Vector2(cos(a), sin(a)) * r * 0.8, c + Vector2(cos(a), sin(a)) * (r + 8 + wob), col, 5.0)
	else:
		draw_circle(c + Vector2(0, wob * 0.5), r, col)
		if e.kind == "skitter":
			for i in 3:
				var y := -4.0 + i * 5.0
				draw_line(c + Vector2(-r, y), c + Vector2(-r - 7, y + wob), col, 2.0)
				draw_line(c + Vector2(r, y), c + Vector2(r + 7, y - wob), col, 2.0)
		if e.kind == "splitter":
			draw_line(c + Vector2(0, -r), c + Vector2(0, r), Color(0.5, 0.15, 0.15, alpha), 2.0)
	if e.slow > 0.0:
		draw_arc(c, r + 4, 0, TAU, 24, Color(0.6, 0.85, 1.0, 0.8 * alpha), 3.0)
	var eye := r * 0.32
	var look: Vector2 = e.dir * eye * 0.35
	var eye_col := Color("ff3b3b") if e.kind == "boogeyman" else Color.WHITE
	for sx in [-1, 1]:
		var ep := c + Vector2(sx * r * 0.38, -r * 0.15)
		draw_circle(ep, eye, Color(eye_col, alpha))
		draw_circle(ep + look, eye * 0.5, Color(0.05, 0.05, 0.1, alpha))
	if e.hp < e.max_hp and e.revealed:
		_bar(c + Vector2(0, -r - 12), e.hp / e.max_hp, maxf(36.0, r * 2.0))


func _draw_shot(s: Dictionary) -> void:
	match s.kind:
		"slingshot":
			draw_circle(px(s.pos), 5, Color("c9c2b5"))
		"bubble":
			draw_circle(px(s.pos), 9, Color(0.6, 0.85, 1.0, 0.35))
			draw_arc(px(s.pos), 9, 0, TAU, 16, Color(0.8, 0.95, 1.0, 0.9), 2.0)
		"mortar":
			var k: float = minf(1.0, s.t / s.flight)
			var lift := sin(PI * k) * TILE * 0.9
			draw_circle(px(s.pos), 6, Color(0, 0, 0, 0.3))
			draw_circle(px(s.pos) - Vector2(0, lift), 8, Color("5ec8e5"))
			draw_circle(px(s.pos) - Vector2(2, lift + 2), 3, Color(1, 1, 1, 0.6))


func _draw_focus() -> void:
	var f := sim.find(sim.focus_id)
	if f.is_empty():
		return
	var top: float = (f.size.y / 2.0 * TILE) if f.has("size") else Defs.ENEMIES[f.kind].radius * TILE + 14
	var c := px(f.pos) - Vector2(0, top + 14 + sin(_time * 6.0) * 4.0)
	draw_colored_polygon(PackedVector2Array([c + Vector2(-11, -12), c + Vector2(11, -12), c + Vector2(0, 4)]), C_FOCUS)
	draw_polyline(PackedVector2Array([c + Vector2(-11, -12), c + Vector2(11, -12), c + Vector2(0, 4), c + Vector2(-11, -12)]), Color(0.3, 0, 0), 2.0)
