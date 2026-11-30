extends "res://tools/tests/test_inventory.gd"
## The UI overhaul (docs/planning/UI_OVERHAUL_SPEC.md §13), slice by slice, through real joypad events on the tests'
## private pad (the pad helpers are test_inventory's): S1 the frame shell (top bar, hint bar from the bindings, the
## 1920 x 1080 reference scaled to the window, 92% panels, the texture slots). Uses only user://test_* saves. Run:
##   godot --headless --audio-driver Dummy --fixed-fps 60 --path . res://tools/tests/test_ui_frame.tscn

const UI_SAVE := "user://test_ui_frame_save.json"

func run() -> void:
	CharacterState.delete_save(UI_SAVE)
	bind_test_pad()
	strip = await make_strip(UI_SAVE, false, true)
	hero = strip.player
	view = strip.menu.inventory
	hero.state.level = 6
	await _s1_frame()
	CharacterState.delete_save(UI_SAVE)

# --- S1: the frame shell ------------------------------------------------------------------------------

func _s1_frame() -> void:
	var menu := strip.menu
	var st := hero.state
	var lancet := st.new_item(Item.make_equip("gutting_lancet", "plain", 1, 2))
	st.backpack.clear()
	st.backpack.place(lancet, Vector2i(0, 0))
	await pad("Start")
	check(menu.is_open() and menu.tabs.current_tab == GameMenu.TAB_INVENTORY, "S1.1 Start opens the menu on the Inventory tab")
	check(menu.frame.size == GameMenu.REF and menu.top_bar.get_rect() == Rect2(0, 0, 1920, 84) and menu.hint_bar.get_rect() == GameMenu.HINT_RECT,
		"the frame is the 1920 x 1080 reference: top bar (0, 0, 1920, 84), hint bar (0, 1000, 1920, 80)")
	check(menu.tabs.get_parent().get_rect() == GameMenu.BODY and not menu.tabs.tabs_visible, "the body is (32, 100, 1856, 880); the old tab strip is hidden")
	var seen: Array[int] = [menu.tabs.current_tab]
	for i in 4:
		await pad("RB")
		seen.append(menu.tabs.current_tab)
	check(seen == [0, 1, 2, 3, 0], "S1.1 RB steps Inventory, Character, Skills, Options and wraps (%s)" % str(seen))
	await pad("LB")
	check(menu.tabs.current_tab == GameMenu.TAB_OPTIONS and menu.top_bar.current == GameMenu.TAB_OPTIONS, "S1.1 LB wraps back to Options and the top bar follows")
	await pad("RB")
	check(menu.top_bar.names.size() == 4 and menu.top_bar.live, "the top bar shows 4 tabs and the Live chip on the Inventory tab")
	await _mouse_at(menu.top_bar, menu.top_bar.tab_rect(GameMenu.TAB_SKILLS).get_center(), MOUSE_BUTTON_LEFT)
	check(menu.tabs.current_tab == GameMenu.TAB_SKILLS, "a click on a tab in the top bar switches to it")
	check(not menu.top_bar.live, "the Live chip only shows on the Inventory tab (the others pause)")
	st.skill_points = 2
	await frames(2)
	check(int(menu.top_bar.badges.get(GameMenu.TAB_SKILLS, 0)) == 2, "unspent skill points show as a badge on the Skills tab")
	await pad("LB", 2)
	check(menu.tabs.current_tab == GameMenu.TAB_INVENTORY, "(setup) back on the Inventory tab")
	# The hint bar: built from the live bindings.
	view.set_cursor("pack", Vector2i(0, 0))
	hero.device = Player.Device.PAD
	await frames(3)
	var shown := menu.hint_bar.shown
	check(shown.has("A %s" % GameData.text("hint_pick_up")) and shown.has("X %s" % GameData.text("hint_equip")), "the hint bar shows the cursor's actions: A Pick up, X Equip (%s)" % str(shown))
	check(shown.has("B %s" % GameData.text("hint_back")) and shown.has("Start %s" % GameData.text("hint_close")) and shown.has("LB / RB %s" % GameData.text("hint_tabs")),
		"and the global ones on the right: B Back, Start Close, LB / RB Tabs")
	# S1.2: remap a menu button: the hint follows with no other change.
	var saved := InputMap.action_get_events("inv_quick")
	for e in saved:
		if e is InputEventJoypadButton:
			InputMap.action_erase_event("inv_quick", e)
	var remap := InputEventJoypadButton.new()
	remap.button_index = JOY_BUTTON_Y
	remap.device = DEVICE
	InputMap.action_add_event("inv_quick", remap)
	await frames(3)
	check(menu.hint_bar.shown.has("Y %s" % GameData.text("hint_equip")) and not menu.hint_bar.shown.has("X %s" % GameData.text("hint_equip")),
		"S1.2 remapping Quick move to Y: the hint bar says Y Equip (%s)" % str(menu.hint_bar.shown))
	InputMap.action_erase_events("inv_quick")
	for e in saved:
		InputMap.action_add_event("inv_quick", e)
	hero.device = Player.Device.KBM
	await frames(3)
	check(menu.hint_bar.shown.has("Enter / LMB %s" % GameData.text("hint_pick_up")) and menu.hint_bar.shown.has("Escape %s" % GameData.text("hint_close")),
		"on keyboard and mouse the hints show keys and clicks (%s)" % str(menu.hint_bar.shown))
	hero.device = Player.Device.PAD
	# Messages: the strip above the hint bar for 2.5 s.
	menu.show_message("test message")
	await frames(2)
	check(menu._msg.visible and menu._msg.text == "test message", "a message shows in the strip above the hint bar")
	await frames(int(GameMenu.MSG_TIME * 60) + 10)
	check(not menu._msg.visible, "and is gone after 2.5 s")
	# S1.3: the same layout at 2560 x 1440, only sharper (the canvas_items stretch scales the 1920 x 1080 reference).
	get_window().size = Vector2i(2560, 1440)
	await frames(3)
	var vis := get_viewport().get_visible_rect().size
	var scale := get_viewport().get_final_transform().get_scale()
	check(vis == GameMenu.REF and menu.frame.get_global_rect() == Rect2(Vector2.ZERO, GameMenu.REF) and scale.is_equal_approx(Vector2(4.0 / 3.0, 4.0 / 3.0)),
		"S1.3 at 2560 x 1440 the layout is the 1920 x 1080 frame scaled by 4/3 (visible %s, scale %s)" % [vis, scale])
	get_window().size = Vector2i(1920, 1080)
	await frames(3)
	# The look: one Theme, 92% panels, every texture a replaceable slot.
	check(menu.frame.theme == UiSkin.theme() and menu.tabs.get_child(GameMenu.TAB_CHARACTER).get_theme_stylebox("panel") is StyleBoxTexture,
		"one Theme for the frame; pages are 9-slice StyleBoxTextures")
	var hide := UiSkin.placeholder("panel_hide")
	check(is_equal_approx(snappedf(hide.get_pixel(128, 128).a, 0.01), 0.92), "panels are 92% opaque over the world")
	var slots_ok := true
	for slot: String in UiSkin.SLOTS:
		var t := UiSkin.texture(slot)
		slots_ok = slots_ok and t != null and Vector2i(t.get_size()) == UiSkin.SLOTS[slot].size and not UiSkin.is_override(slot)
	check(slots_ok, "every texture slot (%d) has its code placeholder at its documented size" % UiSkin.SLOTS.size())
	await pad("B")
	check(not menu.is_open(), "(cleanup) B closes the menu")

func _mouse_at(c: Control, local: Vector2, button := MOUSE_BUTTON_NONE) -> void:
	var gp := c.get_global_transform_with_canvas() * local
	var m := InputEventMouseMotion.new()
	m.position = gp
	m.global_position = gp
	Input.parse_input_event(m)
	await frames(1)
	if button != MOUSE_BUTTON_NONE:
		for pressed in [true, false]:
			var b := InputEventMouseButton.new()
			b.button_index = button
			b.pressed = pressed
			b.position = gp
			b.global_position = gp
			Input.parse_input_event(b)
			await frames(1)
	await frames(1)
