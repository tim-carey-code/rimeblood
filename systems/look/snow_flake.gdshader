// Falling snow (M2; the snow pass 2026-12-03). Each flake is its own: a size drawn from a long tail (most are fine
// specks, a few are big wet clumps), a shape (a soft speck, a six-armed crystal, a lumpy clump), a brightness, and a
// flutter of its own. Wind gusts (an analytic sum of slow waves, so every flake is pushed by the same gust it has
// lived through) carry the flakes sideways, and each one is drawn stretched along its motion as the eye sees a
// falling flake (a short streak at 1/60 s; motion blur). The flakes wrap round the hero in a box so a gust never
// empties the upwind side. They thin within clear_radius (6 m, §9) of the hero, measured across the ground so the
// flakes between the camera and the hero thin too, and fade right in front of the camera; the near layer
// (near = 1.0) is the opposite: big out-of-focus flakes drifting just in front of the lens, very faint.
// hero_pos and wind are set by the look system; gusts run on TIME.
shader_type spatial;
render_mode unshaded, blend_mix, depth_draw_never, cull_disabled, shadows_disabled;

uniform vec4 color : source_color = vec4(0.9, 0.94, 1.0, 0.8);
uniform vec3 hero_pos = vec3(0.0);
uniform float clear_radius = 6.0;
uniform float clear_share = 0.8;
uniform float near_fade = 6.0;
uniform vec3 wind = vec3(0.6, -1.9, 0.25);     // m/s: the mean motion (fall and drift), for the streak
uniform float gust = 1.0;                       // m/s: how hard the gusts blow along the wind
uniform float shutter = 0.016;                  // s: how long a streak the eye sees
uniform float wrap_size = 60.0;                 // m: the box round the hero the flakes wrap in
uniform float near = 0.0;                       // 1: the near, out-of-focus layer in front of the camera
uniform float size_spread = 1.0;                // 0: every flake its quad's size; 1: the long tail
uniform float focus_near = 11.0;                // m from the camera: nearer flakes go out of focus
uniform float lifetime = 7.0;                   // s: the layer's particle lifetime (for the gusts' push)

varying vec2 shape_uv;                          // x along the streak, y across, in flake radii
varying float half_len;                         // the streak's half-length past the round flake, in radii
varying float fade;
varying float kind;
varying float spin;
varying float bright;
varying float defocus;                          // 1: too close to the camera to be in focus (soft and faint)

float hash1(float n) { return fract(sin(n * 12.9898) * 43758.5453); }

// The gusts: speed along the wind's ground direction, and its integral (distance pushed).
float gust_speed(float t) {
	return 0.55 * sin(t * 0.37) + 0.3 * sin(t * 0.91 + 1.7) + 0.15 * sin(t * 2.3 + 0.4);
}
float gust_push(float t) {
	return -0.55 / 0.37 * cos(t * 0.37) - 0.3 / 0.91 * cos(t * 0.91 + 1.7) - 0.15 / 2.3 * cos(t * 2.3 + 0.4);
}

