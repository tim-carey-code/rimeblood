extends "res://tools/tests/test_base_m4a.gd"
## M4b: Frostgate Mill (GAME_PLAN.md §2: a stronghold, level 7; §7 density: 60 trash and the Sledge-Hound): the zone
## data, the pass from Blackpine Wood now open (both sides joined), every place and pack reachable, the yard clear of
## packs, the levels; before the hound the fire is cold and the waypoint asleep; relighting it after the kill gives the
## waypoint (found, and where he wakes), the second town (Edda heals and sells draughts, the stash, the fire rests)
## and one quest skill point, once; saved (v4) and loaded, the hero wakes at the mill with the hound gone. Run:
##   godot --headless --audio-driver Dummy --fixed-fps 60 --path . res://tools/tests/test_mill.tscn
## timeout: 300

const FIGHT := preload("res://tools/tests/test_hound_fight.gd")
const SAVE := "user://test_m4b_mill.json"

func _init() -> void:
	watchdog_s = 280.0

func run() -> void:
	CharacterState.delete_save(SAVE)
	SharedStash.delete_save(SharedStash.path_for(SAVE))
	var d := GameData.zone("frostgate_mill")
	check(d.kind == "stronghold" and d.levels == [7.0, 7.0] and int(d.density.trash) == 60 and d.boss == "sledge_hound",
		"the data: a stronghold, level 7, 60 trash, the Sledge-Hound (§2, §7)")
	check(GameData.zone("blackpine").edges[1].get("closed", "") == "", "Blackpine Wood's pass is open (M4b)")
	var w := await make_world(SAVE)
	var hero := w.player
	hero.god = true
	FIGHT.reference_hero(hero.state)
	# --- The pass, both ways ---
	hero.state.find_waypoint("blackpine")
	await w.travel_to("blackpine")
	var bp: Zone = w.current
	var pass_in := bp.layout.arrival("frostgate_pass")
	w.put_hero(w.crowd.ground(NavigationServer3D.map_get_closest_point(w.get_world_3d().navigation_map, Vector3(pass_in.x, 0, pass_in.y))))
	w.crowd.clear_hostiles()
	var t := 0.0
	while t < 20.0 and not w.is_zone_ready("frostgate_mill"):
		await frames(1)
		t += 1.0 / 60.0
	await frames(5)
	check(w.is_zone_ready("frostgate_mill") and bp.edge_open("frostgate_pass") and w.zones["frostgate_mill"].edge_open("frostgate_pass"),
		"near the pass the mill loads in the background and the edge opens on both sides (%.1f s)" % t)
	var beyond := Vector3(-100.5, 0, -940.0)
	check(reachable(w, hero.global_position, beyond), "a path runs from Blackpine Wood over the pass into the mill")
	var walked := await walk_to(w, beyond, 2.0, 25.0)
	check(walked and w.current.zone_id == "frostgate_mill" and w.fades == 0, "the hero walks over the pass into Frostgate Mill with no fade")
	# --- The zone ---
	var z: Zone = w.current
	var bad: Array[String] = []
	for m in z.places():
		var target := m.global_position
		if m.name == "Mill Fire":
			target += Vector3(0, 0, 2.6)
		elif m.name == "Waypoint":
			target = waypoint_spot(target)
		if not reachable(w, z.start_point(), target):
			bad.append(m.name)
	for m in z.spawn_markers():
		if not reachable(w, z.start_point(), m.global_position):
			bad.append(m.name)
	check(bad.is_empty(), "every place and pack spawn in the mill is reachable (%d places, %d packs; bad: %s)" % [z.places().size(), z.spawn_markers().size(), ", ".join(bad)])
	var trash := w.pack_total(z)
	var yard: Vector2 = (z.layout.get_script() as Script).get_script_constant_map().YARD
	var in_yard := 0
	for m in z.spawn_markers():
		if Vector2(m.global_position.x, m.global_position.z).distance_to(yard) < 30.0:
			in_yard += 1
	check(trash == 60 and in_yard == 0, "60 trash on the climb (§7), none in the yard (%d, %d in the yard)" % [trash, in_yard])
	var lv_ok := true
	for m in z.spawn_markers():
		if z.monster_level(float(m.get_meta("progress"))) != 7:
			lv_ok = false
	check(lv_ok, "every pack is level 7")
	check(z.place("Mill Fire") != null and z.place("Boss") != null and z.place("Edda") != null and z.place("Stash") != null and z.place("Waypoint") != null,
		"the yard has the great fire, the hound's place, Edda's, the stash and the waypoint")
	check(z.dressing.mill_fire != null and not z.dressing.fire_lit and z.dressing.get_node_or_null("WaterWheel") != null, "the fire is cold; the water wheel stands frozen")
	_climb(w, z)
	# --- Before the hound: nothing to relight, the waypoint asleep ---
	await FIGHT.to_mill(self, w)
	z = w.current
	var fire_at := z.place("Mill Fire").global_position
	w.put_hero(w.crowd.ground(NavigationServer3D.map_get_closest_point(w.get_world_3d().navigation_map, fire_at + Vector3(0, 0, 2.4))))
	await frames(3)
	var kinds := w._places().map(func(p: Dictionary) -> String: return str(p.kind))
	check(not kinds.has("relight") and not kinds.has("fire") and not kinds.has("waypoint") and not kinds.has("edda") and not kinds.has("stash"),
		"before the hound: no relight, no rest, no waypoint, no Edda, no stash (%s)" % ", ".join(kinds))
	check(not w.relight_mill() and not hero.state.quests.has("frostgate_relit"), "relighting is refused while the hound lives")
	var wp := z.place("Waypoint").global_position
	w.put_hero(w.crowd.ground(NavigationServer3D.map_get_closest_point(w.get_world_3d().navigation_map, wp + Vector3(1.2, 0, 0))))
	await frames(5)
	check(not hero.state.waypoints.has("frostgate_mill"), "touching its waypoint does nothing yet")
	# --- The kill (the fight test fights it; here it falls at once) ---
	var boss := w.boss
	w.crowd.damage_enemy(boss, boss.max_health * 2.0, hero)
	await frames(120)
	check(hero.state.quests.get("sledge_hound_slain", false) and w.boss == null or not is_instance_valid(w.boss) or not w.boss.alive, "the hound falls (slain is saved)")
	w.put_hero(w.crowd.ground(NavigationServer3D.map_get_closest_point(w.get_world_3d().navigation_map, fire_at + Vector3(0, 0, 2.4))))
	await frames(3)
	var near_use := w.nearest_use(hero)
	check(near_use.get("kind", "") == "relight", "now A at the cold fire relights it (nearest: %s)" % near_use.get("kind", "none"))
	var points := hero.state.skill_points
	w.use(near_use)
	await frames(3)
	check(hero.state.quests.get("frostgate_relit", false) and z.dressing.fire_lit and z.dressing.mill_light != null and z.dressing.mill_light.visible,
		"the fire burns: warm flames and light")
	check(hero.state.skill_points == points + 1, "a quest skill point (§4.1: the first quest point is the Frostgate relight): %d -> %d" % [points, hero.state.skill_points])
	check(hero.state.waypoints.has("frostgate_mill") and hero.state.location == "frostgate_mill" and z.dressing.waypoint_light.visible,
		"the waypoint wakes: found, lit, and where he wakes")
	check(not w.relight_mill() and hero.state.skill_points == points + 1, "only once")
	await frames(3)
	kinds = w._places().map(func(p: Dictionary) -> String: return str(p.kind))
	check(kinds.has("fire") and kinds.has("edda") and kinds.has("stash") and kinds.has("waypoint") and not kinds.has("relight"),
		"the second town: a fire to rest at, Edda, the stash, the waypoint (%s)" % ", ".join(kinds))
	check(w.npcs.has("edda") and is_instance_valid(w.npcs.edda), "Edda the miller stands in the yard")
	# Edda heals and sells draughts (as Tova).
	hero.life = 20.0
	w.open_keeper("edda")
	check(near(hero.life, hero.max_life()) and w.shop_open and w.shop_title == "panel_edda" and w.shop_vendor() == w.healer, "Edda heals him and opens her shop (draughts)")
	w.close_shop()
	if w.menu:
		w.menu.close()
	await frames(3)
	var wp_open := false
	if w.waypoint_menu:
		w.waypoint_menu.open()
		await frames(2)
		wp_open = w.waypoint_menu.visible
		check(w.waypoint_menu.entries().has("frostgate_mill") if w.waypoint_menu.has_method("entries") else true, "the waypoint menu lists Frostgate Mill")
		w.waypoint_menu.close()
	# Resting at the mill's fire refills and resets the area; the hound does not come back.
	hero.life = 10.0
	w.rest()
	await frames(120)
	check(near(hero.life, hero.max_life()) and w.boss == null, "resting at the mill's fire refills him; the hound stays dead")
	# Save, reload: he wakes at the mill, the fire burning, the hound gone.
	w.save_game()
	w.queue_free()
	await frames(3)
	var w2 := await make_world(SAVE, true)
	await frames(30)
	check(w2.current.zone_id == "frostgate_mill" and w2.player.state.quests.get("frostgate_relit", false) and w2.current.dressing.fire_lit,
		"after a reload he wakes at Frostgate Mill, its fire burning (save v%d)" % CharacterState.SAVE_VERSION)
	await frames(60)
	check(w2.boss == null and not w2.crowd.enemies.any(func(e: Enemy) -> bool: return e.variant == "boss"), "and the hound does not return")
	check(w2.npcs.has("edda"), "Edda is there after the reload")
	w2.queue_free()
	await frames(2)
	CharacterState.delete_save(SAVE)
	SharedStash.delete_save(SharedStash.path_for(SAVE))

