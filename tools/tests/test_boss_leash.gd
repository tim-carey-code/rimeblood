extends "res://tools/tests/test_base_m4a.gd"
## Boss leashes (owner decision 2026-11-30, BossLeash; one code path for the Sledge-Hound and Skarrow): kiting a boss past
## the old 40 m line mid-fight does not reset him (he keeps chasing, his health unchanged); he leashes only with the hero
## beyond 60 m and no hit either way for 8 s, then walks home with his health kept and wakes again when the hero comes
## near; a zone change keeps his health; the hero's death resets him in full (GAME_PLAN §4.1). Uses only user://test_*
## saves. Run:
##   godot --headless --audio-driver Dummy --fixed-fps 60 --path . res://tools/tests/test_boss_leash.tscn
## timeout: 240

const FIGHT := preload("res://tools/tests/test_hound_fight.gd")
const SAVE := "user://test_boss_leash.json"

func _init() -> void:
	watchdog_s = 230.0

func nav(w: Overworld, p: Vector3) -> Vector3:
	return w.crowd.ground(NavigationServer3D.map_get_closest_point(w.get_world_3d().navigation_map, p))

func run() -> void:
	CharacterState.delete_save(SAVE)
	SharedStash.delete_save(SharedStash.path_for(SAVE))
	var w := await make_world(SAVE)
	var hero := w.player
	FIGHT.reference_hero(hero.state)
	hero.state.find_waypoint("blackpine")
	hero.god = true
	await FIGHT.to_mill(self, w)
	var brain: SledgeHound = w.boss_brain
	var boss := w.boss
	var home := brain.home
	check(brain != null and brain.leash is BossLeash and not w.boss_slain(), "(setup) the Sledge-Hound waits in the yard, with the shared BossLeash")
	# 1. Kite past the old 40 m line mid-fight: he keeps chasing, no heal, no reset.
	brain.wake()
	boss.health = boss.max_health * 0.7
	var hp := boss.health
	var out := nav(w, home + Vector3(0, 0, 48.0))
	w.put_hero(out)
	await frames(2)
	var d0 := Overworld._xz(hero.global_position).distance_to(Overworld._xz(home))
	var gap0 := Overworld._xz(boss.global_position).distance_to(Overworld._xz(hero.global_position))
	await frames(150)
	var gap1 := Overworld._xz(boss.global_position).distance_to(Overworld._xz(hero.global_position))
	check(d0 > 40.0 and brain.awake and brain.resets == 0 and not brain.leash.leashed and is_equal_approx(boss.health, hp),
		"kited %.0f m from his yard mid-fight he does not reset: still awake, health %.0f / %.0f unchanged" % [d0, boss.health, boss.max_health])
	check(gap1 < gap0 - 3.0 or gap1 < 6.0, "and he keeps chasing (%.1f m -> %.1f m)" % [gap0, gap1])
	# 2. Beyond 60 m with no hit either way for 8 s: he leashes, keeps his health and walks home.
	if brain.move != "":
		brain._end()
	boss.move_speed = 0.0                       # held in place for the test, so the hero stays far
	var far := nav(w, boss.global_position + Vector3(0, 0, 75.0))
	w.put_hero(far)
	hp = boss.health
	await frames(60 * 4)
	check(brain.awake and not brain.leash.leashed, "far off for 4 s he has not given up yet")
	await frames(60 * 5)
	var fd := Overworld._xz(boss.global_position).distance_to(Overworld._xz(hero.global_position))
	check(brain.leash.leashed and brain.leash.leashes == 1 and not brain.awake and brain.resets == 0 and is_equal_approx(boss.health, hp),
		"beyond 60 m (%.0f m) with no hit for 8 s he leashes, health unchanged (%.0f)" % [fd, boss.health])
	boss.move_speed = brain._base_speed
	var walked := false
	for i in 60 * 20:
		await frames(1)
		if Overworld._xz(boss.global_position).distance_to(Overworld._xz(home)) < 1.5:
			walked = true
			break
	check(walked and is_equal_approx(boss.health, hp) and brain.resets == 0, "he walks home and keeps his health (%.0f)" % boss.health)
	# 3. The hero comes back: he wakes, still hurt.
	w.put_hero(nav(w, home + Vector3(0, 0, 8.0)))
	await frames(20)
	check(brain.awake and not brain.leash.leashed and is_equal_approx(boss.health, hp), "the hero comes back: he wakes, still at %.0f" % boss.health)
	# 4. A zone change keeps his health (for BossLeash.REGEN_S of play).
	hero.state.find_waypoint("blackpine")
	await w.travel_to("blackpine")
	for i in 20:
		await frames(1)
	check(w.boss_memory.has("sledge_hound") and is_equal_approx(float(w.boss_memory.sledge_hound.health), hp), "leaving the zone he is remembered at %.0f" % hp)
	await FIGHT.to_mill(self, w)
	brain = w.boss_brain
	boss = w.boss
	check(boss != null and is_equal_approx(boss.health, hp) and brain.leash.leashed and not brain.awake, "back at the mill he waits at %.0f, not healed" % boss.health)
	# 5. The hero's death resets him in full (GAME_PLAN §4.1: a boss resets).
	w.put_hero(nav(w, home + Vector3(0, 0, 6.0)))
	await frames(20)
	hero.god = false
	hero.die()
	await frames(10)
	check(brain.resets >= 1 and is_equal_approx(boss.health, boss.max_health) and not brain.awake, "the hero dies: he resets to full health (%.0f)" % boss.health)
	await w.respawn_hero()
	for i in 20:
		await frames(1)
	check(not w.boss_memory.has("sledge_hound"), "and nothing of the fight is remembered")
	# Skarrow shares the code path.
	var has_leash := (load("res://scripts/enemies/skarrow.gd") as GDScript).get_script_property_list().any(func(p: Dictionary) -> bool: return p.name == "leash")
	check(has_leash, "Skarrow uses the same BossLeash")
	w.queue_free()
	await frames(3)
	CharacterState.delete_save(SAVE)
	SharedStash.delete_save(SharedStash.path_for(SAVE))
