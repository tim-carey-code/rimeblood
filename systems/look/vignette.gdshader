// The vignette (M2 post): the frame's corners sink towards the night colour. Drawn under the HUD and the labels.
shader_type canvas_item;

uniform float strength = 0.45;
uniform vec3 tint : source_color = vec3(0.0, 0.006, 0.02);

void fragment() {
	vec2 uv = SCREEN_UV - 0.5;
	uv.x *= SCREEN_PIXEL_SIZE.y / SCREEN_PIXEL_SIZE.x;
	float d = length(uv);
	COLOR = vec4(tint, smoothstep(0.32, 0.95, d) * strength);
}
