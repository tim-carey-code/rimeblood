extends "res://tools/tests/test_base_m4a.gd"
## The town portal (owner 2026-11-30, Diablo IV's: free, unlimited): hold d-pad up 2 s (real joypad events on the tests'
## private pad) and a portal opens and takes you to the last town; the town's portal brings you back to the exact spot and
## both close; a new portal replaces the old; moving, a hit or letting go cancels the channel; refused in town, in a
## cellar, where a boss lives and in the boss practice starts; the open portal survives a save and reload. Uses only
## user://test_* saves. Run:
##   godot --headless --audio-driver Dummy --fixed-fps 60 --path . res://tools/tests/test_portal.tscn
## timeout: 240

const SAVE := "user://test_portal_save.json"
const DEVICE := 7

var w: Overworld

func _init() -> void:
	watchdog_s = 230.0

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

func button(index: JoyButton, pressed: bool) -> void:
	var b := InputEventJoypadButton.new()
	b.button_index = index
	b.pressed = pressed
	b.pressure = 1.0 if pressed else 0.0
	b.device = DEVICE
	Input.parse_input_event(b)

## Holds d-pad up for `n` frames (the release only if `release`).
func hold_portal(n: int, release := true) -> void:
	button(JOY_BUTTON_DPAD_UP, true)
	await frames(n)
	if release:
		button(JOY_BUTTON_DPAD_UP, false)
		await frames(2)

func settle() -> void:
	for i in 600:
		if not w._busy:
			break
		await frames(1)
	await frames(5)

func nav(p: Vector3) -> Vector3:
	return NavigationServer3D.map_get_closest_point(w.get_world_3d().navigation_map, p)

## Puts the hero at a quiet spot `ahead` metres along the zone from its start, with no hostiles about.
func quiet_spot(ahead: float) -> Vector3:
	var z := w.current
	var p := nav(z.start_point() + Vector3(ahead, 0, -ahead))
	w.put_hero(p)
	w.crowd.clear_hostiles()
	await frames(3)
	return w.player.global_position

