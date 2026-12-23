extends Node2D
## Squad defense on screen. Between rounds the player picks an artifact and places it in the room
## left of the base. The squad is commanded like in an RTS, in the build phase and in battle.
## Left-drag box-selects, a click picks one unit
## (double-click: every one of its kind), shows the enemy under it, or focuses the room under it, right-click moves or attacks
## the enemy under it, F then click attack-moves, H holds, Q uses the lead unit's ability, E switches its mode
## (siege; a mode with a circle waits for a click, and Shift+E moves the circle). Units of one kind show their paths beside the command card. Ctrl+1-9 sets a group and
## 1-9 recalls it. Tab goes from room to room. WASD, arrow keys or
## a middle-drag pan, the wheel, a two-finger scroll or a pinch zooms, Space looks at the busiest room. A finished run offers
## unlocks. The view only reads `sim`; input becomes sim commands.

const Sprites := preload("res://view/sprites.gd")
const Fluent := preload("res://view/fluent.gd")
const Squad := preload("res://sim/squad.gd")
const D := preload("res://sim/squad_defs.gd")
const Ui := preload("res://view/ui.gd")
const Fx := preload("res://view/fx.gd")
const Anim := preload("res://view/anim.gd")
const Pix := preload("res://view/pix.gd")
const Attacks := preload("res://view/attacks.gd")
const Flair := preload("res://view/flair.gd")
const Kits := preload("res://view/kits.gd")
const Words := preload("res://view/words.gd")
const Rich := preload("res://view/rich.gd")
const Card := preload("res://view/card.gd")
const RichFloor := preload("res://view/rich_floor.gd")

signal leave
signal unlock(kind: String) # a kind picked on the end screen, to keep for later runs
signal zoom_picked(speed: int) # a zoom speed picked in the menu, to keep

const TILE := 48.0
const FEATURE_COL := {"plinth": Color("f59e0b"), "shrine": Color("22c55e"), "sandbag": Color("b08d57"), "tar": Color("292524")}
const T := Pix.T # board units per art pixel: a 16 px sprite is one tile
const ZOOM_MIN := 0.3
const ZOOM_MAX := 2.0
const ZOOM_NOTCH := 1.15 # how much one notch of a mouse wheel zooms
const ZOOM_SCROLL := 1.04 # and one unit of trackpad scroll
const SPEEDS := [0.25, 0.5, 1.0, 2.0, 3.0, 4.0, 6.0, 8.0] # the admin panel's dial
const SEL_COLS := 10 # selected units across a page of the selection panel
const SEL_ROWS := 2
const PANEL_W := 560.0 # the window at the bottom that the selection and every card share
const PANEL_H := 144.0
const TIP_W := 380.0 # where a tooltip's lines wrap
const RUIN_WAIT := 0.4 # seconds from the last bug falling to everything blowing up
const RUIN_REST := 1.4 # and to look at what is left before the artifact cards come up
const SIM_BUDGET := 24000 # microseconds of a frame the sim may take before the game slows down instead
const ZOOM_SPEEDS := 9 # settings in the Escape menu; each zooms half as fast again as the last
const ZOOM_SPEED := 5 # the one that changes nothing
const LIFT := 10 # art pixels a flyer hovers above its shadow
const PAN_SPEED := 800.0
const BAR_H := 46.0
const CMD := 64.0 # a command card button
const SHOP_ROW := 58.0
const AMBER := Color("f59e0b")
const SELECT := Color("22c55e")
const MARK_TIME := 0.45 # how long a click marker stays
static var ABILITY_KEYS := Words.NAMES
## Fluent emoji on each ability's button.
const ABILITY_GLYPH := {"volley": "🏹", "charge": "💥", "mend": "❤️‍🩹", "quake": "🌋", "build": "🛠️", "rampart": "🧱",
	"nova": "✨", "meteor": "☄️", "barrage": "🚀", "siege": "🎯", "burrow": "🕳️", "brace": "🛡️", "napalm": "🔥",
	"hop": "🌾", "stim": "💉", "storm": "🌩️", "dominate": "🧠", "copy": "👥", "dig": "🕳️", "shield": "🛡️", "fear": "📣", "unload": "📦", "tunnel": "🕳️", "regrow": "🌱",
	"cloak": "👻", "yamato": "☀️", "nuke": "☢️", "land": "🛬", "defend": "🎯", "fungus": "🍄", "changeling": "🎭", "abduct": "👅", "shade": "👤",
	"nova_ball": "🔮", "lift": "🛸", "align": "🔺", "stasis": "🧊", "phase": "🌀", "watch": "👁️", "timewarp": "⏰"}
const HEADROOM := {"devourer": 4, "devourer_basic": 4, "devourer_brute": 5, "devourer_slinger": 9, "devourer_seer": 9, "devourer_ghoul": 4, "devourer_caller": 10, "devourer_hulk": 6, "flesh_tailor": 9, "husk_shepherd": 8, "brood_matron": 14, "herald": 13, "science_balloon": 7, "battle_bus": 5, "conscript": 3, "cook": 5,"blight_lord": 9, "recall_lotus": 9, "discord_lily": 8, "root_smith": 6, "longneck": 12, "whip_worm": 20, "tunnel_worm": 3, "plague_grub": 6, "rewind_clock": 10, "last_bell": 7, "last_bell_ring": 7, "last_bell_spent": 7, "lodestone": 7, "fate_die": 2, "hero_egg": 4, "duplicator": 5, "whetstone": 3, "scapegoat": 5, "sun_reed": 20, "chopper": 10, "cruiser": 13, "storm_lotus": 13, "canopy_ark": 14, "seed_gate": 9, "burstpod": 8, "sporecap": 7, "glaive_fern": 6, "gazer": 5} # art pixels a head stands over its canvas
const SNAP := 2.5 # tiles from the pointer a single target is caught at
const SNAP_PX := 48.0 # and HUD units, for when the map is small
const TOUCH_PX := 11.0 # HUD units round a body a click still hits
const NO_PLATE := ["burrow", "latch", "land", "defend", "phase", "watch"] # modes that need no footing under the unit
const CREEP := Color("6b3f5e") # creep's purple-brown
const BARK := Color("38bdf8")
const ENERGY := Color("d46bf5")
const RELIC_FPS := 7.0 # frames a second of an artifact's idle
## Stats a path's card compares with its base kind, and their short labels.
const PATH_STATS := [["hp", "HP"], ["dmg", "DMG"], ["range", "RNG"], ["rate", "SPD"], ["speed", "MOVE"]]

var sim: Squad
var unlocked: Array = [] # base kinds this player has; empty means every kind
var focus := 0 # the room Tab goes on from
var _ruin: Array = [] # a cleared round's army and turrets still to blow up: {body, turret}
var _ruin_left := 0.0 # seconds until the cards or the end screen may show
var _last_tile := {"t": -9.0, "id": -1, "of": []} # the last tile of the selection panel clicked, and what was selected
var _page := 0 # the open page of the selection panel
var held := -1 # the offered artifact picked up to place, or -1
var _reported := false
var _offer: Array = [] # kinds offered on the end screen
var _picks_left := 0
var _pan_seen := Vector2.INF
var screen := Rect2()
var zoom := 1.0
var _zoom_to := 1.0 # the zoom it glides to
var _zoom_pin := Vector2.ZERO # the pointer it glides around
var zoom_speed := ZOOM_SPEED # 1 to ZOOM_SPEEDS, kept by view/app.gd
var pan := Vector2.ZERO
var paused := false
var menu := false
var selected: Array = []
var watched := -1 # the bug or turret whose card shows while nothing of ours is selected, or one of:
const NOTHING := -1
const CRYSTAL := -2
const SPAWNER := -3
const RELIC := -10 # less the slot of an artifact
var groups := {}
var mode := "" # "", "attack", "cast", "circle", "load", "tunnel" or "regrow": the next left click is an order
var ui: Node2D
var fx := Fx.new()
var anim := Anim.new()
var atk: Attacks = Flair.new() if Rich.on else Attacks.new()
var kits := Kits.new()
var card := Card.new()

var _terrain: Node2D
var admin := false # the admin panel is open (Ctrl or Cmd + Shift + S)
var speed := 1.0 # how fast the game runs
var _pace := 1.0 # and how fast it manages to, smoothed
var _acc := 0.0
var lag := 0.0 # seconds the drawn moment is behind the sim's last tick
var _was := {} # body id -> where it stood one tick ago
# What is asked of every body many times in one frame, kept while nothing moves (see _hold_still).
var _drawing := false
var _stood := {} # body id -> stands()
var _mids := {} # bug id -> _middle()
var _tops := {} # unit id -> _unit_drawn()
var _sizes := {} # bug kind -> _bug_dims()
var _time := 0.0
var _shake := 0.0
var _box := {}
var _pan_from := Vector2.INF
var _mouse := Vector2.ZERO # in HUD coordinates
var _hits: Array = []
var _shop_open := false
var _panel := Rect2() # the right-hand panel as last drawn
var _last_click := {"t": -9.0, "id": -1}
var _last_group := {"t": -9.0, "n": -1}
var _beams: Array = [] # {a, b, t}
var _texts: Array = [] # {pos, text, col, t}
var _marks: Array = [] # move and attack markers: {pos, col, t}
var _toast := {"text": "", "t": 0.0}
var _levels: Array = [] # zooms that keep an art pixel a whole number of screen pixels
var _creep_layer: Node2D
var _creep_tex: Texture2D # held here because the canvas only keeps its id
var _creep_seen := -1


## Walk frame for a body: legs swap only while the sim has it walking, never from being nudged.
func _frame(id: int, walking: bool) -> int:
	if not walking:
		return 0
	return 1 + int(_time * 8.0 + id * 0.37) % 2


## The sprite frame for an attack pose from Anim.attack_pose (2 wind-up, 1 blow), else `walk`.
func _pose_frame(atk: int, walk: int) -> int:
	return Sprites.WIND if atk == 2 else Sprites.ATK if atk == 1 else walk


## A kind's colour: its pack's, else the shared palette's.
func _col(kind: String) -> Color:
	if D.UNITS.has(kind) and D.UNITS[kind].has("color"):
		return Color(D.UNITS[kind].color)
	return Ui.COL.get(kind, Ui.ACCENT)


func _name(kind: String) -> String:
	if D.UNITS.has(kind):
		return D.UNITS[kind].get("name", kind)
	if D.BUGS.has(kind):
		return D.BUGS[kind].name
	return kind.capitalize()


## Panel and card icons: the kind's pixel art at a whole number of screen pixels per art pixel,
## else its Fluent emoji upright.
func _icon(ci: CanvasItem, kind: String, at: Vector2, size: float) -> void:
	var p := Sprites.pixel(kind)
	if p != null:
		_pixel_icon(ci, p, at, size)
		return
	var t := Fluent.texture(Sprites.glyph(kind), size * Sprites.screen_scale(ci))
	if t != null:
		ci.draw_texture_rect(t, Rect2(at - Vector2.ONE * size / 2.0, Vector2.ONE * size), false)


## Pixel art fitted to about `size` (HUD units) and snapped to the screen's pixels.
func _pixel_icon(ci: CanvasItem, p: Texture2D, at: Vector2, size: float, tint := Color.WHITE) -> void:
	var s := Sprites.screen_scale(ci)
	var w := float(maxi(p.get_width(), p.get_height()))
	var fit := size * s * 1.25
	var n := floorf(fit / w) if fit >= w else 1.0 / ceilf(w / fit)
	var d := Vector2(p.get_size()) * n / s
	ci.draw_texture_rect(p, Rect2(((at - d / 2.0) * s).round() / s, d), false, tint)


## Whether a bug flies: from the bug itself or its kind (none do yet).
func _bug_air(b: Dictionary) -> bool:
	return b.get("air", D.BUGS[b.kind].get("air", false))


## How far above its ground point a body is drawn, in board units: flyers hover LIFT art pixels
## up and bob by one, slowly.
func _lift(air: bool, id: int) -> float:
	if not air:
		return 0.0
	return (LIFT + 0.5 + 0.5 * sin((_time * 0.8 + id * 0.37) * PI)) * T


## The small hop of a walking body whose art has no walk frame.
func _hop(kind: String, id: int, walking: bool) -> Vector2:
	if not walking or Sprites.pixel(kind) == null or Sprites.pixel(kind, 1) != null:
		return Vector2.ZERO
	return Vector2(0, -T * absf(sin((_time * 8.0 + id * 0.37) * PI / 2.0)))


## Where a body stands as drawn, in board units, on a whole screen pixel: between its last two
## ticks, so it glides at any frame rate. One that moved over a tile in a tick has jumped.
func stands(b: Dictionary) -> Vector2:
	if _drawing and _stood.has(b.id):
		return _stood[b.id]
	var p: Vector2 = b.pos
	var was: Vector2 = _was.get(b.id, p)
	if was.distance_squared_to(p) < 1.0:
		p = p.lerp(was, lag / Squad.DT)
	p = Pix.snap(px(kits.glide(b.id, p)))
	if _drawing:
		_stood[b.id] = p
	return p


## The middle of a bug as drawn: a flyer's, or one held or thrown in the air, is up above where it stands.
func _middle(b: Dictionary, air: bool) -> Vector2:
	if _drawing and _mids.has(b.id):
		return _mids[b.id]
	var p := Pix.snap(stands(b) - Vector2(0, _lift(air, b.id) + kits.over(b.id)))
	if _drawing:
		_mids[b.id] = p
	return p


## From now to `false` nothing moves, so where bodies are drawn need only be worked out once.
func _hold_still(yes: bool) -> void:
	_stood.clear()
	_mids.clear()
	_tops.clear()
	_drawing = yes


## Whether a bug is drawn over the ones on the floor.
func _bug_up(b: Dictionary) -> bool:
	return _bug_air(b) or kits.raised(b.id)


func _unit_dims(u: Dictionary) -> Vector2:
	return Sprites.dims(u.kind, sim.ustats(u).r * TILE * 2.6)


func _bug_dims(b: Dictionary) -> Vector2:
	if not _sizes.has(b.kind):
		_sizes[b.kind] = Sprites.dims(b.kind, D.BUGS[b.kind].r * TILE * 2.9)
	return _sizes[b.kind]


## Where a unit is drawn, in tiles: flyers sit above their shadows.
func _unit_drawn(u: Dictionary) -> Vector2:
	if _drawing and _tops.has(u.id):
		return _tops[u.id]
	var p := Pix.snap(stands(u) - Vector2(0, _lift(true, u.id) * kits.high(u) + kits.over(u.id))) / TILE
	if _drawing:
		_tops[u.id] = p
	return p


func _ready() -> void:
	texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	atk.v = self
	kits.v = self
	card.v = self
	_terrain = Node2D.new()
	_terrain.show_behind_parent = true
	_terrain.draw.connect(_draw_terrain)
	add_child(_terrain)
	_creep_layer = Node2D.new()
	_creep_layer.show_behind_parent = true
	_creep_layer.draw.connect(_draw_creep)
	add_child(_creep_layer)
	var layer := CanvasLayer.new()
	add_child(layer)
	ui = Node2D.new()
	ui.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	ui.draw.connect(_draw_ui)
	layer.add_child(ui)
	get_viewport().size_changed.connect(_layout)
	_layout()
	restart()
	if not Sprites.ready():
		Sprites.bake(self)


## Swaps the art style in play; effects in the air are dropped.
func set_rich(yes: bool) -> void:
	Rich.enable(yes)
	_sizes.clear()
	atk = Flair.new() if Rich.on else Attacks.new()
	atk.v = self
	_terrain.queue_redraw()
	_creep_layer.queue_redraw()


func _layout() -> void:
	screen = get_viewport().get_visible_rect()
	Ui.fit(_stretch())
	_levels = levels_for(_stretch())
	if sim != null:
		set_zoom(zoom)


## Screen pixels per HUD unit (the window's stretch).
func _stretch() -> float:
	return get_viewport().get_final_transform().get_scale().x


## Zooms at which one art pixel covers a whole number of screen pixels (k / (T * stretch)),
## smallest first; empty when the window is too small for any (headless runs): zoom is then free.
static func levels_for(stretch: float) -> Array:
	var out: Array = []
	for k in range(1, 49):
		var z := k / (T * stretch)
		if z >= ZOOM_MIN - 0.001 and z <= ZOOM_MAX + 0.001:
			out.append(z)
	return out


## The part of the screen the whole map is fitted in: right of the shop.
func _map_view() -> Rect2:
	return Rect2(screen.position + Vector2(20 + 288 + 16, 12), screen.size - Vector2(20 + 288 + 16 + 12, 24)) if screen.size.x > 900.0 else screen.grow(-12.0)


## The zoom that shows the whole map.
func _zoom_out() -> float:
	var room := _map_view().size / (Vector2(sim.size).max(Vector2.ONE) * TILE)
	return minf(ZOOM_MIN, minf(room.x, room.y))


## The whole map in view, as every run opens.
func see_all() -> void:
	zoom = _zoom_out()
	_zoom_to = zoom
	pan = _map_view().get_center() - Vector2(sim.size) / 2.0 * TILE * zoom
	_clamp()
	_pan_seen = pan


func set_zoom(z: float) -> void:
	zoom = clampf(z, _zoom_out(), ZOOM_MAX)
	var best := INF
	for l: float in _levels:
		if absf(l - z) < best:
			best = absf(l - z)
			zoom = l
	_zoom_to = zoom
	_clamp()


func restart(game_seed := 0) -> void:
	sim = Squad.new()
	sim.start(game_seed if game_seed != 0 else randi(), unlocked)
	_reported = false
	_offer = []
	_picks_left = 0
	focus = 0
	held = -1
	selected = []
	watched = -1
	groups.clear()
	mode = ""
	menu = false
	paused = false
	fx.clear()
	anim.clear()
	atk.clear()
	kits.clear()
	_beams.clear()
	_texts.clear()
	_marks.clear()
	_was.clear()
	_ruin.clear()
	_ruin_left = 0.0
	_terrain.queue_redraw()
	focus = sim.rooms.size() - 1
	see_all()


