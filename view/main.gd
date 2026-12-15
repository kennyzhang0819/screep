extends Node2D
## Runs the sim at a fixed tick, draws the room from sprites, and turns taps into sim commands.
## Never mutates sim state directly.

const Defs := preload("res://sim/defs.gd")
const Sim := preload("res://sim/sim.gd")
const Hud := preload("res://view/hud.gd")
const Art := preload("res://view/art.gd")

const ROOM := "res://data/rooms/lights_out.json"
const ROOM_ART := "room_lights_out"
const TILE := 90.0
const ORIGIN := Vector2(100, 0)
## Monster sprites are 256 px with a ~180 px body.
const ENEMY_ART_SCALE := 256.0 / 180.0
const C_MONEY := Color("ffd35a")
const C_BAD := Color("ff5d73")

var sim: Sim
var speed := 1
var paused := false
var selected_cell := Vector2i(-1, -1)
var selected_tower := -1
var hud: Hud

var _acc := 0.0
var _time := 0.0
var _floaters: Array = [] # {pos, text, color, t}
var _rings: Array = [] # {pos, radius, color, t}
var _punches: Array = [] # {from, to, t}
var _recoil := {} # tower id -> seconds since last shot


func _ready() -> void:
	texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	var layer := CanvasLayer.new()
	add_child(layer)
	hud = Hud.new()
	hud.game = self
	layer.add_child(hud)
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
	_recoil.clear()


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
			f.pos.y -= fx_dt * 0.7
		for r in _rings:
			r.t += fx_dt
		for p in _punches:
			p.t += fx_dt
		for id in _recoil:
			_recoil[id] += fx_dt
		_floaters = _floaters.filter(func(f: Dictionary) -> bool: return f.t < 1.0)
		_rings = _rings.filter(func(r: Dictionary) -> bool: return r.t < 0.35)
		_punches = _punches.filter(func(p: Dictionary) -> bool: return p.t < 0.12)
	if selected_tower != -1 and sim.find(selected_tower).is_empty():
		_deselect()
	if selected_cell != Vector2i(-1, -1) and not sim.cell_free(selected_cell):
		_deselect()
	queue_redraw()
	hud.queue_redraw()


func _take_events() -> void:
	for e in sim.events:
		match e.type:
			"kill", "payout":
				_floaters.append({"pos": e.pos, "text": "+%d" % e.amount, "color": C_MONEY, "t": 0.0})
			"interest":
				_floaters.append({"pos": e.pos, "text": "+%d" % e.amount, "color": Color("ffb3d1"), "t": 0.0})
			"leak":
				_floaters.append({"pos": e.pos, "text": "-%d" % e.amount, "color": C_BAD, "t": 0.0})
			"boom":
				var col := Color("bfe9ff") if e.slow else Color("ffb36b")
				_rings.append({"pos": e.pos, "radius": e.radius, "color": col, "t": 0.0})
			"punch":
				_punches.append({"from": e.from, "to": e.to, "t": 0.0})
			"build":
				_rings.append({"pos": e.pos, "radius": 0.6, "color": Color.WHITE, "t": 0.0})
	for t in sim.towers:
		if t.active and t.kind != "nightlight" and t.kind != "piggy":
			_recoil[t.id] = 0.0
	sim.events.clear()


# --- input ---

func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT:
		var at: Vector2 = get_global_transform_with_canvas().affine_inverse() * event.position
		if not hud.tap(at):
			_tap(at)
		get_viewport().set_input_as_handled()
	elif event is InputEventKey and event.pressed and not event.echo:
		match event.keycode:
			KEY_SPACE:
				paused = not paused
			KEY_ESCAPE:
				_deselect()


func _tap(at: Vector2) -> void:
	var local := (at - ORIGIN) / TILE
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
		selected_cell = Vector2i(-1, -1)


func _on_sell() -> void:
	sim.sell(selected_tower)
	_deselect()


# --- drawing ---

func px(v: Vector2) -> Vector2:
	return ORIGIN + v * TILE


func sprite(name: String, center: Vector2, size: Vector2, tint := Color.WHITE, flip := false) -> void:
	var t := Art.tex(name)
	if t == null:
		return
	if flip:
		draw_set_transform(center, 0.0, Vector2(-1, 1))
		draw_texture_rect(t, Rect2(-size / 2, size), false, tint)
		draw_set_transform(Vector2.ZERO)
	else:
		draw_texture_rect(t, Rect2(center - size / 2, size), false, tint)


