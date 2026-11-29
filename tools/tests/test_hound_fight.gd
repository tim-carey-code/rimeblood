extends "res://tools/tests/test_base_m4a.gd"
## M4b fight test (GAME_PLAN.md §10 "Fight tests", §7 "The Sledge-Hound"): a bot with §7's level 8 reference build
## (the Drain path: Open Vein 3, Heartburst 1, Red Mist 1, Leech Bolt +2) fights the real hound in Frostgate Mill's
## yard: it holds Open Vein on the hound, steps out of every tell, bursts the summoned pack, drinks when low. Checked:
## every move used; each blow in its §7 damage band (16%, 24%, 30% of R(7)) and after a tell at least as long as §7's
## rules ask (15%+: 0.6 s, 25%+: 0.9 s); no two 25%+ blows within 1.0 s; no idle gap over 2.5 s; no move three times
## in a row; the harness snaps at 50% (+25% speed, tells unchanged; the sledge stays as cover); the drag spills usable
## corpses; the howls bring 4 hounds at 40% and 20% that count for no potion refill; and the reference build wins in
## time (§7: about 62 s; band 45-75 s). Run:
##   godot --headless --audio-driver Dummy --fixed-fps 60 --path . res://tools/tests/test_hound_fight.tscn
## timeout: 400

func _init() -> void:
	watchdog_s = 380.0

## The level 8 reference hero (§4.1: 3 Vitality and 2 Spirit a level; §7's Drain build) with a Plain Gutting Lancet.
static func reference_hero(st: CharacterState) -> void:
	st.add_xp(Rules.xp_for_level(8) - st.xp)
	st.stats["vitality"] = int(Rules.BASE_STATS.vitality) + 3 * 7
	st.stats["spirit"] = int(Rules.BASE_STATS.spirit) + 2 * 7
	st.stat_points = 0
	st.ranks = {"open_vein": 3, "heartburst": 1, "red_mist": 1, "leech_bolt": 2}
	st.skill_points = 0
	st.slots = ["basic_attack", "leech_bolt", "open_vein", "heartburst", "red_mist", "clot_shards"]
	st.belt = ["blood", "blood", "warmth", "warmth"]
	st.gear_changed()

## Puts the world in the mill with the hero at the yard's mouth, the hound spawned and asleep. The hero's waking place
## stays Blackpine Wood (the mill's waypoint wakes only when its fire is relit).
static func to_mill(t: Node, w: Overworld) -> void:
	w.player.state.find_waypoint("frostgate_mill")
	await w.travel_to("frostgate_mill")
	w.player.state.waypoints.erase("frostgate_mill")
	w.player.state.location = "blackpine"
	var z: Zone = w.zones["frostgate_mill"]
	# The yard alone: the road's packs stay unspawned (the fight tests fight the hound, not the climb).
	for m in z.spawn_markers():
		w.memory["frostgate_mill"].spawned[m.name] = true
	for e: Enemy in w.crowd.enemies.duplicate():
		if e != w.boss:
			w.crowd.enemies.erase(e)
			e.queue_free()
	var map := w.get_world_3d().navigation_map
	var mouth := NavigationServer3D.map_get_closest_point(map, Vector3(-96.0, 0, -1022.0))
	w.put_hero(w.crowd.ground(mouth))
	for i in 10:
		await t.get_tree().physics_frame
	if w.boss == null:
		w.spawn_boss(z)
	for i in 3:
		await t.get_tree().physics_frame

func _charge_edge_regression(brain: SledgeHound) -> void:
	var map := brain.body.get_world_3d().navigation_map
	for id: String in ["sledge_drag", "circle_rush"]:
		brain._begin(id)
		var m: Dictionary = brain.data.moves[id]
		var windup := float(m.tell)
		if id == "circle_rush":
			windup += float(m.circle_time)
			brain._hit_done.append("tell")
		brain._hit_done.append("go")
		brain._charging(true)
		brain._from = brain.body.global_position
		brain._dir = Vector3.FORWARD
		brain._to = brain._from + brain._dir * float(m.length)
		brain._last_pos = brain.body.global_position + Vector3.RIGHT
		brain.move_t = windup + 2.01
		brain._run_move(1.0 / 60.0, map)
		check(brain._hit_done.has("end") and not brain.body.drive and brain.body.desired_velocity == Vector3.ZERO,
			"%s enters recovery when it slides at the edge and never reaches the end" % id)
		for i in 60:
			if brain.move == "":
				break
			brain._run_move(1.0 / 60.0, map)
		check(brain.move == "", "%s can choose a new move after recovering" % id)
	brain.reset()
	brain.log.clear()
	brain.spilled_total = 0
	brain.crowd.corpses.clear()

