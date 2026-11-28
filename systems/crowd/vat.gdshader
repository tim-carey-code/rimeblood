shader_type spatial;
// Vertex-animation crowd shader (far tier). Each MultiMesh instance plays one baked clip.
// INSTANCE_CUSTOM: r = first row of the clip, g = frame count, b = time offset (s), a = playback speed.

uniform sampler2D vat_pos : filter_nearest, repeat_disable;
uniform sampler2D vat_nrm : filter_nearest, repeat_disable;
uniform sampler2D albedo_tex : source_color, filter_linear_mipmap;
uniform float fps = 30.0;
uniform vec4 tint : source_color = vec4(1.0);

void vertex() {
	float frames = max(INSTANCE_CUSTOM.g, 1.0);
	float f = mod((TIME * INSTANCE_CUSTOM.a + INSTANCE_CUSTOM.b) * fps, frames);
	float f0 = floor(f);
	float f1 = mod(f0 + 1.0, frames);
	float t = f - f0;
	int row0 = int(INSTANCE_CUSTOM.r + f0);
	int row1 = int(INSTANCE_CUSTOM.r + f1);
	vec3 p0 = texelFetch(vat_pos, ivec2(VERTEX_ID, row0), 0).xyz;
	vec3 p1 = texelFetch(vat_pos, ivec2(VERTEX_ID, row1), 0).xyz;
	vec3 n0 = texelFetch(vat_nrm, ivec2(VERTEX_ID, row0), 0).xyz;
	vec3 n1 = texelFetch(vat_nrm, ivec2(VERTEX_ID, row1), 0).xyz;
	VERTEX = mix(p0, p1, t);
	NORMAL = normalize(mix(n0, n1, t));
}

void fragment() {
	ALBEDO = texture(albedo_tex, UV).rgb * tint.rgb;
	ROUGHNESS = 0.85;
}
