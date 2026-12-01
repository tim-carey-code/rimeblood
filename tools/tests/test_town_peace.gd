extends "res://tools/tests/test_base_m4a.gd"
## No attacks or skills in towns (owner decision 2026-11-30, Diablo II's towns), by real pad events on the tests' private
## pad: in Saltwick A (away from people) and every skill button do nothing but a quiet, rate-limited "Not in town"; dodging
## and drinking still work, and Thralls follow without fighting; out on the Drift Road everything works again; a relit
## Frostgate Mill is a town too. Uses only user://test_* saves. Run:
##   godot --headless --audio-driver Dummy --fixed-fps 60 --path . res://tools/tests/test_town_peace.tscn

const DEVICE := 7
var said: Array[String] = []

func bind_test_pad() -> void:
	for prop in ProjectSettings.get_property_list():
		var pname: String = prop.name
		if not pname.begins_with("input/"):
			continue
		var action := pname.trim_prefix("input/")
		if not InputMap.has_action(action):
			continue
		for e: InputEvent in ProjectSettings.get_setting(pname).events:
			if e is InputEventJoypadButton or e is InputEventJoypadMotion:
				var c := e.duplicate() as InputEvent
				c.device = DEVICE
				InputMap.action_add_event(action, c)

func pad_press(index: JoyButton, n := 6) -> void:
	for pressed in [true, false]:
		var b := InputEventJoypadButton.new()
		b.button_index = index
		b.pressed = pressed
		b.pressure = 1.0 if pressed else 0.0
		b.device = DEVICE
		Input.parse_input_event(b)
		await frames(n)

func casts(hero: Player) -> int:
	var n := 0
	for k: String in hero.skills.used:
		n += int(hero.skills.used[k])
	return n

func run() -> void:
	bind_test_pad()
	var w := await make_world()
	var hero := w.player
	hero.device = Player.Device.PAD
	hero.message.connect(func(t: String) -> void: said.append(t))
	var st := hero.state
	st.add_xp(Rules.xp_for_level(6) - st.xp)
	st.ranks = {"red_mist": 1, "raise_thrall": 1, "leech_bolt": 1}
	st.belt = ["blood", "blood", "warmth", "warmth"]
	st.gear_changed()
	hero.refill()
	# Away from the people, so A is not "talk".
	w.put_hero(w.crowd.ground(NavigationServer3D.map_get_closest_point(w.get_world_3d().navigation_map, w.current.start_point() + Vector3(-6, 0, 6))))
	await frames(5)
	check(w.current.zone_id == "saltwick" and hero.in_town, "Saltwick Hold is a town")
	var c0 := casts(hero)
	for b: JoyButton in [JOY_BUTTON_A, JOY_BUTTON_X, JOY_BUTTON_Y, JOY_BUTTON_RIGHT_SHOULDER]:
		await pad_press(b)
	check(casts(hero) == c0 and hero.skills.last_fail == "town", "in town A, X, Y and RB attack and cast nothing (%s)" % hero.skills.last_fail)
	check(said.count(GameData.text("msg_not_in_town")) == 1, "a quiet 'Not in town', once for the burst (%d)" % said.count(GameData.text("msg_not_in_town")))
	var d0 := hero.dodges
	await pad_press(JOY_BUTTON_B, 30)
	check(hero.dodges == d0 + 1, "dodging still works")
	hero.life = hero.max_life() * 0.5
	var belt0 := st.belt.count("")
	await pad_press(JOY_BUTTON_LEFT_SHOULDER, 10)
	check(st.belt.count("") == belt0 + 1, "drinking still works")
	var thrall := w.crowd.spawn_enemy(load("res://data/enemies/hollowed.tres"), hero.global_position + Vector3(2, 0, 0), {"level": 1, "aggro": false})
	thrall.team = Enemy.Team.ALLY
	check(w.crowd.pick_foe_for_ally(thrall) == null, "a Thrall in town picks no foe (it follows)")
	w.crowd.enemies.erase(thrall)
	thrall.queue_free()
	# A monster that followed him in gives up and walks home (he cannot fight back here).
	var hits0 := hero.hits_taken
	var chaser := w.crowd.spawn_enemy(load("res://data/enemies/hollowed.tres"), hero.global_position + Vector3(2, 0, 0), {"level": 1, "aggro": true})
	await frames(90)
	check(not chaser.aggro and hero.hits_taken == hits0, "a monster that follows him into town gives up, landing no blow (aggro %s, blows %d)" % [chaser.aggro, hero.hits_taken - hits0])
	w.crowd.enemies.erase(chaser)
	chaser.queue_free()
	# Out on the Drift Road: everything works.
	st.find_waypoint("drift_road")
	await w.travel_to("drift_road")
	for i in 20:
		await frames(1)
	w.crowd.clear_hostiles()
	hero.refill()
	check(not hero.in_town, "the Drift Road is not a town")
	var c1 := casts(hero)
	await pad_press(JOY_BUTTON_X, 20)
	check(casts(hero) > c1, "out of town X casts Leech Bolt again")
	# A relit Frostgate Mill is a town.
	st.quests["sledge_hound_slain"] = true
	st.quests["frostgate_relit"] = true
	st.find_waypoint("frostgate_mill")
	await w.travel_to("frostgate_mill")
	for i in 20:
		await frames(1)
	check(hero.in_town, "a relit Frostgate Mill yard is peaceful")
	# The mill climb belongs to the same zone as the yard. Leaving it must restore
	# combat and monster aggro even though there is no zone transition.
	var mill_yard := hero.global_position
	var climb := w.crowd.ground(NavigationServer3D.map_get_closest_point(w.get_world_3d().navigation_map, Vector3(-110, 0, -972)))
	w.put_hero(climb)
	await frames(10)
	check(w.current.zone_id == "frostgate_mill" and not hero.in_town, "leaving the mill yard restores combat on its climb")
	check(w.portal.refusal() == "", "a town portal is allowed on the hostile mill climb")
	w.crowd.clear_hostiles()
	hero.refill()
	var c2 := casts(hero)
	await pad_press(JOY_BUTTON_X, 20)
	check(casts(hero) > c2, "Leech Bolt casts on the mill climb")
	var climb_foe := w.crowd.spawn_enemy(load("res://data/enemies/hollowed.tres"), hero.global_position + Vector3(2, 0, 0), {"level": 7, "aggro": false})
	await frames(30)
	check(climb_foe.aggro, "a monster notices the hero on the mill climb")
	w.crowd.enemies.erase(climb_foe)
	climb_foe.queue_free()
	w.put_hero(mill_yard)
	await frames(10)
	check(hero.in_town and w.portal.refusal() == "msg_portal_in_town", "returning to the mill yard restores town peace")
	w.queue_free()
	await frames(3)
