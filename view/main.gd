extends Node2D
## Runs the sim at a fixed tick, draws the board, and turns taps and drags into sim
## commands (buy, upgrade, sell). Never mutates sim state directly.
## Everything animated here (particles, shake, recoil, pop-ins) is view-only.

const Defs := preload("res://sim/defs.gd")
const Sim := preload("res://sim/sim.gd")
const Hud := preload("res://view/hud.gd")
const Ui := preload("res://view/ui.gd")
const Fx := preload("res://view/fx.gd")
const Bot := preload("res://sim/bot.gd")

signal leave # the player picked Levels from the menu or end screen
signal finished(won: bool, lives: int, max_lives: int)

const ROOM := "res://data/rooms/switchback.json"
const SETTINGS := "user://settings.cfg"
const DESIGN_SIZE := Vector2(1280, 720)
const TILE := 52.0
const ORIGIN := Vector2(68, 48)
const PAN_SPEED := 700.0
const NONE := Vector2i(1 << 30, 1 << 30) # the board has no edge, so "no cell" sits far away
const PAN_MARGIN := 12.0 # tiles the view may slide past the lane's extent
const ZOOM_MIN := 0.5
const ZOOM_MAX := 2.0
const ZOOM_STEP := 1.12
const DRAG_START := 6.0 # a press that moves this far becomes a drag

var screen: Rect2
var room: Dictionary # set before adding to the tree to play another level
var in_app := false # inside the title/levels shell: Quit goes back to the level list
var exit_label := "Levels" # what that button says
var attract := false # the title page's backdrop: the bot plays, the HUD is hidden, input is ignored
var _bot: Bot
var _reported := false
var sim: Sim
var speed := 1
var paused := false
var menu := false # the Escape menu; the game holds still while it is up
var selected_tower := -1
## The tower being bought: {kind, at, cell}.
var drag := {}
## How far the map has been slid with WASD or a right-drag. The HUD does not move with it.
var pan := Vector2.ZERO
## Board scale; scrolling zooms around the pointer.
var zoom := 1.0
var hud: Hud

var _press := {}
var _acc := 0.0
var _time := 0.0
var fx := Fx.new()
var _ground: Texture2D
var _texts: Array = [] # {pos, text, col, t}
var _shake := 0.0
var _base_hit := 1.0
var _kick := {} # tower id -> seconds since it fired
var _born := {} # tower id -> _time it was placed or upgraded
var _turn := {} # tower or enemy id -> the angle it is drawn facing, eased toward its target
var _hit := {} # enemy or prop id -> seconds since a solid hit
var _burn := {} # id -> seconds of beam glow left
var _age := {}
var _last_hp := {}
var _base := Transform2D.IDENTITY
var _centre := Vector2.ZERO
var _pan_from := Vector2.INF


func _ready() -> void:
	if room.is_empty():
		room = JSON.parse_string(FileAccess.get_file_as_string(ROOM))
	texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	var cfg := ConfigFile.new()
	cfg.load(SETTINGS)
	Ui.set_theme(int(cfg.get_value("view", "theme", Ui.DEFAULT_THEME)))
	_ground = _make_ground()
	var layer := CanvasLayer.new()
	add_child(layer)
	hud = Hud.new()
	hud.game = self
	hud.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	layer.add_child(hud)
	hud.speed_pressed.connect(func() -> void: speed = speed % 3 + 1)
	hud.pause_pressed.connect(func() -> void: paused = not paused)
	hud.upgrade_pressed.connect(func() -> void: sim.upgrade(selected_tower))
	hud.sell_pressed.connect(_on_sell)
	hud.restart_pressed.connect(restart)
	hud.resume_pressed.connect(func() -> void: menu = false)
	hud.quit_pressed.connect(func() -> void:
		if in_app:
			leave.emit()
		else:
			get_tree().quit())
	hud.visible = not attract
	hud.theme_pressed.connect(_on_theme)
	get_viewport().size_changed.connect(_layout)
	_layout()
	restart()
	if Ui._baked.is_empty():
		Ui.bake_emoji(self)


func _layout() -> void:
	var visible := get_viewport().get_visible_rect().size
	_centre = (visible - DESIGN_SIZE) * 0.5
	hud.position = _centre
	position = _centre + pan
	scale = Vector2.ONE * zoom
	# In HUD coordinates; to_hud() takes a board position there.
	screen = Rect2(-_centre, visible)


## game_seed 0 picks a fresh random game; tests and screenshots pass a fixed one.


func restart(game_seed := 0) -> void:
	sim = Sim.new()
	sim.load_room(room, game_seed if game_seed != 0 else randi())
	_acc = 0.0
	speed = 1
	paused = false
	menu = false
	selected_tower = -1
	drag = {}
	_press = {}
	_shake = 0.0
	_reported = false
	if attract:
		_bot = Bot.new(Bot.rim_spots(sim))
		speed = 2
	restart_view()
	fx.clear()
	_texts.clear()
	for map: Dictionary in [_kick, _born, _hit, _burn, _age, _last_hp, _turn]:
		map.clear()


