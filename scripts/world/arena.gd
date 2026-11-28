class_name Arena
extends GameWorld
## The M0 grey-box test arena (scenes/main/arena.tscn, built by tools/build_arena.gd): the bench's scene
## and the M0 tests'. Since M1a the game's main scene is the strip (scenes/main/strip.tscn); this arena
## stays as the stress test. Played directly, 150 skeletons hunt an unkillable hero; the M0 area burst
## (A / right trigger in M0) is now the bench's own, fired by `skill.cast`. Bench and tests set
## auto_spawn = false before adding the arena to the tree.

@export var play_enemy_count := 150

var skill: AreaBurst
var nav_region: NavigationRegion3D
var info: Label

func _ready() -> void:
	skill = $Skill
	nav_region = $NavRegion
	info = get_node_or_null("Hud/Info")
	super._ready()
	skill.crowd = crowd
	if info:
		info.visible = false   # the GameHud's overlay (F3) replaces the M0 label
	if auto_spawn:
		player.god = true
		crowd.respawn = true
		crowd.set_preset(play_preset)
		await navigation_ready()
		crowd.spawn(play_enemy_count)
