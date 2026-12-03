extends "res://tools/tests/test_base_m4a.gd"
## C1 (C1_BRIEF §4.7): the Leeched's barks (systems/crowd/barks.gd). Their family carries line ids, each with a shown
## line; out on the road a Leeched near the hero says one over its head for 2 s; one bark on screen at most; 12 s
## between barks of the family; none in a town and none while a boss fights; a missing voice file is silence.
## Writes nothing. Run:
##   godot --headless --audio-driver Dummy --fixed-fps 60 --path . res://tools/tests/test_barks.tscn
## timeout: 160

func _init() -> void:
	watchdog_s = 150.0

func seconds(s: float) -> void:
	await frames(int(s * 60.0))

func run() -> void:
	var def := GameData.enemy_def("hollowed")
	var lines := def.barks
	check(lines.size() >= 3 and Array(lines).all(func(id: String) -> bool: return id.begins_with("bark_") and GameData.has_text(id)),
		"the Leeched carry %d bark lines, each with its shown words" % lines.size())
	check(GameData.enemy_def("rime_caller").barks.is_empty() and GameData.enemy_def("frostjaw_hound").barks.is_empty(), "in Act 1 only the Leeched bark")
	Tuning.bark_chance = 1.0
	var w := await make_world()
	var hero := w.player
	hero.god = true
	var b := w.barks
	# --- In town: silent ---
	var t_e := w.crowd.spawn_enemy(def, w.crowd.ground(hero.global_position + Vector3(5, 0, 0)), {"level": 2, "aggro": false})
	await seconds(3.0)
	check(hero.in_town and b.said.is_empty(), "in a town no Leeched barks")
	w.crowd.remove_enemy(t_e)
	# --- On the road ---
	hero.state.find_waypoint("drift_road")
	await w.travel_to("drift_road")
	w.crowd.clear_hostiles()
	var map := w.get_world_3d().navigation_map
	var crowd: Array[Enemy] = []
	for k in 4:
		var p := NavigationServer3D.map_get_closest_point(map, hero.global_position + Vector3(cos(k) * 8.0, 0, sin(k) * 8.0))
		crowd.append(w.crowd.spawn_enemy(def, w.crowd.ground(p), {"level": 2, "aggro": false}))
	await seconds(1.5)
	check(b.said.size() == 1 and b.line != "" and b.label.visible and lines.has(b.line) and crowd.has(b.speaker),
		"a Leeched near the hero says one of its lines (%s: \"%s\")" % [b.line, b.label.text])
	check(b.label.global_position.distance_to(b.speaker.global_position + Vector3(0, Barks.HEAD_Y, 0)) < 0.1, "over its head")
	await seconds(Tuning.bark_show_s + 0.2)
	check(not b.label.visible and b.line == "", "gone after %.0f s" % Tuning.bark_show_s)
	await seconds(Tuning.bark_family_cd - Tuning.bark_show_s - 2.5)
	check(b.said.size() == 1, "no second bark from the family within %.0f s, with four Leeched near" % Tuning.bark_family_cd)
	await seconds(3.0)
	check(b.said.size() == 2, "after the cooldown another speaks")
	# --- A boss fighting: silent ---
	var boss := w.crowd.spawn_enemy(def, w.crowd.ground(NavigationServer3D.map_get_closest_point(map, hero.global_position + Vector3(0, 0, 12))), {"level": 2, "variant": "boss", "aggro": true})
	await seconds(Tuning.bark_family_cd + 1.0)
	check(b.said.size() == 2 and b.line == "", "while a boss fights nobody barks")
	w.crowd.remove_enemy(boss)
	# --- Too far: silent ---
	for e in crowd:
		e.global_position = hero.global_position + Vector3(Tuning.bark_radius + 6.0, 0, 0)
	await seconds(3.0)
	check(b.said.size() == 2, "beyond %.0f m nobody barks" % Tuning.bark_radius)
	Tuning.bark_chance = 0.25