void vertex() {
	float id = float(INSTANCE_ID);
	float r0 = hash1(id + 0.13);
	float r1 = hash1(id + 7.71);
	float r2 = hash1(id + 3.37);
	float r3 = hash1(id + 9.19);
	vec3 centre = MODEL_MATRIX[3].xyz;
	float s = length(MODEL_MATRIX[0].xyz);
	// Size: a long tail. Most flakes are fine, one in ten is twice the quad, one in fifty a clump.
	s *= mix(1.0, 0.75 + 0.85 * r0 * r0 * r0 + step(0.98, r1) * 0.6, size_spread);
	vec2 wdir = normalize(wind.xz + vec2(0.0001));
	// Gusts push every flake by what it lived through (age from the particle's life ratio, CUSTOM.y).
	float life = clamp(INSTANCE_CUSTOM.y, 0.0, 1.0) * lifetime;
	float pushed = (gust_push(TIME) - gust_push(TIME - life)) * gust;
	centre.xz += wdir * pushed;
	// Flutter: a lazy spiral, its own rate and phase; small flakes flutter more.
	float ph = r2 * 6.2832;
	float rate = mix(0.9, 2.1, r3);
	centre.x += sin(TIME * rate + ph) * 0.22 * (1.0 - near * 0.5);
	centre.z += cos(TIME * rate * 0.83 + ph) * 0.22 * (1.0 - near * 0.5);
	// Wrap round the hero (horizontal), so the upwind side never empties.
	if (near < 0.5) {
		vec2 rel = centre.xz - hero_pos.xz + wrap_size * 0.5;
		centre.xz = hero_pos.xz + mod(rel, wrap_size) - wrap_size * 0.5;
	}
	// The motion this frame: the mean wind, the gust now, the flutter's sway.
	vec3 vel = wind + vec3(wdir.x, 0.0, wdir.y) * gust_speed(TIME) * gust;
	vel.x += cos(TIME * rate + ph) * 0.22 * rate;
	vel.z -= sin(TIME * rate * 0.83 + ph) * 0.18 * rate;
	// Billboard stretched along the motion as seen on screen.
	vec3 cam_r = INV_VIEW_MATRIX[0].xyz;
	vec3 cam_u = INV_VIEW_MATRIX[1].xyz;
	vec2 v2 = vec2(dot(vel, cam_r), dot(vel, cam_u));
	float vlen = length(v2);
	vec2 dir2 = vlen > 0.0001 ? v2 / vlen : vec2(0.0, 1.0);
	float cam = length(centre - CAMERA_POSITION_WORLD);
	// Focus sits on the hero (16 m off or more): a flake much nearer the lens is a soft, faint disc, and blurred
	// every way (so its streak is short).
	defocus = near > 0.5 ? 1.0 : 1.0 - smoothstep(focus_near * 0.5, focus_near, cam);
	float radius = s * abs(VERTEX.x);                     // the quad's half-size times the flake's scale
	float streak = vlen * shutter * mix(1.0, 0.25, defocus);
	half_len = streak / max(radius, 0.0001) * 0.5;
	vec3 along = cam_r * dir2.x + cam_u * dir2.y;
	vec3 across = cam_r * -dir2.y + cam_u * dir2.x;
	vec2 corner = UV * 2.0 - 1.0;                        // -1..1
	shape_uv = vec2(corner.x * (1.0 + half_len), corner.y);
	vec3 wp = centre + along * corner.x * (radius + streak * 0.5) + across * corner.y * radius;
	POSITION = PROJECTION_MATRIX * VIEW_MATRIX * vec4(wp, 1.0);
	// Thinning near the hero and in front of the camera; the near layer fades in only just in front of the lens.
	float d = length(centre.xz - hero_pos.xz);
	float clear = 1.0 - clear_share * (1.0 - smoothstep(clear_radius - 2.0, clear_radius, d));
	if (near > 0.5) {
		fade = smoothstep(2.5, 4.0, cam) * (1.0 - smoothstep(8.0, 10.0, cam));
	} else {
		vec2 edge = abs(centre.xz - hero_pos.xz) / (wrap_size * 0.5);
		fade = clear * smoothstep(near_fade * 0.4, near_fade, cam) * (1.0 - smoothstep(0.85, 1.0, max(edge.x, edge.y)));
	}
	kind = r1;
	spin = r2 * 6.2832 + TIME * (r3 - 0.5) * 2.0;
	bright = mix(0.72, 1.08, hash1(id + 5.53));
}

void fragment() {
	// Distance to the streak's core segment, in flake radii.
	vec2 q = vec2(max(abs(shape_uv.x) - half_len, 0.0), shape_uv.y);
	float r = length(q);
	float a;
	if (defocus > 0.5) {
		// Out of focus: a soft disc with a slightly brighter rim (bokeh), faint.
		a = (1.0 - smoothstep(0.45, 1.0, r)) * (0.65 + 0.35 * smoothstep(0.3, 0.85, r)) * mix(1.0, 0.35, defocus);
	} else if (kind > 0.7 && half_len < 0.8) {
		// A crystal: six soft arms round a bright core (only shows on the bigger, slower flakes).
		float ang = atan(q.y, q.x) + spin;
		float arms = pow(abs(cos(ang * 3.0)), 6.0);
		a = max(1.0 - smoothstep(0.0, 0.42, r), (1.0 - smoothstep(0.2, 0.95, r)) * arms * 0.9);
	} else if (kind > 0.45) {
		// A clump: a lumpy edge.
		float ang = atan(q.y, q.x) + spin;
		float edge = 0.78 + 0.14 * sin(ang * 3.0 + kind * 20.0) + 0.08 * sin(ang * 5.0 + kind * 31.0);
		a = 1.0 - smoothstep(edge * 0.55, edge, r);
	} else {
		// A speck: soft and round.
		a = 1.0 - smoothstep(0.15, 1.0, r);
	}
	// A streak spreads the same light over more area: dimmer the longer it is.
	a /= 1.0 + half_len * 0.55;
	ALBEDO = color.rgb * bright;
	ALPHA = clamp(color.a * a * fade * COLOR.a * mix(1.0, 0.32, near), 0.0, 1.0);
}
