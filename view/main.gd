extends Node2D
## Runs the sim at a fixed tick, draws the room from sprites, and turns taps into sim commands.
## Never mutates sim state directly.

const Defs := preload("res://sim/defs.gd")
const Sim := preload("res://sim/sim.gd")
const Hud := preload("res://view/hud.gd")
const Art := preload("res://view/art.gd")

const ROOMS := ["lights_out", "frost_hollow", "sunscorch_dunes", "ember_wastes"]
## Ground and trail textures per room theme; rooms without one use the grove.
const THEME_ART := {"grove": ["room_lights_out", "path_moss"]}
const TILE := 81.0
const ORIGIN := Vector2(154, 72)
## Allow for the transparent margins around each monster.
const ENEMY_ART_SCALE := 1.81
const PUFF_TIME := 0.5
const C_MONEY := Color("ffd35a")
const C_BAD := Color("ff5d73")

const MapEditor := preload("res://view/editor.gd")
var editor: MapEditor
var meadow := Sprite2D.new()
var screen: Rect2
var trail := preload("res://view/trail.gd").new()
var original: Dictionary
var room_index := 0
var room: Dictionary
var sim: Sim
var speed := 1
var paused := false
var selected_cell := Vector2i(-1, -1)
var selected_tower := -1
var hud: Hud

var _shadow := GradientTexture2D.new()
var _acc := 0.0
var _time := 0.0
var _floaters: Array = [] # {pos, text, color, t}
var _rings: Array = [] # {pos, radius, color, t}
var _punches: Array = [] # {from, to, t}
var _puffs: Array = [] # {pos, size, t}
var _recoil := {} # tower id -> seconds since last shot
var _aim := {} # tower id -> head rotation
var _last_cd := {}


func _ready() -> void:
	material = Art.ink_material()
	_shadow.gradient = Gradient.new()
	_shadow.gradient.colors = PackedColorArray([Color("2a112756"),Color("2a112700")])
	_shadow.fill = GradientTexture2D.FILL_RADIAL
	_shadow.fill_from = Vector2(0.5,0.5)
	_shadow.fill_to = Vector2(1,0.5)
	texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	_read_room(0)
	_apply_theme()
	meadow.centered = false
	meadow.z_index = -2
	add_child(meadow)
	trail.z_index = -1
	add_child(trail)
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
	get_viewport().size_changed.connect(_layout)
	_layout()
	restart()
	if "--edit-map" in OS.get_cmdline_user_args():
		open_editor()


func _layout() -> void:
	var viewport := get_viewport()
	var visible := viewport.get_visible_rect().size
	position = (visible - Art.DESIGN_SIZE) * 0.5
	hud.position = position
	screen = Rect2(-position, visible)
	# Overscan by a few physical pixels to cover fractional stretch rounding.
	var density := viewport.get_final_transform().x.length()
	var cover := screen.grow(3.0 / maxf(density, 0.01))
	var grass_size := meadow.texture.get_size()
	var ratio := cover.size / grass_size
	meadow.scale = Vector2.ONE * maxf(ratio.x, ratio.y)
	meadow.position = screen.get_center() - grass_size * meadow.scale * 0.5
	var width := Art.border_for_scale(density)
	for item in [self, hud, trail]:
		item.material.set_shader_parameter("border_px", width)
	hud.queue_redraw()
	queue_redraw()


func _read_room(i: int) -> void:
	room_index = posmod(i, ROOMS.size())
	original = JSON.parse_string(FileAccess.get_file_as_string("res://data/rooms/%s.json" % ROOMS[room_index]))
	room = original


func next_room() -> void:
	_read_room(room_index + 1)
	restart()


func _apply_theme() -> void:
	var theme: String = room.get("theme", "grove")
	var art: Array = THEME_ART.get(theme, ["room_" + theme, "path_" + theme])
	if meadow.texture != Art.tex(art[0]):
		meadow.texture = Art.tex(art[0])
		trail.material.set_shader_parameter("surface_tex", Art.tex(art[1]))
		if hud:
			_layout()


func restart() -> void:
	_apply_theme()
	sim = Sim.new()
	sim.load_room(room)
	trail.rebuild(sim, ORIGIN, TILE)
	_acc = 0.0
	speed = 1
	paused = false
	_deselect()
	_floaters.clear()
	_rings.clear()
	_punches.clear()
	_puffs.clear()
	_recoil.clear()
	_aim.clear()