func px(v: Vector2) -> Vector2:
	return ORIGIN + v * TILE


func cell_at(at: Vector2) -> Vector2i:
	return Vector2i(((at - ORIGIN) / TILE).floor())


func to_hud(board_at: Vector2) -> Vector2:
	return board_at * zoom + pan


func _slide(by: Vector2) -> void:
	# The board is endless, but the lane should never drift far out of view.
	var lane := Rect2(sim.path[0], Vector2.ZERO)
	for p in sim.path:
		lane = lane.expand(p)
	var limit := (lane.size * 0.5 + Vector2.ONE * PAN_MARGIN) * TILE * zoom
	# Pan that keeps the lane's middle where it sits at zoom 1.
	var home := px(lane.get_center()) * (1.0 - zoom)
	pan = (pan + by).clamp(home - limit, home + limit)
	position = _centre + pan


## Fits the whole lane, portal to base, into the open board left of the tower sidebar.
func restart_view() -> void:
	var lane := Rect2(sim.path[0], Vector2.ZERO)
	for p in sim.path:
		lane = lane.expand(p)
	var open := screen if attract else Rect2(screen.position, Vector2(hud.side_rect().position.x - screen.position.x, screen.size.y))
	var fit := open.size / ((lane.size + Vector2(3, 3)) * TILE)
	zoom = clampf(minf(fit.x, fit.y), ZOOM_MIN, 1.0)
	scale = Vector2.ONE * zoom
	_slide(open.get_center() - px(lane.get_center()) * zoom - pan)


## Zooms keeping the board point under `at` (HUD coordinates) still.


func _zoom_at(at: Vector2, factor: float) -> void:
	var under := (at - pan) / zoom
	zoom = clampf(zoom * factor, ZOOM_MIN, ZOOM_MAX)
	scale = Vector2.ONE * zoom
	pan = at - under * zoom
	_slide(Vector2.ZERO)


func _on_theme(i: int) -> void:
	Ui.set_theme(i)
	_ground = _make_ground()
	var cfg := ConfigFile.new()
	cfg.load(SETTINGS)
	cfg.set_value("view", "theme", Ui.theme)
	cfg.save(SETTINGS)


func _process(delta: float) -> void:
	hud.advance(delta)
	var keys := Vector2(
		float(Input.is_key_pressed(KEY_A)) - float(Input.is_key_pressed(KEY_D)),
		float(Input.is_key_pressed(KEY_W)) - float(Input.is_key_pressed(KEY_S)))
	if keys != Vector2.ZERO and not menu:
		_slide(keys * PAN_SPEED * delta)
	if not paused and not menu:
		_acc += delta * speed
		var steps := 0
		while _acc >= Sim.DT and steps < 12:
			if attract:
				_bot.act(sim)
			sim.step()
			_take_events()
			_acc -= Sim.DT
			steps += 1
		_acc = minf(_acc, Sim.DT)
		_animate(delta * speed)
	_shake *= exp(-14.0 * delta)
	if _shake < 0.2:
		_shake = 0.0
	if sim.over() and not _reported:
		_reported = true
		finished.emit(sim.state == "won", sim.lives, sim.max_lives)
		if attract:
			get_tree().create_timer(2.0).timeout.connect(func() -> void: restart(1))
	if selected_tower != -1 and sim.find(selected_tower).is_empty():
		selected_tower = -1
	queue_redraw()
	hud.queue_redraw()


