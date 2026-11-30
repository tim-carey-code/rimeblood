extends "res://tools/tests/test_inventory.gd"
## The UI overhaul (docs/planning/UI_OVERHAUL_SPEC.md §13), slice by slice, through real joypad events on the tests'
## private pad (the pad helpers are test_inventory's): S1 the frame shell (top bar, hint bar from the bindings, the
## 1920 x 1080 reference scaled to the window, 92% panels, the texture slots); S2 the inventory's zones at 64 px, the
## D2 / PoE paper doll and focus memory (test_inventory drives every shipped action on the new layout); S3 the detail
## card, socket pips that differ by shape, the rarity frame patterns and letters. Uses only
## user://test_* saves. Run:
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
	await _s2_inventory()
	await _s3_card()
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

# --- S2: the inventory's zones, the paper doll, focus memory --------------------------------------------

func _s2_inventory() -> void:
	var menu := strip.menu
	var st := hero.state
	st.backpack.clear()
	await pad("Start")
	var origin := view.get_global_rect().position
	check(origin == GameMenu.BODY.position, "(setup) the inventory fills the body at (32, 100)")
	var zones := {"A side panel": [InventoryView.SIDE_RECT, Rect2(32, 100, 600, 720)], "C detail card": [InventoryView.CARD_RECT, Rect2(1320, 100, 568, 720)],
		"B doll": [InventoryView.DOLL_RECT, Rect2(656, 100, 640, 440)], "D status strip": [InventoryView.STATUS_RECT, Rect2(656, 862, 1232, 108)]}
	for z: String in zones:
		var r: Rect2 = zones[z][0]
		check(Rect2(r.position + origin, r.size) == zones[z][1], "zone %s at %s on the 1920 x 1080 frame" % [z, zones[z][1]])
	check(InventoryView.C == 64.0 and view.cell_rect("pack", Vector2i(9, 3)) == Rect2(InventoryView.PACK_ORIGIN + Vector2(9, 3) * 64.0, Vector2(64, 64)),
		"S2 backpack cells are 64 px (D7): 10 x 4 = 640 x 256")
	check(InventoryView.PACK_RECT.encloses(Rect2(InventoryView.PACK_ORIGIN, Vector2(640, 256))), "the backpack grid sits inside its panel")
	# The paper doll in the D2 / PoE arrangement (UI_STYLE_SHEET "Paper doll slots").
	var d := func(sl: String) -> Rect2: return InventoryView.doll_rect(sl)
	var inside := true
	var overlap := false
	var keys := InventoryView.DOLL.keys()
	for i in keys.size():
		var ri: Rect2 = d.call(keys[i])
		inside = inside and InventoryView.DOLL_RECT.encloses(ri) and ri.size == Vector2(InventoryView.DOLL[keys[i]][1]) * 64.0
		for j in range(i + 1, keys.size()):
			overlap = overlap or ri.intersects(d.call(keys[j]))
	check(inside and not overlap and keys.size() == 10, "the 10 doll slots, at 64 px cells, fit the doll panel and never overlap")
	var helm: Rect2 = d.call("helm")
	var body: Rect2 = d.call("body")
	var belt: Rect2 = d.call("belt")
	check(helm.end.y <= body.position.y and is_equal_approx(helm.get_center().x, body.get_center().x) and is_equal_approx(belt.get_center().x, body.get_center().x)
		and belt.position.y >= body.end.y, "helm over the head, body over the chest, belt at the waist: one centre column")
	check(d.call("amulet").position.x >= helm.end.x and d.call("amulet").end.y <= body.position.y + 8.0, "the amulet is right of the helm, at the neck")
	check(d.call("main_hand").end.x <= body.position.x and d.call("off_hand").position.x >= body.end.x and d.call("main_hand").size == Vector2(128, 256),
		"the weapons stand left and right of the body (tall 2 x 4 boxes)")
	check(d.call("ring_l").end.x <= belt.position.x and d.call("ring_r").position.x >= belt.end.x and d.call("ring_l").position.y == belt.position.y,
		"the rings sit either side of the belt")
	check(d.call("gloves").position.y >= d.call("main_hand").end.y and d.call("gloves").end.x <= body.position.x
		and d.call("boots").position.y >= d.call("off_hand").end.y and d.call("boots").position.x >= body.end.x, "gloves bottom left, boots bottom right")
	# The figure behind the slots: headless runs draw the silhouette; the live render builds from the hero's own model.
	check(view._figure == null, "headless: no viewport render (the silhouette is drawn)")
	var fig := DollFigure.new()
	add_child(fig)
	var built := fig.build(hero.model_scene, Vector2i(628, 428))
	var masked := false
	if built:
		for n in fig.model.find_children("Mask", "MeshInstance3D"):
			masked = true
	check(built and fig.ready_ok and fig.size == Vector2i(628, 428) and masked and fig.transparent_bg, "the doll figure builds from the hero's model (the masked Leechwright) on a transparent viewport")
	fig.queue_free()
	# S2.1 focus memory: the backpack's bottom-right, then Character and back.
	view.set_cursor("pack", Vector2i(0, 0))
	await pad("right", 9)
	await pad("down", 3)
	check(view.cursor.area == "pack" and at() == Vector2i(9, 3), "(setup) the d-pad reaches the backpack's bottom-right (%s)" % str(at()))
	await pad("RB")
	check(menu.tabs.current_tab == GameMenu.TAB_CHARACTER, "(setup) RB to Character")
	await pad("LB")
	check(menu.tabs.current_tab == GameMenu.TAB_INVENTORY and view.cursor.area == "pack" and at() == Vector2i(9, 3),
		"S2.1 switch to Character and back: the cursor is where you left it (%s)" % str(at()))
	await pad("B")
	await pad("Start")
	check(menu.is_open() and view.cursor.area == "pack" and at() == Vector2i(9, 3), "close and reopen the menu: still there")
	# Each side panel remembers its own cell (the stash's tabs, the pot).
	await pad("B")
	strip.open_stash()
	await frames(2)
	view.set_cursor("side", Vector2i(3, 2))
	await pad("right")
	check(view.cursor.area == "side" and at() == Vector2i(4, 2) and view.side == "stash", "(setup) in the stash at (4, 2)")
	await pad("RT")
	check(view.side == "pot" and view.cursor.area == "side" and at() == Vector2i(0, 0), "RT to the Hearth-Pot: its own first cell")
	await pad("down")
	await pad("LT")
	check(view.side == "stash" and view.cursor.area == "side" and at() == Vector2i(4, 2), "LT back to the stash: its remembered cell (4, 2)")
	await pad("RT")
	check(view.side == "pot" and at() == Vector2i(0, 1), "and the pot remembers (0, 1)")
	check(view.remembered("pack").get("key") == Vector2i(9, 3), "the backpack's cell is kept while on a side panel (%s)" % str(view.remembered("pack")))
	await pad("B")
	# Mouse: hover and click land on the 64 px cells at their new place.
	var ring := st.new_item(Item.make_equip("ring", "magic", 1))
	ring.affixes = [{"id": "of_marrow", "rank": 0, "value": 1}]
	st.backpack.place(ring, Vector2i(5, 2))
	await press_key_action("inventory")
	await _mouse_event(InventoryView.PACK_ORIGIN + Vector2(5.5, 2.5) * InventoryView.C)
	check(view.cursor.area == "pack" and at() == Vector2i(5, 2) and view.cursor_item() == ring, "hovering a 64 px backpack cell moves the cursor to it")
	await _mouse_event(InventoryView.doll_rect("boots").get_center())
	check(view.cursor.area == "doll" and view.cursor.key == "boots", "hovering the boots slot (bottom right) focuses it")
	await press_key_action("inventory")
	check(not menu.is_open(), "(cleanup) I closes the menu")

