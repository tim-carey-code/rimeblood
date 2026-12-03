extends "res://tools/tests/test_base_m4a.gd"
## M4a: the full stash, saves across zones, waypoints and the map (GAME_PLAN.md §3, §6 "stash", §10 saves).
## - The stash: the personal 10 x 10 tab, the material tab (Cinders, gems, Tinder, Ice Cores; up to 999 each), 3 shared
##   tabs; the character and the shared stash are separate files, each versioned, written through a temporary file,
##   keeping 3 backups; every save fixture loads and migrates (character v1, v2, v3; shared stash v1).
## - Saves: in each zone, quit and load: the hero wakes at the last waypoint touched (or the town), inventory intact.
## - Waypoints: found by touching; the travel menu on the gamepad (real joypad events) and with the mouse.
## - The map: the corner map is always there, the full map opens and closes with Tab and with View (Back) on the pad, and it shows
##   the ground walked, not the rest; explored ground is saved.
## Only user://test_* files are written, and deleted. Run:
##   godot --headless --audio-driver Dummy --fixed-fps 60 --path . res://tools/tests/test_saves_world.tscn

const SAVE := "user://test_m4a_hero.json"
const SHARED := "user://test_m4a_hero_shared.json"
const PAD := 7                        ## a private joypad device id

func _init() -> void:
	watchdog_s = 400.0

func run() -> void:
	_cleanup()
	_fixtures()
	_stash_rules()
	await _saves_per_zone()
	await _waypoint_menu()
	await _ward_look()
	await _map()
	await _stash_screen()
	_cleanup()
	check(not FileAccess.file_exists(SAVE) and not FileAccess.file_exists(SHARED), "test save files cleaned up")

func _cleanup() -> void:
	CharacterState.delete_save(SAVE)
	SharedStash.delete_save(SHARED)

# --- Fixtures and file rules ------------------------------------------------------------------------

func _fixtures() -> void:
	var v1 := CharacterState.new()
	check(v1.load_from("res://tools/tests/fixtures/save_v1.json") == "" and v1.location == "saltwick" and v1.waypoints == ["saltwick"] and v1.level == 3,
		"the M1a fixture (v1) migrates to the current version: the hero wakes in Saltwick Hold, its waypoint found")
	var v2 := CharacterState.new()
	var e2 := v2.load_from("res://tools/tests/fixtures/save_v2.json")
	check(e2 == "" and v2.location == "saltwick" and v2.waypoints == ["saltwick"] and v2.explored.is_empty() and v2.level == 5 and v2.gold == 321,
		"the M1b-M3 fixture (v2) migrates to v3 (%s): Saltwick, no map explored, level and gold kept" % e2)
	check(v2.backpack.count() == 1 and v2.stash.count() == 3 and v2.stash.items().any(func(i: Item) -> bool: return i.kind == "tinder" and i.count == 5) and v2.filter == "strict" and v2.chest_opened,
		"v2 -> v3 keeps the backpack, the personal stash (with its Tinder stack, a Cinder and a gem), the filter and the chest")
	check(v2.to_dict().save_version == CharacterState.SAVE_VERSION, "and it saves as the current version (%d)" % CharacterState.SAVE_VERSION)
	var v3 := CharacterState.new()
	check(v3.load_from("res://tools/tests/fixtures/save_v3.json") == "" and v3.location == "blackpine" and v3.waypoints.size() == 3 and (v3.explored.drift_road as PackedByteArray).size() == 5,
		"the v3 fixture loads: Blackpine Wood, 3 waypoints, explored map bits")
	# M4b: version 4 adds the quests (the Sledge-Hound slain, Frostgate Mill relit); a v3 hero has done none.
	check(not v3.quests.has("sledge_hound_slain") and not v3.quests.has("frostgate_relit") and v3.to_dict().save_version == CharacterState.SAVE_VERSION, "v3 -> v4 -> v5: no quests done, saved as the current version")
	var v4 := CharacterState.new()
	check(v4.load_from("res://tools/tests/fixtures/save_v4.json") == "" and v4.location == "frostgate_mill" and v4.waypoints.has("frostgate_mill")
		and v4.quests.get("frostgate_relit", false) and v4.quests.get("sledge_hound_slain", false) and v4.level == 8 and v4.rank("open_vein") == 3,
		"the v4 fixture (M4b) loads: wakes at Frostgate Mill, its waypoint found, the hound slain and the fire relit, level 8")
	var q4: Dictionary = v4.to_dict().quests
	check(q4.get("sledge_hound_slain", false) and q4.get("frostgate_relit", false) and q4.get("the_sledge_going_north", false), "the quests round-trip (with M4f's inferred Act 1 quests)")
	var raw := JSON.parse_string(FileAccess.get_file_as_string("res://tools/tests/fixtures/save_v3.json")) as Dictionary
	check(JSON.stringify(v3.to_dict()["explored"]) == JSON.stringify(raw.explored),
		"the explored map round-trips through the file")
	var sh := SharedStash.new()
	var es := sh.load_from("res://tools/tests/fixtures/shared_stash_v1.json")
	check(es == "" and sh.tabs[0].count() == 1 and sh.tabs[2].item_at(Vector2i(8, 8)) != null and sh.count("cinder:soot") == 999 and sh.count("tinder") == 40 and sh.count("gem:garnet_cut") == 2,
		"the shared stash fixture (v1) loads: an item in shared tab I, boots in tab III, 999 Soot, 40 Tinder, 2 Cut Garnets")
	check(SharedStash.new().from_dict({"save_version": 2, "tabs": []}) != "", "a shared stash from a later version is refused")
	var bad := CharacterState.new()
	bad.reset_new(10)
	check(bad.from_dict({"save_version": 3, "level": 2}) != "" and bad.gold == 10, "a broken v3 character is refused and changes nothing")