func _animate(dt: float) -> void:
	_time += dt
	_base_hit += dt
	fx.advance(dt)
	for f: Dictionary in _texts:
		f.t += dt
	_texts = _texts.filter(func(f: Dictionary) -> bool: return f.t < 0.9)
	for map: Dictionary in [_kick, _hit, _age]:
		for id: int in map:
			map[id] += dt
	for id: int in _burn:
		_burn[id] -= dt
	# Continuous effects: beams, trails, auras, frost on slowed enemies, the portal.
	for t: Dictionary in sim.towers:
		var c := px(t.pos)
		var col: Color = Ui.COL[t.kind]
		var reach := sim.tower_range(t) * TILE
		if t.beam_on:
			fx.beam(c, px(t.beam), col, dt, _heat(t))
		if t.active and t.kind == "freezer":
			fx.frost(c, reach, col, dt)
		elif t.active and t.kind == "pulse":
			fx.aura(c, col, reach, dt)
		if t.kind in ["mint", "bank"]:
			fx.gleam(c, Color("fde68a"), dt, 1.5)
		elif t.kind == "seer":
			fx.sight(c, reach, col, dt, t.active)
		elif t.kind == "beacon":
			fx.gleam(c + Vector2(0, -TILE * 0.2), Color("fde68a"), dt, 3.0)
		elif t.kind == "arc":
			var charge := _charge(t)
			if charge >= 1.0:
				if randf() < 9.0 * dt:
					fx.static_arc(c, col)
			elif randf() < (2.0 + charge * 14.0) * dt:
				fx.gather(c, TILE * 0.56, col, charge)
		if t.level == 2:
			fx.gleam(c, Color("fde68a"), dt, 1.2)
	for s: Dictionary in sim.shots:
		if s.kind == "cannon":
			var lift := sin(PI * minf(1.0, s.t / Defs.SHELL_FLIGHT)) * 34.0
			fx.trail("cannon", px(s.pos) - Vector2(0, lift), 0.0, Ui.COL.cannon, dt)
		else:
			var src: String = s.get("src", "blaster")
			fx.trail(src, px(s.pos), s.dir, Ui.COL[src], dt)
	for e: Dictionary in sim.enemies:
		if e.cold > 0.0:
			fx.chilled(px(e.pos), Defs.ENEMIES[e.kind].r * TILE, dt)
		if e.bare > 0.0 and Defs.ENEMIES[e.kind].has("armor"):
			fx.cracked(px(e.pos), Defs.ENEMIES[e.kind].r * TILE, dt)
	fx.portal(px(sim.path[0]), Ui.ACCENT, sim.state == "wave" and not sim.spawn_queue.is_empty(), dt)


func _take_events() -> void:
	for e: Dictionary in sim.events:
		var at := px(e.pos) if e.has("pos") else Vector2.ZERO
		match e.type:
			"kill":
				var col: Color = Ui.COL[e.kind]
				var big: bool = e.kind == "boss"
				if e.prop:
					fx.debris(at, e.kind)
				else:
					fx.shatter(at, col, Defs.ENEMIES[e.kind].r * TILE, big)
				if e.amount > 0:
					_texts.append({"pos": at, "text": "+¤%d" % e.amount, "col": Ui.GOOD, "t": 0.0})
				if big or (e.prop and Defs.PROPS[e.kind].rar > 0):
					_shake = maxf(_shake, 6.0)
			"leak":
				_base_hit = 0.0
				_shake = maxf(_shake, 5.0)
				fx.shatter(at, Ui.BAD, 14.0, true)
				_texts.append({"pos": at, "text": "−%d" % e.amount, "col": Ui.BAD, "t": 0.0})
			"fire":
				_kick[e.id] = 0.0
				if e.kind == "snare":
					fx.bite(at, Ui.COL.snare)
					_shake = maxf(_shake, 1.2)
				elif e.kind != "arc":
					var lv: int = sim.find(e.id).get("level", 0)
					fx.muzzle(at, e.aim, Ui.COL[e.kind], e.kind == "cannon", 1.0 + lv * 0.3)
				if e.kind == "cannon":
					_shake = maxf(_shake, 1.5)
			"hit":
				var col: Color = Ui.COL[e.kind]
				match e.kind:
					"needle": fx.pierce(at, e.dir, col)
					"volley": fx.arrow_hit(at, e.dir, col, e.get("shove", false))
					_: fx.impact(at, e.dir, col, 1.0 + e.get("lv", 0) * 0.3)
			"zap":
				var links: Array = []
				for p: Vector2 in e.links:
					links.append(px(p))
				fx.discharge(at, Ui.COL.arc)
				fx.zap(at, px(e.to), links, Ui.COL.arc)
				_shake = maxf(_shake, 3.5)
			"snap":
				fx.shatter(at, Ui.COL.snare, TILE * 0.3, true)
				fx.debris(at, "rock")
			"mint":
				_kick[e.id] = 0.0
				fx.coins(at, 4)
				_texts.append({"pos": at, "text": "+¤%d" % e.amount, "col": Ui.GOOD, "t": 0.0})
			"boom":
				fx.explode(at, e.radius * TILE)
				_shake = maxf(_shake, 4.0 + e.radius * 2.0)
			"prop":
				fx.ring(at, Ui.COL[e.kind], 4.0, 30.0, 0.35, 2.5)
				fx.add("dots", at, 0.45, {"col": Ui.COL[e.kind], "n": 8, "reach": 18.0, "r": 2.4})
			"place":
				_born[e.id] = _time
				fx.summon(at, Ui.COL[e.kind])
			"upgrade":
				_born[e.id] = _time
				fx.summon(at, Ui.COL[e.kind], e.level)
				_shake = maxf(_shake, 2.0 + e.level * 2.0)
			"sell":
				fx.coins(at, 6)
				fx.ring(at, Ui.GOOD, 30.0, 4.0, 0.3)
				_texts.append({"pos": at, "text": "+¤%d" % e.amount, "col": Ui.GOOD, "t": 0.0})
	sim.events.clear()
	# A solid hit punches the target; a beam only makes it glow.
	for list: Array in [sim.enemies, sim.props]:
		for x: Dictionary in list:
			var lost: float = float(_last_hp.get(x.id, x.hp)) - x.hp
			if lost >= 5.0:
				_hit[x.id] = 0.0
			elif lost > 0.0:
				_burn[x.id] = 0.12
			_last_hp[x.id] = x.hp
			if not _age.has(x.id):
				_age[x.id] = 0.0
	if _last_hp.size() > 600:
		for map: Dictionary in [_hit, _burn, _age, _last_hp]:
			map.clear()

