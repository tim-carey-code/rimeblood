// Open Vein's ribbon (M2): a camera-facing strip from the target (UV.x = 0) to the hero's hand (UV.x = 1). A dark
// red sheath round a bright core, with clots of blood running towards the hero. Additive and drawn without fog, so
// it reads in the Whiteout (§9: beams draw above fog).
shader_type spatial;
render_mode unshaded, blend_add, depth_draw_never, cull_disabled, fog_disabled, shadows_disabled;

uniform vec3 core_color : source_color = vec3(1.0, 0.16, 0.10);
uniform vec3 sheath_color : source_color = vec3(0.45, 0.01, 0.03);
uniform float energy = 3.0;
uniform float flow = 2.6;          // clots a second along the beam
uniform float length_m = 6.0;

float hash(float n) { return fract(sin(n) * 43758.5453); }

void fragment() {
	float x = UV.x;
	float y = UV.y * 2.0 - 1.0;
	float t = TIME * flow;
	// The beam wavers a little, more in the middle than at the ends.
	float ends = smoothstep(0.0, 0.08, x) * smoothstep(1.0, 0.92, x);
	float wob = sin(x * length_m * 2.3 - TIME * 7.0) * 0.18 * ends + sin(x * length_m * 5.1 + TIME * 11.0) * 0.07 * ends;
	float d = abs(y - wob);
	float core = smoothstep(0.32, 0.0, d);
	float sheath = smoothstep(1.0, 0.15, d);
	// Clots: bright beads running from the target (x = 0) to the hand (x = 1).
	float k = x * length_m * 0.9 - t;
	float bead = pow(0.5 + 0.5 * sin(k * 6.2831), 8.0);
	float jitter = hash(floor(k)) * 0.5 + 0.5;
	vec3 c = sheath_color * sheath * 0.8 + core_color * core * (0.75 + 1.4 * bead * jitter);
	ALBEDO = c * energy * (0.35 + 0.65 * ends) * (0.6 + 0.4 * smoothstep(0.0, 0.25, x));
	ALPHA = 1.0;
}
