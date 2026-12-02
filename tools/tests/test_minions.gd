extends "res://tools/tests/test_base_m2.gd"
## M4b: minion AI per GAME_PLAN.md §5 ("Minion rules"), for Thralls (melee) and Wailers (ranged): they attack the
## hero's R3 target within 15 m, else the nearest enemy that hit the hero or them (or, owner playtest 2026-12-01, that
## the hero hit), else follow within 6 m (keeping up with a walking hero: Tuning.thrall_catchup); leash 20 m;
## past 30 m they teleport to the hero; hard cap 16. Checked on the M1 strip with still dummies. Run:
##   godot --headless --audio-driver Dummy --fixed-fps 60 --path . res://tools/tests/test_minions.tscn

const HOL := preload("res://data/enemies/hollowed.tres")
const THRALL := preload("res://data/enemies/thrall.tres")
const WAILER := preload("res://data/enemies/wailer.tres")

func dummy(strip: Strip, at: Vector3, life := 5000.0) -> Enemy:
	var map := strip.get_world_3d().navigation_map
	var e := strip.crowd.spawn_enemy(HOL, strip.crowd.ground(NavigationServer3D.map_get_closest_point(map, at)), {"level": 1, "aggro": false})
	e.max_health = life
	e.health = life
	e.move_speed = 0.0
	e.lunge_cd = 1e9
	e.attack_cd = 1e9
	return e

func minion(strip: Strip, d: EnemyDef, at: Vector3, skill: String) -> Enemy:
	var map := strip.get_world_3d().navigation_map
	return strip.crowd.spawn_minion(d, strip.crowd.ground(NavigationServer3D.map_get_closest_point(map, at)), 6, 1, skill, false)

func flat(a: Vector3, b: Vector3) -> float:
	return Vector2(a.x - b.x, a.z - b.z).length()

func run() -> void:
	check(Tuning.thrall_engage == 15.0 and Tuning.thrall_follow == 6.0 and Tuning.thrall_leash == 20.0 and Tuning.thrall_teleport == 30.0 and Tuning.thrall_cap == 16,
		"§5's numbers: engage 15 m, follow 6 m, leash 20 m, teleport 30 m, cap 16")
	var strip := await make_strip("", false)
	var hero := strip.player
	hero.god = true
	for kind: Array in [[THRALL, "raise_thrall", "Thrall"], [WAILER, "raise_wailer", "Wailer"]]:
		await _rules(strip, kind[0], kind[1], kind[2])

func _reset(strip: Strip) -> void:
	strip.crowd.clear()
	strip.crowd.corpses.clear()
	strip.player.lock_target = null
	place_hero(strip, Vector3(0, 0, 30), Vector3(0, 0, -1))
	await frames(3)

