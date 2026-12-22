extends "res://tools/tests/test_base.gd"
## The M1a strip (the owner's practice road; the main scene is the Overworld), packs spawned by the scene itself, crowd
## preset b, driven
## for 900 frames through the real input actions: walk up the road, hold Leech Bolt (X / right mouse),
## press the basic attack (A), lock (R3 / middle mouse), dodge (B / Space), drink (LB / Q), open and close
## the menu (Start / Esc). The runner fails it on any script error. The owner's save is never touched. Run:
##   godot --headless --audio-driver Dummy --fixed-fps 60 --path . res://tools/tests/test_smoke.tscn

## A real input event for the action (as a button press makes), held for some frames.
func press(action: String, frames_held := 1) -> void:
	var down := InputEventAction.new()
	down.action = action
	down.pressed = true
	Input.parse_input_event(down)
	await frames(frames_held)
	var up := InputEventAction.new()
	up.action = action
	up.pressed = false
	Input.parse_input_event(up)
	await frames(1)

func run() -> void:
	check(ProjectSettings.get_setting("application/run/main_scene") == "res://scenes/main/world.tscn", "the main scene is the Overworld (world.tscn)")
	var strip: Strip = load("res://scenes/main/strip.tscn").instantiate()
	strip.save_enabled = false
	strip.load_on_start = false
	add_child(strip)
	for i in 300:
		await frames(1)
		if strip.crowd.enemies.size() > 0:
			break
	check(strip.crowd.enemies.size() == 45, "the scene spawns its packs by itself (%d)" % strip.crowd.enemies.size())
	check(strip.crowd.preset == "b", "the game's crowd preset is b (AnimationPlayer + LOD)")
	var hero := strip.player
	# The strip's navmesh: every spawned enemy and the far end can be reached from the fire.
	var map := strip.get_world_3d().navigation_map
	var from := NavigationServer3D.map_get_closest_point(map, hero.global_position)
	var reach := 0
	for e in strip.crowd.enemies:
		var q := NavigationServer3D.map_get_closest_point(map, e.global_position)
		var path := NavigationServer3D.map_get_path(map, from, q, true)
		if path.size() > 0 and path[path.size() - 1].distance_to(q) < 0.5 and Vector2(q.x - e.global_position.x, q.z - e.global_position.z).length() < 0.5:
			reach += 1
	check(reach == strip.crowd.enemies.size(), "every enemy stands on the navmesh, reachable from the fire (%d of %d)" % [reach, strip.crowd.enemies.size()])
	var end := NavigationServer3D.map_get_closest_point(map, Vector3(0, 0, -54))
	var end_path := NavigationServer3D.map_get_path(map, from, end, true)
	check(end.z < -52.0 and end_path.size() > 0 and end_path[end_path.size() - 1].distance_to(end) < 0.5, "the far end of the road can be reached from the fire")
	var hp0 := hero.life
	hero.god = true
	var frames_run := 0
	var fired0 := strip.projectiles.fired
	hero.scripted_stick = Vector2(0.55, -0.55)   # up-right on screen: along the road
	Input.action_press("skill_1")
	for i in 900:
		await frames(1)
		frames_run += 1
		if i == 200:
			await press("lock")
		if i == 300:
			await press("dodge")
		if i == 400:
			Input.action_release("skill_1")
			await press("basic_attack", 20)
			Input.action_press("skill_1")
		if i == 500:
			hero.state.take_potion(0)
			hero.state.add_potion("blood")
			await press("drink")
	Input.action_release("skill_1")
	hero.scripted_stick = Vector2.ZERO
	check(frames_run == 900, "900 frames ran")
	check(strip.projectiles.fired - fired0 > 20, "holding skill 1 (X / right mouse) fires Leech Bolts (%d)" % (strip.projectiles.fired - fired0))
	check(hero.dodges >= 1, "the dodge action rolls")
	check(hero.skills.used.get("basic_attack", 0) >= 1, "the basic attack action attacks")
	check(hero.hits_taken > 0 and strip.crowd.kills > 0, "the hero fought (%d kills, %d blows taken)" % [strip.crowd.kills, hero.hits_taken])
	check(hero.state.belt[0] == "", "the drink action drinks")
	check(strip.loot_enabled and strip.loot_rolls == strip.crowd.kills and strip.crowd.kills > 0,
		"every kill rolled the §6 drop table (%d kills, %d rolls, %d drops on the ground)" % [strip.crowd.kills, strip.loot_rolls, strip.ground.count()])
	await press("pause")
	check(strip.menu.is_open() and get_tree().paused and strip.menu.tabs.current_tab == GameMenu.TAB_INVENTORY and hero.input_locked,
		"Start / Esc opens the menu on the inventory, which pauses (owner 2026-11-30) and takes the buttons from play")
	await press("menu_next_tab")
	check(strip.menu.tabs.current_tab == GameMenu.TAB_CHARACTER and get_tree().paused, "RB / LB switch tabs; the character sheet pauses")
	# A skill button held while the menu closes (A or B close menus on a gamepad) must not fire in the game.
	Input.action_press("skill_1")
	await press("pause")
	var bolts: int = int(hero.skills.used.get("leech_bolt", 0))
	await frames(30)
	check(int(hero.skills.used.get("leech_bolt", 0)) == bolts, "a button held while the menu closes does not cast")
	Input.action_release("skill_1")
	await frames(2)
	Input.action_press("skill_1")
	await frames(30)
	Input.action_release("skill_1")
	check(int(hero.skills.used.get("leech_bolt", 0)) > bolts, "after releasing it, the button casts again")
	check(not strip.menu.is_open() and not get_tree().paused, "and closes it")
	check(hp0 > 0.0, "the hero started alive")
