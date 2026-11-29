// Flames and embers (M2): soft billboarded sprites, additive, with HDR colour so the fire blooms. The particle's
// colour ramp gives the yellow-to-orange-to-red fade (fire #ff8a2a in the middle).
shader_type spatial;
render_mode unshaded, blend_add, depth_draw_never, cull_disabled, shadows_disabled;

uniform float energy = 3.0;
uniform float softness = 1.4;

void vertex() {
	vec3 centre = MODEL_MATRIX[3].xyz;
	float s = length(MODEL_MATRIX[0].xyz);
	MODELVIEW_MATRIX = VIEW_MATRIX * mat4(INV_VIEW_MATRIX[0] * s, INV_VIEW_MATRIX[1] * s, INV_VIEW_MATRIX[2] * s, vec4(centre, 1.0));
	MODELVIEW_NORMAL_MATRIX = mat3(MODELVIEW_MATRIX);
}

void fragment() {
	vec2 uv = UV * 2.0 - 1.0;
	float a = pow(clamp(1.0 - length(uv), 0.0, 1.0), softness);
	ALBEDO = COLOR.rgb * energy * a * COLOR.a;
	ALPHA = 1.0;
}
