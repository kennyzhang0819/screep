shader_type canvas_item;
// The sea round the beach, wherever the picture is left open, and the waves that run up its sand (docs/missions/maps.md).
// All is in art pixels of the picture; `sea_map` is written by tools/maps/arena_strand.py.

uniform sampler2D sea_map : filter_linear, repeat_disable;
uniform sampler2D noise : filter_linear, repeat_enable;
uniform float t; // seconds, in steps
uniform vec4 land; // the floor: its upper left and lower right corner
uniform vec3 dark; // what the light fades to
uniform vec3 sea[7]; // from the deep to the shallows
uniform vec3 foam[3];

const float PERIOD = 9.0; // seconds from one wave to the next
const float COMES = 0.4; // the part of it until one reaches the sand
const float TOP = 0.56; // and until it is as far up as it gets
const float FAR = 58.0; // art pixels out where a wave is first seen
const float LOW = 1.5; // where the water draws back to

float hash(vec2 p) {
	vec3 q = fract(vec3(p.xyx) * 0.1031);
	q += dot(q, q.yzx + 33.33);
	return fract((q.x + q.y) * q.z);
}

// How far up the sand wave `n` comes.
float reach(float n) {
	return 7.0 + 9.0 * hash(vec2(n, 7.0));
}

void fragment() {
	vec2 size = 1.0 / TEXTURE_PIXEL_SIZE;
	vec2 p = floor(UV * size);
	vec4 col = textureLod(TEXTURE, UV, 0.0);
	vec2 half_at = (p + 0.5) / size * vec2(0.5, 1.0);
	vec2 near = textureLod(sea_map, half_at, 0.0).rg * 255.0;
	float shore = near.r - 32.0;
	if (shore > -19.0 && (col.a < 0.5 || shore < 6.0)) {
		vec2 wide = textureLod(sea_map, half_at + vec2(0.5, 0.0), 0.0).rg * 255.0;
		float lace = textureLod(noise, (p + vec2(0.0, 0.5)) / 256.0, 0.0).b;
		float slow = textureLod(noise, p / 3100.0, 0.0).g;
		// Waves do not come in all along the shore at once.
		float turn = t / PERIOD + slow * 1.7;
		float n = floor(turn);
		float k = turn - n;
		float top = reach(n);
		float level = k < COMES ? LOW : k < TOP ? mix(LOW, -top, 1.0 - pow(1.0 - (k - COMES) / (TOP - COMES), 2.0)) : mix(-top, LOW, smoothstep(TOP, 1.0, k));
		float in_ = shore - level;
		vec3 c;
		if (in_ < 0.0) {
			// Sand that was under water dries from above, slowly.
			float dries = -reach(n - 1.0) * (1.0 - smoothstep(0.0, 1.0, (k + 1.0 - TOP) / 1.35));
			if (k >= TOP) {
				dries = min(dries, -top * (1.0 - smoothstep(0.0, 1.0, (k - TOP) / 1.35)));
			}
			c = col.rgb;
			float edge = shore + (lace - 0.5) * 3.0 - dries;
			if (edge > 0.0) {
				c = mix(c * 0.74, sea[1], 0.16);
			} else if (edge > -1.5) {
				c *= 0.88;
			}
			// What the wave leaves where it turned.
			if (k > TOP && abs(shore + top - 0.5) < 0.8 && lace > 0.35 + (k - TOP) * 1.3) {
				c = mix(c, foam[0], 0.55);
			}
		} else {
			float deep = (wide.r - 32.0) / 64.0;
			float tone = 4.4 - deep * 1.35 + (lace - 0.5) * 0.5;
			// The swell far out: short crests that come and go.
			float gust = textureLod(noise, (p * vec2(0.35, 1.0) + vec2(-t * 1.5, 0.0)) / 256.0, 0.0).g;
			float swell = mod(p.y + wide.g - floor(t * 2.0) , 12.5);
			float open = smoothstep(26.0, 60.0, shore);
			if (gust > 0.66 && open > 0.3) {
				tone += swell < 1.2 ? 1.0 : swell < 3.0 ? -0.6 : 0.0;
			}
			// Two waves on their way in, each a light back and a dark hollow behind it.
			float white = 0.0;
			for (int i = 0; i < 2; i++) {
				float q = (k + float(i)) / (1.0 + COMES);
				if (q < 1.0) {
					float at = mix(FAR, LOW, q);
					float off = shore - at;
					float torn = textureLod(noise, p / 420.0 + vec2(0.37 * (n - float(i)), 0.0), 0.0).r;
					if (torn > 0.3 - q * 0.3) {
						float back = 1.0 + 3.5 * q;
						if (off >= 0.0 && off < back) {
							tone += 0.9;
							if (q > 0.5 && off < 1.0 + 2.0 * (q - 0.5) && lace > 0.75 - q * 0.6) {
								white = q > 0.75 ? 2.0 : 1.0;
							}
						} else if (off >= back && off < back + 2.5) {
							tone -= 0.7;
						}
					}
				}
			}
			// The edge of the water, and the lace behind it, which thins out as it draws back.
			float comes = step(COMES, k) * (1.0 - step(TOP, k));
			float goes = k < COMES ? 1.0 : clamp((k - TOP) / (1.0 - TOP), 0.0, 1.0) * step(TOP, k);
			if (in_ < 1.0 + comes) {
				white = max(white, lace > goes * 0.55 ? 2.0 - goes : 0.0);
			} else if (in_ < 16.0 && shore < 14.0 && lace > 0.6 + in_ * 0.018 + goes * 0.3) {
				white = max(white, 1.0);
			}
			// Round the rocks.
			float rock = near.g / 8.0 + (lace - 0.5) * 2.5;
			float heave = sin(t * 0.8 + slow * 40.0);
			if (rock < 9.0) {
				tone += 0.6;
			}
			if (rock < 2.4 + heave) {
				white = 1.0;
			} else if (abs(rock - 6.0 - heave * 1.5) < 0.7 && lace > 0.4) {
				white = max(white, 0.6);
			}
			c = sea[int(clamp(floor(tone + 0.5), 0.0, 6.0))];
			if (shore < 1.0) {
				c = mix(c, col.rgb, 0.3); // the sand shows through a thin sheet of water
			}
			if (white > 1.5) {
				c = foam[1];
			} else if (white > 0.0) {
				c = mix(c, foam[0], 0.4 + 0.4 * white);
			}
			// Glitter where it is deep.
			vec2 cell = floor(p / 7.0);
			float h = hash(cell);
			if (open >= 1.0 && gust > 0.4 && p - cell * 7.0 == floor(vec2(fract(h * 71.0), fract(h * 37.0)) * 7.0) && fract(t * 0.11 + h * 9.0) < 0.05) {
				c = foam[1];
			}
		}
		if (col.a < 0.5 || shore < 6.0) {
			float out_ = length(max(max(land.xy - p, p - land.zw), 0.0));
			float light = floor(clamp(0.95 - out_ / 190.0 * 0.91, 0.36, 1.0) * 20.0 + 0.5) / 20.0;
			col = vec4(in_ < 0.0 ? c : dark + (c - dark) * light, 1.0);
		}
	}
	COLOR = col;
}