# --- input ---


func _unhandled_input(event: InputEvent) -> void:
	if attract:
		return
	if event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT:
		var at: Vector2 = get_global_transform_with_canvas().affine_inverse() * event.position
		if event.pressed:
			_down(at)
			if not _press.is_empty():
				_press.screen = _on_hud(event.position)
		else:
			if _press.get("panning", false):
				_pan_from = Vector2.INF
				_press = {}
			_up(at)
		get_viewport().set_input_as_handled()
	elif event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_RIGHT:
		_pan_from = _on_hud(event.position) if event.pressed else Vector2.INF
	elif event is InputEventMouseButton and event.pressed and event.button_index in [MOUSE_BUTTON_WHEEL_UP, MOUSE_BUTTON_WHEEL_DOWN]:
		if not menu:
			var f := ZOOM_STEP if event.button_index == MOUSE_BUTTON_WHEEL_UP else 1.0 / ZOOM_STEP
			_zoom_at(_on_hud(event.position), f)
	elif event is InputEventMouseMotion:
		# A left press on open board that moves becomes a pan.
		if not _press.is_empty() and not _press.panning and _on_hud(event.position).distance_to(_press.screen) > DRAG_START:
			_press.panning = true
			_pan_from = _press.screen
		if _pan_from != Vector2.INF and not menu:
			var now := _on_hud(event.position)
			_slide(now - _pan_from)
			_pan_from = now
		_moved(get_global_transform_with_canvas().affine_inverse() * event.position)
	elif event is InputEventKey and event.pressed and not event.echo:
		match event.keycode:
			KEY_SPACE: paused = not paused
			KEY_ESCAPE:
				menu = not menu
				drag = {}
				_press = {}
			KEY_F11:
				var full := get_window().mode == Window.MODE_FULLSCREEN
				get_window().mode = Window.MODE_MAXIMIZED if full else Window.MODE_FULLSCREEN


func _on_hud(at: Vector2) -> Vector2:
	return hud.get_global_transform_with_canvas().affine_inverse() * at


func _down(at: Vector2) -> void:
	_press = {}
	if menu:
		hud.tap(to_hud(at))
		return
	var slot := hud.slot_at(to_hud(at))
	if slot >= 0 and not sim.over():
		var kind: String = Defs.TOWER_ORDER[slot]
		if sim.can_buy(kind):
			drag = {"kind": kind, "at": at, "cell": NONE}
			selected_tower = -1
		return
	if hud.tap(to_hud(at)) or sim.over():
		return
	var c := cell_at(at)
	_press = {"tower": sim.tower_at(c).get("id", -1), "panning": false}


func _moved(at: Vector2) -> void:
	if not drag.is_empty():
		drag.at = at
		drag.cell = NONE if hud.blocks(to_hud(at)) else cell_at(at)


func _up(_at: Vector2) -> void:
	if not drag.is_empty():
		if drag.cell != NONE:
			sim.buy(drag.kind, drag.cell)
		drag = {}
	elif not _press.is_empty():
		# A tap picks a tower to upgrade or sell.
		if _press.tower != -1:
			selected_tower = -1 if selected_tower == _press.tower else int(_press.tower)
		else:
			selected_tower = -1
	_press = {}


func _on_sell() -> void:
	sim.sell(selected_tower)
	selected_tower = -1


# --- drawing ---


func _draw() -> void:
	_draw_ground()
	_base = Transform2D(0.0, Vector2(randf() - 0.5, randf() - 0.5) * _shake)
	draw_set_transform_matrix(_base)
	fx.base = _base
	_draw_track()
	fx.draw_ground(self)
	for p: Dictionary in sim.props:
		_draw_prop(p)
	for t: Dictionary in sim.towers:
		_draw_tower(t)
	_draw_ghost()
	for i in range(sim.enemies.size() - 1, -1, -1):
		_draw_enemy(sim.enemies[i])
	_draw_shots()
	fx.draw_over(self)
	for f: Dictionary in _texts:
		var k: float = f.t / 0.9
		var rise := 18.0 + 30.0 * (1.0 - pow(1.0 - k, 3.0))
		Ui.text_sharp(self, f.pos - Vector2(0, rise), f.text, 13.0 * (1.0 + maxf(0.0, 0.15 - f.t) * 3.0), Color(f.col, 1.0 - pow(k, 3.0)), zoom, _base, 700)
	draw_set_transform_matrix(Transform2D.IDENTITY)


## A faint dot on every tile corner in view: the whole canvas is buildable.