func _stash_rules() -> void:
	var sh := SharedStash.new()
	check(sh.tabs.size() == 3 and sh.tabs[0].width == 10 and sh.tabs[0].height == 10 and CharacterState.STASH == Vector2i(10, 10),
		"a personal 10 x 10 tab (the character's) and 3 shared 10 x 10 tabs")
	var keys := SharedStash.material_keys()
	check(keys.size() == 10 + 12 + 2 and keys.has("cinder:soot") and keys.has("gem:jet_bright") and keys.has("tinder") and keys.has("ice_core"),
		"the material tab has a slot for each of the 10 Cinders, 12 gems, Tinder and Ice Cores")
	for i in 998:
		sh.deposit(Item.make("cinder", "soot"))
	check(sh.deposit(Item.make("cinder", "soot")) and sh.count("cinder:soot") == 999, "Cinders stack to 999 in one slot")
	check(not sh.deposit(Item.make("cinder", "soot")) and sh.count("cinder:soot") == 999, "the 1,000th is refused (it stays with you)")
	check(sh.deposit(Item.make("tinder", "tinder", 20)) and sh.count("tinder") == 20 and not sh.deposit(Item.make_equip("mittens")),
		"a Tinder stack goes in whole; equipment does not go in the material tab")
	var out := sh.withdraw("tinder")
	check(out and out.kind == "tinder" and out.count == 20 and sh.count("tinder") == 0, "taking Tinder out gives one stack (up to 20)")
	var c := sh.withdraw("cinder:soot")
	check(c and c.id == "soot" and sh.count("cinder:soot") == 998 and sh.withdraw("ice_core") == null, "a Cinder comes out one at a time; an empty slot gives nothing")
	# Files: the character and the shared stash are separate.
	var st := CharacterState.new()
	st.reset_new(77)
	st.save_to(SAVE)
	sh.save_to(SHARED)
	var a := JSON.parse_string(FileAccess.get_file_as_string(SAVE)) as Dictionary
	var b := JSON.parse_string(FileAccess.get_file_as_string(SHARED)) as Dictionary
	check(SharedStash.path_for(SAVE) == SHARED and SharedStash.path_for(CharacterState.DEFAULT_PATH) == SharedStash.DEFAULT_PATH and SAVE != SHARED,
		"the shared stash has its own file next to the character's")
	check(not a.has("materials") and not a.has("tabs") and b.get("kind", "") == "shared_stash" and not b.has("level") and int(b.save_version) == 1,
		"the character file holds no shared tabs, the shared file no hero")
	for i in 4:
		sh.materials["tinder"] = i + 1
		sh.save_to(SHARED)
	check(FileAccess.file_exists(SHARED + ".bak1") and FileAccess.file_exists(SHARED + ".bak3") and not FileAccess.file_exists(SHARED + ".bak4") and not FileAccess.file_exists(SHARED + ".tmp"),
		"the shared stash keeps 3 backups and leaves no temporary file")
	var back := SharedStash.new()
	back.load_from(SHARED)
	check(back.to_dict() == sh.to_dict(), "the shared stash round-trips exactly")
	_cleanup()

