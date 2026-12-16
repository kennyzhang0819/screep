shader_type canvas_item;

uniform vec4 ink : source_color = vec4(.13, .065, .115, 1.);
uniform float border_px : hint_range(0., 16., .05) = 2.85;
varying float painted;
varying vec4 tint;

void vertex() {
	painted = floor(UV.x * 0.5);
	UV.x -= 2.0 * painted;
	tint = COLOR;
}

void fragment() {
	if (painted > 1.5) {
		// Measure the capsule and its rim in the same pixels as the sprite ink.
		vec2 size = 1.0 / max(fwidth(UV),vec2(.00001));
		vec2 p = (UV-.5)*size;
		float radius = size.y*.5 - .65;
		p.x = max(abs(p.x) - (size.x-size.y)*.5, 0.);
		float inside = radius - length(p);
		float rim = min(border_px, max(.5, radius*.55));
		float span = size.x - 2.*(rim+.65);
		float cut = (tint.r > 0.0 ? max(2.0,tint.r*span) : 0.0)-.5*span;
		float fill = 1.-smoothstep(cut-.55,cut+.55,(UV.x-.5)*size.x);
		vec3 healthy = vec3(.51,.83,.46);
		vec3 low = vec3(.97,.39,.31);
		vec3 life = mix(low, healthy, smoothstep(.22,.55,tint.r));
		vec3 core = mix(vec3(.35,.22,.29),life,fill);
		COLOR = vec4(mix(ink.rgb,core,smoothstep(-.55,.55,inside-rim)),
			smoothstep(-.55,.55,inside));
	} else if (painted > 0.5) {
		// Decode distance in source texels. Scale to physical pixels using
		// the UV derivatives, independent of sprite size and viewport stretch.
		vec2 footprint = vec2(length(dFdx(UV) / TEXTURE_PIXEL_SIZE), length(dFdy(UV) / TEXTURE_PIXEL_SIZE));
		float texels = length(footprint) * 0.70710678;
		float lod = max(0.,log2(texels)-1.25);
		float sd = (textureLod(TEXTURE,UV,lod).a - 0.5) * 96.;
		// Account for squash and stretch along the local edge normal.
		float normal_scale = length(vec2(dFdx(sd), dFdy(sd)));
		float scale = clamp(normal_scale, min(footprint.x,footprint.y), max(footprint.x,footprint.y));
		float px = sd / max(scale,0.001);
		float outer = smoothstep(-.65,.65,px+border_px);
		float inner = smoothstep(-.65,.65,px);
		vec3 fill = texture(TEXTURE, UV).rgb;
		COLOR = vec4(mix(ink.rgb,fill,inner),outer) * tint;
	}
}
