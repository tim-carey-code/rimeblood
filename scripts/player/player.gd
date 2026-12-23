class_name Player
extends CharacterBody3D
## The hero (the Leechwright, grey-box). Controls follow Diablo IV (owner, 2026-11-28). Gamepad: the left
## stick moves (camera-relative), the right stick aims and flicks the lock. Keyboard and mouse: the left
## mouse button moves, interacts and attacks (click an enemy: walk into reach and attack; hold: keep going;
## with Shift held: attack in place); the cursor aims. Whichever device was used last owns facing (no timer).
## Combat: basic attack, Leech Bolt, Clot Shards, Raise Thrall, Red Mist, the dodge roll, R3 / middle-mouse
## lock, Warmth, and a 1-row potion belt drunk left to right.
## The skills themselves live in scripts/player/leechwright_skills.gd.

signal died
signal blow_taken(source: Enemy, amount: float, element: String)   ## life a blow took (after mitigation; balance sweeps)
signal leveled(level: int)
signal message(text: String)
signal interacted
## A foot planted in the run or walk clip (M3): "l" or "r", where the foot is (on the ground), the way he faces.
## The footstep sound plays and the night look's footprint goes down at that moment.
signal foot_planted(foot: String, at: Vector3, dir: Vector3)

enum Mode { NORMAL, CASTING, DODGING, MISTING, DEAD }
enum Device { KBM, PAD }

const WORLD_MASK := 1
const LINK_ALONGSIDE := 2.5          ## m: a hero this near a zone edge's link, between its ends, is on it (Player.move_to)
const ENEMY_MASK := 4

@export var model_scene: PackedScene
@export var model_scale := 1.0      ## the model's scale in play (player.tscn: 1.0, the Meshy hero built at 2.25 m; ART_DIRECTION "Scale")
@export var walk_anim := &"run"
@export var idle_anim := &"idle"

## The clips the hero's model must have (M3: assets/art/hero/leechwright.glb, made by tools/art/build_hero.py).
const CLIPS: Array[StringName] = [&"idle", &"run", &"walk", &"cast", &"channel", &"attack", &"hit", &"death", &"interact",
	&"burst", &"ground", &"raise", &"buff", &"dodge", &"drink", &"hit_heavy", &"idle_hurt"]
const LOOPED: Array[StringName] = [&"idle", &"run", &"walk", &"channel", &"idle_hurt"]
## M4b: the owner's Mixamo clips (tools/art/hero.json "mixamo_clips"; not committed: MixamoClips adds them, or CC0
## stand-ins of the same length, at _ready): Heartburst (burst, §5's C3), Spine Wall (ground,
## C4), the raises and Red Thaw (raise, C5), Clot Shell (buff, C6), the dodge roll, drinking, a heavy blow, and a
## hurt idle below 30% life. They are long library takes: a skill plays its clip in about ONE_SHOT seconds.
const ONE_SHOT := 0.9

## Plays a clip so it lasts about `seconds` (long library takes are sped up, never slowed below 1x).
func play_clip_in(anim: StringName, seconds: float) -> bool:
	if _anim == null or not _anim.has_animation(anim):
		return false
	play_action(anim, maxf(1.0, _anim.get_animation(anim).length / maxf(0.05, seconds)))
	return true

func _idle_clip() -> StringName:
	if alive and life < max_life() * 0.3 and _anim and _anim.has_animation(&"idle_hurt"):
		return &"idle_hurt"
	return idle_anim

var rig: ArpgCamera                  ## set by the world
var crowd: Crowd
var projectiles: Projectiles
var feedback: Feedback
var world: Node                      ## the GameWorld (interact target, respawn)
var in_town := false                 ## owner 2026-11-30: no attacks or skills in a town (Saltwick, a relit stronghold); set by the Overworld
var state := CharacterState.new()
var skills: LeechwrightSkills
var scripted_stick := Vector2.ZERO   ## bench and tests: acts like the left stick when the real one is idle
var scripted_aim := Vector3.INF      ## tests: a world point to aim at (like the mouse cursor)
var path := PackedVector3Array()     ## current click-move path (empty when not click-moving)
var path_index := 0
var facing := Vector3.FORWARD        ## ground direction the model faces
var device := Device.PAD             ## who owns facing and aim: the last device used
var mode := Mode.NORMAL
var alive := true
var god := false                     ## bench and tests: hits are computed and shown but do not lower life
var debug_god := false               ## `-- god` / F11 (DebugFlags, debug builds): also no Warmth spent and no death
var life := 76.0
var warmth := 61.0
var still_time := 0.0                ## s without moving (the Leeched lunge at a target standing still)
var lock_target: Enemy
var dodge_charges := 2
var dodges := 0
var hits_taken := 0
var hits_dodged := 0
var casts := 0
var _model: Node3D
var _anim: AnimationPlayer
var _mouse_pos := Vector2.ZERO
var _mouse_seen := false
var _click_held := false
var _click_target: Enemy              ## held left mouse on an enemy: keep attacking it
var _click_in_place := false          ## held Shift + left mouse: keep attacking where you stand
var _hold_t := 0.0                    ## seconds the left button has been down
var _hold_steering := false           ## the held button has taken over the walk (Diablo IV: keep walking at the cursor)
var _hold_walking := false            ## the held walk is going (false: the cursor is in the dead zone round the hero)
var _hold_repath_t := 0.0
var _click_walk := false              ## the press was on open ground (a walk), not on an enemy or a thing to use
var _press_point := Vector3.INF       ## where that press walks to (a quick click keeps it)
var _press_from := Vector3.ZERO       ## where the hero stood when it was pressed
var _path_query := NavigationPathQueryParameters3D.new()
var _path_result := NavigationPathQueryResult3D.new()
var _mode_t := 0.0                   ## time left in CASTING / DODGING / MISTING
var _invuln_t := 0.0
var _dodge_dir := Vector3.ZERO
var _dodge_recharge: Array[float] = []
var _mist_from := Vector3.ZERO
var _mist_to := Vector3.ZERO
var _mist_total := 0.25
var _mist_hits := {}
var _blood_pool := 0.0
var _blood_rate := 0.0
var _warmth_pool := 0.0
var _warmth_rate := 0.0
var _aim_was := 0.0                  ## right-stick deflection last frame (lock flicks)
var _wade := 0                       ## enemies overlapping the hero
var input_locked := false            ## a menu (the inventory does not pause) has the buttons and the sticks
var gear_view: HeroGear              ## the equipped weapon and off-hand on the model's arm bones
var blocks := 0
var _combat_t := -100.0              ## game time of the last blow given or taken
var _clock := 0.0
var gait := {}                       ## M3: {clip: {length, ground_speed, plants: [{t, foot}]}} from the pipeline
var steps := 0                       ## foot plants so far (tests)
var _step_clip := &""                ## the moving clip watched for plants, and its position last frame
var _step_pos := 0.0