func focus_room() -> int:
	return clampi(focus, 0, maxi(0, sim.rooms.size() - 1))


## The room nearest the middle of the screen.
func _room_in_view() -> int:
	var mid := board_at(screen.get_center())
	var best := 0
	var bd := INF
	for i in sim.rooms.size():
		var d: float = sim.rooms[i].centre.distance_to(mid)
		if d < bd:
			bd = d
			best = i
	return best


func px(v: Vector2) -> Vector2:
	return v * TILE


func board_at(hud: Vector2) -> Vector2:
	return (hud - position) / zoom / TILE # position, not pan: the board is drawn on whole pixels


func look_at_tile(at: Vector2) -> void:
	_zoom_to = zoom
	pan = screen.get_center() - at * TILE * zoom
	_clamp()


func _clamp() -> void:
	var map := Vector2(sim.size) * TILE * zoom
	var lo := screen.get_center() - map
	var hi := screen.get_center()
	pan = pan.clamp(Vector2(minf(lo.x, hi.x), minf(lo.y, hi.y)), Vector2(maxf(lo.x, hi.x), maxf(lo.y, hi.y)))
	# On whole screen pixels, so art pixels never shimmer as the map slides.
	var s := _stretch()
	position = (pan * s).round() / s if not _levels.is_empty() else pan
	scale = Vector2.ONE * zoom
	Pix.step = 1.0 / (zoom * s) if not _levels.is_empty() else 1.0


## Zooms by `f` around `at`, times the player's zoom speed; the view glides there.
func _zoom_at(at: Vector2, f: float) -> void:
	_zoom_to = clampf(_zoom_to * pow(f, pow(1.5, zoom_speed - ZOOM_SPEED)), _zoom_out(), ZOOM_MAX)
	_zoom_pin = at


## One frame of that glide: the spot under the pointer stays under it.
func _glide_zoom(delta: float) -> void:
	if zoom == _zoom_to:
		return
	var under := (_zoom_pin - pan) / zoom
	zoom *= pow(_zoom_to / zoom, 1.0 - exp(-16.0 * delta))
	if absf(zoom / _zoom_to - 1.0) < 0.001:
		zoom = _zoom_to
	pan = _zoom_pin - under * zoom
	_clamp()


# --- the loop ---

func _process(delta: float) -> void:
	var keys := Vector2(
		float(Input.is_key_pressed(KEY_LEFT) or Input.is_key_pressed(KEY_A)) - float(Input.is_key_pressed(KEY_RIGHT) or Input.is_key_pressed(KEY_D)),
		float(Input.is_key_pressed(KEY_UP) or Input.is_key_pressed(KEY_W)) - float(Input.is_key_pressed(KEY_DOWN) or Input.is_key_pressed(KEY_S)))
	if keys != Vector2.ZERO and not menu and not Input.is_key_pressed(KEY_CTRL) and not Input.is_key_pressed(KEY_META):
		pan += keys * PAN_SPEED * delta
		_clamp()
	if not paused and not menu:
		_acc += delta * speed
		var steps := 0
		var began := Time.get_ticks_usec()
		while _acc >= Squad.DT and steps < 40 and (steps == 0 or Time.get_ticks_usec() - began < SIM_BUDGET):
			_was.clear()
			for list: Array in [sim.units, sim.bugs]:
				for b: Dictionary in list:
					_was[b.id] = b.pos
			kits.mark()
			sim.step()
			_take_events()
			_acc -= Squad.DT
			steps += 1
		_acc = minf(_acc, Squad.DT)
		lag = Squad.DT - _acc
		if delta > 0.0:
			_pace = lerpf(_pace, steps * Squad.DT / delta, 0.05)
		_animate(delta * speed)
	if sim.over() and not _reported:
		_reported = true
		_picks_left = sim.unlock_picks()
		_offer = sim.unlock_offer(_owned())
	# Moving the camera focuses the room it comes to rest over.
	if pan != _pan_seen:
		if _pan_seen != Vector2.INF and not sim.rooms.is_empty():
			focus = _room_in_view()
		_pan_seen = pan
	_shake *= exp(-14.0 * delta)
	_glide_zoom(delta)
	_toast.t = maxf(0.0, _toast.t - delta)
	var alive := {}
	for u: Dictionary in sim.units:
		alive[u.id] = true
	selected = selected.filter(func(id: int) -> bool: return alive.has(id))
	if not selected.is_empty() or not _watchable():
		watched = NOTHING
	if sim.creep_ver != _creep_seen and _ruin_left <= 0.0:
		_creep_seen = sim.creep_ver
		_creep_layer.queue_redraw()
	if mode in ["tunnel", "regrow"] and _crossing(_lead()) != mode or mode in ["cast", "circle", "load"] and selected.is_empty():
		mode = ""
	queue_redraw()
	ui.queue_redraw()


func _animate(dt: float) -> void:
	_time += dt
	fx.advance(dt)
	anim.advance(dt)
	for list: Array in [_beams, _texts, _marks]:
		for x: Dictionary in list:
			x.t += dt
	_beams = _beams.filter(func(b: Dictionary) -> bool: return b.t < 0.25)
	_texts = _texts.filter(func(f: Dictionary) -> bool: return f.t < 1.1)
	_marks = _marks.filter(func(m: Dictionary) -> bool: return m.t < MARK_TIME)
	fx.portal(px(sim.nest), (Color("83ae5e") if randf() < 0.5 else Color("9563dc")) if RichFloor.on() else Ui.BAD, sim.state == "wave", dt)
	for u: Dictionary in anim.holds(sim.units):
		var d := _unit_dims(u)
		fx.plant(px(u.pos) + Vector2(0, d.y * 0.5 - 2 * T), maxf(4 * T, d.x * 0.36), Anim.side(u.face))
	for b: Dictionary in sim.bugs:
		if b.slow_t > 0.0:
			fx.chilled(px(b.pos), D.BUGS[b.kind].r * TILE, dt)
	_hold_still(true)
	atk.tick(dt)
	_hold_still(false)
	_run_ruin(dt)
	kits.tick(dt)


func _take_events() -> void:
	for e: Dictionary in sim.events:
		var at := px(e.pos) if e.has("pos") else Vector2.ZERO
		anim.event(e, at, px(e.to) if e.get("to") is Vector2 else at)
		if kits.event(e):
			continue
		_crossing_fx(e, at)
		if atk.event(e):
			continue
		match e.type:
			"kill":
				fx.shatter(at, _col(e.kind), D.BUGS[e.kind].r * TILE, e.kind == "boss")
				if e.kind == "boss":
					_shake = maxf(_shake, 8.0)
			"down":
				fx.shatter(at, _col(e.kind), TILE * 0.4, true)
				_texts.append({"pos": at, "text": _name(e.kind), "col": Ui.BAD, "t": 0.0})
				_shake = maxf(_shake, 3.0)
			"shoot":
				fx.muzzle(at, e.dir, _col(e.kind), e.kind in ["mortar", "sapper"] or sim.find(e.get("id", -1)).get("moded", false), 1.0)
			"strike":
				fx.impact(at, e.dir, _col(e.kind), 1.3 if sim.find(e.id).get("champion", false) else 1.0)
			"hit":
				fx.impact(at, e.dir, _col(e.kind), 1.0)
				if e.kind == "glue":
					fx.ring(at, Ui.COL.glue, 4.0, 18.0, 0.3, 3.0)
			"boom":
				if e.kind == "hive":
					fx.impact(at, 0.0, Ui.COL.hive, 1.2)
					fx.ring(at, Ui.COL.hive, 4.0, e.radius * TILE, 0.3, 3.0)
					continue
				fx.explode(at, e.radius * TILE)
				_shake = maxf(_shake, 2.0 + e.radius * 2.0)
			"raise":
				fx.ring(at, BARK, 4.0, TILE, 0.45, 3.0)
			"line":
				for i in 6:
					fx.impact(at.lerp(px(e.to), (i + 1) / 6.0), e.dir, _col(e.kind), 0.7)
			"charge", "hatch":
				fx.ring(at, _col(e.kind), 4.0, TILE * 0.7, 0.25, 2.0)
			"land":
				fx.ring(at, _col(e.kind), 4.0, e.radius * TILE, 0.3, 3.0)
			"zap":
				fx.discharge(at, Ui.COL.lightning)
				fx.zap(at, px(e.to), [], Ui.COL.lightning)
				_shake = maxf(_shake, 1.5)
			"laser":
				_beams.append({"a": at, "b": px(e.to), "t": 0.0})
			"bite":
				if e.ranged:
					fx.impact(px(e.to), (e.to - e.pos).angle(), Ui.COL.spitter, 0.8)
			"cast":
				_cast_fx(e, at)
			"specialize":
				fx.ring(at, AMBER, 4.0, TILE * 1.1, 0.45, 3.0)
				fx.add("dots", at, 0.5, {"col": _col(e.kind), "n": 10, "reach": TILE, "r": 2.5})
			"mode":
				fx.ring(at, _col(e.kind), TILE * 0.3, TILE * 0.9, 0.35, 3.0)
			"join", "summon", "merge", "place":
				fx.ring(at, _col(e.kind), 4.0, TILE * 0.8, 0.4, 3.0)
				if e.type == "merge":
					fx.add("dots", at, 0.5, {"col": Color("fbbf24"), "n": 12, "reach": TILE, "r": 2.5})
				if e.type == "summon":
					_shake = maxf(_shake, 6.0)
					fx.ring(at, AMBER, 10.0, TILE * 2.5, 0.6, 4.0)
			"lunge":
				fx.ring(at, Color(Ui.BAD, 0.7), 4.0, TILE * 0.7, 0.25, 2.0)
			"gone":
				fx.shatter(at, Ui.COL.get(e.kind, Ui.MUTED), TILE * 0.4, not e.expired)
				if e.expired:
					fx.ring(at, Color(Ui.MUTED, 0.8), TILE * 0.5, TILE * 0.9, 0.3, 2.0)
			"leak":
				_shake = maxf(_shake, 1.5)
				fx.ring(px(sim.hive), Ui.BAD, TILE * 0.6, TILE * 1.0, 0.3, 2.0)
			"roll":
				_shake = maxf(_shake, 5.0)
				fx.ring(at, Ui.ACCENT, 10.0, TILE * 4.0, 0.6, 4.0)
			"cleared":
				held = -1
				_start_ruin(e)
			"artifact":
				fx.ring(px(sim.slot_pos(e.slot)), AMBER, 8.0, TILE * 1.2, 0.5, 4.0)
				fx.add("dots", px(sim.slot_pos(e.slot)), 0.5, {"col": AMBER, "n": 12, "reach": TILE, "r": 2.5})
	sim.events.clear()


## A cleared round takes everything with it: the army and its turrets stay on screen and blow up
## all at once. The camera stays put.
func _start_ruin(e: Dictionary) -> void:
	_ruin.clear()
	for list: String in ["turrets", "units"]:
		for x: Dictionary in e[list]:
			var body: Dictionary = x.duplicate()
			if list == "units":
				body.merge({"firing": false, "walking": false, "wind": 0.0, "target": -1}, true)
			_ruin.append({"body": body, "turret": list == "turrets"})
	_ruin_left = 0.0 if _ruin.is_empty() else RUIN_WAIT + RUIN_REST


func _run_ruin(dt: float) -> void:
	_ruin_left -= dt
	if _ruin.is_empty() or _ruin_left > RUIN_REST:
		return
	for q: Dictionary in _ruin:
		var at := px(_unit_drawn(q.body)) if not q.turret else px(q.body.pos)
		var down := {"type": "down", "id": q.body.id, "kind": q.body.kind, "pos": at / TILE}
		if not atk.event(down):
			fx.shatter(at, _col(q.body.kind), TILE * 0.4, true)
	_shake = maxf(_shake, 8.0)
	_ruin.clear()


func _cast_fx(e: Dictionary, at: Vector2) -> void:
	var col: Color = _col(e.kind)
	match e.ability:
		"brace":
			fx.ring(at, Ui.ACCENT, TILE * 0.4, TILE * 1.4, 0.4, 3.0)
		"mend":
			fx.ring(at, Ui.GOOD, TILE * 0.4, TILE * 3.0, 0.5, 3.0)
			fx.add("dots", at, 0.5, {"col": Ui.GOOD, "n": 10, "reach": TILE * 1.5, "r": 2.5})
		"nova", "quake":
			fx.ring(at, col, TILE * 0.5, TILE * D.stats(e.kind).ability.radius, 0.6, 6.0)
			fx.discharge(at, col)
			_shake = maxf(_shake, 7.0)
		"rampart":
			fx.ring(at, col, 8.0, TILE * 1.8, 0.5, 5.0)
			_shake = maxf(_shake, 4.0)
		_:
			fx.ring(at, col, TILE * 0.4, TILE * 0.9, 0.3, 2.5)


func _say(s: String) -> void:
	_toast = {"text": s, "t": 2.0}


# --- input ---

func _hud_at(at: Vector2) -> Vector2:
	return ui.get_global_transform_with_canvas().affine_inverse() * at


func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventMouse:
		_mouse = _hud_at(event.position)
	if event is InputEventPanGesture and not menu:
		_zoom_at(_hud_at(event.position), pow(ZOOM_SCROLL, -event.delta.y))
	elif event is InputEventMagnifyGesture and not menu:
		_zoom_at(_hud_at(event.position), event.factor)
	if event is InputEventMouseButton:
		var b := event as InputEventMouseButton
		if b.button_index == MOUSE_BUTTON_LEFT:
			if b.pressed:
				_left_down(_mouse, b.shift_pressed, b.double_click, b.ctrl_pressed or b.meta_pressed)
			else:
				_left_up(_mouse, b.shift_pressed, b.ctrl_pressed or b.meta_pressed)
		elif b.button_index == MOUSE_BUTTON_RIGHT and b.pressed and b.ctrl_pressed and held < 0 and mode == "" and not menu and _similar_at(_mouse, b.shift_pressed):
			pass # macOS turns a Ctrl+click into a right click
		elif b.button_index == MOUSE_BUTTON_RIGHT and b.pressed and not menu:
			if held >= 0 or mode != "":
				held = -1
				mode = ""
			elif _tap_ui(_mouse, true) == "":
				_command(_mouse, b.shift_pressed)
		elif b.button_index == MOUSE_BUTTON_MIDDLE:
			_pan_from = _mouse if b.pressed else Vector2.INF
		elif b.pressed and b.button_index in [MOUSE_BUTTON_WHEEL_UP, MOUSE_BUTTON_WHEEL_DOWN] and not menu:
			var up := b.button_index == MOUSE_BUTTON_WHEEL_UP
			_zoom_at(_mouse, ZOOM_NOTCH if up else 1.0 / ZOOM_NOTCH)
	elif event is InputEventMouseMotion:
		if event.button_mask & MOUSE_BUTTON_MASK_LEFT and _box.is_empty() and _tap_ui(_mouse, true).get_slice(":", 0) in ["zoom", "speed"]:
			_tap_ui(_mouse, false)
		if _pan_from != Vector2.INF:
			pan += _mouse - _pan_from
			_pan_from = _mouse
			_clamp()
		if not _box.is_empty():
			_box.to = _mouse
	elif event is InputEventKey and event.pressed and not event.echo:
		_key(event)


func _key(k: InputEventKey) -> void:
	if k.keycode == KEY_ESCAPE:
		if held >= 0:
			held = -1
		elif mode != "":
			mode = ""
		elif watched != -1 and not menu:
			watched = -1
		else:
			menu = not menu
		return
	if k.keycode == KEY_S and k.shift_pressed and (k.ctrl_pressed or k.meta_pressed):
		admin = not admin
		return
	if k.keycode == KEY_F10:
		set_rich(not Rich.on)
		return
	if k.keycode == KEY_F11:
		var full := get_window().mode == Window.MODE_FULLSCREEN
		get_window().mode = Window.MODE_MAXIMIZED if full else Window.MODE_FULLSCREEN
		return
	if menu:
		return
	if k.keycode == KEY_A and (k.ctrl_pressed or k.meta_pressed):
		_select_all()
		return
	match k.keycode:
		KEY_Q:
			_ability()
		KEY_L:
			_load()
		KEY_F:
			if not selected.is_empty():
				mode = "attack"
		KEY_H:
			_hold()
		KEY_E:
			_mode(k.shift_pressed)
		KEY_SPACE:
			if not sim.rooms.is_empty():
				look_at_tile(sim.rooms[_busiest_room()].centre)
		KEY_TAB:
			if not sim.rooms.is_empty():
				focus = (focus_room() + (-1 if k.shift_pressed else 1) + sim.rooms.size()) % sim.rooms.size()
				look_at_tile(sim.rooms[focus].centre)
				_pan_seen = pan
		KEY_F2:
			_select_all()
		KEY_R:
			if _crossing(_lead()) != "":
				_cross()
			else:
				sim.ready()
		KEY_P:
			paused = not paused
	if k.keycode >= KEY_1 and k.keycode <= KEY_9:
		var n := int(k.keycode - KEY_0)
		# Ctrl sets a group, Shift adds the selection to it, Alt steals the selection into it.
		if k.ctrl_pressed or k.alt_pressed:
			if k.alt_pressed:
				for g: int in groups:
					groups[g] = groups[g].filter(func(id: int) -> bool: return not id in selected)
			groups[n] = selected.duplicate()
		elif k.shift_pressed:
			var g: Array = groups.get(n, [])
			for id: int in selected:
				if not id in g:
					g.append(id)
			groups[n] = g
		elif groups.has(n):
			var live: Array = groups[n].filter(func(id: int) -> bool: return not sim.find(id).is_empty())
			selected = live
			_page = 0
			if _last_group.n == n and _time - _last_group.t < 0.4 and not live.is_empty():
				look_at_tile(sim.find(live[0]).pos)
			_last_group = {"t": _time, "n": n}


