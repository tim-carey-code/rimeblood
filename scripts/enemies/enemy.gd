class_name Enemy
extends CharacterBody3D
## One crowd body: a hostile monster or one of the hero's Thralls (team ALLY). It has no _process or
## _physics_process of its own: the Crowd ticks every body in one loop (animation, AI, movement), which is
## both cheaper and what the bench measures.
## Minimal AI (M1a): wait at home until the hero comes near (the pack wakes together), path to the target,
## wind up a readable tell (the attack clip plus a cold glow), land the hit if the target is still in reach,
## recover, repeat. Death plays the death clip, then the body becomes a static corpse (Crowd/Corpses).

enum State { IDLE, CHASE, WINDUP, RECOVER, DYING, RISING }
enum Team { HOSTILE, ALLY }

const LAYER_WORLD := 1
const LAYER_PLAYER := 2
const LAYER_HOSTILE := 4
const LAYER_ALLY := 8
const LAYER_WALL := 16                ## M4b: Spine Wall stops hostiles only

var def: EnemyDef
var crowd: Node                       ## the Crowd that owns this body
var model: Node3D
var mesh: MeshInstance3D              ## the (merged) skinned mesh, for tint, tell glow and hit flash
var anim_player: AnimationPlayer
var anim_tree: AnimationTree
var team := Team.HOSTILE
var variant := "normal"               ## normal, champion, unique, minion (a unique's pack)
var level := 0                        ## monster level; 0 = the bench's fixed life
var affixes: Array[String] = []
var display_name := ""
var pack := -1                        ## spawn pack id: a pack wakes together
var summoned := false                 ## boss-summoned: counts for nothing towards the potion refill
var health := 0.0
var max_health := 0.0
var hit_damage := 0.0
var hit_roll := Vector2.ZERO          ## > 0: each blow rolls in this range (Thralls: 5–9 × rank)
var move_speed := 0.0
var xp_value := 0.0
var state := State.CHASE
var aggro := true                     ## false: waits at home until the hero comes close
var home := Vector3.ZERO
var returning := false                ## walking home after the hero died
var react_t := 0.0                    ## s left before a woken body starts moving (EnemyDef.wake_delay)
var foe: Node3D                       ## what it attacks (hero, Thrall or, for Thralls, a hostile)
var agent := RID()                    ## NavigationServer3D avoidance agent
var path := PackedVector3Array()
var path_index := 0
var path_goal := Vector3.INF
var repath_timer := 0.0
var desired_velocity := Vector3.ZERO
var safe_velocity := Vector3.ZERO
var facing := Vector3.FORWARD
var state_t := 0.0                    ## time spent in the current state
var attack_cd := 0.0
var lunge_t := 0.0
var lunge_cd := 0.0
var slow_t := 0.0
var slow := 0.0
var flash_t := 0.0                    ## hit flash time left (the Crowd restores the material)
var last_attacker: Node3D             ## for Thralls: who hit them or the hero
var retarget_t := 0.0
var shattering_t := -1.0              ## Shattering affix: time until the death shards land
# Crowd LOD bookkeeping.
var phase := 0                        ## stagger slot for reduced-rate updates
var lod_every := 1                    ## animation and AI run every Nth frame (1 = every frame)
var anim_acc := 0.0
var ai_acc := 0.0
var tier := 0                         ## 0 = skinned skeleton, 1 = vertex-animated MultiMesh instance
var anim_advances := 0                ## times this enemy's animation was advanced (tests)
var strikes := 0                      ## hits landed (tests)
var vat_offset := 0.0
var alive := true
var shield := 0.0                     ## M4a: a Rime-Caller's ice shield (absorbs this much, then breaks)
var shield_t := 0.0                   ## seconds the shield has left
var cast_at := Vector3.INF            ## M4a: where a caster's shard is aimed (fixed at the start of its tell)
var shards := 0                       ## shards thrown (tests)
var shields_given := 0                ## shields put on allies (tests)
var _shield_cd := 0.0
var brain: RefCounted                 ## M4b: a boss's fight (SledgeHound); its ai_tick runs the brain instead
# Gorge (a Thrall eating a corpse; LeechwrightSkills runs the feast and its rules): the Thrall walks to `feed_at`,
# crouches over it while `eating`, then is fed: +`fed_bonus` to its blows for `fed_t` s (Crowd.enemy_strike).
var feed_at := Vector3.INF            ## the corpse it walks to (INF = not feeding)
var eating := false
var fed_t := 0.0
var fed_bonus := 0.0
var drive := false                    ## M4b: move at desired_velocity as set (a boss's charge), not the avoidance result
# World events (owner-approved plan, 2026-12-03): an event ally (team ALLY, kept apart from the Thralls: Crowd.thrall_count)
# fights inside its event's circle, is downed at 0 life instead of dying (the hero raises it), and walks off at the end.
var guest := ""                       ## "" = not an event ally; "fight" (fights beside the hero) or "flee" (walks away)
var downed := false                   ## an event ally at 0 life: kneels, out of the fight until raised
var guard_at := Vector3.ZERO          ## the event's point: an event ally stays within guard_r of it
var guard_r := 16.0
var leave_to := Vector3.INF           ## an event ally walking off (the Crowd's owner removes it when it arrives)
var _mats: Array = []                 ## [base, tell, hit] shared materials for this family and variant (+ dying, at night)
var _mat_state := 0