func _ready() -> void:
	collision_layer = 2
	collision_mask = WORLD_MASK      # enemies are not in the mask: a crowd never fully blocks the hero
	if model_scene:
		_model = model_scene.instantiate()
		_model.scale = Vector3.ONE * model_scale
		add_child(_model)
		_dress_model()
		var players := _model.find_children("*", "AnimationPlayer")
		if players.size() > 0:
			_anim = players[0]
			MixamoClips.apply(_anim, model_scene.resource_path)   # the Mixamo clips are never committed: real or stand-ins
			for a: StringName in LOOPED + [walk_anim, idle_anim]:
				if _anim.has_animation(a):
					_anim.get_animation(a).loop_mode = Animation.LOOP_LINEAR
			_play(idle_anim)
	_load_gait()
	skills = LeechwrightSkills.new()
	skills.name = "Skills"
	skills.hero = self
	add_child(skills)
	gear_view = HeroGear.new()
	gear_view.name = "Gear"
	gear_view.hero = self
	add_child(gear_view)
	state.changed.connect(gear_view.refresh)
	dodge_charges = Tuning.dodge_charges
	refill()

## The pipeline's Leechwright (tools/art/build_hero.py; since 2026-12-02 the owner's whole Meshy model, its head the
## "Mask" mesh) brings its own hood, mask and coat; its slots get the game's materials here (hero_override: the mask's
## faint self-light, the coal, and on the old dressed body the near-black inner hood and the wool mantle), so the mask
## reads under any light (ART_DIRECTION, "Leechwright, masked"). A model without a mask (a stand-in) gets the M1
## grey-box dressing.
func _dress_model() -> void:
	var meshes := _model.find_children("*", "MeshInstance3D")
	var has_mask := false
	for n in meshes:
		if n.name == "Mask":
			has_mask = true
	if has_mask:
		for n in meshes:
			var mi := n as MeshInstance3D
			for i in mi.mesh.get_surface_count():
				var m := mi.mesh.surface_get_material(i)
				var o := hero_override(m)
				if o:
					mi.set_surface_override_material(i, o)
				elif m and m.resource_name == "mantle" and m is StandardMaterial3D and Tuning.hero_cloth_ai:
					mi.set_surface_override_material(i, mantle_material(m as StandardMaterial3D))
		return
	_dress_greybox()

const AI_WOOL := "res://assets/art/ai/cloth_wool.png"
const COAL_SHADER := preload("res://systems/look/mask_coal.gdshader")

## The game's own material for one of the hero model's slots, or null to keep the model's: the near-black inner hood,
## the mask (a faint self-light that follows its texture, so it reads inside the hood at 40 px and its lenses stay
## dark) and the breathing-coal. The paper doll uses the same.
static func hero_override(m: Material) -> Material:
	if m == null:
		return null
	match m.resource_name:
		"hood_inner":
			return hood_inner_material()
		"mask":
			return mask_material(m as StandardMaterial3D) if m is StandardMaterial3D else null
		"mask_coal":
			return mask_coal_material()
	return null

## The mask's metal (sheet 13's beaked mask, the owner's Meshy model; M3's rule kept): a faint cold self-light that
## follows the mask's own texture (so the dark lenses stay dark), so it stays readable inside the hood at the game camera.
static func mask_material(src: StandardMaterial3D) -> StandardMaterial3D:
	var metal := src.duplicate() as StandardMaterial3D
	metal.emission_enabled = true
	var c := src.albedo_color
	metal.emission = Color(c.r, c.g, c.b) * Tuning.hero_mask_glow_color
	metal.emission_energy_multiplier = Tuning.hero_mask_glow
	if src.albedo_texture:
		metal.emission_texture = src.albedo_texture
		metal.emission_operator = BaseMaterial3D.EMISSION_OP_MULTIPLY   # the default adds the texture to the colour
	return metal

## The breathing-coal behind the beak's vents: a slow breath of warm glow (systems/look/mask_coal.gdshader).
static func mask_coal_material() -> ShaderMaterial:
	var m := ShaderMaterial.new()
	m.resource_name = "mask_coal"
	m.shader = COAL_SHADER
	m.set_shader_parameter("energy", Tuning.hero_coal_glow)
	m.set_shader_parameter("period", Tuning.hero_coal_breath)
	return m

## M4a: the mantle with the owner's AI wool as a low-contrast detail (the texture's mean is 0.86, its spread small).
static func mantle_material(src: StandardMaterial3D) -> StandardMaterial3D:
	var m := src.duplicate() as StandardMaterial3D
	if ResourceLoader.exists(AI_WOOL):
		m.albedo_texture = load(AI_WOOL)
		m.albedo_color = src.albedo_color * (1.0 / 0.86)
	return m

static var _hood_inner: StandardMaterial3D
static func hood_inner_material() -> StandardMaterial3D:
	if _hood_inner == null:
		_hood_inner = StandardMaterial3D.new()
		_hood_inner.resource_name = "hood_inner"
		_hood_inner.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		_hood_inner.albedo_color = Color(0.012, 0.01, 0.012)
	return _hood_inner

## M1's grey-box dressing for a stand-in model: a dark coat tint and a pale mask sphere on the head bone.
func _dress_greybox() -> void:
	var coat := StandardMaterial3D.new()
	coat.albedo_color = Color(0.32, 0.1, 0.12)
	coat.roughness = 0.85
	for n in _model.find_children("*", "MeshInstance3D"):
		(n as MeshInstance3D).material_override = coat
	var skel: Skeleton3D = null
	var found := _model.find_children("*", "Skeleton3D")
	if found.size() > 0:
		skel = found[0]
	var mask := MeshInstance3D.new()
	mask.name = "Mask"
	var sm := SphereMesh.new()
	sm.radius = 0.12
	sm.height = 0.3
	sm.radial_segments = 12
	sm.rings = 6
	mask.mesh = sm
	var porcelain := StandardMaterial3D.new()
	porcelain.albedo_color = Color(0.9, 0.88, 0.84)
	porcelain.roughness = 0.35
	mask.material_override = porcelain
	if skel:
		var head := -1
		for i in skel.get_bone_count():
			if skel.get_bone_name(i).to_lower().contains("head"):
				head = i
				break
		if head >= 0:
			var att := BoneAttachment3D.new()
			att.bone_idx = head
			skel.add_child(att)
			att.add_child(mask)
			mask.position = Vector3(0, 0.16, 0.13)
			mask.scale = Vector3(1.0, 1.0, 0.45)
			return
	add_child(mask)
	mask.position = Vector3(0, 1.75, 0.2)

