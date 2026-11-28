class_name EnemyDef
extends Resource
## Data for one enemy type (data/enemies/*.tres). Numbers here override Tuning defaults where set (> 0).

@export var id := &""
@export var model_scene: PackedScene
@export var model_scale := 1.0
@export var walk_anim := &""
@export var walk_anim_speed := 1.0     ## playback speed so the feet roughly match the move speed
@export var attack_anim := &""
@export var health := 0.0
@export var speed := 0.0
@export var radius := 0.0
## Baked vertex animation for the far tier (written by tools/bake_vat.gd).
@export_file("*.res") var vat_path := ""

func get_health() -> float:
	return health if health > 0.0 else Tuning.enemy_health

func get_speed() -> float:
	return speed if speed > 0.0 else Tuning.enemy_speed

func get_radius() -> float:
	return radius if radius > 0.0 else Tuning.enemy_radius
