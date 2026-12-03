extends "res://tools/tests/test_base_m4a.gd"
## C1 (C1_BRIEF §4.5, GAME_PLAN §7): the two affixes that act over time (systems/combat/elite_affixes.gd).
## - Kin-Called: a fighting elite calls 3 Leeched every 10 s, summoned (no loot), never more than the cap of its own
##   alive; none in a town; none once it is dead.
## - Rime-Trail: a moving elite leaves cold patches; the hero standing in one is slowed; they fade.
## Writes nothing. Run:
##   godot --headless --audio-driver Dummy --fixed-fps 60 --path . res://tools/tests/test_affixes.tscn
## timeout: 200

func _init() -> void:
	watchdog_s = 190.0

func _called(w: Overworld) -> Array:
	return w.crowd.enemies.filter(func(e: Enemy) -> bool: return e.summoned and e.def.id == &"hollowed")

func run() -> void:
	check(GameData.world().packs.affixes_built.has("kin_called") and GameData.world().packs.affixes_built.has("rime_trail"),
		"Kin-Called and Rime-Trail are listed as built")
	var w := await make_world()
	var hero := w.player
	hero.god = true
	# --- In a town: nothing is called ---
	var town_at := hero.global_position + Vector3(4, 0, 0)
	var t_e := w.crowd.spawn_enemy(GameData.enemy_def("hollowed"), w.crowd.ground(town_at), {"level": 5, "variant": "unique", "affixes": ["kin_called", "iceskin"], "aggro": true})
	await seconds(11.0)
	check(hero.in_town and _called(w).is_empty() and w.affixes.kin_calls == 0, "in a town a Kin-Called elite calls nobody")
	w.crowd.remove_enemy(t_e)
	# --- Out on the road ---
	hero.state.find_waypoint("drift_road")
	await w.travel_to("drift_road")
	w.crowd.clear_hostiles()
	var at := hero.global_position + Vector3(3, 0, 0)
	var e := w.crowd.spawn_enemy(GameData.enemy_def("hollowed"), w.crowd.ground(NavigationServer3D.map_get_closest_point(w.get_world_3d().navigation_map, at)),
		{"level": 5, "variant": "unique", "affixes": ["kin_called", "iceskin"], "aggro": true, "pack": 77})
	e.set_meta("zone", w.current.zone_id)
	await seconds(9.0)
	check(_called(w).is_empty(), "before 10 s of fighting it has called nobody")
	await seconds(1.5)
	var c1 := _called(w)
	check(c1.size() == 3 and w.affixes.kin_calls == 1 and c1.all(func(k: Enemy) -> bool: return k.pack == 77 and k.level == 5 and k.aggro),
		"at 10 s it calls 3 Leeched, summoned, of its pack and level (%d)" % c1.size())
	await seconds(10.0)
	check(_called(w).size() == 6, "10 s later 3 more (6)")
	await seconds(10.0)
	check(_called(w).size() == Tuning.kin_called_cap and w.affixes.kin_calls == 2, "the cap holds: no more than %d of its own alive" % Tuning.kin_called_cap)
	var rolls := w.loot_rolls
	for k: Enemy in _called(w):
		w.crowd.damage_enemy(k, k.max_health + 1.0, hero)
	await frames(2)
	check(w.loot_rolls == rolls, "its kin drop no loot (summoned)")
	w.crowd.damage_enemy(e, e.max_health * 10.0, hero)
	await seconds(11.0)
	check(_called(w).is_empty() and w.affixes.watched.is_empty(), "dead, it calls no more")
	w.crowd.clear_hostiles()
	# --- Rime-Trail ---
	var far := NavigationServer3D.map_get_closest_point(w.get_world_3d().navigation_map, hero.global_position + Vector3(0, 0, -14))
	var r := w.crowd.spawn_enemy(GameData.enemy_def("hollowed"), w.crowd.ground(far), {"level": 5, "variant": "unique", "affixes": ["rime_trail", "swift"], "aggro": true})
	r.set_meta("zone", w.current.zone_id)
	await seconds(1.5)
	check(w.affixes.trail.size() >= 2, "walking, a Rime-Trail elite leaves cold patches (%d)" % w.affixes.trail.size())
	var spot: Vector3 = w.affixes.trail[0][0]
	w.put_hero(spot)
	await frames(3)
	check(w.affixes.trail_slows > 0 and hero.slow_t > 0.0 and hero.speed_mult() < 1.0, "standing in a patch slows the hero (x%.2f)" % hero.speed_mult())
	w.crowd.damage_enemy(r, r.max_health * 10.0, hero)
	await seconds(Tuning.rime_trail_life + 0.5)
	check(w.affixes.trail.is_empty(), "the patches fade after %.0f s" % Tuning.rime_trail_life)

func seconds(s: float) -> void:
	await frames(int(s * 60.0))
