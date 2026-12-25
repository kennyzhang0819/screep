extends Node2D
## What moves in a mission's land: light on the river and the falls, drawn on the ground, and the glow of the Wound's
## veins, drawn over the dark. A mask as big as the land's picture says what is where (tools/maps/terrain.py).

const T := 3.0 # board units per art pixel

const CODE := """
shader_type canvas_item;
render_mode blend_mix;
uniform float time = 0.0;
uniform float dark = 0.0;
uniform bool over = false;
uniform vec3 lamp = vec3(0.0); // where the Lantern shines the ground needs no glow of its own, and troops stand on it
varying vec2 at;
float hash(vec2 p) { return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453); }
void vertex() { at = VERTEX; }
void fragment() {
	int kind = int(texture(TEXTURE, UV).r * 255.0 / 60.0 + 0.5);
	vec2 q = floor(at / 3.0);
	COLOR = vec4(0.0);
	if (!over && kind == 1) {
		q.y -= floor(time * 5.0);
		float row = floor(q.y / 4.0);
		q.x += floor(hash(vec2(row, 3.0)) * 40.0);
		vec2 cell = vec2(floor(q.x / 22.0), row);
		float h = hash(cell);
		float x = mod(q.x, 22.0) - h * 9.0;
		float on = step(0.86, sin(time * (0.8 + h) + h * 40.0));
		if (mod(q.y, 4.0) < 1.0 && x > 0.0 && x < 4.0 + h * 8.0) COLOR = vec4(0.62, 0.86, 0.76, 0.5 * on);
	} else if (!over && kind == 2) {
		float col = floor(q.x / 2.0);
		float y = q.y - floor(time * 46.0 * (0.8 + 0.4 * hash(vec2(col, 1.0))));
		float h = hash(vec2(col, floor(y / 11.0)));
		COLOR = vec4(0.72, 0.93, 0.86, h > 0.78 ? 0.55 : h > 0.6 ? 0.25 : 0.0);
	} else if (over && kind == 3 && distance(at, lamp.xy) > lamp.z) {
		float beat = 0.5 + 0.5 * sin(time * 1.7 - length(q) * 0.03);
		COLOR = vec4(0.74, 0.45, 1.0, dark * (0.35 + 0.45 * floor(beat * 3.0) / 3.0));
	}
}
"""

var _sheet := ShaderMaterial.new()
var _box := Rect2()
var _what: Texture2D


func _init(over := false) -> void:
	var s := Shader.new()
	s.code = CODE
	_sheet.shader = s
	_sheet.set_shader_parameter("over", over)
	material = _sheet


## `box` is where the land's picture lies, in board units.
func open(what: Texture2D, box: Rect2) -> void:
	_what = what
	_box = box
	queue_redraw()


func show_at(time: float, dark := 0.0, lamp := Vector3.ZERO) -> void:
	_sheet.set_shader_parameter("time", time)
	_sheet.set_shader_parameter("dark", dark)
	_sheet.set_shader_parameter("lamp", lamp)


func _draw() -> void:
	if _what != null:
		draw_texture_rect(_what, _box, false)
