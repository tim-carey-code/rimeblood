// Falling snow (M2). Soft round flakes, billboarded, that thin within clear_radius (6 m, §9) of the hero, measured
// across the ground so the flakes between the camera and the hero thin too, and that fade right in front of the
// camera instead of filling the screen. hero_pos is set every frame by the look system.
shader_type spatial;
render_mode unshaded, blend_mix, depth_draw_never, cull_disabled, shadows_disabled;

uniform vec4 color : source_color = vec4(0.9, 0.94, 1.0, 0.8);
uniform vec3 hero_pos = vec3(0.0);
uniform float clear_radius = 6.0;
uniform float clear_share = 0.8;
uniform float near_fade = 6.0;

varying float fade;

void vertex() {
	vec3 centre = MODEL_MATRIX[3].xyz;
	float s = length(MODEL_MATRIX[0].xyz);
	MODELVIEW_MATRIX = VIEW_MATRIX * mat4(INV_VIEW_MATRIX[0] * s, INV_VIEW_MATRIX[1] * s, INV_VIEW_MATRIX[2] * s, vec4(centre, 1.0));
	MODELVIEW_NORMAL_MATRIX = mat3(MODELVIEW_MATRIX);
	float d = length(centre.xz - hero_pos.xz);
	float clear = 1.0 - clear_share * (1.0 - smoothstep(clear_radius - 2.0, clear_radius, d));
	float cam = length(centre - CAMERA_POSITION_WORLD);
	fade = clear * smoothstep(near_fade * 0.4, near_fade, cam);
}

void fragment() {
	vec2 uv = UV * 2.0 - 1.0;
	float r = dot(uv, uv);
	ALBEDO = color.rgb;
	ALPHA = color.a * (1.0 - smoothstep(0.15, 1.0, r)) * fade * COLOR.a;
}