# --- Saves across zones -------------------------------------------------------------------------------

## For each zone: touch its waypoint (or not), quit, load: the hero wakes at the last waypoint touched, inventory intact.
func _saves_per_zone() -> void:
	var w := await make_world(SAVE, false)
	var st := w.player.state
	st.gold = 4242
	var ring := st.new_item(Item.make_equip("ring", "magic", 3))
	st.backpack.add(ring)
	w.shared.deposit(Item.make("cinder", "peat"))
	var lancet: Item = st.equipment.main_hand
	w.save_game()
	for zid: String in ["drift_road", "blackpine", "saltwick"]:
		st.find_waypoint(zid)
		await w.travel_to(zid)
		w.put_hero(waypoint_spot(w.current.waypoint_point()))
		await frames(10)
		check(st.location == zid, "%s: touching its waypoint makes it where you wake" % zid)
		# Walk off a little, quit (the window's close saves), load.
		var off := w.current.start_point()
		w.put_hero(off + Vector3(3, 0, 3))
		w._notification(NOTIFICATION_WM_CLOSE_REQUEST)
		w.queue_free()
		await frames(3)
		w = await make_world(SAVE, true)
		st = w.player.state
		check(w.current.zone_id == zid and Overworld._flat_dist(w.player.global_position, w.current.start_point()) < 1.0,
			"%s: after quitting and loading, the hero wakes at that waypoint" % zid)
		var bp := st.backpack.items()
		check(st.gold == 4242 and bp.size() == 1 and (bp[0] as Item).id == "ring" and (bp[0] as Item).uid == ring.uid and (st.equipment.main_hand as Item).uid == lancet.uid and w.shared.count("cinder:peat") == 1,
			"%s: the inventory, gear, gold and the shared stash come back intact" % zid)
	# Quitting in a zone whose waypoint was never touched: the last one touched (the town here).
	st.waypoints = ["saltwick"]
	st.location = "saltwick"
	w.player.state.find_waypoint("drift_road")
	await w.travel_to("drift_road")
	st.location = "saltwick"          # walked there through the gate, never touched its fire
	w.save_game()
	w.queue_free()
	await frames(3)
	w = await make_world(SAVE, true)
	check(w.current.zone_id == "saltwick", "quitting on a road whose waypoint you never touched wakes you in the town")
	w.queue_free()
	await frames(3)
	# The owner's save is never touched by the world started with -- new semantics.
	var n := await make_world("", false)
	check(not n.save_enabled and n.player.state.level == 1 and n.current.zone_id == "saltwick", "a new hero without a save path never writes a file")
	n.queue_free()
	await frames(3)

# --- The waypoint menu ----------------------------------------------------------------------------------

func _joy(button: JoyButton, pressed: bool) -> void:
	var e := InputEventJoypadButton.new()
	e.device = PAD
	e.button_index = button
	e.pressed = pressed
	Input.parse_input_event(e)

func pad(button: JoyButton) -> void:
	_joy(button, true)
	await frames(2)
	_joy(button, false)
	await frames(2)