## The pipeline's gait for this model (assets/art/hero/gait.json, beside the model): foot plants per moving clip.
func _load_gait() -> void:
	gait = {}
	if model_scene == null:
		return
	var path := model_scene.resource_path.get_base_dir().path_join("gait.json")
	if FileAccess.file_exists(path):
		var g = JSON.parse_string(FileAccess.get_file_as_string(path))
		if g is Dictionary:
			gait = g

## Playback speed of a moving clip so the feet keep pace with the ground (1.0 without a gait entry). The gait is measured
## on the model at scale 1; a bigger model's stride is longer by its scale.
func clip_speed(clip: StringName, ground_speed: float) -> float:
	var g: Dictionary = gait.get(String(clip), {})
	var natural := float(g.get("ground_speed", 0.0)) * model_scale
	return clampf(ground_speed / natural, 0.5, 2.0) if natural > 0.01 else 1.0

## Footsteps from the animation (M3): each frame, any plant of the playing run or walk clip that the clip's position
## passed since the last frame is a step. Only while moving normally (not standing, casting, dodging, in Red Mist, dead).
func _watch_steps() -> void:
	if _anim == null or gait.is_empty():
		return
	var clip := _anim.current_animation
	var g: Dictionary = gait.get(String(clip), {})
	if g.is_empty() or not alive or mode != Mode.NORMAL or velocity.length() < 0.3:
		_step_clip = &""
		return
	var pos := _anim.current_animation_position
	if clip != _step_clip:
		_step_clip = clip
		_step_pos = pos
		return
	var length := float(g.length)
	for p: Dictionary in g.plants:
		var t := float(p.t)
		var crossed := (_step_pos < t and t <= pos) if pos >= _step_pos else (t > _step_pos or t <= pos)
		if crossed and absf(pos - _step_pos) < length * 0.9:
			_plant(str(p.foot))
	_step_pos = pos

func _plant(foot: String) -> void:
	steps += 1
	if feel():
		feel().play("footstep")
	var at := global_position
	var sk: Skeleton3D = null
	var found := _model.find_children("*", "Skeleton3D", true, false) if _model else []
	if found.size() > 0:
		sk = found[0]
		var b := sk.find_bone("foot_" + foot)
		if b >= 0:
			var p := (sk.global_transform * sk.get_bone_global_pose(b)).origin
			at = Vector3(p.x, global_position.y, p.z)
	foot_planted.emit(foot, at, facing)

## The model's AnimationPlayer (tests and the capture tools).
func anim_player() -> AnimationPlayer:
	return _anim

func _play(anim: StringName, blend := 0.15, speed := 1.0) -> void:
	if _anim and _anim.has_animation(anim) and _anim.current_animation != anim:
		_anim.play(anim, blend, speed)

func play_action(anim: StringName, speed := 1.0) -> void:
	if _anim and _anim.has_animation(anim):
		_anim.play(anim, 0.05, speed)
		_anim.seek(0.0, true)

# --- Numbers --------------------------------------------------------------------------------------

func max_life() -> float:
	return state.max_life()

func max_warmth() -> float:
	return state.max_warmth()

func refill() -> void:
	life = max_life()
	warmth = max_warmth()
	_blood_pool = 0.0
	_warmth_pool = 0.0

func spend_warmth(cost: float) -> bool:
	if debug_god:
		return true
	if warmth + 0.001 < cost:
		message.emit(GameData.text("msg_no_warmth"))
		return false
	warmth -= cost
	return true

func gain_warmth(amount: float) -> void:
	warmth = minf(max_warmth(), warmth + amount)

## XP from a kill (the world calls this); levels up and refills.
func gain_xp(amount: float) -> void:
	var gained := state.add_xp(amount)
	if gained > 0:
		refill()
		leveled.emit(state.level)
		message.emit(GameData.text("msg_level_up") % state.level)

# --- Input ----------------------------------------------------------------------------------------

## Tests only: >= 0 makes the hero ignore every joypad but this device id (tools/tests/test_base.gd sets the tests'
## private pad, 7), so a real controller on the PC cannot switch him to pad mode mid-test. -1 (the game): any pad.
static var only_pad_device := -1

func _input(event: InputEvent) -> void:
	if (event is InputEventJoypadButton or event is InputEventJoypadMotion) and only_pad_device >= 0 and event.device != only_pad_device:
		return
	if event is InputEventJoypadButton or (event is InputEventJoypadMotion and absf(event.axis_value) > 0.4):
		device = Device.PAD
	elif event is InputEventMouseMotion or event is InputEventMouseButton:
		device = Device.KBM
		_mouse_seen = true
		_mouse_pos = event.position
	elif event is InputEventKey:
		device = Device.KBM

## Called on every blow given or taken: the skill screen refuses slot changes for a few seconds after.
func in_combat() -> void:
	_combat_t = _clock

## In combat: a blow given or taken in the last 4 s, or an awake enemy within 15 m.
func is_in_combat() -> bool:
	if _clock - _combat_t < 4.0:
		return true
	if crowd:
		for e in crowd.enemies:
			if not is_instance_valid(e):
				continue
			if e.team == Enemy.Team.HOSTILE and e.aggro and e.alive and not e.def.inert and e.global_position.distance_squared_to(global_position) < 225.0:
				return true
	return false

## Replaces the state (a load) and keeps the gear view following it.
func set_state(s: CharacterState) -> void:
	if state.changed.is_connected(gear_view.refresh):
		state.changed.disconnect(gear_view.refresh)
	state = s
	state.changed.connect(gear_view.refresh)
	gear_view.refresh()

func _unhandled_input(event: InputEvent) -> void:
	if input_locked:
		if _click_held:
			_end_hold(false)
		return
	if event is InputEventMouseButton and event.is_action("move_click"):
		if _click_held:
			_end_hold(not event.pressed)
		_click_held = event.pressed
		_click_target = null
		_click_in_place = false
		if event.pressed and alive:
			_on_left_click(event.position, Input.is_action_pressed("stand_still") or event.shift_pressed)
	if not alive:
		return
	if event.is_action_pressed("basic_attack") and near_interactable():
		interact()   # A rests at the fire when next to it (plan §3: A interacts if something is there)
		get_viewport().set_input_as_handled()
	elif event.is_action_pressed("lock"):
		toggle_lock()
	elif event.is_action_pressed("dodge"):
		dodge()
	elif event.is_action_pressed("interact"):
		interact()
	elif event.is_action_pressed("drink"):
		drink_next()

