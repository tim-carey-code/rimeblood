extends "res://tools/tests/test_base_m2.gd"
## M4b: the rest of the first-playable ten (GAME_PLAN.md §5): Heartburst, Clot Shell, Spine Wall, Red Thaw and Raise
## Wailer, with Red Mist (the movement skill) and the M1a-M2 skills: the data holds §5's numbers, the gates and needs,
## every one of the ten usable by level 6, and each skill doing what §5 says on the M1 strip. Run:
##   godot --headless --audio-driver Dummy --fixed-fps 60 --path . res://tools/tests/test_skills_m4b.tscn

const HOL := preload("res://data/enemies/hollowed.tres")
const TEN := ["leech_bolt", "red_mist", "open_vein", "heartburst", "clot_shell", "clot_shards", "spine_wall", "raise_thrall", "red_thaw", "raise_wailer"]

func dummy(strip: Strip, at: Vector3, life := 1000.0, still := true) -> Enemy:
	var map := strip.get_world_3d().navigation_map
	var e := strip.crowd.spawn_enemy(HOL, strip.crowd.ground(NavigationServer3D.map_get_closest_point(map, at)), {"level": 1, "aggro": false})
	e.max_health = life
	e.health = life
	if still:
		e.move_speed = 0.0
	e.lunge_cd = 1e9
	return e

## JSON numbers are floats: compare as numbers, nested.
func same(a: Variant, b: Variant) -> bool:
	return JSON.stringify(_num(a)) == JSON.stringify(_num(b))

func _num(v: Variant) -> Variant:
	if v is Array:
		return (v as Array).map(_num)
	if v is float or v is int:
		return float(v)
	return v

func corpse_at(strip: Strip, at: Vector3, level := 6) -> void:
	var map := strip.get_world_3d().navigation_map
	strip.crowd.corpses.add(HOL, "normal", level, strip.crowd.ground(NavigationServer3D.map_get_closest_point(map, at)), 0.0, 1.0)

func clear(strip: Strip) -> void:
	strip.crowd.clear()
	strip.crowd.corpses.clear()
	strip.player.skills.clear_walls()
	await frames(2)

func run() -> void:
	_data()
	var strip := await make_strip("", false)
	var hero := strip.player
	var st := hero.state
	var sk := hero.skills
	hero.god = true
	await _gates(strip)
	st.equipment.erase("main_hand")
	st.gear_changed()
	for id: String in TEN:
		if id != "leech_bolt":
			st.ranks[id] = 1
	st.skill_points = 20
	await _heartburst(strip)
	await _clot_shell(strip)
	await _spine_wall(strip)
	await _red_thaw(strip)
	await _raise_wailer(strip)
	await _every_skill_casts(strip)
	await _clips(strip)

## M4b: the owner's Mixamo clips (or, without them on this machine, MixamoClips' CC0 stand-ins) are on the hero and
## each skill plays its own (§5's C3-C6), the dodge rolls, a potion drinks.
func _clips(strip: Strip) -> void:
	var hero := strip.player
	var sk := hero.skills
	var ap := hero.anim_player()
	var have := Player.CLIPS.all(func(c: StringName) -> bool: return ap.has_animation(c))
	check(have, "the hero has every clip, the 8 Mixamo ones too (burst, ground, raise, buff, dodge, drink, hit_heavy, idle_hurt; %s)"
		% MixamoClips.status(hero.model_scene.resource_path))
	var want := {"heartburst": &"burst", "spine_wall": &"ground", "red_thaw": &"raise", "clot_shell": &"buff"}
	var played := []
	for id: String in want:
		await clear(strip)
		hero.refill()
		strip.crowd.corpses.add(HOL, "normal", 6, hero.global_position + Vector3(0, 0, -3), 0.0, 1.0)
		sk._ready_at.clear()
		await frames(10)
		if sk.cast(id) and ap.current_animation == want[id]:
			played.append(id)
	check(played.size() == 4, "each skill plays its clip: %s" % ", ".join(played))
	await frames(40)
	hero.dodge()
	check(ap.current_animation == &"dodge", "the dodge plays the roll clip (%s)" % ap.current_animation)
	await frames(40)
	hero.drink_kind("blood")
	check(ap.current_animation == &"drink", "a draught plays the drinking clip (%s)" % ap.current_animation)

