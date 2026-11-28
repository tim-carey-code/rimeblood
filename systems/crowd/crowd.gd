class_name Crowd
extends Node3D
## Owns and ticks every enemy. The crowd tricks from the 3D brief (section 7) are toggles:
##   anim_mode  PLAYER = one AnimationPlayer per enemy (trick a), TREE = AnimationTree per enemy (trick a,
##              heavier variant), OFF = no animation at all (reference row only)
##   lod        trick b: animation and AI update every 2nd/4th frame by distance, every 8th off-screen,
##              and far enemies move kinematically along their path instead of with move_and_slide
##   vat        trick c: enemies beyond Tuning.vat_distance are hidden and drawn by one vertex-animated
##              MultiMesh; near ones keep their skeletons
## Presets (bench and the F2 key): "a", "a_tree", "b" (a + lod), "c" (a + lod + vat), "c_only" (a + vat), "off".

enum AnimMode { PLAYER, TREE, OFF }

const PRESETS := {
	"a": {"anim": AnimMode.PLAYER, "lod": false, "vat": false},
	"a_tree": {"anim": AnimMode.TREE, "lod": false, "vat": false},
	"b": {"anim": AnimMode.PLAYER, "lod": true, "vat": false},
	"c": {"anim": AnimMode.PLAYER, "lod": true, "vat": true},
	"c_only": {"anim": AnimMode.PLAYER, "lod": false, "vat": true},
	"off": {"anim": AnimMode.OFF, "lod": false, "vat": false},
}
const VAT_PAD_MIN := Vector3(-1.5, -0.2, -1.5)   ## one baked character's extent round its origin
const VAT_PAD_SIZE := Vector3(3.0, 2.7, 3.0)
const PRESET_ORDER := ["a", "a_tree", "b", "c", "c_only", "off"]

signal enemy_died(enemy: Enemy)

@export var def: EnemyDef
@export var merge_meshes := true      ## merge each model's skinned parts into one mesh instance
var anim_mode := AnimMode.PLAYER
var lod := false
var vat := false
var preset := "a"
var respawn := false                  ## bench: killed enemies come back at the spawn ring
var spawn_ring := Vector2(22.0, 34.0) ## min and max spawn distance from the player
var player: Node3D
var camera: Camera3D
var enemies: Array[Enemy] = []
var kills := 0
var frame := 0
var skinned_count := 0
var vat_count := 0                    ## enemies in the far tier (on screen or not)
var vat_drawn := 0                    ## far-tier enemies on screen, i.e. MultiMesh instances drawn
# Per-frame timings (microseconds), read by the bench after each frame.
var anim_us := 0
var ai_us := 0
var move_us := 0
var vat_us := 0
var nav_query_us := 0                 ## added to by Enemy.ai_tick
var nav_queries := 0
var last_avoidance_cb_us := 0         ## when the navigation server last delivered an avoidance result

var _tree_roots := {}
var _vat_data: VatData
var _mm_instance: MultiMeshInstance3D
var _mm: MultiMesh
var _mm_buffer := PackedFloat32Array()
var _rng := RandomNumberGenerator.new()
var _frustum: Array[Plane] = []
var _spawn_index := 0

func _ready() -> void:
	_rng.seed = 7
	process_priority = 10
	process_physics_priority = 10

func set_preset(name: String) -> void:
	var p: Dictionary = PRESETS[name]
	preset = name
	lod = p.lod
	vat = p.vat
	var mode: AnimMode = p.anim
	if mode != anim_mode:
		var had_tree := anim_mode == AnimMode.TREE
		anim_mode = mode
		if had_tree or mode == AnimMode.TREE:
			for e in enemies:
				_rebuild_animator(e)
	if vat:
		_ensure_vat()
	if not vat:
		for e in enemies:
			_set_tier(e, 0)
		if _mm:
			_mm.visible_instance_count = 0
		vat_drawn = 0
	if not lod:
		for e in enemies:
			e.lod_every = 1

