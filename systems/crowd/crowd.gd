class_name Crowd
extends Node3D
## Owns and ticks every crowd body: hostile monsters, the hero's Thralls and the dying. The crowd tricks
## from the 3D brief (section 7) are toggles:
##   anim_mode  PLAYER = one AnimationPlayer per enemy (trick a), TREE = AnimationTree per enemy (trick a,
##              heavier variant), OFF = no animation at all (reference row only)
##   lod        trick b: animation and AI update every 2nd/4th frame by distance, every 8th off-screen,
##              and far enemies move kinematically along their path instead of with move_and_slide
##   vat        trick c: normal enemies beyond Tuning.vat_distance are hidden and drawn by one
##              vertex-animated MultiMesh per family; near ones (and elites, Thralls) keep their skeletons
## Presets (bench and the F2 key): "a", "a_tree", "b" (a + lod: the game's default), "c" (a + lod + vat),
## "c_only" (a + vat), "off".
## Thralls always run at full rate (plan §5: full-rate agents).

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
const CASTER_HEIGHT := 2.0                       ## m: a character's height, for where its shadow falls

signal enemy_died(enemy: Enemy, killer: Node)
signal enemy_damaged(enemy: Enemy, amount: float, source: Node)
signal hero_struck(enemy: Enemy)

@export var def: EnemyDef             ## the bench's and tests' enemy type for spawn(count)
@export var merge_meshes := true      ## merge each model's skinned parts into one mesh instance
var night_look := false               ## M2: enemies get the night material (cyan eyes, cold rim; tells glow harder)
var anim_mode := AnimMode.PLAYER
var lod := false
var vat := false
var preset := "a"
var respawn := false                  ## bench: killed enemies come back at the spawn ring
var spawn_ring := Vector2(22.0, 34.0) ## min and max spawn distance from the player
var spawn_level := 0                  ## monster level for spawn(count); 0 = fixed bench life
var player: Node3D
var camera: Camera3D
var sun: DirectionalLight3D           ## for far-tier shadow culling
var corpses: Corpses
var enemies: Array[Enemy] = []        ## living hostiles
var allies: Array[Enemy] = []         ## the hero's Thralls (living)
var dying: Array[Enemy] = []          ## playing their death clip
var rising: Array[Enemy] = []         ## Thralls playing their rise clip
var kills := 0
var frame := 0
var skinned_count := 0
var vat_count := 0                    ## enemies in the far tier (on screen or not)
var vat_drawn := 0                    ## far-tier enemies drawn (on screen, or casting a shadow on screen)
var vat_shadow_only := 0              ## of vat_drawn: off screen, drawn for their shadow
# Per-frame timings (microseconds), read by the bench after each frame.
var anim_us := 0
var ai_us := 0
var move_us := 0
var vat_us := 0
var nav_query_us := 0                 ## added to by Enemy.ai_tick
var nav_queries := 0
var last_avoidance_cb_us := 0         ## when the navigation server last delivered an avoidance result

var shot_dir := Vector3.ZERO         ## M4c: the flight of the projectile whose hit is being dealt (ZERO: not a projectile)
var _tree_roots := {}
var _materials := {}
var _vat := {}                        ## def id -> {"data", "mm", "mmi", "buf"}
var _rng := RandomNumberGenerator.new()
var _frustum: Array[Plane] = []
var _spawn_index := 0
var _flashing: Array[Enemy] = []
var _attackers := {}                  ## Enemy -> time it last hit the hero or a Thrall
var _hero_targets := {}               ## Enemy -> time the hero last hit it (minions join the hero's fight)
var _time := 0.0
var _shadow_offset := Vector3.ZERO

func _ready() -> void:
	_rng.seed = 7
	process_priority = 10
	process_physics_priority = 10
	if corpses == null:
		corpses = Corpses.new()
		corpses.name = "Corpses"
		corpses.cap = Tuning.corpse_cap
		corpses.crowd = self
		add_child(corpses)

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
	if not vat:
		for e in enemies:
			_set_tier(e, 0)
		for k: String in _vat:
			(_vat[k].mm as MultiMesh).visible_instance_count = 0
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

func hero_alive() -> bool:
	return player != null and player.get("alive") != false

## The hero is in a town (owner 2026-11-30: no fighting there, Diablo II's): monsters neither wake on him nor follow him in.
func hero_in_town() -> bool:
	return player != null and bool(player.get("in_town"))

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

## Shared materials per family and variant: [base, tell glow, hit flash]. The family tint multiplies the
## model's own texture; champions are tinted blue, uniques gold (plan §7). Empty for an untinted normal
## enemy (the M0 bench enemy keeps its own material, so its numbers stay comparable).
func materials_for(d: EnemyDef, variant: String, corpse := false) -> Array:
	var key := "%s:%s:%s:%s" % [d.id, variant, corpse, night_look]
	if _materials.has(key):
		return _materials[key]
	var tint := d.tint
	match variant:
		"champion": tint = tint * Color(0.55, 0.7, 1.25)
		"unique": tint = tint * Color(1.25, 1.05, 0.55)
	if corpse:
		tint = tint * Color(0.55, 0.55, 0.6)
	var out: Array = []
	if night_look and not corpse:
		out = _night_materials(d, tint)
	elif tint != Color(1, 1, 1) or variant != "normal":
		var src := _source_material(d)
		var base: BaseMaterial3D = src.duplicate() if src else StandardMaterial3D.new()
		base.albedo_color = base.albedo_color * tint
		var tell: BaseMaterial3D = base.duplicate()
		tell.emission_enabled = true
		tell.emission = Color(0.37, 0.88, 1.0)          # the Leeched's cold cyan (plan §9 palette)
		tell.emission_energy_multiplier = 0.9
		var hit: BaseMaterial3D = base.duplicate()
		hit.emission_enabled = true
		hit.emission = Color(1.0, 0.85, 0.8)
		hit.emission_energy_multiplier = 1.6
		out = [base, tell, hit]
	_materials[key] = out
	return out