func setup(enemy_def: EnemyDef, owner_crowd: Node, use_tree: bool, merge: bool, opts := {}) -> void:
	def = enemy_def
	crowd = owner_crowd
	team = opts.get("team", Team.HOSTILE)
	variant = opts.get("variant", "normal")
	level = opts.get("level", 0)
	var aff: Array = opts.get("affixes", [])
	for a in aff:
		affixes.append(str(a))
	pack = opts.get("pack", -1)
	summoned = opts.get("summoned", false)
	aggro = opts.get("aggro", true)
	display_name = opts.get("name", "")
	set_process(false)
	set_physics_process(false)
	_apply_layers()
	var shape := CollisionShape3D.new()
	shape.name = "Shape"
	var capsule := CapsuleShape3D.new()
	capsule.radius = def.get_radius() * (1.1 if variant == "champion" else 1.0)
	capsule.height = maxf(1.7, capsule.radius * 2.0 + 0.2)
	shape.shape = capsule
	shape.position.y = 0.85
	add_child(shape)
	model = def.model_scene.instantiate()
	model.name = "Model"
	var s := def.model_scale * _size_mult()
	model.scale = Vector3.ONE * s
	add_child(model)
	_mats = crowd.materials_for(def, variant) if crowd.has_method("materials_for") else []
	if merge:
		# One material over the whole body: its surfaces merged into one (Tuning.enemy_one_surface; same pixels).
		mesh = ModelPrep.merge_skinned(model, def.model_scene.resource_path, _mats.size() >= 3 and Tuning.enemy_one_surface)
	if mesh == null:
		var parts := ModelPrep.skinned_parts(model)
		mesh = parts[0] if parts.size() > 0 else null
	if def.front_block > 0.0:
		_add_shield()
	anim_player = MixamoClips.player(model, def.model_scene.resource_path)   # + Skarrow's Mixamo clips or stand-ins (never committed)
	anim_player.callback_mode_process = AnimationMixer.ANIMATION_CALLBACK_MODE_PROCESS_MANUAL
	# The clips are shared by every enemy of the family: setting loop_mode again (even to the same value) marks them
	# changed, which clears every AnimationPlayer's caches, so the next frame rebuilt them all (perf/world-frames: the
	# Drift Road hitches). Set once, when it differs.
	for a: StringName in [def.walk_anim, def.idle_anim]:
		if a != &"" and anim_player.has_animation(a) and anim_player.get_animation(a).loop_mode != Animation.LOOP_LINEAR:
			anim_player.get_animation(a).loop_mode = Animation.LOOP_LINEAR
	if use_tree:
		set_loop_once(anim_player.get_animation(def.attack_anim))
		anim_tree = AnimationTree.new()
		anim_tree.name = "AnimationTree"
		anim_tree.tree_root = crowd.shared_tree_root(def)
		model.add_child(anim_tree)
		anim_tree.anim_player = anim_tree.get_path_to(anim_player)
		anim_tree.callback_mode_process = AnimationMixer.ANIMATION_CALLBACK_MODE_PROCESS_MANUAL
		anim_tree.active = true
	max_health = def.life_at(level, variant)
	health = max_health
	hit_damage = def.hit_at(level, variant)
	move_speed = def.get_speed() * _speed_mult()
	var vm: Dictionary = Rules.VARIANTS[variant]
	xp_value = (5.0 + 3.0 * maxi(level, 1)) * def.xp_mult * (def.boss_xp if variant == "boss" and def.boss_xp > 0.0 else float(vm.xp))
	if _mats.size() >= 3 and mesh:
		mesh.material_override = _mats[0]
	vat_offset = randf() * 2.0
	if team == Team.ALLY or not aggro or def.inert:
		state = State.IDLE

## Sets a shared clip to loop only when it does not already (any write emits `changed`, which clears the caches of every
## AnimationPlayer using it: perf/world-frames).
static func set_loop_once(a: Animation) -> void:
	if a != null and a.loop_mode != Animation.LOOP_LINEAR:
		a.loop_mode = Animation.LOOP_LINEAR

