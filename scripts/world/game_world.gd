class_name GameWorld
extends Node3D
## What every playable scene shares: the hero, camera rig and crowd wired together; projectiles and hit
## feedback; XP, the potion refill and death rules; the HUD and the pause menu (character sheet, skill
## tree, options); see-through occluders between the camera and the hero. The M0 arena (bench) and the M1a
## strip (the game) extend it.

@export var auto_spawn := true
@export var play_preset := "b"      ## M0 result: b; c (the VAT far tier) is kept in reserve (F2 cycles)
@export var atmosphere := true      ## volumetric fog, snow and the shadowed fire light (GPU cost)
@export var with_ui := true         ## HUD and menu (the bench leaves them out)

var player: Player
var rig: ArpgCamera
var crowd: Crowd
var projectiles: Projectiles
var feedback: Feedback
var hud: GameHud
var menu: GameMenu
var sun: DirectionalLight3D
var env: WorldEnvironment
var xp_gained := 0.0
var refills := 0
var deaths := 0
var _faded: Array[GeometryInstance3D] = []
var _occluder_t := 0.0

func _ready() -> void:
	player = $Player
	rig = $CameraRig
	crowd = $Crowd
	env = get_node_or_null("WorldEnvironment")
	sun = get_node_or_null("Moon")
	player.rig = rig
	rig.target = player
	rig.snap()
	crowd.player = player
	crowd.camera = rig.camera
	crowd.sun = sun
	projectiles = Projectiles.new()
	projectiles.name = "Projectiles"
	projectiles.crowd = crowd
	add_child(projectiles)
	feedback = Feedback.new()
	feedback.name = "Feedback"
	add_child(feedback)
	player.crowd = crowd
	player.projectiles = projectiles
	player.feedback = feedback
	player.world = self
	crowd.enemy_died.connect(_on_enemy_died)
	crowd.enemy_damaged.connect(_on_enemy_damaged)
	player.died.connect(_on_hero_died)
	if with_ui:
		hud = GameHud.new()
		hud.name = "GameHud"
		add_child(hud)
		hud.bind(self)
		menu = GameMenu.new()
		menu.name = "GameMenu"
		add_child(menu)
		menu.bind(self)
		player.message.connect(hud.show_message)
	set_atmosphere(atmosphere)

## Resolves once the navigation map has synced with the scene's region (paths and closest points are
## empty or zero before that; the map's first iteration can come before the region joins it).
func navigation_ready() -> void:
	while not is_navigation_ready():
		await get_tree().physics_frame

func is_navigation_ready() -> bool:
	var region: NavigationRegion3D = get_node_or_null("NavRegion")
	if region == null:
		return false
	var map := get_world_3d().navigation_map
	if NavigationServer3D.map_get_iteration_id(map) == 0:
		return false
	return NavigationServer3D.map_get_closest_point_owner(map, nav_probe_point()) == region.get_rid()

## A point on this scene's navmesh, used to see that the region joined the map.
func nav_probe_point() -> Vector3:
	return Vector3(3, 0, 3)

func set_atmosphere(on: bool) -> void:
	atmosphere = on
	if env:
		env.environment.volumetric_fog_enabled = on
	for n in [get_node_or_null("CameraRig/Snow"), get_node_or_null("NavRegion/Brazier/FireLight")]:
		if n:
			(n as Node3D).visible = on

func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed("debug_crowd_mode"):
		crowd.next_preset()
		if hud:
			hud.show_message("Crowd: " + crowd.describe())
	elif event.is_action_pressed("debug_overlay") and hud:
		hud.toggle_overlay()
	elif event.is_action_pressed("debug_thrall_spike"):
		Tuning.thrall_debug_full = not Tuning.thrall_debug_full
		if hud:
			hud.show_message(GameData.text("msg_thrall_spike") % (Tuning.thrall_cap if Tuning.thrall_debug_full else 0))
	elif event.is_action_pressed("toggle_damage_numbers"):
		Tuning.damage_numbers = not Tuning.damage_numbers
	elif event.is_action_pressed("zoom_in") or event.is_action_pressed("zoom_out"):
		var step := -Tuning.camera_zoom_step if event.is_action_pressed("zoom_in") else Tuning.camera_zoom_step
		Tuning.camera_distance = clampf(Tuning.camera_distance + step, Tuning.camera_zoom_min, Tuning.camera_zoom_max)
		rig.apply_tuning()

# --- Rules the world applies --------------------------------------------------------------------

