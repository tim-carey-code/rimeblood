extends "res://tools/tests/test_base_m2.gd"
## Act 1's last two skills (GAME_PLAN.md §5, gate 6): Red Slush (Clot: a 4 m pool for 6 s that slows 35% and burns 4
## Blood a second) and Gorge (Thrall Choir: each Thrall eats a corpse, heals 50% and hits +20% harder for 8 s). The
## data holds §5's numbers, both are built (no longer "later" in the tree), both need their §5 prerequisite, and each
## does what §5 says on the M1 strip. Run:
##   godot --headless --audio-driver Dummy --fixed-fps 60 --path . res://tools/tests/test_slush_gorge.tscn

const HOL := preload("res://data/enemies/hollowed.tres")
const THRALL := preload("res://data/enemies/thrall.tres")
const WAILER := preload("res://data/enemies/wailer.tres")

func dummy(strip: Strip, at: Vector3, life := 1000.0, still := true) -> Enemy:
	var map := strip.get_world_3d().navigation_map
	var e := strip.crowd.spawn_enemy(HOL, strip.crowd.ground(NavigationServer3D.map_get_closest_point(map, at)), {"level": 1, "aggro": false})
	e.max_health = life
	e.health = life
	if still:
		e.move_speed = 0.0
	e.lunge_cd = 1e9
	e.attack_cd = 1e9
	return e

func corpse_at(strip: Strip, at: Vector3, level := 6) -> void:
	var map := strip.get_world_3d().navigation_map
	strip.crowd.corpses.add(HOL, "normal", level, strip.crowd.ground(NavigationServer3D.map_get_closest_point(map, at)), 0.0, 1.0)

func minion(strip: Strip, d: EnemyDef, at: Vector3, skill: String) -> Enemy:
	var map := strip.get_world_3d().navigation_map
	return strip.crowd.spawn_minion(d, strip.crowd.ground(NavigationServer3D.map_get_closest_point(map, at)), 6, 1, skill, false)

func flat(a: Vector3, b: Vector3) -> float:
	return Vector2(a.x - b.x, a.z - b.z).length()

func clear(strip: Strip) -> void:
	strip.player.skills.clear_feasts()
	strip.player.skills.clear_pools()
	strip.crowd.clear()
	strip.crowd.corpses.clear()
	strip.player.lock_target = null
	place_hero(strip, Vector3(0, 0, 30), Vector3(0, 0, -1))
	strip.player.refill()
	await frames(3)

func run() -> void:
	_data()
	var strip := await make_strip("", false)
	var hero := strip.player
	hero.god = true
	_tree(strip)
	var st := hero.state
	st.equipment.erase("main_hand")
	st.gear_changed()
	for id: String in ["clot_shell", "red_slush", "raise_thrall", "gorge"]:
		st.ranks[id] = 1
	await _red_slush(strip)
	await _gorge(strip)
	await _buttons(strip)

func _data() -> void:
	var rs := GameData.skill("red_slush")
	check(int(rs.gate) == 6 and rs.needs == ["clot_shell"] and float(rs.radius) == 4.0 and float(rs.time) == 6.0 and near(float(rs.slow), 0.35)
		and near(float(rs.slow_per_rank), 0.01) and near(float(rs.slow_max), 0.55) and float(rs.dps) == 4.0 and near(float(rs.per_rank), 0.15)
		and int(rs.cost) == 14 and near(float(rs.time_synergy.spine_wall), 0.2) and rs.get("in_m1a", false),
		"Red Slush's data is §5's (gate 6, needs Clot Shell, 4 m for 6 s, slows 35% +1%/rank up to 55%, 4 Blood a second +15%/rank, 14 Warmth, +0.2 s/pt Spine Wall)")
	var g := GameData.skill("gorge")
	check(int(g.gate) == 6 and g.needs == ["raise_thrall"] and near(float(g.heal_share), 0.5) and near(float(g.damage_bonus), 0.2)
		and near(float(g.bonus_per_rank), 0.02) and float(g.time) == 8.0 and int(g.cost) == 6 and g.get("in_m1a", false),
		"Gorge's data is §5's (gate 6, needs Raise Thrall, heals 50%, +20% damage +2%/rank for 8 s, 6 Warmth)")
	check(near(float(GameData.skill("red_thaw").synergy.gorge), 0.03), "Red Thaw still takes +3% a placed Gorge point (§5)")
	var built := []
	for tab: Dictionary in GameData.tabs():
		for id: String in tab.skills:
			if GameData.skill(id).get("in_m1a", false) and GameData.skill_name(id) != "skill_" + id and GameData.text("desc_" + id) != "desc_" + id:
				built.append(id)
	check(built.size() == 12 and built.has("red_slush") and built.has("gorge"), "twelve skills are built, named and described, Red Slush and Gorge among them (%d)" % built.size())
	# Every gate-1 and gate-6 node of the tree is now built: Act 1 (levels 1-11) has no "not built" skill left.
	var later := []
	var tree: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(SkillsView.DATA))
	for t: Dictionary in tree.trees:
		for n: Dictionary in t.nodes:
			if int(n.row) <= 1 and not GameData.skill(n.id).get("in_m1a", false):
				later.append(n.id)
	check(later.is_empty(), "no gate 1 or gate 6 node is left unbuilt (%s)" % ", ".join(later))

