class_name AreaBurst
extends Node3D
## The M0 test skill: a blood burst around the caster that hits every enemy in Tuning.skill_radius and plays
## a pooled particle effect. Placeholder for the Leechwright's real skills (M1).

const POOL_SIZE := 6

@export var crowd: Crowd
var bursts_played := 0
var last_hits := 0
var _pool: Array[GPUParticles3D] = []
var _next := 0

func _ready() -> void:
	var scene: PackedScene = preload("res://scenes/fx/burst.tscn")
	for i in POOL_SIZE:
		var p: GPUParticles3D = scene.instantiate()
		p.top_level = true
		add_child(p)
		_pool.append(p)

func cast(center: Vector3) -> int:
	last_hits = crowd.apply_area_hit(center, Tuning.skill_radius, Tuning.skill_damage) if crowd else 0
	var p := _pool[_next]
	_next = (_next + 1) % _pool.size()
	p.global_position = center + Vector3(0, 0.6, 0)
	p.restart()
	p.emitting = true
	bursts_played += 1
	return last_hits