func _process(delta: float) -> void:
	_time += delta
	if not paused and editor == null:
		_acc += delta * speed
		var steps := 0
		while _acc >= Sim.DT and steps < 12:
			sim.step()
			_acc -= Sim.DT
			steps += 1
		_acc = minf(_acc, Sim.DT)
		_take_events()
		var fx_dt := delta * speed
		_update_aim(fx_dt)
		for f in _floaters:
			f.t += fx_dt
			f.pos.y -= fx_dt * 0.7
		for r in _rings:
			r.t += fx_dt
		for p in _punches:
			p.t += fx_dt
		for p in _puffs:
			p.t += fx_dt
		for id in _recoil:
			_recoil[id] += fx_dt
		_floaters = _floaters.filter(func(f: Dictionary) -> bool: return f.t < 1.0)
		_rings = _rings.filter(func(r: Dictionary) -> bool: return r.t < 0.35)
		_puffs = _puffs.filter(func(p: Dictionary) -> bool: return p.t < PUFF_TIME)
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
				var big: float = Defs.ENEMIES[e.kind].radius * 2.0 if e.type == "kill" and Defs.ENEMIES.has(e.kind) else 0.9
				_puffs.append({"pos": e.pos, "size": big * TILE, "t": 0.0})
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
		var cd: float = t.get("cd", 0.0)
		if cd > _last_cd.get(t.id, 0.0) + 0.01:
			_recoil[t.id] = 0.0
		_last_cd[t.id] = cd
	sim.events.clear()


func _update_aim(dt: float) -> void:
	for t in sim.towers:
		var rot: float = _aim.get(t.id, 0.0)
		if t.kind == "nightlight":
			rot += dt * (2.0 if t.active else 0.4)
		elif t.kind != "piggy":
			var target := sim._pick_target(t, sim.find(sim.focus_id), sim.tower_range(t), Defs.TOWERS[t.kind].get("ground_only", false))
			if not target.is_empty():
				var d: Vector2 = target.pos - t.pos
				rot = lerp_angle(rot, d.angle() + PI / 2.0, minf(1.0, dt * 14.0))
		_aim[t.id] = rot


# --- input ---

func open_editor() -> void:
	_deselect()
	editor = MapEditor.new(self)


func _unhandled_input(event: InputEvent) -> void:
	if editor:
		if event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT:
			editor.pointer(to_local(event.position), event.pressed, false)
		elif event is InputEventMouseMotion:
			editor.pointer(to_local(event.position), bool(event.button_mask & MOUSE_BUTTON_MASK_LEFT), true)
		elif event is InputEventKey and event.pressed and not event.echo:
			match event.keycode:
				KEY_ESCAPE: editor.action("Cancel")
				KEY_Z: editor.action("Undo")
		return
	if event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT:
		var at: Vector2 = get_global_transform_with_canvas().affine_inverse() * event.position
		if not hud.tap(at):
			_tap(at)
		get_viewport().set_input_as_handled()
	elif event is InputEventKey and event.pressed and not event.echo:
		match event.keycode:
			KEY_E: open_editor()
			KEY_M: next_room()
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
	if flip:
		draw_set_transform(center, 0.0, Vector2(-1, 1))
		center = Vector2.ZERO
	var rect := Rect2(center - size / 2, size)
	if name.begins_with("ui_"):
		draw_texture_rect(Art.tex(name), rect, false, tint)
	else:
		Art.inked(self, name, rect, tint)
	if flip:
		draw_set_transform(Vector2.ZERO)


func _draw() -> void:
	if editor:
		return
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
		draw_line(px(p.from), px(p.to), Color(Art.INK, k), 20.0)
		draw_line(px(p.from), px(p.to), Color(1, 0.42, 0.1, k), 14.0)
		draw_line(px(p.from), px(p.to), Color(1, 0.86, 0.3, k), 6.0)
		draw_circle(px(p.to), 16.0 * (1.5 - k), Color(1, 0.55, 0.15, k * 0.8))
	for r in _rings:
		var k: float = r.t / 0.35
		var rad: float = r.radius * TILE * (0.5 + 0.5 * k)
		draw_arc(px(r.pos), rad, 0, TAU, 40, Color(Art.INK, (1.0 - k) * 0.8), 9.0)
		draw_arc(px(r.pos), rad, 0, TAU, 40, Color(r.color, 1.0 - k), 5.0)
	for p in _puffs:
		_draw_puff(p)
	_draw_focus()
	for f in _floaters:
		var a: float = clampf(2.0 - f.t * 2.0, 0.0, 1.0)
		Art.text(self, px(f.pos) + Vector2(0, -24), f.text, 26, Color(f.color, a), 9)


