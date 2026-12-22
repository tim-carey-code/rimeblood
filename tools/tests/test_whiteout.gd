extends "res://tools/tests/test_base_m4a.gd"
## M4d and C1: the Whiteout (GAME_PLAN.md §8 and C1_BRIEF.md §4.6). The clock (20 on / 10 off in play time, the first
## cycle, a long step, the elite timer, saved and clamped), the level rule and the Cinder row; then in the world: the
## clock runs with the game and stops while paused; a phase change spawns nothing and deletes nothing (engaged
## enemies stay, a cleared pack stays cleared); packs in the storm are level + 2 (clamped), 30% bigger, with the
## storm's XP, Cinders and Frozen; the look's Whiteout (fog, outlines within 12 m) follows the hero in and out; an
## elite every 2 minutes of storm, never duplicated by a zone change or a reload; the map's line; the save (v5, and
## the v4 fixture migrated) and the `whiteout` practice start. Uses only user://test_* saves. Run:
##   godot --headless --audio-driver Dummy --fixed-fps 60 --path . res://tools/tests/test_whiteout.tscn
## timeout: 300

const SAVE := "user://test_whiteout_hero.json"
const SHARED := "user://test_whiteout_hero_shared.json"

const S := preload("res://scripts/world/zones/zone_shape.gd")

func _init() -> void:
	watchdog_s = 280.0

func _cleanup() -> void:
	CharacterState.delete_save(SAVE)
	SharedStash.delete_save(SHARED)

func run() -> void:
	_cleanup()
	_clock()
	_rules()
	_saves()
	await _world()
	await _narrow_paths()
	await _rotation()
	await _forced_storm()
	await _practice()
	_cleanup()
	check(not FileAccess.file_exists(SAVE), "test save files cleaned up")

func _clock() -> void:
	var c := WhiteoutClock.fresh()
	var eligible: Array[String] = ["blackpine"]
	check(c.phase == "off" and is_equal_approx(c.left, 600.0) and c.cycles == 0, "a new hero's clock: clear, the first storm in 10:00")
	check(c.tick(599.0).is_empty() and c.phase == "off", "nothing at 9:59")
	var ev := c.tick(1.0, eligible)
	check(ev == ["on"] and c.is_on() and is_equal_approx(c.left, 1200.0) and c.cycles == 1, "at 10:00 the storm comes for 20:00")
	check(c.tick(1200.0) == ["off"] and is_equal_approx(c.left, 600.0), "after 20 minutes it lifts for 10")
	check(c.tick(1800.0, eligible) == ["on", "off"] and c.phase == "off" and c.cycles == 2, "a long step passes both phases in order")
	check(not c.tick_elite(500.0) and c.elite_left > 0.0, "no elites while the wood is clear")
	c.set_phase("on")
	check(not c.tick_elite(119.0) and c.tick_elite(1.0) and c.elites == 1 and is_equal_approx(c.elite_left, 120.0), "an elite every 2:00 of storm")
	check(c.tick(0.0).is_empty() and c.tick(-5.0).is_empty() and is_equal_approx(c.left, 1200.0), "no time, no change (a paused frame)")
	c.tick(321.5)
	var back := WhiteoutClock.from_dict(JSON.parse_string(JSON.stringify(c.to_dict())))
	check(back.phase == "on" and absf(back.left - c.left) < 0.02 and absf(back.elite_left - c.elite_left) < 0.02 and back.cycles == c.cycles and back.elites == 1,
		"the clock round-trips through JSON (on, %s left)" % WhiteoutClock.clock_text(back.left))
	var unreached := WhiteoutClock.fresh()
	check(unreached.tick(1800.0).is_empty() and not unreached.is_on() and unreached.left == 0.0
		and unreached.cycles == 0, "elapsed time with no eligible zone leaves the clock clear at zero")
	unreached = WhiteoutClock.from_dict(unreached.to_dict())
	check(not unreached.is_on() and unreached.left == 0.0 and unreached.cycles == 0,
		"the expired clear countdown survives a reload")
	var bad := WhiteoutClock.from_dict({"phase": "storm", "left": 99999, "elite_left": -4})
	check(bad.phase == "off" and bad.left <= 600.0 and bad.elite_left > 0.0, "a hand-edited clock is clamped")
	check(WhiteoutClock.from_dict(null).phase == "off", "no clock in the save: a new hero's")
	check(WhiteoutClock.clock_text(754.2) == "12:35" and WhiteoutClock.clock_text(0.0) == "0:00", "the clock's text")

