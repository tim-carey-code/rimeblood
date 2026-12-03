extends "res://tools/tests/test_base_m4a.gd"
## M4f leftovers (QUESTS_PLAN §7, slice Q-5): the Journal tab, the map marker and the ember rune over people's heads.
## - The rune: UiSkin's ember_rune slot (a placeholder drawn in code), over Tova for a new hero (the road first) and over nobody
##   else; it goes when her talk is done and moves to Brannoc when The Quay Pot waits.
## - The map marker: the tracked step's place in this zone (Tova, Brannoc), nothing for a step done in a screen (the pot), the
##   way out towards another zone (Saltwick's gate for Drift Road's sledges), drawn on the corner map (on its rim when
##   far) and on the full map; the walk between zones through edges and stairs (next_zone).
## - The Journal: J opens it (and closes it), the running quests with the step reached (never the steps ahead), A pins a
##   quest (the tracker and the marker follow) and unpins it, the done quests under a fold, the Recipes page (LT / RT, or
##   a click on its name) and the Lore page; the pin is saved with the hero.
## Writes nothing. Run:
##   godot --headless --audio-driver Dummy --fixed-fps 60 --path . res://tools/tests/test_journal.tscn

var w: Overworld
var st: CharacterState
const DEVICE := 7
const BUTTONS := {"A": JOY_BUTTON_A, "B": JOY_BUTTON_B, "RB": JOY_BUTTON_RIGHT_SHOULDER, "down": JOY_BUTTON_DPAD_DOWN, "up": JOY_BUTTON_DPAD_UP}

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

func pad(name: String) -> void:
	for down: bool in [true, false]:
		var b := InputEventJoypadButton.new()
		b.button_index = BUTTONS[name]
		b.pressed = down
		b.pressure = 1.0 if down else 0.0
		b.device = DEVICE
		Input.parse_input_event(b)
		await frames(2)

func key_action(action: String) -> void:
	var e := InputEventAction.new()
	e.action = action
	e.pressed = true
	Input.parse_input_event(e)
	await frames(2)
	e = InputEventAction.new()
	e.action = action
	e.pressed = false
	Input.parse_input_event(e)
	await frames(2)

func rune(kind: String) -> bool:
	var r := (w.npcs[kind] as Node3D).get_node_or_null("QuestRune") as Sprite3D
	return r != null and r.visible

