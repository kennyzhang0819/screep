extends Node2D
## The fog over a mission's board: ground nobody of ours looks at is dim, ground nobody has ever seen dimmer still, and
## zombies in it are not drawn. A picture with one dot for every cell, laid over the board in flat steps of whole art
## pixels and over the small map as it is. Only the view knows of it: troops shoot at whatever they reach.

const EVERY := 0.2 # seconds between two looks at who sees what
const UNSEEN := 0.58 # how dark ground is that was never seen
const LEFT := 0.28 # and ground that was
const DARK := Color("0b0a10")
const TROOP := 8.5 # tiles a troop sees
const FLYER := 10.5
const HOUSE := 7.0
const CORE := 13.0

const CODE := """
shader_type canvas_item;
render_mode blend_mix;
uniform sampler2D was : filter_linear, repeat_disable;
uniform sampler2D now : filter_linear, repeat_disable;
uniform float k = 1.0;
uniform vec2 size = vec2(1.0);
uniform vec4 col : source_color = vec4(0.0, 0.0, 0.0, 1.0);
varying vec2 at;
void vertex() { at = VERTEX; }
void fragment() {
	vec2 q = (floor(at / 3.0) * 3.0 + 1.5) / size;
	float a = mix(texture(was, q).a, texture(now, q).a, k);
	COLOR = vec4(col.rgb, floor(a * 12.0 + 0.5) / 12.0);
}
"""

var picture: ImageTexture # as it is now, for the small map
var _size := Vector2i.ZERO
var _seen := PackedByteArray()
var _known := PackedByteArray()
var _bytes := PackedByteArray()
var _t := 0.0
var _view := Rect2()
var _sheet := ShaderMaterial.new()


func _init() -> void:
	var s := Shader.new()
	s.code = CODE
	_sheet.shader = s
	material = _sheet
	_sheet.set_shader_parameter("col", DARK)


func open(sim: RefCounted, tile: float) -> void:
	_size = sim.size
	_known.resize(_size.x * _size.y)
	_known.fill(0)
	_bytes.resize(_known.size() * 4)
	for i in _known.size():
		_bytes[i * 4] = DARK.r8
		_bytes[i * 4 + 1] = DARK.g8
		_bytes[i * 4 + 2] = DARK.b8
	_sheet.set_shader_parameter("size", Vector2(_size) * tile)
	_look(sim)
	_sheet.set_shader_parameter("was", picture)


## Whether somebody of ours sees this spot (tiles).
func sees(at: Vector2) -> bool:
	var c := Vector2i(at.floor())
	return c.x >= 0 and c.y >= 0 and c.x < _size.x and c.y < _size.y and _seen[c.x + c.y * _size.x] == 1


func show_fog(sim: RefCounted, view: Rect2, dt: float) -> void:
	_t += dt
	if _t >= EVERY:
		_sheet.set_shader_parameter("was", picture)
		_look(sim)
	_sheet.set_shader_parameter("k", clampf(_t / EVERY, 0.0, 1.0))
	_view = view
	queue_redraw()


## Everybody who sees something: [where, how far].
static func eyes(sim: RefCounted) -> Array:
	var out: Array = []
	for l: Array in sim.lights():
		out.append([l[0], l[1] + 1.0])
	for t: Dictionary in sim.turrets:
		if t.get("of", "") != "":
			out.append([t.pos, CORE if t.of == "core" else HOUSE])
	for u: Dictionary in sim.units:
		out.append([u.pos, FLYER if u.air else TROOP])
	for b: Dictionary in sim.bonuses:
		if b.state == "open": # one is shown what one is sent for
			out.append([sim._spot(b.at), 4.0])
	return out


func _look(sim: RefCounted) -> void:
	_t = 0.0
	_seen.resize(_known.size())
	_seen.fill(0)
	var done := {} # those who stand close together see the same
	for e: Array in eyes(sim):
		var mid := Vector2i((e[0] as Vector2).floor())
		var r: float = e[1]
		var key := Vector3i(mid.x >> 1, mid.y >> 1, int(r))
		if done.has(key):
			continue
		done[key] = true
		for y in range(maxi(0, mid.y - int(r)), mini(_size.y, mid.y + int(r) + 1)):
			var w := int(sqrt(maxf(0.0, r * r - (y - mid.y) * (y - mid.y))))
			for i in range(maxi(0, mid.x - w) + y * _size.x, mini(_size.x, mid.x + w + 1) + y * _size.x):
				_seen[i] = 1
	for i in _seen.size():
		if _seen[i] == 1:
			_known[i] = 1
		_bytes[i * 4 + 3] = 0 if _seen[i] == 1 else int(LEFT * 255.0) if _known[i] == 1 else int(UNSEEN * 255.0)
	picture = ImageTexture.create_from_image(Image.create_from_data(_size.x, _size.y, false, Image.FORMAT_RGBA8, _bytes))
	_sheet.set_shader_parameter("now", picture)


func _draw() -> void:
	draw_rect(_view, Color.WHITE)