## The skill screen: both nodes are real ones now (not "later"), locked by level and their need until learned.
func _tree(strip: Strip) -> void:
	var st := strip.player.state
	var v := SkillsView.new()
	for id: String in ["red_slush", "gorge"]:
		check(not v.is_later(id), "%s is a built node in the tree" % id)
	st.skill_points = 4
	check(not st.can_place_skill("red_slush") and not st.can_place_skill("gorge"), "level 1: neither can take a point (gate 6)")
	st.add_xp(Rules.xp_for_level(6) - st.xp)
	st.skill_points = 4
	check(not st.can_place_skill("red_slush") and not st.can_place_skill("gorge"), "level 6: each still needs its prerequisite (Clot Shell, Raise Thrall)")
	st.place_skill("clot_shell")
	st.place_skill("raise_thrall")
	check(st.place_skill("red_slush") and st.place_skill("gorge"), "with a point in each prerequisite, both take a point")
	check(st.learned_actives().has("red_slush") and st.learned_actives().has("gorge"), "both go on a skill slot once learned")
	check(v.rank_lines("red_slush", st).size() == 2 and v.rank_lines("gorge", st).size() == 1, "the detail panel shows their now / next-rank numbers")
	v.free()
	st.ranks.clear()
	st.slots = CharacterState.DEFAULT_SLOTS.duplicate()

func _red_slush(strip: Strip) -> void:
	var hero := strip.player
	var sk := hero.skills
	var st := hero.state
	await clear(strip)
	var target := dummy(strip, hero.global_position + Vector3(0, 0, -6), 1000.0)
	var outside := dummy(strip, hero.global_position + Vector3(0, 0, -11.5), 1000.0)
	await frames(3)
	hero.lock_target = target
	var w0 := hero.warmth
	check(sk.cast("red_slush"), "Red Slush casts (%s)" % sk.last_fail)
	hero.lock_target = null
	check(sk.pools.size() == 1 and near(hero.warmth, w0 - 14.0, 0.5), "one pool, for 14 Warmth")
	var p: Dictionary = sk.pools[0]
	check(flat(p.at, target.global_position) < 0.6, "it lands at the locked target's feet (a ground skill)")
	check(p.node is MeshInstance3D and (p.node as MeshInstance3D).material_override is ShaderMaterial
		and ((p.node as MeshInstance3D).material_override as ShaderMaterial).shader.resource_path.ends_with("slush.gdshader"),
		"its look is the glossy red ground shader")
	await frames(10)
	check(target.slow_t > 0.0 and near(target.slow, 0.35), "a body in it is slowed 35%% at rank 1 (%.2f)" % target.slow)
	check(outside.slow_t == 0.0, "one outside it is not")
	await frames(60 * 3)
	var burnt := target.max_health - target.health
	check(near(burnt, 4.0 * 3.0, 2.1), "it burns 4 Blood a second (%.1f in about 3 s)" % burnt)
	check(outside.health == outside.max_health, "nothing outside the 4 m pool burns")
	check(strip.crowd._hero_targets.has(target), "the burn is the hero's hit: his minions join the fight on it")
	await frames(60 * 3 + 30)
	var after := target.max_health - target.health
	check(sk.pools.is_empty() and not is_instance_valid(p.node), "the pool is gone after 6 s")
	check(near(after, 24.0, 0.1), "6 s burn 24 in all (%.1f)" % after)
	await frames(50)
	check(target.slow_t == 0.0, "the slow wears off soon after the pool goes")
	# A walking body is slowed while it crosses.
	await clear(strip)
	var walker := dummy(strip, hero.global_position + Vector3(0, 0, -6), 1000.0, false)
	await frames(3)
	var free_speed := walker.move_speed
	hero.lock_target = walker
	sk._ready_at.erase("red_slush")
	sk.cast("red_slush")
	hero.lock_target = null
	walker.aggro = true
	await frames(30)
	check(walker.slow_t > 0.0 and walker.move_speed == free_speed, "a walking body in it is slowed (its own speed untouched: the slow is a timed effect)")
	# Two pools do not stack.
	await clear(strip)
	var both := dummy(strip, hero.global_position + Vector3(0, 0, -6), 1000.0)
	await frames(3)
	hero.lock_target = both
	for i in 2:
		sk._ready_at.erase("red_slush")
		hero.warmth = hero.max_warmth()
		sk.cast("red_slush")
	hero.lock_target = null
	check(sk.pools.size() == 2, "two pools stand on the same spot")
	await frames(60 * 2)
	check(near(both.max_health - both.health, 9.0, 1.1), "a body in two pools burns as in one (%.1f in 2 s: 4 or 5 burns of 2, not twice that)" % (both.max_health - both.health))
	# Rank, slow cap, gear and the Spine Wall synergy.
	st.ranks["red_slush"] = 5
	check(near(sk.red_slush_slow(), 0.39) and near(sk.red_slush_dps(), 4.0 * 1.6), "rank 5: slows 39%%, burns 6.4 a second (%.2f, %.2f)" % [sk.red_slush_slow(), sk.red_slush_dps()])
	st.ranks["red_slush"] = 30
	check(near(sk.red_slush_slow(), 0.55), "the slow stops at 55%")
	st.ranks["red_slush"] = 1
	st.ranks["spine_wall"] = 5
	check(near(sk.red_slush_time(), 7.0), "5 placed Spine Wall points: the pool lasts 7 s")
	st.ranks.erase("spine_wall")
	hero.warmth = 5.0
	sk._ready_at.erase("red_slush")
	check(not sk.cast("red_slush") and sk.last_fail == "warmth", "short of Warmth it does not cast")
	await clear(strip)

