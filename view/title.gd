extends Node2D
## The title page: the game's name and its buttons above a squad holding a room against zombies.
## The fight is only for show: it is drawn from the squad's own art and runs no sim. In the rich
## style view/title_fight.gd plays it.

const Ui := preload("res://view/ui.gd")
const Pix := preload("res://view/pix.gd")
const Fx := preload("res://view/fx.gd")
const Sprites := preload("res://view/sprites.gd")
const RichFloor := preload("res://view/rich_floor.gd")
const SettingsMenu := preload("res://view/settings_menu.gd")
const RichFight := preload("res://view/title_fight.gd")
const Motion := preload("res://view/motion.gd")
const Hand := preload("res://view/hand.gd")
const Web := preload("res://view/web.gd")

signal chose(action: String) # "start", "freeplay" or "quit"

const TILE := 48.0
const ROWS := 5 # the room's height in tiles
const FRONT := 10.4 # where the zombies meet the guards, in tiles from the left
const HORDE := 40
const REACH := 2.2 # how close a melee unit strikes, in tiles
## The squad: kind, place in tiles from the room's top left corner, seconds between attacks.
const SQUAD := [
	["hive", Vector2(1.7, 2.5), 0.0], ["dragon", Vector2(4.2, 1.7), 4.0], ["howitzer", Vector2(4.0, 4.1), 4.6],
	["archer", Vector2(6.3, 0.8), 0.9], ["medic", Vector2(6.2, 2.4), 0.0], ["archer", Vector2(6.6, 3.4), 1.1], ["flamer", Vector2(6.4, 4.4), 1.6],
	["guard", Vector2(8.9, 0.7), 1.0], ["berserker", Vector2(9.3, 1.6), 0.8], ["mammoth", Vector2(8.3, 2.9), 1.7], ["guard", Vector2(9.2, 4.2), 1.1],
]
const FLYERS := ["dragon"]
const BLAST := {"howitzer": 1.4, "dragon": 1.2} # how far each of these shots bursts, in tiles
const NAME := "Screep"
## The buttons: what they say, what they do, their colour (none: the main one's) and who looks out from behind them.
const ROWS_OF := [["Start", "start", Color.TRANSPARENT, "guard"], ["Freeplay", "freeplay", Color("c8761f"), "berserker"], ["Settings", "settings", Color("5a524b"), "medic"], ["Quit", "quit", Color("5a524b"), "basic"]]
const AWAY := 90.0 # HUD units the page moves aside for the settings
const SWAY := 7.0 # and with the pointer, at most

var screen := Rect2()
var way := 1.0 # the side it comes from: 1 right, -1 left
var _since := Motion.now
var _came := 0.0 # seconds since it did
var _hits: Array = []
var settings := SettingsMenu.new()
var _hover := Vector2.INF
var _time := 0.0
var _scene: Node2D
var _zoom := 1.0
var _wide := 20.0 # the window's width in tiles
var _rng := RandomNumberGenerator.new()
var _squad: Array = [] # {kind, pos, rate, cool, hit: seconds since its last blow}
var _foes: Array = [] # {pos, row, hp, stop, id}
var _shots: Array = [] # {kind, a, b, t, life}
var _spawn := 0.0
var _ids := 0
var _fx := Fx.new()
var _heads := {} # kind -> the part of its picture that is not empty
var _rich: RichFight = RichFight.new() if RichFloor.on() else null


func _ready() -> void:
	_rng.seed = 5
	for s: Array in SQUAD:
		_squad.append({"kind": s[0], "pos": s[1], "rate": s[2], "cool": _rng.randf() * float(s[2]), "hit": 9.0})
	_scene = Node2D.new()
	_scene.show_behind_parent = true
	_scene.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	_scene.draw.connect(_draw_scene)
	add_child(_scene)
	_layout()
	# The page opens on a fight already under way.
	for i in 420:
		_fight(1.0 / 30.0)


func _process(delta: float) -> void:
	Motion.frame(delta)
	Hand.frame(delta)
	_came = Motion.now - _since
	_layout()
	_fight(minf(delta, 0.1))
	queue_redraw()
	_scene.queue_redraw()


## Four screen pixels to an art pixel at 1280 by 720, and always a whole number of them.
func _layout() -> void:
	screen = Ui.safe(get_viewport().get_visible_rect())
	var whole := get_viewport().get_visible_rect()
	var stretch := get_viewport().get_final_transform().get_scale().x
	Ui.fit(stretch)
	_zoom = maxi(1, roundi(4.0 * stretch)) / (Pix.T * stretch)
	_wide = whole.size.x / (_zoom * TILE)
	_scene.scale = Vector2.ONE * _zoom
	_scene.position = Ui.snap(Vector2(whole.position.x, _floor_y()) - _sway() * 1.6 - Vector2(_aside() * 0.5, 0))
	Pix.step = 1.0 / (_zoom * stretch)


