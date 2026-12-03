// Snow on the ground (M2; the snow pass 2026-12-03). Fresh snow is never flat: soft drifts a few metres across
// banked by the wind, ripples of wind-cut crust (sastrugi) across the wind, and a fine grain, all as a lit surface
// (normals from one height field with analytic slopes, so the moon, the fire and every lantern rake across them).
// Hollows go a cold blue (light lost in the snow), the drift tops catch the light. Sparkle: tiny facets that flash as
// the view moves, sized to the screen so they never shimmer into grey, and that flash brightest towards a light.
// The trodden path is packed and grey with ruts worn along it (two runners and the middle trodden), its ruts a little
// glossy with ice. Where the moon is blocked the snow takes a cold blue instead of going grey (the light function;
// omni lights such as the fire stay their own colour).
shader_type spatial;

uniform vec3 snow_color : source_color = vec3(0.788, 0.831, 0.890);
uniform vec3 path_color : source_color = vec3(0.50, 0.52, 0.58);
uniform vec3 deep_color : source_color = vec3(0.42, 0.55, 0.78);   // light lost in the snow, seen in the hollows
uniform vec3 shadow_blue : source_color = vec3(0.24, 0.40, 0.85);
uniform float shadow_blue_strength = 0.4;
uniform float wrap = 0.35;
uniform float glints = 1.0;
uniform float relief = 1.0;       // 0: flat, 1: the drifts, ripples and grain at full
uniform vec2 wind_dir = vec2(0.93, 0.37);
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
varying float glint;              // this pixel's sparkle (0 none), for the light function
varying vec3 glint_n;             // its facet's normal (view space)

float hash(vec2 p) {
	p = fract(p * vec2(123.34, 456.21));
	p += dot(p, p + 45.32);
	return fract(p.x * p.y);
}

// A hash for whole-number cells without the lines hash() draws on a regular grid (the glints used to line up).
float cell_hash(vec2 c) {
	uvec2 q = uvec2(ivec2(c) + ivec2(32768));
	uint h = q.x * 1597334677u ^ q.y * 3812015801u;
	h = (h ^ (h >> 16u)) * 2246822519u;
	h = (h ^ (h >> 13u)) * 3266489917u;
	h ^= h >> 16u;
	return float(h) / 4294967295.0;
}

float vnoise(vec2 p) {
	vec2 i = floor(p);
	vec2 f = fract(p);
	vec2 u = f * f * (3.0 - 2.0 * f);
	return mix(mix(hash(i), hash(i + vec2(1.0, 0.0)), u.x), mix(hash(i + vec2(0.0, 1.0)), hash(i + vec2(1.0, 1.0)), u.x), u.y);
}