func _draw() -> void:
	draw_texture_rect(Art.tex(ROOM_ART), Rect2(0, 0, 1280, 720), false)
	_draw_bed()
	_draw_closet()
	if selected_cell != Vector2i(-1, -1):
		var r := Rect2(px(Vector2(selected_cell)), Vector2(TILE, TILE)).grow(-4)
		Art.panel(self, r, Color(1, 1, 1, 0.25), 14, 4)
	for t in sim.towers:
		if t.kind == "nightlight":
			_draw_glow(t)
	var sel := sim.find(selected_tower)
	if not sel.is_empty() and sim.tower_range(sel) > 0.0:
		draw_circle(px(sel.pos), sim.tower_range(sel) * TILE, Color(1, 1, 1, 0.14))
		draw_arc(px(sel.pos), sim.tower_range(sel) * TILE, 0, TAU, 96, Art.INK, 7.0)
		draw_arc(px(sel.pos), sim.tower_range(sel) * TILE, 0, TAU, 96, Color("fff1d6"), 3.0)
	var items: Array = []
	for p in sim.props:
		items.append([p.pos.y + p.size.y / 2.0, 0, p])
	for t in sim.towers:
		items.append([t.pos.y + 0.4, 1, t])
	for e in sim.enemies:
		items.append([e.pos.y + 0.3, 2, e])
	items.sort_custom(func(a: Array, b: Array) -> bool: return a[0] < b[0])
	for it in items:
		match it[1]:
			0: _draw_prop(it[2])
			1: _draw_tower(it[2])
			2: _draw_enemy(it[2])
	for s in sim.shots:
		_draw_shot(s)
	for p in _punches:
		var k: float = 1.0 - p.t / 0.12
		draw_line(px(p.from), px(p.to), Color(Art.INK, k), 12.0)
		draw_line(px(p.from), px(p.to), Color(1, 0.9, 0.4, k), 6.0)
	for r in _rings:
		var k: float = r.t / 0.35
		var rad: float = r.radius * TILE * (0.5 + 0.5 * k)
		draw_arc(px(r.pos), rad, 0, TAU, 40, Color(Art.INK, (1.0 - k) * 0.8), 9.0)
		draw_arc(px(r.pos), rad, 0, TAU, 40, Color(r.color, 1.0 - k), 5.0)
	_draw_focus()
	for f in _floaters:
		var a: float = clampf(2.0 - f.t * 2.0, 0.0, 1.0)
		Art.text(self, px(f.pos) + Vector2(0, -24), f.text, 26, Color(f.color, a), 9)


func _draw_bed() -> void:
	var a: Vector2i = sim.bed_cells[0]
	var b: Vector2i = sim.bed_cells[1]
	var top := Vector2(mini(a.x, b.x), mini(a.y, b.y))
	var r := Rect2(px(top), Vector2(TILE, TILE * 2))
	draw_texture_rect(Art.tex("bed"), r, false)
	var head := r.position + Vector2(TILE * 0.5, TILE * 0.5)
	for i in 3:
		var z := head + Vector2(26 + i * 10, -10 - i * 12 - sin(_time * 2 + i) * 3)
		Art.text(self, z, "z", 16 + i * 4, Color(1, 1, 1, 0.85), 6)


func _draw_closet() -> void:
	var c := px(Vector2(sim.spawn_cell))
	var r := Rect2(c + Vector2(0, -TILE * 0.22), Vector2(TILE, TILE * 1.22))
	var glow := 0.5 + 0.25 * sin(_time * 3.0)
	draw_circle(c + Vector2(TILE / 2, TILE / 2), TILE * 0.75, Color(0.75, 0.35, 1.0, glow * 0.25))
	draw_texture_rect(Art.tex("closet"), r, false)


func _bar(center: Vector2, frac: float, w: float) -> void:
	var r := Rect2(center - Vector2(w / 2, 5), Vector2(w, 10))
	draw_rect(r.grow(3), Art.INK)
	draw_rect(r, Color("3a2f58"))
	draw_rect(Rect2(r.position, Vector2(w * clampf(frac, 0, 1), 10)), Color("8be36b").lerp(Color("ff5d5d"), 1.0 - frac))


