class_name Arena
extends Node3D
## The M0 grey-box test arena (scenes/main/arena.tscn, built by tools/build_arena.gd).
## Press F5 in the editor: walk with the left stick / WASD or click the ground; face with the right stick or
## the mouse; burst with A / right trigger / right mouse / Q / Space. F2 (or Back) cycles the crowd mode,
## F3 toggles the info overlay. Bench and tests set auto_spawn = false before adding the arena to the tree.

@export var auto_spawn := true
@export var play_enemy_count := 150
@export var play_preset := "b"      ## M0 result: b; c (the VAT far tier) is kept in reserve (docs/M0_RESULTS.md)
@export var atmosphere := true          ## volumetric fog, snow and the shadowed fire light (GPU cost)

@onready var player: Player = $Player
@onready var rig: ArpgCamera = $CameraRig
@onready var crowd: Crowd = $Crowd
@onready var skill: AreaBurst = $Skill
@onready var nav_region: NavigationRegion3D = $NavRegion
@onready var hud: Label = $Hud/Info
@onready var env: WorldEnvironment = $WorldEnvironment

var _hud_timer := 0.0

func _ready() -> void:
	player.rig = rig
	rig.target = player
	rig.snap()
	crowd.player = player
	crowd.camera = rig.camera
	skill.crowd = crowd
	player.skill_cast.connect(skill.cast)
	set_atmosphere(atmosphere)
	if auto_spawn:
		crowd.respawn = true
		crowd.set_preset(play_preset)
		await navigation_ready()
		crowd.spawn(play_enemy_count)

## Resolves once the navigation map has synced with the arena's region (paths and closest points are
## empty or zero before that; the map's first iteration can come before the region joins it).
func navigation_ready() -> void:
	while not is_navigation_ready():
		await get_tree().physics_frame

func is_navigation_ready() -> bool:
	var map := get_world_3d().navigation_map
	if NavigationServer3D.map_get_iteration_id(map) == 0:
		return false
	return NavigationServer3D.map_get_closest_point_owner(map, Vector3(3, 0, 3)) == nav_region.get_rid()

func set_atmosphere(on: bool) -> void:
	atmosphere = on
	env.environment.volumetric_fog_enabled = on
	for n in [$CameraRig/Snow, $NavRegion/Brazier/FireLight]:
		(n as Node3D).visible = on

func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed("debug_crowd_mode"):
		crowd.next_preset()
	elif event.is_action_pressed("debug_overlay"):
		hud.visible = not hud.visible

func _process(delta: float) -> void:
	_hud_timer -= delta
	if _hud_timer > 0.0 or not hud.visible:
		return
	_hud_timer = 0.25
	hud.text = "%d fps   %.1f ms\n%d enemies: %d skinned, %d far (VAT)\ncrowd: %s\nF2 crowd mode   F3 hide" % [
		Engine.get_frames_per_second(), 1000.0 / maxf(1.0, Engine.get_frames_per_second()),
		crowd.enemies.size(), crowd.skinned_count, crowd.vat_count, crowd.describe()]