func run() -> void:
	CharacterState.delete_save(SAVE)
	SharedStash.delete_save(SharedStash.path_for(SAVE))
	bind_test_pad()
	w = await make_world(SAVE)
	var st := w.player.state
	w.player.device = Player.Device.PAD
	check(Bindings.label("town_portal", true) == "D-up" and Bindings.label("town_portal", false) == "T", "the portal is d-pad up on a gamepad and T on the keyboard")
	check(w.world_map.hint().contains(GameData.text("portal_hint") % "D-up"), "the corner map's hint names it: %s" % w.world_map.hint())
	# Refused in town.
	await hold_portal(10)
	check(not w.portal.channelling() and w.portal.last_refusal == "msg_portal_in_town" and not w.portal.is_open(), "in Saltwick the portal is refused (already in town)")
	# Out on the Drift Road: hold 2 s, the portal opens and takes you to town.
	st.find_waypoint("drift_road")
	await w.travel_to("drift_road")
	await settle()
	var spot := await quiet_spot(12.0)
	await hold_portal(30, false)
	check(w.portal.channelling() and w.portal.channel_t > 0.3, "holding d-pad up channels (%.2f s)" % w.portal.channel_t)
	await frames(110)
	button(JOY_BUTTON_DPAD_UP, false)
	await settle()
	check(w.portal.is_open() and str(st.portal.zone) == "drift_road" and str(st.portal.town) == "saltwick", "after 2 s a portal opens on the Drift Road to Saltwick (%s)" % str(st.portal))
	var gate: Vector2 = w.current.layout.edges[0].at
	check(Overworld._xz(w.player.global_position).distance_to(gate) > 15.0, "he arrives well inside the town, not at its gate (%.1f m from it)" % Overworld._xz(w.player.global_position).distance_to(gate))
	check(w.current.zone_id == "saltwick" and w.current.place("Portal") != null and str(w.current.place("Portal").get_meta("kind")) == "portal_town",
		"and the hero is in Saltwick beside its portal (zone %s)" % w.current.zone_id)
	# Save and reload with the portal open.
	w.save_game()
	w.queue_free()
	await frames(5)
	w = await make_world(SAVE, true)
	st = w.player.state
	w.player.device = Player.Device.PAD
	check(w.portal.is_open() and str(st.portal.zone) == "drift_road" and w.current.zone_id == "saltwick" and w.current.place("Portal") != null,
		"a save and reload keeps the portal open (the town's portal stands in Saltwick)")
	# Back through it with A: the exact spot, and both close.
	var tp := w.current.place("Portal")
	w.put_hero(nav(tp.global_position + Vector3(1.0, 0, 0)))
	await frames(3)
	button(JOY_BUTTON_A, true)
	await frames(2)
	button(JOY_BUTTON_A, false)
	await settle()
	var d := Overworld._xz(w.player.global_position).distance_to(Overworld._xz(spot))
	check(w.current.zone_id == "drift_road" and d < 0.2, "A at the town's portal returns to the exact spot on the Drift Road (%.2f m)" % d)
	check(not w.portal.is_open() and w.current.place("Portal") == null, "and both portals close")
	# Cancels: letting go, moving, a hit.
	var c0 := w.portal.cancels
	await quiet_spot(14.0)
	await hold_portal(40)
	check(not w.portal.channelling() and w.portal.cancels == c0 + 1 and not w.portal.is_open(), "letting go before 2 s cancels")
	await hold_portal(30, false)
	var stick := InputEventJoypadMotion.new()
	stick.axis = JOY_AXIS_LEFT_X
	stick.axis_value = 1.0
	stick.device = DEVICE
	Input.parse_input_event(stick)
	await frames(30)
	stick = stick.duplicate()
	stick.axis_value = 0.0
	Input.parse_input_event(stick)
	button(JOY_BUTTON_DPAD_UP, false)
	await frames(3)
	check(w.portal.cancels == c0 + 2 and not w.portal.is_open(), "moving (the left stick) cancels")
	await frames(3)
	await hold_portal(30, false)
	w.player.take_blow(null, 4.0, false)
	await frames(3)
	button(JOY_BUTTON_DPAD_UP, false)
	await frames(3)
	check(w.portal.cancels == c0 + 3 and not w.portal.is_open(), "a hit cancels")
	# A new portal replaces the old one.
	var a := await quiet_spot(10.0)
	await hold_portal(130)
	await settle()
	st.find_waypoint("drift_road")
	await w.travel_to("drift_road")
	await settle()
	check(w.current.place("Portal") != null and str(w.current.place("Portal").get_meta("kind")) == "portal", "the field portal still stands where it was opened")
	var b := await quiet_spot(16.0)
	await hold_portal(130)
	await settle()
	check(w.portal.is_open() and Vector3(float(st.portal.pos[0]), float(st.portal.pos[1]), float(st.portal.pos[2])).distance_to(b) < 0.3
		and b.distance_to(a) > 2.0, "a new portal replaces the old (it now stands at the new spot)")
	# Refused in a cellar, where a boss lives and in practice.
	st.portal = {}
	w.portal.sync_all()
	st.find_waypoint("frostgate_mill")
	await w.travel_to("frostgate_mill")
	await settle()
	await hold_portal(10)
	check(not w.boss_slain() and w.portal.last_refusal == "msg_portal_boss" and not w.portal.channelling(), "at Frostgate Mill with the Sledge-Hound alive the portal is refused")
	st.quests["sledge_hound_slain"] = true
	st.quests["frostgate_relit"] = true
	check(w.portal.refusal() == "msg_portal_in_town", "once the mill is relit it is a town (refused there; portals lead to it)")
	w.hound_fight = true
	check(w.portal.refusal() == "msg_portal_practice", "the boss practice starts refuse it")
	w.hound_fight = false
	var gz := Zone.new()
	gz.data = {"kind": "arena", "boss": "skarrow"}
	var real := w.current
	w.current = gz
	check(w.portal.refusal() == "msg_portal_boss", "the Gnawing Hall refuses it while Skarrow lives")
	w.current = real
	gz.free()
	w.queue_free()
	await frames(3)
	CharacterState.delete_save(SAVE)
	SharedStash.delete_save(SharedStash.path_for(SAVE))
