// Valley mist under the cliff (M2): a slow, drifting sheet of cold mist on the valley floor, with the wound's red
// spilling onto it (sheet 09: "a red fog spill on the valley"). Transparent, unshaded, no fog (far beyond the
// volumetric fog's reach; it is its own haze).
shader_type spatial;
render_mode unshaded, blend_mix, depth_draw_never, cull_disabled, fog_disabled, shadows_disabled;

uniform vec3 mist_color : source_color = vec3(0.30, 0.36, 0.46);
uniform float opacity = 0.75;
uniform vec3 red : source_color = vec3(1.0, 0.08, 0.05);
uniform vec2 wound_xz = vec2(0.0);
uniform float red_radius = 38.0;    // m
uniform float solid = 0.0;          // 1: an opaque floor under the mist
uniform float red_glow = 1.6;

varying vec3 wpos;

float hash(vec2 p) {
	p = fract(p * vec2(123.34, 456.21));
	p += dot(p, p + 45.32);
	return fract(p.x * p.y);
}

float vnoise(vec2 p) {
	vec2 i = floor(p);
	vec2 f = fract(p);
	vec2 u = f * f * (3.0 - 2.0 * f);
	return mix(mix(hash(i), hash(i + vec2(1.0, 0.0)), u.x), mix(hash(i + vec2(0.0, 1.0)), hash(i + vec2(1.0, 1.0)), u.x), u.y);
}

void vertex() {
	wpos = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}

void fragment() {
	vec2 p = wpos.xz * 0.012 + vec2(TIME * 0.004, TIME * 0.002);
	float n = vnoise(p) * 0.55 + vnoise(p * 2.7 - TIME * 0.006) * 0.3 + vnoise(p * 7.0) * 0.15;
	float r = exp(-length(wpos.xz - wound_xz) / red_radius);
	ALBEDO = mix(mist_color, mist_color * 0.6 + red * 0.4, r * 0.8) + red * r * r * red_glow * 0.2;
	ALPHA = max(solid, opacity * smoothstep(0.3, 0.8, n));
}
