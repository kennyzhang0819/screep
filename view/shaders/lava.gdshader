shader_type canvas_item;
// The lava beside the shelf of basalt, wherever the picture is left open: a dark crust that creeps along, with dull seams
// that glow and fade (docs/missions/maps.md). In art pixels of the picture; `lava_map` is written by tools/maps/arena_inferno.py.

uniform sampler2D lava_map : filter_linear, repeat_disable;
uniform sampler2D noise : filter_linear, repeat_enable;
uniform float t; // seconds, in steps
uniform vec4 land; // the floor: its upper left and lower right corner
uniform vec3 dark; // what the light fades to
uniform vec3 lava[6]; // from the cold crust to the hottest seam

void fragment() {
	vec2 size = 1.0 / TEXTURE_PIXEL_SIZE;
	vec2 p = floor(UV * size);
	vec4 col = textureLod(TEXTURE, UV, 0.0);
	float bank = (textureLod(lava_map, (p + 0.5) / size, 0.0).r * 255.0 - 128.0) / 4.0;
	if (col.a < 0.5 || bank > -9.0) {
		// It breathes, one stretch of it after another.
		float slow = textureLod(noise, p / 2600.0, 0.0).g;
		float breath = 0.5 + 0.5 * sin(t * 0.45 + slow * 12.0);
		if (col.a < 0.5) {
			// The heat over it: a row now and then stands an art pixel aside.
			vec2 q = p + vec2(floor(sin(p.y * 0.55 + t * 2.6) * 0.62 + 0.5), 0.0);
			vec2 creeps = vec2(0.3, 1.0) * t;
			vec2 on = q - floor(creeps * 1.3); // what swims on it goes along
			float grain = textureLod(noise, (on + 0.5) / 256.0, 0.0).b - 0.5;
			float floe = textureLod(noise, on * vec2(0.7, 1.0) / 130.0, 0.0).r;
			float a = textureLod(noise, (q * vec2(0.8, 1.0) - creeps * 1.6) / 560.0, 0.0).r;
			float b = textureLod(noise, (q * vec2(0.8, 1.0) - creeps * 1.1 + 90.0) / 480.0, 0.0).g;
			float seam = abs(a - b) + grain * 0.035; // the crust is torn where two hills of the noise are as high
			float heat = 3.6 - seam * 26.0 + breath * 0.9;
			heat -= smoothstep(0.5, 0.62, floe) * 1.5; // floes of crust
			heat += smoothstep(5.0, 0.0, bank) * 0.8; // it is torn along its banks
			float tone = clamp(floor(heat + 0.5), 0.0, 5.0);
			if (tone < 1.0 && grain > 0.12) {
				tone = 1.0;
			}
			vec3 c = lava[int(tone)];
			float out_ = length(max(max(land.xy - p, p - land.zw), 0.0));
			float light = floor(clamp(1.05 - out_ / 420.0, 0.6, 1.0) * 20.0 + 0.5) / 20.0;
			col = vec4(dark + (c - dark) * light, 1.0);
		} else {
			// Its light on the rock beside it.
			float near = floor(clamp((bank + 9.0) / 9.0, 0.0, 1.0) * (0.6 + 0.4 * breath) * 4.0 + 0.5) / 4.0;
			col.rgb += lava[3] * near * 0.3;
		}
	}
	COLOR = col;
}