## Left click: on an enemy (or with Shift) it uses the basic slot (the basic attack unless the skill screen
## put another skill there); on the fire, the chest, the smith, the stash or an item it walks there and uses it;
## else it walks.
func _on_left_click(screen_pos: Vector2, attack_in_place: bool) -> void:
	var p := screen_to_ground(screen_pos)
	if p == Vector3.INF:
		return
	if not attack_in_place and world and world.has_method("click_interact") and world.click_interact(screen_pos, p):
		return
	if world and world.has_method("interact_point") and world.interact_point(p):
		interact()
		return
	var target := enemy_near_point(p, 1.2)
	var basic := state.slot_skill("basic_attack")
	if attack_in_place:
		path = PackedVector3Array()
		_click_in_place = true
		skills.request(basic, null)
		return
	if target:
		path = PackedVector3Array()
		_click_target = target
		skills.request(basic, target)
		return
	_click_walk = true
	_press_from = global_position
	_press_point = screen_to_nav_point(screen_pos)
	if _press_point != Vector3.INF:
		move_to(_press_point)

## The left button comes up (`released`) or a menu takes it. A quick click keeps walking to the clicked point (unless the
## hero is already past it); letting go of a hold stops the walk where the hero is (Unreal's top-down template does the
## same: a short press walks to the point, a hold steers). A press that never steered (a click on a thing to use, an
## enemy) keeps its walk.
func _end_hold(released: bool) -> void:
	if _hold_steering:
		var tap := released and _click_walk and _hold_t < Tuning.click_tap_time and _press_point != Vector3.INF
		var ahead := Vector2(_press_point.x - global_position.x, _press_point.z - global_position.z)
		var went := Vector2(_press_point.x - _press_from.x, _press_point.z - _press_from.z)
		if tap and ahead.length() > Tuning.click_arrive_distance and ahead.dot(went) > 0.0:
			move_to(_press_point)
		else:
			path = PackedVector3Array()
	_click_held = false
	_hold_t = 0.0
	_hold_steering = false
	_hold_walking = false
	_hold_repath_t = 0.0
	_click_walk = false
	_press_point = Vector3.INF

func near_interactable() -> bool:
	return world != null and world.has_method("can_interact") and world.can_interact(self)

func interact() -> void:
	if world and world.has_method("try_interact") and world.try_interact(self):
		interacted.emit()

## The world's feel pass (sounds and effects), or null.
func feel() -> CombatFeel:
	return world.feel if world is GameWorld else null

## The world's Open Vein beam (M2), or null.
func beam() -> VeinBeam:
	return world.beam if world is GameWorld else null

func _now() -> float:
	return Time.get_ticks_msec() / 1000.0

## The hostile nearest a ground point within `radius`, or null.
func enemy_near_point(p: Vector3, radius: float) -> Enemy:
	if crowd == null:
		return null
	var list := crowd.hostiles_near(p, radius)
	return list[0] if list.size() > 0 else null

## Ray from the camera through a screen point onto the ground plane at the hero's feet.
func screen_to_ground(screen_pos: Vector2) -> Vector3:
	if not rig:
		return Vector3.INF
	var cam := rig.camera
	var hit: Variant = Plane(Vector3.UP, global_position.y).intersects_ray(cam.project_ray_origin(screen_pos), cam.project_ray_normal(screen_pos))
	return hit if hit != null else Vector3.INF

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
## A zone edge is crossed by a navigation link (the two zones' meshes stop short of the line), and a path that crosses
## one always runs through the link's start. A new path asked for while the hero is already on the link (every held
## walk asks for one many times a second) would send him back to its start, and the next one back again: the owner's
## "invisible barrier" at Saltwick's gate (2026-12-03). So a link the hero is already on is skipped.
func move_to(world_point: Vector3) -> bool:
	_path_query.map = get_world_3d().navigation_map
	_path_query.start_position = global_position
	_path_query.target_position = world_point
	_path_query.metadata_flags = NavigationPathQueryParameters3D.PATH_METADATA_INCLUDE_TYPES
	NavigationServer3D.query_path(_path_query, _path_result)
	path = _path_result.path
	path_index = 1 if path.size() > 1 else 0
	var types := _path_result.path_types
	var hero := Vector2(global_position.x, global_position.z)
	for i in range(path_index, mini(path.size() - 1, types.size())):
		if types[i] != NavigationPathQueryResult3D.PATH_SEGMENT_TYPE_LINK:
			continue
		# The first link on the path: is the hero already alongside it, past its start? Links are only the flat zone-edge
		# links (tools/build_zones.gd; cellars and stairs are not links), so "alongside" is flat, with a height check
		# in case a stair or jump link is ever added.
		var a := Vector2(path[i].x, path[i].z)
		var leg := Vector2(path[i + 1].x, path[i + 1].z) - a
		var len2 := leg.length_squared()
		if len2 > 0.0001:
			var t := (hero - a).dot(leg) / len2
			var side := absf((hero - a).cross(leg)) / sqrt(len2)
			var y := lerpf(path[i].y, path[i + 1].y, clampf(t, 0.0, 1.0))
			if t > 0.0 and t < 1.0 and side < LINK_ALONGSIDE and absf(global_position.y - y) < 1.5:
				path_index = i + 1             # walk on to the link's end, not back to its start
		break
	return path.size() > 0

## The left stick (or WASD, or the scripted stick) as a ground direction; zero when idle.
func move_input() -> Vector3:
	var stick := Vector2.ZERO if input_locked else Input.get_vector("move_left", "move_right", "move_up", "move_down", Tuning.stick_deadzone)
	if stick == Vector2.ZERO:
		stick = scripted_stick
	if stick == Vector2.ZERO or not rig:
		return Vector3.ZERO
	return rig.stick_to_ground(stick.limit_length(1.0))

## Where keyboard-and-mouse aims: the cursor on the ground (or the scripted aim point in tests).
func cursor_point() -> Vector3:
	if scripted_aim != Vector3.INF:
		return scripted_aim
	if not _mouse_seen or not rig:
		return Vector3.INF
	return screen_to_ground(_mouse_pos)

func uses_cursor() -> bool:
	return scripted_aim != Vector3.INF or (device == Device.KBM and _mouse_seen)

