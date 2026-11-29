// The backdrop (M2; ART_DIRECTION sheet 09): the glacier wall across the valley and its red wound. Painted in the
// shader (no lights reach it, no fog: it carries its own haze), on a distant mesh the player can never reach. UV.x
// runs along the wall, UV.y from the foot (0) to the crest (1).
shader_type spatial;
render_mode unshaded, fog_disabled, shadows_disabled, cull_disabled;

uniform vec3 ice_lit : source_color = vec3(0.40, 0.47, 0.58);
uniform vec3 ice_dark : source_color = vec3(0.15, 0.19, 0.27);
uniform vec3 snow_cap : source_color = vec3(0.62, 0.68, 0.78);
uniform vec3 haze : source_color = vec3(0.10, 0.13, 0.19);
uniform float haze_from = 0.55;     // the lower part of the wall sinks into the valley mist
uniform float brightness = 1.0;
uniform bool wound = false;
uniform float wound_u = 0.55;       // where along the wall the wound is
uniform float wound_width = 0.010;
uniform vec3 wound_color : source_color = vec3(1.0, 0.06, 0.03);
uniform float wound_glow = 6.0;     // above the bloom threshold: it glows
uniform float spill = 0.03;         // how far along the wall the red light spills
uniform float facets = 12.0;        // big ice facets along the wall

float hash(float n) { return fract(sin(n) * 43758.5453); }

float noise1(float x) {
	float i = floor(x);
	float f = fract(x);
	return mix(hash(i), hash(i + 1.0), f * f * (3.0 - 2.0 * f));
}

void fragment() {
	float u = UV.x;
	float v = UV.y;
	// Big facets catching the moon from the left, finer crevasses inside them, and strata across.
	float facet = noise1(u * facets);
	float lit = smoothstep(0.05, 1.0, facet + (noise1(u * facets * 3.7) - 0.5) * 0.25);
	float crev = smoothstep(0.6, 0.95, noise1(u * facets * 9.0 + v * 1.5)) * 0.18;
	float strata = (noise1(v * 9.0 + noise1(u * 13.0) * 2.0) - 0.5) * 0.12;
	vec3 col = mix(ice_dark, ice_lit, clamp(lit * (0.45 + 0.55 * v) + strata - crev, 0.0, 1.0));
	col = mix(col, snow_cap, smoothstep(0.88, 0.98, v + (noise1(u * 70.0) - 0.5) * 0.06));
	col *= brightness;
	vec3 em = vec3(0.0);
	if (wound) {
		// A jagged vertical slash, widest low down, the red lighting the ice right round it.
		float edge = (noise1(v * 19.0) - 0.5) * 0.008 + (noise1(v * 57.0) - 0.5) * 0.004;
		float w = wound_width * (1.4 - 0.9 * v);
		float d = abs(u - wound_u - edge);
		float core = smoothstep(w, w * 0.2, d) * smoothstep(1.0, 0.75, v);
		float glow = exp(-d / spill) * (0.25 + 0.75 * (1.0 - v));
		col = mix(col, col * vec3(0.9, 0.35, 0.35) + wound_color * 0.12, clamp(glow, 0.0, 1.0));
		em = wound_color * (core * wound_glow + glow * glow * 0.6 * wound_glow / 6.0) * brightness;
	}
	float h = smoothstep(haze_from, 0.0, v);
	ALBEDO = mix(col, haze, h * 0.85) + em * (1.0 - h * 0.4);
}
