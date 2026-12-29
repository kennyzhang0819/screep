shader_type canvas_item;
// Trees, bushes and stones round an arena, one mesh. In a gust their rows of art pixels go aside, the upper ones farther.
// CUSTOM0 is where a thing stands and how many art pixels its top may go; COLOR its light, height and turn.

uniform sampler2D noise : filter_linear, repeat_enable;
uniform float t; // seconds, in steps
uniform float shiver; // 0 to 1, after a heavy blow
uniform vec4 land; // the floor: its upper left and lower right corner
uniform vec3 dark; // what the light fades to

varying vec2 at;
varying flat vec4 thing; // foot, height, how far its top goes now, how hard it blows
varying flat vec2 more; // light, turn

float hash(vec2 p) {
	vec3 q = fract(vec3(p.xyx) * 0.1031);
	q += dot(q, q.yzx + 33.33);
	return fract((q.x + q.y) * q.z);
}

void vertex() {
	vec2 foot = CUSTOM0.xy;
	float sway = CUSTOM0.z;
	float turn = COLOR.b * 6.2832;
	at = VERTEX;
	// A gust is a hill of the noise that travels over the land.
	float wind = smoothstep(0.62, 0.9, textureLod(noise, foot / 1700.0 - vec2(t * 0.022, t * 0.004), 0.0).g);
	float away = length(max(max(land.xy - foot, foot - land.zw), 0.0));
	float shakes = shiver * smoothstep(90.0, 30.0, away) * sin(t * 40.0 + turn);
	float goes = sway * (wind * (0.72 + 0.28 * sin(t * 3.4 + turn)) + 0.3 * sin(t * 0.9 + turn) * (0.4 + wind)) + shakes * sway * 0.6;
	thing = vec4(foot.y, COLOR.g * 255.0, goes, sway > 0.0 ? wind : 0.0);
	more = vec2(COLOR.r, turn);
}

void fragment() {
	vec2 p = floor(UV / TEXTURE_PIXEL_SIZE);
	float up = clamp((thing.x - floor(at.y)) / thing.y, 0.0, 1.0);
	float aside = floor(thing.z * pow(up, 1.4) + 0.5);
	// A few clumps of leaves flutter as well.
	if (up > 0.25 && hash(floor(p / 3.0) + floor(t * 5.0) * 7.0 + more.y) < thing.w * 0.16) {
		aside += 1.0;
	}
	p.x -= aside;
	vec4 c = textureLod(TEXTURE, (p + 0.5) * TEXTURE_PIXEL_SIZE, 0.0);
	COLOR = vec4(dark + (c.rgb - dark) * more.x, c.a);
}