## L: a transport waits for the troop it should fetch.
func _load() -> void:
	if selected.any(func(id: int) -> bool: return sim.carry(sim.find(id)) > 0 if not sim.find(id).is_empty() else false):
		mode = "load"


## H: the selection stands where it is, whatever comes.
func _hold() -> void:
	sim.order(selected, "hold")
	mode = ""


## The lead unit is the first selected one; its ability goes off now, or waits for a target.
func _ability() -> void:
	var lead := _lead()
	if lead.is_empty():
		return
	var s := sim.ustats(lead)
	if not s.has("ability") or s.ability.get("auto", false):
		return
	var a: Dictionary = s.ability
	if Squad.aimed(a):
		# With everyone recharging there is nothing to aim.
		if not _caster(board_at(_mouse)).is_empty():
			mode = "cast"
		return
	for id: int in selected:
		var u := sim.find(id)
		if u.kind == lead.kind and sim.can_use(u):
			sim.cast(id)


## E: every selected unit of the lead's kind switches its mode the way the lead does not stand. A mode with
## a circle waits for a click on where to put it; with `again` (Shift) one that is out already is moved.
func _mode(again := false) -> void:
	var lead := _lead()
	if lead.is_empty() or not D.stats(lead.kind).has("mode"):
		return
	var on: bool = not (lead.mode_to if lead.shift > 0.0 else lead.moded)
	if D.stats(lead.kind).mode.has("circle") and (on or again):
		mode = "circle"
		return
	for id: int in selected:
		var u := sim.find(id)
		if not u.is_empty() and u.kind == lead.kind:
			sim.set_mode(id, on)


## Buys `variant` for every selected unit that can still take it, while the chips last.
func _specialize(variant: String) -> void:
	for id: int in selected.duplicate():
		sim.specialize(id, variant)


## The kind whose paths the command card shows: every selected unit is that kind and it has paths.
func path_kind() -> String:
	if selected.is_empty():
		return ""
	var k: String = sim.find(selected[0]).get("kind", "")
	if k == "" or D.stats(k).get("paths", []).is_empty():
		return ""
	for id: int in selected:
		if sim.find(id).get("kind", "") != k:
			return ""
	return k


func _lead() -> Dictionary:
	for id: int in selected:
		var u := sim.find(id)
		if not u.is_empty() and u.ab <= 0.0:
			return u
	return sim.find(selected[0]) if not selected.is_empty() else {}


## A click with an ability waiting for one. A click it cannot use is marked and leaves it waiting.
func _cast_at(p: Vector2, again: bool) -> void:
	var u := _caster(p)
	var to := p
	var target := -1
	if u.is_empty():
		mode = ""
		return
	if sim.ustats(u).ability.name in Squad.SINGLE:
		var got := _snap(p)
		if not got.get("ok", false):
			_marks.append({"pos": px(p), "col": Ui.BAD, "t": 0.0})
			return
		u = got.u
		to = got.x.pos
		target = got.x.id
	if not sim.cast(u.id, to, target):
		_marks.append({"pos": px(p), "col": Ui.BAD, "t": 0.0})
		return
	_marks.append({"pos": px(to), "col": _col(u.kind), "t": 0.0})
	mode = "cast" if again and not _caster(p).is_empty() else ""


## The one body a click at `p` would take, for an ability that takes a single one or a transport's
## Load: {x: it, u: who takes it, ok: whether it can be taken}. Bodies in reach come before nearer ones out
## of it; empty with none near the pointer.
func _snap(p: Vector2) -> Dictionary:
	var lead := _lead()
	if lead.is_empty():
		return {}
	var load := mode == "load"
	var a: Dictionary = sim.ustats(lead).get("ability", {})
	var takers: Array = selected.map(func(id: int) -> Dictionary: return sim.find(id)).filter(func(u: Dictionary) -> bool:
		return not u.is_empty() and (sim.carry(u) > 0 if load else u.kind == lead.kind and sim.can_use(u)))
	var span := maxf(SNAP, SNAP_PX / zoom / TILE)
	var near: Array = []
	for x: Dictionary in sim.units if load or a.get("name", "") in Squad.ALLIED else sim.bugs:
		var at: Vector2 = _unit_drawn(x) if x.has("rank") else _middle(x, _bug_air(x)) / TILE
		var d := at.distance_to(p)
		if d <= span and x.hp > 0.0 and not (load and sim.carry(x) > 0) and not x.has("expires"):
			near.append([d, x])
	near.sort_custom(func(l: Array, r: Array) -> bool: return l[0] < r[0])
	for q: Array in near:
		var best := {}
		for u: Dictionary in takers:
			var ok: bool = sim.can_board(q[1], u) and sim.cargo_slots(u) + sim.slots(q[1].kind) <= sim.carry(u) if load else sim.can_take(u, a, q[1])
			if ok and (best.is_empty() or u.pos.distance_squared_to(q[1].pos) < best.pos.distance_squared_to(q[1].pos)):
				best = u
		if not best.is_empty():
			return {"x": q[1], "u": best, "ok": true}
	return {} if near.is_empty() else {"x": near[0][1], "u": lead, "ok": false}


## Corners drawn round the body `got` (from _snap) holds, and a line from who would take it.
func _draw_snap(got: Dictionary, col: Color) -> void:
	if got.is_empty():
		return
	var x: Dictionary = got.x
	var ours: bool = x.has("rank")
	var c: Vector2 = px(_unit_drawn(x)) if ours else _middle(x, _bug_air(x))
	var d: Vector2 = _unit_dims(x) if ours else _bug_dims(x)
	var tone: Color = SELECT if got.ok else Ui.BAD
	var wide := maxi(1, roundi(0.7 / zoom))
	if got.ok:
		Pix.line(self, px(_unit_drawn(got.u)), c, Color(col, 0.6), wide)
	var half := d * 0.5 + Vector2.ONE * (3.0 + sin(_time * 8.0)) * T
	half = half.max(Vector2.ONE * 9.0 / zoom)
	var arm := maxf(half.x * 0.45, 2.0 * T)
	for s: Vector2 in [Vector2(-1, -1), Vector2(1, -1), Vector2(-1, 1), Vector2(1, 1)]:
		var k := c + half * s
		Pix.line(self, k, k - Vector2(arm * s.x, 0), tone, wide + 1)
		Pix.line(self, k, k - Vector2(0, arm * s.y), tone, wide + 1)


## Smart cast: of the selected units of the lead's kind that are ready, the one nearest the spot.
func _caster(p: Vector2) -> Dictionary:
	var lead := _lead()
	var best := {}
	for id: int in selected:
		var u := sim.find(id)
		if not u.is_empty() and u.kind == lead.get("kind", "") and sim.can_use(u) and (best.is_empty() or u.pos.distance_to(p) < best.pos.distance_to(p)):
			best = u
	return best


## Selects every unit like the one at `at`: on the board all of its kind in view (added to the
## selection with `more`), on a tile of the selection panel those of its kind in the selection.
func _similar_at(at: Vector2, more := false) -> bool:
	var hit := _tap_ui(at, true)
	if hit.begins_with("unit:"):
		_keep_kind(int(hit.substr(5)), selected)
		return true
	if hit != "" or sim.state == "draft" or sim.over():
		return false
	var u := _unit_under(board_at(at))
	if u.is_empty():
		return false
	var like := _in_view(u.kind)
	selected = selected + like.filter(func(id: int) -> bool: return not id in selected) if more else like
	_page = 0
	watched = -1
	return true


func _in_view(kind: String) -> Array:
	var view := Rect2(board_at(screen.position), screen.size / zoom / TILE)
	return sim.units.filter(func(u: Dictionary) -> bool: return u.kind == kind and not u.has("expires") and view.has_point(u.pos)).map(func(u: Dictionary) -> int: return u.id)


func _keep_kind(id: int, from: Array) -> void:
	var kind: String = sim.find(id).get("kind", "")
	selected = from.filter(func(i: int) -> bool: return sim.find(i).get("kind", "") == kind)
	_page = 0


## Every unit of ours, but not the young, which live on their own.
func _select_all() -> void:
	selected = sim.units.filter(func(u: Dictionary) -> bool: return not u.has("expires")).map(func(u: Dictionary) -> int: return u.id)
	_page = 0
	watched = -1


func _left_down(at: Vector2, shift: bool, double: bool, ctrl := false) -> void:
	if menu or sim.over():
		_tap_ui(at, false)
		return
	if sim.state == "draft":
		if _tap_ui(at, false) == "":
			_place_artifact(at)
		return
	# A second click on a tile of the selection panel, or one with Ctrl, keeps all of that kind.
	if double and _time - _last_tile.t < 0.35 and _tap_ui(at, true) != "" and not sim.find(_last_tile.id).is_empty():
		_keep_kind(_last_tile.id, _last_tile.of)
		return
	if ctrl and _tap_ui(at, true).begins_with("unit:"):
		_similar_at(at)
		return
	var hit := _tap_ui(at, false)
	if hit != "":
		return
	var p := board_at(at)
	if mode == "attack":
		var bug := _bug_under(p)
		sim.order(selected, "attack_move" if bug.is_empty() else "attack", p, bug.get("id", -1), shift)
		_marks.append({"pos": px(p), "col": Ui.BAD, "t": 0.0})
		mode = "attack" if shift else ""
		return
	if mode == "cast":
		_cast_at(p, shift)
		return
	if mode == "load":
		var got := _snap(p)
		if got.get("ok", false):
			sim.order([got.u.id], "load", got.x.pos, got.x.id, shift)
			_marks.append({"pos": px(got.x.pos), "col": SELECT, "t": 0.0})
			mode = "load" if shift else ""
		else:
			_marks.append({"pos": px(p), "col": Ui.BAD, "t": 0.0})
		return
	if mode == "circle":
		var lead := _lead()
		for id: int in selected:
			if sim.find(id).get("kind", "") == lead.get("kind", ""):
				sim.set_mode(id, true, p)
		_marks.append({"pos": px(p), "col": Kits.CIRCLE, "t": 0.0})
		mode = "circle" if shift else ""
		return
	if mode == "tunnel" or mode == "regrow":
		_cross_at(p)
		return
	_box = {"from": at, "to": at, "shift": shift, "double": double}


func _left_up(at: Vector2, shift: bool, ctrl := false) -> void:
	if sim.state == "draft":
		_place_artifact(at)
	if _box.is_empty():
		return
	var box: Dictionary = _box
	_box = {}
	var r := Rect2(box.from, Vector2.ZERO).expand(at)
	var picked: Array = []
	var foe := -1
	if r.size.length() < 6.0:
		var u := _unit_under(board_at(at))
		if not u.is_empty():
			picked = [u.id]
			if ctrl or box.double or (_last_click.id == u.id and _time - _last_click.t < 0.35):
				picked = _in_view(u.kind)
			_last_click = {"t": _time, "id": u.id}
			if u.room >= 0:
				focus = u.room
		elif sim.room_at(board_at(at)) >= 0:
			focus = sim.room_at(board_at(at))
		if u.is_empty():
			foe = _bug_drawn(board_at(at)).get("id", NOTHING)
			if foe == NOTHING and sim.state != "draft":
				foe = _structure_under(board_at(at))
	else:
		# A box takes every unit whose body it touches, not just those whose middle is inside.
		for u: Dictionary in sim.units:
			var c: Vector2 = px(_unit_drawn(u)) * zoom + pan
			var rad: float = D.stats(u.kind).r * TILE * zoom
			if not u.has("expires") and c.clamp(r.position, r.end).distance_to(c) <= rad:
				picked.append(u.id)
	# A bug or a structure is only looked at: it takes the place of our selection, but never joins it.
	if not shift or selected.is_empty():
		watched = foe
	if shift:
		for id: int in picked:
			if id in selected and picked.size() == 1 and not ctrl:
				selected.erase(id)
			elif not id in selected:
				selected.append(id)
	else:
		selected = picked
		_page = 0


## The unit drawn under `p` (tiles): a flyer is hit where it hovers, not at its shadow.
func _unit_under(p: Vector2) -> Dictionary:
	var best := {}
	var bd := INF
	for u: Dictionary in sim.units:
		var d: float = _unit_drawn(u).distance_to(p)
		if u.has("expires"):
			continue # young live on their own
		var reach: float = maxf(maxf(D.stats(u.kind).r + 0.25, _unit_dims(u).x * 0.4 / TILE), TOUCH_PX / zoom / TILE)
		if d < reach and d < bd:
			bd = d
			best = u
	return best


## The bug drawn under `p` (tiles).
func _bug_under(p: Vector2) -> Dictionary:
	var best := {}
	for b: Dictionary in sim.near(p, maxf(0.3, TOUCH_PX / zoom / TILE)):
		if best.is_empty() or b.pos.distance_squared_to(p) < best.pos.distance_squared_to(p):
			best = b
	return best


## The bug whose drawn body is under `p` (tiles): a flyer is hit where it hovers.
func _bug_drawn(p: Vector2) -> Dictionary:
	var best := {}
	var bd := INF
	for b: Dictionary in sim.bugs:
		var d: float = (_middle(b, _bug_air(b)) / TILE).distance_to(p)
		if d < bd and d < maxf(D.BUGS[b.kind].r, _bug_dims(b).x * 0.4 / TILE):
			bd = d
			best = b
	return best


## The structure drawn under `p` (tiles), as `watched` names it.
func _structure_under(p: Vector2) -> int:
	var best := NOTHING
	var bd := INF
	for t: Dictionary in sim.turrets:
		var d: float = t.pos.distance_to(p)
		if d < bd and d < maxf(0.4 if t.kind == "stone" else 0.65, TOUCH_PX / zoom / TILE):
			bd = d
			best = t.id
	if best != NOTHING:
		return best
	var slot := sim.slot_at(p)
	if slot >= 0 and sim.artifacts[slot] != "":
		return RELIC - slot
	if Rect2(sim.hive + Vector2(-1.5, -2.5), Vector2(3.0, 3.8)).has_point(p):
		return CRYSTAL
	return SPAWNER if p.distance_to(sim.nest) < 1.6 else NOTHING


func _turret(id: int) -> Dictionary:
	for t: Dictionary in sim.turrets:
		if t.id == id:
			return t
	return {}


## Whether what is looked at is still there.
func _watchable() -> bool:
	if watched <= RELIC:
		return RELIC - watched < sim.artifacts.size() and sim.artifacts[RELIC - watched] != ""
	return watched in [CRYSTAL, SPAWNER] or sim.find(watched).has("slow") or not _turret(watched).is_empty()


## The ring round a structure that is looked at, and how far a turret reaches.
func _draw_watched() -> void:
	if watched == CRYSTAL:
		Pix.ring(self, px(sim.hive) + Vector2(0, 10 * T), 34 * T, SELECT, 1, 0.5)
	elif watched == SPAWNER:
		Pix.ring(self, px(sim.nest), 26 * T, Ui.BAD, 1)
	elif watched <= RELIC:
		Pix.ring(self, px(sim.slot_pos(RELIC - watched)), 10 * T, SELECT)
	elif watched >= 0:
		var t := _turret(watched)
		if t.is_empty():
			return
		Pix.ring(self, px(t.pos), (8 if t.kind == "stone" else 12) * T, SELECT)
		if D.TURRETS.has(t.kind):
			var s: Dictionary = D.TURRETS[t.kind]
			Pix.ring(self, px(t.pos), s.range * TILE, Color(SELECT, 0.4))
			if s.has("min"):
				Pix.ring(self, px(t.pos), s.min * TILE, Color(Ui.BAD, 0.4))


## A right-click: attack the bug under the pointer, follow the troop under it, or move there. Shift
## queues it.
func _command(at: Vector2, shift: bool) -> void:
	if selected.is_empty():
		return
	var p := board_at(at)
	var bug := _bug_under(p)
	if not bug.is_empty():
		sim.order(selected, "attack", bug.pos, bug.id, shift)
		_marks.append({"pos": px(bug.pos), "col": Ui.BAD, "t": 0.0})
		return
	var mate := _unit_under(p)
	if not mate.is_empty():
		var rest := _carry_command(mate)
		sim.order(rest.filter(func(id: int) -> bool: return id != mate.id), "move", mate.pos, mate.id, shift)
		_marks.append({"pos": px(mate.pos), "col": SELECT, "t": 0.0})
	else:
		sim.order(selected, "move", p, -1, shift)
		_marks.append({"pos": px(p), "col": SELECT, "t": 0.0})


func _over_ui(at: Vector2) -> bool:
	for h: Array in _hits:
		if h[0].has_point(at):
			return true
	return false


## Sets the held artifact down on the free slot at `at`; a click or the end of a drag from its card.
func _place_artifact(at: Vector2) -> void:
	var slot := sim.slot_at(board_at(at))
	if held >= 0 and slot >= 0 and sim.pick(held, slot):
		held = -1
		see_all()


## A picked-up artifact goes in the artifact room, which then sits below the cards.
func look_at_artifacts() -> void:
	set_zoom(1.4)
	look_at_tile(Vector2(sim.vault.get_center()) + Vector2(0.5, 0.5) - Vector2(0, 200.0 / zoom / TILE))


