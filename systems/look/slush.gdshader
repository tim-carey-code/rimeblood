// Red Slush (GAME_PLAN.md §5: "glossy red ground shader"): a pool of half-frozen blood on the ground. Dark, wet and
// glossy (lit, low roughness, so the fires and the hero's light glint off it), with slow churning lumps of red ice and a
// soft, wobbling rim. `life` fades it in when cast and out at its end. Looks only: the pool's rules are in
// LeechwrightSkills (its radius, slow and burn).
shader_type spatial;
render_mode blend_mix, depth_draw_never, cull_back, shadows_disabled;

uniform vec3 blood : source_color = vec3(0.30, 0.01, 0.02);
uniform vec3 ice : source_color = vec3(0.62, 0.10, 0.12);
uniform vec3 glow : source_color = vec3(0.9, 0.08, 0.05);
uniform float glow_strength = 0.35;
uniform float life = 1.0;          // 0-1: fade in and out
uniform float seed = 0.0;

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

void fragment() {
	// UV 0-1 over the quad; the pool fills the inscribed circle (radius 0.5), its rim wobbling a little.
	vec2 c = UV - 0.5;
	float ang = atan(c.y, c.x);
	float wob = vnoise(vec2(ang * 2.2 + seed, TIME * 0.4)) * 0.05 + vnoise(vec2(ang * 6.0 - seed, TIME * 0.7)) * 0.02;
	float r = length(c) / (0.47 + wob);
	float edge = 1.0 - smoothstep(0.82, 1.0, r);
	vec2 p = c * 9.0 + vec2(seed);
	float lumps = vnoise(p + vec2(TIME * 0.15, -TIME * 0.1)) * 0.6 + vnoise(p * 2.3 - TIME * 0.2) * 0.4;
	float slush = smoothstep(0.55, 0.8, lumps);
	ALBEDO = mix(blood, ice, slush * 0.7);
	ROUGHNESS = mix(0.08, 0.35, slush);
	METALLIC = 0.0;
	SPECULAR = 0.8;
	// A dim inner glow, strongest toward the rim (it reads at night without lighting the ground).
	EMISSION = glow * glow_strength * (0.4 + 0.6 * smoothstep(0.4, 0.95, r)) * (0.6 + 0.4 * slush);
	ALPHA = edge * life * 0.92;
}