## The night look's four materials (base, tell, hit flash, dying): the family texture and tint, cyan eyes and a
## cold rim (systems/look/enemy_night.gdshader). The tell glows cold cyan over the body; the dying lose their eyes.
func _night_materials(d: EnemyDef, tint: Color) -> Array:
	var src := _source_material(d)
	var base := ShaderMaterial.new()
	base.shader = preload("res://systems/look/enemy_night.gdshader")
	if src and src.albedo_texture:
		base.set_shader_parameter("albedo_tex", src.albedo_texture)
	base.set_shader_parameter("tint", (src.albedo_color if src else Color.WHITE) * tint)
	base.set_shader_parameter("eye_color", Tuning.eye_color)
	base.set_shader_parameter("eye_glow", Tuning.eye_glow)
	if d.eye_mask:
		base.set_shader_parameter("eye_masked", true)
		base.set_shader_parameter("eye_mask", d.eye_mask)
	base.set_shader_parameter("rim_color", Tuning.enemy_rim_color)
	base.set_shader_parameter("rim", Tuning.enemy_rim)
	base.set_shader_parameter("body_glow", 0.0)
	var tell: ShaderMaterial = base.duplicate()
	tell.set_shader_parameter("body_color", Tuning.eye_color)
	tell.set_shader_parameter("body_glow", Tuning.tell_glow_night)
	tell.set_shader_parameter("eye_glow", Tuning.eye_glow * 1.8)
	var hit: ShaderMaterial = base.duplicate()
	hit.set_shader_parameter("body_color", Color(1.0, 0.85, 0.8))
	hit.set_shader_parameter("body_glow", 1.2)
	var dead: ShaderMaterial = base.duplicate()
	dead.set_shader_parameter("eye_glow", 0.0)
	dead.set_shader_parameter("rim", Tuning.enemy_rim * 0.4)
	return [base, tell, hit, dead]

func _source_material(d: EnemyDef) -> BaseMaterial3D:
	var m: Node = d.model_scene.instantiate()
	var found: BaseMaterial3D = null
	for n in m.find_children("*", "MeshInstance3D"):
		var mi := n as MeshInstance3D
		if mi.mesh and mi.mesh.get_surface_count() > 0:
			var mat := mi.get_active_material(0)
			if mat is BaseMaterial3D:
				found = mat
				break
	m.free()
	return found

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
		Enemy.set_loop_once(e.anim_player.get_animation(e.def.attack_anim))
		e.anim_tree = t
		t.active = true
	else:
		e.anim_player.play(e.current_anim(), 0.0, e.def.walk_anim_speed if e.current_anim() == e.def.walk_anim else 1.0)
	e.advance_anim(0.0)

# --- Spawning --------------------------------------------------------------------------------------

## Bench and tests: N enemies of `def` in the spawn ring round the player, already hunting.
func spawn(count: int) -> void:
	for i in count:
		spawn_enemy(def, _spawn_point(), {"level": spawn_level, "aggro": true})

## One body. opts: team, variant, level, affixes, pack, summoned, aggro, name.
func spawn_enemy(d: EnemyDef, pos: Vector3, opts := {}) -> Enemy:
	var e := Enemy.new()
	e.name = "Enemy%d" % _spawn_index
	e.phase = _spawn_index % 8
	_spawn_index += 1
	e.setup(d, self, anim_mode == AnimMode.TREE, merge_meshes, opts)
	e.position = pos
	add_child(e)
	e.reset_physics_interpolation()
	if e.team == Enemy.Team.ALLY:
		allies.append(e)
	else:
		enemies.append(e)
	return e

## A Thrall at `pos` for a hero of `hero_level` with Raise Thrall at `rank` (plan §5 numbers).
func spawn_thrall(d: EnemyDef, pos: Vector3, hero_level: int, rank: int, rising_clip := true) -> Enemy:
	return spawn_minion(d, pos, hero_level, rank, "raise_thrall", rising_clip)

## M4b: any minion skill's minion (Raise Thrall, Raise Wailer): life = life_share x R(L) x rank, blows = the skill's
## damage x rank (§5's numbers in data/skills/leechwright.json).
func spawn_minion(d: EnemyDef, pos: Vector3, hero_level: int, rank: int, skill_id := "raise_thrall", rising_clip := true) -> Enemy:
	var s := GameData.skill(skill_id)
	var e := spawn_enemy(d, pos, {"team": Enemy.Team.ALLY, "level": hero_level, "aggro": true})
	e.set_meta("skill", skill_id)
	var life := float(s.get("life_share", 0.4)) * Rules.ref_life(hero_level) * Rules.rank_mult(float(s.get("life_per_rank", 0.12)), rank)
	e.max_health = life
	e.health = life
	var dmg: Array = s.get("damage", [5, 9])
	var m := Rules.rank_mult(float(s.get("per_rank", 0.15)), rank)
	e.hit_roll = Vector2(float(dmg[0]) * m, float(dmg[1]) * m)
	e.hit_damage = (e.hit_roll.x + e.hit_roll.y) * 0.5
	if rising_clip:
		e.start_rising()
		rising.append(e)
		e.state_t = 0.0
	return e