func _data() -> void:
	var hb := GameData.skill("heartburst")
	check(same(hb.damage, [12, 18]) and near(float(hb.per_rank), 0.15) and int(hb.cost) == 18 and float(hb.radius) == 6.0 and int(hb.warmth_per_hit) == 2
		and int(hb.warmth_max) == 20 and near(float(hb.synergy.leech_bolt), 0.06) and int(hb.gate) == 6 and hb.needs == ["leech_bolt"],
		"Heartburst's data is §5's (6 m, 12-18 Blood, +15%/rank, 18 Warmth, +2 Warmth an enemy up to 20, +6%/pt Leech Bolt, gate 6, needs Leech Bolt)")
	var cs := GameData.skill("clot_shell")
	check(float(cs.absorb) == 20.0 and float(cs.absorb_per_rank) == 12.0 and float(cs.time) == 20.0 and int(cs.cost) == 20 and int(cs.gate) == 1,
		"Clot Shell's data is §5's (absorbs 20, +12/rank, 20 s, 20 Warmth, gate 1)")
	var sw := GameData.skill("spine_wall")
	check(same(sw.damage, [14, 20]) and near(float(sw.per_rank), 0.14) and float(sw.length) == 6.0 and near(float(sw.length_per_rank), 0.25)
		and float(sw.time) == 5.0 and float(sw.tick) == 0.5 and int(sw.cost) == 15 and near(float(sw.synergy.clot_shards), 0.05)
		and int(sw.gate) == 6 and sw.needs == ["clot_shards"],
		"Spine Wall's data is §5's (6 m, +0.25 m/rank, 5 s, 14-20 physical every 0.5 s, +14%/rank, 15 Warmth, +5%/pt Clot Shards, gate 6, needs Clot Shards)")
	var rt := GameData.skill("red_thaw")
	check(near(float(rt.life_share), 0.3) and near(float(rt.share_per_rank), 0.02) and float(rt.radius) == 4.0 and int(rt.cost) == 10 and int(rt.gate) == 1,
		"Red Thaw's data is §5's (4 m, 30% of the corpse's life, +2%/rank, 10 Warmth, gate 1)")
	var rw := GameData.skill("raise_wailer")
	check(same(rw.damage, [8, 12]) and float(rw.range) == 12.0 and float(rw.interval) == 1.8 and int(rw.cost) == 16 and near(float(rw.per_rank), 0.15)
		and same(rw.count_by_rank, [[1, 1], [6, 2], [12, 3], [18, 4]]) and int(rw.gate) == 6 and rw.needs == ["raise_thrall"],
		"Raise Wailer's data is §5's (8-12 Blood bolts from 12 m every 1.8 s, count 1/2/3/4 at ranks 1/6/12/18, 16 Warmth, +15%/rank, gate 6, needs Raise Thrall)")
	var wd: EnemyDef = load("res://data/enemies/wailer.tres")
	check(wd.ranged and wd.cast_range == 12.0 and wd.attack_interval == 1.8 and wd.model_scene.resource_path.ends_with("Skeleton_Mage.glb"),
		"the Wailer is the Rime-Caller's rig (tinted red), ranged, 12 m, a bolt every 1.8 s")
	var built := []
	for tab: Dictionary in GameData.tabs():
		for id: String in tab.skills:
			if GameData.skill(id).get("in_m1a", false) and GameData.skill_name(id) != "skill_" + id and GameData.text("desc_" + id) != "desc_" + id:
				built.append(id)
	check(built.size() >= 10 and TEN.all(func(x: String) -> bool: return built.has(x)), "all ten first-playable skills are built, named and described (%d built; Red Slush and Gorge in test_slush_gorge)" % built.size())