func _draw_prop(p: Dictionary) -> void:
	var size: Vector2 = Vector2(p.size) * TILE
	var shake := 0.0
	if p.hp < p.max_hp and sim.focus_id == p.id:
		shake = sin(_time * 30.0) * 1.5
	sprite("prop_" + p.kind, px(p.pos) + Vector2(shake, 0), size)
	if p.hp < p.max_hp:
		_bar(px(p.pos) + Vector2(0, -size.y / 2 + 4), p.hp / p.max_hp, 50 * p.size.x)


func _draw_glow(t: Dictionary) -> void:
	var r := sim.tower_range(t) * TILE
	var flick := 0.10 + (0.03 * sin(_time * 5.0) if t.active else 0.0)
	draw_circle(px(t.pos), r, Color(1, 0.9, 0.5, flick))
	draw_circle(px(t.pos), r * 0.6, Color(1, 0.9, 0.5, flick * 0.8))
	draw_arc(px(t.pos), r, 0, TAU, 80, Color(1, 0.9, 0.5, 0.35), 3.0)


func _draw_tower(t: Dictionary) -> void:
	var c := px(t.pos)
	var tile := Vector2(TILE, TILE)
	if t.id == selected_tower:
		draw_circle(c + Vector2(0, 6), TILE * 0.46, Color(1, 1, 1, 0.3))
	sprite("plate_%d" % (t.level + 1), c, tile)
	var since: float = _recoil.get(t.id, 1.0)
	var kick := 1.0 + maxf(0.0, 0.12 - since) * 1.2
	var lift := Vector2(0, -TILE * 0.16)
	if t.kind == "robot" and t.active:
		lift.y += sin(_time * 14.0) * 3.0
	var size: Vector2 = tile * (0.92 + t.level * 0.06)
	sprite("tower_" + t.kind, c + lift, Vector2(size.x * kick, size.y / kick))
	if t.kind == "piggy":
		Art.text(self, c + Vector2(0, TILE * 0.42), "%d" % int(t.bank), 20, Color("ffd1e3"), 7)


func _draw_enemy(e: Dictionary) -> void:
	var def: Dictionary = Defs.ENEMIES[e.kind]
	var d: float = def.radius * 2.0 * TILE * ENEMY_ART_SCALE
	var c := px(e.pos)
	var bounce := absf(sin(_time * 9.0 + e.id))
	var size := Vector2(d * (1.0 + bounce * 0.05), d * (1.0 - bounce * 0.05))
	var tint := Color.WHITE
	if not e.revealed:
		tint.a = 0.25
	if e.slow > 0.0:
		tint = tint * Color(0.7, 0.9, 1.25, 1.0)
	if def.get("flying", false):
		c.y -= 12 + sin(_time * 4.0 + e.id) * 4.0
		draw_circle(px(e.pos) + Vector2(0, d * 0.32), d * 0.22, Color(0, 0, 0, 0.25 * tint.a))
	else:
		c.y -= bounce * 4.0
	sprite("enemy_" + e.kind, c - Vector2(0, d * 0.12), size, tint, e.dir.x > 0.1)
	if e.slow > 0.0:
		for i in 3:
			var a := _time * 3.0 + i * TAU / 3.0
			draw_circle(c + Vector2(cos(a), sin(a) * 0.4) * d * 0.38, 5, Color(0.75, 0.93, 1.0, 0.85))
	if e.hp < e.max_hp and e.revealed:
		_bar(c + Vector2(0, -d * 0.5 - 4), e.hp / e.max_hp, maxf(44.0, d * 0.55))


func _draw_shot(s: Dictionary) -> void:
	match s.kind:
		"slingshot":
			sprite("shot_slingshot", px(s.pos), Vector2(22, 22))
		"bubble":
			sprite("shot_bubble", px(s.pos), Vector2(30, 30))
		"mortar":
			var k: float = minf(1.0, s.t / s.flight)
			var lift := sin(PI * k) * TILE * 1.1
			draw_circle(px(s.pos), 9, Color(0, 0, 0, 0.3))
			sprite("shot_mortar", px(s.pos) - Vector2(0, lift), Vector2(28, 28))


func _draw_focus() -> void:
	var f := sim.find(sim.focus_id)
	if f.is_empty():
		return
	var top: float = (f.size.y / 2.0 * TILE) if f.has("size") else Defs.ENEMIES[f.kind].radius * TILE * 1.6
	var c := px(f.pos) - Vector2(0, top + 22 + sin(_time * 6.0) * 5.0)
	sprite("ui_focus", c, Vector2(38, 38))