func clear() -> void:
	for list: Array in [enemies, allies, dying, rising]:
		for e: Enemy in list:
			e.queue_free()
	enemies.clear()
	allies.clear()
	dying.clear()
	rising.clear()
	_flashing.clear()
	_attackers.clear()
	_hero_targets.clear()

## Takes one hostile out of the world with no death (C1: an event's leftover target, or a hunt's quarry that got away).
func remove_enemy(e: Enemy) -> void:
	if not is_instance_valid(e):
		return
	enemies.erase(e)
	dying.erase(e)
	_flashing.erase(e)
	_attackers.erase(e)
	_hero_targets.erase(e)
	for a in allies:
		if a.foe == e:
			a.foe = null
	e.queue_free()

func clear_hostiles() -> void:
	clear_casters()
	for list: Array in [enemies, dying]:
		for e: Enemy in list:
			e.queue_free()
	enemies.clear()
	dying.clear()
	_flashing = _flashing.filter(func(x: Enemy) -> bool: return x.team == Enemy.Team.ALLY and is_instance_valid(x))
	_attackers.clear()
	_hero_targets.clear()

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
			return ground(q)
	return ground(home)

## Navmesh points sit a little above the floor (Recast cell height); put the feet on the ground.
func ground(p: Vector3) -> Vector3:
	var q := PhysicsRayQueryParameters3D.create(p + Vector3.UP * 2.0, p + Vector3.DOWN * 3.0, 1)
	var hit := get_world_3d().direct_space_state.intersect_ray(q)
	return hit.position if hit else p

# --- Targets ---------------------------------------------------------------------------------------

## A pack wakes together: this enemy and its pack mates within the call radius start hunting.
func wake(e: Enemy) -> void:
	if e.aggro and not e.returning:
		return
	e.aggro = true
	e.returning = false
	_react_late(e)
	if e.pack < 0:
		return
	var r2 := Tuning.pack_call_radius * Tuning.pack_call_radius
	for o in enemies:
		if o.pack == e.pack and not o.aggro and o.global_position.distance_squared_to(e.global_position) < r2 * 4.0:
			o.aggro = true
			o.returning = false
			_react_late(o)

## A family with a wake delay (the Leeched) stands a moment after it is woken; each body draws its own, so a pack
## lurches off raggedly, not as one. Looks and timing only: no number in a rule depends on the draw.
func _react_late(e: Enemy) -> void:
	var d := e.def.wake_delay
	if d.y > 0.0 and e.team == Enemy.Team.HOSTILE:
		e.react_t = randf_range(d.x, d.y)

## Hostiles go for the hero, or a Thrall (or event ally) that is in their way (clearly closer and within 5 m).
func pick_foe_for_hostile(e: Enemy) -> Node3D:
	if not hero_alive():
		return null
	var p := e.global_position
	var best: Node3D = player
	var best_d := p.distance_squared_to(player.global_position) * 0.6
	for a in allies:
		if a.state == Enemy.State.RISING or a.downed or a.guest == "flee" or (a.guest != "" and a.leave_to != Vector3.INF):
			continue
		var d := p.distance_squared_to(a.global_position)
		if d < 25.0 and d < best_d:
			best_d = d
			best = a
	return best

## Thralls (plan §5): the hero's locked target within 15 m, else the nearest enemy that hit the hero or a
## Thrall, or that the hero hit (owner playtest 2026-12-01: minions stood by while the hero shot a pack from range),
## within 8 s, else none (they follow the hero).
func pick_foe_for_ally(a: Enemy) -> Node3D:
	if player == null or bool(player.get("in_town")):
		return null                      # in town minions follow, never fight (owner 2026-11-30)
	var hero := player.global_position
	var engage2 := Tuning.thrall_engage * Tuning.thrall_engage
	var lock: Variant = player.get("lock_target")
	if is_instance_valid(lock) and lock is Enemy and (lock as Enemy).alive and (lock as Enemy).global_position.distance_squared_to(hero) <= engage2:
		return lock
	if is_instance_valid(a.foe) and a.foe is Enemy and (a.foe as Enemy).alive and (a.foe as Enemy).team == Enemy.Team.HOSTILE \
			and a.foe.global_position.distance_squared_to(hero) <= engage2:
		return a.foe
	var best: Enemy = null
	var best_d := INF
	for list: Dictionary in [_attackers, _hero_targets]:
		for k in list.keys():
			# Keys can be freed mid-run (a body's corpse is freed while the dictionary still holds it), and a
			# typed `for k: Enemy` conversion or even `k is Enemy` throws on a freed key before the body can
			# check it — validity first, then type.
			if not is_instance_valid(k) or not k is Enemy:
				list.erase(k)
				continue
			var foe: Enemy = k as Enemy
			if not foe.alive or _time - float(list[foe]) > 8.0:
				list.erase(foe)
				continue
			if foe.global_position.distance_squared_to(hero) > engage2:
				continue
			var d := foe.global_position.distance_squared_to(a.global_position)
			if d < best_d:
				best_d = d
				best = foe
	return best