## Where a movement skill or the dodge goes: the left stick on a gamepad, the cursor on keyboard and mouse
## (Diablo IV's way), else the way the hero faces. Never the lock.
func movement_direction() -> Vector3:
	var dir := move_input()
	if dir == Vector3.ZERO and uses_cursor():
		var c := cursor_point()
		if c != Vector3.INF:
			dir = c - global_position
			dir.y = 0.0
	if dir.length() < 0.01:
		dir = facing
	return dir.normalized()

# --- Per tick -------------------------------------------------------------------------------------

func _physics_process(delta: float) -> void:
	_tick_resources(delta)
	_tick_dodge_charges(delta)
	_invuln_t = maxf(0.0, _invuln_t - delta)
	_update_lock()
	if not alive:
		velocity = Vector3.ZERO
		return
	slow_t = maxf(0.0, slow_t - delta)
	if held:
		velocity = Vector3.ZERO
		global_position = held_at
		still_time = 0.0
		return
	var move := Vector3.ZERO
	match mode:
		Mode.DODGING:
			_mode_t -= delta
			velocity = _dodge_dir * (Tuning.dodge_distance / Tuning.dodge_time)
			move_and_slide()
			if _model and not (_anim and _anim.current_animation == &"dodge"):
				var t := 1.0 - clampf(_mode_t / Tuning.dodge_time, 0.0, 1.0)
				_model.rotation = Vector3(t * TAU, atan2(_dodge_dir.x, _dodge_dir.z), 0.0)   # no clip: M1a's code roll
			elif _model:
				_model.rotation = Vector3(0.0, atan2(_dodge_dir.x, _dodge_dir.z), 0.0)
			if _mode_t <= 0.0:
				_end_special()
			_after_move(Vector3.ZERO, delta)
			return
		Mode.MISTING:
			_mode_t -= delta
			var t := 1.0 - clampf(_mode_t / _mist_total, 0.0, 1.0)
			var goal := _mist_from.lerp(_mist_to, t)
			velocity = (goal - global_position) / maxf(delta, 0.001)
			velocity.y = 0.0
			move_and_slide()
			skills.mist_sweep(_mist_hits)
			if _mode_t <= 0.0:
				skills.mist_sweep(_mist_hits)
				skills.mist_trail()
				_end_special()
				if feedback:
					feedback.burst(global_position)
			_after_move(Vector3.ZERO, delta)
			return
		Mode.CASTING:
			_mode_t -= delta
			if _mode_t <= 0.0:
				mode = Mode.NORMAL
	if mode == Mode.NORMAL:
		var stick := move_input()
		if stick != Vector3.ZERO:
			path = PackedVector3Array()        # the stick always wins over a click-move
			move = stick
			skills.approach_move(stick)        # and over walking to a clicked enemy
		else:
			if _click_held and _click_in_place:
				skills.request(state.slot_skill("basic_attack"), null)               # Shift held with the button: keep swinging
			elif _click_held and _click_target:
				if is_instance_valid(_click_target) and _click_target.alive:
					skills.request(state.slot_skill("basic_attack"), _click_target)   # holding the button keeps attacking
				else:
					_click_target = null
			elif _click_held and input_locked:
				_end_hold(false)                 # a screen opened mid-hold (the talk panel on arrival): it owns the button
			elif _click_held:
				_tick_hold(delta)
			move = _follow_path()
			move = skills.approach_move(move)
	var speed := run_speed() * (Tuning.crowd_wade_slow if _wade >= 3 else 1.0) * speed_mult()
	velocity = move * speed
	if _knock_t > 0.0:
		_knock_t -= delta
		velocity = _knock
	velocity.y = 0.0
	move_and_slide()
	_after_move(move, delta)
	_watch_steps()
	skills.tick(delta)

func _after_move(move: Vector3, delta: float) -> void:
	if move.length() > 0.05 or mode == Mode.DODGING or mode == Mode.MISTING:
		still_time = 0.0
	else:
		still_time += delta
	_wade = 0
	if crowd:
		for e in crowd.enemies:
			# A body can be freed while the Crowd's list still holds it (the sweep only drops it on its next tick).
			if not is_instance_valid(e):
				continue
			if e.global_position.distance_squared_to(global_position) < 0.81:
				_wade += 1
	if mode == Mode.NORMAL or mode == Mode.CASTING:
		_update_facing(move, delta)
	if mode == Mode.NORMAL:
		if move.length() > 0.05:
			_play(walk_anim, 0.15, clip_speed(walk_anim, run_speed()))
		elif _anim and (_anim.current_animation == walk_anim or not _anim.is_playing()
				or (_anim.current_animation in [idle_anim, &"idle_hurt"] and _anim.current_animation != _idle_clip())):
			_play(_idle_clip())

## Holding the button on the ground keeps walking towards the cursor (Diablo IV). The cursor's offset is measured from
## the camera's focus, not the hero: the camera trails a walking hero by speed / follow speed (about 0.65 m), so a
## cursor 1 m ahead on screen is only 0.35 m ahead of him on the ground, and walking to that point stopped him and
## started him again many times a second (the owner's stutter, 2026-12-03). Inside a dead zone round the hero he stops
## and only turns (wider to start than to keep going, as Flare does); a cursor nearer than the lookahead still walks him
## that far its way, so a held walk never "arrives". Walls are walked round on the navmesh; the path is asked for again
## every `Tuning.hold_repath` seconds (a path query is about 16 us; the goal's walkable-point search costs more over an
## obstacle). A press on a thing to use (an item, a person, a door) walks there and uses it however long the button is
## held (review 2026-12-03: steering it lost the use).
func _tick_hold(delta: float) -> void:
	_hold_t += delta
	if not _click_walk:
		return
	if not rig or not _mouse_seen:
		return
	var c := screen_to_ground(_mouse_pos)
	if c == Vector3.INF:
		return                              # the cursor is off the ground: keep the last walk
	var off := c - rig.global_position
	off.y = 0.0
	_hold_steering = true
	var d := off.length()
	if d < (Tuning.hold_deadzone if _hold_walking else Tuning.hold_resume):
		_hold_walking = false
		path = PackedVector3Array()
		return
	_hold_walking = true
	_hold_repath_t -= delta
	if _hold_repath_t > 0.0 and not path.is_empty():
		return
	_hold_repath_t = Tuning.hold_repath
	var goal := Vector3.INF
	if d >= Tuning.hold_lookahead:
		goal = screen_to_nav_point(_mouse_pos)
	if goal == Vector3.INF:
		var ahead := global_position + off / d * maxf(d, Tuning.hold_lookahead)
		# The lookahead point is on the ground plane, not under the cursor: if a solid (a fence, a cart, a wall's end)
		# stands between, stop on its near side rather than path round to the far side of it.
		var lift := Vector3.UP * 0.5
		var q := PhysicsRayQueryParameters3D.create(global_position + lift, ahead + lift, WORLD_MASK)
		var hit := get_world_3d().direct_space_state.intersect_ray(q)
		if not hit.is_empty():
			ahead = hit.position - off / d * 0.3
		goal = walkable_point_toward_player(ahead)
	move_to(goal)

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