## M4a owner playtest: the waypoint was confused with the town fire.
func _ward_look() -> void:
	var w := await make_world("", false)
	for id: String in ["drift_road", "blackpine"]:
		w.player.state.find_waypoint(id)
	# Its own look in every zone: a cold blue-white
	# ward flame on a carved stone (no campfire ring, no orange), and its own map icon.
	for zid: String in ["drift_road", "saltwick", "blackpine"]:
		if w.current.zone_id != zid:
			await w.travel_to(zid)
			await frames(10)
		var d := w.current.dressing
		var lc := d.waypoint_light.light_color
		var warm_child := false
		for c in d.waypoint_fire.get_children():
			warm_child = warm_child or str(c.name).contains("campfire")
		check(lc.b > lc.r + 0.25 and d.waypoint_fire.has_node("WardStone") and not warm_child,
			"%s: the waypoint is a cold ward flame on a carved stone (light %s, no campfire)" % [zid, lc.to_html(false)])
	check(WorldMap.WARD_COLOR.b > WorldMap.WARD_COLOR.r and WorldMap.FIRE_COLOR.r > WorldMap.FIRE_COLOR.b,
		"the map draws the waypoint cold blue and the town fire warm orange")
	w.queue_free()
	await frames(3)

func _waypoint_menu() -> void:
	# Real pad buttons for the menu: put them back on a private device for this part.
	for pair: Array in [["inv_up", JOY_BUTTON_DPAD_UP], ["inv_down", JOY_BUTTON_DPAD_DOWN], ["inv_select", JOY_BUTTON_A], ["ui_cancel", JOY_BUTTON_B]]:
		var ev := InputEventJoypadButton.new()
		ev.device = PAD
		ev.button_index = pair[1]
		InputMap.action_add_event(pair[0], ev)
	var w := await make_world()
	var st := w.player.state
	var menu := w.waypoint_menu
	check(st.waypoints == ["saltwick"], "a new hero knows only the town's waypoint")
	# Found by touching: walk to Drift Road's fire.
	await w.travel_to("saltwick")
	st.find_waypoint("drift_road")
	await w.travel_to("drift_road")
	st.waypoints = ["saltwick"]
	w.put_hero(w.current.start_point() + Vector3(-6, 0, 0))
	await frames(5)
	var reached := await walk_to(w, waypoint_spot(w.current.waypoint_point()), 1.5, 10.0)
	await frames(15)
	check(reached and st.waypoints.has("drift_road") and st.location == "drift_road", "walking up to Drift Road's waypoint finds it")
	var lit := w.current.dressing.waypoint_fire.get_node("Flames") as GPUParticles3D
	check(lit.emitting and w.current.dressing.waypoint_light.visible, "its fire is lit once found")
	# Open by A at the fire (the use action), travel home on the pad.
	w.use(w.nearest_use(w.player))
	await frames(2)
	check(menu.is_open and w.player.input_locked, "A at a waypoint opens the travel menu and takes the buttons from play")
	check(menu.cursor == 1, "the cursor starts on the waypoint you stand at")
	await pad(JOY_BUTTON_DPAD_DOWN)
	check(menu.cursor == 2, "d-pad down moves the cursor")
	await pad(JOY_BUTTON_A)
	check(menu.is_open and w.current.zone_id == "drift_road", "A on a waypoint not found yet does nothing")
	await pad(JOY_BUTTON_DPAD_UP)
	await pad(JOY_BUTTON_DPAD_UP)
	check(menu.cursor == 0, "up twice: Saltwick Hold")
	await pad(JOY_BUTTON_A)
	for i in 60:
		await frames(1)
		if not w._busy and w.current.zone_id == "saltwick":
			break
	await frames(3)
	check(not menu.is_open and w.current.zone_id == "saltwick" and not w.player.input_locked and Overworld._flat_dist(w.player.global_position, w.current.start_point()) < 1.0,
		"A travels: the hero is in Saltwick Hold, by the fire, the buttons back in play")
	check(w.fade_alpha() < 0.01 and w.travels >= 1, "the fade that covered the travel is gone")
	# The mouse: open, click Drift Road's row.
	menu.open()
	await frames(2)
	menu.click(menu.row_rect(1).get_center())
	for i in 60:
		await frames(1)
		if not w._busy and w.current.zone_id == "drift_road":
			break
	check(w.current.zone_id == "drift_road" and not menu.is_open, "a click on a row travels there")
	menu.open()
	await frames(2)
	await pad(JOY_BUTTON_B)
	check(not menu.is_open and not w.player.input_locked, "B closes the menu")
	menu.open()
	await frames(2)
	menu.click(Vector2(10, 10))
	check(not menu.is_open, "a click outside closes it")
	w.queue_free()
	await frames(3)

