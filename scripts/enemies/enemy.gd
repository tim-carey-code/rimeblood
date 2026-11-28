class_name Enemy
extends CharacterBody3D
## One crowd enemy. It has no _process or _physics_process of its own: the Crowd ticks every enemy in one
## loop (animation, AI, movement), which is both cheaper and what the M0 bench measures.

enum State { CHASE, ATTACK }

var def: EnemyDef
var crowd: Node                       ## the Crowd that owns this enemy
var model: Node3D
var anim_player: AnimationPlayer
var anim_tree: AnimationTree
var health := 0.0
var state := State.CHASE
var agent := RID()                    ## NavigationServer3D avoidance agent
var path := PackedVector3Array()
var path_index := 0
var repath_timer := 0.0
var desired_velocity := Vector3.ZERO
var safe_velocity := Vector3.ZERO
var facing := Vector3.FORWARD
# Crowd LOD bookkeeping.
var phase := 0                        ## stagger slot for reduced-rate updates
var lod_every := 1                    ## animation and AI run every Nth frame (1 = every frame)
var anim_acc := 0.0
var ai_acc := 0.0
var tier := 0                         ## 0 = skinned skeleton, 1 = vertex-animated MultiMesh instance
var anim_advances := 0                ## times this enemy's animation was advanced (tests)
var vat_offset := 0.0
var alive := true

func setup(enemy_def: EnemyDef, owner_crowd: Node, use_tree: bool, merge: bool) -> void:
	def = enemy_def
	crowd = owner_crowd
	collision_layer = 4
	collision_mask = 1 | 2
	set_process(false)
	set_physics_process(false)
	var shape := CollisionShape3D.new()
	var capsule := CapsuleShape3D.new()
	capsule.radius = def.get_radius()
	capsule.height = 1.7
	shape.shape = capsule
	shape.position.y = 0.85
	add_child(shape)
	model = def.model_scene.instantiate()
	model.name = "Model"
	model.scale = Vector3.ONE * def.model_scale
	add_child(model)
	if merge:
		ModelPrep.merge_skinned(model, def.model_scene.resource_path)
	anim_player = model.find_children("*", "AnimationPlayer")[0]
	anim_player.callback_mode_process = AnimationMixer.ANIMATION_CALLBACK_MODE_PROCESS_MANUAL
	for a: StringName in [def.walk_anim, def.attack_anim]:
		anim_player.get_animation(a).loop_mode = Animation.LOOP_LINEAR
	if use_tree:
		anim_tree = AnimationTree.new()
		anim_tree.name = "AnimationTree"
		anim_tree.tree_root = crowd.shared_tree_root(def)
		model.add_child(anim_tree)
		anim_tree.anim_player = anim_tree.get_path_to(anim_player)
		anim_tree.callback_mode_process = AnimationMixer.ANIMATION_CALLBACK_MODE_PROCESS_MANUAL
		anim_tree.active = true
	health = def.get_health()
	vat_offset = randf() * 2.0

func _ready() -> void:
	agent = NavigationServer3D.agent_create()
	NavigationServer3D.agent_set_map(agent, get_world_3d().navigation_map)
	NavigationServer3D.agent_set_radius(agent, def.get_radius())
	NavigationServer3D.agent_set_max_speed(agent, def.get_speed())
	NavigationServer3D.agent_set_neighbor_distance(agent, 3.0)
	NavigationServer3D.agent_set_max_neighbors(agent, 8)
	NavigationServer3D.agent_set_time_horizon_agents(agent, 0.6)
	NavigationServer3D.agent_set_avoidance_enabled(agent, Tuning.enemy_avoidance)
	NavigationServer3D.agent_set_avoidance_callback(agent, _on_safe_velocity)
	NavigationServer3D.agent_set_position(agent, global_position)
	_set_anim(def.walk_anim)
	advance_anim(0.0)

func _exit_tree() -> void:
	if agent.is_valid():
		NavigationServer3D.free_rid(agent)
		agent = RID()

func _on_safe_velocity(v: Vector3) -> void:
	safe_velocity = v
	crowd.last_avoidance_cb_us = Time.get_ticks_usec()   # the bench times the navigation server step with this

func current_anim() -> StringName:
	return def.attack_anim if state == State.ATTACK else def.walk_anim

func _set_anim(anim: StringName) -> void:
	var speed := def.walk_anim_speed if anim == def.walk_anim else 1.0
	if anim_tree:
		anim_tree.set("parameters/state/transition_request", "attack" if anim == def.attack_anim else "walk")
	elif anim_player.current_animation != anim:
		anim_player.play(anim, 0.15, speed)

func advance_anim(dt: float) -> void:
	anim_advances += 1
	if anim_tree:
		anim_tree.advance(dt)
	else:
		anim_player.advance(dt)

## AI decision step: pick chase or attack and the wanted velocity. Path queries are timed by the crowd.
func ai_tick(dt: float, target: Vector3, map: RID) -> int:
	var queries := 0
	var to := target - global_position
	to.y = 0.0
	var dist := to.length()
	var new_state := State.ATTACK if dist <= Tuning.enemy_attack_range else State.CHASE
	if new_state != state:
		state = new_state
		_set_anim(current_anim())
	if state == State.ATTACK:
		desired_velocity = Vector3.ZERO
		if dist > 0.01:
			facing = to / dist
	else:
		repath_timer -= dt
		if repath_timer <= 0.0 or path_index >= path.size():
			repath_timer = Tuning.enemy_repath_interval * lod_every
			var t0 := Time.get_ticks_usec()
			path = NavigationServer3D.map_get_path(map, global_position, target, true)
			crowd.nav_query_us += Time.get_ticks_usec() - t0
			path_index = 1 if path.size() > 1 else 0
			queries += 1
		desired_velocity = _steer() * def.get_speed()
	if Tuning.enemy_avoidance:
		NavigationServer3D.agent_set_velocity(agent, desired_velocity)
	else:
		safe_velocity = desired_velocity
	return queries

func _steer() -> Vector3:
	while path_index < path.size():
		var to := path[path_index] - global_position
		to.y = 0.0
		if to.length() > 0.4:
			return to.normalized()
		path_index += 1
	return Vector3.ZERO

## Move step. `physics` false = cheap kinematic step along the path (far LOD), no collision.
func move_tick(dt: float, physics: bool) -> void:
	var v := safe_velocity if state == State.CHASE else Vector3.ZERO
	v.y = 0.0
	if physics:
		velocity = v
		move_and_slide()
	else:
		global_position += v * dt
	NavigationServer3D.agent_set_position(agent, global_position)
	var flat := v
	if flat.length() > 0.2:
		facing = facing.lerp(flat.normalized(), clampf(10.0 * dt, 0.0, 1.0)).normalized()
	model.rotation.y = atan2(facing.x, facing.z)

func take_hit(damage: float) -> bool:
	if not alive:
		return false
	health -= damage
	if health <= 0.0:
		alive = false
		return true
	return false

## Reset for reuse by the pool (bench respawns instead of freeing).
func respawn_at(pos: Vector3) -> void:
	global_position = pos
	reset_physics_interpolation()
	health = def.get_health()
	alive = true
	state = State.CHASE
	path = PackedVector3Array()
	repath_timer = 0.0
	safe_velocity = Vector3.ZERO
	desired_velocity = Vector3.ZERO
	_set_anim(def.walk_anim)
	NavigationServer3D.agent_set_position(agent, pos)
	NavigationServer3D.agent_set_velocity_forced(agent, Vector3.ZERO)