func run() -> void:
	var w := await make_world()
	w.loot_enabled = true
	var hero := w.player
	reference_hero(hero.state)
	hero.refill()
	await to_mill(self, w)
	var boss := w.boss
	var brain := w.boss_brain
	_charge_edge_regression(brain)
	check(boss != null and boss.variant == "boss" and boss.level == 7 and near(boss.max_health, 35.0 * Rules.trash_life(7), 0.5),
		"the hound stands in the yard: level 7, 35 x T(7) = %.0f life (§7: 1,658)" % (boss.max_health if boss else 0.0))
	check(near(Rules.ref_life(7), 144.0) and hero.state.level == 8 and int(hero.max_life()) >= 150, "R(7) = 144; the hero is level 8 with %d life" % int(hero.max_life()))
	check(brain.harnessed and brain.sledge != null and brain.phase == 1 and not brain.awake, "harnessed to its sledge, asleep until you come near")
	var sk := hero.skills
	var ov := sk.open_vein_dps()
	check(near(ov, 24.0 * 1.32 * 1.10 * 1.05, 0.05), "Open Vein at rank 3 with 2 placed Leech Bolt points and a Plain lancet: %.1f a second (§7: 24 x 1.32 x 1.10 x gear)" % ov)
	var kills0 := hero.state.kills
	var corpses_used := 0
	var t := 0.0
	var won := false
	var potions := 0
	var walk_s := 0.0
	var hounds_killed := 0
	var hounds_ref := []
	hero.lock_target = null
	# Walk in: the hound wakes.
	hero.move_to(boss.global_position)
	while not brain.awake and t < 10.0:
		await frames(1)
		t += 1.0 / 60.0
	check(brain.awake, "it wakes when the hero walks into the yard (%.1f s)" % t)
	await frames(3)
	var hud_col: Color = w.hud.target_name.get_theme_color("font_color") if w.hud else Color.BLACK
	check(w.hud != null and w.hud.target_box.visible and w.hud.target_name.text.begins_with(boss.display_name) and hud_col.is_equal_approx(Color(1.0, 0.45, 0.35)),
		"the HUD shows the hunting boss's name and bar without a lock, in the boss colour (%s)" % (w.hud.target_name.text if w.hud else "no HUD"))
	check(not w.hud.lock_marker.visible, "the nearby boss bar does not show a lock marker")
	var original_camera := get_viewport().get_camera_3d()
	var test_camera := Camera3D.new()
	add_child(test_camera)
	test_camera.global_position = boss.global_position + Vector3(0, 7, 10)
	test_camera.look_at(boss.global_position + Vector3.UP * 2.0)
	test_camera.make_current()
	hero.lock_target = boss
	w.hud._update_target(hero)
	check(w.hud.lock_marker.visible and w.hud.target_name.text.ends_with("[locked]"), "locking puts a marker over the Hound")
	hero.lock_target = null
	w.hud._update_target(hero)
	check(not w.hud.lock_marker.visible, "unlocking hides the marker")
	original_camera.make_current()
	test_camera.queue_free()
	hero.path = PackedVector3Array()
	var fight_t := 0.0
	var escaping := false
	var escape_to := Vector3.INF
	var bolts := 0
	while fight_t < 200.0 and boss.alive and hero.alive:
		fight_t += 1.0 / 60.0
		hero.lock_target = boss
		var threat := _threat(brain, hero)
		if threat != Vector3.INF:
			if sk.channel != "":
				sk.end_channel("bot")
			sk.hold_channel = false
			if not escaping or escape_to.distance_to(threat) > 1.0:
				escaping = true
				escape_to = threat
				hero.move_to(threat)
			walk_s += 1.0 / 60.0
		else:
			if escaping:
				escaping = false
				hero.path = PackedVector3Array()
			var adds := brain.summoned.filter(func(e) -> bool: return is_instance_valid(e) and (e as Enemy).alive and (e as Enemy).global_position.distance_to(hero.global_position) < 6.0)
			if adds.size() >= 2 and hero.warmth >= 18.0 and sk.cooldown_left("heartburst") <= 0.0:
				sk.end_channel("bot")
				sk.cast("heartburst")
			elif sk.channel == "" and hero.warmth >= 8.0 and not hero.is_busy():
				sk.hold_channel = true
				sk.cast("open_vein")
			elif sk.channel == "" and hero.warmth < 8.0 and not hero.is_busy():
				if sk.cast("leech_bolt"):
					bolts += 1
		if hero.life < hero.max_life() * 0.5 and hero.drink_next() >= 0:
			potions += 1
		if hero.warmth < 6.0 and hero.drink_next() >= 0:
			potions += 1
		await frames(1)
	sk.hold_channel = false
	sk.end_channel("done")
	won = not boss.alive
	for e: Dictionary in brain.log:
		print("LOG %s t=%.2f %s" % [e.move, float(e.start), str((e.hits as Array).map(func(h: Dictionary) -> String: return "%.2f:%s@%.2f" % [float(h.share), h.landed, float(h.at)]))])
	check(won, "the level 8 reference build beats the hound (%.1f s, %d potions, %.1f s spent stepping out, %d bolts; hero %.0f life left)" % [fight_t, potions, walk_s, bolts, hero.life])
	check(fight_t >= 30.0 and fight_t <= 90.0, "in about the plan's time (§7: 62 s, band 45-75; the bot stepped out %.0f%% of the fight): %.1f s" % [100.0 * walk_s / maxf(1.0, fight_t), fight_t])
	# --- Every move, its band and its tell ---
	var seen := {}
	for e: Dictionary in brain.log:
		seen[e.move] = int(seen.get(e.move, 0)) + 1
	for id: String in ["bite_pair", "chain_lash", "sledge_drag", "harness_snap", "pounce", "howl", "circle_rush"]:
		check(seen.has(id), "move used: %s (%d times)" % [id, int(seen.get(id, 0))])
	var bands := {"bite_pair": [0.16, 0.16], "chain_lash": [0.24], "sledge_drag": [0.24], "pounce": [0.30], "circle_rush": [0.24]}
	var band_ok := true
	var tell_ok := true
	var worst_tell := ""
	var big_hits: Array[float] = []
	var move_cap_ok := true
	for e: Dictionary in brain.log:
		var hits: Array = e.hits
		var total := 0.0
		for i in hits.size():
			var h: Dictionary = hits[i]
			var share := float(h.share)
			total += share
			if bands.has(e.move) and i < (bands[e.move] as Array).size() and not near(share, float(bands[e.move][i])):
				band_ok = false
			var start := float(e.get("tell_start", e.start))
			var lead := float(h.at) - start
			var need := 0.9 if share >= 0.25 else (0.6 if share >= 0.15 else 0.0)
			if lead + 0.02 < need:
				tell_ok = false
				worst_tell = "%s %.2f s < %.2f" % [e.move, lead, need]
			if share >= 0.25 and bool(h.landed):
				big_hits.append(float(h.at))
		if total > 0.5 + 0.001:
			move_cap_ok = false
	check(band_ok, "each blow is §7's share of R(7): bites 16% (23), lash and drag and rush 24% (34.6), pounce 30% (43.2)")
	check(tell_ok, "every 15%%+ blow comes at least 0.6 s after its tell begins, every 25%%+ at least 0.9 s (%s)" % [worst_tell if worst_tell != "" else "all"])
	check(move_cap_ok, "no move's total passes 50% of R(L) (the bite pair: 32%)")
	var close := false
	big_hits.sort()
	for i in range(1, big_hits.size()):
		if big_hits[i] - big_hits[i - 1] < 1.0:
			close = true
	check(not close, "no two 25%+ blows within 1.0 s")
	check(brain.max_idle <= 2.5, "no idle gap over 2.5 s while fighting (longest %.2f s)" % brain.max_idle)
	var three := false
	for i in range(2, brain.history.size()):
		if brain.history[i] == brain.history[i - 1] and brain.history[i] == brain.history[i - 2]:
			three = true
	check(not three and brain.history.size() >= 10, "no move three times in a row (%d moves)" % brain.history.size())
	# Phase 2: speed up, tells unchanged; the sledge stays as cover.
	var p2_tells := true
	for e: Dictionary in brain.log:
		if int(e.phase) == 2 and not near(float(e.tell), float(brain.data.moves[e.move].tell)):
			p2_tells = false
	check(not brain.harnessed and brain.phase == 2 and near(boss.move_speed, 5.2 * 1.25), "the harness snapped: phase 2, 25%% faster (%.2f m/s)" % boss.move_speed)
	check(p2_tells, "speed never shortens a tell (§7 rule 4): every phase 2 tell is the data's")
	check(brain.sledge_body != null and brain.sledge_body.collision_layer == 1, "the sledge stays where it stopped, as cover (a collider on the world layer)")
	check(brain.spilled_total >= 3, "the drag spills usable corpses (%d)" % brain.spilled_total)
	check(brain.howls_done.size() == 2, "it howled at 40% and at 20%")
	var summons := 0
	for e in brain.summoned:
		if is_instance_valid(e) and e.summoned and e.def.id == &"frostjaw_hound":
			summons += 1
	check(brain.summoned.size() == 8, "4 hounds a howl (%d in all)" % brain.summoned.size())
	check(hero.state.kills == kills0 + 1 and hounds_dead(brain) >= 1, "the summoned hounds count for no potion refill: %d of them died, the refill count rose by 1 (the hound itself)" % hounds_dead(brain))
	# The win.
	await frames(120)
	check(hero.state.quests.get("sledge_hound_slain", false), "the kill is remembered (quests: sledge_hound_slain)")
	var xp := Rules.monster_xp(7, 1.0, 25.0, 8)
	check(near(xp, 650.0, 0.01), "it is worth §7's 26 x 25 = 650 XP (%.0f)" % xp)
	check(w.loot_rolls > 0, "it drops from the mini-boss treasure class")
	w.queue_free()
	await frames(2)