## Runs the HUD button under `at`; returns its action, or "" if there was none.
func _tap_ui(at: Vector2, only_check: bool) -> String:
	for i in range(_hits.size() - 1, -1, -1):
		var h: Array = _hits[i]
		if not h[0].has_point(at):
			continue
		var action: String = h[1]
		if only_check:
			return action
		if action.begins_with("buy:"):
			sim.buy(action.substr(4))
		elif action.begins_with("draft:"):
			held = int(action.substr(6))
			look_at_artifacts()
		elif action.begins_with("unlock:"):
			_take_unlock(action.substr(7))
		elif action.begins_with("path:"):
			_specialize(action.substr(5))
		elif action == "shop":
			_shop_open = not _shop_open
		elif action.begins_with("unit:"):
			_last_tile = {"t": _time, "id": int(action.substr(5)), "of": selected}
			selected = [_last_tile.id]
		elif action.begins_with("page:"):
			_page = int(action.substr(5))
		elif action.begins_with("speed:"):
			speed = SPEEDS[int(action.substr(6))]
		elif action.begins_with("zoom:"):
			zoom_speed = int(action.substr(5))
			zoom_picked.emit(zoom_speed)
		match action:
			"roll": sim.roll()
			"reroll": sim.reroll()
			"summon0": sim.summon(0)
			"summon1": sim.summon(1)
			"ready": sim.ready()
			"menu": menu = true
			"resume": menu = false
			"restart": restart()
			"leave": leave.emit()
			"ability": _ability()
			"hold": _hold()
			"load": _load()
			"mode": _mode(Input.is_key_pressed(KEY_SHIFT))
			"cross": _cross()
		return action
	return ""


# --- drawing: the board ---

## Floors, halls, rock and room features, all in whole art pixels: floors are a faint
## 16 px checker with a few specks per tile.
func _draw_terrain() -> void:
	if RichFloor.on():
		_draw_deck()
		return
	var rock := Ui.BG.darkened(0.35)
	var floor := Ui.TRACK
	var room := floor.lightened(0.05)
	var shade := Color(0, 0, 0, 0.3)
	var map := Rect2(Vector2.ZERO, Vector2(sim.size) * TILE)
	_terrain.draw_rect(map.grow(4000.0), rock)
	_specks(Rect2i(Vector2i.ZERO, sim.size), rock, 0.06)
	if sim.rooms.is_empty():
		return
	_floor = _floor_art(floor, room)
	var art := _floor
	var at := Rect2(Vector2.ZERO, Vector2(sim.size) * TILE)
	# Shadow and a one-pixel edge under the whole floor, then the floor, then rock standing inside rooms
	# with a darker face where floor lies below it.
	_terrain.draw_texture_rect(art.floor, Rect2(at.position + Vector2(0, 2 * T), at.size), false, shade)
	var edge := Color(Ui.LINE, 0.9)
	for o: Vector2 in [Vector2.LEFT, Vector2.RIGHT, Vector2.UP, Vector2.DOWN]:
		_terrain.draw_texture_rect(art.floor, Rect2(at.position + o * T, at.size), false, Color(edge.r, edge.g, edge.b, edge.a))
	_terrain.draw_texture_rect(art.floor, at, false)
	_terrain.draw_texture_rect(art.rock, Rect2(at.position + Vector2(0, 4 * T), at.size), false, shade)
	_terrain.draw_texture_rect(art.rock, Rect2(at.position + Vector2(0, 3 * T), at.size), false, rock.darkened(0.25))
	_terrain.draw_texture_rect(art.rock, at, false, rock)
	_draw_features(room)


## The rich style's ground, built whole by view/rich_floor.gd, and where its moving pieces stand.
func _draw_deck() -> void:
	var map := Rect2(Vector2.ZERO, Vector2(sim.size) * TILE)
	_terrain.draw_rect(map.grow(4000.0), RichFloor.rock_col())
	_fixed = []
	if sim.rooms.is_empty():
		return
	_floor = {"deck": RichFloor.texture(RichFloor.paint(RichFloor.plan(sim)))}
	_terrain.draw_texture_rect(_floor.deck, map.grow(RichFloor.PAD * TILE), false)
	for i in sim.feature.size():
		var c := Vector2i(i % sim.size.x, i / sim.size.x)
		var at := px(Vector2(c) + Vector2(0.5, 0.5))
		match D.FEATURE_IDS[sim.feature[i]]:
			"shrine":
				_fixed.append({"kind": "altar", "at": at - Vector2(0, 4 * T), "fps": 7.0, "from": 0.0})
			"plinth":
				_fixed.append({"kind": "deck_glow", "at": at, "fps": 4.0, "from": float(i % 4)})
			"tar":
				var h := absi(hash(c))
				if h % 4 == 0 and sim.feature_at(Vector2(c + Vector2i.UP)) == "tar":
					_fixed.append({"kind": "deck_bubble", "at": at, "fps": 5.0, "from": float(h % 40), "every": 24 + h / 7 % 16})


## The nest, the landing pads and whatever moves in the floor: one sprite each.
func _draw_fixed(base: Transform2D) -> void:
	for r: int in sim.homes():
		var pad_at := px(sim.rooms[r].centre)
		if atk.view.has_point(pad_at):
			Rich.draw(self, "landing", "idle", int(_time * (8.0 if sim.state == "build" else 4.0)), pad_at, false, base)
	for f: Dictionary in _fixed:
		if not atk.view.has_point(f.at):
			continue
		var k := int(_time * f.fps + f.from)
		if f.has("every"):
			k = k % int(f.every)
			if k >= Rich.count(f.kind, "idle"):
				continue
		Rich.draw(self, f.kind, "idle", k, f.at, false, base)
	if atk.view.has_point(px(sim.nest)):
		Rich.draw(self, "wound", "idle", int(_time * (11.0 if sim.state == "wave" else 6.0)), px(sim.nest), false, base)


var _fixed: Array = [] # moving pieces of the rich floor: {kind, at (board px), fps, from, every (frames between plays)}
var _floor := {} # the floor textures; held here because the canvas only keeps their ids


## The floor as art pixels, and the rock standing inside rooms as a white mask.
func _floor_art(hall: Color, room: Color) -> Dictionary:
	var n := 16
	var w := sim.size.x
	var h := sim.size.y
	var fl := Image.create(w * n, h * n, false, Image.FORMAT_RGBA8)
	var rk := Image.create(w * n, h * n, false, Image.FORMAT_RGBA8)
	var tone := func(c: Vector2i) -> Color:
		var base: Color = room if sim.room_at(Vector2(c)) >= 0 else hall
		if (c.x + c.y) % 2 == 1:
			base = base.lightened(0.022)
		return base
	for y in h:
		for x in w:
			var c := Vector2i(x, y)
			if sim.walkable(c):
				fl.fill_rect(Rect2i(x * n, y * n, n, n), tone.call(c))
			elif sim.room_at(Vector2(c)) >= 0:
				rk.fill_rect(Rect2i(x * n, y * n, n, n), Color.WHITE)
	var specks := hall.lightened(0.042)
	var rspecks := room.lightened(0.042)
	for y in h:
		for x in w:
			var hs := absi(hash(Vector2i(x, y)))
			if hs % 3 == 0 or not sim.walkable(Vector2i(x, y)):
				continue
			var p := Vector2i(x * n + 1 + hs / 3 % 13, y * n + 1 + hs / 41 % 13)
			for k in 1 + hs / 7 % 2:
				fl.set_pixelv(p + Vector2i(k, 0), rspecks if sim.room_at(Vector2(x, y)) >= 0 else specks)
	var out := {}
	for pair: Array in [["floor", fl], ["rock", rk]]:
		var ct := CanvasTexture.new()
		ct.diffuse_texture = ImageTexture.create_from_image(pair[1])
		ct.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
		out[pair[0]] = ct
	return out


## A speck or two of art pixels per tile, the same every redraw.
func _specks(cells: Rect2i, col: Color, k: float) -> void:
	var fleck := col.lightened(k * 0.6)
	for y in range(cells.position.y, cells.end.y):
		for x in range(cells.position.x, cells.end.x):
			var h := absi(hash(Vector2i(x, y)))
			if h % 3 == 0:
				continue
			var at := px(Vector2(x, y)) + Vector2(1 + h / 3 % 13, 1 + h / 41 % 13) * T
			_terrain.draw_rect(Rect2(at, Vector2(1 + h / 7 % 2, 1) * T), fleck)


## Plinths, shrines, high ground, sandbags and tar, each drawn in art pixels on its cells.
func _draw_features(floor: Color) -> void:
	var tar := floor.lerp(FEATURE_COL.tar, 0.55)
	var high := Color(Ui.TEXT, 0.07)
	for rm: Dictionary in sim.rooms:
		for c: Vector2i in rm.cells:
			var f := sim.feature_at(Vector2(c))
			if f == "":
				continue
			var r := Rect2(px(Vector2(c)), Vector2.ONE * TILE)
			match f:
				"high":
					_terrain.draw_rect(r, high)
					var edge := Color(Ui.TEXT, 0.3)
					if sim.feature_at(Vector2(c + Vector2i.UP)) != "high":
						_terrain.draw_rect(Rect2(r.position, Vector2(TILE, T)), Color(Color.WHITE, 0.25))
					if sim.feature_at(Vector2(c + Vector2i.DOWN)) != "high":
						_terrain.draw_rect(Rect2(r.position + Vector2(0, TILE - 2 * T), Vector2(TILE, 2 * T)), edge)
					if sim.feature_at(Vector2(c + Vector2i.LEFT)) != "high":
						_terrain.draw_rect(Rect2(r.position, Vector2(T, TILE)), edge)
					if sim.feature_at(Vector2(c + Vector2i.RIGHT)) != "high":
						_terrain.draw_rect(Rect2(r.position + Vector2(TILE - T, 0), Vector2(T, TILE)), edge)
				"tar":
					_terrain.draw_rect(r, tar)
					var h := absi(hash(c))
					if h % 3 == 0:
						Pix.box_line(_terrain, Rect2(r.position + Vector2(3 + h / 3 % 7, 3 + h / 29 % 7) * T, Vector2(4, 4) * T), 1, Color(floor, 0.35))
				"sandbag":
					var bag: Color = FEATURE_COL.sandbag
					for k in 2:
						var b := Rect2(r.position + Vector2(T, T + k * 8 * T), Vector2(14, 7) * T)
						Pix.box(_terrain, b, 1, bag.darkened(0.35))
						Pix.box(_terrain, b.grow(-T), 1, bag)
						_terrain.draw_rect(Rect2(b.position + Vector2(2 * T, 2 * T), Vector2(4 * T, T)), bag.lightened(0.25))
				"plinth":
					var b := r.grow(-T)
					Pix.box(_terrain, b, 2, FEATURE_COL.plinth)
					Pix.box(_terrain, b.grow(-T), 1, Ui.PLATE)
					_terrain.draw_rect(Rect2(b.position + Vector2(2 * T, b.size.y - 3 * T), Vector2(b.size.x - 4 * T, T)), Color(FEATURE_COL.plinth, 0.35))
	for rm: Dictionary in sim.rooms:
		for at: Vector2 in rm.shrines:
			var c := px(at)
			var green: Color = FEATURE_COL.shrine
			Pix.disc(_terrain, c, D.FEATURES.shrine.radius * TILE, Color(green, 0.07))
			Pix.ring(_terrain, c, D.FEATURES.shrine.radius * TILE, Color(green, 0.45))
			var p := Sprites.pixel("shrine")
			if p != null:
				Sprites.draw(_terrain, "shrine", 0, c, TILE, 0.0, Transform2D.IDENTITY)
				continue
			var t := Fluent.texture(D.FEATURES.shrine.emoji, 96.0)
			if t != null:
				_terrain.draw_texture_rect(t, Rect2(c - Vector2.ONE * TILE * 0.42, Vector2.ONE * TILE * 0.84), false)


## Bodies in passes so nothing on the ground covers a flyer: shadows and rings, ground bodies,
## ground bars, shots, then flyers and their bars on top.
func _draw() -> void:
	if sim.rooms.is_empty():
		return
	_hold_still(true)
	_draw_board()
	_hold_still(false)


func _draw_board() -> void:
	# Shake moves the board by whole screen pixels.
	var base := Transform2D(0.0, Pix.snap(Vector2(randf() - 0.5, randf() - 0.5) * _shake))
	draw_set_transform_matrix(base)
	fx.base = base
	atk.view = Rect2(-pan / zoom, screen.size / zoom).grow(TILE * 2.0)
	if RichFloor.on():
		_draw_fixed(base)
	_draw_artifacts(base)
	_draw_amplify()
	for z: Dictionary in sim.zones:
		_draw_zone(z)
	fx.draw_ground(self)
	atk.draw_ground(self)
	kits.draw_floor(self)
	_draw_crossing_ground()
	var doomed: Array = _ruin.filter(func(q: Dictionary) -> bool: return not q.turret).map(func(q: Dictionary) -> Dictionary: return q.body)
	for q: Dictionary in _ruin:
		if q.turret:
			_draw_turret(q.body, base)
	for t: Dictionary in sim.turrets:
		_draw_turret(t, base)
	_draw_watched()
	# Whoever is dug in lies in the floor: everyone else's shadow and body goes over it.
	for u: Dictionary in sim.units + doomed:
		if sim.under(u):
			_draw_unit_floor(u)
			_draw_unit(u, base)
	for u: Dictionary in sim.units + doomed:
		if not sim.under(u):
			_draw_unit_floor(u)
	for b: Dictionary in sim.bugs:
		if not _on_screen(b):
			continue
		_draw_shadow(stands(b), _bug_dims(b), 1.0 if _bug_up(b) else 0.0)
		if b.id == watched:
			var d := _bug_dims(b)
			Pix.ring(self, stands(b) + Vector2(0, d.y * 0.5 - 2 * T), maxf(6 * T, d.x * 0.45) + 2 * T, Ui.BAD, 1, 0.5)
	# The crystal is tall: whoever stands behind it goes first.
	var rows: Array = [[], []]
	for u: Dictionary in sim.units + doomed:
		if kits.high(u) <= 0.0 and not sim.under(u):
			rows[int(_before(u.pos))].append(u)
	for b: Dictionary in sim.bugs:
		if not _bug_up(b):
			rows[int(_before(b.pos))].append(b)
	for front in 2:
		for x: Dictionary in rows[front]:
			if x.has("rank"):
				_draw_unit(x, base)
			else:
				_draw_bug(x, base)
		if front == 0:
			_draw_hive(base)
	anim.draw_claws(self, TILE)
	_draw_bars(false)
	for s: Dictionary in sim.shots:
		atk.draw_shot(self, s)
	atk.draw(self)
	kits.draw_over(self)
	for u: Dictionary in sim.units + doomed:
		if kits.high(u) > 0.0:
			_draw_unit(u, base)
	for b: Dictionary in sim.bugs:
		if _bug_up(b):
			_draw_bug(b, base)
	_draw_bars(true)
	kits.draw_air(self)
	fx.draw_over(self)
	for m: Dictionary in _marks:
		var k: float = m.t / MARK_TIME
		var col := Color(m.col, 1.0 - k * k)
		var d := 5.0 + 16.0 * (1.0 - k) * (1.0 - k)
		for q in 4:
			var v := Vector2.from_angle(q * PI / 2.0 + PI / 4.0)
			var tip: Vector2 = m.pos + v * d
			Pix.polyline(self, PackedVector2Array([tip + v.rotated(0.9) * 8.0, tip, tip + v.rotated(-0.9) * 8.0]), col)
	for f: Dictionary in _texts:
		var k: float = f.t / 1.1
		Ui.text_sharp(self, f.pos - Vector2(0, 20 + 30 * k), f.text, Ui.BODY, Color(f.col, 1.0 - k * k), zoom, base)
	if mode != "":
		var p := px(board_at(_mouse))
		var col: Color = Ui.BAD if mode == "attack" else _col(_lead().get("kind", ""))
		var held_ability: String = sim.ustats(_lead()).get("ability", {}).get("name", "") if mode == "cast" and not _lead().is_empty() else ""
		if mode != "load" and held_ability != "build" and not held_ability in Squad.SINGLE:
			Pix.ring(self, p, 14.0, col)
			Pix.line(self, p - Vector2(20, 0), p - Vector2(8, 0), col)
			Pix.line(self, p + Vector2(8, 0), p + Vector2(20, 0), col)
		if mode == "load":
			_draw_snap(_snap(board_at(_mouse)), col)
		elif mode == "cast":
			_draw_aim(col)
		elif mode == "circle":
			_draw_circle_aim()
	draw_set_transform_matrix(Transform2D.IDENTITY)


## What a click would do with the ability waiting for one: how far its caster reaches, and the spot, the
## cell or the bug it would take.
func _draw_aim(col: Color) -> void:
	var p := board_at(_mouse)
	var u := _caster(p)
	if u.is_empty():
		u = _lead()
	if u.is_empty():
		return
	var a: Dictionary = sim.ustats(u).get("ability", {})
	var name: String = a.get("name", "")
	if name == "build":
		# The cell the turret would go on, and how far it will reach.
		var spot := sim._build_spot(u, p)
		var ok := spot.x >= 0
		var at := px(Vector2(spot) + Vector2(0.5, 0.5)) if ok else px(p)
		var c2 := Color(SELECT if ok else Ui.BAD, 0.85)
		var wide := 1 if zoom >= 0.7 else ceili(1.0 / zoom) # lines stay visible on a small map
		Pix.ring(self, at, D.TURRETS[a.turret].range * TILE, Color(c2, 0.6), wide)
		var side := maxf(TILE, 16.0 / zoom)
		var cell := Rect2(at - Vector2.ONE * side * 0.5, Vector2.ONE * side)
		Pix.box(self, cell, 2, Color(c2, 0.2))
		if ok:
			Sprites.draw(self, a.turret, 0, at - Vector2(0, 2 * T), TILE, 0.0, fx.base, Color(1, 1, 1, 0.65))
		Pix.box_line(self, cell, 2, c2)
		if not ok:
			Pix.line(self, cell.position, cell.end, c2, wide + 1)
			Pix.line(self, Vector2(cell.end.x, cell.position.y), Vector2(cell.position.x, cell.end.y), c2, wide + 1)
		return
	if kits.aim(self, u, a, p):
		return
	if name in ["dig", "bore", "recall"]:
		Pix.ring(self, px(p), a.get("radius", 1.0) * TILE, Color(col, 0.7))
		return
	var reach := float(a.get("reach", a.get("range", 6.0)))
	var goal: Vector2 = u.pos + (p - u.pos).limit_length(reach)
	Pix.ring(self, px(u.pos), reach * TILE, Color(col, 0.4))
	if name in Squad.SINGLE:
		_draw_snap(_snap(p), col)
		return
	Pix.line(self, px(u.pos), px(goal), Color(col, 0.3))
	var r: float = a.get("radius", 0.0)
	if r > 0.0:
		Pix.disc(self, px(goal), r * TILE, Color(col, 0.1))
		Pix.ring(self, px(goal), r * TILE, Color(col, 0.8))
	else:
		Pix.ring(self, px(goal) + Vector2(0, 6 * T), 7 * T, Color(col, 0.9), 1, 0.5)