# --- The map -------------------------------------------------------------------------------------------

func _map() -> void:
	var w := await make_world(SAVE, false)
	var m := w.world_map
	var st := w.player.state
	st.find_waypoint("drift_road")
	await w.travel_to("drift_road")
	await frames(20)
	var here := w.player.global_position
	var far := w.current.layout.arrival("drift_bridge")
	check(m.shows("drift_road", here) and not m.shows("drift_road", Vector3(far.x, 0, far.y)), "the map shows the ground round the hero and not the far end of the road")
	var share0 := m.explored_share("drift_road")
	var goal := here + Vector3(-2, 0, -60)
	await walk_to(w, goal, 2.0, 20.0)
	await frames(20)
	var share1 := m.explored_share("drift_road")
	check(share1 > share0 and m.shows("drift_road", w.player.global_position) and m.shows("drift_road", here),
		"walking explores more of it (%.0f%% -> %.0f%%), and what was seen stays shown" % [share0 * 100.0, share1 * 100.0])
	check(m._mini.visible and not m.full, "the corner map is always shown")
	check(m._mini.clip_contents and m._mini_content.get_parent() == m._mini
			and m._mini.size == WorldMap.MINI, "the scrolling corner map content is clipped at the frame")
	check(m._mini_overlay.visible and m._mini_overlay.get_parent() == m
			and m._mini_overlay.get_rect() == m._mini.get_rect(), "the frame and hint align with the minimap without clipping the hint")
	await press("map", 2)
	check(m.full and m._full.visible and not m._mini.visible and not m._mini_overlay.visible and w.player.input_locked, "Tab opens the full map (play waits)")
	await press("map", 2)
	check(not m.full and not w.player.input_locked, "Tab closes it")
	# The pad (M4a owner playtest: the map would not open on his Xbox pad). The shipped binding, read back from
	# project.godot (tools/setup_input.gd wrote it; test_base stripped it), on the real button, through the normal input
	# path: one InputEventJoypadButton, never the action name.
	var shipped: Array = []
	for e: InputEvent in (ProjectSettings.get_setting("input/map") as Dictionary).events:
		if e is InputEventJoypadButton:
			shipped.append((e as InputEventJoypadButton).button_index)
			InputMap.action_add_event("map", e)
	check(shipped == [JOY_BUTTON_BACK], "the map is bound to View / Back on the pad in project.godot (%s)" % str(shipped))
	var cancel := InputEventJoypadButton.new()
	cancel.button_index = JOY_BUTTON_B
	InputMap.action_add_event("ui_cancel", cancel)
	_joy(JOY_BUTTON_A, true)            # any pad press: the hero switches to pad mode, as when the owner picks up the pad
	await frames(2)
	_joy(JOY_BUTTON_A, false)
	await frames(2)
	check(w.player.device == Player.Device.PAD and m.hint() == "Back: map", "the corner map's hint shows the pad button (%s)" % m.hint())
	var labels_before := st.labels
	for where: String in ["drift_road", "saltwick", "cellar"]:
		if where == "cellar":
			await w.travel_to("drift_road")
			check(await w.enter_cellar("cellar_drift_1"), "into a cellar")
			await frames(40)
		elif w.current.zone_id != where:
			await w.travel_to(where)
			await frames(20)
		await pad(JOY_BUTTON_BACK)
		check(m.full and m._full.visible and w.player.input_locked, "View opens the full map in %s" % w.current.zone_id)
		await pad(JOY_BUTTON_BACK)
		check(not m.full and not w.player.input_locked, "View closes it in %s" % w.current.zone_id)
	await pad(JOY_BUTTON_BACK)
	await pad(JOY_BUTTON_B)
	check(not m.full and not w.player.input_locked, "B closes it")
	check(st.labels == labels_before, "View no longer toggles the item labels (Options and L do)")
	if w.in_cellar():
		await w.leave_cellar()
		await frames(40)
	# The explored ground is saved.
	w.save_game()
	var back := CharacterState.new()
	back.load_from(SAVE)
	w.queue_free()
	await frames(3)
	var w2 := await make_world(SAVE, true)
	await frames(3)
	check(back.explored.has("drift_road") and w2.world_map.explored_share("drift_road") >= share1 - 0.001, "the explored map is saved with the hero and comes back")
	w2.queue_free()
	await frames(3)
	_cleanup()

