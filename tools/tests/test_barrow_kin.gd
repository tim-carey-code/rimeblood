extends "res://tools/tests/test_base_m4a.gd"
## M4c: the Barrows' two trash families (GAME_PLAN.md §7 "Five families"): the Barrow-Kin (armoured dead, 1.6 x T, 7% every
## 2.2 s, 3.0 m/s, XP x1.5; shields block 50% of projectile damage from the front: flank them, or use ground skills) and the
## Rimelice (a swarm, 0.25 x T, 1.5% every 0.8 s, 5.0 m/s, XP x0.25; on floor 10 a louse has 16.6 life and one Heartburst
## of the Drain path clears the swarm). Checked: the data against §7, the shown names, the Crowd ticks them (no per-node
## process), the shield's block from the front and not from behind or the side, ground skills (Heartburst) never blocked,
## the swarm check, and both families fight the hero (strikes land at their share of R(L)). Run:
##   godot --headless --audio-driver Dummy --fixed-fps 60 --path . res://tools/tests/test_barrow_kin.tscn

const KIN := preload("res://data/enemies/barrow_kin.tres")
const LICE := preload("res://data/enemies/rimelice.tres")

func run() -> void:
	# --- Data against §7 ---
	check(near(KIN.life_mult, 1.6) and near(KIN.hit_share, 0.07) and near(KIN.attack_interval, 2.2) and near(KIN.speed, 3.0) and near(KIN.xp_mult, 1.5) and near(KIN.front_block, 0.5),
		"Barrow-Kin: 1.6 x T, 7% every 2.2 s, 3.0 m/s, XP x1.5, shields block 50% (§7)")
	check(near(LICE.life_mult, 0.25) and near(LICE.hit_share, 0.015) and near(LICE.attack_interval, 0.8) and near(LICE.speed, 5.0) and near(LICE.xp_mult, 0.25) and LICE.front_block == 0.0,
		"Rimelice: 0.25 x T, 1.5% every 0.8 s, 5.0 m/s, XP x0.25 (§7)")
	check(GameData.text(KIN.name_id) == "Barrow-Kin" and GameData.text(LICE.name_id) == "Rimelouse", "their shown names come from the strings (%s, %s)" % [GameData.text(KIN.name_id), GameData.text(LICE.name_id)])
	check(near(LICE.life_at(10, "normal"), 16.6, 0.1), "a level 10 Rimelouse has %.1f life (§7's swarm check: 16.6)" % LICE.life_at(10, "normal"))
	var strip := await make_strip("", false)
	var hero := strip.player
	hero.god = true
	var map := strip.get_world_3d().navigation_map
	var c := strip.crowd
	var at := c.ground(NavigationServer3D.map_get_closest_point(map, hero.global_position + Vector3(0, 0, -6)))
	var kin := c.spawn_enemy(KIN, at, {"level": 9, "aggro": false})
	await frames(2)
	check(not kin.is_processing() and not kin.is_physics_processing() and c.enemies.has(kin), "the Crowd ticks a Barrow-Kin (no _process of its own)")
	check(kin.model.find_child("Shield", true, false) != null, "a Barrow-Kin carries its shield on the left hand")
	check(near(kin.max_health, 1.6 * Rules.trash_life(9), 0.1) and near(kin.hit_damage, 0.07 * Rules.ref_life(9), 0.01), "level 9: %.0f life, %.1f a blow" % [kin.max_health, kin.hit_damage])
	# The shield, by the direction of the shot (Projectiles sets the crowd's shot_dir while it deals a hit).
	kin.move_speed = 0.0
	kin.attack_cd = 1e9
	kin.facing = Vector3(0, 0, 1)                   # facing +z
	var hp := kin.health
	c.shot_dir = Vector3(0, 0, -1)                  # a shot flying -z meets its front
	c.damage_enemy(kin, 10.0, hero, "blood")
	c.shot_dir = Vector3.ZERO
	check(near(hp - kin.health, 5.0) and kin.blocked == 1, "a projectile from the front: the shield takes half (%.1f of 10)" % (hp - kin.health))
	hp = kin.health
	c.shot_dir = Vector3(0, 0, 1)                   # from behind
	c.damage_enemy(kin, 10.0, hero, "blood")
	c.shot_dir = Vector3.ZERO
	check(near(hp - kin.health, 10.0), "from behind: the full 10 (flank them)")
	hp = kin.health
	c.shot_dir = Vector3(1, 0, 0)                   # from the side (90°)
	c.damage_enemy(kin, 10.0, hero, "blood")
	c.shot_dir = Vector3.ZERO
	check(near(hp - kin.health, 10.0), "from the side: the full 10")
	hp = kin.health
	c.damage_enemy(kin, 10.0, hero, "blood")        # not a projectile: Heartburst, Red Thaw, Spine Wall, Open Vein
	check(near(hp - kin.health, 10.0), "a ground skill or a beam (no shot): the full 10")
	# A real Leech Bolt into its face, then into its back.
	hero.state.ranks["leech_bolt"] = 1
	kin.health = kin.max_health
	kin.blocked = 0
	kin.global_position = hero.global_position + Vector3(0, 0, -5)
	kin.facing = Vector3(0, 0, 1)
	kin.model.rotation.y = 0.0
	hero.lock_target = kin
	hero.face_toward(Vector3(0, 0, -1))
	hero.skills.cast("leech_bolt", kin)
	for i in 40:
		await frames(1)
		if kin.blocked > 0:
			break
	check(kin.blocked == 1, "a Leech Bolt flown into its face is blocked")
	kin.facing = Vector3(0, 0, -1)
	kin.blocked = 0
	await frames(30)
	hero.skills.cast("leech_bolt", kin)
	await frames(40)
	check(kin.blocked == 0 and kin.health < kin.max_health, "a Leech Bolt into its back is not")
	c.clear_hostiles()
	await frames(2)
	# --- The swarm: 20 lice at level 10, one Drain-path Heartburst (24.8 an enemy, §5) clears them ---
	var lice: Array[Enemy] = []
	for i in 20:
		var a := TAU * i / 20.0
		var p := c.ground(NavigationServer3D.map_get_closest_point(map, hero.global_position + Vector3(cos(a), 0, sin(a)) * 2.5))
		var e := c.spawn_enemy(LICE, p, {"level": 10, "aggro": false})
		e.move_speed = 0.0
		e.attack_cd = 1e9
		lice.append(e)
	await frames(2)
	check(lice.all(func(e: Enemy) -> bool: return not e.is_processing()), "20 Rimelice in the crowd's one loop")
	var killed := 0
	for e in lice:
		if c.damage_enemy(e, 15.0 * 1.30 * 1.06 * 1.20, hero, "blood"):
			killed += 1
	check(killed == 20, "one Heartburst of the level 10 Drain path (24.8 each) kills every louse (%d of 20)" % killed)
	await frames(90)
	# --- Both families fight: their blows are their share of R(L) ---
	hero.god = false
	hero.state.add_xp(Rules.xp_for_level(10) - hero.state.xp)
	hero.refill()
	c.clear_hostiles()
	var louse := c.spawn_enemy(LICE, c.ground(NavigationServer3D.map_get_closest_point(map, hero.global_position + Vector3(3, 0, 0))), {"level": 10, "aggro": true})
	var kin2 := c.spawn_enemy(KIN, c.ground(NavigationServer3D.map_get_closest_point(map, hero.global_position + Vector3(-3, 0, 0))), {"level": 10, "aggro": true})
	var t := 0.0
	while t < 8.0 and (louse.strikes == 0 or kin2.strikes == 0):
		await frames(1)
		t += 1.0 / 60.0
	check(louse.strikes > 0 and kin2.strikes > 0, "a louse and a Kin reach the hero and strike (%d, %d blows in %.1f s)" % [louse.strikes, kin2.strikes, t])
	check(near(louse.hit_damage, 0.015 * Rules.ref_life(10), 0.01) and near(kin2.hit_damage, 0.07 * Rules.ref_life(10), 0.01), "their blows: 1.5%% and 7%% of R(10) (%.1f, %.1f)" % [louse.hit_damage, kin2.hit_damage])
	check(near(louse.xp_value, (5.0 + 30.0) * 0.25) and near(kin2.xp_value, (5.0 + 30.0) * 1.5), "XP: %.2f a louse, %.1f a Kin (§4's 5 + 3L, x0.25 and x1.5)" % [louse.xp_value, kin2.xp_value])
	strip.queue_free()
	await frames(2)