## The top of the room, in HUD units.
func _floor_y() -> float:
	return screen.end.y - (ROWS + 0.35) * TILE * _zoom


## The two modes take the whole width, the others stand side by side. Their slanted ends are all on one line.
func button_rect(i: int) -> Rect2:
	var from := Vector2(screen.get_center().x - 140.0, _name_y() + (68 if Ui.low else 82))
	var r := Rect2(from, Vector2(280, 64))
	var high := Ui.thick() if Ui.low else 48.0
	if i == 1:
		r = Rect2(from + Vector2(0, 74), Vector2(280, high))
	elif i == 2 and Web.on(): # there is no Quit beside it
		r = Rect2(from + Vector2(0, 84 + high), Vector2(280, high))
	elif i > 1:
		r = Rect2(from + Vector2((i - 2) * 142.0, 84 + high), Vector2(138, high))
	r.position.x += roundf((from.y + 32.0 - r.get_center().y) * Ui.LEAN)
	return r


## How far everything stands aside for the settings.
func _aside() -> float:
	return AWAY * settings.shown() * Motion.amount()


## A little against the pointer, more for what is further back.
func _sway() -> Vector2:
	if _hover == Vector2.INF or not Motion.full():
		return Vector2.ZERO
	var to := ((_hover - screen.get_center()) / screen.size * 2.0).clampf(-1.0, 1.0) * SWAY
	return Vector2(Motion.to("sway x", to.x, SWAYS), Motion.to("sway y", to.y * 0.5, SWAYS))


const SWAYS := [7.0, 1.0]


## The middle of the name's capitals: name and buttons sit together above the room.
func _name_y() -> float:
	return maxf(screen.position.y + (52.0 if Ui.low else 62.0), (screen.position.y + _floor_y()) / 2.0 - 122.0)


func _unhandled_input(event: InputEvent) -> void:
	if Hand.take(event):
		_hover = Vector2.INF
		return
	if event is InputEventMouse:
		var at: Vector2 = get_global_transform_with_canvas().affine_inverse() * event.position
		_hover = at
		if event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT:
			var action := _under(at)
			if not settings.act(action) and action in ["start", "freeplay", "quit"]:
				chose.emit(action)
		elif event is InputEventMouseMotion and event.button_mask & MOUSE_BUTTON_MASK_LEFT and _under(at).begins_with("dial:"):
			settings.act(_under(at))
		if Hand.finger and not Hand.down:
			_hover = Vector2.INF # a finger that is up is nowhere
	elif event is InputEventKey and event.pressed and event.keycode == KEY_ESCAPE:
		settings.open = false


## The action of the button at `at`, the last drawn first, or "".
func _under(at: Vector2) -> String:
	for i in range(_hits.size() - 1, -1, -1):
		if _hits[i][0].has_point(at):
			return _hits[i][1]
	return ""


func _draw() -> void:
	_hits.clear()
	var beside := _sway() * 0.5 - Vector2(_aside(), 0)
	_draw_name(Vector2(screen.get_center().x, _name_y()) + beside)
	for i in ROWS_OF.size() - int(Web.on()):
		var r := button_rect(i)
		var row: Array = ROWS_OF[i]
		var hot := r.has_point(_hover) and not settings.open
		Ui.shift(self, beside + Ui.arriving(_came, i + 1.0 if way > 0.0 or i < 2 else 6.0 - i, way, 420.0))
		_draw_peek(row[3], r, Motion.to("peek" + row[1], float(hot), Motion.SOFT))
		Ui.button(self, r, row[0], i == 0, hot, true, Ui.HEAD if i == 0 else Ui.BODY, row[2])
		Ui.pop(self)
		_hits.append([r, row[1]])
	if Web.build() != "":
		Ui.text(self, screen.position + Vector2(12, 14), Web.build(), Ui.BODY, Ui.MUTED, HORIZONTAL_ALIGNMENT_LEFT)
	settings.draw(self, screen, _hover, _hits)


