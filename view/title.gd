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

signal chose(action: String) # "rounds", "mission", "squad" (a squad defense run) or "quit"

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

var screen := Rect2()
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
	_layout()
	_fight(minf(delta, 0.1))
	queue_redraw()
	_scene.queue_redraw()


## Four screen pixels to an art pixel at 1280 by 720, and always a whole number of them.
func _layout() -> void:
	screen = get_viewport().get_visible_rect()
	var stretch := get_viewport().get_final_transform().get_scale().x
	Ui.fit(stretch)
	_zoom = maxi(1, roundi(4.0 * stretch)) / (Pix.T * stretch)
	_wide = screen.size.x / (_zoom * TILE)
	_scene.scale = Vector2.ONE * _zoom
	_scene.position = Ui.snap(Vector2(screen.position.x, _floor_y()))
	Pix.step = 1.0 / (_zoom * stretch)


## The top of the room, in HUD units.
func _floor_y() -> float:
	return screen.end.y - (ROWS + 0.35) * TILE * _zoom


## The first button takes the whole width, the others stand two to a row.
func button_rect(i: int) -> Rect2:
	if i > 0:
		return Rect2(Vector2(screen.get_center().x - 140.0 + (i - 1) % 2 * 144.0, _name_y() + 154 + (i - 1) / 2 * 58), Vector2(136, 48))
	return Rect2(Vector2(screen.get_center().x - 140.0, _name_y() + 80), Vector2(280, 64))


## The middle of the name's capitals: name and buttons sit together above the room.
func _name_y() -> float:
	return maxf(70.0, (screen.position.y + _floor_y()) / 2.0 - 109.0)


func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventMouse:
		var at: Vector2 = get_global_transform_with_canvas().affine_inverse() * event.position
		_hover = at
		if event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT:
			var action := _under(at)
			if not settings.act(action) and action in ["rounds", "mission", "squad", "quit"]:
				chose.emit(action)
		elif event is InputEventMouseMotion and event.button_mask & MOUSE_BUTTON_MASK_LEFT and _under(at).begins_with("dial:"):
			settings.act(_under(at))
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
	var at := Vector2(screen.get_center().x, _name_y())
	# White letters standing on an accent-coloured side, all inside one ink outline.
	var p := 2.0 * Ui.P
	for y in 5:
		for x: float in [-1.0, 0.0, 1.0]:
			Ui.text(self, at + Vector2(x, y - 1.0) * p, "Screep", 6.0, Ui.INK)
	for y in [2, 1]:
		Ui.text(self, at + Vector2(0, y * p), "Screep", 6.0, Ui.ACCENT)
	Ui.text(self, at, "Screep", 6.0, Color.WHITE)
	var rows := [["Play", "rounds"], ["Match", "mission"], ["Squad run", "squad"], ["Settings", "settings"], ["Quit", "quit"]]
	for i in rows.size():
		var r := button_rect(i)
		var main := i == 0
		Ui.button(self, r, rows[i][0], main, r.has_point(_hover) and not settings.open, true, Ui.HEAD if main else Ui.BODY)
		_hits.append([r, rows[i][1]])
	if settings.open:
		settings.draw(self, screen, _hover, _hits)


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
