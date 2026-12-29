shader_type canvas_item;
// The sea of clouds that the land goes under all round an arena: a low bank, and higher clouds over it that go by a little
// slower than the land when the view moves. Hard edges in art pixels, frayed, never a gradient. Beyond `shut` all is covered.

uniform sampler2D noise : filter_linear, repeat_enable;
uniform float t; // seconds, in steps
uniform vec2 look; // the middle of what is seen, from that of the arena, in whole art pixels
uniform vec4 land; // the floor: its upper left and lower right corner
uniform vec2 low = vec2(92.0, 205.0); // art pixels from the floor where the low bank begins, and where it is shut
uniform vec2 high = vec2(140.0, 280.0); // and the clouds over it, which leave gaps
uniform vec2 wind = vec2(3.0, 0.5); // art pixels a second
uniform vec3 fog[6]; // the low bank's three tones, dark to light, and the clouds' three

varying vec2 at;

float bank(vec2 p, vec2 drift, float wide) {
	vec2 a = (p * vec2(0.62, 1.0) + drift) / wide;
	return textureLod(noise, a, 0.0).r * 0.72 + textureLod(noise, a * 2.7 + drift / wide * 0.7, 0.0).g * 0.28;
}

void vertex() {
	at = VERTEX;
}

void fragment() {
	vec2 p = floor(at);
	float out_ = length(max(max(land.xy - p, p - land.zw), 0.0));
	COLOR = vec4(0.0);
	if (out_ > low.x) {
		float fray = (textureLod(noise, (p + 0.5) / 256.0, 0.0).b - 0.5) * 0.07;
		vec2 light = vec2(5.0, 9.0);
		vec2 drift = -floor(wind * t);
		float n = bank(p, drift, 620.0);
		float c = n + (out_ - low.x) / (low.y - low.x) - 1.0 + fray;
		if (c > 0.0) {
			float lit = (n - bank(p - light, drift, 620.0)) * 5.0;
			float tone = n * 1.6 + lit + fray * 2.0 + min(c, 0.25);
			COLOR = vec4(tone > 1.35 ? fog[2] : tone > 0.75 ? fog[1] : fog[0], 1.0);
		}
		vec2 q = p - floor(look * 0.18);
		vec2 fast = -floor(wind * t * 1.7) + 311.0;
		n = bank(q, fast, 900.0);
		c = n + min((out_ - high.x) / (high.y - high.x), 1.0) * 0.62 - 1.0 + fray;
		if (c > 0.0) {
			float lit = (n - bank(q - light, fast, 900.0)) * 7.0;
			float tone = c * 2.2 + lit + fray * 2.0;
			COLOR = vec4(tone > 0.75 ? fog[5] : tone > 0.3 ? fog[4] : fog[3], 1.0);
		}
	}
}