func _rules() -> void:
	check(Rules.whiteout_level(5, 4, 40) == 7, "level: hero 5 + 2 = 7")
	check(Rules.whiteout_level(1, 4, 40) == 4, "level: never below the area's (hero 1 -> 4)")
	check(Rules.whiteout_level(45, 7, 40) == 42 and Rules.whiteout_level(70, 41, 52) == 54 and Rules.whiteout_level(80, 62, 62) == 64,
		"level: never above the chapter cap + 2 (42 / 54 / 64)")
	var tc: Dictionary = GameData.items().treasure.trash
	var row := Loot.cinder_row(tc, 1.5)
	var total := 0.0
	var total0 := 0.0
	for k: String in Loot.PICK_ORDER:
		total += float(row.get(k, 0.0))
		total0 += float(tc.get(k, 0.0))
	check(is_equal_approx(float(row.cinder), float(tc.cinder) * 1.5) and is_equal_approx(total, total0) and is_equal_approx(float(row.equipment), float(tc.equipment)),
		"Cinders x1.5: the trash row's Cinder weight 0.6 -> %.2f, out of NoDrop; the other picks unchanged" % float(row.cinder))
	var r := RandomNumberGenerator.new()
	r.seed = 4
	var n := 200000
	var cin := 0
	for i in n:
		if Loot.roll_pick(row, r) == "cinder":
			cin += 1
	var p := float(row.cinder) / 100.0
	check(absf(cin / float(n) - p) < 4.0 * sqrt(p * (1.0 - p) / n), "measured: %.4f Cinder picks against %.4f" % [cin / float(n), p])

func _saves() -> void:
	var v4 := CharacterState.new()
	check(v4.load_from("res://tools/tests/fixtures/save_v4.json") == "" and v4.whiteout.phase == "off" and is_equal_approx(v4.whiteout.left, 600.0)
		and v4.to_dict().save_version == CharacterState.SAVE_VERSION, "v4 -> v5 (-> v%d): the Whiteout clock starts as a new hero's; saved as the current version" % CharacterState.SAVE_VERSION)
	var v5 := CharacterState.new()
	check(v5.load_from("res://tools/tests/fixtures/save_v5.json") == "" and v5.whiteout.is_on() and absf(v5.whiteout.left - 431.5) < 0.01
		and absf(v5.whiteout.elite_left - 47.25) < 0.01 and v5.whiteout.cycles == 3 and v5.whiteout.elites == 19 and v5.location == "blackpine"
		and v5.whiteout.zone_id == "blackpine",
		"the v5 fixture loads: the storm on with 7:12 left, the elite timer and counts kept")
	var legacy: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://tools/tests/fixtures/save_v5.json"))
	legacy.whiteout.phase = "off"
	check(v5.from_dict(legacy) == "" and v5.whiteout.zone_id == "blackpine"
		and v5.whiteout.next_zone(["blackpine", "drift_road"]) == "drift_road",
		"a legacy clear save after a storm advances from Blackpine to Drift Road")
	legacy.waypoints.erase("blackpine")
	legacy.location = "drift_road"
	check(v5.from_dict(legacy) == "" and v5.whiteout.zone_id == "",
		"a legacy clear save does not infer an unreached Blackpine")
	legacy.waypoints.append("blackpine")
	legacy.whiteout.cycles = 0
	check(v5.from_dict(legacy) == "" and v5.whiteout.zone_id == "",
		"a legacy clear save before its first storm has no previous target")

	legacy.waypoints = ["saltwick"]
	legacy.location = "saltwick"
	legacy.whiteout = {"phase": "on", "left": 1199.0, "cycles": 1}
	var loaded := CharacterState.new()
	check(loaded.from_dict(legacy) == "" and loaded.whiteout.zone_id == ""
		and not loaded.whiteout.is_on() and loaded.whiteout.left == 0.0,
		"a legacy storm over unreached Blackpine loads with the clear countdown expired")
	check(loaded.whiteout.tick(1.0).is_empty() and loaded.whiteout.left == 0.0,
		"the migrated clock waits in Saltwick")
	check(loaded.whiteout.tick(1.0, ["drift_road"]) == ["on"] and loaded.whiteout.zone_id == "drift_road",
		"the migrated clock starts a storm as soon as Drift Road is eligible")

	var first_visit := CharacterState.new()
	first_visit.location = "drift_road"
	first_visit.play.note_zone("drift_road", first_visit.level)
	first_visit.play.note("boss", "blackpine", first_visit.level)
	check(loaded.from_dict(first_visit.to_dict()) == "" and loaded.location == "saltwick"
		and loaded.has_reached_zone("drift_road") and not loaded.has_reached_zone("blackpine"),
		"a logged first visit survives reload without play time, map cells or a waypoint")