## M4c: the Barrow-Kin's shield: a round iron-rimmed board on the left hand (looks only; the block is a rule in
## Crowd.damage_enemy, by the projectile's direction).
static var _shield_mesh: Mesh
var blocked := 0                      ## projectile hits its shield took (tests)
var struck := 0                       ## blows that reached it, a fully shielded one too (the re-seal beam)
func _add_shield() -> void:
	var skel := model.find_children("*", "Skeleton3D")
	if skel.is_empty() or (skel[0] as Skeleton3D).find_bone(String(def.shield_bone)) < 0:
		return
	var att := BoneAttachment3D.new()
	att.name = "Shield"
	att.bone_name = String(def.shield_bone)
	(skel[0] as Skeleton3D).add_child(att)
	if _shield_mesh == null:
		var cm := CylinderMesh.new()
		cm.top_radius = 0.42
		cm.bottom_radius = 0.42
		cm.height = 0.08
		cm.radial_segments = 12
		cm.rings = 1
		var m := StandardMaterial3D.new()
		m.albedo_color = Color(0.2, 0.17, 0.14)
		m.metallic = 0.4
		m.roughness = 0.7
		cm.material = m
		_shield_mesh = cm
	var mi := MeshInstance3D.new()
	mi.name = "Board"
	mi.mesh = _shield_mesh
	mi.rotation = Vector3(0, 0, PI * 0.5)
	mi.position = Vector3(0.12, 0, 0)
	att.add_child(mi)

## True when a shot travelling along `dir` meets the shield (it comes at the body's front).
func shield_faces(dir: Vector3) -> bool:
	var d := Vector3(-dir.x, 0, -dir.z)
	if def.front_block <= 0.0 or d.length() < 0.01 or not alive:
		return false
	return rad_to_deg(facing.angle_to(d.normalized())) <= def.front_arc_deg * 0.5

func _size_mult() -> float:
	if variant == "boss":
		return 1.0
	match variant:
		"champion": return 1.1
		"unique": return 1.3
	return 1.0

func _speed_mult() -> float:
	var m := 1.0
	if variant == "champion":
		m *= 1.15
	if affixes.has("swift"):
		m *= 1.3
	return m

func _apply_layers() -> void:
	var collide_crowd := Tuning.enemy_collide
	if team == Team.HOSTILE:
		collision_layer = LAYER_HOSTILE
		# The hero is in the mask so a crowd steps aside when the hero pushes through (the hero's own mask
		# leaves enemies out, so the crowd never fully blocks it).
		collision_mask = LAYER_WORLD | LAYER_PLAYER | LAYER_WALL | ((LAYER_HOSTILE | LAYER_ALLY) if collide_crowd else 0)
	else:
		collision_layer = LAYER_ALLY
		collision_mask = LAYER_WORLD | ((LAYER_HOSTILE | LAYER_ALLY) if collide_crowd else 0)

func _ready() -> void:
	home = global_position
	agent = NavigationServer3D.agent_create()
	NavigationServer3D.agent_set_map(agent, get_world_3d().navigation_map)
	NavigationServer3D.agent_set_radius(agent, def.get_radius())
	_agent_max_speed = maxf(move_speed, def.lunge_speed)
	NavigationServer3D.agent_set_max_speed(agent, _agent_max_speed)
	NavigationServer3D.agent_set_neighbor_distance(agent, 3.0)
	NavigationServer3D.agent_set_max_neighbors(agent, 8)
	NavigationServer3D.agent_set_time_horizon_agents(agent, 0.6)
	NavigationServer3D.agent_set_avoidance_enabled(agent, Tuning.enemy_avoidance)
	NavigationServer3D.agent_set_avoidance_callback(agent, _on_safe_velocity)
	NavigationServer3D.agent_set_position(agent, global_position)
	_set_anim(_idle_or_walk())
	advance_anim(0.0)

func _exit_tree() -> void:
	if agent.is_valid():
		NavigationServer3D.free_rid(agent)
		agent = RID()

func _on_safe_velocity(v: Vector3) -> void:
	safe_velocity = v
	crowd.last_avoidance_cb_us = Time.get_ticks_usec()   # the bench times the navigation server step with this

func is_attacking() -> bool:
	return state == State.WINDUP or state == State.RECOVER

func is_elite() -> bool:
	return variant == "champion" or variant == "unique" or variant == "boss"

func radius() -> float:
	return def.get_radius() * _size_mult()

## The clip the far tier (VAT) shows: attack while winding up, otherwise walk.
func current_anim() -> StringName:
	return def.attack_anim if state == State.WINDUP else def.walk_anim