## World events: an event ally's foe, the nearest living hostile within 10 m of it that stands inside its event's
## circle (plus 4 m); else what the Thralls would pick, if that is inside the circle too; else none.
func pick_foe_for_guest(a: Enemy) -> Node3D:
	var best: Enemy = null
	var best_d := Tuning.event_ally_sight * Tuning.event_ally_sight
	var lim2 := (a.guard_r + 4.0) * (a.guard_r + 4.0)
	for e in enemies:
		if not e.alive or e.def.inert:
			continue
		if _flat2(e.global_position, a.guard_at) > lim2:
			continue
		var d := _flat2(e.global_position, a.global_position)
		if d < best_d:
			best_d = d
			best = e
	if best:
		return best
	var f := pick_foe_for_ally(a)
	if f and _flat2(f.global_position, a.guard_at) <= lim2:
		return f
	return null

static func _flat2(p: Vector3, q: Vector3) -> float:
	return Vector2(p.x - q.x, p.z - q.z).length_squared()

## The hero's minions (Thralls, Wailers): every ally but the event allies (World events: they never count to the cap).
func thrall_count() -> int:
	var n := 0
	for a in allies:
		if a.guest == "":
			n += 1
	return n

## World events: an event ally leaves the world with no death (it walked off, or its event ended).
func remove_ally(a: Enemy) -> void:
	if not is_instance_valid(a):
		return
	allies.erase(a)
	rising.erase(a)
	_flashing.erase(a)
	_attackers.erase(a)
	for e in enemies:
		if e.foe == a:
			e.foe = null
	a.queue_free()

func teleport_near_hero(a: Enemy) -> void:
	var p := player.global_position + Vector3(_rng.randf_range(-2.0, 2.0), 0.0, _rng.randf_range(-2.0, 2.0))
	var map := get_world_3d().navigation_map
	a.global_position = ground(NavigationServer3D.map_get_closest_point(map, p))
	a.reset_physics_interpolation()
	a.foe = null
	a.path = PackedVector3Array()

# --- Damage ---------------------------------------------------------------------------------------

## A body's blow landed on its foe (the hero, a Thrall or, for Thralls, a hostile).
func enemy_strike(e: Enemy, foe: Node3D) -> void:
	if foe is Enemy:
		var target := foe as Enemy
		var dmg := e.hit_damage
		if e.hit_roll.y > 0.0:
			dmg = _rng.randf_range(e.hit_roll.x, e.hit_roll.y)
		if e.fed_t > 0.0:
			dmg *= 1.0 + e.fed_bonus          # Gorge: a fed Thrall hits harder
		if e.team == Enemy.Team.HOSTILE:
			_attackers[e] = _time
		damage_enemy(target, dmg, e)
	elif foe and foe.has_method("take_enemy_hit"):
		_attackers[e] = _time
		foe.take_enemy_hit(e)
		hero_struck.emit(e)

## Damage to any crowd body. Returns true if it killed it.
## `kind` (M4a): "physical", "blood", "fire", "cold" or "" (untyped): the Iceskin and Heatless affixes and a
## Rime-Caller's ice shield change what lands (Enemy.taken()).
func damage_enemy(e: Enemy, amount: float, source: Node = null, kind := "") -> bool:
	if not is_instance_valid(e) or not e.alive:
		return false
	# Normalise a freed source first: the signal's `source: Node` parameter and every listener's typed check
	# (`source is Enemy`) reject a freed instance before the guard below the emit is reached.
	if source != null and not is_instance_valid(source):
		source = null
	# M4c: a Barrow-Kin's shield takes part of a projectile that comes at its front (Projectiles sets shot_dir).
	if shot_dir != Vector3.ZERO and e.shield_faces(shot_dir):
		amount *= 1.0 - e.def.front_block
		e.blocked += 1
	amount = e.taken(amount, kind)
	var killed := e.take_hit(amount)
	enemy_damaged.emit(e, amount, source)
	if is_instance_valid(source) and source is Enemy and e.team == Enemy.Team.ALLY:
		_attackers[source] = _time
	elif source != null and source == player and e.team == Enemy.Team.HOSTILE:
		_hero_targets[e] = _time
	if not killed:
		e.flash_t = 0.09
		if e.state != Enemy.State.WINDUP:
			e.set_glow(2)
		if not _flashing.has(e):
			_flashing.append(e)
	else:
		_on_killed(e, source)
	return killed

## Area hit (the M0 bench burst). Returns how many enemies it hit.
func apply_area_hit(center: Vector3, radius: float, damage: float, source: Node = null) -> int:
	var hits := 0
	var r2 := radius * radius
	for e: Enemy in enemies.duplicate():
		var d := e.global_position - center
		d.y = 0.0
		if d.length_squared() <= r2:
			hits += 1
			damage_enemy(e, damage, source)
	return hits

## Living hostiles within `radius` of `p` (flat), nearest first.
func hostiles_near(p: Vector3, radius: float) -> Array[Enemy]:
	var out: Array[Enemy] = []
	var r2 := radius * radius
	for e in enemies:
		var d := e.global_position - p
		d.y = 0.0
		if d.length_squared() <= r2:
			out.append(e)
	out.sort_custom(func(a: Enemy, b: Enemy) -> bool: return a.global_position.distance_squared_to(p) < b.global_position.distance_squared_to(p))
	return out