func next_preset() -> String:
	var i := PRESET_ORDER.find(preset)
	set_preset(PRESET_ORDER[(i + 1) % PRESET_ORDER.size()])
	return preset

func describe() -> String:
	var anim: String = ["AnimationPlayer", "AnimationTree", "no animation"][anim_mode]
	var parts := [anim]
	if lod:
		parts.append("LOD")
	if vat:
		parts.append("VAT far tier")
	return "%s (%s)" % [preset, " + ".join(parts)]

## Shared AnimationTree graph per enemy type: a Transition node between walk and attack.
func shared_tree_root(d: EnemyDef) -> AnimationNode:
	if _tree_roots.has(d.id):
		return _tree_roots[d.id]
	var bt := AnimationNodeBlendTree.new()
	var walk := AnimationNodeAnimation.new()
	walk.animation = d.walk_anim
	var attack := AnimationNodeAnimation.new()
	attack.animation = d.attack_anim
	var tr := AnimationNodeTransition.new()
	tr.xfade_time = 0.15
	tr.input_count = 2
	tr.set_input_name(0, "walk")
	tr.set_input_name(1, "attack")
	bt.add_node("walk", walk, Vector2(0, 0))
	bt.add_node("attack", attack, Vector2(0, 150))
	bt.add_node("state", tr, Vector2(250, 50))
	bt.connect_node("state", 0, "walk")
	bt.connect_node("state", 1, "attack")
	bt.connect_node("output", 0, "state")
	_tree_roots[d.id] = bt
	return bt

func _rebuild_animator(e: Enemy) -> void:
	if e.anim_tree:
		e.anim_tree.queue_free()
		e.anim_tree = null
	if anim_mode == AnimMode.TREE:
		var t := AnimationTree.new()
		t.tree_root = shared_tree_root(e.def)
		e.model.add_child(t)
		t.anim_player = t.get_path_to(e.anim_player)
		t.callback_mode_process = AnimationMixer.ANIMATION_CALLBACK_MODE_PROCESS_MANUAL
		e.anim_player.stop()
		e.anim_tree = t
		t.active = true
	else:
		e.anim_player.play(e.current_anim(), 0.0, e.def.walk_anim_speed if e.current_anim() == e.def.walk_anim else 1.0)
	e.advance_anim(0.0)

func spawn(count: int) -> void:
	for i in count:
		var e := Enemy.new()
		e.name = "Enemy%d" % _spawn_index
		e.phase = _spawn_index % 8
		_spawn_index += 1
		e.setup(def, self, anim_mode == AnimMode.TREE, merge_meshes)
		e.position = _spawn_point()
		add_child(e)
		e.reset_physics_interpolation()
		enemies.append(e)
	if _mm:
		_resize_multimesh()

func clear() -> void:
	for e in enemies:
		e.queue_free()
	enemies.clear()

func _spawn_point() -> Vector3:
	return pick_spawn_point()

## A random point in the spawn ring round the player that is on the navmesh AND reachable from the player
## (a path ends on it), with the feet on the floor. Falls back to the player's own navmesh point.
func pick_spawn_point() -> Vector3:
	var center := player.global_position if player else Vector3.ZERO
	var map := get_world_3d().navigation_map
	var home := NavigationServer3D.map_get_closest_point(map, center)
	for attempt in 12:
		var ang := _rng.randf() * TAU
		var r := _rng.randf_range(spawn_ring.x, spawn_ring.y)
		var p := center + Vector3(cos(ang) * r, 0.0, sin(ang) * r)
		var q := NavigationServer3D.map_get_closest_point(map, p)
		if Vector2(q.x - p.x, q.z - p.z).length() >= 1.0:
			continue
		var path := NavigationServer3D.map_get_path(map, home, q, true)
		if path.size() > 0 and path[path.size() - 1].distance_to(q) < 0.5:
			return _ground(q)
	return _ground(home)