## The name, whose letters drop in one after the other and hop when the pointer passes.
func _draw_name(at: Vector2) -> void:
	var size := 6.0
	var from := at.x - Ui.text_w(NAME, size) / 2.0
	for i in NAME.length():
		var x := from + (Ui.text_w(NAME.left(i), size) + Ui.gap(size) if i > 0 else 0.0)
		var wide := Ui.text_w(NAME[i], size)
		var hot := Rect2(x, at.y - 44, wide, 88).has_point(_hover) and not settings.open
		var up := 9.0 * Motion.to("letter %d" % i, float(hot)) + 2.0 * sin(Motion.now * 2.2 - i * 0.7)
		up += 190.0 * (1.0 - Motion.pop(_came - 0.03 * i, 0.7))
		Ui.sign_text(self, Vector2(x, at.y - up * Motion.amount()), NAME[i], size)


## Somebody of the game looks out over the edge of a button, as far as `k`.
func _draw_peek(kind: String, r: Rect2, k: float) -> void:
	if Sprites.pixel(kind) == null or k < 0.02 or not Motion.full():
		return
	if not _heads.has(kind): # his picture has room round him
		_heads[kind] = Rect2((Sprites.pixel(kind) as CanvasTexture).diffuse_texture.get_image().get_used_rect())
	var cut: Rect2 = _heads[kind]
	cut.size.y = minf(cut.size.y, r.size.y / Ui.P) # what is lower would show under the button
	var at := Vector2(r.end.x - 40.0 - cut.size.x * Ui.P, r.position.y - minf(38.0, cut.size.y * Ui.P * 0.75) * k)
	draw_texture_rect_region(Sprites.pixel(kind), Rect2(Ui.snap(at), cut.size * Ui.P), cut)


# --- the fight ---

func _fight(dt: float) -> void:
	if _rich != null:
		_rich.advance(dt, _wide)
		return
	_time += dt
	_fx.advance(dt)
	_spawn -= dt
	if _spawn <= 0.0 and _foes.size() < HORDE:
		_spawn = _rng.randf_range(0.1, 0.3)
		_ids += 1
		_foes.append({"id": _ids, "pos": Vector2(_wide + 0.6, _rng.randf_range(1.5, 3.5)), "row": _rng.randf_range(0.6, ROWS - 0.5),
			"hp": 2, "stop": FRONT + _rng.randf_range(-0.3, 1.0) + floorf(_foes.size() / 7.0) * 0.8})
	for f: Dictionary in _foes:
		if f.pos.x > f.stop:
			f.pos.x -= 1.5 * dt
		if f.pos.x < _wide - 4.0:
			f.pos.y = move_toward(f.pos.y, f.row, 0.7 * dt)
	for u: Dictionary in _squad:
		u.hit += dt
		if u.rate <= 0.0:
			continue
		u.cool -= dt
		if u.cool <= 0.0:
			_strike(u)
	for s: Dictionary in _shots:
		s.t += dt
		if s.t >= s.life:
			_land(s)
	_shots = _shots.filter(func(s: Dictionary) -> bool: return s.t < s.life)
	_foes = _foes.filter(func(f: Dictionary) -> bool: return f.hp > 0)


func _strike(u: Dictionary) -> void:
	var melee: bool = u.kind in ["guard", "berserker", "mammoth"]
	var near := _foes.filter(func(f: Dictionary) -> bool:
		return f.pos.distance_to(u.pos) < REACH if melee else f.pos.x < FRONT + 3.5)
	if near.is_empty():
		u.cool = 0.2
		return
	u.cool = u.rate * _rng.randf_range(0.85, 1.15)
	u.hit = 0.0
	var foe: Dictionary = near[_rng.randi() % near.size()]
	if melee:
		_hurt(foe, u.pos)
		return
	var a := _aim(u)
	_fx.muzzle(a - Vector2(10, 0), 0.0, Ui.COL.get(u.kind, Fx.FLAME), u.kind == "howitzer")
	_shots.append({"kind": u.kind, "a": a, "b": foe.pos * TILE, "t": 0.0, "life": a.distance_to(foe.pos * TILE) / (420.0 if BLAST.has(u.kind) else 700.0), "foe": foe})


## Where a unit's shots leave it, in board units.
func _aim(u: Dictionary) -> Vector2:
	return u.pos * TILE + Vector2(Sprites.dims(u.kind, TILE).x * 0.4, -_lift(u.kind))


func _land(s: Dictionary) -> void:
	if not BLAST.has(s.kind):
		_hurt(s.foe, s.a / TILE)
		return
	_fx.explode(s.b, BLAST[s.kind] * TILE * 0.7)
	for f: Dictionary in _foes:
		if f.pos.distance_to(s.b / TILE) < BLAST[s.kind]:
			f.hp = 1
			_hurt(f, s.b / TILE)


func _hurt(f: Dictionary, from: Vector2) -> void:
	if f.hp <= 0:
		return
	f.hp -= 1
	_fx.impact(f.pos * TILE, (f.pos - from).angle(), Ui.COL.basic)
	if f.hp <= 0:
		_fx.shatter(f.pos * TILE, Ui.COL.basic, TILE * 0.35)


