shader_type canvas_item;
// What drifts round an arena, one mesh that never changes: every quad finds its own place from the time.
// CUSTOM0 is where it belongs and a chance of its own (z), and which corner of the quad this is (w). COLOR is its colour.

uniform sampler2D noise : filter_linear, repeat_enable;
uniform float t; // seconds, in steps
uniform vec4 land; // the floor: its upper left and lower right corner
uniform vec4 room; // what falls as snow goes round and round in here
uniform float row; // of the sheet: a line of it for each kind of thing
uniform int way; // how they move: see WAYS in view/ambience.gd
uniform vec2 cell = vec2(24.0, 16.0);

float hash(float n) {
	return fract(sin(n * 12.9898) * 43758.5453);
}

void vertex() {
	vec2 home = CUSTOM0.xy;
	float h = CUSTOM0.z;
	int corner = int(CUSTOM0.w + 0.5);
	vec2 side = vec2(float(corner % 2), float(corner / 2));
	vec2 p = home;
	float frame = 0.0;
	float shown = 1.0;
	if (way == 0) { // snow: down and a little aside
		float fast = 0.7 + h * 0.6;
		p += vec2(5.0, 13.0) * fast * t + vec2(sin(t * 0.8 * fast + h * 40.0) * 5.0, 0.0);
		p = room.xy + mod(p - room.xy, room.zw);
		bool over = all(greaterThan(p, land.xy)) && all(lessThan(p, land.zw));
		shown = over ? 0.35 : 0.8;
	} else if (way == 1) { // a firefly: about its place, and dark most of the time
		p += vec2(sin(t * 0.31 + h * 50.0) * 16.0 + sin(t * 0.83 + h * 9.0) * 5.0, cos(t * 0.27 + h * 70.0) * 9.0);
		float beat = fract(t * 0.13 + h * 7.0);
		shown = beat < 0.05 || beat > 0.3 && beat < 0.35 ? 0.45 : beat < 0.35 ? 0.9 : 0.0;
	} else if (way == 2) { // a leaf: falls from a crown, turning over, and lies for a while where it lands
		float turn = t / (18.0 + 16.0 * h) + h * 11.0;
		float n = floor(turn);
		float s = (turn - n) * (18.0 + 16.0 * h);
		p.x += (hash(n + h * 91.0) - 0.5) * 70.0;
		float down = min(s / 5.0, 1.0);
		p += vec2(-26.0 * (1.0 - down) + sin(s * 2.4 + h * 20.0) * 5.0 * (1.0 - down), -46.0 * (1.0 - down));
		frame = down < 1.0 ? mod(floor(s * 5.0), 4.0) : floor(h * 3.99);
		shown = s < 14.0 ? (down < 1.0 ? 1.0 : 0.75) : 0.0;
	} else if (way == 3) { // snow that slips off a branch
		float turn = t / (26.0 + 30.0 * h) + h * 11.0;
		float s = fract(turn) * (26.0 + 30.0 * h);
		p.y += min(s * s * 16.0, 30.0);
		frame = min(floor(s * 4.0), 4.0);
		shown = s < 1.6 ? 0.9 : 0.0;
	} else if (way == 4) { // the shadow of a gull, now and then, along a side of the shore
		float turn = t / 34.0 + h;
		float n = floor(turn);
		float s = (turn - n) * 34.0;
		float up = hash(n + h * 5.0) < 0.5 ? -1.0 : 1.0;
		float dir = hash(n * 3.0 + h) < 0.5 ? -1.0 : 1.0;
		float wide = land.z - land.x + 500.0;
		p = vec2((land.x + land.z) * 0.5 + dir * (s * 62.0 - wide * 0.5), (up < 0.0 ? land.y - 74.0 : land.w + 70.0) + sin(s * 0.7 + h * 9.0) * 14.0);
		float flap = fract(s * 0.35);
		frame = flap < 0.3 ? mod(floor(s * 6.0), 3.0) : 0.0;
		shown = s * 62.0 < wide ? 0.42 : 0.0;
	} else if (way == 5) { // sand blown low over the ground
		float turn = t / (5.0 + 5.0 * h) + h * 17.0;
		float n = floor(turn);
		float s = (turn - n) * (5.0 + 5.0 * h);
		p += vec2(hash(n + h * 31.0) - 0.5, hash(n * 1.7 + h * 57.0) - 0.5) * vec2(120.0, 36.0) + vec2(s * 30.0, sin(s * 1.5 + h * 9.0) * 3.0);
		bool over = p.x > land.x - 16.0 && p.x < land.z + 16.0 && p.y > land.y - 20.0 && p.y < land.w + 20.0;
		frame = mod(floor(s * 5.0), 3.0);
		shown = s < 2.6 && !over ? 0.3 : 0.0;
	} else if (way == 7) { // an ember: rises off the lava, swinging, and goes out
		float turn = t / (9.0 + 9.0 * h) + h * 13.0;
		float n = floor(turn);
		float s = (turn - n) * (9.0 + 9.0 * h);
		p += vec2((hash(n + h * 31.0) - 0.5) * 24.0 + sin(s * 1.1 + h * 30.0) * 4.0 + s * 1.5, -s * (7.0 + 5.0 * h));
		shown = s < 3.0 ? 0.85 : s < 5.0 && mod(floor(s * 5.0), 3.0) > 0.0 ? 0.5 : 0.0;
	} else { // a dust devil: seldom, wandering beside the arena
		float turn = t / 47.0 + h;
		float n = floor(turn);
		float s = (turn - n) * 47.0;
		float up = hash(n * 3.0 + h) < 0.5 ? -1.0 : 1.0;
		p = vec2(mix(land.x + 60.0, land.z - 260.0, hash(n + h * 7.0)) + s * 17.0 + sin(s * 0.9) * 10.0, (up < 0.0 ? land.y - 62.0 : land.w + 66.0) + sin(s * 0.6 + h) * 12.0);
		frame = mod(floor(s * 8.0), 3.0);
		shown = s < 11.0 ? (s < 0.6 || s > 10.4 ? 0.25 : 0.5) : 0.0;
	}
	VERTEX = shown > 0.0 ? floor(p) - floor(cell * 0.5) + side * cell : vec2(0.0);
	UV = (vec2(frame, row) + side) * cell * TEXTURE_PIXEL_SIZE;
	COLOR.a = shown;
}

void fragment() {
	COLOR = vec4(COLOR.rgb, COLOR.a * textureLod(TEXTURE, UV, 0.0).a);
}