# --- In the world ---------------------------------------------------------------------------------------------------

func _storm_world() -> Overworld:
	var w := await make_world(SAVE, false)
	var st := w.player.state
	st.add_xp(Rules.xp_for_level(9) - st.xp)
	st.find_waypoint("drift_road")
	st.find_waypoint("blackpine")
	return w

func _markers(w: Overworld, variant := "normal") -> Array[Marker3D]:
	var out: Array[Marker3D] = []
	for m in w.current.spawn_markers():
		if m.get_meta("variant") == variant and not w.memory[w.current.zone_id].spawned.has(m.name):
			out.append(m)
	return out

## M4e (roadmap M4E plan §3.3, S4): in the storm, every pack on Blackpine Wood's side paths (9-14 m wide where packs
## stand) spawns with its +30% on walkable ground, each member once; and a Whiteout elite called while the hero stands on
## a narrow path lands on walkable ground too.
func _narrow_paths() -> void:
	var w := await _storm_world()
	var wc := w.player.state.whiteout
	await w.travel_to("blackpine")
	await w.navigation_ready()
	wc.set_phase("on", 600.0)
	wc.zone_id = "blackpine"
	await frames(3)
	var z := w.current
	var lay := z.layout
	var map := w.get_world_3d().navigation_map
	var off: Array[String] = []
	var dup := 0
	var members := 0
	var extra := 0
	for m in z.spawn_markers():
		if not m.has_meta("path") or int(m.get_meta("path")) == 0:
			continue
		var specs := w.pack_members(z, m)
		var own := 0
		for f: String in (m.get_meta("mix") as Dictionary):
			own += int(m.get_meta("mix")[f])
		extra += specs.size() - own
		var seen := {}
		for sp: Array in specs:
			members += 1
			var p: Vector3 = sp[4]
			var q := NavigationServer3D.map_get_closest_point(map, p)
			if not lay.on_ground(Vector2(p.x, p.z)) or Vector2(q.x - p.x, q.z - p.z).length() > 0.2:
				off.append("%s#%d" % [m.name, int(sp[2])])
			if seen.has(int(sp[2])):
				dup += 1
			seen[int(sp[2])] = true
	check(members > 100 and extra > 20 and off.is_empty() and dup == 0,
		"storm packs on the side paths: %d members (%d of them the storm's +30%%), all on walkable ground, none twice (off: %s)" % [members, extra, ", ".join(off)])
	var bad := 0
	var made := 0
	for path: Dictionary in lay.paths:
		var c: Array = path.centre
		var mid: Vector2 = S.at_distance(c, S.length(c) * 0.6)[0]
		w.put_hero(NavigationServer3D.map_get_closest_point(map, Vector3(mid.x, 0, mid.y)))
		await frames(2)
		for k in 3:
			wc.elites += 1
			var e := w.spawn_whiteout_elite()
			if e == null:
				continue
			made += 1
			if not lay.on_ground(Vector2(e.global_position.x, e.global_position.z)) or not z.contains(e.global_position):
				bad += 1
		for e in w.whiteout_elites:
			if is_instance_valid(e):
				w.crowd.damage_enemy(e, 99999.0, w.player)
		w.whiteout_elites.clear()
	check(made >= 9 and bad == 0, "Whiteout elites called on the narrow paths land on walkable ground (%d of %d)" % [made - bad, made])
	w.queue_free()
	await frames(3)

