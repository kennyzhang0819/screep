extends Node2D
## The land of a round and all that lives on it: the picture, the sea or the lava, what stands round the floor and sways, what drifts
## about, and the fog all of it goes under. Every part is put up once and moved by its shader, which is only told the time;
## nothing here is drawn anew from frame to frame. It lies under the units, and no rule knows of it. See docs/missions/maps.md.

const Rich := preload("res://view/rich.gd")
const Arena := preload("res://view/arena.gd")
const Settings := preload("res://view/settings.gd")
const T := preload("res://view/pix.gd").T
const SEA := preload("res://view/shaders/sea.gdshader")
const LAVA := preload("res://view/shaders/lava.gdshader")
const THINGS := preload("res://view/shaders/things.gdshader")
const DRIFT := preload("res://view/shaders/drift.gdshader")
const FOG := preload("res://view/shaders/fog.gdshader")

const TILE := 16 # art pixels
const PACE := 10.0 # pictures a second of what moves
const LOW := Vector2(92, 205) # art pixels from the floor where the fog begins and where it is shut
const SHUT := 216.0 # and where nothing is seen through it any more: the picture has to go on that far
const REACH := 9000.0 # art pixels it goes on round the land: more than a window ten times as wide as high shows
const WAYS := ["snow", "firefly", "leaf", "puff", "gull", "sand", "devil", "ember"] # as numbered in drift.gdshader
const SHEET := ["dot", "leaf", "puff", "gull", "sand", "devil"] # the lines of drift.png
const ROOM := 176.0 # art pixels round the floor in which snow falls
const HEAVY := 7.0 # a blow that shakes the view this much shakes the trees too
const SEA_COLS := ["0a2530", "0d313c", "124350", "1a5b66", "27777c", "3f9a94", "6cbfae"]
const FOAM := ["7fb8b0", "b9ded2", "eef9f0"]
const LAVA_COLS := ["1a1011", "2b1413", "471a14", "6e2516", "93361a", "b34a20"] # never as light as fire is

var arena := ""
var floor_box := Rect2() # in art pixels of the picture, as all here
var time := 0.0
var shiver := 0.0
var _calm := 0.0 # seconds until a blow may shake the trees again
var _shown := -1.0 # the time the shaders were told last
var _look := Vector2.INF
var _alive := true
var _moving: Array[Node2D] = [] # what is not there at all while nothing lives
var _told: Array[ShaderMaterial] = []
var _fog: ShaderMaterial


## Puts up the land of arena `id`, `size` tiles with `pad` tiles of surroundings in its picture.
func open(id: String, size: Vector2i, pad: int) -> void:
	if arena == id:
		return
	arena = id
	for c in get_children():
		remove_child(c)
		c.queue_free()
	_moving.clear()
	_told.clear()
	_shown = -1.0
	_look = Vector2.INF
	show_behind_parent = true
	scale = Vector2.ONE * T
	position = -Vector2.ONE * pad * TILE * T
	floor_box = Rect2(Vector2.ONE * (pad + 1) * TILE, Vector2(size - Vector2i(2, 2)) * TILE)
	var ground := _tex("arena_%s" % id)
	var land := _layer(_material(SEA) if id == "strand" else _material(LAVA) if id == "inferno" else null)
	land.draw.connect(func() -> void: land.draw_texture(ground, Vector2.ZERO))
	if id == "strand":
		_told[-1].set_shader_parameter("sea_map", _tex("arena_strand_sea"))
		_told[-1].set_shader_parameter("sea", _colours(SEA_COLS))
		_told[-1].set_shader_parameter("foam", _colours(FOAM))
	elif id == "inferno":
		_told[-1].set_shader_parameter("lava_map", _tex("arena_inferno_lava"))
		_told[-1].set_shader_parameter("lava", _colours(LAVA_COLS))
	var things := _things()
	var sheet := _tex("arena_%s_things" % id)
	var trees := _layer(_material(THINGS))
	trees.draw.connect(func() -> void: trees.draw_mesh(things, sheet))
	var small := _tex("drift")
	for d: Array in Arena.DRIFTS[id]:
		var mesh := _drift(d)
		var at := _layer(_material(DRIFT))
		_told[-1].set_shader_parameter("row", float(SHEET.find(d[0])))
		_told[-1].set_shader_parameter("way", WAYS.find(d[1]))
		var room := floor_box.grow(ROOM)
		_told[-1].set_shader_parameter("room", Vector4(room.position.x, room.position.y, room.size.x, room.size.y))
		at.draw.connect(func() -> void: at.draw_mesh(mesh, small))
		_moving.append(at)
	_fog = _material(FOG)
	_fog.set_shader_parameter("low", LOW)
	_fog.set_shader_parameter("wind", Arena.WIND[id])
	_fog.set_shader_parameter("fog", _colours(Arena.FOG[id]))
	var fog := _layer(_fog)
	fog.draw.connect(func() -> void:
		for r: Rect2 in _round_the_middle():
			fog.draw_rect(r, Color.WHITE))
	_live(living())