# --- The stash screen -----------------------------------------------------------------------------------

func _stash_screen() -> void:
	var w := await make_world(SAVE, false)
	var st := w.player.state
	var view: InventoryView = w.menu.inventory
	w.put_hero(w.current.place("Stash").global_position + Vector3(0, 0, 1.5))
	await frames(3)
	var u := w.nearest_use(w.player)
	check(u.get("kind", "") == "stash", "the stash stands in Saltwick's market (A next to it uses it)")
	var peat := st.new_item(Item.make("cinder", "peat"))
	st.backpack.add(peat)
	var t := st.new_item(Item.make("tinder", "tinder", 6))
	st.backpack.add(t)
	var boots := st.new_item(Item.make_equip("fur_boots"))
	st.backpack.add(boots)
	w.use(u)
	await frames(3)
	check(w.menu.is_open() and view.side == "stash" and view.sides == ["stash", "materials", "shared_1", "shared_2", "shared_3", "pot"],
		"the stash opens on the personal tab, with the material tab and 3 shared tabs beside it")
	view.cycle_side(1)
	check(view.side == "materials", "the next panel is the material tab")
	view.set_cursor("pack", st.backpack.pos_of(peat))
	view.quick()
	view.set_cursor("pack", st.backpack.pos_of(t))
	view.quick()
	check(w.shared.count("cinder:peat") == 1 and w.shared.count("tinder") == 6 and not st.backpack.has(peat) and not st.backpack.has(t), "X moves a Cinder and a Tinder stack into the material tab")
	view.set_cursor("pack", st.backpack.pos_of(boots))
	view.quick()
	check(st.backpack.has(boots) and view.last_message == GameData.text("msg_not_material"), "boots are refused there, with a message")
	view.set_cursor("side", Vector2i(1, 0))
	view.quick()
	check(w.shared.count("cinder:peat") == 0 and st.backpack.items().any(func(i: Item) -> bool: return i.id == "peat"), "X on a material's slot takes one out to the backpack")
	view.cycle_side(1)
	check(view.side == "shared_1", "then the first shared tab")
	view.set_cursor("pack", st.backpack.pos_of(boots))
	view.quick()
	check(w.shared.tabs[0].has(boots), "X puts the boots in shared tab I")
	w.menu.close()
	w.save_game()
	var raw := JSON.parse_string(FileAccess.get_file_as_string(SHARED)) as Dictionary
	check((raw.tabs as Array)[0].size() == 1 and int(raw.materials.tinder) == 6, "the shared file holds them")
	w.queue_free()
	await frames(3)
	# A second hero shares them.
	var other := CharacterState.new()
	other.reset_new(0)
	other.save_to(SAVE)
	var w2 := await make_world(SAVE, true)
	check(w2.shared.tabs[0].count() == 1 and w2.shared.count("tinder") == 6 and w2.player.state.level == 1, "another hero sees the same shared tabs and materials")
	w2.queue_free()
	await frames(3)