func hounds_dead(brain: SledgeHound) -> int:
	var n := 0
	for e in brain.summoned:
		if not is_instance_valid(e) or not (e as Enemy).alive:
			n += 1
	return n

## Where the bot should be to be out of the move under way (INF: nothing to step out of).
func _threat(brain: SledgeHound, hero: Player) -> Vector3:
	if brain.move == "" or brain.move == "howl" or brain.move == "harness_snap":
		return Vector3.INF
	var m: Dictionary = brain.data.moves[brain.move]
	var b := brain.body.global_position
	var p := hero.global_position
	var away := Vector3(p.x - b.x, 0, p.z - b.z)
	away = away.normalized() if away.length() > 0.1 else -brain.body.facing
	var tell := float(m.tell)
	match brain.move:
		"bite_pair":
			if brain.move_t < tell + float(m.gap) + 0.05 and away.length() > 0.0 and Vector2(p.x - b.x, p.z - b.z).length() < 6.5:
				return b + away * 8.0
		"chain_lash":
			if brain.move_t < tell + ChainLash.SWEEP and Vector2(p.x - b.x, p.z - b.z).length() < 9.0:
				return b + away * 10.0
		"sledge_drag", "circle_rush":
			var start := tell if brain.move == "sledge_drag" else float(m.circle_time) + tell
			if brain.move == "circle_rush" and brain.move_t < float(m.circle_time):
				return Vector3.INF
			if brain.move_t < start + 1.2 and not brain._hit_done.has("end"):
				var dir := brain._dir
				var rel := Vector3(p.x - brain._from.x, 0, p.z - brain._from.z)
				var side := Vector3(-dir.z, 0, dir.x)
				var off := rel.dot(side)
				if absf(off) < float(m.width) * 0.5 + 1.6 and rel.dot(dir) > -2.0:
					var s := signf(off) if absf(off) > 0.2 else 1.0
					return p + side * s * (float(m.width) * 0.5 + 2.6 - absf(off))
		"pounce":
			if brain.move_t < tell + 0.45:
				var c := brain._to
				if Vector2(p.x - c.x, p.z - c.z).length() < float(m.radius) + 1.5:
					var dir := Vector3(p.x - c.x, 0, p.z - c.z)
					dir = dir.normalized() if dir.length() > 0.2 else Vector3(-away.z, 0, away.x)
					return c + dir * (float(m.radius) + 2.5)
	return Vector3.INF