## Facing: the right stick on a gamepad (or the locked target), the way he walks on a clicked or held route, the
## cursor on keyboard and mouse, else the way the hero walks. The device used last decides; there is no timer, so the
## mouse keeps facing until a gamepad is touched.
func _update_facing(move: Vector3, delta: float) -> void:
	var want := Vector3.ZERO
	var aim := Vector2.ZERO if input_locked else Input.get_vector("aim_left", "aim_right", "aim_up", "aim_down", 0.3)
	if aim != Vector2.ZERO and rig:
		want = rig.stick_to_ground(aim)
	elif move != Vector3.ZERO and not path.is_empty() and mode == Mode.NORMAL:
		want = move                     # walking a clicked or held route: face the way he walks (round a wall too)
	elif uses_cursor():
		var c := cursor_point()
		if c != Vector3.INF:
			want = c - global_position
			want.y = 0.0
	elif lock_target and is_instance_valid(lock_target) and move == Vector3.ZERO:
		want = lock_target.global_position - global_position
		want.y = 0.0
	elif move != Vector3.ZERO:
		want = move
	if want.length() > 0.01:
		face_toward(want.normalized(), delta)

func face_toward(dir: Vector3, delta := -1.0) -> void:
	dir.y = 0.0
	if dir.length() < 0.001:
		return
	dir = dir.normalized()
	if delta < 0.0:
		facing = dir
	else:
		var a := atan2(facing.x, facing.z)
		var b := atan2(dir.x, dir.z)
		var t := clampf(Tuning.player_turn_speed * delta, 0.0, 1.0)
		var ang := lerp_angle(a, b, t)
		facing = Vector3(sin(ang), 0.0, cos(ang))
	if _model:
		_model.rotation = Vector3(0.0, atan2(facing.x, facing.z), 0.0)   # glTF models face +Z

func _tick_resources(delta: float) -> void:
	_clock += delta
	if shell_t > 0.0:
		shell_t -= delta
		if shell_t <= 0.0:
			_end_shell()
	if not alive:
		return
	warmth = minf(max_warmth(), warmth + max_warmth() * 0.02 * delta)
	var regen := state.mod("life_regen")
	if state.mod("fire_regen") > 0.0 and world and world.near_fire(global_position):
		regen += state.mod("fire_regen")        # C1: Grandmother's Mitten, near a fire
	if regen > 0.0:
		life = minf(max_life(), life + regen * delta)
	if _blood_pool > 0.0:
		var h := minf(_blood_pool, _blood_rate * delta)
		_blood_pool -= h
		life = minf(max_life(), life + h)
	if _warmth_pool > 0.0:
		var w := minf(_warmth_pool, _warmth_rate * delta)
		_warmth_pool -= w
		warmth = minf(max_warmth(), warmth + w)

# --- Busy states ----------------------------------------------------------------------------------

func is_busy() -> bool:
	return mode != Mode.NORMAL or not alive

func begin_cast(root_time: float) -> void:
	mode = Mode.CASTING
	_mode_t = root_time
	path = PackedVector3Array()
	casts += 1

## Keeps the hero rooted (a channel such as Open Vein) for at least `t` more seconds; not a new cast.
func hold_root(t: float) -> void:
	if mode == Mode.NORMAL or mode == Mode.CASTING:
		mode = Mode.CASTING
		_mode_t = maxf(_mode_t, t) if _mode_t > 0.0 else t
		path = PackedVector3Array()

## A channel ended: the root runs out within `t` seconds.
func release_root(t: float) -> void:
	if mode == Mode.CASTING:
		_mode_t = minf(_mode_t, t)

func _end_special() -> void:
	mode = Mode.NORMAL
	_mode_t = 0.0
	if _model:
		_model.visible = true
		_model.rotation = Vector3(0.0, atan2(facing.x, facing.z), 0.0)

## The dodge roll: 4 m in 0.35 s along the left stick, or towards the cursor on keyboard and mouse (never
## the lock), no damage for the first 0.2 s, 2 charges each back 2.5 s after use. It cancels a cast.
func dodge() -> bool:
	if not alive or held or dodge_charges <= 0 or mode == Mode.DODGING or mode == Mode.MISTING:
		return false
	var dir := movement_direction()
	dodge_charges -= 1
	skills.end_channel("interrupted")      # a dodge breaks a channel (Open Vein)
	_dodge_recharge.append(Tuning.dodge_recharge)
	_dodge_dir = dir.normalized()
	facing = _dodge_dir
	mode = Mode.DODGING
	_mode_t = Tuning.dodge_time
	_invuln_t = Tuning.dodge_invuln
	path = PackedVector3Array()
	dodges += 1
	play_clip_in(&"dodge", Tuning.dodge_time + 0.15)
	if feel():
		feel().play("dodge", 0.06)
	return true

func _tick_dodge_charges(delta: float) -> void:
	var mx := max_dodge_charges()
	dodge_charges = mini(dodge_charges, mx)
	if dodge_charges + _dodge_recharge.size() < mx:
		_dodge_recharge.append(Tuning.dodge_recharge)   # C1: a charge gear adds fills like a spent one
	for i in range(_dodge_recharge.size() - 1, -1, -1):
		_dodge_recharge[i] -= delta
		if _dodge_recharge[i] <= 0.0:
			_dodge_recharge.remove_at(i)
			dodge_charges = mini(mx, dodge_charges + 1)

## The dodge's charges: 2, plus gear's (C1: Sunless Path's third).
func max_dodge_charges() -> int:
	return Tuning.dodge_charges + int(state.mod("dodge_charge")) if state else Tuning.dodge_charges

func dodge_recharge_left() -> float:
	return _dodge_recharge[0] if _dodge_recharge.size() > 0 else 0.0

func is_invulnerable() -> bool:
	return _invuln_t > 0.0

