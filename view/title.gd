extends Node2D
## The title page: the game's name and its buttons over one of the arenas, where the giants of two packs fight (view/title_fight.gd). Which two and
## where is another one every time. The fight is only for show and runs no sim.

const Ui := preload("res://view/ui.gd")
const Pix := preload("res://view/pix.gd")
const Sprites := preload("res://view/sprites.gd")
const SettingsMenu := preload("res://view/settings_menu.gd")
const Fight := preload("res://view/title_fight.gd")
const Ambience := preload("res://view/ambience.gd")
const Arena := preload("res://view/arena.gd")
const Rich := preload("res://view/rich.gd")
const Motion := preload("res://view/motion.gd")
const Hand := preload("res://view/hand.gd")
const Web := preload("res://view/web.gd")
const Sound := preload("res://view/sound.gd")

signal chose(action: String) # "start", "versus" or "quit"

const TILE := 48.0
const ROWS := 5 # of the land that are seen, in tiles
const LAND := Vector2i(42, 27) # tiles of an arena and what is painted round it (data/missions/maps/arena.json)
const PAD := 16
const BACK := 2.6 # the row of the land that is the farthest back of the stage
const NAME := "Pixel Bonk"
## The buttons: what they say, what they do, their colour (none: the main one's) and who looks out from behind them.
const ROWS_OF := [["Start", "start", Color.TRANSPARENT, "guard"], ["Versus", "versus", Color.TRANSPARENT, "thornblade"], ["Settings", "settings", Color.TRANSPARENT, "medic"], ["Quit", "quit", Color.TRANSPARENT, "wolf"]]
const AWAY := 90.0 # HUD units the page moves aside for the settings
const SWAY := 7.0 # and with the pointer, at most

var screen := Rect2()
var way := 1.0 # the side it comes from: 1 right, -1 left
var _since := Motion.now
var _came := 0.0 # seconds since it did
var _hits: Array = []
var settings := SettingsMenu.new()
var _hover := Vector2.INF
var _scene: Node2D
var _zoom := 1.0
var _wide := 20.0 # the window's width in tiles
var _heads := {} # kind -> the part of its picture that is not empty
var _fight: Fight
var _land := Ambience.new()
var _from := Vector2.ZERO # where it puts itself


func _ready() -> void:
	var packs := Fight.CAST.keys()
	packs.shuffle()
	_fight = Fight.new(packs[0], packs[1])
	_scene = Node2D.new()
	_scene.show_behind_parent = true
	_scene.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	_scene.draw.connect(_draw_scene)
	add_child(_scene)
	var land: String = Arena.ALL.pick_random()
	_land.open(land, LAND, PAD)
	Rich.land = Arena.DUST[land]
	_from = _land.position
	_scene.add_child(_land)
	_layout()
	# The page opens on a fight already under way.
	for i in 120:
		_fight.advance(1.0 / 30.0, _wide)


func _process(delta: float) -> void:
	Motion.frame(delta)
	Hand.frame(delta)
	_came = Motion.now - _since
	_layout()
	_fight.advance(minf(delta, 0.1), _wide)
	_land.advance(minf(delta, 0.1), Vector2(LAND.x / 2.0, 0.0) * TILE, _fight.shake)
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
	_land.position = _from - Vector2(LAND.x / 2.0, BACK) * TILE
	_scene.position = Ui.snap(Vector2(whole.get_center().x, _floor_y()) - _sway() * 1.6 - Vector2(_aside() * 0.5, 0))
	Pix.step = 1.0 / (_zoom * stretch)


## The back of the stage, in HUD units.
func _floor_y() -> float:
	return screen.end.y - (ROWS + 0.35) * TILE * _zoom


## The modes take the whole width, the others stand side by side.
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


## The middle of the name's capitals: name and buttons sit together above the stage.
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
			Sound.tap(action)
			if not settings.act(action) and action in ["start", "versus", "quit"]:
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
		Ui.text(self, Vector2(screen.position.x + 12, screen.end.y - 14), Web.build(), Ui.BODY, Ui.MUTED, HORIZONTAL_ALIGNMENT_LEFT)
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


func _draw_scene() -> void:
	_fight.draw(_scene)
