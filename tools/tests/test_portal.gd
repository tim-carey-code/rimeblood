extends "res://tools/tests/test_base_m4a.gd"
## The town portal (owner 2026-11-30, Diablo IV's: free, unlimited): hold d-pad up 2 s (real joypad events on the tests'
## private pad) and a portal opens and takes you to the last town; the town's portal brings you back to the exact spot and
## both close; a new portal replaces the old; moving, a hit or letting go cancels the channel; refused in town,
## inside a boss's room while it lives (allowed in the rest of its zone and in cellars, whose return goes back down) and in the
## boss practice starts; the open portal survives a save and reload. Uses only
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
	check(w.portal_tips == 0 and not st.tips_seen.has("town_portal"), "in town the portal tip has not shown")
	await w.travel_to("drift_road")
	await settle()
	var spot := await quiet_spot(12.0)
	w.hud._msg_t = 0.0                # (the zone's name and the waypoint's hint hold the line first)
	await frames(3)
	check(w.portal_tips == 1 and w.hud.message_label.text == GameData.text("tip_town_portal") % "D-up",
		"out of town, a new hero is told how to open a portal (owner playtest 2026-12-01): %s" % w.hud.message_label.text)
	var full := Item.make_equip("gutting_lancet", "plain", 1)   # the main hand is worn: not auto-equipped
	while st.backpack.add(Item.make_equip("wool_hood", "plain", 1)):
		pass
	var heap := w.ground.drop(full, 0, w.player.global_position)
	w.hud._msg_t = 0.0
	check(not w.pick_up(heap) and w.hud.message_label.text == GameData.text("msg_no_room_portal") % "D-up",
		"a full backpack out of town names the portal: %s" % w.hud.message_label.text)
	w.ground.clear()
	for it: Item in st.backpack.items():
		if it.id == "wool_hood":
			st.backpack.remove(it)
	await hold_portal(30, false)
	check(w.portal.channelling() and w.portal.channel_t > 0.3, "holding d-pad up channels (%.2f s)" % w.portal.channel_t)
	await frames(110)
	button(JOY_BUTTON_DPAD_UP, false)
	await settle()
	check(w.portal.is_open() and str(st.portal.zone) == "drift_road" and str(st.portal.town) == "saltwick", "after 2 s a portal opens on the Drift Road to Saltwick (%s)" % str(st.portal))
	check(st.tips_seen.has("town_portal"), "opening one marks the tip learned")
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
	# Allowed in a cellar: the way back puts you in the cellar again, at the exact spot (owner 2026-11-30).
	st.portal = {}
	w.portal.sync_all()
	st.find_waypoint("drift_road")
	await w.travel_to("drift_road")
	await settle()
	var door_at := w.current.place("Door_cellar_drift_1").global_position
	w.put_hero(nav(door_at))
	await w.enter_cellar("cellar_drift_1")
	await settle()
	check(w.in_cellar() and w.portal.refusal() == "", "(setup) down the Drift Road's first cellar: the portal is allowed")
	var cspot := await _cellar_spot()
	await hold_portal(130)
	await settle()
	check(w.current.zone_id == "saltwick" and str(st.portal.zone) == "cellar_drift_1" and st.portal.has("door"), "from the cellar the portal goes to Saltwick (%s)" % str(st.portal))
	w.put_hero(nav(w.current.place("Portal").global_position + Vector3(1.0, 0, 0)))
	await frames(3)
	button(JOY_BUTTON_A, true)
	await frames(2)
	button(JOY_BUTTON_A, false)
	await settle()
	var cd := Overworld._xz(w.player.global_position).distance_to(Overworld._xz(cspot))
	check(w.in_cellar() and w.current.zone_id == "cellar_drift_1" and cd < 0.2 and not w.portal.is_open(), "the town's portal brings you back down into the cellar, to the exact spot (%.2f m)" % cd)
	await w.leave_cellar()
	await settle()
	check(w.current.zone_id == "drift_road" and Overworld._xz(w.player.global_position).distance_to(Overworld._xz(door_at)) < 1.0, "and its stair still leads up to its door on the road")
	# A boss zone: refused only inside the boss's room while it lives.
	st.find_waypoint("frostgate_mill")
	await w.travel_to("frostgate_mill")
	await settle()
	w.put_hero(nav(w.respawn_point()))      # the foot of the mill's climb (the mill is not relit)
	await frames(3)
	var boss := w.current.place("Boss")
	var lsh := TownPortal.room("sledge_hound")
	check(not w.boss_slain() and Overworld._xz(w.player.global_position).distance_to(Overworld._xz(boss.global_position)) > lsh and w.portal.refusal() == "",
		"at Frostgate Mill, on the climb outside the hound's yard, the portal is allowed while it lives (refusal '%s')" % w.portal.refusal())
	w.put_hero(nav(boss.global_position + Vector3(6, 0, 0)))
	await frames(3)
	await hold_portal(10)
	check(w.portal.last_refusal == "msg_portal_boss" and not w.portal.channelling(), "inside the yard (its %.0f m room) it is refused" % lsh)
	st.quests["sledge_hound_slain"] = true
	check(w.portal.refusal() == "", "once the hound is dead the yard is fine")
	st.quests["frostgate_relit"] = true
	check(w.portal.refusal() == "msg_portal_in_town", "once the mill is relit it is a town (refused there; portals lead to it)")
	w.hound_fight = true
	check(w.portal.refusal() == "msg_portal_practice", "the boss practice starts refuse it")
	w.hound_fight = false
	var gz := Zone.new()
	gz.data = {"kind": "arena", "boss": "skarrow"}
	check(w.portal.in_boss_room(gz, Vector3.ZERO), "the Gnawing Hall (an arena) is all boss room while Skarrow lives")
	gz.free()
	check(SoundBank.SLOTS.has("portal_open") and SoundBank.SLOTS.has("portal_travel") and SoundBank.SLOTS.has("portal_close")
		and not SoundBank.takes("portal_travel").is_empty(), "the portal's sounds are slots (placeholders)")
	w.queue_free()
	await frames(3)
	CharacterState.delete_save(SAVE)
	SharedStash.delete_save(SharedStash.path_for(SAVE))

## A quiet spot a few metres from the cellar's stair, on its navmesh.
func _cellar_spot() -> Vector3:
	var p := nav(w.current.start_point() + Vector3(3.0, 0, 3.0))
	w.put_hero(p)
	w.crowd.clear_hostiles()
	await frames(3)
	return w.player.global_position
