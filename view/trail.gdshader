shader_type canvas_item;
uniform sampler2D surface_tex : source_color, filter_linear_mipmap, repeat_enable;
uniform float border_px = 2.85;
uniform float step_size;
uniform float reach;
float hash(vec2 p) {
	return fract(sin(dot(p, vec2(127.1,311.7))) * 43758.5453);
}
float noise(vec2 p) {
	vec2 i = floor(p);
	vec2 f = smoothstep(vec2(0.),vec2(1.),fract(p));
	return mix(mix(hash(i),hash(i+vec2(1,0)),f.x),
		mix(hash(i+vec2(0,1)),hash(i+vec2(1)),f.x),f.y)-0.5;
}
void fragment() {
	vec2 p = UV / TEXTURE_PIXEL_SIZE * step_size - reach;
	float edge = (texture(TEXTURE,UV).r - 1.) * reach + 36.
		+ noise(p/29.)*9. + noise(p/12.)*3.;
	float px = edge / max(length(dFdx(p)), .0001);
	vec3 clay = texture(surface_tex,p/278.).rgb;
	vec3 soil = mix(clay * vec3(.77,.68,.68), clay, smoothstep(0.,5.,edge));
	vec3 col = mix(vec3(.29,.16,.19),soil,smoothstep(-.65,.65,px));
	COLOR = vec4(col, smoothstep(-.65,.65,px+border_px));
}
