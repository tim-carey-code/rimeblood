// Blowing snow and ground mist (the snow pass 2026-12-03): a few sheets laid flat over the snow round the hero, each
// higher one thinner. On each, long streaks of loose snow race along the wind and come in patches as the gusts pass
// (a slow mask over fast streaks), over a soft, slow mist. Soft where it meets anything (the scene's depth), so legs,
// props and walls stand in it instead of cutting through a painted line. Thins where the hero stands (his feet still
// read) and fades out at the sheet's edge. One draw per sheet; noise from one small seamless texture.
shader_type spatial;
render_mode unshaded, blend_mix, depth_draw_never, cull_disabled, shadows_disabled;

uniform sampler2D noise : filter_linear_mipmap, repeat_enable;
uniform sampler2D depth_tex : hint_depth_texture, filter_nearest;
uniform vec3 color : source_color = vec3(0.80, 0.86, 0.95);
uniform float streaks = 0.14;          // the blowing snow's strength
uniform float mist = 0.08;             // the low mist's strength
uniform vec2 wind_dir = vec2(0.93, 0.37);
uniform float wind_speed = 2.2;        // m/s the streaks race at
uniform float layer = 0.0;             // 0 the lowest sheet .. 1 the highest
uniform vec3 hero_pos = vec3(0.0);
uniform float hero_clear = 2.2;        // m round the hero where it thins
uniform float radius = 34.0;           // m: the sheet's reach from the hero
uniform float soft = 0.6;              // m: the soft edge against the scene

varying vec3 wpos;

void vertex() {
	wpos = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}

void fragment() {
	vec2 w = normalize(wind_dir);
	vec2 c = vec2(-w.y, w.x);
	vec2 p = wpos.xz;
	float t = TIME;
	// Coordinates along and across the wind.
	float u = dot(p, w);
	float v = dot(p, c);
	float off = layer * 17.3;
	// Fast wisps: soft veils a few metres long, stretched along the wind, two speeds.
	float s1 = texture(noise, vec2(u * 0.022 - t * wind_speed * 0.022, v * 0.07 + off)).r;
	float s2 = texture(noise, vec2(u * 0.045 - t * wind_speed * 0.045 + 0.37, v * 0.13 + off * 1.7)).r;
	float st = smoothstep(0.45, 0.9, s1 * 0.65 + s2 * 0.45);
	// Gusts: a slow, broad mask that rolls downwind.
	float g = texture(noise, vec2(u * 0.012 - t * 0.05, v * 0.02 + off * 0.3)).r;
	g = smoothstep(0.35, 0.75, g);
	// Mist: slow and soft.
	float m = texture(noise, vec2(u * 0.02 - t * 0.12, v * 0.025 + off)).r;
	m = smoothstep(0.25, 0.85, m);
	float a = st * g * streaks * (1.0 - layer * 0.55) + m * mist * (1.0 - layer * 0.35);
	// Soft against the scene.
	float scene = texture(depth_tex, SCREEN_UV).r;
	vec4 sv = INV_PROJECTION_MATRIX * vec4(SCREEN_UV * 2.0 - 1.0, scene, 1.0);
	float scene_d = -sv.z / sv.w;
	float my_d = -VERTEX.z;
	a *= clamp((scene_d - my_d) / soft, 0.0, 1.0);
	// Thin at the hero's feet, fade out at the sheet's edge, and up close to the camera.
	float dh = length(p - hero_pos.xz);
	a *= mix(0.45, 1.0, smoothstep(hero_clear * 0.4, hero_clear, dh));
	a *= 1.0 - smoothstep(radius * 0.7, radius, dh);
	ALBEDO = color * (0.9 + 0.2 * st);
	ALPHA = clamp(a, 0.0, 1.0);
}