## Gates (§5: tiers 1 and 6, one point in each need): a level 1 hero can learn every gate-1 skill; the gate-6 three wait for
## level 6 and their need; at level 6 every one of the ten can be learned and goes on a slot.
func _gates(strip: Strip) -> void:
	var st := strip.player.state
	st.skill_points = 10
	for id: String in ["red_mist", "clot_shell", "clot_shards", "raise_thrall", "red_thaw"]:
		check(st.can_place_skill(id), "level 1: %s can take a point (gate 1)" % id)
	for id: String in ["open_vein", "heartburst", "spine_wall", "raise_wailer"]:
		check(not st.can_place_skill(id), "level 1: %s cannot (gate 6)" % id)
	st.add_xp(Rules.xp_for_level(6) - st.xp)
	st.skill_points = 10
	check(st.level == 6, "the hero reaches level 6 by XP")
	check(not st.can_place_skill("spine_wall") and not st.can_place_skill("raise_wailer"), "at level 6, Spine Wall and Raise Wailer still need a point in Clot Shards and Raise Thrall")
	check(st.can_place_skill("heartburst") and st.can_place_skill("open_vein"), "Heartburst and Open Vein need Leech Bolt, whose free rank counts")
	var order := ["red_mist", "open_vein", "heartburst", "clot_shell", "clot_shards", "spine_wall", "raise_thrall", "red_thaw", "raise_wailer"]
	var placed := 0
	for id: String in order:
		if st.place_skill(id):
			placed += 1
	check(placed == 9 and st.skill_points == 1, "unlocking all ten costs 9 placed points (Leech Bolt is free; §5): %d placed" % placed)
	var learned := st.learned_actives()
	var all_in := TEN.all(func(x: String) -> bool: return learned.has(x))
	check(all_in, "at level 6 all ten are learned and can go on a slot")
	var slotted := 0
	for id: String in TEN:
		if st.assign_slot(1, id) and st.slot_skill("skill_1") == id:
			slotted += 1
	check(slotted == 10, "each of the ten goes on a skill slot (%d)" % slotted)
	st.slots = CharacterState.DEFAULT_SLOTS.duplicate()
	# The real way: a new hero at level 6 has 5 earned points, enough for every path's gate-6 skill.
	var fresh := CharacterState.new()
	fresh.add_xp(Rules.xp_for_level(6))
	check(fresh.level == 6 and fresh.skill_points == 5, "a new hero earns 5 points by level 6")
	var paths := {"drain": ["open_vein", "heartburst"], "wall": ["clot_shards", "spine_wall"], "choir": ["raise_thrall", "raise_wailer"]}
	for p: String in paths:
		var h := CharacterState.new()
		h.add_xp(Rules.xp_for_level(6))
		var ok := true
		for id: String in paths[p]:
			ok = h.place_skill(id) and ok
		check(ok and h.learned_actives().has(paths[p][1]), "the %s path's gate-6 skill is usable at level 6 with earned points" % p)