func _rules(strip: Strip, d: EnemyDef, skill: String, who: String) -> void:
	var hero := strip.player
	var crowd := strip.crowd
	# 1. The locked target within 15 m.
	await _reset(strip)
	var m := minion(strip, d, hero.global_position + Vector3(1.5, 0, 0), skill)
	var near_e := dummy(strip, hero.global_position + Vector3(-4, 0, -3))
	var locked := dummy(strip, hero.global_position + Vector3(4, 0, -9))
	await frames(10)
	hero.lock_target = locked
	await frames(60 * 4)
	check(m.foe == locked and locked.health < locked.max_health and near_e.health == near_e.max_health,
		"%s: attacks the R3 target within 15 m, not the nearer enemy (%.0f dealt)" % [who, locked.max_health - locked.health])
	# A lock beyond 15 m is not chased.
	await _reset(strip)
	m = minion(strip, d, hero.global_position + Vector3(1.5, 0, 0), skill)
	var far_lock := dummy(strip, hero.global_position + Vector3(0, 0, -17))
	await frames(10)
	hero.lock_target = far_lock
	await frames(60 * 3)
	check(m.foe != far_lock and far_lock.health == far_lock.max_health and flat(m.global_position, hero.global_position) <= 7.0,
		"%s: a lock 17 m away is ignored; it stays by the hero (%.1f m)" % [who, flat(m.global_position, hero.global_position)])
	# 2. No lock: the nearest enemy that hit the hero or a minion.
	await _reset(strip)
	m = minion(strip, d, hero.global_position + Vector3(1.5, 0, 0), skill)
	var idle_e := dummy(strip, hero.global_position + Vector3(-3, 0, -2))
	var striker := dummy(strip, hero.global_position + Vector3(5, 0, -6))
	await frames(10)
	check(m.foe == null, "%s: with no lock and no attacker it picks no foe (an enemy that has not hit stays alone)" % who)
	crowd.enemy_strike(striker, hero)
	await frames(60 * 4)
	check(m.foe == striker and striker.health < striker.max_health and idle_e.health == idle_e.max_health,
		"%s: an enemy that hit the hero becomes its foe" % who)
	await _reset(strip)
	m = minion(strip, d, hero.global_position + Vector3(1.5, 0, 0), skill)
	var biter := dummy(strip, hero.global_position + Vector3(-5, 0, -5))
	await frames(10)
	crowd.enemy_strike(biter, m)
	await frames(60 * 4)
	check(m.foe == biter and biter.health < biter.max_health, "%s: an enemy that hit a minion becomes its foe" % who)
	# Owner playtest 2026-12-01: an enemy the hero hit (from range, before it hits back) becomes its foe too.
	await _reset(strip)
	m = minion(strip, d, hero.global_position + Vector3(1.5, 0, 0), skill)
	var shot := dummy(strip, hero.global_position + Vector3(4, 0, -7))
	await frames(10)
	crowd.damage_enemy(shot, 1.0, hero)
	await frames(60 * 4)
	check(m.foe == shot and shot.health < shot.max_health - 1.0, "%s: an enemy the hero hit becomes its foe" % who)
	# Owner playtest 2026-12-01: it keeps up with the hero on a long walk (it used to fall behind and teleport).
	await _reset(strip)
	m = minion(strip, d, hero.global_position + Vector3(1.5, 0, 0), skill)
	await frames(10)
	var tp0 := m.global_position
	var h0 := hero.global_position
	var worst := 0.0
	hero.move_to(hero.global_position + Vector3(0, 0, -40))
	for i in 60 * 5:
		await frames(1)
		worst = maxf(worst, flat(m.global_position, hero.global_position))
	check(worst < 12.0 and flat(m.global_position, hero.global_position) <= 6.5 and flat(tp0, m.global_position) > 20.0,
		"%s: keeps up on a 40 m walk (at most %.1f m behind, %.1f m at the end, hero walked %.1f m, it %.1f m)" % [who, worst,
		flat(m.global_position, hero.global_position), flat(h0, hero.global_position), flat(tp0, m.global_position)])
	# 3. Follow within 6 m.
	await _reset(strip)
	m = minion(strip, d, hero.global_position + Vector3(1.5, 0, 0), skill)
	await frames(10)
	hero.move_to(hero.global_position + Vector3(0, 0, -14))
	await frames(60 * 4)
	check(flat(m.global_position, hero.global_position) <= 6.5, "%s: follows the hero and stays within 6 m (%.1f)" % [who, flat(m.global_position, hero.global_position)])
	# 4. Leash 20 m: a foe that pulls it out is dropped.
	await _reset(strip)
	m = minion(strip, d, hero.global_position + Vector3(1.5, 0, 0), skill)
	var lure := dummy(strip, hero.global_position + Vector3(0, 0, -12))
	await frames(10)
	hero.lock_target = lure
	await frames(60 * 2)
	m.global_position = hero.global_position + Vector3(0, 0, -24)   # (22 until the 2026-12-01 catch-up: it walked back inside 20 m in the 20 frames)
	m.reset_physics_interpolation()
	await frames(20)
	check(m.foe == null, "%s: past the 20 m leash it drops its foe" % who)
	await frames(60 * 3)
	check(flat(m.global_position, hero.global_position) < 20.0, "%s: and walks back (%.1f m)" % [who, flat(m.global_position, hero.global_position)])
	hero.lock_target = null
	# 5. Past 30 m it teleports to the hero.
	m.global_position = hero.global_position + Vector3(0, 0, -34)
	m.reset_physics_interpolation()
	await frames(3)
	check(flat(m.global_position, hero.global_position) <= 3.5, "%s: past 30 m it is put beside the hero (%.1f m)" % [who, flat(m.global_position, hero.global_position)])
	# Hostiles fight back: a minion in the way draws blows.
	await _reset(strip)
	m = minion(strip, d, hero.global_position + Vector3(0, 0, -2.5), skill)
	var brute := dummy(strip, hero.global_position + Vector3(0, 0, -4))
	brute.attack_cd = 0.0
	brute.move_speed = HOL.speed     # it may chase (a Wailer steps back from a foe within 4 m)
	brute.aggro = true
	await frames(60 * 3)
	check(m.health < m.max_health, "%s: a hostile next to it attacks it (it takes blows: %.0f)" % [who, m.max_health - m.health])