func _ground_shadow(at: Vector2, width: float) -> void:
	var size := Vector2(width * 1.28, width * 0.36)
	draw_texture_rect(_shadow, Rect2(at-size*0.5, size), false)


func _draw_bed() -> void:
	var a: Vector2i = sim.bed_cells[0]
	if sim.bed_cells.size()==1:
		Art.inked(self, "bed", Rect2(px(a),Vector2.ONE*TILE))
		return
	var b: Vector2i = sim.bed_cells[1]
	var top := Vector2(mini(a.x, b.x), mini(a.y, b.y))
	var r := Rect2(px(top) + Vector2(-18, 7), Vector2(117, 126))
	_ground_shadow(r.end - Vector2(52, 6), 110)
	Art.inked(self, "bed", r)
	var head := r.position + Vector2(TILE * 0.5, TILE * 0.5)
	for i in 3:
		var z := head + Vector2(26 + i * 10, -10 - i * 12 - sin(_time * 2 + i) * 3)
		draw_circle(z + Vector2(0, 49), 2.5 + sin(_time * 3 + i), C_MONEY)


func _draw_closet() -> void:
	var c := px(Vector2(sim.spawn_cell))
	var r := Rect2(c + Vector2(0, -TILE * 0.22), Vector2(TILE, TILE * 1.22))
	var glow := 0.5 + 0.25 * sin(_time * 3.0)
	for i in 14:
		draw_circle(c + Vector2(TILE / 2, TILE / 2), TILE * (0.78 - i * 0.035), Color(0.64, 0.12, 0.89, glow * 0.062))
	Art.inked(self, "closet", r)


func _draw_prop(p: Dictionary) -> void:
	var size: Vector2 = Vector2(p.size) * TILE
	if p.kind not in ["lake", "reeds", "icepond", "oasis", "lavapool"]:
		_ground_shadow(px(p.pos) + Vector2(0, size.y * 0.35), size.x * 0.88)
	sprite("prop_" + p.kind, px(p.pos), size)
	if p.hp < p.max_hp:
		Art.health_bar(self, px(p.pos) - Vector2(0, size.y * 0.44 + 9), minf(74, 48 * p.size.x), p.hp / p.max_hp)


func _draw_glow(t: Dictionary) -> void:
	var c := px(t.pos)
	var r := sim.tower_range(t) * TILE
	var flick := 0.08 + (0.03 * sin(_time * 9.0) if t.active else 0.0)
	draw_circle(c, r, Color(0.55, 0.85, 1.0, flick))
	draw_arc(c, r, 0, TAU, 80, Color(0.6, 0.9, 1.0, 0.4), 3.0)
	if not t.active:
		return
	var zaps := 0
	for e in sim.enemies:
		if zaps == 4 or e.dead or Sim.dist_to(t.pos, e) > sim.tower_range(t):
			continue
		zaps += 1
		var pts := PackedVector2Array([c])
		var to := px(e.pos)
		for i in range(1, 6):
			var n := (to - c).orthogonal().normalized() * randf_range(-10.0, 10.0)
			pts.append(c.lerp(to, i / 6.0) + n)
		pts.append(to)
		draw_polyline(pts, Color(Art.INK, 0.8), 7.0)
		draw_polyline(pts, Color(0.7, 0.95, 1.0), 3.0)