## Navmesh points sit a little above the floor (Recast cell height); put the feet on the ground.
func _ground(p: Vector3) -> Vector3:
	var q := PhysicsRayQueryParameters3D.create(p + Vector3.UP * 2.0, p + Vector3.DOWN * 3.0, 1)
	var hit := get_world_3d().direct_space_state.intersect_ray(q)
	return hit.position if hit else p

## Area hit from the player's skill. Returns how many enemies it hit.
func apply_area_hit(center: Vector3, radius: float, damage: float) -> int:
	var hits := 0
	var r2 := radius * radius
	for e: Enemy in enemies.duplicate():
		var d := e.global_position - center
		d.y = 0.0
		if d.length_squared() <= r2:
			hits += 1
			if e.take_hit(damage):
				_on_killed(e)
	return hits

func _on_killed(e: Enemy) -> void:
	kills += 1
	enemy_died.emit(e)
	if respawn:
		e.respawn_at(_spawn_point())
		e.alive = true
	else:
		enemies.erase(e)
		e.queue_free()

# --- Per-frame work -------------------------------------------------------------------------------

func _process(delta: float) -> void:
	frame += 1
	var t0 := Time.get_ticks_usec()
	var center := player.global_position if player else Vector3.ZERO
	var near2 := Tuning.lod_near * Tuning.lod_near
	var mid2 := Tuning.lod_mid * Tuning.lod_mid
	var vat_far2 := Tuning.vat_distance * Tuning.vat_distance
	var vat_near := maxf(0.0, Tuning.vat_distance - Tuning.vat_hysteresis)
	var vat_near2 := vat_near * vat_near
	skinned_count = 0
	vat_count = 0
	_frustum = camera.get_frustum() if camera else ([] as Array[Plane])
	for e in enemies:
		var d2 := center.distance_squared_to(e.global_position)
		if vat:
			if e.tier == 0 and d2 > vat_far2:
				_set_tier(e, 1)
			elif e.tier == 1 and d2 < vat_near2:
				_set_tier(e, 0)
		if lod:
			var every := 1
			if d2 > mid2:
				every = 4
			elif d2 > near2:
				every = 2
			if every < Tuning.lod_offscreen_every and not in_view(e.global_position):
				every = Tuning.lod_offscreen_every
			e.lod_every = every
		if e.tier == 1:
			vat_count += 1
			continue
		skinned_count += 1
		if anim_mode == AnimMode.OFF:
			continue
		e.anim_acc += delta
		if not lod or (frame + e.phase) % e.lod_every == 0:
			e.advance_anim(e.anim_acc)
			e.anim_acc = 0.0
	var t1 := Time.get_ticks_usec()
	anim_us = t1 - t0
	if vat and _mm:
		_update_multimesh()
	vat_us = Time.get_ticks_usec() - t1

func _physics_process(delta: float) -> void:
	nav_query_us = 0
	nav_queries = 0
	var map := get_world_3d().navigation_map
	if NavigationServer3D.map_get_iteration_id(map) == 0:
		ai_us = 0
		move_us = 0
		return
	var target := player.global_position if player else Vector3.ZERO
	var t0 := Time.get_ticks_usec()
	for e in enemies:
		e.ai_acc += delta
		if not lod or not Tuning.lod_ai_scale or (frame + e.phase) % e.lod_every == 0:
			nav_queries += e.ai_tick(e.ai_acc, target, map)
			e.ai_acc = 0.0
	var t1 := Time.get_ticks_usec()
	ai_us = t1 - t0 - nav_query_us
	for e in enemies:
		e.move_tick(delta, not lod or e.lod_every == 1)
	move_us = Time.get_ticks_usec() - t1

# --- Far tier (trick c) ---------------------------------------------------------------------------