func _heartburst(strip: Strip) -> void:
	var hero := strip.player
	var sk := hero.skills
	await clear(strip)
	place_hero(strip, Vector3(0, 0, 30), Vector3(0, 0, -1))
	var near_e: Array[Enemy] = []
	for i in 5:
		var a := TAU * i / 5.0
		near_e.append(dummy(strip, hero.global_position + Vector3(cos(a), 0, sin(a)) * 4.0))
	var far := dummy(strip, hero.global_position + Vector3(9.5, 0, 0))
	await frames(3)
	hero.refill()
	hero.warmth = 30.0
	var w0 := hero.warmth
	var life0: Array[float] = []
	for e in near_e:
		life0.append(e.health)
	check(sk.cast("heartburst"), "Heartburst casts (%s)" % sk.last_fail)
	var hit := 0
	var lo := INF
	var hi := 0.0
	for i in near_e.size():
		var d := life0[i] - near_e[i].health
		if d > 0.0:
			hit += 1
			lo = minf(lo, d)
			hi = maxf(hi, d)
	check(hit == 5 and sk.last_hits == 5, "it hits every enemy within 6 m (%d of 5)" % hit)
	check(far.health == far.max_health, "not one 9.5 m away")
	check(lo >= 12.0 - 0.01 and hi <= 18.0 + 0.01, "rank 1, no gear: 12-18 Blood each (%.1f-%.1f)" % [lo, hi])
	check(near(hero.warmth, w0 - 18.0 + 10.0, 0.6), "it costs 18 Warmth and gives back 2 an enemy hit (30 -> %.1f, want 22)" % hero.warmth)
	# Up to 20 Warmth back: 12 enemies give 20, not 24.
	await clear(strip)
	for i in 12:
		var a := TAU * i / 12.0
		dummy(strip, hero.global_position + Vector3(cos(a), 0, sin(a)) * (2.0 + (i % 3)))
	await frames(3)
	hero.warmth = 18.0
	sk._ready_at.erase("heartburst")
	check(sk.cast("heartburst") and sk.last_hits == 12 and near(hero.warmth, 20.0, 0.6), "12 enemies hit give back 20 Warmth, the cap (%.1f)" % hero.warmth)
	# Rank and synergy (§4.2): rank 3 x1.30, 2 placed Leech Bolt points +12%.
	var st := hero.state
	st.ranks["heartburst"] = 3
	st.ranks["leech_bolt"] = 2
	check(near(sk.heartburst_hit(15.0), 15.0 * 1.30 * 1.12), "rank 3 and 2 placed Leech Bolt points: 15 x 1.30 x 1.12 = %.2f" % sk.heartburst_hit(15.0))
	st.ranks["heartburst"] = 1
	st.ranks.erase("leech_bolt")
	hero.warmth = 5.0
	sk._ready_at.erase("heartburst")
	check(not sk.cast("heartburst") and sk.last_fail == "warmth", "short of Warmth it does not cast")
	# On level 6 trash (§7: 42.3 life), three casts clear a pack (the plan's 2-4 band).
	await clear(strip)
	var pack: Array[Enemy] = []
	for i in 6:
		var a := TAU * i / 6.0
		var e := dummy(strip, hero.global_position + Vector3(cos(a), 0, sin(a)) * 3.0, Rules.trash_life(6))
		pack.append(e)
	await frames(2)
	st.ranks["leech_bolt"] = 0
	var casts := 0
	while casts < 6 and pack.any(func(x: Enemy) -> bool: return x.alive):
		hero.warmth = hero.max_warmth()
		sk._ready_at.erase("heartburst")
		sk.cast("heartburst")
		casts += 1
		await frames(2)
	check(casts >= 2 and casts <= 4, "a level 6 pack falls to %d Heartbursts (§7: 2-4)" % casts)