func _idle_or_walk() -> StringName:
	if state == State.IDLE and def.idle_anim != &"":
		return def.idle_anim
	return def.walk_anim

func _set_anim(anim: StringName, speed := -1.0, blend := 0.15) -> void:
	if anim == &"" or not anim_player.has_animation(anim):
		return
	if speed < 0.0:
		speed = def.walk_anim_speed if anim == def.walk_anim else 1.0
	if anim_tree:
		anim_tree.set("parameters/state/transition_request", "attack" if anim == def.attack_anim else "walk")
	elif anim_player.current_animation != anim or anim == def.attack_anim:
		anim_player.play(anim, blend, speed)
		if anim == def.attack_anim:
			anim_player.seek(0.0, false)

func advance_anim(dt: float) -> void:
	anim_advances += 1
	if anim_tree:
		anim_tree.advance(dt)
	else:
		anim_player.advance(dt)

func _set_state(s: State) -> void:
	state = s
	state_t = 0.0

func set_glow(which: int) -> void:
	## 0 = base, 1 = tell (cold glow), 2 = hit flash
	if _mats.size() < 3 or mesh == null or which == _mat_state:
		return
	_mat_state = which
	mesh.material_override = _mats[which]

# --- AI -------------------------------------------------------------------------------------------

## AI decision step: pick a foe, chase or attack, set the wanted velocity. Returns path queries made.
func ai_tick(dt: float, map: RID) -> int:
	state_t += dt
	attack_cd = maxf(0.0, attack_cd - dt)
	lunge_cd = maxf(0.0, lunge_cd - dt)
	lunge_t = maxf(0.0, lunge_t - dt)
	slow_t = maxf(0.0, slow_t - dt)
	if shield_t > 0.0:
		shield_t = maxf(0.0, shield_t - dt)
		if shield_t == 0.0:
			shield = 0.0
	_shield_cd = maxf(0.0, _shield_cd - dt)
	if fed_t > 0.0:
		fed_t = maxf(0.0, fed_t - dt)
		if fed_t == 0.0:
			_end_fed()
	if state == State.DYING or state == State.RISING:
		desired_velocity = Vector3.ZERO
		_push_velocity()
		return 0
	if def.inert:
		_stand()
		return 0
	if team == Team.ALLY:
		return _ally_tick(dt, map)
	if brain:
		return brain.tick(dt, map)
	return _hostile_tick(dt, map)

func _hostile_tick(dt: float, map: RID) -> int:
	var hero: Node3D = crowd.player
	if not aggro:
		if returning:
			return _walk_to(home, 0.8, dt, map, true)
		var sight := def.get_sight()
		if hero and crowd.hero_alive() and not crowd.hero_in_town() and global_position.distance_squared_to(hero.global_position) < sight * sight:
			crowd.wake(self)
		else:
			_stand()
			return 0
	if crowd.hero_in_town():
		# Owner 2026-11-30: the hero cannot fight in a town, so nothing follows him in (Diablo II's); it walks home and
		# wakes again when he comes out.
		give_up()
		return _walk_to(home, 0.8, dt, map, true)
	if Tuning.hostile_leash_m > 0.0 and pack >= 0 and global_position.distance_squared_to(home) > Tuning.hostile_leash_m * Tuning.hostile_leash_m:
		give_up()
		return _walk_to(home, 0.8, dt, map, true)
	if react_t > 0.0:
		# Slow on the uptake: it has noticed, and stands a moment (turning towards the hero) before it shambles off.
		react_t -= dt
		_stand()
		if hero:
			var to := hero.global_position - global_position
			to.y = 0.0
			if to.length() > 0.1:
				facing = facing.lerp(to.normalized(), clampf(def.turn_rate * 0.5 * dt, 0.0, 1.0)).normalized()
				model.rotation.y = atan2(facing.x, facing.z)
		return 0
	retarget_t -= dt
	# A freed foe must be caught here: _foe_ok's typed parameter rejects a freed instance at the call
	# itself (the Act 1 bot's runs logged SCRIPT ERRORs from it in crowded Thrall fights).
	if retarget_t <= 0.0 or not is_instance_valid(foe) or not _foe_ok(foe):
		retarget_t = 0.5
		foe = crowd.pick_foe_for_hostile(self)
	if foe == null:
		_stand()
		return 0
	return _fight(dt, map)

## Stops chasing and walks home (Tuning.hostile_leash_m; Crowd.calm_all when the hero dies). A hit wakes it again.
func give_up() -> void:
	aggro = false
	returning = true
	foe = null
	react_t = 0.0
	if state == State.WINDUP or state == State.RECOVER:
		set_glow(0)
		state = State.CHASE