func _lift(kind: String) -> float:
	return (10.5 + 0.5 * sin(_time * 0.8 * PI)) * Pix.T if kind in FLYERS else 0.0


func _draw_scene() -> void:
	if _rich != null:
		_rich.draw(_scene, _wide, _floor_y() / _zoom)
		return
	var rock := Ui.BG.darkened(0.35)
	var floor := Ui.TRACK
	var room := floor.lightened(0.05)
	var up := screen.size.y / _zoom
	_scene.draw_rect(Rect2(-TILE, -up, (_wide + 2.0) * TILE, up * 2.0), rock)
	var specks := RandomNumberGenerator.new()
	specks.seed = 3
	for i in 90:
		var p := Vector2(specks.randi_range(0, int(_wide * 16.0)), specks.randi_range(int(-up / Pix.T), 0)) * Pix.T
		_scene.draw_rect(Rect2(p, Vector2(specks.randi_range(1, 3), 1) * Pix.T), rock.lightened(0.05))
	# The room, then the hall the zombies come through.
	var side := floorf(_wide) - 3.0
	var t := Pix.T
	for part: Array in [[Rect2(side, 1, 6, 3), floor], [Rect2(-1, 0, side + 1, ROWS), room]]:
		var r := Rect2(part[0].position * TILE, part[0].size * TILE)
		_scene.draw_rect(Rect2(r.position + Vector2(0, 2 * t), r.size).grow(t), Color(0, 0, 0, 0.3))
		_scene.draw_rect(r.grow(t), Ui.LINE)
	for part: Array in [[Rect2i(int(side), 1, 6, 3), floor], [Rect2i(-1, 0, int(side) + 1, ROWS), room]]:
		var cells: Rect2i = part[0]
		for y in range(cells.position.y, cells.end.y):
			for x in range(cells.position.x, cells.end.x):
				var shade: float = 0.0 if (x + y) % 2 == 0 else 0.03
				_scene.draw_rect(Rect2(Vector2(x, y) * TILE, Vector2.ONE * TILE), part[1].lightened(shade))
		# Rock above a floor shows its face.
		_scene.draw_rect(Rect2(cells.position.x * TILE - t, cells.position.y * TILE - t, cells.size.x * TILE + 2 * t, 4 * t), rock.darkened(0.25))
	_fx.draw_ground(_scene)
	var bodies: Array = []
	for u: Dictionary in _squad:
		bodies.append([u.pos.y + (9.0 if u.kind in FLYERS else 0.0), u, u.kind])
	for f: Dictionary in _foes:
		bodies.append([f.pos.y, f, "basic"])
	bodies.sort_custom(func(a: Array, b: Array) -> bool: return a[0] < b[0])
	for b: Array in bodies:
		var d := Sprites.dims(b[2], TILE)
		var feet: Vector2 = b[1].pos * TILE + Vector2(0, d.y * 0.5 - 2 * t)
		Pix.oval(_scene, feet, d.x * (0.28 if b[2] in FLYERS else 0.36), 2 * t, Color(0, 0, 0, 0.3))
	for b: Array in bodies:
		var at := Pix.snap(b[1].pos * TILE - Vector2(0, _lift(b[2])))
		var foe: bool = b[2] == "basic"
		var frame := 0
		if foe:
			frame = 1 if b[1].pos.x > b[1].stop and int(_time * 6.0 + b[1].id * 0.37) % 2 == 0 else 0
		elif b[1].hit < 0.22:
			frame = Sprites.ATK
		elif b[1].rate > 0.0 and b[1].cool < 0.18:
			frame = Sprites.WIND
		Sprites.draw(_scene, b[2], frame, at, TILE, PI if foe else 0.0, Transform2D.IDENTITY)
	for s: Dictionary in _shots:
		var k: float = s.t / s.life
		var p: Vector2 = s.a.lerp(s.b, k)
		if BLAST.has(s.kind):
			p.y -= sin(k * PI) * (TILE * 0.9 if s.kind != "dragon" else 0.0)
			Pix.dot(_scene, p, 4, Fx.EMBER if s.kind == "dragon" else Color("1b1626"))
			Pix.dot(_scene, p, 2, Fx.HOT if s.kind == "dragon" else Color("aab6c6"))
		else:
			var dir: Vector2 = (s.b - s.a).normalized()
			Pix.line(_scene, p - dir * 7 * t, p, Color("d9a05a"))
			Pix.dot(_scene, p, 2, Color("f4f0e8"))
	_fx.draw_over(_scene)