func _clot_shell(strip: Strip) -> void:
	var hero := strip.player
	var sk := hero.skills
	await clear(strip)
	hero.god = false
	hero.refill()
	check(sk.cast("clot_shell") and hero.has_shell() and near(hero.shell, 20.0), "Clot Shell at rank 1 holds 20 (%.1f)" % hero.shell)
	var e := dummy(strip, hero.global_position + Vector3(0, 0, -1.5), 500.0)
	e.hit_damage = 12.0
	var life0 := hero.life
	hero.take_enemy_hit(e)
	check(near(hero.life, life0) and near(hero.shell, 8.0), "a 12 blow is absorbed whole (life kept, shell 8 left)")
	var lost := hero.take_blow(e, 30.0)
	var after_shell := Rules.damage_taken(22.0, true, hero.state.defence(), 1)
	check(not hero.has_shell() and near(lost, after_shell, 0.01), "the next 30 breaks it: 8 absorbed, Defence takes its share of the 22 left (%.2f lost, want %.2f)" % [lost, after_shell])
	check(hero.find_child("ClotShell", false, false) != null and not (hero.find_child("ClotShell", false, false) as Node3D).visible, "the shell's look goes when it breaks")
	sk._ready_at.erase("clot_shell")
	sk.cast("clot_shell")
	check(not hero.apply_slow(0.3, 2.0), "no slows while it holds (§5)")
	hero.state.ranks["clot_shell"] = 4
	check(near(sk.clot_shell_absorb(), 20.0 + 36.0), "rank 4 absorbs 56 (+12 a rank)")
	hero.state.ranks["clot_shell"] = 1
	await frames(60 * 20 + 10)
	check(not hero.has_shell() and hero.apply_slow(0.3, 1.0), "it lasts 20 s, then slows land again")
	hero.god = true

func _spine_wall(strip: Strip) -> void:
	var hero := strip.player
	var sk := hero.skills
	await clear(strip)
	place_hero(strip, Vector3(0, 0, 30), Vector3(0, 0, -1))
	await frames(2)
	hero.refill()
	var w0 := hero.warmth
	check(sk.cast("spine_wall"), "Spine Wall casts (%s)" % sk.last_fail)
	check(sk.walls.size() == 1 and near(hero.warmth, w0 - 15.0, 0.5), "one wall stands, for 15 Warmth")
	var w: Dictionary = sk.walls[0]
	var a: Vector3 = w.a
	var b: Vector3 = w.b
	var mid := (a + b) * 0.5
	check(near(Vector2(a.x - b.x, a.z - b.z).length(), 6.0, 0.01), "it is 6 m long at rank 1")
	check(near(Vector2(mid.x - hero.global_position.x, mid.z - hero.global_position.z).length(), 5.0, 0.6), "5 m ahead of the hero, across his aim")
	var body := w.body as StaticBody3D
	check(body.collision_layer == LeechwrightSkills.LAYER_WALL and (hero.collision_mask & LeechwrightSkills.LAYER_WALL) == 0,
		"it is on the wall layer, which hostiles collide with and the hero does not")
	check(body.get_node_or_null("Obstacle") is NavigationObstacle3D and body.get_node_or_null("Spikes") is MultiMeshInstance3D, "an avoidance obstacle and instanced spikes")
	# A hostile walking at the hero from beyond the wall is stopped by it and bleeds.
	var e := dummy(strip, mid + (mid - hero.global_position).normalized() * 5.0, 5000.0, false)
	e.aggro = true
	e.attack_cd = 1e9
	var life0 := e.health
	var crossed := false
	var hero_side := signf((Vector2(hero.global_position.x, hero.global_position.z) - Vector2(mid.x, mid.z)).dot(Vector2(mid.x - hero.global_position.x, mid.z - hero.global_position.z).normalized()))
	for i in 300:          # the Leeched shamble at 1.6 m/s: 5 m to the wall takes about 3 s
		await frames(1)
		var p := Vector2(e.global_position.x, e.global_position.z)
		var axis := Vector2(mid.x - hero.global_position.x, mid.z - hero.global_position.z).normalized()
		var side := signf((p - Vector2(mid.x, mid.z)).dot(axis))
		var along := absf((p - Vector2(mid.x, mid.z)).dot(Vector2(-axis.y, axis.x)))
		if side == hero_side and along < 2.5:
			crossed = true
	check(not crossed, "a hostile walking at the hero does not pass through the wall's middle")
	var touched := life0 - e.health
	check(sk.wall_hits >= 2 and touched > 0.0, "touching it hurts every 0.5 s (%d ticks, %.1f damage)" % [sk.wall_hits, touched])
	# Damage per tick: 14-20 at rank 1 (no gear), with rank and Clot Shards' synergy.
	var st := hero.state
	st.ranks["spine_wall"] = 2
	st.ranks["clot_shards"] = 6
	check(near(sk.spine_wall_hit(17.0), 17.0 * 1.14 * 1.30) and near(sk.spine_wall_length(), 6.25), "rank 2 with 6 placed Clot Shards points: 17 x 1.14 x 1.30 (§5's Wall path), 6.25 m long")
	st.ranks["spine_wall"] = 1
	st.ranks["clot_shards"] = 1
	# The hero walks through his own wall.
	hero.global_position = mid + (hero.global_position - mid).normalized() * 1.5
	hero.reset_physics_interpolation()
	var through := mid + (mid - hero.global_position).normalized() * 2.5
	hero.move_to(through)
	await frames(60)
	var past := (Vector2(hero.global_position.x, hero.global_position.z) - Vector2(mid.x, mid.z)).dot(Vector2(through.x - mid.x, through.z - mid.z).normalized())
	check(past > 1.0, "the hero walks through his own wall (%.1f m past its line)" % past)
	await frames(60 * 4)
	check(sk.walls.is_empty() and not is_instance_valid(body), "it is gone after 5 s")