func _ally_tick(dt: float, map: RID) -> int:
	if guest != "":
		return _guest_tick(dt, map)
	var hero: Node3D = crowd.player
	if hero == null:
		_stand()
		return 0
	var to_hero := global_position.distance_to(hero.global_position)
	if to_hero > Tuning.thrall_teleport:
		crowd.teleport_near_hero(self)
		return 0
	if feed_at != Vector3.INF:
		return _feed_tick(dt, map)
	retarget_t -= dt
	if retarget_t <= 0.0 or not is_instance_valid(foe) or not _foe_ok(foe) or to_hero > Tuning.thrall_leash:
		retarget_t = 0.35
		foe = crowd.pick_foe_for_ally(self) if to_hero <= Tuning.thrall_leash else null
	if foe == null:
		if state == State.WINDUP or state == State.RECOVER:
			_set_state(State.CHASE)
		if to_hero > Tuning.thrall_follow:
			return _walk_to(hero.global_position, 3.0, dt, map, false, Tuning.player_speed * Tuning.thrall_catchup)
		_stand()
		return 0
	return _fight(dt, map)

## An event ally: down (kneels), walking off, or fighting the nearest hostile inside its event's circle; with no foe it
## keeps near the hero while the hero is inside the circle, else near the event's point. It never teleports.
func _guest_tick(dt: float, map: RID) -> int:
	if downed:
		desired_velocity = Vector3.ZERO
		if state != State.IDLE:
			_set_state(State.IDLE)
		_set_anim(DOWN_ANIM if anim_player.has_animation(DOWN_ANIM) else def.idle_anim)
		_push_velocity()
		return 0
	if leave_to != Vector3.INF or guest == "flee":
		foe = null
		var to := leave_to if leave_to != Vector3.INF else guard_at
		return _walk_to(to, 0.8, dt, map, false)
	retarget_t -= dt
	if retarget_t <= 0.0 or not _foe_ok(foe):
		retarget_t = 0.35
		foe = crowd.pick_foe_for_guest(self)
	if foe == null:
		if state == State.WINDUP or state == State.RECOVER:
			_set_state(State.CHASE)
		var hero: Node3D = crowd.player
		var goal := guard_at
		if hero and Vector2(hero.global_position.x - guard_at.x, hero.global_position.z - guard_at.z).length() <= guard_r:
			goal = hero.global_position
		if Vector2(goal.x - global_position.x, goal.z - global_position.z).length() > 3.5:
			return _walk_to(goal, 3.0, dt, map, false)
		_stand()
		return 0
	return _fight(dt, map)

const DOWN_ANIM := &"sit"             ## the Kenney townsfolk's sit: an event ally down

## Raised by the hero (a channel at its side): back on its feet with `share` of its life.
func raise(share: float) -> void:
	downed = false
	health = maxf(1.0, max_health * share)
	foe = null
	_set_state(State.IDLE)
	_set_anim(_idle_or_walk())

# --- Gorge ----------------------------------------------------------------------------------------

## Feeding: walk to the corpse (fights wait), then stand over it while the eating clip plays.
func _feed_tick(dt: float, map: RID) -> int:
	if eating:
		desired_velocity = Vector3.ZERO
		_push_velocity()
		return 0
	var to := feed_at - global_position
	to.y = 0.0
	if to.length() > FEED_REACH:
		return _walk_to(feed_at, FEED_REACH - 0.1, dt, map, false, Tuning.player_speed * Tuning.thrall_catchup)
	if to.length() > 0.01:
		facing = to.normalized()
	_stand()
	return 0

const FEED_REACH := 0.9               ## m from the corpse where a Thrall crouches to eat
const EAT_CLIP := &"gorge/eat"

## True when a feeding Thrall stands at its corpse.
func at_feed() -> bool:
	if feed_at == Vector3.INF:
		return false
	return Vector2(feed_at.x - global_position.x, feed_at.z - global_position.z).length() <= FEED_REACH + 0.05

func start_eating() -> void:
	eating = true
	_set_state(State.IDLE)
	desired_velocity = Vector3.ZERO
	var to := feed_at - global_position
	to.y = 0.0
	if to.length() > 0.01:
		facing = to.normalized()
		model.rotation.y = atan2(facing.x, facing.z)
	if not anim_player.has_animation(EAT_CLIP):
		anim_player.add_animation_library(&"gorge", ThrallEat.library(anim_player, def.model_scene.resource_path))
	if anim_tree:
		anim_tree.active = false
	anim_player.play(EAT_CLIP, 0.25, 1.0)

## Ends the feast (eaten, or called off): back to the fight.
func stop_feeding() -> void:
	feed_at = Vector3.INF
	var was := eating
	eating = false
	if anim_tree and alive:
		anim_tree.active = true
	if was and alive:
		_set_state(State.CHASE)
		_set_anim(_idle_or_walk(), -1.0, 0.25)

