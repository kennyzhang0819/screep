extends Node2D
## The dark over a mission's board: a sheet of night with a hole round every light, in hard steps of whole art
## pixels, dithered where one step meets the next. Drawn over the board and under the HUD.

const T := 3.0 # board units per art pixel
const MOST := 64 # lights the shader takes

const CODE := """
shader_type canvas_item;
render_mode blend_mix;
uniform float dark = 0.0;
uniform vec4 night : source_color = vec4(0.035, 0.03, 0.10, 1.0);
uniform vec4 warm : source_color = vec4(0.95, 0.52, 0.16, 1.0);
uniform int n = 0;
uniform vec3 lights[64];
uniform float flicker = 0.0;
varying vec2 at;
void vertex() { at = VERTEX; }
void fragment() {
	vec2 q = floor(at / 3.0);
	float lit = 0.0;
	for (int i = 0; i < n; i++) {
		float r = lights[i].z * (1.0 + 0.02 * sin(flicker * 2.3 + float(i) * 1.7));
		vec2 d = (q * 3.0 + 1.5 - lights[i].xy) * vec2(1.0, 1.12);
		lit = max(lit, 1.0 - length(d) / r);
	}
	float check = mod(q.x + q.y, 2.0) * 0.5 + mod(floor(q.y * 0.5) + q.x, 2.0) * 0.25;
	float s = clamp(lit * 5.0 + 0.9, 0.0, 3.0);
	float band = floor(s + check * 0.55 - 0.2);
	float shade = band >= 3.0 ? 0.0 : band >= 2.0 ? 0.34 : band >= 1.0 ? 0.62 : 0.80;
	vec3 tone = mix(night.rgb, warm.rgb, band >= 3.0 ? 1.0 : 0.0);
	COLOR = vec4(tone, band >= 3.0 ? 0.05 * dark : shade * dark);
}
"""

var dark := 0.0 # 0 by day to 1 at night
var _sheet := ShaderMaterial.new()


func _init() -> void:
	var s := Shader.new()
	s.code = CODE
	_sheet.shader = s
	material = _sheet


## `lights` are [where, how far] in tiles; `view` is the part of the board in sight, in board units.
func show_dark(k: float, lights: Array, view: Rect2, tile: float, time: float) -> void:
	dark = k
	visible = k > 0.01
	if not visible:
		return
	var list := PackedVector3Array()
	for l: Array in lights:
		if list.size() < MOST and view.grow(l[1] * tile).has_point(l[0] * tile):
			list.append(Vector3(l[0].x * tile, l[0].y * tile, l[1] * tile))
	_sheet.set_shader_parameter("n", list.size())
	list.resize(MOST)
	_sheet.set_shader_parameter("lights", list)
	_sheet.set_shader_parameter("dark", k)
	_sheet.set_shader_parameter("flicker", time)
	_view = view
	queue_redraw()


var _view := Rect2()


func _draw() -> void:
	draw_rect(_view, Color.WHITE)
