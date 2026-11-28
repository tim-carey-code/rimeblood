class_name Strip
extends GameWorld
## M1a's grey-box combat strip (scenes/main/strip.tscn, built by tools/build_strip.gd): a 40 x 120 m road
## with a fire at the start, Hollowed and hound packs (levels 1-2), a champion pack (level 3), one unique
## Hollowed with its minions (level 3) and a far end. Resting at the fire refills life, Warmth and the
## potions by the fire, saves, and fills the road again (respawns every pack), so levels 1-4 can be farmed
## in a few minutes. Dying costs 10% of your gold and brings you back to the fire; the unique resets.

const FIRE_REACH := 3.2               ## m: rest by standing this close and pressing A / F (or clicking it)
const PICKUP_REACH := 1.1

@export var save_enabled := true
@export var save_path := CharacterState.DEFAULT_PATH
@export var load_on_start := true

var fire: Node3D
var spawns: Node3D
var nav_region: NavigationRegion3D
var unique: Enemy
var rests := 0
var _pickups: Array[Dictionary] = []  ## {pos, kind, node}
var _pack_id := 0
var _hollowed: EnemyDef = preload("res://data/enemies/hollowed.tres")
var _hound: EnemyDef = preload("res://data/enemies/frostjaw_hound.tres")

func _ready() -> void:
	fire = $Fire
	spawns = $Spawns
	nav_region = $NavRegion
	# Command-line switches after "--": save=off (agent and smoke runs never touch the owner's save),
	# save_path=user://other.json.
	for a in OS.get_cmdline_user_args():
		if a == "save=off":
			save_enabled = false
		elif a.begins_with("save_path="):
			save_path = a.trim_prefix("save_path=")
	super._ready()
	var loaded := false
	if save_enabled and load_on_start:
		var err := player.state.load_from(save_path)
		loaded = err == ""
		if not loaded and err != "no save":
			push_warning("Strip: save not loaded (%s); starting a new hero" % err)
	if not loaded:
		player.state.reset_new(Tuning.start_gold)
	player.refill()
	player.revive_at(respawn_point())
	crowd.set_preset(play_preset)
	if auto_spawn:
		await navigation_ready()
		reset_area()

func nav_probe_point() -> Vector3:
	return respawn_point()

func respawn_point() -> Vector3:
	return fire.global_position + Vector3(0.0, 0.0, -3.0)

## Rest at the fire: everything comes back.
func rest() -> void:
	rests += 1
	player.refill()
	reset_area()
	save_game()
	if hud:
		hud.show_message(GameData.text("msg_rest"))

## Fills the road again: removes the living and the dead, spawns every pack, puts the potions by the fire.
func reset_area() -> void:
	crowd.clear_hostiles()
	crowd.corpses.clear()
	projectiles.clear()
	unique = null
	_pack_id = 0
	for m: Node in spawns.get_children():
		if m is Marker3D:
			_spawn_pack(m as Marker3D)
	for p in _pickups:
		if is_instance_valid(p.node):
			(p.node as Node).queue_free()
	_pickups.clear()
	var kinds := ["blood", "blood", "warmth", "warmth"]
	for i in kinds.size():
		var a := TAU * i / kinds.size() + 0.4
		_add_pickup(fire.global_position + Vector3(cos(a) * 2.2, 0.0, sin(a) * 2.2), kinds[i])

## A spawn marker's metadata: family, count, level, variant, affixes, radius, name.
func _spawn_pack(m: Marker3D) -> void:
	var family: String = m.get_meta("family", "hollowed")
	var def := _hound if family == "frostjaw_hound" else _hollowed
	var count: int = m.get_meta("count", 1)
	var level: int = m.get_meta("level", 1)
	var variant: String = m.get_meta("variant", "normal")
	var affixes: Array = m.get_meta("affixes", [])
	var radius: float = m.get_meta("radius", 3.0)
	var shown: String = m.get_meta("name", "")
	var minions: int = m.get_meta("minions", 0)
	var pack := _pack_id
	_pack_id += 1
	var map := get_world_3d().navigation_map
	var rng := RandomNumberGenerator.new()
	rng.seed = hash(m.name)
	for i in count + minions:
		var is_minion := i >= count
		var a := TAU * i / maxf(1.0, count + minions) + rng.randf_range(-0.3, 0.3)
		var r := 0.0 if (i == 0 and variant == "unique") else radius * rng.randf_range(0.4, 1.0)
		var p := m.global_position + Vector3(cos(a) * r, 0.0, sin(a) * r)
		p = crowd.ground(NavigationServer3D.map_get_closest_point(map, p))
		var opts := {"level": level, "variant": "minion" if is_minion else variant, "pack": pack, "aggro": false,
				"affixes": (["swift"] if is_minion and affixes.has("swift") else (affixes if not is_minion else []))}
		if not is_minion and shown != "":
			opts["name"] = GameData.text(shown)
		var e := crowd.spawn_enemy(def, p, opts)
		e.facing = Vector3(-cos(a), 0, -sin(a))
		if not is_minion and variant == "unique":
			unique = e

func _add_pickup(pos: Vector3, kind: String) -> void:
	var mi := MeshInstance3D.new()
	var cyl := CylinderMesh.new()
	cyl.top_radius = 0.12
	cyl.bottom_radius = 0.16
	cyl.height = 0.4
	mi.mesh = cyl
	var mat := StandardMaterial3D.new()
	mat.albedo_color = Color(0.7, 0.08, 0.1) if kind == "blood" else Color(0.95, 0.55, 0.15)
	mat.emission_enabled = true
	mat.emission = mat.albedo_color
	mat.emission_energy_multiplier = 0.6
	mi.material_override = mat
	add_child(mi)
	mi.global_position = pos + Vector3(0, 0.2, 0)
	_pickups.append({"pos": pos, "kind": kind, "node": mi})

func pickups_left() -> int:
	return _pickups.size()

func can_interact(hero: Player) -> bool:
	return hero.alive and _flat_dist(hero.global_position, fire.global_position) <= FIRE_REACH

func try_interact(hero: Player) -> bool:
	if not can_interact(hero):
		return false
	rest()
	return true

func interact_point(p: Vector3) -> bool:
	return _flat_dist(p, fire.global_position) <= 1.5 and can_interact(player)

static func _flat_dist(a: Vector3, b: Vector3) -> float:
	return Vector2(a.x - b.x, a.z - b.z).length()

func respawn_hero() -> void:
	player.revive_at(respawn_point())
	# A boss resets (plan §4.1): the unique heals and goes home with its pack.
	if unique and is_instance_valid(unique) and unique.alive:
		unique.health = unique.max_health
	save_game()

func save_game() -> void:
	if save_enabled:
		var err := player.state.save_to(save_path)
		if err != OK:
			push_warning("Strip: save failed (%s)" % error_string(err))

func _notification(what: int) -> void:
	if what == NOTIFICATION_WM_CLOSE_REQUEST and player:
		save_game()

func _process(delta: float) -> void:
	super._process(delta)
	# Auto-pickup by walking over potions (plan §4.1, PROPOSED: gold and potions only).
	for i in range(_pickups.size() - 1, -1, -1):
		var p: Dictionary = _pickups[i]
		if player.alive and _flat_dist(player.global_position, p.pos) <= PICKUP_REACH:
			if player.state.add_potion(p.kind):
				(p.node as Node).queue_free()
				_pickups.remove_at(i)
	if hud and can_interact(player) and hud._msg_t <= 0.0:
		hud.show_message(GameData.text("msg_rest_hint"), 0.6)
