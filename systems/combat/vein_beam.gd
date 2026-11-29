class_name VeinBeam
extends Node3D
## Open Vein's look (M2): a ribbon of blood from the target to the hero's hand while the channel holds, the blood
## visibly running back along it (the drain), a red light where it bites and a small one at the hand, and blood on
## the snow under the target once a second. Made once; nothing is allocated per tick. The skill itself (damage,
## heal, Warmth) is LeechwrightSkills; this only draws it. Not part of the F9 feel switch (it is the skill's own
## look, as the bolt's sphere is), but its sound pulses go through the feel's sound slots, which F9 silences.

const SHADER := preload("res://systems/look/beam.gdshader")

var hero: Player
var feedback: Feedback
var camera: Camera3D
var target: Enemy
var active := false
var ticks := 0                       ## ticks drawn (tests)
var ribbon: MeshInstance3D
var target_light: OmniLight3D
var hand_light: OmniLight3D
var material: ShaderMaterial
var _pulse_t := 0.0
var _bite_t := 0.0

func _ready() -> void:
	ribbon = MeshInstance3D.new()
	ribbon.name = "Ribbon"
	var q := QuadMesh.new()
	q.size = Vector2(1.0, 1.0)
	ribbon.mesh = q
	material = ShaderMaterial.new()
	material.shader = SHADER
	ribbon.material_override = material
	ribbon.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	ribbon.top_level = true
	ribbon.visible = false
	ribbon.extra_cull_margin = 16.0
	add_child(ribbon)
	target_light = _light(4.0)
	hand_light = _light(2.5)

func _light(range_m: float) -> OmniLight3D:
	var l := OmniLight3D.new()
	l.light_color = Color(1.0, 0.12, 0.08)
	l.omni_range = range_m
	l.light_energy = 0.0
	l.shadow_enabled = false
	l.top_level = true
	l.visible = false
	add_child(l)
	return l

func start(e: Enemy) -> void:
	target = e
	active = true
	ribbon.visible = true
	target_light.visible = true
	hand_light.visible = true
	_pulse_t = 0.0
	_update(0.0)

func stop() -> void:
	active = false
	target = null
	ribbon.visible = false
	target_light.visible = false
	hand_light.visible = false

## A damage tick landed on `e` (blood on the snow under it about once a second; a kill bursts).
func on_tick(e: Enemy, killed: bool) -> void:
	ticks += 1
	_bite_t = 0.12
	if feedback and is_instance_valid(e) and (ticks % 4 == 1 or killed):
		feedback.blood(e.global_position, 1.1 if killed else 0.7)

func hand_point() -> Vector3:
	if hero and hero.feel():
		return hero.feel().hand_point()
	return hero.global_position + Vector3(0, 1.0, 0) if hero else Vector3.ZERO

func _process(delta: float) -> void:
	if not active:
		return
	if target == null or not is_instance_valid(target) or hero == null:
		stop()
		return
	_pulse_t -= delta
	if _pulse_t <= 0.0:
		_pulse_t = Tuning.beam_pulse_every
		if hero.feel():
			hero.feel().play("open_vein")
	_bite_t = maxf(0.0, _bite_t - delta)
	_update(delta)

## Lays the ribbon from the target's chest to the hand, turned to face the camera.
func _update(_delta: float) -> void:
	if target == null or not is_instance_valid(target):
		return
	var a := target.global_position + Vector3(0, 1.1, 0)
	var b := hand_point()
	var along := b - a
	var len := along.length()
	if len < 0.05:
		return
	var x := along / len
	var cam_pos := camera.global_position if camera else b + Vector3(0, 10, 10)
	var to_cam := (cam_pos - (a + b) * 0.5).normalized()
	var z := (to_cam - x * to_cam.dot(x))
	if z.length() < 0.01:
		z = Vector3.UP.cross(x)
	z = z.normalized()
	var y := z.cross(x).normalized()
	ribbon.global_transform = Transform3D(Basis(x * len, y * Tuning.beam_width, z), (a + b) * 0.5)
	material.set_shader_parameter("length_m", len)
	material.set_shader_parameter("energy", Tuning.beam_glow * (1.0 + 0.6 * _bite_t / 0.12))
	material.set_shader_parameter("flow", Tuning.beam_flow)
	target_light.global_position = a
	target_light.light_energy = Tuning.beam_light * (1.0 + 0.5 * _bite_t / 0.12)
	hand_light.global_position = b
	hand_light.light_energy = Tuning.beam_light * 0.45