func _on_killed(e: Enemy, killer: Node) -> void:
	if e.team == Enemy.Team.HOSTILE:
		if not e.def.inert:
			kills += 1
		enemies.erase(e)
	else:
		allies.erase(e)
	_attackers.erase(e)
	_hero_targets.erase(e)
	_flashing.erase(e)
	e.start_dying()
	dying.append(e)
	enemy_died.emit(e, killer)

## After the death clip: a hostile becomes a static corpse (or, in the bench, comes back at the ring).
func _finish_death(e: Enemy) -> void:
	dying.erase(e)
	if e.team == Enemy.Team.HOSTILE and corpses and not e.def.inert and not e.has_meta("no_corpse"):
		# Physics can reach the deadline before the render tick advances the clip.
		if e.def.full_death_anim and e.anim_player.has_animation(e.def.death_anim):
			e.anim_player.play(e.def.death_anim)
			e.anim_player.seek(e.death_time(), true)
		corpses.add(e.def, e.variant, e.level, e.global_position, e.model.rotation.y, e._size_mult(), e.mesh)
	if respawn and e.team == Enemy.Team.HOSTILE and not e.def.inert:
		e.respawn_at(_spawn_point())
		enemies.append(e)
	else:
		e.queue_free()

func force_skinned(e: Enemy) -> void:
	_set_tier(e, 0)

# --- Per-frame work -------------------------------------------------------------------------------

## Drops freed bodies from every Crowd list before any typed read (a body freed outside the Crowd's own flow —
## test code, a zone streamed out — leaves a stale pointer in a typed Array[Enemy]). `is_instance_valid` must
## come first: in Godot 4, even `e is Enemy` throws on a freed instance.
func _sweep_freed() -> void:
	for list: Array in [enemies, allies, dying, rising]:
		for i in range(list.size() - 1, -1, -1):
			if not is_instance_valid(list[i]):
				list.remove_at(i)

func _process(delta: float) -> void:
	frame += 1
	_time += delta
	_sweep_freed()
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
		if vat and e.variant == "normal" and e.def.vat_path != "":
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
			if e.brain:
				every = 1                 # M4b: a boss's fight runs every frame (its tells and charges are timed)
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
	# Thralls, the dying and the rising animate every frame (few, and near the hero).
	if anim_mode != AnimMode.OFF:
		for list: Array in [allies, dying, rising]:
			for e: Enemy in list:
				e.advance_anim(delta + e.anim_acc)
				e.anim_acc = 0.0
				skinned_count += 1
	# Hit flashes end.
	if not _flashing.is_empty():
		for i in range(_flashing.size() - 1, -1, -1):
			var f := _flashing[i]
			if not is_instance_valid(f):
				_flashing.remove_at(i)
				continue
			f.flash_t -= delta
			if f.flash_t <= 0.0:
				if f.alive and f.state != Enemy.State.WINDUP:
					f.set_glow(0)
				_flashing.remove_at(i)
	_cull_shadows()
	var t1 := Time.get_ticks_usec()
	anim_us = t1 - t0
	if vat:
		_update_far_tier()
	vat_us = Time.get_ticks_usec() - t1

func _physics_process(delta: float) -> void:
	nav_query_us = 0
	nav_queries = 0
	var map := get_world_3d().navigation_map
	if NavigationServer3D.map_get_iteration_id(map) == 0:
		ai_us = 0
		move_us = 0
		return
	var t0 := Time.get_ticks_usec()
	# A body freed outside the Crowd's own flow leaves a stale entry; drop it before any typed read.
	_sweep_freed()
	for e in enemies:
		e.ai_acc += delta
		if not lod or not Tuning.lod_ai_scale or (frame + e.phase) % e.lod_every == 0:
			nav_queries += e.ai_tick(e.ai_acc, map)
			e.ai_acc = 0.0
	for a in allies:
		if a.state != Enemy.State.RISING:
			nav_queries += a.ai_tick(delta, map)
	for i in range(dying.size() - 1, -1, -1):
		var d := dying[i]
		d.state_t += delta
		if d.state_t >= d.death_time():
			_finish_death(d)
	for i in range(rising.size() - 1, -1, -1):
		var r := rising[i]
		r.state_t += delta
		if r.state_t >= r.rise_time():
			rising.remove_at(i)
			r.finish_rising()
	var t1 := Time.get_ticks_usec()
	ai_us = t1 - t0 - nav_query_us
	for e in enemies:
		e.move_tick(delta, not lod or e.lod_every == 1 or e.brain != null)
	for a in allies:
		a.move_tick(delta, true)
	move_us = Time.get_ticks_usec() - t1
	_tick_casters(delta)

## The hero died: every hostile forgets it and walks home.
func calm_all() -> void:
	for e in enemies:
		e.aggro = false
		e.returning = true
		e.foe = null
		if e.state == Enemy.State.WINDUP or e.state == Enemy.State.RECOVER:
			e.set_glow(0)
			e.state = Enemy.State.CHASE
	_attackers.clear()
	_hero_targets.clear()

# --- Far tier (trick c) ---------------------------------------------------------------------------