## A soft, seamless stone texture tiled under the whole board.


func _draw_ground() -> void:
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


static func _make_ground() -> Texture2D:
	var noise := FastNoiseLite.new()
	noise.seed = 7
	noise.noise_type = FastNoiseLite.TYPE_SIMPLEX_SMOOTH
	noise.frequency = 0.008
	noise.fractal_octaves = 3
	var img := noise.get_seamless_image(256, 256)
	var grain := FastNoiseLite.new()
	grain.seed = 11
	grain.frequency = 0.35
	var fine := grain.get_seamless_image(256, 256)
	img.convert(Image.FORMAT_RGB8)
	var lo := Ui.GROUND_LO
	var hi := Ui.GROUND_HI
	for y in 256:
		for x in 256:
			# Mostly flat: a faint slow drift and a fine grain, nothing that reads as a pattern.
			var k := img.get_pixel(x, y).r * 0.7 + fine.get_pixel(x, y).r * 0.3
			img.set_pixel(x, y, lo.lerp(hi, clampf(0.5 + (k - 0.5) * 0.45, 0.0, 1.0)))
	img.generate_mipmaps()
	return ImageTexture.create_from_image(img)


func _draw_track() -> void:
	var pts := PackedVector2Array()
	for p in sim.path:
		pts.append(px(p))
	for layer: Array in [[TILE * 0.8, Ui.DOT], [TILE * 0.8 - 2.0, Ui.TRACK]]:
		# Separate segments with a disc on every corner give round joins.
		draw_circle(pts[0], layer[0] / 2.0, layer[1], true, -1.0, true)
		for i in range(1, pts.size()):
			draw_line(pts[i - 1], pts[i], layer[1], layer[0], true)
			draw_circle(pts[i], layer[0] / 2.0, layer[1], true, -1.0, true)
	_draw_portal(pts[0])
	var end := pts[-1]
	var hurt := maxf(0.0, 1.0 - _base_hit / 0.3)
	Ui.box(self, Rect2(end - Vector2(20, 20), Vector2(40, 40)), 11, Ui.BAD if hurt > 0.0 else Color("1e293b"), Ui.EDGE, 1.0)
	Ui.text_sharp(self, end, str(sim.lives), 15.0 + hurt * 6.0, Color.WHITE, zoom, _base)
	Ui.text_sharp(self, end - Vector2(0, 32), "BASE", 10, Ui.FAINT, zoom, _base)


## Where enemies come from: a swirl of arcs that spins up while a wave is spawning.


func _draw_portal(c: Vector2) -> void:
	var busy: bool = sim.state == "wave" and not sim.spawn_queue.is_empty()
	var spin := _time * (2.6 if busy else 0.9)
	var col := Ui.ACCENT
	Ui.disc(self, c, TILE * 0.48, Color(col, 0.1), Color(col, 0.5), 1.5)
	for i in 3:
		var r := TILE * (0.4 - i * 0.1)
		var a := spin * (1.0 + i * 0.6) * (-1.0 if i % 2 else 1.0) + i
		for k in 2:
			draw_arc(c, r, a + k * PI, a + k * PI + PI * 0.6, 16, Color(col, 0.9 - i * 0.2), 2.5 - i * 0.5, true)
	Ui.disc(self, c, TILE * 0.08 * (1.3 if busy else 1.0), col)


func _draw_prop(p: Dictionary) -> void:
	var col: Color = Ui.COL[p.kind]
	var s := TILE - 14.0
	var jolt := maxf(0.0, 1.0 - float(_hit.get(p.id, 1.0)) / 0.15) * 3.0
	var c := px(p.pos) + Vector2(randf() - 0.5, randf() - 0.5) * jolt
	var hurt: bool = p.hp < p.max_hp
	Ui.emoji(self, p.kind, c - Vector2(0, 3.0 if hurt else 0.0), TILE * 0.78)
	if hurt:
		var w := s - 12.0
		var at := Vector2(c.x - w / 2.0, c.y + s / 2.0 - 7.0)
		draw_rect(Rect2(at, Vector2(w, 3)), Ui.LINE)
		draw_rect(Rect2(at, Vector2(w * p.hp / p.max_hp, 3)), col)


## The freezer's slow zone: a soft, slowly churning cloud of frost with no hard edge. It always
## shows faintly, and thickens while enemies are inside it.
func _draw_frost_cloud(c: Vector2, reach: float, t: Dictionary) -> void:
	var thick := 1.0 if t.active else 0.45
	var rng := RandomNumberGenerator.new()
	rng.seed = t.id
	for i in 26:
		var spin := rng.randf_range(0.05, 0.16) * (1.0 if i % 2 else -1.0)
		var a := rng.randf() * TAU + _time * spin
		var r := reach * rng.randf_range(0.18, 0.36) * (1.0 + 0.08 * sin(_time * 0.9 + i))
		var d := (reach - r * 0.7) * sqrt(rng.randf())
		draw_circle(c + Vector2.from_angle(a) * d, r, Color(Color("67d4f5"), 0.05 * thick), true, -1.0, true)
	for i in 6:
		var a := rng.randf() * TAU - _time * 0.08
		draw_circle(c + Vector2.from_angle(a) * reach * rng.randf_range(0.1, 0.4), reach * 0.4, Color(Color("e0f7ff"), 0.025 * thick), true, -1.0, true)