func _world() -> void:
	var w := await _storm_world()
	var wc := w.player.state.whiteout
	check(wc.phase == "off" and not w.whiteout_active(), "(world) a new hero: the wood is clear")
	# Play time: the clock runs with the game.
	var left0 := wc.left
	await frames(60)
	check(left0 - wc.left > 0.9 and left0 - wc.left < 1.2, "60 frames at 60 fps take about 1 s off the clock (%.2f)" % (left0 - wc.left))
	get_tree().paused = true
	var left1 := wc.left
	await frames(60)
	check(is_equal_approx(left1, wc.left), "paused: the clock does not move")
	get_tree().paused = false
	w.whiteout_speed = 100.0
	var left2 := wc.left
	await frames(6)
	check(left2 - wc.left > 9.0, "the QA speed runs it faster (%.1f s in 6 frames)" % (left2 - wc.left))
	w.whiteout_speed = 1.0
	check(w.world_map.whiteout_line().contains("clear") and w.world_map.whiteout_line().contains(GameData.text("zone_blackpine")),
		"the map: '%s'" % w.world_map.whiteout_line())

	await w.travel_to("blackpine")
	await frames(10)
	check(w.current.zone_id == "blackpine" and not Tuning.whiteout, "(setup) in Blackpine Wood, clear: no Whiteout look")
	var markers := _markers(w)
	var m_a: Marker3D = markers[0]
	var m_b: Marker3D = markers[1]
	var m_c: Marker3D = markers[2]
	w.put_hero(m_a.global_position + Vector3(3, 0, 0))
	var pack_a := w.spawn_pack(w.current, m_a)
	var lo_hi: Array = w.current.data.levels
	var base_n := pack_a.size()
	check(base_n >= 2 and pack_a.all(func(e: Enemy) -> bool: return e.level >= int(lo_hi[0]) and e.level <= int(lo_hi[1]) and not e.has_meta("whiteout")),
		"clear: a pack of %d at the wood's own levels %s" % [base_n, str(lo_hi)])
	pack_a[0].aggro = true
	var levels_a := pack_a.map(func(e: Enemy) -> int: return e.level)
	# Hold the zone's own spawning still (every marker counts as spawned) so only the phase change could add or take.
	for m in w.current.spawn_markers():
		w.memory["blackpine"].spawned[m.name] = true
	w._spawn_queue.clear()
	await frames(2)
	var before := w.crowd.enemies.duplicate()
	# The storm comes.
	wc.left = 0.01
	await frames(3)
	check(wc.is_on() and w.whiteout_log == ["on"] and w.whiteout_active(), "the storm comes when the clock runs out")
	check(Tuning.whiteout and w.look.whiteout(), "the night look's Whiteout comes with it (fog, snow, outlines)")
	check(pack_a.all(func(e: Enemy) -> bool: return is_instance_valid(e) and e.alive) and w.crowd.enemies == before
		and pack_a.map(func(e: Enemy) -> int: return e.level) == levels_a, "the phase change spawns nothing and deletes nothing (the engaged pack stays as it was)")
	check(w.world_map.whiteout_line().contains("left"), "the map: '%s'" % w.world_map.whiteout_line())
	# Readability: outlines within 12 m only.
	var near: Enemy = pack_a[0]
	w.put_hero(near.global_position + Vector3(6, 0, 0))
	await frames(4)
	w.look.update_outlines()
	check(NightLook.has_outline(near), "an enemy 6 m away has its Whiteout outline")
	w.put_hero(near.global_position + Vector3(25, 0, 0))
	await frames(2)
	w.look.update_outlines()
	check(not NightLook.has_outline(near), "and none at 25 m")
	check(w.ground.night, "drop labels and beams draw above the fog (the night look's ground items)")
	# A pack that spawns in the storm.
	var pack_b := w.spawn_pack(w.current, m_b)
	var want_lvl := Rules.whiteout_level(9, w.current.monster_level(float(m_b.get_meta("progress"))), 40)
	var own_b := 0
	for f: String in (m_b.get_meta("mix") as Dictionary):
		own_b += int(m_b.get_meta("mix")[f])
	check(want_lvl == 11 and pack_b.all(func(e: Enemy) -> bool: return e.level == 11 and e.has_meta("whiteout")), "in the storm a level 9 hero meets level 11 (hero + 2)")
	check(pack_b.size() == own_b + Overworld.whiteout_extra(own_b), "the pack is 30%% bigger: %d of its own + %d" % [own_b, pack_b.size() - own_b])
	var kill: Enemy = pack_b[pack_b.size() - 1]
	var xp0 := w.xp_gained
	var expect_xp := Rules.monster_xp(kill.level, kill.def.xp_mult, float(Rules.VARIANTS[kill.variant].xp), w.player.state.level) * 1.25
	w.crowd.damage_enemy(kill, 99999.0, w.player)
	await frames(2)
	check(absf((w.xp_gained - xp0) - expect_xp) < 0.01, "a storm kill gives +25%% XP (%.1f)" % (w.xp_gained - xp0))
	check(w.whiteout_enemy(kill) and is_equal_approx(w.frozen_chance(kill.variant, true), 0.08) and is_equal_approx(w.whiteout_cinders(), 1.5),
		"and drops with 8% Frozen and 1.5x Cinders")
	check(not w.whiteout_in("cellar_blackpine_1") and not w.whiteout_in("drift_road"), "only the wood itself: not its cellars, not the road")
	# A cleared pack stays cleared in the storm.
	var mem: Dictionary = w.memory["blackpine"]
	var own_c := 0
	for f: String in (m_c.get_meta("mix") as Dictionary):
		own_c += int(m_c.get_meta("mix")[f])
	mem.dead[m_c.name] = range(own_c)
	check(w.pack_members(w.current, m_c).is_empty(), "a pack whose own members are dead gets no storm reinforcements")
	# Elites.
	var elites0 := wc.elites
	w.put_hero(w.current.start_point())
	wc.elite_left = 0.2
	await frames(20)
	check(w.whiteout_elites.size() == 1 and wc.elites == elites0 + 1, "an elite comes when the 2-minute timer runs out")
	var elite: Enemy = w.whiteout_elites[0] if w.whiteout_elites.size() > 0 else null
	if elite:
		var d := Overworld._flat_dist(elite.global_position, w.player.global_position)
		check(elite.variant == "unique" and elite.affixes.size() == 2 and elite.aggro and elite.has_meta("whiteout") and elite.level >= 11,
			"the elite: unique strength, two affixes (%s), level %d, coming for the hero" % [",".join(elite.affixes), elite.level])
		check(d > 10.0 and d < 32.0 and elite.display_name.begins_with("Storm-Led"), "%s comes from %.0f m away" % [elite.display_name, d])
	# The storm lifts while the elite is engaged: it stays.
	wc.left = 0.01
	await frames(3)
	check(not wc.is_on() and w.whiteout_log == ["on", "off"] and not Tuning.whiteout, "the storm lifts; the look clears")
	check(elite != null and is_instance_valid(elite) and elite.alive and w.whiteout_elites.size() == 1, "the engaged elite is not deleted")
	wc.elite_left = 0.2
	await frames(20)
	check(wc.elites == elites0 + 1, "no elites while the wood is clear")
	# Zone changes: back on, leave the wood, come back.
	wc.set_phase("on")
	await frames(2)
	await w.travel_to("drift_road")
	await frames(20)
	check(not w.whiteout_active() and not Tuning.whiteout, "on Drift Road the storm's look is gone")
	check(w.whiteout_elites.is_empty() or w.whiteout_elites.all(func(e: Enemy) -> bool: return e.get_meta("zone") == "blackpine"),
		"the elite stays with its wood")
	var e_before := wc.elites
	await frames(30)
	check(wc.elites == e_before, "no elite timer outside the wood")
	await w.travel_to("blackpine")
	await frames(20)
	check(w.whiteout_active() and Tuning.whiteout and wc.elites == e_before and w.whiteout_elites.size() <= 1,
		"back in the wood: the look returns, no extra elite for the trip (%d alive)" % w.whiteout_elites.size())
	# Reload: the clock comes back where it was; no elite is owed or duplicated.
	w.put_hero(waypoint_spot(w.current.waypoint_point()))
	await frames(10)
	wc.elite_left = 50.0
	var saved_left := wc.left
	var saved_elites := wc.elites
	w.save_game()
	w.queue_free()
	await frames(3)
	w = await make_world(SAVE, true)
	wc = w.player.state.whiteout
	check(w.current.zone_id == "blackpine" and wc.is_on() and absf(wc.left - saved_left) < 0.5 and wc.elites == saved_elites and absf(wc.elite_left - 50.0) < 0.5,
		"after a reload: the storm on, %s left, the elite timer and count as saved" % WhiteoutClock.clock_text(wc.left))
	check(w.whiteout_elites.is_empty() and Tuning.whiteout, "no elite comes back from the save; the look is the storm's")
	var dead_kept: Dictionary = w.memory.get("blackpine", {})
	check(dead_kept.get("dead", {}).is_empty(), "a reload resets the area (§8), as before: packs are not stored, so nothing is paid twice")
	w.queue_free()
	await frames(3)