## What the fog's layer covers: whatever the window, it ends beyond it.
func covered() -> Rect2:
	return floor_box.grow(REACH)


## The same without the middle, where there is never any fog and half of the window lies: four strips. Out from a corner of the floor
## the fog begins at a slant, so what is left open is that much smaller.
func _round_the_middle() -> Array[Rect2]:
	var all := covered()
	var open := floor_box.grow(floorf(LOW.x * 0.7))
	return [Rect2(all.position, Vector2(all.size.x, open.position.y - all.position.y)), Rect2(all.position.x, open.end.y, all.size.x, all.end.y - open.end.y),
		Rect2(all.position.x, open.position.y, open.position.x - all.position.x, open.size.y), Rect2(open.end.x, open.position.y, all.end.x - open.end.x, open.size.y)]


## Whether anything moves.
static func living() -> bool:
	return Settings.on("living_maps") and Settings.get_value("motion") == "full"


## Goes on by `delta` seconds; `look` is the middle of what is seen, in board units, and `shake` how much the view shakes.
func advance(delta: float, look: Vector2, shake := 0.0) -> void:
	var yes := living()
	if yes != _alive:
		_live(yes)
	var middle := ((look - position) / T - floor_box.get_center()).round()
	if middle != _look:
		_look = middle
		_fog.set_shader_parameter("look", middle)
	if not yes:
		return
	time += delta
	_calm = maxf(0.0, _calm - delta)
	shiver = maxf(0.0, shiver - 1.6 * delta)
	if shake >= HEAVY and _calm == 0.0:
		shiver = 1.0
		_calm = 4.0
	var now := floorf(time * PACE) / PACE
	if now != _shown:
		_tell(now)


func _live(yes: bool) -> void:
	_alive = yes
	for c: Node2D in _moving:
		c.visible = yes
	if not yes:
		shiver = 0.0
	_tell(floorf(time * PACE) / PACE)


func _tell(now: float) -> void:
	_shown = now
	for m: ShaderMaterial in _told:
		m.set_shader_parameter("t", now)
		if m.shader == THINGS:
			m.set_shader_parameter("shiver", shiver)


func _layer(with: ShaderMaterial) -> Node2D:
	var out := Node2D.new()
	out.material = with
	out.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	add_child(out)
	return out


## What all shaders are told alike.
func _material(shader: Shader) -> ShaderMaterial:
	var out := ShaderMaterial.new()
	out.shader = shader
	var dark: Color = Arena.VOID[arena]
	out.set_shader_parameter("noise", _tex("noise"))
	out.set_shader_parameter("land", Vector4(floor_box.position.x, floor_box.position.y, floor_box.end.x, floor_box.end.y))
	out.set_shader_parameter("dark", Vector3(dark.r, dark.g, dark.b))
	_told.append(out)
	return out


static func _tex(name: String) -> Texture2D:
	return (Rich._load("maps/%s.png" % name) as CanvasTexture).diffuse_texture


static func _colours(list: Array) -> PackedVector3Array:
	var out := PackedVector3Array()
	for c: String in list:
		var col := Color(c)
		out.append(Vector3(col.r, col.g, col.b))
	return out