func _batch(d: EnemyDef) -> Dictionary:
	if _vat.has(d.id):
		return _vat[d.id]
	var out := {}
	if d.vat_path != "" and ResourceLoader.exists(d.vat_path):
		var data: VatData = load(d.vat_path)
		var mat := ShaderMaterial.new()
		mat.shader = preload("res://systems/crowd/vat.gdshader")
		mat.set_shader_parameter("vat_pos", data.pos_tex)
		mat.set_shader_parameter("vat_nrm", data.nrm_tex)
		mat.set_shader_parameter("albedo_tex", data.albedo)
		mat.set_shader_parameter("fps", data.fps)
		mat.set_shader_parameter("tint", d.tint)
		var mm := MultiMesh.new()
		mm.transform_format = MultiMesh.TRANSFORM_3D
		mm.use_custom_data = true
		mm.mesh = data.mesh
		mm.instance_count = maxi(enemies.size(), 1)
		mm.visible_instance_count = 0
		var mmi := MultiMeshInstance3D.new()
		mmi.name = "VatCrowd_" + String(d.id)
		mmi.multimesh = mm
		mmi.material_override = mat
		mmi.top_level = true
		mmi.physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
		mmi.custom_aabb = AABB(Vector3.ZERO, Vector3.ONE * 0.01)   # tightened every frame to the drawn instances
		add_child(mmi)
		out = {"data": data, "mm": mm, "mmi": mmi, "buf": PackedFloat32Array()}
	else:
		push_warning("Crowd: no baked VAT for %s (run tools/bake_vat.gd); it stays skinned" % d.id)
	_vat[d.id] = out
	return out

## True if a character standing at `p` (about 2 m tall) can be on screen. Frustum planes face outward.
func in_view(p: Vector3, radius := 1.3) -> bool:
	var c := p + Vector3(0.0, 1.0, 0.0)
	for plane in _frustum:
		if plane.distance_to(c) > radius:
			return false
	return true

## Where a character's shadow falls, relative to its feet (from the sun's direction).
func shadow_offset() -> Vector3:
	if sun == null or not sun.visible or not sun.shadow_enabled:
		return Vector3.ZERO
	var d := -sun.global_transform.basis.z
	if d.y > -0.05:
		return Vector3.ZERO
	return Vector3(d.x, 0.0, d.z) / -d.y * CASTER_HEIGHT

## Drawn in the far tier: on screen, or off screen but its shadow reaches the screen (so shadows stay
## consistent at the screen edge instead of vanishing with their caster).
func far_drawn(p: Vector3) -> int:
	if in_view(p):
		return 1
	if _shadow_offset != Vector3.ZERO and (in_view(p + _shadow_offset) or in_view(p + _shadow_offset * 0.5)):
		return 2
	return 0

func vat_data(d: EnemyDef = null) -> VatData:
	var b := _batch(d if d else def)
	return b.get("data")

func multimesh(d: EnemyDef = null) -> MultiMesh:
	var b := _batch(d if d else def)
	return b.get("mm")

func multimesh_instance(d: EnemyDef = null) -> MultiMeshInstance3D:
	var b := _batch(d if d else def)
	return b.get("mmi")

func _set_tier(e: Enemy, t: int) -> void:
	if e.tier == t:
		return
	if t == 1 and _batch(e.def).is_empty():
		return
	e.tier = t
	e.model.visible = t == 0
	if t == 0 and anim_mode != AnimMode.OFF:
		e.advance_anim(e.anim_acc)
		e.anim_acc = 0.0

func _update_far_tier() -> void:
	_shadow_offset = shadow_offset()
	vat_drawn = 0
	vat_shadow_only = 0
	var per := {}
	for e in enemies:
		if e.tier != 1:
			continue
		if not per.has(e.def.id):
			per[e.def.id] = []
		per[e.def.id].append(e)
	for id: StringName in _vat:
		var b: Dictionary = _vat[id]
		if b.is_empty():
			continue
		var list: Array = per.get(id, [])
		_fill_batch(b, list)

func _fill_batch(b: Dictionary, list: Array) -> void:
	var mm: MultiMesh = b.mm
	var mmi: MultiMeshInstance3D = b.mmi
	var data: VatData = b.data
	var cap := maxi(enemies.size(), 1)
	if mm.instance_count < cap:
		mm.instance_count = cap
	var buf: PackedFloat32Array = b.buf
	if buf.size() != mm.instance_count * 16:
		buf.resize(mm.instance_count * 16)
	var k := 0
	var lo := Vector3(INF, INF, INF)
	var hi := Vector3(-INF, -INF, -INF)
	for e: Enemy in list:
		var drawn := far_drawn(e.global_position)
		if drawn == 0:
			continue   # neither it nor its shadow can be seen
		if drawn == 2:
			vat_shadow_only += 1
		var xf := e.get_global_transform_interpolated() * e.model.transform
		var bs := xf.basis
		var o := k * 16
		buf[o] = bs.x.x; buf[o + 1] = bs.y.x; buf[o + 2] = bs.z.x; buf[o + 3] = xf.origin.x
		buf[o + 4] = bs.x.y; buf[o + 5] = bs.y.y; buf[o + 6] = bs.z.y; buf[o + 7] = xf.origin.y
		buf[o + 8] = bs.x.z; buf[o + 9] = bs.y.z; buf[o + 10] = bs.z.z; buf[o + 11] = xf.origin.z
		lo = lo.min(xf.origin)
		hi = hi.max(xf.origin)
		var anim := e.current_anim()
		var c := data.clip(anim)
		buf[o + 12] = c.x
		buf[o + 13] = c.y
		buf[o + 14] = e.vat_offset
		buf[o + 15] = e.def.walk_anim_speed if anim == e.def.walk_anim else 1.0
		k += 1
	b.buf = buf
	mm.buffer = buf
	mm.visible_instance_count = k
	vat_drawn += k
	# A tight box round the drawn instances (plus one character's animated extent), so the batch is culled
	# from views and shadow passes it is not in, instead of a fixed box covering the whole level.
	if k > 0:
		mmi.custom_aabb = AABB(lo + VAT_PAD_MIN, hi - lo + VAT_PAD_SIZE)
	else:
		mmi.custom_aabb = AABB(Vector3.ZERO, Vector3.ONE * 0.01)