// Value noise with its slope: (value, d/dx, d/dy).
vec3 vnoised(vec2 p) {
	vec2 i = floor(p);
	vec2 f = fract(p);
	vec2 u = f * f * (3.0 - 2.0 * f);
	vec2 du = 6.0 * f * (1.0 - f);
	float a = hash(i);
	float b = hash(i + vec2(1.0, 0.0));
	float c = hash(i + vec2(0.0, 1.0));
	float d = hash(i + vec2(1.0, 1.0));
	float k1 = b - a;
	float k2 = c - a;
	float k3 = a - b - c + d;
	return vec3(a + k1 * u.x + k2 * u.y + k3 * u.x * u.y, du * vec2(k1 + k3 * u.y, k2 + k3 * u.x));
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

// fbm with slope, in world metres: frequency f (1/m), octaves n.
vec3 fbmd(vec2 p, float f, int n) {
	vec3 v = vec3(0.0);
	float a = 0.5;
	for (int i = 0; i < n; i++) {
		vec3 k = vnoised(p * f);
		v += a * vec3(k.x, k.yz * f);
		f *= 2.03;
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

// The distance to the trodden path's centre line (m).
float path_dist(vec2 p) {
	if (use_ground_map) {
		return texture(ground_map, (p - ground_box.xy) * ground_box.zw).r * 25.5;
	}
	float d = 1e6;
	for (int i = 0; i < road_count; i++) {
		d = min(d, seg_dist(p, road[i]));
	}
	return d;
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
	float untrodden = 1.0 - path;
	float rocky = use_ground_map ? max(gm.g, gm.a) : 0.0;
	float fresh = untrodden * (1.0 - rocky);

	// --- The height field (m) and its slope ---------------------------------------------------------------
	vec2 w = normalize(wind_dir);
	vec2 c = vec2(-w.y, w.x);
	// Drifts: soft mounds, longer along the wind.
	vec2 dp = vec2(dot(p, w) * 0.55, dot(p, c));
	vec3 drift = fbmd(dp, 0.16, 3);
	float h = drift.x * 0.55;
	vec2 dh = (w * 0.55 * drift.y + c * drift.z) * 0.55;
	// Sastrugi: ripples across the wind, broken by noise, only on fresh snow.
	vec3 brk = fbmd(p, 0.7, 2);
	float ph = dot(p, w) * 5.2 + brk.x * 7.0;
	float rip_amp = 0.022 * smoothstep(0.35, 0.7, brk.x + 0.2) * fresh;
	h += sin(ph) * rip_amp;
	dh += cos(ph) * rip_amp * (w * 5.2 + brk.yz * 7.0);
	// Grain.
	vec3 grain = vnoised(p * 9.0);
	h += grain.x * 0.006;
	dh += grain.yz * 9.0 * 0.006;
	// The packed path: the fresh relief flattened (its ruts come below).
	h = mix(h, h * 0.25, path);
	dh *= mix(1.0, 0.25, path);
	vec3 nw = normalize(vec3(-dh.x * relief, 1.0, -dh.y * relief));
	// Ruts along the path: two runner grooves about 0.65 m out from the line walked, and the trodden middle. Their
	// slope is the profile's along the distance field's gradient (two more distance lookups).
	float dd = d + (brk.x - 0.5) * 0.25;
	float rut_x = exp(-pow((dd - 0.65) / 0.16, 2.0));
	float e = 0.2;
	vec2 grad = vec2(path_dist(p + vec2(e, 0.0)) - d, path_dist(p + vec2(0.0, e)) - d) / e;
	float x1 = (dd - 0.65) / 0.16;
	float x2 = dd / 0.4;
	float dprof = 0.05 * 2.0 * x1 / 0.16 * exp(-x1 * x1) + 0.015 * 2.0 * x2 / 0.4 * exp(-x2 * x2);   // d(depth)/dd
	vec2 rut_slope = grad * dprof * path * relief;
	nw = normalize(nw + vec3(rut_slope.x, 0.0, rut_slope.y));   // h = -depth, so the normal leans along +slope
	NORMAL = normalize((VIEW_MATRIX * vec4(nw, 0.0)).xyz);

	// --- Colour --------------------------------------------------------------------------------------
	float hol = clamp(0.5 - (h - 0.26) * 2.2, 0.0, 1.0);   // 1 in a hollow, 0 on a drift top
	vec3 col = snow_color * (0.9 + 0.12 * n);
	col = mix(col, deep_color * 0.95, hol * 0.32 * fresh);
	col *= 0.96 + grain.x * 0.06;
	col = mix(col, path_color * (0.8 + 0.3 * n2), path * 0.5);
	if (use_ground_map) {
		col = mix(col, rock_color * (0.8 + 0.4 * n2), gm.g * 0.85);
		col = mix(col, needles_color * (0.85 + 0.3 * n), gm.b * 0.7);
		col = mix(col, ice_color * (0.9 + 0.1 * n), gm.a * 0.6);
	}
	ALBEDO = col;
	float rut_ice = rut_x * path * smoothstep(0.4, 0.7, n2);
	ROUGHNESS = mix(mix(0.62, 0.9, path), 0.35, rut_ice);
	SPECULAR = mix(0.3, 0.5, rut_ice);

	// --- Sparkle -------------------------------------------------------------------------------------
	// Facets in a fine grid (about 3 cm); one in sixty is a crystal. Fades out where a facet is under a pixel.
	float cells = 34.0;
	vec2 cell = floor(p * cells);
	float px = length(fwidth(p)) * cells;                  // facets per pixel
	float sized = 1.0 - smoothstep(0.6, 1.6, px);
	float is_crystal = step(0.984, cell_hash(cell)) * fresh * sized;
	vec2 r2 = vec2(cell_hash(cell + vec2(7.0, 0.0)), cell_hash(cell + vec2(0.0, 13.0))) * 2.0 - 1.0;
	vec3 fn = normalize(vec3(r2.x * 0.6, 1.0, r2.y * 0.6));
	glint_n = normalize((VIEW_MATRIX * vec4(fn, 0.0)).xyz);
	glint = is_crystal * glints;
	// Without a light to flash towards, a crystal still winks as the view turns across its facet.
	vec3 rv = reflect(-VIEW, glint_n);
	float wink = pow(clamp(dot(rv, normalize(vec3(0.2, 1.0, 0.3))), 0.0, 1.0), 24.0);
	EMISSION = vec3(0.75, 0.85, 1.0) * glint * (0.12 + wink * 1.4);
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
	// A crystal facing the half-vector flashes.
	if (glint > 0.0) {
		SPECULAR_LIGHT += LIGHT_COLOR * pow(max(dot(glint_n, h), 0.0), 220.0) * ATTENUATION * glint * 6.0;
	}
}