## Red Mist's travel (called by the skill): from here to `to` in `time`, through enemies.
func start_mist(to: Vector3, time: float) -> void:
	skills.end_channel("interrupted")
	_mist_from = global_position
	_mist_to = to
	_mist_total = time
	_mode_t = time
	_mist_hits = {}
	mode = Mode.MISTING
	path = PackedVector3Array()
	var d := to - global_position
	d.y = 0.0
	if d.length() > 0.01:
		facing = d.normalized()
	if _model:
		_model.visible = false
	if feedback:
		feedback.burst(global_position)

func mist_segment() -> Array:
	return [_mist_from, global_position]

# --- Damage, death, potions -----------------------------------------------------------------------

## An enemy's blow landed (the Crowd calls this at the end of its tell).
func take_enemy_hit(e: Enemy) -> void:
	take_blow(e, e.hit_damage, true, e.def.hit_element)

## A blow of `amount` before Clot Shell and mitigation. `blockable`:
## attacks and projectiles (a shield's block); ground effects are not. Returns the life lost (-1: dodged or blocked).
func take_blow(e: Enemy, amount: float, blockable := true, element := "physical") -> float:
	if not alive:
		return -1.0
	if is_invulnerable():
		hits_dodged += 1
		if feedback:
			feedback.number(global_position, 0.0, Color(1.0, 0.95, 0.6), "dodged")
		return -1.0
	in_combat()
	# A shield blocks attacks and projectiles (10% on a Hide Shield, cap 50%).
	var block := minf(50.0, state.mod("block"))
	if blockable and block > 0.0 and randf() * 100.0 < block:
		blocks += 1
		if state.mod("block_slow") > 0.0 and is_instance_valid(e) and e.alive:
			e.apply_slow(Tuning.millstone_slow, Tuning.millstone_slow_s)   # C1: The Millstone
		if feedback:
			feedback.number(global_position, 0.0, Color(0.85, 0.85, 0.8), "blocked")
		return -1.0
	# §4.2: Clot Shell absorbs first, then Defence or elemental resistance.
	amount = absorb(amount)
	var lvl := maxi(e.level, 1) if is_instance_valid(e) else maxi(state.level, 1)
	var physical := element == "physical"
	var resist := 0.0 if physical else state.resistance(element)
	var dmg := Rules.damage_taken(amount, physical, state.defence(), lvl, resist) if amount > 0.0 else 0.0
	hits_taken += 1
	last_blow = dmg
	if dmg <= 0.0:
		if feedback:
			feedback.number(global_position, 0.0, Color(0.9, 0.3, 0.35), "absorbed")
		return 0.0
	if feel():
		feel().play("hero_hit", 0.05)
	var thorns := state.mod("thorns")
	if thorns > 0.0 and crowd and is_instance_valid(e) and e.alive:
		crowd.damage_enemy(e, thorns, self)
	if feedback:
		feedback.number(global_position, dmg, Color(1.0, 0.35, 0.3))
	blow_taken.emit(e if is_instance_valid(e) else null, dmg, element)
	if god:
		return dmg
	life -= dmg
	if life <= 0.0:
		life = 0.0
		die()
	elif mode == Mode.NORMAL and velocity.length() < 0.3:
		# a flinch clip when standing; moving or casting keeps its own clip. M4b: a blow of a fifth of his life or more
		# (the bosses) plays the heavy reaction.
		if not (dmg >= max_life() * 0.2 and play_clip_in(&"hit_heavy", 0.7)):
			play_action(&"hit")
	return dmg

# --- M4b: Clot Shell and knockback ----------------------------------------------------------------

var shell := 0.0                      ## Clot Shell's absorb left
var shell_t := 0.0                    ## its time left
var shell_absorbed := 0.0             ## absorbed in all (tests)
var last_blow := 0.0                  ## life the last blow took (tests)
var _shell_node: MeshInstance3D
var _knock := Vector3.ZERO
var _knock_t := 0.0

func set_shell(amount: float, time: float) -> void:
	shell = amount
	shell_t = time
	if _shell_node == null:
		_shell_node = MeshInstance3D.new()
		_shell_node.name = "ClotShell"
		var sm := SphereMesh.new()
		sm.radius = 0.85
		sm.height = 2.1
		var m := StandardMaterial3D.new()
		m.albedo_color = Color(0.6, 0.04, 0.07, 0.28)
		m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		m.emission_enabled = true
		m.emission = Color(0.7, 0.05, 0.08)
		m.emission_energy_multiplier = 0.5
		m.cull_mode = BaseMaterial3D.CULL_DISABLED
		sm.material = m
		_shell_node.mesh = sm
		_shell_node.position.y = 1.0
		_shell_node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		add_child(_shell_node)
	_shell_node.visible = shell > 0.0

## Takes what Clot Shell can from a blow; returns what is left of it. A broken shell disappears.
func absorb(amount: float) -> float:
	if shell <= 0.0 or shell_t <= 0.0:
		return amount
	var soak := minf(shell, amount)
	shell -= soak
	shell_absorbed += soak
	if shell <= 0.001:
		_end_shell()
	return amount - soak

func has_shell() -> bool:
	return shell > 0.0 and shell_t > 0.0

func _end_shell() -> void:
	shell = 0.0
	shell_t = 0.0
	if _shell_node:
		_shell_node.visible = false

## A slow on the hero (M4c: Skarrow's cracked ice and Belly Roar); Clot Shell refuses every slow while it holds (§5).
## The strongest slow running wins; returns whether it landed.
func apply_slow(amount: float, time: float, cold := true) -> bool:
	if has_shell() or (cold and state.mod("no_chill") > 0.0):   # C1: Grandmother's Mitten: no chill (a roar is not the cold)
		return false
	slow_amount = maxf(slow_amount if slow_t > 0.0 else 0.0, clampf(amount, 0.0, 0.9))
	slow_t = maxf(slow_t, time)
	return true

var slow_amount := 0.0                ## M4c: share of speed lost while slow_t > 0
var slow_t := 0.0

func run_speed() -> float:
	return Tuning.player_speed * (1.0 + state.mod("run_speed") / 100.0)

func speed_mult() -> float:
	return 1.0 - slow_amount if slow_t > 0.0 else 1.0

# --- M4c: held in Skarrow's fist (§7's Grab: "hero hidden, pinned to the hand bone") ----------------------------

var held := false                     ## pinned: no moving, casting or dodging; the model hidden
var held_at := Vector3.ZERO           ## where the holder's hand is (set each frame by the holder)
var times_held := 0

func grab_hold(at: Vector3) -> void:
	if not alive:
		return
	held = true
	times_held += 1
	held_at = at
	skills.end_channel("grabbed")
	mode = Mode.NORMAL
	_mode_t = 0.0
	_knock_t = 0.0
	path = PackedVector3Array()
	velocity = Vector3.ZERO
	if _model:
		_model.visible = false