func _rotation() -> void:
	var w := await make_world(SAVE, false)
	w.whiteout_speed = 0.0
	var st := w.player.state
	var wc := st.whiteout
	check(w._whiteout_eligible().is_empty() and not w.whiteout_in("blackpine")
		and w.world_map.whiteout_line().contains(GameData.text("whiteout_map_no_zone") % "10:00"),
		"a hero in Saltwick has no eligible zone or undiscovered name on the map")

	w.whiteout_speed = 1.0
	w._tick_whiteout(wc.left + 1.0)
	check(not wc.is_on() and wc.left == 0.0 and w.whiteout_log.is_empty(),
		"the expired countdown waits in Saltwick without starting a storm")
	w.whiteout_speed = 0.0
	# Find the first road, but leave the other outdoor zones untouched.
	st.find_waypoint("drift_road")
	await w.travel_to("drift_road")
	w.whiteout_speed = 1.0
	w._tick_whiteout(1.0 / 60.0)
	check(wc.is_on() and wc.zone_id == "drift_road" and w.whiteout_active()
		and wc.cycles == 1 and absf(wc.left - WhiteoutClock.phase_length("on")) < 0.02,
		"with just Drift Road reached, it gets the first storm")
	check(w.world_map.whiteout_line().contains(GameData.text("zone_drift_road")),
		"the map names Drift Road during its storm")
	check(not w.whiteout_in("saltwick") and not w.whiteout_in("blackpine") and not w.whiteout_in("cellar_drift_1")
		and not w.whiteout_in("frostgate_mill") and not w.whiteout_in("ice_mine_1"),
		"the storm affects one reached outdoor zone, including neither its cellar nor other zone kinds")
	var marker: Marker3D = _markers(w)[0]
	w.put_hero(marker.global_position)
	await frames(2)
	var elite := w.spawn_whiteout_elite()
	check(elite != null and w.current.data.families.has(String(elite.def.id))
		and elite.get_meta("zone") == "drift_road",
		"a Storm-Led elite uses a family from its active zone")

	st.find_waypoint("blackpine")
	await w.travel_to("blackpine")
	check(wc.zone_id == "drift_road" and not w.whiteout_active() and not Tuning.whiteout,
		"reaching Blackpine mid-storm leaves the storm and its effects on Drift Road")
	wc.elite_left = 73.0
	w.save_game()
	w.queue_free()
	await frames(3)
	w = await make_world(SAVE, true)
	wc = w.player.state.whiteout
	check(w.current.zone_id == "blackpine" and w.whiteout_in("drift_road") and not w.whiteout_active()
		and absf(wc.elite_left - 73.0) < 0.1 and w.whiteout_elites.is_empty(),
		"reloading from a clear zone keeps the storm's remote target and elite timer")

	w._tick_whiteout(wc.left)
	check(w.world_map.whiteout_line().contains(GameData.text("zone_blackpine")),
		"the map previews newly reached Blackpine after Drift Road")
	w._tick_whiteout(wc.left)
	check(w.whiteout_in("blackpine"), "expanding eligibility advances from Drift Road to Blackpine")
	# Map exploration counts on existing saves even without a discovered waypoint.
	w.player.state.explored["falls_road"] = PackedByteArray([1])
	w._tick_whiteout(wc.left)
	check(w.world_map.whiteout_line().contains(GameData.text("zone_falls_road")),
		"during the clear phase the map names the next storm")
	w._tick_whiteout(wc.left)
	check(w.whiteout_in("falls_road") and w.hud.message_label.text.ends_with(GameData.text("zone_falls_road")),
		"the Falls Road gets the next storm and the HUD names it")
	w.player.state.find_waypoint("falls_road")
	await w.travel_to("falls_road")
	check(w.whiteout_active() and Tuning.whiteout, "entering the Falls Road applies its active storm")
	var falls_marker: Marker3D = _markers(w)[0]
	w.put_hero(falls_marker.global_position)
	await frames(2)
	var families: Array[String] = []
	for i in 12:
		wc.elites = i
		var spawned := w.spawn_whiteout_elite()
		if spawned:
			families.append(String(spawned.def.id))
	check(families.has("rime_caller") and families.all(func(id: String) -> bool: return id in w.current.data.families),
		"the Falls Road's storm can spawn a Rime-Caller elite from its local roster")

	for expected: String in ["drift_road", "blackpine"]:
		w._tick_whiteout(wc.left)
		check(not w.whiteout_active(), "the Falls Road clears when the storm lifts")
		w._tick_whiteout(wc.left)
		check(w.whiteout_in(expected), "rotation with all three reached: storm over " + expected)
	w.player.state.chapter = 2
	check(w._whiteout_eligible().is_empty(), "the Chapter I rotation stays within its chapter")
	w.queue_free()
	await frames(3)

