class_name ArpgCamera
extends Node3D
## Fixed high-angle ARPG camera. The rig sits on the player; the Camera3D child is placed back along the
## view ray by pitch, yaw and distance (all in Tuning). The view never rotates with the player.

@export var target: Node3D
@onready var camera: Camera3D = $Camera3D

func _ready() -> void:
	top_level = true
	# Moved in _process, so it must not be physics-interpolated itself; it follows the target's
	# interpolated transform instead.
	physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	apply_tuning()
	snap()

func apply_tuning() -> void:
	var pitch := deg_to_rad(Tuning.camera_pitch_deg)
	rotation = Vector3(0.0, deg_to_rad(Tuning.camera_yaw_deg), 0.0)
	camera.position = Vector3(0.0, sin(pitch), cos(pitch)) * Tuning.camera_distance
	camera.rotation = Vector3(-pitch, 0.0, 0.0)
	camera.fov = Tuning.camera_fov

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
	if not target:
		return
	var goal := target.get_global_transform_interpolated().origin
	if Tuning.camera_follow_speed <= 0.0:
		global_position = goal
	else:
		global_position = global_position.lerp(goal, 1.0 - exp(-Tuning.camera_follow_speed * delta))