# --- M4a: the Rime-Callers' shards and ice shields ---------------------------------------------------------

var _shards: Array = []               ## {node, pos, dir, left, src}
var _tells: Array = []                ## {node, t}: the pale blue aim lines of shards being wound up
var _shielded: Array[Enemy] = []
var shards_hit := 0                   ## shards that hit the hero (tests)
static var _shard_mesh: Mesh
static var _tell_mat: StandardMaterial3D
static var _shell_mesh: SphereMesh

## The tell (§7 telegraph rule 2: cold is pale blue with a dark edge): a line on the ground along the shard's path
## for as long as the wind-up lasts.
func caster_tell(e: Enemy, at: Vector3) -> void:
	if _tell_mat == null:
		_tell_mat = StandardMaterial3D.new()
		_tell_mat.albedo_color = Color(0.62, 0.85, 1.0, 0.55)
		_tell_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		_tell_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		_tell_mat.emission_enabled = true
		_tell_mat.emission = Color(0.4, 0.75, 1.0)
	var from := e.global_position
	var dir := at - from
	dir.y = 0.0
	if dir.length() < 0.1:
		return
	var len := e.def.cast_range + 2.0
	var mi := MeshInstance3D.new()
	var bm := BoxMesh.new()
	bm.size = Vector3(0.7, 0.02, len)
	mi.mesh = bm
	mi.material_override = _tell_mat
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(mi)
	mi.global_position = from + dir.normalized() * len * 0.5 + Vector3(0, 0.06, 0)
	mi.rotation.y = atan2(dir.x, dir.z)
	_tells.append({"node": mi, "t": e.def.tell})

## The shard leaves the caster towards where the hero stood when the tell began.
func caster_shard(e: Enemy, at: Vector3) -> void:
	if _shard_mesh == null:
		var p := PrismMesh.new()
		p.size = Vector3(0.18, 0.7, 0.18)
		var m := StandardMaterial3D.new()
		m.albedo_color = Color(0.75, 0.9, 1.0)
		m.emission_enabled = true
		m.emission = Color(0.5, 0.85, 1.0)
		m.emission_energy_multiplier = 2.0
		p.material = m
		_shard_mesh = p
	var dir := at - e.global_position
	dir.y = 0.0
	dir = dir.normalized() if dir.length() > 0.1 else e.facing
	var mi := MeshInstance3D.new()
	mi.mesh = _shard_mesh
	add_child(mi)
	var pos := e.global_position + Vector3(0, 1.1, 0) + dir * 0.6
	mi.global_position = pos
	mi.look_at(pos + dir, Vector3.UP)
	mi.rotate_object_local(Vector3.RIGHT, -PI * 0.5)
	_shards.append({"node": mi, "pos": pos, "dir": dir, "left": e.def.cast_range + 4.0, "src": e, "speed": e.def.shard_speed})

## Puts an ice shield on a pack-mate within 9 m that is fighting and has none (the most hurt first). True if one went on.
func shield_ally(e: Enemy) -> bool:
	if e.def.shield_share <= 0.0:
		return false
	var best: Enemy = null
	var best_share := 2.0
	for o in enemies:
		if o == e or not o.alive or o.has_shield() or not o.aggro or o.def.inert:
			continue
		if o.global_position.distance_squared_to(e.global_position) > 81.0:
			continue
		var share := o.health / maxf(1.0, o.max_health)
		if share < best_share:
			best_share = share
			best = o
	if best == null:
		return false
	best.shield = e.def.shield_share * best.max_health
	best.shield_t = e.def.shield_time
	if _shell_mesh == null:
		_shell_mesh = SphereMesh.new()
		_shell_mesh.radius = 0.9
		_shell_mesh.height = 2.2
		var m := StandardMaterial3D.new()
		m.albedo_color = Color(0.6, 0.85, 1.0, 0.25)
		m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		m.emission_enabled = true
		m.emission = Color(0.35, 0.7, 1.0)
		m.emission_energy_multiplier = 0.6
		_shell_mesh.material = m
	var shell := best.get_node_or_null("IceShell") as MeshInstance3D
	if shell == null:
		shell = MeshInstance3D.new()
		shell.name = "IceShell"
		shell.mesh = _shell_mesh
		shell.position = Vector3(0, 1.0, 0)
		shell.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		best.add_child(shell)
	shell.visible = true
	if not _shielded.has(best):
		_shielded.append(best)
	return true

# --- M4b: the Wailers' Blood bolts -------------------------------------------------------------------------

var _ally_bolts: Array = []           ## {node, pos, target, speed, dmg, src}
var ally_bolts_hit := 0               ## tests
static var _ally_bolt_mesh: SphereMesh