## A snare sits flat on the path: a dark pad, the trap that snaps shut when it bites, and one
## pip per bite it has left.
func _draw_snare(t: Dictionary, c: Vector2) -> void:
	var picked: bool = t.id == selected_tower
	var snap := maxf(0.0, 1.0 - float(_kick.get(t.id, 1.0)) / 0.2)
	var born := minf(1.0, (_time - float(_born.get(t.id, -9.0))) / 0.3)
	var pop := 1.0 + sin(born * PI) * 0.25 if born < 1.0 else 1.0
	var r: float = TILE * (0.36 + t.level * 0.03) * pop
	draw_circle(c + Vector2(0, 2), r, Color(0.06, 0.09, 0.16, 0.35), true, -1.0, true)
	draw_circle(c, r, Ui.PLATE.darkened(0.15), true, -1.0, true)
	draw_arc(c, r, 0.0, TAU, 40, Ui.TEXT if picked else [Ui.EDGE, Color("cbd5e1"), Color("f5b301")][t.level], 2.0, true)
	draw_set_transform_matrix(_base * Transform2D(0.0, Vector2(1.0 + snap * 0.25, 1.0 - snap * 0.3), 0.0, c))
	Ui.emoji(self, "snare", Vector2.ZERO, TILE * (0.6 + t.level * 0.05))
	draw_set_transform_matrix(_base)
	var n: int = t.bites
	var most: int = Defs.TOWERS.snare.bites[t.level]
	var gap := minf(5.0, TILE * 0.8 / most)
	for i in most:
		var at := c + Vector2((i - (most - 1) / 2.0) * gap, r + 5.0)
		draw_circle(at, 1.7, Color("f59e0b") if i < n else Color(Ui.EDGE, 0.5), true, -1.0, true)


## Light runs out from a beacon to each tower it speeds up.
func _draw_beacon_rays(b: Dictionary, c: Vector2, col: Color) -> void:
	var r: float = sim.tower_range(b)
	for t: Dictionary in sim.towers:
		if t == b or t.kind == "beacon" or b.pos.distance_to(t.pos) > r:
			continue
		var to := px(t.pos)
		var k := fmod(_time * 1.2 + t.id * 0.37, 1.0)
		draw_line(c, to, Color(col, 0.22), 3.0, true)
		draw_circle(c.lerp(to, k), 3.0, Color(Color("fde68a"), 1.0 - k), true, -1.0, true)


## 0..1: how far an arc has recharged since its last strike.
func _charge(t: Dictionary) -> float:
	return 1.0 - float(t.cd) / float(Defs.TOWERS.arc.recharge[t.level])


## The arc's charge bar under its plate fills left to right; once full it glows and the coil
## throbs, ready to strike. Returns how much to swell the coil drawn on top.
func _draw_charge(c: Vector2, col: Color, charge: float) -> float:
	var w := TILE * 0.78
	var bar := Rect2(c + Vector2(-w / 2.0, TILE * 0.5 + 3.0), Vector2(w, 6.0))
	Ui.box(self, bar.grow(1.5), 4.5, Color(0.06, 0.09, 0.16, 0.75))
	if charge < 1.0:
		Ui.box(self, Rect2(bar.position, Vector2(maxf(bar.size.y, w * charge), bar.size.y)), 3.0, col.lightened(0.2))
		return 1.0 + charge * 0.06
	var beat := 0.5 + 0.5 * sin(_time * 9.0)
	Ui.box(self, bar.grow(1.5 + beat * 1.5), 5.0, Color(col.lightened(0.5), 0.35 * beat))
	Ui.box(self, bar, 3.0, col.lightened(0.25).lerp(Color.WHITE, beat * 0.6))
	return 1.08 + beat * 0.06


## 0..1: how far a laser has ramped up on its current target.
func _heat(t: Dictionary) -> float:
	return float(t.held) / Defs.TOWERS.laser.ramp_time if t.kind == "laser" else 0.0


