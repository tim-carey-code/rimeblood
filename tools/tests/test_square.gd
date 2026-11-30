extends "res://tools/tests/test_base_m2.gd"
## M2's look-test scene, Saltwick's fire square at night, as the owner starts it (tools/play.sh square), headless:
## it loads, spawns its 20 Hollowed by itself, every one of them and the end of the road can be reached on the
## navmesh, nobody walks off the cliff, the dressing is all there, and 900 frames of play through the real input
## actions (walk the road, Leech Bolt, Open Vein held on its slot, the basic attack, a dodge, F9 and F10 twice each)
## run without a script error. The owner's save is never read or written here. Run:
##   godot --headless --audio-driver Dummy --fixed-fps 60 --path . res://tools/tests/test_square.tscn

const L := preload("res://scripts/world/square_layout.gd")

func run() -> void:
	Tuning.hit_stop = false
	Tuning.whiteout = false
	var sq: Square = load("res://scenes/main/square.tscn").instantiate()
	sq.save_enabled = false
	sq.load_on_start = false
	add_child(sq)
	for i in 300:
		await frames(1)
		if sq.crowd.enemies.size() > 0:
			break
	var hollowed := 0
	var levels_ok := true
	for e in sq.crowd.enemies:
		if e.def.id == &"hollowed" and e.variant == "normal":
			hollowed += 1
		levels_ok = levels_ok and e.level >= 1 and e.level <= 2
	check(sq.crowd.enemies.size() == 20 and hollowed == 20 and levels_ok, "the square spawns 20 Hollowed by itself, levels 1-2 as on the strip (%d)" % sq.crowd.enemies.size())
	check(sq.night_look and sq.look != null and sq.crowd.night_look and sq.feel.night and sq.feedback.night and sq.ground.night,
		"the night look is on in the square (and nowhere else: the strip's flag is off)")
	var strip_scene: Strip = load("res://scenes/main/strip.tscn").instantiate()
	check(not strip_scene.night_look, "the M1 strip keeps M1's look")
	strip_scene.free()
	check(sq.crowd.preset == "b" and sq.loot_enabled, "the game's crowd preset (b) and drops are on, as on the strip")
	var hero := sq.player
	# --- The navmesh: every Hollowed and the end of the road from the fire ---
	var map := sq.get_world_3d().navigation_map
	var from := NavigationServer3D.map_get_closest_point(map, hero.global_position)
	var reach := 0
	for e in sq.crowd.enemies:
		var q := NavigationServer3D.map_get_closest_point(map, e.global_position)
		var path := NavigationServer3D.map_get_path(map, from, q, true)
		if path.size() > 0 and path[path.size() - 1].distance_to(q) < 0.5 and Vector2(q.x - e.global_position.x, q.z - e.global_position.z).length() < 0.5:
			reach += 1
	check(reach == 20, "all 20 Hollowed stand on the navmesh and can be reached from the fire (%d of 20)" % reach)
	var end := NavigationServer3D.map_get_closest_point(map, L.ROAD_END)
	var end_path := NavigationServer3D.map_get_path(map, from, end, true)
	var road_len := absf(L.ROAD_END.z - (-9.0))
	check(end.distance_to(L.ROAD_END) < 1.0 and end_path.size() > 0 and end_path[end_path.size() - 1].distance_to(end) < 0.5,
		"the end of the road (the overlook) can be reached from the fire")
	check(road_len >= 50.0, "the road runs %.0f m out of the square (at least 50)" % road_len)
	var walked := 0.0
	for i in range(1, end_path.size()):
		walked += end_path[i - 1].distance_to(end_path[i])
	check(walked >= 55.0, "a walk from the hero's start to the end of the road is %.0f m" % walked)
	# The backdrop cannot be reached: the nearest walkable point to the glacier is on the shelf, hundreds of metres off.
	var g := NavigationServer3D.map_get_closest_point(map, L.GLACIER_CENTRE)
	check(g.distance_to(L.GLACIER_CENTRE) > 300.0 and g.y > -1.0, "no walkable ground near the glacier (%.0f m away)" % g.distance_to(L.GLACIER_CENTRE))
	var polys := 0
	for v in sq.nav_region.navigation_mesh.get_vertices():
		if v.y < -1.0:
			polys += 1
	check(polys == 0, "the navmesh is all on the shelf (nothing below the cliff)")
	# --- Nobody walks off the cliff: push the hero at the edge with the stick for 2 s ---
	place_hero(sq, Vector3(-1.5, 0, -35), Vector3(-1, 0, 0))
	await frames(2)
	for e in sq.crowd.enemies:
		e.aggro = false
	var away := Vector3(-1, 0, 0)
	var stick := Vector2(away.dot(sq.rig.ground_right()), -away.dot(sq.rig.ground_forward()))
	hero.scripted_stick = stick.normalized()
	await frames(120)
	hero.scripted_stick = Vector2.ZERO
	var hp := Vector2(hero.global_position.x, hero.global_position.z)
	check(L.in_walk(hp) or L.edge_distance(hp, L.WALK) < 0.6, "pushed at the cliff, the hero stops at the edge (x %.1f)" % hero.global_position.x)
	# --- The dressing ---
	var d := sq.dressing
	check(d != null and d.get_node_or_null("House1") != null and L.HOUSES.size() == 5, "five houses (Kenney Fantasy Town Kit pieces, CC0)")
	check(d.windows >= 12 and d.pieces > 100, "lit windows (%d) and kit pieces (%d)" % [d.windows, d.pieces])
	check(d.pine_count >= 90, "pine groves (%d, Kenney Nature Kit, CC0)" % d.pine_count)
	check(d.flames != null and d.flames.emitting and sq.fire.get_node_or_null("FireLight") != null, "the fire burns (flames, embers, smoke, its light)")
	check(d.glacier != null and d.glacier.global_position.y <= 0.0 and d.mist != null, "the backdrop: the glacier and the valley mist below the shelf")
	# --- The hero: loaded read-only, Open Vein lent on slot 4 ---
	var st := hero.state
	check(st.rank("open_vein") == 1 and int(st.granted.get("open_vein", 0)) == 1 and st.slot_skill("skill_5") == "open_vein",
		"Open Vein is lent at level %d, on slot 4 (RT / 4)" % st.level)
	var saved := st.to_dict()
	check(not (saved.ranks as Dictionary).has("open_vein") and not saved.has("granted"), "the lent rank is not part of the saved hero")
	sq.save_enabled = true
	sq.save_path = "user://test_square_save.json"
	sq.save_game()
	check(not FileAccess.file_exists(sq.save_path), "the square never writes a save (read-only unless -- keep_save)")
	sq.save_enabled = false
	# --- 900 frames through the real input actions ---
	place_hero(sq, L.HERO_START, Vector3(0, 0, -1))
	sq.reset_area()
	await frames(5)
	hero.god = true
	var fired0 := sq.projectiles.fired
	var vein_ticks := 0
	var frames_run := 0
	var whiteout_seen := false
	var feel_seen_off := false
	hero.scripted_stick = Vector2(0.55, -0.55)      # screen up-right: out of the square along the road
	Input.action_press("skill_1")
	for i in 900:
		await frames(1)
		frames_run += 1
		if i == 150:
			Input.action_release("skill_1")
			hero.scripted_stick = Vector2.ZERO
			Input.action_press("skill_5")              # hold Open Vein on its slot
		if i > 150 and i < 300:
			vein_ticks = maxi(vein_ticks, hero.skills.channel_ticks)
		if i == 300:
			Input.action_release("skill_5")
			await press("toggle_feel")
			feel_seen_off = not Tuning.combat_feel
			await press("toggle_feel")
			await press("debug_whiteout")
			whiteout_seen = Tuning.whiteout
			hero.scripted_stick = Vector2(0.55, -0.55)
			Input.action_press("skill_1")
		if i == 450:
			await press("dodge")
		if i == 600:
			Input.action_release("skill_1")
			# A picks up a drop within reach instead of swinging (§3, by design); the kills' drops land round the hero at
			# random, so a pick-up could eat the whole press (a rare flake seen in M4c's suite runs). Clear them first.
			sq.ground.clear()
			await press("basic_attack", 20)
			Input.action_press("skill_1")
		if i == 700:
			await press("debug_whiteout")
	Input.action_release("skill_1")
	hero.scripted_stick = Vector2.ZERO
	check(frames_run == 900, "900 frames ran")
	check(sq.projectiles.fired - fired0 > 15, "Leech Bolt fired from its button (%d)" % (sq.projectiles.fired - fired0))
	check(vein_ticks >= 4, "Open Vein channelled from its button (%d ticks)" % vein_ticks)
	check(feel_seen_off and Tuning.combat_feel, "F9 turned the feel off and on")
	check(whiteout_seen and not Tuning.whiteout, "F10 turned the Whiteout on and off")
	check(hero.dodges >= 1 and hero.skills.used.get("basic_attack", 0) >= 1, "the dodge and the basic attack worked (%d dodges, %d attacks)" % [hero.dodges, hero.skills.used.get("basic_attack", 0)])
	check(sq.crowd.kills > 0 and sq.loot_rolls == sq.crowd.kills, "the hero fought (%d kills), every kill rolled the drop table" % sq.crowd.kills)
	check(sq.feedback.decals_placed > 0, "blood on the snow (%d decals)" % sq.feedback.decals_placed)
	sq.queue_free()
	await frames(2)
	if FileAccess.file_exists("user://test_square_save.json"):
		DirAccess.remove_absolute(ProjectSettings.globalize_path("user://test_square_save.json"))