## A Wailer's bolt: flies at its target (it follows it; a minion's bolt does not miss) and lands its blow as Blood.
func ally_bolt(src: Enemy, target: Enemy) -> void:
	if _ally_bolt_mesh == null:
		_ally_bolt_mesh = SphereMesh.new()
		_ally_bolt_mesh.radius = 0.16
		_ally_bolt_mesh.height = 0.32
		_ally_bolt_mesh.radial_segments = 8
		_ally_bolt_mesh.rings = 4
		_ally_bolt_mesh.material = Projectiles._glow(Color(0.7, 0.04, 0.05), Color(1.0, 0.12, 0.1), 2.0)
	var mi := MeshInstance3D.new()
	mi.mesh = _ally_bolt_mesh
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(mi)
	var pos := src.global_position + Vector3(0, 1.2, 0) + src.facing * 0.5
	mi.global_position = pos
	var dmg := src.hit_damage
	if src.hit_roll.y > 0.0:
		dmg = _rng.randf_range(src.hit_roll.x, src.hit_roll.y)
	_ally_bolts.append({"node": mi, "pos": pos, "target": target, "speed": src.def.shard_speed, "dmg": dmg, "src": src, "left": 30.0})

func _tick_ally_bolts(delta: float) -> void:
	for i in range(_ally_bolts.size() - 1, -1, -1):
		var b: Dictionary = _ally_bolts[i]
		var t: Enemy = b.target if is_instance_valid(b.target) else null
		var done := t == null or not t.alive or float(b.left) <= 0.0
		if not done:
			var goal := t.global_position + Vector3(0, 1.0, 0)
			var to := goal - (b.pos as Vector3)
			var step := float(b.speed) * delta
			b.left = float(b.left) - step
			if to.length() <= step + 0.4:
				ally_bolts_hit += 1
				damage_enemy(t, float(b.dmg), b.src if is_instance_valid(b.src) else null, "blood")
				done = true
			else:
				b.pos = (b.pos as Vector3) + to.normalized() * step
				(b.node as Node3D).global_position = b.pos
		if done:
			(b.node as Node).queue_free()
			_ally_bolts.remove_at(i)

func _tick_casters(delta: float) -> void:
	if not _ally_bolts.is_empty():
		_tick_ally_bolts(delta)
	for i in range(_tells.size() - 1, -1, -1):
		_tells[i].t -= delta
		if _tells[i].t <= 0.0:
			(_tells[i].node as Node).queue_free()
			_tells.remove_at(i)
	for i in range(_shards.size() - 1, -1, -1):
		var s: Dictionary = _shards[i]
		var step := float(s.speed) * delta
		s.pos = (s.pos as Vector3) + (s.dir as Vector3) * step
		s.left = float(s.left) - step
		(s.node as Node3D).global_position = s.pos
		var hit := false
		if player and player.get("alive") and is_instance_valid(s.src):
			var d := (s.pos as Vector3) - player.global_position
			d.y = 0.0
			if d.length() < 0.8:
				hit = true
				shards_hit += 1
				player.call("take_enemy_hit", s.src)
		if hit or float(s.left) <= 0.0:
			(s.node as Node).queue_free()
			_shards.remove_at(i)
	for i in range(_shielded.size() - 1, -1, -1):
		var e := _shielded[i]
		if not is_instance_valid(e):
			_shielded.remove_at(i)
		elif not e.has_shield() or not e.alive:
			var shell := e.get_node_or_null("IceShell") as Node3D
			if shell:
				shell.visible = false
			_shielded.remove_at(i)

func clear_casters() -> void:
	for list: Array in [_shards, _tells, _ally_bolts]:
		for s: Dictionary in list:
			if is_instance_valid(s.node):
				(s.node as Node).queue_free()
		list.clear()
	_shielded.clear()

## Perf (perf/world-frames): an enemy whose shadow cannot reach the screen casts none. The moon's four splits reach
## 70 m, so every sleeping pack round the hero was drawn into the shadow maps, most of the enemies' draws. Checked a
## quarter of the crowd a frame (by phase), with a 3 m margin so a shadow is back before it can come on screen.
## Tuning.enemy_shadow_cull (off: every enemy casts, as before).
const SHADOW_MARGIN := 3.0
var shadow_culled := 0                ## enemies casting no shadow now (tests)

func _cull_shadows() -> void:
	if camera == null:
		return
	var on := Tuning.enemy_shadow_cull
	var off := shadow_offset() if on else Vector3.ZERO
	var culled := 0
	_sweep_freed()
	for e in enemies:
		var mi := e.mesh as GeometryInstance3D
		if mi == null:
			continue
		if on and (frame + e.phase) % 4 == 0:
			var p := e.global_position
			var shows := in_view(p, SHADOW_MARGIN) or (off != Vector3.ZERO and in_view(p + off, SHADOW_MARGIN))
			var want := GeometryInstance3D.SHADOW_CASTING_SETTING_ON if shows else GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			if mi.cast_shadow != want:
				mi.cast_shadow = want
		elif not on and mi.cast_shadow != GeometryInstance3D.SHADOW_CASTING_SETTING_ON:
			mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON
		if mi.cast_shadow == GeometryInstance3D.SHADOW_CASTING_SETTING_OFF:
			culled += 1
	shadow_culled = culled
