// The breathing-coal in the Leechwright's beak (STORY_BIBLE "The mask"; sheet 13's mask): a dark ember behind the
// beak's side vents whose glow rises and falls with a slow breath. Small and warm: firelight, never a second fire.
// Player.mask_coal_material() sets the uniforms from Tuning.
shader_type spatial;

uniform vec3 base_color : source_color = vec3(0.10, 0.025, 0.008);
uniform vec3 glow_color : source_color = vec3(1.0, 0.3, 0.06);
uniform float energy = 2.0;          // the glow at the top of a breath
uniform float low = 0.35;            // the glow between breaths, as a fraction of energy
uniform float period = 3.6;          // seconds per breath

void fragment() {
	float b = 0.5 + 0.5 * sin(TIME * 6.2831853 / period);
	b = b * b;                        // a quick swell, a long ebb
	ALBEDO = base_color;
	ROUGHNESS = 0.9;
	EMISSION = glow_color * energy * mix(low, 1.0, b);
}