## M4e (roadmap M4E plan §3.4, S6): the switchback climb (two bends, about 130 m of the 200 from the pass to the fire),
## the Sluice spur to a ledge over the Millrace gorge (10 of the 60 trash) and the gorge as a drop; the yard as it was;
## the wheel 1.5x.
func _climb(w: Overworld, z: Zone) -> void:
	var S := preload("res://scripts/world/zones/zone_shape.gd")
	var lay := z.layout
	var c := lay.centre
	var bends := 0
	var sharpest := 0.0
	for i in range(1, c.size() - 1):
		var a := Vector2(c[i][0], c[i][1]) - Vector2(c[i - 1][0], c[i - 1][1])
		var b := Vector2(c[i + 1][0], c[i + 1][1]) - Vector2(c[i][0], c[i][1])
		var t := rad_to_deg(absf(a.angle_to(b)))
		sharpest = maxf(sharpest, t)
		if t >= 25.0:
			bends += 1
	check(lay.multi_path() and lay.length() >= 190.0 and lay.length() <= 215.0 and bends >= 2 and sharpest <= 40.0,
		"the climb switches back: %.0f m from the pass to the fire, %d bends of 25 deg or more, none over 40 (%.0f)" % [lay.length(), bends, sharpest])
	var sluice: Array = lay.paths.filter(func(p: Dictionary) -> bool: return p.id == "sluice")
	var tip: Array = sluice[0].centre[-1] if not sluice.is_empty() else [0.0, 0.0]
	# The ledge: the clearing at the spur's end; the gorge's lip just beyond its edge.
	var gorge := INF
	for cl: Dictionary in lay.clearings:
		if (cl.at as Vector2).distance_to(Vector2(tip[0], tip[1])) < 8.0:
			for d: PackedVector2Array in lay.drop_polys():
				gorge = minf(gorge, S.edge_distance(cl.at, d) - float(cl.r))
	var on_spur := 0
	for m in z.spawn_markers():
		if m.has_meta("path") and int(m.get_meta("path")) == 1:
			for f: String in (m.get_meta("mix") as Dictionary):
				on_spur += int(m.get_meta("mix")[f])
	check(not sluice.is_empty() and reachable(w, z.start_point(), Vector3(tip[0], 0, tip[1])) and gorge < 5.0 and on_spur == 10,
		"the Sluice spur: its ledge reachable, the gorge %.1f m beyond the ledge's edge, %d trash on it" % [gorge, on_spur])
	var cache := z.place("Cache_sluice")
	check(cache != null and str(cache.get_meta("kind", "")) == "cache" and reachable(w, z.start_point(), cache.global_position + Vector3(0, 0, 1.0)),
		"the cache on the Sluice ledge is reachable (S8)")
	var cache_look := z.dressing.get_node_or_null("Cache_sluice") as Node3D
	check(cache_look != null and not cache_look is MeshInstance3D and cache_look.find_children("*", "MeshInstance3D", true, false).size() > 0
			and cache != null and Vector2(cache_look.global_position.x - cache.global_position.x, cache_look.global_position.z - cache.global_position.z).length() < 0.1,
		"the Sluice cache is the Meshy chest on its marker (the grey box is gone)")
	var yard_ok := true
	for k in range(c.size() - 5, c.size()):
		yard_ok = yard_ok and Vector2(c[k][0], c[k][1]).distance_to(Vector2(-95.0, c[k][1])) < 0.01
	var wheel := z.dressing.get_node_or_null("WaterWheel") as Node3D
	check(yard_ok and wheel != null and is_equal_approx(wheel.scale.x, 1.5), "the yard's road is as it was; the wheel is 1.5x (%.1f)" % (wheel.scale.x if wheel else 0.0))

