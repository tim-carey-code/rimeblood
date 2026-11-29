// Buildings, rocks, trees and props in the square (M2): the kit's colours pushed cold and dark for the night, with
// snow settled on every upward face (more the flatter it is) and the same blue shadows as the ground. Kenney's town
// kit samples one colour-map texture; the nature kit uses flat colours (use_texture off).
shader_type spatial;

uniform bool use_texture = false;
uniform sampler2D albedo_tex : source_color, filter_linear_mipmap;
uniform vec3 albedo : source_color = vec3(0.5);
uniform float darken = 0.55;        // the kit's daylight colours, darkened for night
uniform float desaturate = 0.45;
uniform vec3 cold : source_color = vec3(0.55, 0.65, 0.85);
uniform float cold_mix = 0.25;
uniform vec3 snow_color : source_color = vec3(0.788, 0.831, 0.890);
uniform float snow = 1.0;           // 0: no snow
uniform float snow_from = 0.55;     // world normal.y where snow starts settling
uniform vec3 shadow_blue : source_color = vec3(0.24, 0.40, 0.85);
uniform float shadow_blue_strength = 0.35;
uniform float roughness_value = 0.85;
uniform float rim = 0.0;            // M4a: a faint cold edge light (pines), 0 = off
uniform vec3 rim_color : source_color = vec3(0.55, 0.72, 1.0);

varying vec3 wpos;
varying vec3 wnormal;

float hash(vec2 p) {
	p = fract(p * vec2(123.34, 456.21));
	p += dot(p, p + 45.32);
	return fract(p.x * p.y);
}

void vertex() {
	wpos = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	wnormal = normalize((MODEL_MATRIX * vec4(NORMAL, 0.0)).xyz);
}

void fragment() {
	vec3 a = use_texture ? texture(albedo_tex, UV).rgb : albedo;
	float l = dot(a, vec3(0.299, 0.587, 0.114));
	a = mix(a, vec3(l), desaturate);
	a = mix(a, a * cold * 1.6, cold_mix) * darken;
	float n = hash(floor(wpos.xz * 3.0) + floor(wpos.y * 3.0));
	float cover = smoothstep(snow_from, snow_from + 0.25, wnormal.y + (n - 0.5) * 0.12) * snow;
	ALBEDO = mix(a, snow_color * (0.9 + 0.1 * n), cover);
	ROUGHNESS = mix(roughness_value, 0.75, cover);
	SPECULAR = 0.25;
	if (rim > 0.0) {
		float f = pow(1.0 - clamp(dot(NORMAL, VIEW), 0.0, 1.0), 3.0);
		EMISSION = rim_color * rim * f * (1.0 - cover * 0.6);
	}
}

void light() {
	float ndl = dot(NORMAL, LIGHT);
	float w = clamp((ndl + 0.2) / 1.2, 0.0, 1.0);
	DIFFUSE_LIGHT += LIGHT_COLOR / PI * w * ATTENUATION;
	if (LIGHT_IS_DIRECTIONAL) {
		DIFFUSE_LIGHT += shadow_blue * length(LIGHT_COLOR) / PI * w * (1.0 - ATTENUATION) * shadow_blue_strength;
	}
}
