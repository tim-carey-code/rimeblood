class_name BrightnessLayer
extends CanvasLayer
## Options > Video > Brightness: a gamma curve over the 3D world (layer 1: under the HUD at 5 and the menu at 20, so text
## and the frame keep their colours). Hidden, and free, at 100%. Made by the Settings autoload.

const SHADER := """
shader_type canvas_item;
uniform sampler2D screen: hint_screen_texture, filter_linear;
uniform float gamma = 1.0;
void fragment() {
	vec3 c = texture(screen, SCREEN_UV).rgb;
	COLOR = vec4(pow(max(c, vec3(0.0)), vec3(1.0 / gamma)), 1.0);
}
"""

var rect: ColorRect
var gamma := 1.0

func _ready() -> void:
	layer = 1
	process_mode = Node.PROCESS_MODE_ALWAYS
	rect = ColorRect.new()
	rect.name = "Gamma"
	rect.set_anchors_preset(Control.PRESET_FULL_RECT)
	rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var sh := Shader.new()
	sh.code = SHADER
	var m := ShaderMaterial.new()
	m.shader = sh
	rect.material = m
	add_child(rect)
	set_gamma(gamma)

## 1.0 = as made; above brightens the dark end, below darkens it.
func set_gamma(g: float) -> void:
	gamma = clampf(g, 0.5, 2.0)
	if rect == null:
		return
	(rect.material as ShaderMaterial).set_shader_parameter("gamma", gamma)
	visible = not is_equal_approx(gamma, 1.0)