# --- S3: the detail card, socket pips, rarity patterns and letters ----------------------------------------

func _card_has(fragment: String) -> bool:
	for l: String in view.card.lines_drawn:
		if l.contains(fragment):
			return true
	return false

func _rs(value: float, n: int) -> void:
	var m := InputEventJoypadMotion.new()
	m.axis = JOY_AXIS_RIGHT_Y
	m.axis_value = value
	m.device = DEVICE
	Input.parse_input_event(m)
	await frames(n)
	var z := InputEventJoypadMotion.new()
	z.axis = JOY_AXIS_RIGHT_Y
	z.axis_value = 0.0
	z.device = DEVICE
	Input.parse_input_event(z)
	await frames(2)

func _s3_card() -> void:
	var st := hero.state
	st.backpack.clear()
	st.level = 6
	# S3.1: a Socketed Gutting Lancet with Balefire in one socket: a coal and a hollow ring.
	var lancet := st.new_item(Item.make_equip("gutting_lancet", "plain", 6, 2))
	lancet.socketed.append(Item.make("cinder", "bale"))
	st.backpack.place(lancet, Vector2i(0, 0))
	await pad("Start")
	view.set_cursor("pack", Vector2i(0, 0))
	await frames(3)
	check(ItemMarks.pip_kind(lancet, 0) == "cinder" and ItemMarks.pip_kind(lancet, 1) == "empty", "S3.1 the lancet's pips: socket 1 a Cinder, socket 2 empty")
	var tile := view.item_rect("pack", lancet)
	var pc := ItemMarks.pip_centres(tile, lancet)
	check(pc.size() == 2 and tile.has_point(pc[0]) and tile.has_point(pc[1]) and pc[0].y > tile.position.y + tile.size.y * 0.75 and pc[1].x > pc[0].x,
		"the pips sit along the tile's bottom edge, left to right in socket order (10 px at 64 px cells)")
	check(lancet.colour_id() == "socketed" and ItemMarks.letter(lancet) == "", "a Socketed item: thin single frame, no letter (the pips show it)")
	check(_card_has(GameData.text("cinder_bale")) and _card_has(GameData.text("card_socket_empty")) and _card_has(GameData.text("quality_socketed")),
		"the card lists the socket's Balefire and its bonus, then Empty, and prints the quality word (%s)" % str(view.card.lines_drawn))
	# S3.2: a Rare and a Magic ring told apart without colour: the frame pattern and the letter.
	var rare := st.new_item(Item.make_equip("ring", "rare", 6))
	var magic := st.new_item(Item.make_equip("ring", "magic", 6))
	check(ItemMarks.letters and ItemMarks.letter(rare) == "R" and ItemMarks.letter(magic) == "M" and ItemMarks.pattern(rare) == "double" and ItemMarks.pattern(magic) != "double",
		"S3.2 Rare and Magic rings differ by letter (R / M, on by default) and by frame (double vs single)")
	var want := {"worn": ["dotted", "W"], "fine": ["tick", "+"], "magic": ["single2", "M"], "rare": ["double", "R"], "set": ["notched", "S"],
		"unique": ["studded", "U"], "forging": ["ember", "F"], "frozen": ["dashed", "*"], "plain": ["single", ""], "socketed": ["single", ""]}
	var table_ok := true
	for q: String in want:
		table_ok = table_ok and ItemMarks.PATTERNS.get(q) == want[q][0] and ItemMarks.LETTERS.get(q, "") == want[q][1]
	check(table_ok, "every quality has §12's frame pattern and letter (Frozen: a drawn snowflake)")
	# The requirement: met, then unmet with a cross (not colour only).
	check(_card_has(GameData.text("card_req_met") % [lancet.req_level(), 6]), "the card says the requirement and your level")
	var staff := st.new_item(Item.make_equip("driftwood_staff", "plain", 6, 0))
	st.backpack.place(staff, Vector2i(2, 0))
	st.level = 1
	view.set_cursor("pack", Vector2i(2, 0))
	await frames(3)
	check(_card_has("✕") and _card_has(GameData.text("card_req_unmet") % [staff.req_level(), 1]), "an unmet requirement shows a cross: %s" % (GameData.text("card_req_unmet") % [staff.req_level(), 1]))
	st.level = 6
	# The card scrolls on RS and the wheel when it is taller than the panel.
	var full := view.card.size
	view.card.size = Vector2(full.x, 160)
	view.set_cursor("pack", Vector2i(0, 0))
	await frames(3)
	check(view.card.max_scroll() > 0.0 and view.card.scroll == 0.0, "(setup) a short card has room to scroll")
	await _rs(1.0, 20)
	var down := view.card.scroll
	check(down > 0.0, "RS down scrolls the detail card (%.0f px)" % down)
	await _rs(-1.0, 40)
	check(view.card.scroll == 0.0, "RS up scrolls it back to the top")
	await _mouse_event(InventoryView.CARD_RECT.get_center(), MOUSE_BUTTON_WHEEL_DOWN)
	check(view.card.scroll > 0.0, "the mouse wheel over the card scrolls it")
	view.card.size = full
	# A Cinder's ladder number; the wrong-order note; the Forging banner; the socketing preview.
	check(ItemMarks.ladder(Item.make("cinder", "soot")) == 1 and ItemMarks.ladder(Item.make("cinder", "bale")) == 10, "Cinders carry their ladder rung (Soot 1 ... Balefire 10)")
	var wrong := st.new_item(Item.make_equip("gutting_lancet", "plain", 6, 2))
	wrong.socketed.append(Item.make("cinder", "soot"))
	wrong.socketed.append(Item.make("cinder", "tallow"))
	check(ItemCard.wrong_order(wrong) and not ItemCard.wrong_order(lancet), "two Cinders in the wrong order: the card notes no Forging (plan §6 rule 5)")
	var host := st.new_item(Item.make_equip("gutting_lancet", "plain", 6, 2))
	host.socketed.append(Item.make("cinder", "tallow"))
	var soot := st.new_item(Item.make("cinder", "soot"))
	st.backpack.place(host, Vector2i(4, 0))
	st.backpack.place(soot, Vector2i(6, 0))
	st.forgings_known.erase("banked_fire")
	await _walk_to_pack(Vector2i(6, 0))
	await pad("A")
	await _walk_to_pack(Vector2i(4, 0))
	check(view.held == soot and view.forging_preview() == "", "holding Soot over Tallow-in-a-lancet: an unknown Forging is not revealed")
	st.forgings_known.append("banked_fire")
	await frames(3)
	check(view.forging_preview() == "banked_fire" and _card_has(GameData.text("card_completes") % GameData.text("forging_banked_fire")),
		"once known, the card says: This completes Banked Fire")
	await pad("A")
	await frames(3)
	check(host.forging == "banked_fire", "(setup) A sockets it and Banked Fire forms")
	view.set_cursor("pack", Vector2i(4, 0))
	await frames(3)
	check(_card_has(GameData.text("card_forging_banner") % [GameData.text("forging_banked_fire"), "%s → %s" % [GameData.text("cinder_tallow"), GameData.text("cinder_soot")]]),
		"the card's Forging banner: Banked Fire · Tallow → Soot")
	await pad("B")
	check(not strip.menu.is_open(), "(cleanup) B closes the menu")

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
