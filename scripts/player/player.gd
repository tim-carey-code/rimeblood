class_name Player
extends CharacterBody3D
## The M0 player: left stick or WASD moves (camera-relative), a click on the ground walks there along the
## navmesh, the right stick or the mouse sets facing, and skill_1 casts an area burst.

signal skill_cast(center: Vector3)

const WORLD_MASK := 1

@export var model_scene: PackedScene
@export var model_scale := 2.3
@export var walk_anim := &"walk"
@export var idle_anim := &"idle"

var rig: ArpgCamera                  ## set by the arena
var scripted_stick := Vector2.ZERO   ## bench and tests: acts like the left stick when the real one is idle
var skill_requested := false         ## bench and tests: cast as soon as the cooldown allows
var path := PackedVector3Array()     ## current click-move path (empty when not click-moving)
var path_index := 0
var facing := Vector3.FORWARD        ## ground direction the model faces
var casts := 0

var _model: Node3D
var _anim: AnimationPlayer
var _cooldown := 0.0
var _mouse_pos := Vector2.ZERO
var _mouse_aim_until := -1.0
var _click_held := false
var _click_moved := false
var _retarget_timer := 0.0

func _ready() -> void:
	collision_layer = 2
	collision_mask = WORLD_MASK | 4
	if model_scene:
		_model = model_scene.instantiate()
		_model.scale = Vector3.ONE * model_scale
		add_child(_model)
		var players := _model.find_children("*", "AnimationPlayer")
		if players.size() > 0:
			_anim = players[0]
			for a: StringName in [walk_anim, idle_anim]:
				if _anim.has_animation(a):
					_anim.get_animation(a).loop_mode = Animation.LOOP_LINEAR
			_play(idle_anim)

func _play(anim: StringName) -> void:
	if _anim and _anim.has_animation(anim) and _anim.current_animation != anim:
		_anim.play(anim, 0.15)

func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventMouseMotion:
		_mouse_pos = event.position
		_mouse_aim_until = _now() + Tuning.mouse_aim_hold
		if _click_held:
			_click_moved = true
	elif event is InputEventMouseButton and event.is_action("move_click"):
		_mouse_pos = event.position
		_click_held = event.pressed
		_click_moved = false
		if event.pressed:
			move_to_screen_point(event.position)
			_mouse_aim_until = _now() + Tuning.mouse_aim_hold

func _now() -> float:
	return Time.get_ticks_msec() / 1000.0

## Ray from the camera through a screen point onto the world; returns the closest navmesh point,
## or Vector3.INF if the ray hits nothing.
func screen_to_nav_point(screen_pos: Vector2) -> Vector3:
	if not rig:
		return Vector3.INF
	var cam := rig.camera
	var from := cam.project_ray_origin(screen_pos)
	var to := from + cam.project_ray_normal(screen_pos) * 500.0
	var q := PhysicsRayQueryParameters3D.create(from, to, WORLD_MASK)
	var hit := get_world_3d().direct_space_state.intersect_ray(q)
	if hit.is_empty():
		return Vector3.INF
	return walkable_point_toward_player(hit.position)

## The navmesh point for a clicked world point. On open ground that is the point itself; on an obstacle (its
## top or side, or ground the navmesh does not cover) it is the first walkable point on the line from the
## click back to the player, i.e. the near side of the obstacle, never a point round the far side.
func walkable_point_toward_player(p: Vector3) -> Vector3:
	var map := get_world_3d().navigation_map
	var q := NavigationServer3D.map_get_closest_point(map, p)
	if Vector2(q.x - p.x, q.z - p.z).length() < 0.3 and absf(q.y - p.y) < 1.0:
		return q
	var a := Vector3(p.x, global_position.y, p.z)
	var b := global_position
	var dist := a.distance_to(b)
	var steps := maxi(1, int(dist / 0.25))
	for i in range(1, steps + 1):
		var s := a.lerp(b, float(i) / steps)
		var c := NavigationServer3D.map_get_closest_point(map, s)
		if Vector2(c.x - s.x, c.z - s.z).length() < 0.15:
			return c
	return NavigationServer3D.map_get_closest_point(map, b)

func move_to_screen_point(screen_pos: Vector2) -> bool:
	var p := screen_to_nav_point(screen_pos)
	if p == Vector3.INF:
		return false
	return move_to(p)

## Click-move to a world point along the navmesh.
func move_to(world_point: Vector3) -> bool:
	var map := get_world_3d().navigation_map
	path = NavigationServer3D.map_get_path(map, global_position, world_point, true)
	path_index = 1 if path.size() > 1 else 0
	return path.size() > 0

func _physics_process(delta: float) -> void:
	_cooldown = maxf(0.0, _cooldown - delta)
	var stick := Input.get_vector("move_left", "move_right", "move_up", "move_down", Tuning.stick_deadzone)
	if stick == Vector2.ZERO:
		stick = scripted_stick
	var move := Vector3.ZERO
	if stick != Vector2.ZERO and rig:
		path = PackedVector3Array()        # the stick always wins over a click-move
		move = rig.stick_to_ground(stick.limit_length(1.0))
	else:
		if _click_held and _click_moved:
			_retarget_timer -= delta
			if _retarget_timer <= 0.0:
				_retarget_timer = 0.15
				move_to_screen_point(_mouse_pos)
		move = _follow_path()
	velocity = move * Tuning.player_speed
	velocity.y = 0.0
	move_and_slide()
	_update_facing(move, delta)
	if move.length() > 0.05:
		_play(walk_anim)
	else:
		_play(idle_anim)
	if (Input.is_action_just_pressed("skill_1") or skill_requested or Input.is_action_pressed("skill_1")) and _cooldown <= 0.0:
		skill_requested = false
		_cooldown = Tuning.skill_cooldown
		casts += 1
		skill_cast.emit(global_position)

func _follow_path() -> Vector3:
	while path_index < path.size():
		var to := path[path_index] - global_position
		to.y = 0.0
		var last := path_index == path.size() - 1
		var arrive := Tuning.click_arrive_distance if last else 0.3
		if to.length() > arrive:
			return to.normalized()
		path_index += 1
	path = PackedVector3Array()
	return Vector3.ZERO

func _update_facing(move: Vector3, delta: float) -> void:
	var want := Vector3.ZERO
	var aim := Input.get_vector("aim_left", "aim_right", "aim_up", "aim_down", 0.3)
	if aim != Vector2.ZERO and rig:
		want = rig.stick_to_ground(aim)
	elif _now() < _mouse_aim_until and rig:
		var cam := rig.camera
		var hit: Variant = Plane(Vector3.UP, global_position.y).intersects_ray(
				cam.project_ray_origin(_mouse_pos), cam.project_ray_normal(_mouse_pos))
		if hit != null:
			want = (hit as Vector3) - global_position
			want.y = 0.0
	elif move != Vector3.ZERO:
		want = move
	if want.length() > 0.01:
		want = want.normalized()
		var a := atan2(facing.x, facing.z)
		var b := atan2(want.x, want.z)
		var t := clampf(Tuning.player_turn_speed * delta, 0.0, 1.0)
		var ang := lerp_angle(a, b, t)
		facing = Vector3(sin(ang), 0.0, cos(ang))
	if _model:
		_model.rotation.y = atan2(facing.x, facing.z)   # glTF models face +Z
