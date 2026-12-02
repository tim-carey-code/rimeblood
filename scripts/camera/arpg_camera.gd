class_name ArpgCamera
extends Node3D
## Fixed high-angle ARPG camera. The rig sits on the player; the Camera3D child is placed back along the
## view ray by pitch, yaw and distance (all in Tuning). The view never rotates with the player.
## The close view (Diablo IV style, `toggle_close()`) eases the camera in along a lower angle to aim at the hero's
## chest, then back out; the rig itself stays on the hero's feet, so ground directions never change.

@export var target: Node3D
@onready var camera: Camera3D = $Camera3D

var close := false                    ## the close view is on (or easing in)
var close_blend := 0.0                ## 0 the normal view .. 1 the close view (linear; eased when applied)

func _ready() -> void:
	top_level = true
	# Moved in _process, so it must not be physics-interpolated itself; it follows the target's
	# interpolated transform instead.
	physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	apply_tuning()
	snap()

func apply_tuning() -> void:
	var k := smoothstep(0.0, 1.0, close_blend)
	var pitch := deg_to_rad(lerpf(Tuning.camera_pitch_deg, Tuning.camera_close_pitch_deg, k))
	var dist := lerpf(Tuning.camera_distance, Tuning.camera_close_distance, k)
	var aim := lerpf(Tuning.camera_aim_height, Tuning.camera_close_aim_height, k)
	rotation = Vector3(0.0, deg_to_rad(Tuning.camera_yaw_deg), 0.0)
	camera.position = Vector3(0.0, aim, 0.0) + Vector3(0.0, sin(pitch), cos(pitch)) * dist
	camera.rotation = Vector3(-pitch, 0.0, 0.0)
	camera.fov = lerpf(Tuning.camera_fov, Tuning.camera_close_fov, k)

## Toggles the close view; the camera eases there over Tuning.camera_zoom_time.
func toggle_close() -> void:
	set_close(not close)

func set_close(on: bool, instant := false) -> void:
	close = on
	if instant:
		close_blend = 1.0 if on else 0.0
		apply_tuning()

## The close view is fully in or fully out (not easing).
func zoom_settled() -> bool:
	return close_blend == (1.0 if close else 0.0)

## Screen "up" on the ground plane (unit vector).
func ground_forward() -> Vector3:
	return -global_transform.basis.z

## Screen "right" on the ground plane (unit vector).
func ground_right() -> Vector3:
	return global_transform.basis.x

## A stick vector (x right, y down, like Input.get_vector) turned into a ground direction.
func stick_to_ground(v: Vector2) -> Vector3:
	return ground_right() * v.x - ground_forward() * v.y

func snap() -> void:
	if target:
		global_position = target.global_position

func _process(delta: float) -> void:
	var want := 1.0 if close else 0.0
	if close_blend != want:
		# Real time: hit-stop slows Engine.time_scale, and the push in should not stall with it.
		var real := delta / maxf(Engine.time_scale, 0.01)
		close_blend = move_toward(close_blend, want, real / maxf(Tuning.camera_zoom_time, 0.001))
		apply_tuning()
	if not target:
		return
	var goal := target.get_global_transform_interpolated().origin
	if Tuning.camera_follow_speed <= 0.0:
		global_position = goal
	else:
		global_position = global_position.lerp(goal, 1.0 - exp(-Tuning.camera_follow_speed * delta))