func run() -> void:
	bind_test_pad()
	w = await make_world()
	st = w.player.state
	var j: JournalView = w.menu.journal
	# --- The ember rune ---
	var img := UiSkin.placeholder("ember_rune")
	check(img.get_size() == Vector2i(64, 96) and img.get_pixel(32, 48).a > 0.9 and img.get_pixel(1, 1).a < 0.05,
		"the ember rune: a 64 x 96 slot, solid on its stave, clear at its corners (a PNG in assets/ui/ replaces it)")
	check(rune("tova") and not rune("brannoc") and not rune("hessa"), "a new hero: the ember rune over Tova only (the road first)")
	var sign := (w.npcs.tova as Node3D).get_node("Sign") as Label3D
	check(sign.text == GameData.text("npc_tova"), "her name stays plain under the rune (no glyph in the text)")
	# --- The map marker: her place, here ---
	await frames(2)
	var m := w.quest_marker()
	var tp := w.current.place("Tova").global_position
	var bp := w.current.place("Brannoc").global_position
	check(not m.is_empty() and m.here and m.quest == "the_relief_sledge" and (m.pos as Vector3).distance_to(tp) < 0.1, "the map marker: Tova, in Saltwick")
	check(not w.world_map.last_mark.is_empty() and w.world_map.last_mark.quest == "the_relief_sledge", "the corner map draws it")
	w.world_map.set_full(true)
	await frames(2)
	check(w.world_map.last_mark.get("here", false) and not w.world_map.last_mark.on_rim, "the full map draws it, on the map")
	w.world_map.set_full(false)
	await frames(2)
	# --- Her job taken: the way out towards another zone, and her rune goes ---
	w.quest_event("talk", ["tova"])
	await frames(2)
	m = w.quest_marker()
	var gate: Vector3 = Vector3.INF
	for e in w.current.edge_markers():
		if str(e.get_meta("to")) == "drift_road":
			gate = e.global_position
	check(not m.is_empty() and not m.here and (m.pos as Vector3).distance_to(gate) < 0.1, "Drift Road's sledges, from Saltwick: the marker on the gate (the way on)")
	check(not rune("tova"), "the rune over Tova goes once nothing waits")
	await frames(2)
	check(w.world_map.last_mark.get("on_rim", false) or Rect2(Vector2.ZERO, WorldMap.MINI).has_point(w.world_map.last_mark.get("screen", Vector2(-1, -1))),
		"the corner map draws it (on its rim when it is far)")
	var hops := [Overworld.next_zone("saltwick", "barrows_3"), Overworld.next_zone("barrows_3", "saltwick"),
		Overworld.next_zone("frostgate_mill", "gnawing_hall"), Overworld.next_zone("drift_road", "drift_road")]
	check(hops == ["drift_road", "barrows_2", "barrows_1", ""], "the walk between zones: edges and stairs (%s)" % [hops])
	# --- The Journal: J opens it ---
	await key_action("journal")
	check(w.menu.is_open() and w.menu.tabs.current_tab == GameMenu.TAB_JOURNAL and j.active and j.page == "quests" and get_tree().paused,
		"J opens the Journal on its Quests page (it pauses)")
	await frames(2)
	var keys := j.entries().map(func(e: Dictionary) -> String: return str(e.key))
	check(keys.has("the_relief_sledge") and not keys.has("fold:done") and not keys.has("the_quay_pot"), "the running quest is listed (nothing done yet, no fold)")
	j.set_cursor("list", "the_relief_sledge")
	await frames(2)
	var shown := " | ".join(j.detail_lines)
	check(shown.contains(GameData.text("quest_the_relief_sledge_talk")) and shown.contains(GameData.text("quest_the_relief_sledge_wreck"))
		and not shown.contains(GameData.text("quest_the_relief_sledge_waypoint")), "a quest's page: the steps reached so far, never the ones ahead")
	check(shown.contains(GameData.text("journal_reward") % QuestBook.reward_text({"stat_points": 2})), "and its reward")
	# --- Pin ---
	var block := Loot.make_frozen("lancet", 5, 0.0, "normal")
	st.backpack.add(block)
	w.quest_event("pickup", QuestBook.item_tags(block))
	await frames(2)
	check(QuestBook.is_active(st, "what_the_ice_keeps") and QuestBook.tracked(st) == "the_relief_sledge", "(setup) What the Ice Keeps runs too; the tracker keeps the lowest main quest")
	j.build_nodes()
	j.set_cursor("list", "what_the_ice_keeps")
	j.select()
	await frames(2)
	check(st.tracked == "what_the_ice_keeps" and QuestBook.tracked(st) == "what_the_ice_keeps" and w.tracker.title == GameData.text("quest_what_the_ice_keeps"),
		"A on a running quest pins it: the tracker follows")
	m = w.quest_marker()
	var hp := w.current.place("Hessa").global_position
	check(not m.is_empty() and m.quest == "what_the_ice_keeps" and (m.pos as Vector3).distance_to(hp) < 0.1, "and the map marker: Hessa, who gives it")
	var saved := CharacterState.new()
	saved.from_dict(st.to_dict())
	check(saved.tracked == "what_the_ice_keeps", "the pin is saved with the hero")
	j.select()
	await frames(2)
	check(st.tracked == "" and QuestBook.tracked(st) == "the_relief_sledge", "A again unpins it")
	w.menu.close()
	await frames(2)
	# --- Back from the road: Tova, then Brannoc's pot ---
	for ev: Array in [["near", ["sledge"]], ["waypoint", ["drift_road"]], ["portal", ["town"]]]:
		w.quest_event(ev[0], ev[1])
	await frames(2)
	check(rune("tova") and QuestBook.step_index(st, "the_relief_sledge") == 4, "back in town: the rune is over Tova again")
	w.quest_event("talk", ["tova"])
	await frames(2)
	m = w.quest_marker()
	check(QuestBook.is_done(st, "the_relief_sledge") and rune("brannoc") and not rune("tova") and m.get("quest", "") == "the_quay_pot" and (m.pos as Vector3).distance_to(bp) < 0.1,
		"The Relief Sledge done: the rune and the marker on Brannoc (The Quay Pot)")
	w.quest_event("talk", ["brannoc"])
	await frames(2)
	check(QuestBook.step_index(st, "the_quay_pot") == 1 and w.quest_marker().is_empty() and not rune("brannoc"), "opening the pot: no map marker (a step done in a screen), no rune")
	for ev: Array in [["open_panel", ["pot"]], ["stoke", ["kindle_up"]], ["stoke", ["brighten"]]]:
		w.quest_event(ev[0], ev[1])
	await frames(2)
	check(rune("brannoc") and QuestBook.step_index(st, "the_quay_pot") == 4, "back to Brannoc: the rune is over him again")
	w.quest_event("talk", ["brannoc"])
	await frames(2)
	check(QuestBook.is_done(st, "the_quay_pot") and QuestBook.is_active(st, "tallow_then_soot") and rune("brannoc"), "The Quay Pot done: Tallow, Then Soot waits with him at once")
	await key_action("journal")
	await frames(2)
	# --- The done fold ---
	j.set_cursor("list", "fold:done")
	j.select()
	await frames(2)
	check(j.entries().any(func(e: Dictionary) -> bool: return e.key == "the_quay_pot"), "A on Done shows the done quests")
	j.set_cursor("list", "the_quay_pot")
	await frames(2)
	shown = " | ".join(j.detail_lines)
	check(shown.contains("✓ " + GameData.text("quest_the_quay_pot_back")) and not shown.contains("▸"), "a done quest: every step ticked")
	j.set_cursor("list", "fold:done")
	j.select()
	check(not j.entries().any(func(e: Dictionary) -> bool: return e.key == "the_quay_pot"), "and A folds them again")
	# --- Recipes and Lore ---
	j.jump_zone(1)
	await frames(2)
	keys = j.entries().map(func(e: Dictionary) -> String: return str(e.key))
	check(j.page == "recipes" and keys.has("recipe:kindle_up") and keys.has("recipe:brighten") and not keys.has("recipe:thaw"),
		"RT: the Recipes page, with the two recipes The Quay Pot taught (Thaw not yet)")
	j.set_cursor("list", "recipe:kindle_up")
	await frames(2)
	check(" | ".join(j.detail_lines).contains(GameData.text("recipe_kindle_up")), "a recipe's page says what it makes")
	st.forgings_known.append("banked_fire")
	j.build_nodes()
	j.set_cursor("list", "forging:banked_fire")
	await frames(2)
	check(" | ".join(j.detail_lines).contains(GameData.text("cinder_tallow") + " → " + GameData.text("cinder_soot")), "a Forging's page: its order")
	j.click(j.tab_rect(2).get_center(), MOUSE_BUTTON_LEFT)
	await frames(2)
	check(j.page == "lore" and j.entries()[0].text == GameData.text("journal_no_lore"), "a click on Lore: nothing found yet (Tim's lines come with the side quests)")
	j.jump_zone(1)
	check(j.page == "cards" and j.entries()[0].text == GameData.text("journal_no_cards"), "RT: Cards (C1), none seen yet")
	j.jump_zone(1)
	check(j.page == "quests", "RT wraps back to Quests")
	await key_action("journal")
	check(not w.menu.is_open(), "J again closes it")
	# --- On the pad: RB from Skills to the Journal, the d-pad, A pins, B closes ---
	w.player.device = Player.Device.PAD
	w.menu.open(GameMenu.TAB_SKILLS)
	await frames(2)
	await pad("RB")
	check(w.menu.tabs.current_tab == GameMenu.TAB_JOURNAL and j.active and j.cursor.get("key") == "tallow_then_soot",
		"pad: RB from Skills is the Journal, the cursor on the first running quest")
	await pad("down")
	check(j.cursor.get("key") == "what_the_ice_keeps", "pad: the d-pad moves down the list (%s)" % j.cursor.get("key"))
	await pad("A")
	check(st.tracked == "what_the_ice_keeps", "pad: A pins it")
	await pad("A")
	check(st.tracked == "", "pad: A unpins it")
	await pad("B")
	check(not w.menu.is_open(), "pad: B closes the menu")