## Fed: blows hit harder for `time` s; the body looks gorged (a little swollen) while it lasts.
func set_fed(bonus: float, time: float) -> void:
	fed_bonus = bonus
	fed_t = time
	model.scale = Vector3.ONE * def.model_scale * _size_mult() * FED_SWELL

const FED_SWELL := 1.12

func _end_fed() -> void:
	fed_bonus = 0.0
	model.scale = Vector3.ONE * def.model_scale * _size_mult()

func _foe_ok(f: Variant) -> bool:   # Variant: a freed foe (a hostile cleared from the world) must not fail the call
	if not is_instance_valid(f):
		return false
	return f.get("alive") != false and f.get("downed") != true and f.get("guest") != "flee"

## Chase the foe, wind up when in reach, land the blow at the end of the tell.
func _fight(dt: float, map: RID) -> int:
	if def.ranged and team == Team.HOSTILE:
		return _cast_fight(dt, map)
	if def.ranged:
		return _ally_cast_fight(dt, map)
	var to := foe.global_position - global_position
	to.y = 0.0
	var dist := to.length()
	var reach := def.get_attack_range() + _foe_radius()
	if state == State.WINDUP:
		desired_velocity = Vector3.ZERO
		if dist > 0.01:
			facing = to / dist
		if state_t >= def.tell:
			# The blow lands only if the target is still in reach (step out or dodge to avoid it).
			if dist <= reach + 0.6:
				strikes += 1
				crowd.enemy_strike(self, foe)
			set_glow(0)
			_set_state(State.RECOVER)
		_push_velocity()
		return 0
	if state == State.RECOVER:
		desired_velocity = Vector3.ZERO
		if state_t >= 0.35:
			_set_state(State.CHASE)
			_set_anim(def.walk_anim)
		_push_velocity()
		return 0
	if dist <= reach:
		if dist > 0.01:
			facing = to / dist
		if attack_cd <= 0.0:
			_set_state(State.WINDUP)
			attack_cd = def.attack_interval
			# Play the attack so its impact frame meets the end of the tell.
			_set_anim(def.attack_anim, clampf(def.attack_impact / maxf(def.tell, 0.05), 0.3, 3.0), 0.08)
			set_glow(1)
		desired_velocity = Vector3.ZERO
		_push_velocity()
		return 0
	if state != State.CHASE:
		_set_state(State.CHASE)
		_set_anim(def.walk_anim)
	# The Leeched lunge at a target standing still.
	if def.lunge_speed > 0.0 and lunge_cd <= 0.0 and dist > 2.5 and dist < 6.0 and foe.get("still_time") != null and float(foe.get("still_time")) > 0.8:
		lunge_t = 0.35
		lunge_cd = 4.0
	return _walk_to(foe.global_position, 0.0, dt, map, false)

## A caster (the Rime-Callers, §7): keeps its distance, throws an ice shard after a 1.0 s tell (aimed where its
## foe stood when the tell began: step aside or dodge), and every few seconds puts an ice shield on a hurt or
## fighting pack-mate near it. Hangs back: walks in only until it has reach, backs off when the foe is close.
func _cast_fight(dt: float, map: RID) -> int:
	var to := foe.global_position - global_position
	to.y = 0.0
	var dist := to.length()
	if dist > 0.01 and state != State.WINDUP:
		facing = to / dist
	if _shield_cd <= 0.0 and crowd.has_method("shield_ally"):
		_shield_cd = def.shield_every
		if crowd.shield_ally(self):
			shields_given += 1
	if state == State.WINDUP:
		desired_velocity = Vector3.ZERO
		if state_t >= def.tell:
			shards += 1
			if crowd.has_method("caster_shard"):
				crowd.caster_shard(self, cast_at)
			set_glow(0)
			_set_state(State.RECOVER)
		_push_velocity()
		return 0
	if state == State.RECOVER:
		desired_velocity = Vector3.ZERO
		if state_t >= 0.5:
			_set_state(State.CHASE)
			_set_anim(def.walk_anim)
		_push_velocity()
		return 0
	if dist <= def.cast_range and attack_cd <= 0.0:
		_set_state(State.WINDUP)
		attack_cd = def.attack_interval
		cast_at = foe.global_position
		_set_anim(def.attack_anim, clampf(def.attack_impact / maxf(def.tell, 0.05), 0.3, 3.0), 0.08)
		set_glow(1)
		if crowd.has_method("caster_tell"):
			crowd.caster_tell(self, cast_at)
		desired_velocity = Vector3.ZERO
		_push_velocity()
		return 0
	if dist < def.keep_away and dist > 0.01:
		# Back off from a foe that came close.
		var away := global_position - to / dist * 4.0
		return _walk_to(away, 0.3, dt, map, false)
	if dist <= def.cast_range:
		_stand()
		return 0
	return _walk_to(foe.global_position, def.cast_range * 0.8, dt, map, false)

