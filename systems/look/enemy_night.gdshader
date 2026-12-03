// The Leeched at night (M2, plan §9 readability): the family's texture and tint, glowing cyan eyes (#5fe1ff) and a
// cold rim on the silhouette. One material per state (base, tell, hit flash, dying), shared by the family and
// variant, so the crowd stays one material swap per state change and no per-enemy node. The eyes are the model's
// own eye mesh: on the KayKit minion only the eyes sample this texture cell (eye_cell, in UV), so they glow and
// follow every animation with no bone attachment. A body whose eyes are painted into its texture (the Meshy Leeched)
// sets eye_masked and hands a mask in its own UVs instead (tools/bake_eye_mask.gd; EnemyDef.eye_mask): no cell, no push.
shader_type spatial;

uniform sampler2D albedo_tex : source_color, filter_linear_mipmap, repeat_enable;
uniform vec4 tint : source_color = vec4(1.0);
uniform vec4 eye_cell = vec4(0.875, 0.75, 1.0, 1.0);   // u0, v0, u1, v1
uniform bool eye_masked = false;
uniform sampler2D eye_mask : hint_default_black, filter_linear, repeat_disable;
uniform vec3 eye_color : source_color = vec3(0.373, 0.882, 1.0);
uniform float eye_glow = 5.0;
uniform vec3 rim_color : source_color = vec3(0.42, 0.68, 1.0);
uniform float rim = 0.6;
uniform vec3 body_color : source_color = vec3(0.373, 0.882, 1.0);
uniform float body_glow = 0.0;     // the tell's cold glow, or the hit flash
uniform float roughness_value = 0.85;
// The model's eyes sit deep in the skull, under the brow, where the high camera cannot see them: they are drawn
// bigger and brought forward to the face (each eye is a small ball: its centre is a radius back along the normal).
uniform float eye_scale = 1.7;
uniform float eye_push = 0.17;     // forward (+Z, the way the model faces), in the model's units
uniform float eye_radius = 0.055;

bool in_eye(vec2 uv) {
	return !eye_masked && uv.x >= eye_cell.x && uv.y >= eye_cell.y && uv.x <= eye_cell.z && uv.y <= eye_cell.w;
}

void vertex() {
	if (in_eye(UV)) {
		vec3 c = VERTEX - NORMAL * eye_radius;
		VERTEX = c + NORMAL * eye_radius * eye_scale + vec3(0.0, 0.01, eye_push);
	}
}

void fragment() {
	vec3 a = texture(albedo_tex, UV).rgb * tint.rgb;
	float eye = in_eye(UV) ? 1.0 : 0.0;
	if (eye_masked) {
		eye = texture(eye_mask, UV).r;
	}
	float fres = pow(1.0 - clamp(dot(NORMAL, VIEW), 0.0, 1.0), 3.0);
	ALBEDO = mix(a, vec3(0.02), eye);
	ROUGHNESS = roughness_value;
	SPECULAR = 0.3;
	vec3 e = rim_color * fres * rim + body_color * body_glow * (0.35 + 0.65 * fres);
	e = mix(e, eye_color * eye_glow, eye);
	EMISSION = e;
}