func _draw_tower(t: Dictionary) -> void:
	var c := px(t.pos)
	var lv: int = t.level + 1
	var frame := Vector2.ONE * TILE * 1.2
	if t.id == selected_tower:
		draw_circle(c, TILE * 0.52, Color(1, 1, 1, 0.3))
	_ground_shadow(c + Vector2(0, 16 + lv * 4), 44 + lv * 14)
	sprite("tower_%s_%d_base" % [t.kind, lv], c, frame)
	var kick := maxf(0.0, 0.12 - float(_recoil.get(t.id, 1.0))) * 60.0
	draw_set_transform(c, _aim.get(t.id, 0.0))
	sprite("tower_%s_%d_head" % [t.kind, lv], Vector2(0, kick), frame)
	draw_set_transform(Vector2.ZERO)
	if t.kind == "piggy":
		Art.text(self, c + Vector2(0, TILE * 0.5), "%d" % int(t.bank), 20, Color("ffe08a"), 7)


func _draw_enemy(e: Dictionary) -> void:
	var def: Dictionary = Defs.ENEMIES[e.kind]
	var d: float = def.radius * 2.0 * TILE * ENEMY_ART_SCALE
	var c := px(e.pos)
	if e.revealed:
		_ground_shadow(c + Vector2(0, d * 0.29), d * 0.75)
	var size := Vector2(d, d)
	var tint := Color.WHITE
	if e.kind == "skitter":
		for i in 3:
			var tail: Vector2 = c - e.dir * d * 0.36 + Vector2(-e.dir.y, e.dir.x) * (i - 1) * 6
			draw_line(tail, tail - e.dir * (16 - absf(i - 1) * 6), Color("fff1bf"), 2.0, true)
	if not e.revealed:
		tint.a = 0.25
	if e.slow > 0.0:
		tint = tint * Color(0.7, 0.9, 1.25, 1.0)
	if def.get("flying", false):
		c.y -= 12
	sprite("enemy_" + e.kind, c - Vector2(0, d * 0.12), size, tint, e.dir.x > 0.1)
	if e.hp < e.max_hp and e.revealed:
		Art.health_bar(self, c - Vector2(0, d * 0.55 + 10), maxf(44.0, d * 0.60), e.hp / e.max_hp)


## Smoke burst: puffs drift outward, swell, then shrink away.
func _draw_puff(p: Dictionary) -> void:
	var k: float = p.t / PUFF_TIME
	var c := px(p.pos)
	var r: float = maxf(p.size, 40.0) * 0.85
	var swell := sin(PI * minf(1.0, k * 1.4)) * (1.0 - k * 0.5)
	for pass_i in 2:
		for i in 7:
			var a := TAU * i / 7.0 + float(p.pos.x) * 3.0
			var at := c + Vector2.from_angle(a) * r * (0.2 + 0.75 * k) - Vector2(0, k * 18.0)
			var rad := r * (0.4 + 0.12 * (i % 3)) * swell
			if pass_i == 0:
				draw_circle(at, rad + 3.0, Color(Art.INK, 0.8 * (1.0 - k)))
			else:
				draw_circle(at, rad, Color(0.93, 0.91, 0.96, 1.0 - k * 0.6))
	if k < 0.25:
		draw_circle(c, r * (0.4 + k * 2.0), Color(1.0, 0.95, 0.8, 1.0 - k * 4.0))


func _draw_shot(s: Dictionary) -> void:
	match s.kind:
		"slingshot":
			var tgt := sim.find(s.target)
			var aim: Vector2 = tgt.pos if not tgt.is_empty() else s.aim
			draw_set_transform(px(s.pos), (aim - s.pos).angle() + PI / 2.0)
			sprite("shot_slingshot", Vector2.ZERO, Vector2(40, 40))
			draw_set_transform(Vector2.ZERO)
		"bubble":
			sprite("shot_bubble", px(s.pos), Vector2(30, 30))
		"mortar":
			var k: float = minf(1.0, s.t / s.flight)
			var lift := sin(PI * k) * TILE * 1.1
			draw_circle(px(s.pos), 9, Color(0, 0, 0, 0.3))
			sprite("shot_mortar", px(s.pos) - Vector2(0, lift), Vector2(30, 30) * (1.0 + 0.35 * sin(PI * k)))


func _draw_focus() -> void:
	var f := sim.find(sim.focus_id)
	if f.is_empty():
		return
	var top: float = (f.size.y / 2.0 * TILE) if f.has("size") else Defs.ENEMIES[f.kind].radius * TILE * 1.6
	var c := px(f.pos) - Vector2(0, top + 22 + sin(_time * 6.0) * 5.0)
	sprite("ui_focus", c, Vector2(38, 38))