func _red_thaw(strip: Strip) -> void:
	var hero := strip.player
	var sk := hero.skills
	await clear(strip)
	place_hero(strip, Vector3(0, 0, 30), Vector3(0, 0, -1))
	hero.refill()
	sk._ready_at.erase("red_thaw")
	check(not sk.cast("red_thaw") and sk.last_fail == "corpse", "Red Thaw needs a corpse")
	var c_at := hero.global_position + Vector3(0, 0, -5)
	corpse_at(strip, c_at, 6)
	var inside := dummy(strip, c_at + Vector3(2.5, 0, 0), 500.0)
	var outside := dummy(strip, c_at + Vector3(0, 0, -5.5), 500.0)
	await frames(2)
	var want := HOL.life_at(6, "normal") * 0.3
	check(sk.cast("red_thaw"), "it casts on the corpse (%s)" % sk.last_fail)
	check(near(sk.last_thaw_damage, want, 0.01) and near(inside.max_health - inside.health, want, 0.05),
		"it bursts for 30%% of the corpse's life (a level 6 Leeched: %.2f, dealt %.2f)" % [want, inside.max_health - inside.health])
	check(outside.health == outside.max_health and sk.last_hits == 1, "within 4 m only")
	check(strip.crowd.corpses.count() == 0, "the corpse is used up")
	hero.state.ranks["red_thaw"] = 6
	check(near(sk.red_thaw_share(), 0.4), "+2% a rank (rank 6: 40%)")
	hero.state.ranks["red_thaw"] = 1