func _draw_tower(t: Dictionary) -> void:
	var col: Color = Ui.COL[t.kind]
	var c := px(t.pos)
	var lv: int = t.level
	var picked: bool = t.id == selected_tower
	var reach := sim.tower_range(t) * TILE
	if picked and reach > 0.0:
		Ui.disc(self, c, reach, Color(Ui.ACCENT, 0.08), Color(Ui.ACCENT, 0.6), 1.2)
	if t.kind == "snare":
		_draw_snare(t, c)
		return
	if t.kind == "beacon":
		_draw_beacon_rays(t, c, col)
	if t.kind == "freezer":
		_draw_frost_cloud(c, reach, t)
	if t.active and t.kind == "pulse":
		# Waves roll out from a pulse tower.
		draw_circle(c, reach, Color(col, 0.05), true, -1.0, true)
		for i in 3:
			var k := fmod(_time * 1.5 + i / 3.0, 1.0)
			var a := (1.0 - k) * 0.6
			draw_circle(c, maxf(1.0, reach * k), Color(col.lightened(0.2), a * 0.5), false, 6.0 * (1.0 - k) + 1.0, true)
			draw_circle(c, maxf(1.0, reach * k), Color(1, 1, 1, a), false, 1.5, true)
	if t.beam_on:
		fx.draw_beam(self, c, px(t.beam), col, lv, _heat(t))
	# The plate stays put; the turret on it turns to aim and kicks back when it fires.
	var kick := maxf(0.0, 1.0 - float(_kick.get(t.id, 1.0)) / 0.16)
	var born := minf(1.0, (_time - float(_born.get(t.id, -9.0))) / 0.3)
	var pop := 1.0 + sin(born * PI) * 0.25 if born < 1.0 else 1.0
	_draw_plate(c, lv, col, picked, pop)
	var size := TILE * (0.72 + lv * 0.06) * pop
	if t.kind == "arc":
		size *= _draw_charge(c, col, _charge(t))
	if Ui.FACING.has(t.kind):
		var want: float = (px(t.beam) - c).angle() if t.beam_on else t.aim
		var face := lerp_angle(float(_turn.get(t.id, want)), want, 0.25)
		_turn[t.id] = face
		Ui.emoji_turned(self, t.kind, c - Vector2.from_angle(face) * kick * 5.0, size, face, _base)
	else:
		var spin := _time * 1.5 if t.kind == "freezer" and t.active else 0.0
		draw_set_transform_matrix(_base * Transform2D(spin, Vector2.ONE * (1.0 + kick * 0.12), 0.0, c))
		Ui.emoji(self, t.kind, Vector2.ZERO, size)
		draw_set_transform_matrix(_base)


## The base shows the level, the same for every tower: a plain steel plate, then a bigger plate
## with a silver frame, then a gold-rimmed plate with star studs.
func _draw_plate(c: Vector2, lv: int, col: Color, picked: bool, pop: float) -> void:
	var gold := Color("f5b301")
	var plate := TILE * (0.84 + lv * 0.05) * pop
	var box := Rect2(c - Vector2.ONE * plate / 2.0, Vector2.ONE * plate)
	Ui.box(self, Rect2(box.position + Vector2(0, 3), box.size), 12, Color(0.06, 0.09, 0.16, 0.2))
	var silver := Color("cbd5e1")
	var edge: Color = [Ui.EDGE, silver, gold][lv]
	Ui.box(self, box, 12, Ui.PLATE, Ui.TEXT if picked else edge, 2.0 if picked or lv > 0 else 1.5)
	if lv >= 1:
		Ui.loop(self, Ui.round_pts(box.grow(-5.0), 8), Color(edge, 0.4), 1.5)
	for k in 4:
		var at := c + Vector2(plate * 0.36, plate * 0.36).rotated(k * PI / 2.0)
		if lv == 2:
			fx.star(self, at, 3.4, PI / 4.0, gold)
		else:
			draw_circle(at, 1.8 + lv * 0.4, Ui.EDGE if lv == 0 else silver, true, -1.0, true)


## The tower being bought, snapped to the tile under the pointer, with its reach.


func _draw_ghost() -> void:
	if drag.is_empty() or drag.cell == NONE:
		return
	var ok: bool = sim.can_place(drag.kind, drag.cell) and sim.can_buy(drag.kind)
	var col: Color = Ui.ACCENT if ok else Ui.BAD
	var c := px(Vector2(drag.cell) + Vector2(0.5, 0.5))
	var reach: float = Defs.TOWERS[drag.kind].range[0] * TILE
	if reach > 0.0:
		Ui.disc(self, c, reach, Color(col, 0.08), Color(col, 0.6), 1.2)
	# The ghost is the tower as it will stand: its base, then the turret on top.
	if drag.kind == "snare":
		var r := TILE * 0.36
		draw_circle(c, r, Ui.PLATE.darkened(0.15), true, -1.0, true)
		draw_arc(c, r, 0.0, TAU, 40, Ui.EDGE if ok else Ui.BAD, 2.0, true)
	else:
		_draw_plate(c, 0, col, false, 1.0)
	if not ok:
		var plate := TILE * 0.84
		Ui.box(self, Rect2(c - Vector2.ONE * plate / 2.0, Vector2.ONE * plate), 12, Color(Ui.BAD, 0.28), Ui.BAD, 2.0)
	var size := TILE * (0.6 if drag.kind == "snare" else 0.72)
	Ui.emoji(self, drag.kind, c, size, Color.WHITE if ok else Color(1, 0.6, 0.6, 0.75))