## Where the circle would go for every selected unit that has one: no farther than each reaches.
func _draw_circle_aim() -> void:
	var lead := _lead()
	var ring := Kits.u_circle(lead) if not lead.is_empty() else {}
	if ring.is_empty():
		return
	for id: int in selected:
		var u := sim.find(id)
		if u.get("kind", "") != lead.kind:
			continue
		var at: Vector2 = u.pos + (board_at(_mouse) - u.pos).limit_length(ring.reach)
		if u.id == lead.id:
			Pix.ring(self, px(u.pos), ring.reach * TILE, Color(Kits.CIRCLE, 0.35))
		Pix.line(self, px(_unit_drawn(u)), px(at), Color(Kits.CIRCLE, 0.35))
		kits.circle(self, px(at), ring.radius * TILE, true)


## Hit points over the hive and every unit, bug and hurt turret, drawn after the bodies so none
## hides one; flyers' bars go with the flyers, over everything on the ground.
func _draw_bars(air: bool) -> void:
	if not air:
		var hk: float = sim.hive_hp / float(D.HIVE_HP)
		var hd := Sprites.dims("hive", TILE * 0.9)
		_hp_bar(px(sim.hive) - Vector2(0, 41 * T if Rich.has("hive") else maxf(hd.y * 0.5, TILE * 0.6) + 3 * T), TILE * 1.4, hk, SELECT if hk > 0.5 else (AMBER if hk > 0.25 else Ui.BAD))
		for t: Dictionary in sim.turrets:
			if t.hp < t.max_hp:
				_hp_bar(px(t.pos) - Vector2(0, TILE * 0.5 + 2 * T), TILE * 0.75, t.hp / t.max_hp, SELECT)
			if t.has("max_life"):
				# How long a built turret has left, under its plate.
				_hp_bar(px(t.pos) + Vector2(0, TILE * 0.5 + 2 * T), TILE * 0.75, t.life / t.max_life, Ui.ACCENT)
	for u: Dictionary in sim.units:
		if (kits.high(u) > 0.0) != air or not _on_screen(u):
			continue
		var d := _unit_dims(u)
		var top := px(_unit_drawn(u)) - Vector2(0, d.y * (u.get("size", 1.0) - 0.5) + (2 + HEADROOM.get(u.get("look", u.kind), 0)) * T)
		var k: float = u.hp / u.max_hp
		_hp_bar(top, maxf(10 * T, d.x * 0.7), k, SELECT if k > 0.5 else (AMBER if k > 0.25 else Ui.BAD))
		top = _draw_bark_and_cargo(u, top, maxf(10 * T, d.x * 0.7))
		for i in u.rank - 1:
			Pix.dot(self, top + Vector2((i - (u.rank - 2) / 2.0) * 3 * T, -3 * T), 2, Color("fbbf24"))
	for b: Dictionary in sim.bugs:
		if _bug_up(b) != air or not _on_screen(b):
			continue
		var d := _bug_dims(b)
		var top := _middle(b, _bug_air(b)) - Vector2(0, d.y * 0.5 + 2 * T)
		_hp_bar(top, maxf(8 * T, d.x * 0.6), b.hp / b.max_hp, Ui.BAD)
		if b.get("expose_t", 0.0) > 0.0 and atk.view.has_point(top):
			kits.mark_bug(self, b, top)


func _busiest_room() -> int:
	var best := 0
	var most := -1
	for i in sim.rooms.size():
		var r: Dictionary = sim.rooms[i]
		var n := 0
		for b: Dictionary in sim.bugs:
			if Rect2(r.lo, r.hi - r.lo).grow(2.0).has_point(b.pos):
				n += 1
		if n > most:
			most = n
			best = i
	return best


## The artifact room left of the base: nine plates and the buildings on them. While one is held, the
## free plates light up and it follows the pointer from plate to plate.
func _draw_artifacts(base: Transform2D) -> void:
	if not sim.vault.has_area():
		return
	if RichFloor.on():
		_draw_relics(base)
		return
	var r := Rect2(px(Vector2(sim.vault.position)), px(Vector2(sim.vault.size)))
	Pix.box(self, Rect2(r.position + Vector2(0, 2 * T), r.size).grow(2 * T), 0, Color(0, 0, 0, 0.25))
	Pix.box(self, r.grow(2 * T), 0, AMBER.darkened(0.45))
	Pix.box(self, r.grow(T), 0, Ui.TRACK)
	var over := sim.slot_at(board_at(_mouse)) if held >= 0 else -1
	for i in sim.artifacts.size():
		var c := px(sim.slot_pos(i))
		var id: String = sim.artifacts[i]
		_plate(c, 14)
		if id != "":
			Sprites.draw(self, "artifact_" + id, 0, c - Vector2(0, T), TILE, 0.0, base)
		elif held >= 0 and held < sim.draft.size():
			Pix.box_line(self, Rect2(c - Vector2.ONE * 7 * T, Vector2.ONE * 14 * T), 2, SELECT)
			if i == over:
				Sprites.draw(self, "artifact_" + sim.draft[held], 0, c - Vector2(0, T), TILE, 0.0, base, Color(1, 1, 1, 0.7))


## The same in the rich style, on the floor and walls view/rich_floor.gd built: a lit stand under each
## artifact, and light running from them to the base.
func _draw_relics(base: Transform2D) -> void:
	var left: bool = sim.vault.position.x < sim.hive.x
	var gap := px(Vector2(sim.vault.end.x + D.VAULT_GAP / 2.0 if left else sim.vault.position.x - D.VAULT_GAP / 2.0, sim.hive.y))
	Rich.draw(self, "deck_pulse", "idle", int(_time * 9.0), gap + Vector2(0, 8 * T), not left, base)
	var over := sim.slot_at(board_at(_mouse)) if held >= 0 else -1
	var lit := 0.55 + 0.45 * sin(_time * 5.0)
	for i in sim.artifacts.size():
		var c := px(sim.slot_pos(i))
		var id: String = sim.artifacts[i]
		var shown: String = id if id != "" else sim.draft[held] if i == over and held < sim.draft.size() else ""
		if shown != "":
			draw_texture_rect(RichFloor.stand(), Rect2(Pix.snap(c - Vector2.ONE * TILE / 2.0), Vector2.ONE * TILE), false)
		if id == "" and held >= 0:
			var cell := Rect2(c - Vector2.ONE * 7 * T, Vector2.ONE * 14 * T)
			Pix.box(self, cell, 2, Color(SELECT, 0.12 + 0.12 * lit))
			Pix.box_line(self, cell, 2, SELECT)
		if shown != "":
			Rich.draw(self, "artifact_" + shown, "idle", int(_time * RELIC_FPS) + i * 2, c - Vector2(0, 4 * T), false, base, Color.WHITE if id != "" else Color(1, 1, 1, 0.75))


## How far from the crystal it lengthens a shooter's reach, plainer while a troop is picked.
func _draw_amplify() -> void:
	if sim.crystal.has_area():
		Pix.ring(self, px(sim.hive), D.AMPLIFY.radius * TILE, Color("7fe6f5", 0.5 if not selected.is_empty() else 0.22), maxi(1, roundi(0.6 / zoom)))


## Whether any of a body can show: the largest reach under two tiles past where they stand.
func _on_screen(x: Dictionary) -> bool:
	return atk.view.has_point(x.pos * TILE) or kits.raised(x.id)


func _before(p: Vector2) -> bool:
	return p.y >= sim.hive.y or absf(p.x - sim.hive.x) > 3.0


func _draw_hive(base: Transform2D) -> void:
	var c := px(sim.hive)
	if Rich.has("hive"):
		var k := anim.clip("hive", Anim.HIVE_ID, {"face": 0.0, "time": _time})
		Rich.draw(self, "hive", k[0], k[1], c, false, base)
		return
	var r := Rect2(c - Vector2.ONE * 10 * T, Vector2.ONE * 20 * T)
	Pix.box(self, r, 3, AMBER)
	Pix.box(self, r.grow(-T), 2, _plate_col())
	Sprites.draw(self, "hive", 0, c, TILE * 0.9, 0.0, base)


func _draw_zone(z: Dictionary) -> void:
	if kits.draw_zone(self, z):
		return
	var c := px(z.pos)
	var r: float = z.get("radius", 1.0) * TILE
	if z.kind == "napalm":
		Pix.disc(self, c, r, Color(0.2, 0.08, 0.04, 0.3))
		Pix.ring(self, c, r, Color(Fx.EMBER, 0.45))
		return
	if z.kind == "mine":
		Pix.disc(self, c, 4 * T, Ui.INK, true)
		Pix.disc(self, c, 3 * T, Color("64748b"), true)
		if z.arm <= 0.0 and int(_time * 3.0 + z.pos.x) % 2 == 0:
			Pix.dot(self, c, 2, Color("ff5a3d"))
		return
	if z.kind == "storm":
		var tone := Color("7fd6a0") if z.slow > 0.0 else Color("ffd45e")
		Pix.disc(self, c, r, Color(tone, 0.16 * minf(1.0, z.t * 3.0)))
		Pix.ring(self, c, r, Color(tone, 0.55 * minf(1.0, z.t * 3.0)))
		return
	var col: Color = {"volley": Ui.COL.archer, "charge": Ui.COL.sapper, "meteor": Fx.EMBER, "barrage": _col("thunderer")}.get(z.kind, Ui.BAD)
	Pix.disc(self, c, r, Color(col, 0.12))
	Pix.ring(self, c, r, Color(col, 0.8))
	Pix.ring(self, c, r * clampf((z.t + lag) / 1.2, 0.05, 1.0), col, 1, 1.0, true)


## A bar one art pixel tall inside a one-pixel dark frame, centred on `c`.
func _hp_bar(c: Vector2, w: float, k: float, col: Color) -> void:
	var n := maxi(4, roundi(w / T))
	var at := Pix.snap(c - Vector2((n + 2) * T / 2.0, 1.5 * T))
	draw_rect(Rect2(at, Vector2(n + 2, 3) * T), Color(0, 0, 0, 0.6))
	if k > 0.0:
		draw_rect(Rect2(at + Vector2(T, T), Vector2(clampf(n * k, 1.0, n), 1) * T), col)


## The plate turrets and sieged units sit on: a touch lighter than the floor.
func _plate_col() -> Color:
	return Ui.EMPTY.lerp(Ui.TEXT, 0.14)


## A square plate of `n` art pixels with stepped corners, an edge and four rivets.
func _plate(c: Vector2, n: int) -> void:
	if RichFloor.on():
		var pad := RichFloor.pad(n)
		var size := pad.get_size() * T
		draw_texture_rect(pad, Rect2(Pix.snap(c - size / 2.0), size), false)
		return
	var col := _plate_col()
	var r := Rect2(Pix.snap(c - Vector2.ONE * n * T / 2.0), Vector2.ONE * n * T)
	Pix.box(self, r, 2, col.lerp(Ui.TEXT, 0.3))
	Pix.box(self, r.grow(-T), 1, col)
	draw_rect(Rect2(r.position + Vector2(T, r.size.y - 2 * T), Vector2(r.size.x - 2 * T, T)), col.darkened(0.15))
	for q: Vector2 in [Vector2(2, 2), Vector2(n - 3, 2), Vector2(2, n - 3), Vector2(n - 3, n - 3)]:
		draw_rect(Rect2(r.position + q * T, Vector2.ONE * T), col.lightened(0.3))


func _draw_turret(t: Dictionary, base: Transform2D) -> void:
	var c := px(t.pos)
	if t.kind == "stone":
		var grown: bool = D.UNITS.has(t.get("maker", "")) and D.UNITS[t.maker].pack == "plants"
		Sprites.draw(self, "stone", 0, c, TILE * 1.05, float(t.id % 7), base, Color(0.7, 1.0, 0.55) if grown else Color.WHITE)
		return
	_plate(c, 16)
	if Rich.has(t.kind):
		var k := anim.clip(t.kind, t.id, {"face": t.aim, "busy": true, "time": _time})
		Rich.draw(self, t.kind, k[0], k[1], c - Vector2(0, 2 * T), Rich.left(t.aim), base)
		return
	Sprites.draw(self, t.kind, 0, c, TILE * 0.78, t.aim, base)


## A body's shadow at its feet. A flyer's is smaller and darker, and stays on the ground while
## the flyer hovers, so the gap between them reads as height. `up` runs from 0, standing, to 1, flying.
func _draw_shadow(c: Vector2, d: Vector2, up: float) -> void:
	var feet := c + Vector2(0, d.y * 0.5 - 2 * T)
	Pix.oval(self, feet, lerpf(maxf(4 * T, d.x * 0.36), maxf(3 * T, d.x * 0.28), up), lerpf(2.0, 1.5, up) * T,
		Color(0, 0, 0, lerpf(0.3, 0.38, up)))


## What lies under a unit on the ground: its siege plate, mode and range rings, shadow and the
## selection, champion and brace rings round its feet (a flyer's round its shadow).
func _draw_unit_floor(u: Dictionary) -> void:
	if not _on_screen(u) and not u.id in selected:
		return
	var s: Dictionary = sim.ustats(u)
	var c := stands(u)
	var d := _unit_dims(u)
	var picked: bool = u.id in selected
	if u.moded or u.shift > 0.0:
		# Sieged: the unit sits on a turret's plate; changing over, a ring fills toward the new mode.
		var k: float = 1.0 if u.shift <= 0.0 else 1.0 - u.shift / D.stats(u.kind).mode.time
		if (u.moded or u.mode_to) and not D.stats(u.kind).mode.name in NO_PLATE:
			_plate(c, roundi(maxf(d.x, d.y) / T) + 4)
		if u.shift > 0.0:
			Pix.arc(self, c, maxf(d.x, d.y) * 0.7, -PI / 2.0, TAU * maxf(k, 0.02), AMBER, 2)
		if picked and u.moded and s.dmg > 0.0 and not s.has("circle"):
			Pix.ring(self, c, sim.reach(u, s) * TILE, Color(_col(u.kind), 0.45))
			Pix.ring(self, c, s.get("min", 0.0) * TILE, Color(Ui.BAD, 0.35))
	if not sim.under(u):
		_draw_shadow(c, d, kits.high(u))
	var feet := c + Vector2(0, d.y * 0.5 - 2 * T)
	if not u.air:
		anim.draw_stance(self, u.id, feet, maxf(4 * T, d.x * 0.36))
	var rx := maxf(6 * T, d.x * 0.45)
	if u.champion:
		Pix.ring(self, feet, rx, Color(AMBER, 0.85), 1, 0.5)
	if picked:
		Pix.ring(self, feet, rx + 2 * T, SELECT, 1, 0.5)
	if u.brace > 0.0:
		Pix.ring(self, feet, rx + 4 * T, Color(Ui.ACCENT, 0.8), 1, 0.5)


func _draw_unit(u: Dictionary, base: Transform2D) -> void:
	if not _on_screen(u):
		return
	var s: Dictionary = sim.ustats(u)
	var c := px(_unit_drawn(u))
	var r: float = s.r * TILE
	if kits.high(u) > 0.0:
		# A thin drop line from the flyer down to its shadow.
		var d := _unit_dims(u)
		var ground := stands(u) + Vector2(0, d.y * 0.5 - 2 * T)
		Pix.line(self, ground, c + Vector2(0, d.y * 0.5 - T), Color(Ui.TEXT, 0.22))
	var ready: float = u.wind / D.WINDUP.get(s.role, 0.1) if u.wind > 0.0 else 0.0
	var charge := kits.charge(u.id)
	if charge >= 0.0:
		ready = minf(charge, 1.0)
	var pose := anim.pose(u.id, u.face, ready, TILE)
	if sim.hidden(u) and not sim.under(u) and not s.get("passive", {}).has("mingle"):
		pose.tint.a = 0.55
	if u.veil > 0.0:
		# Bent light: it swims between two shades.
		pose.tint = Color(0.62, 0.95, 1.0, 0.5 + 0.12 * sin(_time * 5.0 + u.id))
	if u.has("ghost"):
		pose.tint *= Color(0.75, 1.0, 1.0, 0.7)
	if u.ward_t > 0.0:
		var bubble := maxf(_unit_dims(u).x, _unit_dims(u).y) * 0.62
		Pix.disc(self, c, bubble, Color(BARK, 0.2))
		Pix.ring(self, c, bubble, Color(BARK, 0.9))
	pose.off += _hop(u.kind, u.id, u.walking)
	var board := base
	if u.get("size", 1.0) != 1.0:
		# Drawn bigger or smaller about its feet.
		var feet := c + Vector2(0, _unit_dims(u).y * 0.5)
		base = base * Transform2D(Vector2(u.size, 0), Vector2(0, u.size), feet * (1.0 - u.size))
		draw_set_transform_matrix(base)
	var busy: bool = u.firing or (s.role in ["ranged", "lob"] and not u.walking and u.target >= 0 and u.cd > 0.0)
	if Rich.has(u.kind):
		var art: String = u.get("look", u.kind) # another set of sprites it wears for now
		var k := anim.clip(art, u.id, {"face": u.face, "ready": ready, "walking": u.walking, "busy": busy, "loop": u.firing and s.role in ["cone", "heal", "beam"] or u.get("holding", -1) >= 0,
			"sieged": u.moded or charge >= 0.0, "flying": u.air, "time": _time, "speed": s.speed})
		if u.veil > 0.0:
			Rich.draw(self, art, k[0], k[1], c + pose.off + Vector2(sin(_time * 7.0 + u.id) * 2.0 * T, 0), Rich.left(u.face), base, Color(0.4, 0.9, 1.0, 0.22))
		Rich.draw(self, art, k[0], k[1], c + pose.off, Rich.left(u.face), base, pose.tint)
		draw_set_transform_matrix(board)
		return
	Sprites.draw(self, u.kind, _pose_frame(anim.attack_pose(u.id, ready, busy), _frame(u.id, u.walking)), c + pose.off, r * 2.6, u.face, base, pose.tint, pose.tilt)
	if Anim.SWORD.has(u.kind):
		if Sprites.pixel(u.kind) != null:
			anim.draw_slash_px(self, u.id, u.kind, c + pose.off, r, u.face, ready)
		else:
			anim.draw_sword(self, u.id, u.kind, c + pose.off, r, u.face, ready)
	draw_set_transform_matrix(board)