func _ensure_vat() -> void:
	if _mm:
		return
	if def.vat_path == "" or not ResourceLoader.exists(def.vat_path):
		push_warning("Crowd: no baked VAT for %s (run tools/bake_vat.gd); far tier disabled" % def.id)
		vat = false
		return
	_vat_data = load(def.vat_path)
	var mat := ShaderMaterial.new()
	mat.shader = preload("res://systems/crowd/vat.gdshader")
	mat.set_shader_parameter("vat_pos", _vat_data.pos_tex)
	mat.set_shader_parameter("vat_nrm", _vat_data.nrm_tex)
	mat.set_shader_parameter("albedo_tex", _vat_data.albedo)
	mat.set_shader_parameter("fps", _vat_data.fps)
	_mm = MultiMesh.new()
	_mm.transform_format = MultiMesh.TRANSFORM_3D
	_mm.use_custom_data = true
	_mm.mesh = _vat_data.mesh
	_mm_instance = MultiMeshInstance3D.new()
	_mm_instance.name = "VatCrowd"
	_mm_instance.multimesh = _mm
	_mm_instance.material_override = mat
	_mm_instance.top_level = true
	_mm_instance.physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	_mm_instance.custom_aabb = AABB(Vector3.ZERO, Vector3.ONE * 0.01)   # tightened every frame to the drawn instances
	add_child(_mm_instance)
	_resize_multimesh()

func _resize_multimesh() -> void:
	var cap := maxi(enemies.size(), 1)
	if _mm.instance_count != cap:
		_mm.instance_count = cap
		_mm_buffer.resize(cap * 16)
	_mm.visible_instance_count = 0

## True if a character standing at `p` (about 2 m tall) can be on screen. Frustum planes face outward.
func in_view(p: Vector3, radius := 1.3) -> bool:
	var c := p + Vector3(0.0, 1.0, 0.0)
	for plane in _frustum:
		if plane.distance_to(c) > radius:
			return false
	return true

func vat_data() -> VatData:
	return _vat_data

func multimesh() -> MultiMesh:
	return _mm

func multimesh_instance() -> MultiMeshInstance3D:
	return _mm_instance

func _set_tier(e: Enemy, t: int) -> void:
	if e.tier == t:
		return
	e.tier = t
	e.model.visible = t == 0
	if t == 0 and anim_mode != AnimMode.OFF:
		e.advance_anim(e.anim_acc)
		e.anim_acc = 0.0

func _update_multimesh() -> void:
	if _mm.instance_count < enemies.size():
		_resize_multimesh()
	var k := 0
	var buf := _mm_buffer
	var lo := Vector3(INF, INF, INF)
	var hi := Vector3(-INF, -INF, -INF)
	for e in enemies:
		if e.tier != 1 or not in_view(e.global_position):
			continue   # off-screen far enemies are not drawn at all (one AABB covers the whole MultiMesh)
		var xf := e.get_global_transform_interpolated() * e.model.transform
		var b := xf.basis
		var o := k * 16
		buf[o] = b.x.x; buf[o + 1] = b.y.x; buf[o + 2] = b.z.x; buf[o + 3] = xf.origin.x
		buf[o + 4] = b.x.y; buf[o + 5] = b.y.y; buf[o + 6] = b.z.y; buf[o + 7] = xf.origin.y
		buf[o + 8] = b.x.z; buf[o + 9] = b.y.z; buf[o + 10] = b.z.z; buf[o + 11] = xf.origin.z
		lo = lo.min(xf.origin)
		hi = hi.max(xf.origin)
		var anim := e.current_anim()
		var c := _vat_data.clip(anim)
		buf[o + 12] = c.x
		buf[o + 13] = c.y
		buf[o + 14] = e.vat_offset
		buf[o + 15] = e.def.walk_anim_speed if anim == e.def.walk_anim else 1.0
		k += 1
	_mm_buffer = buf
	_mm.buffer = buf
	_mm.visible_instance_count = k
	vat_drawn = k
	# A tight box round the drawn instances (plus one character's animated extent), so the batch is culled
	# from views and shadow passes it is not in, instead of a fixed box covering the whole level.
	if k > 0:
		_mm_instance.custom_aabb = AABB(lo + VAT_PAD_MIN, hi - lo + VAT_PAD_SIZE)
	else:
		_mm_instance.custom_aabb = AABB(Vector3.ZERO, Vector3.ONE * 0.01)