## What stands round the floor, the farthest north first.
func _things() -> ArrayMesh:
	var plan: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(Rich.DIR + "maps/arena_%s_things.json" % arena))
	var size := _tex("arena_%s_things" % arena).get_size()
	var quads := Quads.new()
	for i: int in plan.things.size():
		var x: Array = plan.things[i]
		var card: Array = plan.cards[x[0]]
		var cut := Rect2(card[0], card[1], card[2], card[3])
		var at := Rect2(Vector2(x[1] - card[4], x[2] - card[5]), cut.size)
		var look := Color(x[3] / 100.0, card[5] / 255.0, absi(hash(i * 7919 + 13)) % 256 / 255.0)
		quads.add(at, Rect2(cut.position / size, cut.size / size), look, [Color(x[1], x[2], x[4] / 10.0, 0)])
	return quads.mesh()


## Things of one kind that drift about, spread over where they belong.
func _drift(d: Array) -> ArrayMesh:
	var quads := Quads.new()
	var dice := RandomNumberGenerator.new()
	dice.seed = 11
	for i: int in d[2]:
		var home := _home(d[1], dice)
		var h := dice.randf()
		quads.add(Rect2(home, Vector2.ONE), Rect2(0, 0, 1, 1), Color(d[3][i % d[3].size()] as String), range(4).map(func(k: int) -> Color: return Color(home.x, home.y, h, k)))
	return quads.mesh()


## Where one of them belongs: snow anywhere, all else beside the floor.
func _home(way: String, dice: RandomNumberGenerator) -> Vector2:
	var out := floor_box.grow(ROOM)
	if way == "snow":
		return out.position + Vector2(dice.randf(), dice.randf()) * out.size
	var near := {"firefly": [8.0, 70.0], "leaf": [4.0, 26.0], "puff": [40.0, 80.0]}
	if way == "ember": # over the lava, which is at the sides
		out = out.grow(-ROOM)
		var aside := dice.randf_range(44.0, 120.0)
		return Vector2(out.position.x - aside if dice.randf() < 0.5 else out.end.x + aside, dice.randf_range(out.position.y - 60.0, out.end.y + 80.0))
	var far: Array = near.get(way, [30.0, 120.0])
	out = floor_box.grow(dice.randf_range(far[0], far[1]))
	var along := dice.randf() * 2.0 * (out.size.x + out.size.y)
	if along < 2.0 * out.size.x:
		return out.position + Vector2(fmod(along, out.size.x), 0.0 if along < out.size.x else out.size.y)
	along -= 2.0 * out.size.x
	return out.position + Vector2(0.0 if along < out.size.y else out.size.x, fmod(along, out.size.y))


class Quads:
	var points := PackedVector2Array()
	var cuts := PackedVector2Array()
	var colours := PackedColorArray()
	var own := PackedFloat32Array()
	var order := PackedInt32Array()

	## `more` is what the shader gets besides, for the whole quad or for each corner: upper left, upper right, lower left, lower right.
	func add(at: Rect2, cut: Rect2, colour: Color, more: Array) -> void:
		var n := points.size()
		for k in 4:
			var side := Vector2(k % 2, k / 2)
			points.append(at.position + side * at.size)
			cuts.append(cut.position + side * cut.size)
			colours.append(colour)
			var m: Color = more[k % more.size()]
			own.append_array([m.r, m.g, m.b, m.a])
		order.append_array([n, n + 1, n + 2, n + 1, n + 3, n + 2])

	func mesh() -> ArrayMesh:
		var lists := []
		lists.resize(Mesh.ARRAY_MAX)
		lists[Mesh.ARRAY_VERTEX] = points
		lists[Mesh.ARRAY_TEX_UV] = cuts
		lists[Mesh.ARRAY_COLOR] = colours
		lists[Mesh.ARRAY_CUSTOM0] = own
		lists[Mesh.ARRAY_INDEX] = order
		var out := ArrayMesh.new()
		out.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, lists, [], {}, Mesh.ARRAY_CUSTOM_RGBA_FLOAT << Mesh.ARRAY_FORMAT_CUSTOM0_SHIFT)
		return out