func _draw_bug(b: Dictionary, base: Transform2D) -> void:
	if not _on_screen(b):
		return
	var s: Dictionary = D.BUGS[b.kind]
	var air := _bug_air(b)
	var c := _middle(b, air)
	if air:
		var d := _bug_dims(b)
		Pix.line(self, stands(b) + Vector2(0, d.y * 0.5 - 2 * T), c + Vector2(0, d.y * 0.5 - T), Color(Ui.TEXT, 0.22))
	# Most of a horde just walks: straight to its stride, with none of what follows.
	if not b.biting and b.slow_t <= 0.0 and b.stun <= 0.0 and anim.calm(b.id) and Rich.has(b.kind) and not b.has("stasis") and not b.has("pin") and not b.has("fear") and not b.has("lift"):
		var walker := Rich.look(b.kind, b.look)
		var n := Rich.count(walker, "walk")
		if n > 0:
			Rich.draw(self, walker, "walk", int(Anim.gait(b.id, _time, s.speed) * n), c, Rich.left(b.aim), base)
			kits.on_bug(self, b, c)
			return
	var tint := Color(0.75, 0.85, 1.0) if b.slow_t > 0.0 else Color.WHITE
	var ready := clampf(1.0 - b.cd / 0.25, 0.0, 1.0) if b.biting else 0.0
	var pose := anim.pose(b.id, b.aim, ready, TILE)
	var frozen: bool = b.get("stasis", 0.0) > 0.0
	if frozen:
		tint = Color(0.6, 0.8, 1.0)
	# Held, thrown or rooted, it has no ground to walk on; one held in the air kicks.
	var walking: bool = not b.biting and b.stun <= 0.0 and b.get("pin", 0.0) <= 0.0 or b.get("lift", 0.0) > 0.0
	if Rich.has(b.kind):
		var body := Rich.look(b.kind, b.look)
		var k := anim.clip(body, b.id, {"face": b.aim, "ready": ready, "walking": walking and not frozen, "time": 0.0 if frozen else _time, "speed": s.speed * (0.5 if b.slow_t > 0.0 else 1.0)})
		Rich.draw(self, body, k[0], k[1], c + pose.off, Rich.left(b.aim), base, tint * pose.tint)
	else:
		pose.off += _hop(b.kind, b.id, walking)
		Sprites.draw(self, b.kind, _pose_frame(anim.attack_pose(b.id, ready, false), _frame(b.id, walking)), c + pose.off, s.r * TILE * 2.9, b.aim, base, tint * pose.tint, pose.tilt)
	if b.get("fear", 0.0) > 0.0:
		# Sweat flies off it as it runs.
		for i in 2:
			Pix.dot(self, c + Vector2(cos(b.aim + PI) * 8 * T, -8 * T - fmod(_time * 30.0 + i * 5.0, 8.0) * T * 0.5), 1, Color("bfe9ff"))
	kits.on_bug(self, b, c)
	if b.stun > 0.0 and not frozen:
		var top := c - Vector2(0, _bug_dims(b).y * 0.5)
		for i in 3:
			var a := _time * 6.0 + i * TAU / 3.0
			Pix.dot(self, top + Vector2(cos(a) * s.r * TILE, sin(a) * 2 * T), 1, Color("fde68a"))


# --- drawing: the HUD ---

func _draw_ui() -> void:
	_hits.clear()
	var s := screen
	var top := s.position.y + 18
	var end := _round_card(s.position.x + 20, top)
	if sim.state == "draft":
		_button(Rect2(s.end.x - 20 - 92, top, 92, BAR_H), "Menu", "menu")
		if _ruin_left <= 0.0:
			_draw_draft()
			_artifact_tip()
		if menu:
			_draw_menu()
		return
	_room_badges()
	if admin:
		_draw_admin(Vector2(s.end.x - 20 - 232, top + BAR_H + 12))
	if sim.state == "build":
		var r := Rect2(end + 10, top, 132, BAR_H)
		_button(r, "Ready", "ready", true)
	_button(Rect2(s.end.x - 20 - 92, top, 92, BAR_H), "Menu", "menu")
	_draw_draw_panel()
	_draw_selection()
	_draw_cargo_panel()
	_draw_command_card()
	if not _box.is_empty() and _box.from.distance_to(_box.to) > 8.0:
		var r := Rect2(_box.from, Vector2.ZERO).expand(_box.to)
		ui.draw_rect(r, Color(SELECT, 0.1))
		Ui.frame(ui, r, SELECT)
	elif _box.is_empty() and mode == "" and not menu and not sim.over() and not _over_ui(_mouse):
		_artifact_tip()
		var f := sim.feature_at(board_at(_mouse))
		if f != "":
			_draw_tip(Rect2(_mouse - Vector2(0, 8), Vector2.ZERO), D.FEATURES[f].name, Words.fill(D.FEATURES[f].desc, D.FEATURES[f]))
	if _toast.t > 0.0:
		var w := Ui.text_w(_toast.text) + 44
		var r := Rect2(Vector2(s.get_center().x - w / 2.0, top + BAR_H + 14), Vector2(w, 50))
		Ui.panel(ui, r)
		Ui.text(ui, r.get_center(), _toast.text, Ui.BODY, Ui.TEXT)
	if sim.over() and _ruin_left <= 0.0:
		_draw_end()
	elif menu:
		_draw_menu()


## The admin panel: how fast the game runs, and how fast it manages to when that is less.
func _draw_admin(at: Vector2) -> void:
	var r := Rect2(at, Vector2(232, 78))
	Ui.panel(ui, r)
	_hits.append([r, "panel"])
	Ui.text(ui, at + Vector2(16, 20), "Speed", Ui.BODY, Ui.TEXT, HORIZONTAL_ALIGNMENT_LEFT)
	var slow := not paused and not menu and _pace < speed * 0.8
	var said := "x%s" % _num2(speed) + (" (%.1f)" % _pace if slow else "")
	Ui.text(ui, at + Vector2(216, 20), said, Ui.BODY, Ui.BAD if slow else Ui.TEXT, HORIZONTAL_ALIGNMENT_RIGHT)
	for i in SPEEDS.size():
		var step := Rect2(at + Vector2(16 + i * 25.5, 38), Vector2(22, 24))
		Ui.slot(ui, step, Ui.INK, Ui.ACCENT if SPEEDS[i] <= speed else Ui.EMPTY)
		_hits.append([step.grow_individual(2, 6, 2, 6), "speed:%d" % i])


func _num2(x: float) -> String:
	return str(int(x)) if x == floorf(x) else str(x)


## Round of the run, wave of the round and zombies killed in the whole run, in one small card; returns its right edge.
func _round_card(x: float, y: float) -> float:
	var parts := [["ROUND", "%d/%d" % [sim.round, D.ROUNDS]], ["WAVE", "%d/%d" % [sim.wave if sim.state == "wave" else 0, sim.waves_in(sim.round)]], ["KILLS", str(sim.kills)]]
	var w := 16.0
	for p: Array in parts:
		w += Ui.text_w(p[0], Ui.TINY) + 6 + Ui.text_w(p[1]) + 16
	Ui.panel(ui, Rect2(x, y, w, BAR_H))
	var cx := x + 16
	var cy := y + BAR_H / 2.0
	for p: Array in parts:
		Ui.text(ui, Vector2(cx, cy), p[0], Ui.TINY, Ui.MUTED, HORIZONTAL_ALIGNMENT_LEFT)
		cx += Ui.text_w(p[0], Ui.TINY) + 6
		Ui.text(ui, Vector2(cx, cy), p[1], Ui.BODY, Ui.TEXT, HORIZONTAL_ALIGNMENT_LEFT)
		cx += Ui.text_w(p[1]) + 16
	return x + w


func _button(r: Rect2, label: String, action: String, main := false) -> void:
	Ui.button(ui, r, label, main, _hot(r))
	_hits.append([r, action])


## Whether the pointer is on `r`, with no box being dragged.
func _hot(r: Rect2) -> bool:
	return r.has_point(_mouse) and _box.is_empty()


## Top left, under the round: the rolls and, folded behind a button, the unit menu with its reroll.
func _draw_draw_panel() -> void:
	var w := 288.0
	var x := screen.position.x + 20
	var y := screen.position.y + 18 + BAR_H + 12
	var h := 14.0 + 40 + 2 * 62 + 50 + 8
	var tiles := y + h - 8
	if _shop_open:
		h += ceili(sim.menu.size() / 5.0) * SHOP_ROW + 48
	_panel = Rect2(x, y, w, h)
	Ui.panel(ui, _panel)
	_hits.append([_panel, "panel"])
	var wy := y + 14 + 16
	Ui.text(ui, Vector2(x + 18, wy), "%s%d" % [Ui.CHIP, sim.chips], Ui.BODY, Ui.TEXT, HORIZONTAL_ALIGNMENT_LEFT)
	y += 40
	var rows := [["Roll", "roll", sim.chips >= sim.roll_cost(), "%s%d" % [Ui.CHIP, sim.roll_cost()]],
		["Hero", "summon0", sim.chips >= sim.hero_cost(0) and not sim.heroes(0).is_empty(), "%s%d" % [Ui.CHIP, sim.hero_cost(0)]],
		["Great", "summon1", sim.chips >= sim.hero_cost(1) and not sim.heroes(1).is_empty(), "%s%d" % [Ui.CHIP, sim.hero_cost(1)]]]
	var bw := (w - 28 - 8) / 2.0
	for i in rows.size():
		# The roll takes the whole first row, the two hero rolls share the second.
		var r := Rect2(x + 14, y + 14, w - 28, 54) if i == 0 else Rect2(x + 14 + (i - 1) * (bw + 8), y + 14 + 62, bw, 54)
		var on: bool = rows[i][2]
		var main := i == 0
		Ui.box(ui, r, Ui.button_fill(main, _hot(r), on), 2, Ui.INK, 2 if on else 0)
		var tc := (Color.WHITE if main else Ui.TEXT) if on else Ui.FAINT
		Ui.text(ui, r.position + Vector2(12, 17), rows[i][0], Ui.BODY, tc, HORIZONTAL_ALIGNMENT_LEFT)
		Ui.text(ui, Vector2(r.end.x - 10, r.position.y + 37), rows[i][3], Ui.BODY, tc, HORIZONTAL_ALIGNMENT_RIGHT)
		_hits.append([r, rows[i][1]])
	var ry := y + 14 + 2 * 62
	var toggle := Rect2(x + 14, ry, w - 28, 42)
	Ui.box(ui, toggle, Ui.button_fill(false, _hot(toggle)), 2, Ui.INK, 2)
	Ui.text(ui, Vector2(toggle.position.x + 12, toggle.get_center().y - Ui.P), "Purchase units", Ui.BODY, Ui.TEXT, HORIZONTAL_ALIGNMENT_LEFT)
	Ui.text(ui, Vector2(toggle.end.x - 12, toggle.get_center().y - Ui.P), "-" if _shop_open else "+", Ui.BODY, Ui.MUTED, HORIZONTAL_ALIGNMENT_RIGHT)
	_hits.append([toggle, "shop"])
	if _shop_open:
		_draw_shop(Vector2(x + 14, tiles), w - 28)


## The unit menu's tiles from `at`, and under them the button that draws a new menu.
func _draw_shop(at: Vector2, w: float) -> void:
	var tip := []
	for i in sim.menu.size():
		var kind: String = sim.menu[i]
		var r := Rect2(at + Vector2((i % 5) * (w - 46) / 4.0, (i / 5) * SHOP_ROW), Vector2(46, 52))
		var on: bool = sim.chips >= D.price(kind) and not sim.too_late(kind)
		Ui.slot(ui, r, Ui.ACCENT if on and _hot(r) else Ui.INK, Ui.EMPTY if on else Ui.EMPTY.lerp(Ui.CARD, 0.6))
		_icon(ui, kind, r.get_center() - Vector2(0, 7), 28)
		Ui.text(ui, r.get_center() + Vector2(0, 17), str(D.price(kind)), Ui.TINY, Ui.TEXT if on else Ui.FAINT)
		_hits.append([r, "buy:" + kind])
		if _hot(r):
			tip = [r, kind]
	var again := Rect2(at + Vector2(0, ceili(sim.menu.size() / 5.0) * SHOP_ROW), Vector2(w, 42))
	var can := sim.can_reroll()
	var col := Ui.TEXT if can else Ui.FAINT
	Ui.box(ui, again, Ui.button_fill(false, _hot(again), can), 2, Ui.INK, 2 if can else 0)
	Ui.text(ui, Vector2(again.position.x + 12, again.get_center().y - Ui.P), "Reroll", Ui.BODY, col, HORIZONTAL_ALIGNMENT_LEFT)
	Ui.text(ui, Vector2(again.end.x - 12, again.get_center().y - Ui.P), "%s%d" % [Ui.CHIP, sim.reroll_cost()], Ui.BODY, col, HORIZONTAL_ALIGNMENT_RIGHT)
	_hits.append([again, "reroll"])
	if not tip.is_empty():
		_draw_tip(tip[0], _name(tip[1]), Words.desc(tip[1]))


## Bottom right, as in StarCraft: the command card, empty when the lead unit has nothing to press.
func command_rect() -> Rect2:
	var cols := 0
	var rows := 0
	for c: Dictionary in _commands(_lead()) if not selected.is_empty() else []:
		cols = maxi(cols, c.slot % 10 + 1)
		rows = maxi(rows, c.slot / 10 + 1)
	var size := Vector2.ZERO if cols == 0 else Vector2(cols, rows) * CMD + Vector2(cols - 1, rows - 1) * 6 + Vector2(20, 20)
	return Rect2(screen.end - Vector2(20, 20) - size, size)


func _draw_command_card() -> void:
	if selected.is_empty():
		return
	var box := command_rect()
	if not box.has_area():
		return
	Ui.panel(ui, box)
	var lead := _lead()
	var tip := []
	for c: Dictionary in _commands(lead):
		var r := Rect2(box.position + Vector2(10 + (c.slot % 10) * (CMD + 6), 10 + (c.slot / 10) * (CMD + 6)), Vector2(CMD, CMD))
		var over := r.has_point(_mouse)
		# One neutral fill for every unit: a red one would read as not usable.
		var fill := Ui.CARD.lerp(Ui.ACCENT, 0.35) if c.hot else Ui.button_fill(false, over)
		Ui.box(ui, r, fill, 2, Ui.ACCENT if c.hot or over else Ui.INK, -1 if c.hot else 2)
		var pic := Sprites.pixel(c.get("px", ""))
		if pic != null:
			_pixel_icon(ui, pic, r.get_center(), CMD * 0.5, Color(1, 1, 1, 1.0 if c.key != "" else 0.6))
		elif c.has("kind"):
			_icon(ui, c.kind, r.get_center() - Vector2(0, 7), CMD * 0.5)
			Ui.text(ui, r.get_center() + Vector2(0, 21), "%s%d" % [Ui.CHIP, c.cost], Ui.TINY, Ui.TEXT if sim.chips >= c.cost else Ui.BAD)
		else:
			var t := Fluent.texture(c.glyph, CMD * 0.6 * Sprites.screen_scale(ui))
			if t != null:
				ui.draw_texture_rect(t, Rect2(r.get_center() - Vector2.ONE * CMD * 0.3, Vector2.ONE * CMD * 0.6), false, Color(1, 1, 1, 1.0 if c.key != "" else 0.6))
		if c.key != "":
			Ui.text(ui, r.position + Vector2(CMD - 10, 11), c.key, Ui.TINY, Ui.MUTED)
		if c.wait > 0.0:
			var dim := Ui.snapped_rect(r).grow(-Ui.P)
			ui.draw_rect(Rect2(dim.position, Vector2(dim.size.x, snappedf(dim.size.y * c.wait, Ui.P))), Color(0, 0, 0, 0.4))
		_hits.append([r, c.action])
		if over:
			tip = [r, c]
	if not tip.is_empty():
		# Tooltips sit above the whole card so they never hide a button.
		var r: Rect2 = tip[0]
		_draw_tip(Rect2(Vector2(r.position.x, box.position.y), r.size), tip[1].title + ("  (%s)" % tip[1].key if tip[1].key != "" else ""), tip[1].text)