func _on_enemy_damaged(e: Enemy, amount: float, source: Node) -> void:
	if feedback == null:
		return
	var color := Color(1, 1, 1)
	if e.team == Enemy.Team.ALLY:
		color = Color(1.0, 0.6, 0.3)
	elif source is Enemy:
		color = Color(0.85, 0.55, 0.55)   # a Thrall's blow
	elif e.is_elite():
		color = Color(1.0, 0.9, 0.5)
	feedback.number(e.global_position, amount, color)

func _on_enemy_died(e: Enemy, killer: Node) -> void:
	if feedback:
		feedback.blood(e.global_position, 2.0 if e.is_elite() else 1.4)
	if e.team != Enemy.Team.HOSTILE:
		return
	# XP for the hero's kills and his Thralls' kills.
	if killer == player or killer is Enemy:
		var xp := Rules.monster_xp(maxi(e.level, 1), e.def.xp_mult, float(Rules.VARIANTS[e.variant].xp), player.state.level)
		xp_gained += xp
		player.gain_xp(xp)
		if not e.summoned:
			var added := player.state.count_kill(Tuning.refill_every_kills)
			if added != "":
				refills += 1
				if hud:
					hud.show_message(GameData.text("msg_refill") % GameData.text("potion_" + added))
	if e.affixes.has("shattering"):
		_shatter(e.global_position, e.hit_damage)

## The Shattering affix (plan §7): death shards after a 0.8 s tell (a yellow-white "dodge now" ring).
func _shatter(at: Vector3, damage: float) -> void:
	if feedback:
		feedback.ring(at, 3.0, 0.8, Color(1.0, 0.95, 0.7))
	await get_tree().create_timer(0.8, false).timeout
	if not is_instance_valid(player) or not player.alive:
		return
	if feedback:
		feedback.burst(at)
	if Vector2(player.global_position.x - at.x, player.global_position.z - at.z).length() <= 3.0:
		if player.is_invulnerable():
			player.hits_dodged += 1
			return
		var dmg := Rules.damage_taken(damage, true, player.state.defence(), 3)
		feedback.number(player.global_position, dmg, Color(1.0, 0.35, 0.3))
		if not player.god:
			player.life -= dmg
			if player.life <= 0.0:
				player.life = 0.0
				player.die()

func _on_hero_died() -> void:
	deaths += 1
	crowd.calm_all()
	var lost := player.state.apply_death_penalty(Tuning.death_gold_loss, float(Tuning.death_xp_loss_by_tier[Tuning.world_tier]))
	if hud:
		hud.show_message(GameData.text("msg_died") % int(lost.gold), Tuning.respawn_delay + 1.0)
	await get_tree().create_timer(Tuning.respawn_delay, false).timeout
	respawn_hero()

## Back at the last fire with your gear; a boss (here the unique) resets. Overridden by the strip.
func respawn_hero() -> void:
	player.revive_at(respawn_point())

func respawn_point() -> Vector3:
	return Vector3.ZERO

## The world's interactable near the hero (the strip's fire). Overridden.
func can_interact(_hero: Player) -> bool:
	return false

func try_interact(_hero: Player) -> bool:
	return false

func interact_point(_p: Vector3) -> bool:
	return false

func save_game() -> void:
	pass

# --- Per frame ----------------------------------------------------------------------------------

func _process(delta: float) -> void:
	_occluder_t -= delta
	if Tuning.occluder_fade and _occluder_t <= 0.0:
		_occluder_t = 0.1
		_update_occluders()

## Level blocks between the camera and the hero turn see-through, so the camera never hides the hero.
func _update_occluders() -> void:
	var cam := rig.camera
	var from := cam.global_position
	var to := player.global_position + Vector3(0, 1.0, 0)
	var space := get_world_3d().direct_space_state
	var now: Array[GeometryInstance3D] = []
	var exclude: Array[RID] = []
	for i in 4:
		var q := PhysicsRayQueryParameters3D.create(from, to, Player.WORLD_MASK, exclude)
		var hit := space.intersect_ray(q)
		if hit.is_empty():
			break
		var body := hit.collider as Node
		exclude.append(hit.rid)
		if body and body.name != "Floor":
			var m := body.get_node_or_null("Mesh") as GeometryInstance3D
			if m:
				now.append(m)
	for g in _faded:
		if is_instance_valid(g) and not now.has(g):
			g.transparency = 0.0
	for g in now:
		g.transparency = 0.7
	_faded = now

func faded_occluders() -> Array[GeometryInstance3D]:
	return _faded
