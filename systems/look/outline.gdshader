// Enemy outlines in the Whiteout (plan §8 and §9: within 12 m). An inverted hull drawn as the mesh's overlay: the
// back faces pushed out along the normal, unshaded and without fog, so the silhouette reads through the snow. The
// look system sets it on enemies within range and clears it beyond (a per-enemy switch the tests can see).
shader_type spatial;
render_mode unshaded, cull_front, fog_disabled, shadows_disabled;

uniform vec3 color : source_color = vec3(0.03, 0.05, 0.09);
uniform float width = 0.035;

void vertex() {
	VERTEX += NORMAL * width;
}

void fragment() {
	ALBEDO = color;
}