## M4b: a Wailer (§5): walks in until its foe is within 12 m, winds up (a short tell, the cast clip), throws a Blood bolt
## every 1.8 s, and steps back from a foe that comes within 4 m. Never further than the leash from the hero (_ally_tick).
func _ally_cast_fight(dt: float, map: RID) -> int:
	var to := foe.global_position - global_position
	to.y = 0.0
	var dist := to.length()
	if dist > 0.01:
		facing = to / dist
	if state == State.WINDUP:
		desired_velocity = Vector3.ZERO
		if state_t >= def.tell:
			shards += 1
			strikes += 1
			# The tick's top-of-body retarget (see _ally_tick) already replaced a freed foe; validity first, then
			# type (either alone throws on a freed instance).
			if is_instance_valid(foe) and foe is Enemy and crowd.has_method("ally_bolt"):
				crowd.ally_bolt(self, foe as Enemy)
			_set_state(State.RECOVER)
		_push_velocity()
		return 0
	if state == State.RECOVER:
		desired_velocity = Vector3.ZERO
		if state_t >= 0.3:
			_set_state(State.CHASE)
			_set_anim(def.walk_anim)
		_push_velocity()
		return 0
	if dist <= def.cast_range and attack_cd <= 0.0:
		_set_state(State.WINDUP)
		attack_cd = def.attack_interval
		_set_anim(def.attack_anim, clampf(def.attack_impact / maxf(def.tell, 0.05), 0.3, 3.0), 0.08)
		desired_velocity = Vector3.ZERO
		_push_velocity()
		return 0
	if dist < def.keep_away and dist > 0.01:
		return _walk_to(global_position - to / dist * 3.0, 0.3, dt, map, false)
	if dist <= def.cast_range:
		_stand()
		return 0
	return _walk_to(foe.global_position, def.cast_range * 0.8, dt, map, false)

func _foe_radius() -> float:
	if foe is Enemy:
		return (foe as Enemy).radius()
	return 0.4

func _stand() -> void:
	desired_velocity = Vector3.ZERO
	if state != State.IDLE:
		_set_state(State.IDLE)
		_set_anim(_idle_or_walk())
	_push_velocity()

## Path towards a point. Stops within `stop` metres; `home_walk` ends the walk home when it arrives.
var _agent_max_speed := 0.0

## `min_speed`: a floor on the walk's speed (a minion catching up with the hero); 0 = its own speed.
func _walk_to(goal: Vector3, stop: float, dt: float, map: RID, home_walk: bool, min_speed := 0.0) -> int:
	var queries := 0
	var flat := goal - global_position
	flat.y = 0.0
	if flat.length() <= maxf(stop, 0.3):
		if home_walk:
			returning = false
		_stand()
		return 0
	if state != State.CHASE:
		_set_state(State.CHASE)
		_set_anim(def.walk_anim)
	repath_timer -= dt
	if repath_timer <= 0.0 or path_index >= path.size() or path_goal.distance_squared_to(goal) > 4.0:
		repath_timer = Tuning.enemy_repath_interval * lod_every
		var t0 := Time.get_ticks_usec()
		path = NavigationServer3D.map_get_path(map, global_position, goal, true)
		crowd.nav_query_us += Time.get_ticks_usec() - t0
		path_index = 1 if path.size() > 1 else 0
		path_goal = goal
		queries += 1
	var speed := def.lunge_speed if lunge_t > 0.0 else move_speed
	if slow_t > 0.0:
		speed *= 1.0 - slow
	speed = maxf(speed, min_speed)
	if speed > _agent_max_speed and agent.is_valid():
		_agent_max_speed = speed          # avoidance would clamp the catch-up back to the body's own speed
		NavigationServer3D.agent_set_max_speed(agent, speed)
	desired_velocity = _steer() * speed
	_push_velocity()
	return queries

func _push_velocity() -> void:
	if Tuning.enemy_avoidance and agent.is_valid():
		NavigationServer3D.agent_set_velocity(agent, desired_velocity)
	else:
		safe_velocity = desired_velocity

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
	if state == State.DYING or state == State.RISING:
		return
	var v := (desired_velocity if drive else safe_velocity) if state == State.CHASE else Vector3.ZERO
	v.y = 0.0
	# A body standing still needs the physics step only to be shoved aside (by the hero wading through, or
	# a pack-mate); far from the hero and still, it skips it.
	if physics and v == Vector3.ZERO and not _hero_close():
		physics = false
	if physics:
		velocity = v
		move_and_slide()
	else:
		global_position += v * dt
	if agent.is_valid():
		NavigationServer3D.agent_set_position(agent, global_position)
	var flat := v
	if flat.length() > 0.2:
		facing = facing.lerp(flat.normalized(), clampf(def.turn_rate * dt, 0.0, 1.0)).normalized()
	model.rotation.y = atan2(facing.x, facing.z)