## The buttons the selection's lead unit shows: its active ability, its mode and its way
## across rooms, then its paths on a row of their own. What it lacks leaves no gap,
## and a unit with none of these has no card.
func _commands(lead: Dictionary) -> Array:
	var out: Array = []
	if lead.is_empty():
		return out
	out.append({"slot": 0, "action": "hold", "key": "H", "glyph": "🛡️", "px": "icon_hold", "title": "Hold",
		"text": "Stands its ground: fights what comes in reach,\nbut never chases or gets pushed.", "hot": lead.order.type == "hold", "wait": 0.0})
	var s := sim.ustats(lead)
	var a: Dictionary = s.get("ability", {})
	if not a.is_empty():
		var auto: bool = a.get("auto", false)
		out.append({"slot": out.size(), "action": "ability", "key": "" if auto else "Q", "glyph": ABILITY_GLYPH.get(a.name, "✨"), "px": "icon_" + ("stew" if a.get("turret", "") == "stew" else a.name),
			"title": ability_name(a.name, lead.kind), "text": Words.ability(a, lead.kind), "hot": mode == "cast" or a.name == "cloak" and lead.veil > 0.0 or lead.get("aligned", 0.0) > 0.0,
			"wait": clampf(maxf(lead.ab / maxf(0.01, a.get("cd", 0.0)), 1.0 - lead.energy / maxf(1.0, a.get("energy", 0.0)) if a.has("energy") else 0.0), 0.0, 1.0)})
	var md: Dictionary = s.get("mode", {})
	if not md.is_empty():
		out.append({"slot": out.size(), "action": "mode", "key": "E", "glyph": ABILITY_GLYPH.get(md.name, "🎯"), "px": "icon_" + md.name,
			"title": ability_name(md.name, lead.kind), "text": Words.ability(md, lead.kind),
			"hot": mode == "circle" or (lead.mode_to if lead.shift > 0.0 else lead.moded),
			"wait": clampf(lead.shift / md.time, 0.0, 1.0) if lead.shift > 0.0 else 0.0})
	if sim.carry(lead) > 0:
		out.append({"slot": out.size(), "action": "load", "key": "L", "glyph": "📦", "px": "icon_load", "title": "Load",
			"text": "Then click a light ground troop of the %s: it is picked up.\nNo heavy units, no heroes. Shift-click picks up several." % D.PACKS[sim.pack_of(lead)].name, "hot": mode == "load", "wait": 1.0 if sim.cargo_slots(lead) >= sim.carry(lead) else 0.0})
	var cross := _cross_button(lead)
	if not cross.is_empty():
		cross.slot = out.size()
		out.append(cross)
	# The bottom row: this kind's paths, bought for every selected unit.
	var kind := path_kind()
	var row := 0 if out.is_empty() else 10
	if kind != "":
		var paths: Array = D.stats(kind).paths
		for i in paths.size():
			var v: String = paths[i]
			var cost: int = D.stats(v).cost
			out.append({"slot": row + i, "action": "path:" + v, "key": "", "kind": v, "cost": cost, "hot": false, "wait": 0.0,
				"title": "Become %s" % _name(v), "text": "%s\n%s\n%d chips per unit." % [Words.desc(v), path_gist(kind, v), cost]})
	return out


static func ability_name(id: String, kind: String) -> String:
	return Words.ability_name(id, kind)


## A tooltip above `r`: a title line and up to a few lines of text, kept on screen.
func _draw_tip(r: Rect2, title: String, body: String) -> void:
	var lines: Array = []
	for part: String in body.split("\n", false):
		lines.append_array(_wrap(part, TIP_W))
	var w := Ui.text_w(title) + 28.0
	for l: String in lines:
		w = maxf(w, Ui.prose_w(l) + 28.0)
	var h := 36.0 + lines.size() * 19.0
	var at := Vector2(clampf(r.get_center().x - w / 2.0, screen.position.x + 8, screen.end.x - w - 8), r.position.y - h - 10)
	Ui.box(ui, Rect2(at, Vector2(w, h)), Ui.CARD, 2, Ui.INK, 1, 2)
	Ui.text(ui, at + Vector2(14, 19), title, Ui.BODY, Ui.TEXT, HORIZONTAL_ALIGNMENT_LEFT)
	for i in lines.size():
		Ui.prose(ui, at + Vector2(14, 41 + i * 19), lines[i], Ui.MUTED)


## What a path changes, in a few words: the two biggest stat changes and a new trait or ability.
func path_gist(kind: String, v: String) -> String:
	var a: Dictionary = D.stats(kind)
	var b: Dictionary = D.stats(v)
	var deltas: Array = []
	# A kind with a mode is also compared in it, labelled with the mode's name.
	for moded: bool in ([false, true] if a.has("mode") else [false]):
		var sa: Dictionary = D.stats(kind, moded)
		var sb: Dictionary = D.stats(v, moded)
		for st: Array in PATH_STATS:
			var x: float = sa.get(st[0], 0.0)
			var y: float = sb.get(st[0], 0.0)
			if x > 0.0 and absf(y - x) / x > 0.05 and (not moded or st[0] != "hp"):
				var label: String = (ABILITY_KEYS.get(a.mode.name, "") + " " if moded else "") + st[1]
				deltas.append([absf(y - x) / x, "%s %s" % [label, _num(y * (D.ALLY_POWER if st[0] == "dmg" else 1.0))]])
	deltas.sort_custom(func(p: Array, q: Array) -> bool: return p[0] > q[0])
	var out: Array = deltas.slice(0, 2).map(func(d: Array) -> String: return d[1])
	if D.stats(v, true).get("stun", 0.0) > D.stats(kind, true).get("stun", 0.0):
		out.append("Stun")
	var pa: Dictionary = a.get("passive", {})
	var pb: Dictionary = b.get("passive", {})
	for t: String in Words.TRAITS:
		if pb.has(t) and (not pa.has(t) or (t == "armor" and pb.armor > pa.armor)):
			out.append(Words.trait_of(t, pb))
			break
	var ab: Dictionary = b.get("ability", {})
	if a.has("ability") and ab.is_empty():
		out.append("No Q")
	elif not ab.is_empty() and ab.name != a.get("ability", {}).get("name", ""):
		out.append(ABILITY_KEYS.get(ab.name, ab.name.capitalize()))
	elif ab.get("life", 0.0) > 100.0:
		out.append("Lasts")
	return "  ".join(out.slice(0, 3))


func _num(x: float) -> String:
	return Words.num(x)


## Where a panel `w` wide at the bottom starts: in the middle of the screen, or as near it as the
## command card leaves room for.
func centred(w: float) -> float:
	return maxf(screen.position.x + 20, minf(screen.get_center().x - w / 2.0, command_rect().position.x - 16 - w))


## Bottom middle: the selected units as tiles, SEL_COLS by SEL_ROWS to a page with numbered tabs above
## them, or a card about the one unit that is selected. A tile picks that unit alone.
func _draw_selection() -> void:
	if selected.is_empty():
		var foe := sim.find(watched)
		if foe.has("slow"):
			card.bug(foe)
		elif watched == CRYSTAL:
			card.crystal()
		elif watched == SPAWNER:
			card.spawner()
		elif watched <= RELIC and _watchable():
			card.artifact(sim.artifacts[RELIC - watched])
		elif watched >= 0 and not _turret(watched).is_empty():
			card.turret(_turret(watched))
		return
	if selected.size() == 1:
		var one := sim.find(selected[0])
		if not one.is_empty():
			card.unit(one)
		return
	var cell := 50.0
	var left := screen.position.x + 20
	var right := command_rect().position.x - 16
	var cols := clampi(int((minf(right - left, PANEL_W) - 20) / cell), 1, SEL_COLS)
	var per := cols * SEL_ROWS
	var pages := ceili(selected.size() / float(per))
	_page = clampi(_page, 0, pages - 1)
	# Every page is the size of a full one, so the tabs stay put.
	var rows := SEL_ROWS if pages > 1 else ceili(selected.size() / float(cols))
	var w := maxf(cols * cell + 20, minf(right - left, PANEL_W))
	var h := PANEL_H
	var tabs := 28.0 if pages > 1 else (h - rows * cell + 4) / 2.0 - 8
	var box := Rect2(centred(w), screen.end.y - 20 - h, w, h)
	Ui.panel(ui, box)
	_hits.append([box, "panel"])
	if pages > 1:
		# With more pages than fit, the tabs shown slide along with the open one.
		var fit := mini(pages, int((w - 20 + 4) / 30.0))
		var from := clampi(_page - fit / 2, 0, pages - fit)
		for i in fit:
			var r := Rect2(box.position + Vector2(10 + i * 30.0, 8), Vector2(26, 22))
			var on := from + i == _page
			Ui.box(ui, r, Ui.button_fill(on, _hot(r)), 1, Ui.INK, 1)
			Ui.text(ui, r.get_center(), str(from + i + 1), Ui.TINY, Color.WHITE if on else Ui.MUTED)
			_hits.append([r.grow_individual(2, 6, 2, 2), "page:%d" % (from + i)])
	var tip := []
	for i in mini(per, selected.size() - _page * per):
		var u := sim.find(selected[_page * per + i])
		if u.is_empty():
			continue
		var r := Rect2(box.position + Vector2((w - cols * cell + 4) / 2.0 + (i % cols) * cell, 8 + tabs + (i / cols) * cell), Vector2.ONE * (cell - 4))
		_unit_tile(r, u)
		_hits.append([r, "unit:%d" % u.id])
		if r.has_point(_mouse):
			tip = [r, u.kind]
	if not tip.is_empty():
		_draw_tip(Rect2(Vector2(tip[0].position.x, box.position.y), tip[0].size), _name(tip[1]), Words.desc(tip[1]))


## What a hit of this unit does right now, buffs and mode counted: "26 damage, +10 vs heavy".
func damage_text(u: Dictionary) -> String:
	var s := sim.ustats(u)
	var p: Dictionary = s.get("passive", {})
	if p.has("drones"):
		return "%s damage ×%d drones" % [_num(p.drones.dmg * pow(D.RANK_MULT, u.rank - 1) * (1.0 + sim.buffs.dmg + u.aura_dmg) * D.ALLY_POWER), int(p.drones.n)]
	if not D.armed(s) and s.role != "heal":
		return "No attack"
	var hit := sim.unit_stat(u, "dmg")
	if s.role == "heal":
		return "Heals %s/s" % _num(hit)
	var said := "%s damage" % _num(hit) + ("/s" if s.role in ["cone", "beam"] else "")
	var shots := maxi(int(s.get("multi", 1)), maxi(int(p.get("salvo", 1)), 2 if s.get("double", false) else 1))
	if shots > 1:
		said += " ×%d" % shots
	for weight: String in s.get("bonus", {}):
		said += ", +%s vs %s" % [_num(hit * (D.edge(s, weight) - 1.0)), weight]
	return said


## What a unit is, in one word each: its weight, how it fights, its pack.
func unit_tags(u: Dictionary) -> Array:
	var s := sim.ustats(u)
	var out: Array = [String(s.get("weight", "light")).capitalize()]
	if s.has("carry"):
		out.append("Transport")
	elif s.get("ability", {}).get("name", "") == "build":
		out.append("Builder")
	elif s.role != "heal" and not D.armed(s) and not D.armed(D.stats(u.kind, true)):
		out.append("Unarmed")
	else:
		out.append({"melee": "Melee", "ranged": "Ranged", "lob": "Lobber", "cone": "Cone", "beam": "Beam", "heal": "Healer"}.get(s.role, "Melee"))
		if s.get("splash", 0.0) > 0.0 or s.has("cleave"):
			out.append("Splash")
	if u.air:
		out.append("Flyer")
	if u.champion:
		out.append("Hero")
	out.append(D.PACKS.get(s.pack, {}).get("name", s.pack))
	return out


## A unit in a slot with its health along the bottom.
func _unit_tile(r: Rect2, u: Dictionary) -> void:
	Ui.slot(ui, r, Ui.ACCENT if _hot(r) else Ui.INK)
	_icon(ui, u.kind, r.get_center() - Vector2(0, 4), 28)
	var k: float = u.hp / u.max_hp
	Ui.bar(ui, Rect2(r.position + Vector2(5, r.size.y - 9), Vector2(r.size.x - 10, 2 * Ui.P)), k, SELECT if k > 0.5 else (AMBER if k > 0.25 else Ui.BAD))


func _draw_menu() -> void:
	var s := screen
	ui.draw_rect(s, Color(Ui.BG, 0.82))
	_hits.append([s, "modal"])
	var c := s.get_center()
	Ui.panel(ui, Rect2(c - Vector2(190, 180), Vector2(380, 408)))
	Ui.text(ui, c + Vector2(0, -132), "Paused", Ui.HEAD, Ui.TEXT)
	var rows := [["Resume", "resume"], ["Restart", "restart"], ["Leave", "leave"]]
	for i in rows.size():
		_button(Rect2(c + Vector2(-140, -86 + i * 76), Vector2(280, 60)), rows[i][0], rows[i][1], i == 0)
	Ui.text(ui, c + Vector2(-140, 174), "Zoom speed", Ui.BODY, Ui.TEXT, HORIZONTAL_ALIGNMENT_LEFT)
	for i in range(1, ZOOM_SPEEDS + 1):
		var step := Rect2(c + Vector2(-8 + (i - 1) * 16.5, 162), Vector2(14, 24))
		Ui.slot(ui, step, Ui.INK, Ui.ACCENT if i <= zoom_speed else Ui.EMPTY)
		_hits.append([step.grow_individual(2, 8, 2, 8), "zoom:%d" % i])


## A leaf over each room a Heartwood has rooted.
func _room_badges() -> void:
	for i in sim.rooms.size():
		if sim.rooted(i):
			var rm: Dictionary = sim.rooms[i]
			_leaf_badge(pan + px(Vector2(rm.centre.x, rm.lo.y)) * zoom - Vector2(0, 22))


func draft_rect(i: int) -> Rect2:
	var n := sim.draft.size()
	var card := Vector2(232, 232)
	var x0 := screen.get_center().x - (n * card.x + (n - 1) * 20.0) / 2.0
	return Rect2(Vector2(x0 + i * (card.x + 20.0), screen.get_center().y - 260.0), card)


## The artifact choice: a card each with its building, name and effect. A click or a drag picks one
## up; the next click, or letting go, on a free slot below sets it down.
func _draw_draft() -> void:
	for i in sim.draft.size():
		var id: String = sim.draft[i]
		var a: Dictionary = D.ARTIFACTS[id]
		var r := draft_rect(i)
		var hot := _hot(r) or held == i
		if hot:
			r.position.y -= 4
		Ui.box(ui, r, Ui.CARD, 3, Ui.ACCENT if hot else Ui.INK, 2, 3 if hot else 2)
		var pic := Sprites.pixel("artifact_" + id)
		if RichFloor.on():
			_relic_card("artifact_" + id, Vector2(r.get_center().x, r.position.y + 78), 105.0)
		elif pic != null:
			_pixel_icon(ui, pic, Vector2(r.get_center().x, r.position.y + 72), 84.0)
		Ui.text(ui, Vector2(r.get_center().x, r.position.y + 146), a.name, Ui.BODY, Ui.TEXT)
		var lines := _wrap(Words.fill(a.desc, a), r.size.x - 32)
		for k in lines.size():
			Ui.prose(ui, Vector2(r.get_center().x - Ui.prose_w(lines[k]) / 2.0, r.position.y + 176 + k * 20), lines[k], Ui.MUTED)
		_hits.append([r, "draft:%d" % i])


## An artifact moving on its card: `size` HUD units are 21 art pixels, at a whole number of screen pixels
## to each.
func _relic_card(kind: String, at: Vector2, size: float) -> void:
	var s := Sprites.screen_scale(ui)
	var k := maxf(1.0, floorf(size * s / 21.0 + 0.01)) / s
	ui.draw_set_transform((at * s).round() / s, 0.0, Vector2.ONE * k / T)
	var step := Pix.step
	Pix.step = T / 2.0
	Rich.draw(ui, kind, "idle", int(_time * RELIC_FPS), Vector2.ZERO, false, Transform2D(0.0, Vector2.ONE * k / T, 0.0, (at * s).round() / s))
	Pix.step = step
	ui.draw_set_transform_matrix(Transform2D.IDENTITY)


## The name and effect of the placed artifact under the pointer.
func _artifact_tip() -> void:
	var slot := sim.slot_at(board_at(_mouse))
	if slot >= 0 and sim.artifacts[slot] != "" and not menu:
		var a: Dictionary = D.ARTIFACTS[sim.artifacts[slot]]
		_draw_tip(Rect2(_mouse - Vector2(0, 8), Vector2.ZERO), a.name, Words.fill(a.desc, a))


func _wrap(s: String, w: float) -> Array:
	var out: Array = [""]
	for word in s.split(" "):
		var line: String = (out[-1] + " " + word).strip_edges()
		if Ui.prose_w(line) > w and out[-1] != "":
			out.append(word)
		else:
			out[-1] = line
	return out


## Base kinds the player has, for the unlock offer.
func _owned() -> Array:
	return unlocked if not unlocked.is_empty() else D.base_kinds()


func _take_unlock(kind: String) -> void:
	if not kind in _offer or _picks_left <= 0:
		return
	unlocked.append(kind)
	unlock.emit(kind)
	_picks_left -= 1
	_offer = sim.unlock_offer(_owned()) if _picks_left > 0 else []


func unlock_rect(i: int) -> Rect2:
	var n := _offer.size()
	var card := Vector2(180, 150)
	var c := screen.get_center()
	return Rect2(Vector2(c.x - (n * card.x + (n - 1) * 16.0) / 2.0 + i * (card.x + 16.0), c.y - 40), card)