func _forced_storm() -> void:
	var w: Overworld = load("res://scenes/main/world.tscn").instantiate()
	w.save_enabled = false
	w.load_on_start = false
	w._wo_arg_phase = "on"
	w._wo_arg_left = 1200.0
	add_child(w)
	for i in 600:
		if w.ready_done:
			break
		await frames(1)
	check(w.current.zone_id == "saltwick" and w._whiteout_eligible().is_empty()
		and w.whiteout_in("blackpine") and not w.whiteout_active(),
		"the M4a bench override targets Blackpine even when a fresh hero starts in Saltwick")
	w.player.state.find_waypoint("blackpine")
	await w.travel_to("blackpine")
	check(w.whiteout_active() and Tuning.whiteout, "the forced storm is active on arrival in Blackpine")
	w.queue_free()
	await frames(3)

func _practice() -> void:
	Tuning.whiteout = false
	var w: Overworld = load("res://scenes/main/world.tscn").instantiate()
	w.whiteout_practice = true
	w.save_path = "user://test_unused.json"
	add_child(w)
	for i in 600:
		if w.ready_done:
			break
		await frames(1)
	check(w.current.zone_id == "blackpine" and w.player.state.level == 6 and w.player.state.whiteout.is_on() and w.whiteout_active() and Tuning.whiteout
		and not w.save_enabled, "`tools/play.sh whiteout`: a level 6 hero in Blackpine Wood with the storm on, never saved")
	w.queue_free()
	await frames(3)
	Tuning.whiteout = false