func _hero_close() -> bool:
	var hero: Node3D = crowd.player
	return hero != null and global_position.distance_squared_to(hero.global_position) < 2.25

# --- Damage and death -----------------------------------------------------------------------------

## What a blow of `amount` and `kind` does after the affixes (§7): Iceskin -50% physical, Heatless +25% fire; then an
## ice shield soaks what it can.
func taken(amount: float, kind := "") -> float:
	if kind == "physical" and affixes.has("iceskin"):
		amount *= 0.5
	if kind == "fire" and affixes.has("heatless"):
		amount *= 1.25
	if shield > 0.0 and shield_t > 0.0:
		var soak := minf(shield, amount)
		shield -= soak
		amount -= soak
		if shield <= 0.0:
			shield_t = 0.0
	return amount

func has_shield() -> bool:
	return shield > 0.0 and shield_t > 0.0

## Applies damage; returns true if this hit killed it.
func take_hit(damage: float) -> bool:
	if not alive or state == State.RISING:
		return false
	if downed:
		return false
	struck += 1
	health -= damage
	if not aggro and team == Team.HOSTILE and not def.inert:
		crowd.wake(self)
	if health <= 0.0 and guest != "":
		health = 0.0                      # an event ally is downed, not killed (the hero raises it)
		downed = true
		foe = null
		set_glow(0)
		return false
	if health <= 0.0:
		health = 0.0
		alive = false
		return true
	return false

func apply_slow(amount: float, time: float) -> void:
	slow = maxf(slow if slow_t > 0.0 else 0.0, amount)
	slow_t = maxf(slow_t, time)

## Death: no collision, no avoidance, play the death clip; the Crowd turns the body into a corpse after it.
func start_dying() -> void:
	alive = false
	_set_state(State.DYING)
	collision_layer = 0
	collision_mask = 0
	if agent.is_valid():
		NavigationServer3D.agent_set_avoidance_enabled(agent, false)
	safe_velocity = Vector3.ZERO
	set_glow(0)
	if _mats.size() > 3 and mesh:
		mesh.material_override = _mats[3]      # the night look: the eyes go out
		mesh.material_overlay = null
		_mat_state = 3
	if anim_tree:
		anim_tree.active = false
	if def.death_anim != &"" and anim_player.has_animation(def.death_anim):
		anim_player.play(def.death_anim, 0.1, 1.0)
	if tier == 1:
		crowd.force_skinned(self)

func death_time() -> float:
	if def.death_anim != &"" and anim_player.has_animation(def.death_anim):
		var length := anim_player.get_animation(def.death_anim).length
		return length if def.full_death_anim else minf(length, 1.6)
	return 0.3

## A Thrall rising from a corpse: plays the rise clip, then joins the fight.
func start_rising() -> void:
	_set_state(State.RISING)
	if def.rise_anim != &"" and anim_player.has_animation(def.rise_anim):
		anim_player.play(def.rise_anim, 0.0, 1.0)

func rise_time() -> float:
	if def.rise_anim != &"" and anim_player.has_animation(def.rise_anim):
		return minf(anim_player.get_animation(def.rise_anim).length, 1.4)
	return 0.3

func finish_rising() -> void:
	_set_state(State.IDLE)
	_set_anim(_idle_or_walk())

## Reset for reuse by the pool (bench respawns instead of freeing).
func respawn_at(pos: Vector3) -> void:
	global_position = pos
	home = pos
	reset_physics_interpolation()
	health = max_health
	alive = true
	foe = null
	_apply_layers()
	if agent.is_valid():
		NavigationServer3D.agent_set_avoidance_enabled(agent, Tuning.enemy_avoidance)
	if anim_tree:
		anim_tree.active = true
	_set_state(State.CHASE if aggro else State.IDLE)
	react_t = 0.0
	path = PackedVector3Array()
	repath_timer = 0.0
	attack_cd = 0.0
	safe_velocity = Vector3.ZERO
	desired_velocity = Vector3.ZERO
	set_glow(0)
	_set_anim(_idle_or_walk(), -1.0, 0.0)
	if agent.is_valid():
		NavigationServer3D.agent_set_position(agent, pos)
		NavigationServer3D.agent_set_velocity_forced(agent, Vector3.ZERO)
