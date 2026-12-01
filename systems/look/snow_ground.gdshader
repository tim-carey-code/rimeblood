// Snow on the ground (M2): the palette's snow (#c9d4e3) with soft drifts, a trodden path of grey slush along the
// road and round the fire, a few glints, and blue in the shadows: where the moon is blocked the snow takes a cold
// blue instead of going grey (a custom light function; omni lights such as the fire stay their own colour).
shader_type spatial;

uniform vec3 snow_color : source_color = vec3(0.788, 0.831, 0.890);
uniform vec3 path_color : source_color = vec3(0.50, 0.52, 0.58);
uniform vec3 shadow_blue : source_color = vec3(0.24, 0.40, 0.85);
uniform float shadow_blue_strength = 0.4;
uniform float wrap = 0.35;
uniform float glints = 1.0;
uniform vec4 road[16];            // segments in xz: (ax, az, bx, bz)
uniform int road_count = 0;
uniform float road_width = 3.4;   // m from the centre line where the slush fades out
uniform vec2 fire_xz = vec2(0.0, 0.0);
// M4e: a zone's baked ground (ZoneLayout.bake_ground()): R the distance to the nearest trodden path (0.1 m steps),
// G rock, B needles, A ice. Replaces the 16-segment road when use_ground_map is on; tints only until the textures land.
uniform bool use_ground_map = false;
uniform sampler2D ground_map : filter_linear, repeat_disable;
uniform vec4 ground_box = vec4(0.0, 0.0, 1.0, 1.0);  // x0, z0, 1 / width, 1 / depth (m)
uniform vec3 rock_color : source_color = vec3(0.17, 0.18, 0.21);
uniform vec3 needles_color : source_color = vec3(0.22, 0.23, 0.23);
uniform vec3 ice_color : source_color = vec3(0.58, 0.66, 0.76);
uniform float fire_trodden = 7.0; // m round the fire the snow is trodden

varying vec3 wpos;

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

float fbm(vec2 p) {
	float v = 0.0;
	float a = 0.5;
	for (int i = 0; i < 4; i++) {
		v += a * vnoise(p);
		p *= 2.03;
		a *= 0.5;
	}
	return v;
}

float seg_dist(vec2 p, vec4 s) {
	vec2 a = s.xy;
	vec2 b = s.zw;
	vec2 ab = b - a;
	float t = clamp(dot(p - a, ab) / max(dot(ab, ab), 0.0001), 0.0, 1.0);
	return length(p - (a + ab * t));
}

void vertex() {
	wpos = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}

void fragment() {
	vec2 p = wpos.xz;
	float n = fbm(p * 0.12);
	float n2 = vnoise(p * 1.7);
	float d = 1e6;
	vec4 gm = vec4(0.0);
	if (use_ground_map) {
		gm = texture(ground_map, (p - ground_box.xy) * ground_box.zw);
		d = gm.r * 25.5;
	} else {
		for (int i = 0; i < road_count; i++) {
			d = min(d, seg_dist(p, road[i]));
		}
	}
	float wobble = (fbm(p * 0.35) - 0.5) * 1.0;
	float path = 1.0 - smoothstep(road_width * 0.45, road_width, d + wobble);
	float round_fire = 1.0 - smoothstep(fire_trodden * 0.5, fire_trodden, length(p - fire_xz) + wobble);
	path = max(path, round_fire * 0.8);
	vec3 col = snow_color * (0.82 + 0.18 * n);
	col = mix(col, path_color * (0.8 + 0.3 * n2), path * 0.5);
	if (use_ground_map) {
		col = mix(col, rock_color * (0.8 + 0.4 * n2), gm.g * 0.85);
		col = mix(col, needles_color * (0.85 + 0.3 * n), gm.b * 0.7);
		col = mix(col, ice_color * (0.9 + 0.1 * n), gm.a * 0.6);
		path = max(path, gm.g);    // no glints on rock
	}
	ALBEDO = col;
	ROUGHNESS = mix(0.72, 0.92, path);
	SPECULAR = 0.25;
	// Glints: a sparse sprinkle of view-dependent sparkles on untrodden snow.
	vec2 cell = floor(p * 14.0);
	float g = step(0.992, hash(cell)) * (1.0 - path);
	float flick = step(0.5, fract(hash(cell + 7.0) + dot(VIEW, vec3(3.1, 1.7, 2.3)) * 2.0));
	EMISSION = vec3(0.75, 0.85, 1.0) * g * flick * glints * 0.6;
}

void light() {
	float ndl = dot(NORMAL, LIGHT);
	float w = clamp((ndl + wrap) / (1.0 + wrap), 0.0, 1.0);
	vec3 direct = LIGHT_COLOR / PI * w * ATTENUATION;
	DIFFUSE_LIGHT += direct;
	if (LIGHT_IS_DIRECTIONAL) {
		// Blue shadows: what the moon cannot reach is lit faintly blue (sky bounce), not grey.
		DIFFUSE_LIGHT += shadow_blue * length(LIGHT_COLOR) / PI * w * (1.0 - ATTENUATION) * shadow_blue_strength;
	}
	vec3 h = normalize(LIGHT + VIEW);
	SPECULAR_LIGHT += LIGHT_COLOR / PI * pow(max(dot(NORMAL, h), 0.0), 48.0) * ATTENUATION * 0.12;
}