func _draw_end() -> void:
	var s := screen
	ui.draw_rect(s, Color(Ui.BG, 0.8))
	_hits.append([s, "modal"])
	var c := s.get_center()
	var won := sim.state == "won"
	var picks := _picks_left > 0 and not _offer.is_empty()
	var box := Rect2(c - Vector2(320, 190), Vector2(640, 410)) if picks else Rect2(c - Vector2(220, 110), Vector2(440, 220))
	Ui.panel(ui, box)
	Ui.text(ui, Vector2(c.x, box.position.y + 52), "The hive holds" if won else "The hive falls", Ui.HEAD, Ui.TEXT)
	Ui.text(ui, Vector2(c.x, box.position.y + 92), "%d/%d rounds" % [sim.survived(), D.ROUNDS], Ui.BODY, Ui.MUTED)
	var tip := []
	if picks:
		Ui.text(ui, Vector2(c.x, box.position.y + 128), "Unlock ×%d" % _picks_left, Ui.BODY, Ui.TEXT)
		for i in _offer.size():
			var kind: String = _offer[i]
			var r := unlock_rect(i)
			var hot := r.has_point(_mouse)
			Ui.box(ui, r, Ui.EMPTY.lerp(Ui.ACCENT, 0.15) if hot else Ui.EMPTY, 2, Ui.ACCENT if hot else Ui.INK, 2)
			_icon(ui, kind, r.position + Vector2(r.size.x / 2.0, 50), 56)
			Ui.text(ui, r.position + Vector2(r.size.x / 2.0, 104), _name(kind), Ui.BODY, Ui.TEXT)
			Ui.text(ui, r.position + Vector2(r.size.x / 2.0, 127), D.PACKS.get(D.UNITS[kind].pack, {}).get("name", ""), Ui.TINY, Ui.MUTED)
			_hits.append([r, "unlock:" + kind])
			if hot:
				tip = [r, kind]
	_button(Rect2(Vector2(c.x - 188, box.end.y - 80), Vector2(180, 54)), "Play again", "restart", true)
	_button(Rect2(Vector2(c.x + 8, box.end.y - 80), Vector2(180, 54)), "Leave", "leave")
	if not tip.is_empty():
		_draw_tip(tip[0], _name(tip[1]), Words.desc(tip[1]))


# --- crossing rooms: airlift, creep and tunnels, the root network, bark ---

## The way across the lead unit has: "unload" (a transport), "tunnel" (a beast, once there is
## creep), "regrow" (a plant), or "".
func _crossing(lead: Dictionary) -> String:
	if lead.is_empty() or not sim.units.has(lead):
		return ""
	if sim.carry(lead) > 0:
		return "unload"
	match sim.pack_of(lead):
		"beasts":
			return "tunnel" if not lead.air and (sim.deep(lead) or (sim.creep_ver > 0 and sim.creep.has(1))) else ""
		"plants":
			return "" if Squad.has_trait(sim.ustats(lead), "root") else "regrow"
	return ""


## R: transports unload; beasts and plants wait for a spot to tunnel or regrow to.
func _cross() -> void:
	var how := _crossing(_lead())
	if how == "unload":
		for id: int in selected:
			sim.unload(id)
		return
	for id: int in selected:
		var u := sim.find(id)
		if (how == "tunnel" and sim.can_tunnel(u)) or (how == "regrow" and sim.can_regrow(u)):
			mode = how
			return


## The click after R: every selected unit that can goes there.
func _cross_at(p: Vector2) -> void:
	var how := mode
	mode = ""
	var n := 0
	for id: int in selected.duplicate():
		var u := sim.find(id)
		if u.is_empty():
			continue
		if how == "tunnel" and sim.can_tunnel(u):
			# Spread a group's exits a little so they do not all surface on one spot.
			var at := p + Vector2.from_angle(n * 2.4) * (0.45 * sqrt(n))
			if sim.tunnel_spot(u, at).x < 0:
				at = p
			if sim.tunnel(id, at):
				n += 1
		elif how == "regrow" and sim.regrow(id, sim.room_at(p)):
			n += 1
	if n > 0:
		_marks.append({"pos": px(p), "col": CREEP.lightened(0.3) if how == "tunnel" else BARK, "t": 0.0})


func _cross_button(lead: Dictionary) -> Dictionary:
	var how := _crossing(lead)
	if how == "":
		return {}
	var b := {"slot": 4, "action": "cross", "key": "R", "glyph": ABILITY_GLYPH[how], "px": "icon_" + how, "title": ABILITY_KEYS[how],
		"hot": mode == how, "wait": 0.0}
	match how:
		"unload":
			var used := sim.cargo_slots(lead)
			b.text = ("Drops everyone aboard onto the room below." if lead.air else "Lets everyone aboard off beside it.") + "\nRight-click a unit to pick it up; right-click this\nwith troops selected to board. Takes light ground troops\nof its own class, no heroes. %d/%d aboard." % [used, sim.carry(lead)]
			if used == 0 or sim.room_at(lead.pos) < 0:
				b.wait = 1.0
		"tunnel":
			b.text = "Digs to any spot in another room, mire or\nnone. Can't be hit underground." if sim.deep(lead) else "Digs down in the mire and comes up in the mire\nin another room. Can't be hit underground."
			if not selected.any(func(id: int) -> bool: return sim.can_tunnel(sim.find(id))):
				b.wait = 1.0
		"regrow":
			b.text = "Withers here and sprouts by the Heartwood of\nanother rooted room %d s later, with half its bark.\nCooldown %d s." % [roundi(D.REGROW_TIME), roundi(D.REGROW_CD)]
			if not sim.rooted(lead.room) or sim.roots.size() < 2:
				b.wait = 1.0
			elif lead.regrow_cd > 0.0:
				b.wait = clampf(lead.regrow_cd / D.REGROW_CD, 0.0, 1.0)
	return b


## A right-click on one of your units: ground units board a transport, a transport picks up a
## ground unit. Returns the selected ids left to follow it as usual.
func _carry_command(mate: Dictionary) -> Array:
	var rest: Array = []
	var riders: Array = []
	for id: int in selected:
		var u := sim.find(id)
		if u.is_empty() or id == mate.id:
			continue
		if sim.can_board(u, mate):
			riders.append(id)
		elif sim.can_board(mate, u):
			sim.order([id], "load", mate.pos, mate.id)
			riders.append(id)
		else:
			rest.append(id)
	if sim.carry(mate) > 0 and not riders.is_empty():
		sim.order(riders, "board", mate.pos, mate.id)
	return rest


func _crossing_fx(e: Dictionary, at: Vector2) -> void:
	var dirt := Color("8a6a4a")
	match e.type:
		"board":
			fx.ring(at, _col(e.kind), TILE * 0.5, TILE * 0.1, 0.25, 2.0)
		"unload":
			fx.ring(at, _col(e.kind), TILE * 0.3, TILE * 1.4, 0.4, 3.0)
		"burrow", "surface":
			fx.add("dots", at, 0.5, {"col": dirt, "n": 12, "reach": TILE * 0.8, "r": 2.5})
			fx.ring(at, dirt, TILE * 0.2, TILE * 0.8, 0.35, 2.0)
			if e.type == "surface":
				_shake = maxf(_shake, 2.0)
		"wither":
			fx.add("dots", at, 0.8, {"col": Color("a16207"), "n": 10, "reach": TILE * 0.6, "r": 2.0})
		"sprout":
			fx.ring(at, BARK, TILE * 0.2, TILE * 1.0, 0.45, 2.0)
			fx.add("dots", at, 0.6, {"col": BARK, "n": 10, "reach": TILE * 0.8, "r": 2.0})
		"cast":
			if e.ability == "hop":
				for p: Vector2 in [px(e.from), at]:
					fx.add("dots", p, 0.6, {"col": Color("fef3c7"), "n": 12, "reach": TILE * 0.9, "r": 2.0})
					fx.add("dots", p, 0.5, {"col": BARK, "n": 6, "reach": TILE * 0.6, "r": 1.5})


## Creep as one texture in art pixels over the creeped cells: purple-brown, with a dark rim
## and a few veins and specks. Redrawn only when the creep changes.
func _draw_creep() -> void:
	if sim.rooms.is_empty() or not sim.creep.has(1):
		return
	if RichFloor.on():
		var made := RichFloor.creep(sim)
		_creep_tex = made.tex
		_creep_layer.draw_texture_rect(_creep_tex, Rect2(made.rect.position * TILE, made.rect.size * TILE), false)
		return
	var lo := Vector2i(sim.size)
	var hi := Vector2i(-1, -1)
	for i in sim.creep.size():
		if sim.creep[i] == 1:
			var c := Vector2i(i % sim.size.x, i / sim.size.x)
			lo = Vector2i(mini(lo.x, c.x), mini(lo.y, c.y))
			hi = Vector2i(maxi(hi.x, c.x), maxi(hi.y, c.y))
	var n := 16
	var cells := hi - lo + Vector2i.ONE
	var img := Image.create(cells.x * n, cells.y * n, false, Image.FORMAT_RGBA8)
	var body := Color(CREEP, 0.5)
	var rim := Color(CREEP.darkened(0.35), 0.85)
	var vein := Color(CREEP.darkened(0.2), 0.7)
	var speck := Color(CREEP.lightened(0.3), 0.7)
	var on := func(c: Vector2i) -> bool: return sim.inside(c) and sim.creep[c.x + c.y * sim.size.x] == 1
	for y in cells.y:
		for x in cells.x:
			var c := lo + Vector2i(x, y)
			if not on.call(c):
				continue
			var o := Vector2i(x * n, y * n)
			img.fill_rect(Rect2i(o, Vector2i(n, n)), body)
			var h := absi(hash(c))
			img.fill_rect(Rect2i(o + Vector2i(2 + h % 9, 3 + h / 9 % 9), Vector2i(3 + h / 81 % 3, 1)), vein)
			img.fill_rect(Rect2i(o + Vector2i(3 + h / 7 % 10, 2 + h / 70 % 11), Vector2i(1, 1)), speck)
			if h % 3 == 0:
				img.fill_rect(Rect2i(o + Vector2i(1 + h / 13 % 12, 1 + h / 130 % 12), Vector2i(2, 2)), vein)
			if not on.call(c + Vector2i.UP):
				img.fill_rect(Rect2i(o, Vector2i(n, 1)), rim)
			if not on.call(c + Vector2i.DOWN):
				img.fill_rect(Rect2i(o + Vector2i(0, n - 1), Vector2i(n, 1)), rim)
			if not on.call(c + Vector2i.LEFT):
				img.fill_rect(Rect2i(o, Vector2i(1, n)), rim)
			if not on.call(c + Vector2i.RIGHT):
				img.fill_rect(Rect2i(o + Vector2i(n - 1, 0), Vector2i(1, n)), rim)
	_creep_tex = ImageTexture.create_from_image(img)
	_creep_layer.draw_texture_rect(_creep_tex, Rect2(px(Vector2(lo)), px(Vector2(cells))), false)


## On the floor under the bodies: Heartwood roots, tunnelling mounds, withering and sprouting
## plants, and where a tunnel, a regrow or a seed hop would go.
func _draw_crossing_ground() -> void:
	var base := fx.base
	var root := Color("7c5a3a")
	for r: int in sim.roots:
		var hw := sim.find(sim.roots[r])
		if hw.is_empty():
			continue
		var feet := px(hw.pos) + Vector2(0, _unit_dims(hw).y * 0.5 - 2 * T)
		var h := absi(hash(hw.id))
		for i in 6:
			var a := i * TAU / 6.0 + (h % 7) * 0.3
			var pts := PackedVector2Array([feet])
			var p := feet
			for k in 4:
				a += (float((h >> (i + k)) % 5) - 2.0) * 0.25
				p += Vector2(cos(a), sin(a) * 0.6) * TILE * 0.4
				pts.append(p)
			if RichFloor.on():
				Pix.polyline(self, pts, Color("2a141b"), 3)
				Pix.polyline(self, pts, Color("754430"))
				Pix.line(self, pts[0], pts[2], Color("a56a40"))
			else:
				Pix.polyline(self, pts, Color(root, 0.55))
			Pix.dot(self, p, 1, Color(BARK, 0.7))
	for a: Dictionary in sim.away:
		var u: Dictionary = a.unit
		var k := clampf(1.0 - (a.t + lag) / a.time, 0.0, 1.0)
		if a.kind == "tunnel":
			var p := px(a.from.lerp(a.to, k))
			var dir: Vector2 = (a.to - a.from).normalized()
			for i in 4:
				Pix.dot(self, p - dir * TILE * (0.45 + 0.3 * i) + Vector2(0, (i % 2) * 2 * T), 3 - i / 2, Color(0.35, 0.25, 0.18, 0.7 - 0.15 * i))
			if RichFloor.on():
				Rich.draw(self, "deck_mound", "idle", int(_time * 10.0), p - Vector2(0, 4 * T), dir.x < 0.0, base)
				continue
			var bob := 0.5 + 0.5 * sin(_time * 6.0 * PI)
			Pix.oval(self, p + Vector2(0, T), 8 * T, 3.5 * T, Color(0, 0, 0, 0.25))
			Pix.oval(self, p, 7 * T, 3 * T + bob * T, Color("5b4330"), true)
			Pix.oval(self, p - Vector2(0, 2 * T), 5 * T, 2 * T, Color("8a6a4a"))
			Pix.dot(self, p - Vector2(2 * T, 3 * T), 1, Color("b08d68"))
			Pix.dot(self, p + Vector2(3 * T, -2 * T), 1, Color("b08d68"))
		else:
			var gone: float = a.time - a.t
			if gone < 0.8:
				var f := 1.0 - gone / 0.8
				Sprites.draw(self, u.kind, 0, px(a.from) + Vector2(0, (1.0 - f) * 6 * T), sim.ustats(u).r * TILE * 2.6, u.face, base, Color(0.8, 0.62, 0.4, f))
			var to := px(a.to)
			var g := 12.0 * minf(1.0, k * 1.25)
			var foot := to + Vector2(0, 6 * T)
			if RichFloor.on():
				Rich.draw(self, "deck_sprout", "idle", mini(5, int(k * 7.0)), foot - Vector2(0, 10 * T), false, base)
			else:
				Pix.oval(self, foot, 6 * T, 2 * T, Color("5b4330"))
				Pix.oval(self, foot - Vector2(0, T), 4 * T, T, Color("8a6a4a"))
				draw_rect(Rect2(foot - Vector2(T, g * T), Vector2(2 * T, g * T)), Color("4d7c0f"))
				if g > 4:
					Pix.oval(self, foot - Vector2(3 * T, (g - 2) * T), 2.5 * T, 1.2 * T, BARK)
				if g > 8:
					Pix.oval(self, foot - Vector2(-3 * T, (g + 0) * T), 2.5 * T, 1.2 * T, BARK)
			if k > 0.8:
				# The plant fades in over its sprout for the last moment.
				Sprites.draw(self, u.kind, 0, to, sim.ustats(u).r * TILE * 2.6, u.face, base, Color(1, 1, 1, (k - 0.8) / 0.2))
	var lead := _lead()
	if lead.is_empty():
		return
	var at := board_at(_mouse)
	if mode == "tunnel":
		var ok := false
		for id: int in selected:
			var u := sim.find(id)
			ok = ok or (sim.can_tunnel(u) and sim.tunnel_spot(u, at).x >= 0)
		var cell := Rect2(px(at.floor()), Vector2.ONE * TILE)
		Pix.box_line(self, cell, 2, Color(SELECT if ok else Ui.BAD, 0.8), 1)
	elif mode == "regrow":
		for r: int in sim.roots:
			var rm: Dictionary = sim.rooms[r]
			var hot: bool = r != lead.room and sim.room_at(at) == r
			Pix.box_line(self, Rect2(px(rm.lo), px(rm.hi - rm.lo)), 6, Color(BARK, 0.8 if hot else 0.3), 2 if hot else 1)
	elif mode == "cast" and sim.ustats(lead).get("ability", {}).get("name", "") == "hop":
		var a: Dictionary = sim.ustats(lead).ability
		Pix.ring(self, px(lead.pos), float(a.get("reach", a.get("range", 6.0))) * TILE, Color(_col(lead.kind), 0.4))


## Bark as a lime bar over the HP bar, and a transport's slots as pips above; returns the new top.
func _draw_bark_and_cargo(u: Dictionary, top: Vector2, w: float) -> Vector2:
	if u.max_bark > 0.0:
		top -= Vector2(0, 2 * T)
		_hp_bar(top, w, u.bark / u.max_bark, BARK)
	var cost: float = maxf(sim.ustats(u).get("ability", {}).get("energy", 0.0), Squad.trait_of(sim.ustats(u), "revive").get("energy", 0.0))
	if cost > 0.0:
		# Brighter once there is enough for a cast.
		top -= Vector2(0, 2 * T)
		_hp_bar(top, w, u.energy / D.ENERGY.max, ENERGY if u.energy >= cost else ENERGY.darkened(0.4))
	var slots := sim.carry(u)
	if slots > 0:
		top -= Vector2(0, 3 * T)
		var used := sim.cargo_slots(u)
		var at := Pix.snap(top - Vector2((slots * 3 + 1) * T / 2.0, T))
		draw_rect(Rect2(at, Vector2(slots * 3 + 1, 4) * T), Color(0, 0, 0, 0.6))
		for i in slots:
			draw_rect(Rect2(at + Vector2(1 + i * 3, 1) * T, Vector2(2, 2) * T), Color("fbbf24") if i < used else Color(1, 1, 1, 0.18))
	return top


## A single transport selected: its passengers as tiles just above the selection card.
func _draw_cargo_panel() -> void:
	if selected.size() != 1:
		return
	var h := sim.find(selected[0])
	if h.is_empty() or sim.carry(h) <= 0 or h.cargo.is_empty():
		return
	var cell := 50.0
	var n: int = h.cargo.size()
	var w := n * cell + 20
	var x := centred(w)
	var y := card.top - 8 - (cell + 16)
	Ui.panel(ui, Rect2(x, y, w, cell + 16))
	for i in n:
		var p: Dictionary = h.cargo[i]
		var r := Rect2(x + 10 + i * cell, y + 8, cell - 4, cell - 4)
		_unit_tile(r, p)


## A small leaf on a rooted room's coin tag.
func _leaf_badge(c: Vector2) -> void:
	for off: Vector2 in [Vector2(1, 0), Vector2(-1, 0), Vector2(0, 1), Vector2(0, -1)]:
		Ui.text(ui, c + off * Ui.P, "☘", Ui.BODY, Ui.INK)
	Ui.text(ui, c, "☘", Ui.BODY, Ui.GOOD.lightened(0.25))