func _raise_wailer(strip: Strip) -> void:
	var hero := strip.player
	var sk := hero.skills
	await clear(strip)
	place_hero(strip, Vector3(0, 0, 30), Vector3(0, 0, -1))
	hero.refill()
	sk._ready_at.erase("raise_wailer")
	check(not sk.cast("raise_wailer") and sk.last_fail == "corpse", "Raise Wailer needs a corpse")
	corpse_at(strip, hero.global_position + Vector3(0, 0, -3))
	corpse_at(strip, hero.global_position + Vector3(1, 0, -3))
	var w0 := hero.warmth
	check(sk.cast("raise_wailer"), "it raises one (%s)" % sk.last_fail)
	check(sk.minion_count("raise_wailer") == 1 and strip.crowd.allies[0].def.id == &"wailer" and near(hero.warmth, w0 - 16.0, 0.5), "a Wailer, for 16 Warmth")
	sk._ready_at.erase("raise_wailer")
	check(not sk.cast("raise_wailer") and sk.last_fail == "max", "rank 1 allows one (§5)")
	hero.state.ranks["raise_wailer"] = 6
	check(sk.minion_limit("raise_wailer") == 2, "rank 6 allows two")
	hero.state.ranks["raise_wailer"] = 1
	var wl: Enemy = strip.crowd.allies[0]
	check(near(wl.max_health, 0.3 * Rules.ref_life(hero.state.level)) and wl.hit_roll == Vector2(8, 12), "its life is 30%% of R(L) (%.1f) and its bolts 8-12" % wl.max_health)
	# The Wailer shoots the hero's locked target from range.
	await frames(90)
	var target := dummy(strip, hero.global_position + Vector3(0, 0, -11), 2000.0)
	await frames(2)
	hero.lock_target = target
	var t0 := strip.crowd.ally_bolts_hit
	var shots0 := wl.shards
	await frames(60 * 6)
	var bolts := strip.crowd.ally_bolts_hit - t0
	var dealt := target.max_health - target.health
	check(wl.shards - shots0 >= 2 and bolts >= 2, "it throws Blood bolts at the locked target (%d thrown, %d landed in 6 s)" % [wl.shards - shots0, bolts])
	check(dealt >= 8.0 * bolts - 0.1 and dealt <= 12.0 * bolts + 0.1, "each bolt deals 8-12 (%.1f from %d)" % [dealt, bolts])
	var gap := wl.global_position.distance_to(target.global_position)
	check(gap > 4.0, "it keeps its distance (%.1f m from the target)" % gap)
	hero.lock_target = null
	# Thralls and Wailers count apart; all together never pass the hard cap of 16.
	hero.state.ranks["raise_thrall"] = 1
	for i in 3:
		corpse_at(strip, hero.global_position + Vector3(-2 + i, 0, 2))
	var raised := 0
	for i in 3:
		sk._ready_at.erase("raise_thrall")
		if sk.cast("raise_thrall"):
			raised += 1
		await frames(2)
	check(raised == 2 and sk.minion_count("raise_thrall") == 2 and sk.minion_count("raise_wailer") == 1, "rank 1 Raise Thrall still allows its own two with a Wailer up")
	Tuning.thrall_debug_full = true
	for i in 20:
		corpse_at(strip, hero.global_position + Vector3(-4 + (i % 5) * 2, 0, 4 + (i / 5)))
	sk._ready_at.erase("raise_thrall")
	sk.cast("raise_thrall")
	hero.state.ranks["raise_wailer"] = 18
	sk._ready_at.erase("raise_wailer")
	var at_cap := not sk.cast("raise_wailer")
	check(strip.crowd.allies.size() == Tuning.thrall_cap and at_cap, "every minion together stops at the hard cap of 16 (%d)" % strip.crowd.allies.size())
	Tuning.thrall_debug_full = false
	hero.state.ranks["raise_wailer"] = 1

## Each of the ten casts from its slot's real input action (the skill on slot 1, pressed), so every one works from a button.
func _every_skill_casts(strip: Strip) -> void:
	var hero := strip.player
	var sk := hero.skills
	await clear(strip)
	place_hero(strip, Vector3(0, 0, 30), Vector3(0, 0, -1))
	var ok := []
	for id: String in TEN:
		await clear(strip)
		hero.refill()
		corpse_at(strip, hero.global_position + Vector3(0, 0, -3))
		var e := dummy(strip, hero.global_position + Vector3(0, 0, -5), 400.0)
		await frames(20)
		hero.state.assign_slot(1, id)
		var before := int(sk.used.get(id, 0))
		sk.hold_channel = false
		await press("skill_1", 3)
		await frames(30)
		sk.end_channel()
		if int(sk.used.get(id, 0)) > before:
			ok.append(id)
		# (the next clear() frees the dummy and takes it out of the crowd's lists; freeing it here left a stale entry)
	check(ok.size() == 10, "each of the ten casts from a skill button (%s)" % ", ".join(ok))
	hero.state.slots = CharacterState.DEFAULT_SLOTS.duplicate()