## A coloured token whose number is the hit points it has left.


func _draw_enemy(e: Dictionary) -> void:
	var c := px(e.pos)
	# Enemies grow in at the start and swell for a moment when a shot lands.
	var punch := maxf(0.0, 1.0 - float(_hit.get(e.id, 1.0)) / 0.12)
	var size: float = Defs.ENEMIES[e.kind].r * TILE * 2.5 * minf(1.0, float(_age.get(e.id, 1.0)) / 0.2) * (1.0 + punch * 0.18)
	var ahead: Vector2 = sim.point_at(e.d + 0.3) - e.pos
	var want: float = ahead.angle() if ahead.length() > 0.01 else float(_turn.get(e.id, 0.0))
	var face := lerp_angle(float(_turn.get(e.id, want)), want, 0.2)
	_turn[e.id] = face
	var tint := Color.WHITE
	if float(_burn.get(e.id, 0.0)) > 0.0:
		tint = Color(1, 0.72, 0.68)
	elif e.cold > 0.0:
		tint = Color(0.72, 0.92, 1.0)
	elif e.bare > 0.0 and Defs.ENEMIES[e.kind].has("armor"):
		tint = Color(1.0, 0.85, 0.6)
	if not sim.visible(e):
		# An unrevealed phantom is a faint shimmer that nothing can hit.
		tint = Color(0.8, 0.85, 1.0, 0.22 + 0.08 * sin(_time * 6.0 + e.id))
	elif Defs.ENEMIES[e.kind].get("phantom", false):
		tint = Color(0.85, 0.75, 1.0)
	var wiggle := sin(_time * 18.0 + e.id) * 0.1
	Ui.emoji_turned(self, e.kind, c, size, face + wiggle, _base, tint)



func _draw_shots() -> void:
	for s: Dictionary in sim.shots:
		var c := px(s.pos)
		var lv: int = s.get("lv", 0)
		var k := 1.0 + lv * 0.25
		if s.kind == "cannon":
			# The shell arcs up off the board and its shadow stays on the ground.
			var lift := sin(PI * minf(1.0, s.t / Defs.SHELL_FLIGHT))
			var up := c - Vector2(0, lift * 40.0)
			draw_circle(c, (7.0 + lift * 2.0) * k, Color(0.06, 0.09, 0.16, 0.24 - lift * 0.12), true, -1.0, true)
			draw_set_transform_matrix(_base * Transform2D(s.t * 9.0, Vector2.ONE * (1.0 + lift * 0.4), 0.0, up))
			Ui.emoji(self, "cannon", Vector2.ZERO, 30.0 * k)
			draw_set_transform_matrix(_base)
			continue
		var src: String = s.get("src", "blaster")
		var col: Color = Ui.COL[src]
		var d := Vector2.from_angle(s.dir)
		var n := d.orthogonal()
		match src:
			"blaster":
				# An energy slug: dark rim, bright body, white-hot nose; higher levels run bigger and hotter.
				var l := 17.0 * k
				var w := 7.5 * k
				draw_colored_polygon(PackedVector2Array([c + d * l * 0.7, c + n * w, c - d * l * 1.3, c - n * w]), col.darkened(0.15))
				draw_colored_polygon(PackedVector2Array([c + d * l * 0.55, c + n * w * 0.6, c - d * l * 0.8, c - n * w * 0.6]), col.lightened(0.45 + lv * 0.15))
				draw_circle(c + d * l * 0.2, w * 0.38, Color.WHITE, true, -1.0, true)
			"needle":
				var tail := 64.0 * k
				draw_polyline_colors(PackedVector2Array([c - d * tail, c]), PackedColorArray([Color(col, 0.0), col]), 5.5 * k, true)
				draw_line(c - d * tail * 0.4, c, Color.WHITE, 2.4 * k, true)
				fx.tri(self, c, s.dir, 8.0 * k, 12.0 * k, col.lightened(0.5) if lv < 2 else Color.WHITE)
			_:
				# An arrow: fading streak, dark shaft, steel head, coloured fletching.
				k *= 1.5
				var head := Color("e2e8f0") if lv < 2 else Color("fbbf24")
				draw_polyline_colors(PackedVector2Array([c - d * 34.0 * k, c - d * 8.0]), PackedColorArray([Color(col, 0.0), Color(col.lightened(0.3), 0.7)]), 5.0 * k, true)
				draw_line(c - d * 16.0 * k, c, Color("334155"), 2.4 * k, true)
				fx.tri(self, c - d * 2.0, s.dir, 8.0 * k, 9.0 * k, head)
				for side in [-1.0, 1.0]:
					fx.tri(self, c - d * 14.0 * k, s.dir + PI * 0.82 * side, 3.0 * k, 7.0 * k, col)