func grab_release(at: Vector3) -> void:
	if not held:
		return
	held = false
	global_position = at
	reset_physics_interpolation()
	if _model:
		_model.visible = true

## A shove (the Sledge Drag's knockback): `dist` metres along `dir` over 0.25 s; walls stop it. Not while dodging.
func knock_back(dir: Vector3, dist: float) -> void:
	if not alive or mode == Mode.DODGING or mode == Mode.MISTING:
		return
	dir.y = 0.0
	if dir.length() < 0.01:
		return
	_knock = dir.normalized() * dist / 0.25
	_knock_t = 0.25
	path = PackedVector3Array()
	knockbacks += 1

var knockbacks := 0

func die() -> void:
	if not alive:
		return
	if debug_god:
		life = max_life()
		return
	alive = false
	if held:
		held = false
		if _model:
			_model.visible = true
	slow_t = 0.0
	skills.end_channel("died")
	_end_shell()
	_knock_t = 0.0
	mode = Mode.DEAD
	path = PackedVector3Array()
	lock_target = null
	_blood_pool = 0.0
	_warmth_pool = 0.0
	if _model:
		_model.visible = true
		_model.rotation = Vector3(0.0, atan2(facing.x, facing.z), 0.0)
	play_action(&"death")
	died.emit()

func revive_at(pos: Vector3) -> void:
	held = false
	slow_t = 0.0
	global_position = pos
	reset_physics_interpolation()
	alive = true
	mode = Mode.NORMAL
	_mode_t = 0.0
	velocity = Vector3.ZERO
	path = PackedVector3Array()
	refill()
	dodge_charges = Tuning.dodge_charges
	_dodge_recharge.clear()
	_play(idle_anim, 0.0)
	if rig:
		rig.snap()

## Drinks the next draught in the belt, left to right (Q / LB). Returns the slot drunk, or -1.
func drink_next() -> int:
	var i := state.next_potion_slot()
	if i >= 0 and drink(i):
		return i
	return -1

## Drinks the potion in belt slot `slot` (0-3). Heals over 2 s; a second one adds to the pool, not the rate.
func drink(slot: int) -> bool:
	if not alive:
		return false
	return drink_kind(state.take_potion(slot))

## Drinks a potion of `kind` (blood, warmth, fireside_plain, fireside_full), from the belt or the backpack.
## "+% potion effect" (of the Brewer) scales it.
func drink_kind(kind: String) -> bool:
	if not alive:
		return false
	var pe := 1.0 + state.mod("potion_effect") / 100.0
	if mode == Mode.NORMAL and velocity.length() < 0.3 and kind in ["blood", "warmth", "fireside_plain", "fireside_full"]:
		play_clip_in(&"drink", 1.2)
	match kind:
		"blood":
			_blood_pool += Tuning.small_blood * pe
			_blood_rate = Tuning.small_blood * pe / Tuning.potion_time
		"warmth":
			_warmth_pool += Tuning.small_warmth * pe
			_warmth_rate = Tuning.small_warmth * pe / Tuning.potion_time
		"fireside_plain", "fireside_full":
			var share := (Tuning.fireside_plain if kind == "fireside_plain" else Tuning.fireside_full) * pe
			life = minf(max_life(), life + max_life() * share)
			warmth = minf(max_warmth(), warmth + max_warmth() * share)
		_:
			return false
	return true

# --- Target lock (plan §3) ------------------------------------------------------------------------

func toggle_lock() -> Enemy:
	if lock_target:
		lock_target = null
		return null
	lock_target = pick_lock_target(facing, null)
	return lock_target

static func _priority(e: Enemy) -> int:
	match e.variant:
		"boss": return 4
		"unique": return 3
		"champion": return 2
	return 1

## The best target within 20 m in a 60° cone round `dir`: a unique over a champion over a normal one, if it
## is within 1.5× the nearest's distance. With nothing in the cone, the nearest within range.
func pick_lock_target(dir: Vector3, exclude: Enemy, fallback := true) -> Enemy:
	if crowd == null:
		return null
	var cone := cos(deg_to_rad(Tuning.lock_cone_deg * 0.5))
	var r2 := Tuning.lock_range * Tuning.lock_range
	var in_cone: Array[Enemy] = []
	var nearest_any: Enemy = null
	var nearest_any_d := INF
	for e in crowd.enemies:
		if not is_instance_valid(e) or e == exclude or not e.alive:
			continue
		var to := e.global_position - global_position
		to.y = 0.0
		var d2 := to.length_squared()
		if d2 > r2:
			continue
		if d2 < nearest_any_d:
			nearest_any_d = d2
			nearest_any = e
		if d2 < 0.01 or to.normalized().dot(dir) >= cone:
			in_cone.append(e)
	if in_cone.is_empty():
		return nearest_any if fallback else null
	var nearest_d := INF
	for e in in_cone:
		nearest_d = minf(nearest_d, e.global_position.distance_to(global_position))
	var best: Enemy = null
	var best_key := Vector2(-1, -INF)
	for e in in_cone:
		var d := e.global_position.distance_to(global_position)
		if d > nearest_d * 1.5 + 0.01:
			continue
		var key := Vector2(_priority(e), -d)
		if key.x > best_key.x or (key.x == best_key.x and key.y > best_key.y):
			best_key = key
			best = e
	return best

func _update_lock() -> void:
	if lock_target == null:
		_aim_was = 0.0
		return
	if not is_instance_valid(lock_target) or not lock_target.alive:
		var last := lock_target.global_position if is_instance_valid(lock_target) else global_position
		lock_target = null
		if Tuning.lock_jump_on_kill and crowd:
			var near := crowd.hostiles_near(last, Tuning.lock_jump_range)
			if near.size() > 0:
				lock_target = near[0]
		return
	if lock_target.global_position.distance_to(global_position) > Tuning.lock_break_range:
		lock_target = null
		return
	# A firm right-stick flick switches to the best target that way.
	var aim := Vector2.ZERO if input_locked else Input.get_vector("aim_left", "aim_right", "aim_up", "aim_down", 0.3)
	var mag := aim.length()
	if mag >= Tuning.lock_flick_threshold and _aim_was < 0.5 and rig:
		flick_lock(rig.stick_to_ground(aim.normalized()))
	_aim_was = mag

func flick_lock(dir: Vector3) -> Enemy:
	var next := pick_lock_target(dir.normalized(), lock_target, false)
	if next:
		lock_target = next
	return lock_target