func _gorge(strip: Strip) -> void:
	var hero := strip.player
	var sk := hero.skills
	var st := hero.state
	var crowd := strip.crowd
	await clear(strip)
	check(not sk.cast("gorge") and sk.last_fail == "thralls", "Gorge needs Thralls")
	var t1 := minion(strip, THRALL, hero.global_position + Vector3(1.5, 0, 0), "raise_thrall")
	var t2 := minion(strip, THRALL, hero.global_position + Vector3(-1.5, 0, 0), "raise_thrall")
	var wl := minion(strip, WAILER, hero.global_position + Vector3(0, 0, 1.5), "raise_wailer")
	await frames(10)
	sk._ready_at.erase("gorge")
	check(not sk.cast("gorge") and sk.last_fail == "corpse", "and a corpse within 10 m")
	corpse_at(strip, hero.global_position + Vector3(4, 0, -3))
	corpse_at(strip, hero.global_position + Vector3(-4, 0, -3))
	corpse_at(strip, hero.global_position + Vector3(0, 0, -16))       # beyond 10 m: not eaten
	await frames(2)
	t1.health = t1.max_health * 0.3
	t2.health = t2.max_health * 0.6
	var w0 := hero.warmth
	sk._ready_at.erase("gorge")
	check(sk.cast("gorge"), "Gorge casts (%s)" % sk.last_fail)
	check(near(hero.warmth, w0 - 6.0, 0.5) and sk.feasts.size() == 2 and sk.last_hits == 2, "both Thralls go to eat, for 6 Warmth")
	check(wl.feed_at == Vector3.INF, "the Wailer does not eat (Gorge feeds the Thralls)")
	check(flat(t1.feed_at, hero.global_position + Vector3(4, 0, -3)) < 0.5 and flat(t2.feed_at, hero.global_position + Vector3(-4, 0, -3)) < 0.5,
		"each takes the corpse nearest it")
	# A claimed corpse cannot be raised or burst from under them.
	sk._ready_at.erase("red_thaw")
	st.ranks["red_thaw"] = 1
	check(not sk.cast("red_thaw") and sk.last_fail == "corpse", "a corpse a Thrall is walking to cannot be used by Red Thaw (the far one is beyond 10 m)")
	var ate := false
	var clip := false
	for i in 60 * 4:
		await frames(1)
		if t1.eating and t1.anim_player.current_animation == Enemy.EAT_CLIP:
			clip = true
		if sk.feasts.is_empty():
			ate = true
			break
	check(clip, "a Thrall at its corpse crouches and plays the eating clip (%s)" % t1.anim_player.current_animation)
	check(ate and sk.feasts_eaten == 2, "both corpses are eaten (%d)" % sk.feasts_eaten)
	check(crowd.corpses.count() == 1, "they are used up (the far one is left)")
	check(near(t1.health, t1.max_health * 0.8, 0.5) and near(t2.health, t2.max_health, 0.01), "each heals 50%% of its life, up to full (%.0f%%, %.0f%%)" % [100.0 * t1.health / t1.max_health, 100.0 * t2.health / t2.max_health])
	check(near(t1.fed_bonus, 0.2) and t1.fed_t > 7.0 and t1.fed_t <= 8.0, "+20%% damage for 8 s (%.2f, %.1f s left)" % [t1.fed_bonus, t1.fed_t])
	check(not t1.eating and t1.feed_at == Vector3.INF and t1.anim_player.current_animation != Enemy.EAT_CLIP, "then it stands up and goes back to the fight")
	check(t1.model.scale.x > THRALL.model_scale * 1.05, "a fed Thrall looks gorged (a little swollen)")
	# A fed Thrall's blows hit 20% harder.
	var e := dummy(strip, t1.global_position + Vector3(0, 0, -1.2), 5000.0)
	await frames(2)
	t1.hit_roll = Vector2(10, 10)
	var life0 := e.health
	crowd.enemy_strike(t1, e)
	check(near(life0 - e.health, 12.0, 0.01), "a fed Thrall's 10 blow lands for 12 (%.2f)" % (life0 - e.health))
	t1.fed_t = 0.05
	await frames(10)
	life0 = e.health
	crowd.enemy_strike(t1, e)
	check(near(life0 - e.health, 10.0, 0.01) and near(t1.model.scale.x, THRALL.model_scale, 0.001), "after 8 s it hits as before and its size is back (%.2f)" % (life0 - e.health))
	# Rank and synergy.
	st.ranks["gorge"] = 6
	check(near(sk.gorge_bonus(), 0.3), "rank 6: +30% (+2% a rank)")
	check(near(sk.red_thaw_share(), 0.3 * (1.0 + 0.03 * 6)), "6 placed Gorge points give Red Thaw +18%% (%.3f)" % sk.red_thaw_share())
	st.ranks["gorge"] = 1
	st.ranks.erase("red_thaw")
	# A corpse that goes before the Thrall gets there: the feast is called off and the Thrall fights again.
	await clear(strip)
	var t3 := minion(strip, THRALL, hero.global_position + Vector3(1.5, 0, 0), "raise_thrall")
	await frames(5)
	corpse_at(strip, hero.global_position + Vector3(0, 0, -8))
	await frames(2)
	sk._ready_at.erase("gorge")
	check(sk.cast("gorge"), "Gorge on a far corpse")
	await frames(5)
	crowd.corpses.clear()
	await frames(3)
	check(sk.feasts.is_empty() and t3.feed_at == Vector3.INF and sk.feasts_eaten == 2, "its corpse gone (burnt, eaten by Skarrow), the Thrall gives up")
	# A Thrall that dies on its way frees the corpse.
	corpse_at(strip, hero.global_position + Vector3(0, 0, -8))
	await frames(2)
	sk._ready_at.erase("gorge")
	sk.cast("gorge")
	await frames(3)
	crowd.damage_enemy(t3, t3.max_health * 2.0, null)
	await frames(3)
	check(sk.feasts.is_empty() and not crowd.corpses.records[0].get("claimed", false), "a Thrall that dies on the way leaves the corpse free for another skill")
	# The hero's target: Thralls fight what the hero hits again once fed (owner 2026-12-01: minions join the hero's fight).
	await clear(strip)
	var t4 := minion(strip, THRALL, hero.global_position + Vector3(1.5, 0, 0), "raise_thrall")
	var foe := dummy(strip, hero.global_position + Vector3(0, 0, -6), 5000.0)
	corpse_at(strip, hero.global_position + Vector3(3, 0, -2))
	await frames(5)
	sk._ready_at.erase("gorge")
	sk.cast("gorge")
	sk._deal(foe, 1.0)                 # the hero hits it while the Thrall eats
	for i in 60 * 3:
		await frames(1)
		if sk.feasts.is_empty():
			break
	await frames(60 * 3)
	check(t4.fed_t > 0.0 and foe.health < foe.max_health - 1.0 and t4.foe == foe, "fed, the Thrall goes for what the hero hit (%.0f dealt)" % (foe.max_health - foe.health - 1.0))

## Each casts from its slot's real input action.
func _buttons(strip: Strip) -> void:
	var hero := strip.player
	var sk := hero.skills
	var ok := []
	for id: String in ["red_slush", "gorge"]:
		await clear(strip)
		minion(strip, THRALL, hero.global_position + Vector3(1.5, 0, 0), "raise_thrall")
		corpse_at(strip, hero.global_position + Vector3(0, 0, -3))
		dummy(strip, hero.global_position + Vector3(0, 0, -5), 400.0)
		await frames(20)
		hero.state.assign_slot(1, id)
		var before := int(sk.used.get(id, 0))
		await press("skill_1", 3)
		await frames(30)
		if int(sk.used.get(id, 0)) > before:
			ok.append(id)
	check(ok.size() == 2, "each casts from a skill button (%s)" % ", ".join(ok))
	hero.state.slots = CharacterState.DEFAULT_SLOTS.duplicate()
	await clear(strip)
