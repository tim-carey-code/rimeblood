extends "res://tools/tests/test_inventory.gd"
## The UI overhaul (docs/planning/UI_OVERHAUL_SPEC.md §13), slice by slice, through real joypad events on the tests'
## private pad (the pad helpers are test_inventory's): S1 the frame shell (top bar, hint bar from the bindings, the
## 1920 x 1080 reference scaled to the window, 92% panels, the texture slots); S2 the inventory's zones at 64 px, the
## D2 / PoE paper doll and focus memory (test_inventory drives every shipped action on the new layout); S3 the detail
## card, socket pips that differ by shape, the rarity frame patterns and letters; S4 the compare toggle (the owner's
## checks C1-C5: L3 shows and hides the table, it is remembered, the left stick never flips it, RS picks the ring and A
## equips into it, a staff shows the off-hand's lines as lost); S5 the shop in the frame (LT / RT memory with the other
## cursor as a dim outline, X sells, A buys, prices, Y to the pot and back). Uses only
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
	await _s4_compare()
	await _s5_shop()
	await _s8_character()
	await _s9_skills()
	await _s10_options()
	await _buyback_cleared_on_reload()
	await _kbm_pass()
	CharacterState.delete_save(UI_SAVE)

# --- S1: the frame shell ------------------------------------------------------------------------------

func _s1_frame() -> void:
	var menu := strip.menu
	var st := hero.state
	var lancet := st.new_item(Item.make_equip("gutting_lancet", "plain", 1, 2))
	st.backpack.clear()
	st.backpack.place(lancet, Vector2i(0, 0))
	await pad("Start")
	check(menu.is_open() and menu.tabs.current_tab == GameMenu.TAB_INVENTORY and get_tree().paused, "S1.1 Start opens the menu on the Inventory tab (paused, owner 2026-11-30)")
	check(menu.frame.size == GameMenu.REF and menu.top_bar.get_rect() == Rect2(0, 0, 1920, 84) and menu.hint_bar.get_rect() == GameMenu.HINT_RECT,
		"the frame is the 1920 x 1080 reference: top bar (0, 0, 1920, 84), hint bar (0, 1000, 1920, 80)")
	check(menu.tabs.get_parent().get_rect() == GameMenu.BODY and not menu.tabs.tabs_visible, "the body is (32, 100, 1856, 880); the old tab strip is hidden")
	var seen: Array[int] = [menu.tabs.current_tab]
	for i in 5:
		await pad("RB")
		seen.append(menu.tabs.current_tab)
	check(seen == [0, 1, 2, 3, 4, 0], "S1.1 RB steps Inventory, Character, Skills, Journal (M4f), Options and wraps (%s)" % str(seen))
	await pad("LB")
	check(menu.tabs.current_tab == GameMenu.TAB_OPTIONS and menu.top_bar.current == GameMenu.TAB_OPTIONS, "S1.1 LB wraps back to Options and the top bar follows")
	await pad("RB")
	check(menu.top_bar.names.size() == 5 and not "live" in menu.top_bar, "the top bar shows 5 tabs (the Journal since M4f) and no Live chip (owner playtest)")
	await _mouse_at(menu.top_bar, menu.top_bar.tab_rect(GameMenu.TAB_SKILLS).get_center(), MOUSE_BUTTON_LEFT)
	check(menu.tabs.current_tab == GameMenu.TAB_SKILLS, "a click on a tab in the top bar switches to it")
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
	check(menu.hint_bar.shown.has("LMB %s" % GameData.text("hint_pick_up")) and menu.hint_bar.shown.has("Esc %s" % GameData.text("hint_close")),
		"on keyboard and mouse the hints show the click for cursor actions and keys for the rest (%s)" % str(menu.hint_bar.shown))
	# M+KB pass (owner 2026-12-03): Esc is both Back and Close on the keyboard, so the bar shows it once.
	var escs := menu.hint_bar.shown.filter(func(e: String) -> bool: return e.begins_with("Esc "))
	check(escs.size() == 1 and not menu.hint_bar.shown.has("Esc %s" % GameData.text("hint_back")),
		"one Esc entry on keyboard and mouse, Close while nothing is in hand (%s)" % str(escs))
	check(Bindings.label("inv_use", false) == "F" and Bindings.label("menu_ring_left", false) == "[",
		"Stoke / drink is F on the keyboard (not Delete) and keys show short names ([, not BracketLeft)")
	view.set_cursor("pack", Vector2i(0, 0))
	view.select()
	await frames(3)
	check(view.held != null and menu.hint_bar.shown.has("Esc %s" % GameData.text("hint_back")) and menu.hint_bar.shown.has("RMB %s" % GameData.text("hint_put_back")),
		"with an item in hand Esc says Back and a right click puts it back (%s)" % str(menu.hint_bar.shown))
	view.cancel()
	await frames(2)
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
	check(menu.frame.theme == UiSkin.theme() and menu.tabs.get_child(GameMenu.TAB_OPTIONS).get_theme_stylebox("panel") is StyleBoxTexture,
		"one Theme for the frame; pages are 9-slice StyleBoxTextures")
	var hide := UiSkin.placeholder("panel_hide")
	check(is_equal_approx(snappedf(hide.get_pixel(128, 128).a, 0.01), 0.92), "panels are 92% opaque over the world")
	var slots_ok := true
	for slot: String in UiSkin.SLOTS:
		var t := UiSkin.texture(slot)
		slots_ok = slots_ok and t != null and Vector2i(t.get_size()) == UiSkin.SLOTS[slot].size \
			and UiSkin.placeholder(slot).get_size() == UiSkin.SLOTS[slot].size
	check(slots_ok, "every texture slot (%d) is at its documented size (the art file where there is one) and has its code placeholder" % UiSkin.SLOTS.size())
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
	# Owner playtest: the grid's lines are exactly the item cells' edges (backpack and a 56 px side grid), at any scale.
	var aligned := true
	for area: String in ["pack", "side"]:
		var gl := view.grid_lines(area)
		var gg := view.grid(area)
		for y in gg.height:
			for x in gg.width:
				var cr := view.cell_rect(area, Vector2i(x, y))
				aligned = aligned and is_equal_approx(gl.x[x], cr.position.x) and is_equal_approx(gl.x[x + 1], cr.end.x) \
					and is_equal_approx(gl.y[y], cr.position.y) and is_equal_approx(gl.y[y + 1], cr.end.y)
	st.backpack.place(st.new_item(Item.make_equip("quilted_coat", "plain", 1)), Vector2i(3, 1))
	var coat_r := view.item_rect("pack", st.backpack.item_at(Vector2i(3, 1)))
	var pl := view.grid_lines("pack")
	check(aligned and pl.x.has(coat_r.position.x) and pl.x.has(coat_r.end.x) and pl.y.has(coat_r.position.y) and pl.y.has(coat_r.end.y),
		"the grid's lines are the cells' edges, and a 2 x 3 coat's frame lies on them")
	# Owner playtest (second report): at a scaled window every line and item edge falls on a whole screen pixel.
	for win: Vector2i in [Vector2i(1650, 928), Vector2i(1100, 619), Vector2i(1366, 768)]:
		get_window().size = win
		await frames(3)
		var t := view.screen_transform()
		var whole := true
		for area: String in ["pack", "side"]:
			var gl2 := view.grid_lines(area)
			for x: float in gl2.x:
				var sx := (t * Vector2(x, 0)).x
				whole = whole and absf(sx - roundf(sx)) < 0.01
			for y: float in gl2.y:
				var sy := (t * Vector2(0, y)).y
				whole = whole and absf(sy - roundf(sy)) < 0.01
		var cr2 := view.item_rect("pack", st.backpack.item_at(Vector2i(3, 1)))
		var gl3 := view.grid_lines("pack")
		var on_lines: bool = gl3.x.any(func(v: float) -> bool: return is_equal_approx(v, cr2.position.x)) and gl3.x.any(func(v: float) -> bool: return is_equal_approx(v, cr2.end.x)) \
			and gl3.y.any(func(v: float) -> bool: return is_equal_approx(v, cr2.position.y)) and gl3.y.any(func(v: float) -> bool: return is_equal_approx(v, cr2.end.y))
		check(whole and on_lines and absf(view.px() * t.get_scale().x - 1.0) < 0.001,
			"at a %dx%d window every grid line sits on a whole screen pixel (1 px wide) and the coat's frame on the lines" % [win.x, win.y])
	get_window().size = Vector2i(1920, 1080)
	await frames(3)
	st.backpack.clear()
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
	# Owner playtest: empty and filled slots never look alike (empty: name and a faint outline; filled: the icon, no name).
	for sl: String in st.equipment.keys():
		st.unequip(sl)
	var hood := st.new_item(Item.make_equip("wool_hood", "plain", 1))
	st.equip(hood, "helm")
	await frames(3)
	var hd: Dictionary = view.doll_drawn.get("helm", {})
	var bd: Dictionary = view.doll_drawn.get("body", {})
	check(hd.get("label") == false and hd.get("icon") == "full" and hd.get("border") == hood.colour() and hood.colour().v > 0.85,
		"a filled slot (a Plain hood): the icon, no name, a bone-white border (%s)" % str(hd))
	check(bd.get("label") == true and bd.get("icon") == "outline" and ItemMarks.GLYPH_ALPHA <= 0.2, "an empty slot (body): its name and a faint outline glyph only (%s)" % str(bd))
	st.unequip("helm")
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
	var rung_cinder := st.new_item(Item.make("cinder", "char"))
	st.backpack.place(rung_cinder, Vector2i(9, 3))
	view.set_cursor("pack", Vector2i(9, 3))
	await frames(3)
	check(_card_has(GameData.text("card_cinder") % ItemMarks.ladder(rung_cinder)), "the card names a Cinder's rung (Char: rung %d); the tile does not (owner: it read as a count)" % ItemMarks.ladder(rung_cinder))
	st.backpack.remove(rung_cinder)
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

# --- S4: the compare toggle ----------------------------------------------------------------------------

## One press of a pad button on the test pad (L3 is not in test_inventory's table).
func _button(index: JoyButton) -> void:
	for pressed in [true, false]:
		var b := InputEventJoypadButton.new()
		b.button_index = index
		b.pressed = pressed
		b.pressure = 1.0 if pressed else 0.0
		b.device = DEVICE
		Input.parse_input_event(b)
		await frames(2)

func _stick(axis: JoyAxis, value: float, n := 2) -> void:
	var m := InputEventJoypadMotion.new()
	m.axis = axis
	m.axis_value = value
	m.device = DEVICE
	Input.parse_input_event(m)
	await frames(n)

func _row(key: String) -> Dictionary:
	var cmp := view.compare_view()
	for r: Dictionary in cmp.get("rows", []):
		if r.key == key:
			return r
	return {}

func _s4_compare() -> void:
	var menu := strip.menu
	var st := hero.state
	st.level = 12
	st.backpack.clear()
	for sl: String in st.equipment.keys():
		st.unequip(sl)
	var steaming := st.new_item(Item.make_equip("gutting_lancet", "magic", 6, 1))
	steaming.affixes = [{"id": "steaming", "rank": 0, "value": 7}]
	steaming.socketed.append(Item.make("cinder", "smoor"))
	st.equip(steaming, "main_hand")
	var bf := st.new_item(Item.make_equip("gutting_lancet", "plain", 6, 2))
	var rng := RandomNumberGenerator.new()
	rng.seed = 3
	Forging.insert(bf, Item.make("cinder", "tallow"), rng)
	Forging.insert(bf, Item.make("cinder", "soot"), rng)
	st.backpack.place(bf, Vector2i(0, 0))
	st.gear_changed()
	await pad("Start")
	view.set_compare(false)
	view.set_cursor("pack", Vector2i(0, 0))
	await frames(3)
	check(not view.compare and not view.card.showing_compare and view.card.chip_text == GameData.text("cmp_chip_off"), "compare starts off: the plain card with the L3 Compare chip")
	check(menu.hint_bar.shown.has("L3 %s" % GameData.text("hint_compare")), "the hint bar offers L3 Compare (%s)" % str(menu.hint_bar.shown))
	# C1: L3 on a lancet in the backpack shows the table; L3 again hides it.
	await _button(JOY_BUTTON_LEFT_STICK)
	await frames(2)
	check(view.compare and view.card.showing_compare and _card_has(GameData.text("cmp_col_change")) and view.card.chip_text == GameData.text("cmp_chip_on"),
		"C1 L3 on a lancet in the backpack shows the compare table")
	var lost := _row("aff:blood_damage")
	var forg := _row("forg:damage_pct")
	var s1 := _row("sock1")
	check(lost.get("change") == "lost" and lost.get("delta", "").begins_with("▼") and forg.get("change") == "new" and forg.get("delta", "").begins_with("▲")
		and s1.get("old") == GameData.text("cinder_smoor") and s1.get("new") == GameData.text("cinder_tallow") and s1.get("change") == "changed",
		"the rows: Steaming's Blood damage ▼ lost, the Forging's damage ▲ new, socket 1 Smoor → Tallow changed")
	var dmg := _row("damage")
	var keys: Array = view.compare_view().rows.map(func(r: Dictionary) -> String: return r.key)
	check(dmg.get("change") == "same" and keys[0] == "damage" and keys.find("imp:blood_damage") < keys.find("aff:blood_damage") and keys.find("aff:blood_damage") < keys.find("forg:damage_pct")
		and keys.find("forg:damage_pct") < keys.find("sock1"), "§6.2's order: damage first (=), then implicit, affixes, Forging, sockets (%s)" % str(keys))
	var t: Dictionary = view.compare_view().totals
	check(t.has("life") and t.has("warmth") and t.has("defence") and float(t.gear[1]) > float(t.gear[0]) and is_equal_approx(float(t.gear[0]), 1.0 + st.spell_gear("blood")),
		"the four totals: Life, Warmth, Defence and Blood gear ×%.2f → ×%.2f (D3)" % [t.gear[0], t.gear[1]])
	check(menu.hint_bar.shown.has("A %s" % (GameData.text("hint_equip_to") % GameData.text("slot_main_hand"))) and menu.hint_bar.shown.has("L3 %s" % GameData.text("hint_compare_off")),
		"the hints say A Equip to Main hand and L3 Compare off")
	await _button(JOY_BUTTON_LEFT_STICK)
	check(not view.compare and not view.card.showing_compare, "C1 L3 again hides it")
	# The keyboard (Shift) and the mouse (the chip) toggle it too; B never turns it off.
	await press_key_action("menu_compare")
	check(view.compare, "Shift turns compare on")
	await _mouse_event(view.card.position + view.card.chip_rect.get_center(), MOUSE_BUTTON_LEFT)
	check(not view.compare, "a click on the card's chip turns it off")
	await _button(JOY_BUTTON_LEFT_STICK)
	await pad("A")
	check(view.compare and st.equipment.get("main_hand") == bf and st.backpack.has(steaming), "with compare on, A equips into the compared slot (Main hand); the old lancet goes to the backpack")
	# C2: close and reopen the menu: it remembers.
	await pad("B")
	check(not menu.is_open(), "(setup) B closes the menu")
	await pad("Start")
	check(view.compare, "C2 close and reopen: compare is still on (remembered, D2)")
	Tuning.compare_start_off = true
	await pad("B")
	await pad("Start")
	check(not view.compare, "with Options' 'always start off' it opens off")
	Tuning.compare_start_off = false
	await _button(JOY_BUTTON_LEFT_STICK)
	# Nothing to compare: a Cinder.
	var cinder := st.new_item(Item.make("cinder", "soot"))
	st.backpack.place(cinder, Vector2i(9, 3))
	view.set_cursor("pack", Vector2i(9, 3))
	await frames(3)
	check(view.compare and not view.card.showing_compare and view.card.chip_text == "" and _card_has(GameData.text("card_cinder") % 1),
		"on a Cinder the card stays the plain card, with no compare chip (nothing it could compare with)")
	# A draught's card says what it does, with the numbers drinking uses, and shows no compare chip either.
	var draught := st.new_item(Item.make("potion", "fireside_plain"))
	st.backpack.place(draught, Vector2i(9, 2))
	view.set_cursor("pack", Vector2i(9, 2))
	await frames(3)
	var pct := str(int(round(Tuning.fireside_plain * (1.0 + st.mod("potion_effect") / 100.0) * 100.0)))
	check(view.card.chip_text == "" and _card_has(GameData.text("tip_potion_fireside") % pct) and _card_has(GameData.text("tip_potion_belt_any")),
		"a Plain Fireside Draught's card says it restores %s%% of max Life and Warmth at once, and has no compare chip" % pct)
	var share := Tuning.fireside_plain * (1.0 + st.mod("potion_effect") / 100.0)
	var now := GameData.text("tip_potion_now") % [int(round(view.world.player.max_life() * share)), int(round(view.world.player.max_warmth() * share))]
	check(_card_has(now), "and what that is for the hero now (%s)" % now)
	st.backpack.remove(draught)
	# C3: push the left stick around for 10 s in the backpack: compare never flips by itself.
	view.set_cursor("pack", Vector2i(4, 1))
	var flips := 0
	var was := view.compare
	for i in 300:
		var a := i * 0.21
		await _stick(JOY_AXIS_LEFT_X, cos(a), 0)
		await _stick(JOY_AXIS_LEFT_Y, sin(a * 1.3), 2)
		if view.compare != was:
			flips += 1
			was = view.compare
	await _stick(JOY_AXIS_LEFT_X, 0.0, 0)
	await _stick(JOY_AXIS_LEFT_Y, 0.0, 2)
	check(flips == 0 and view.compare, "C3 600 frames (10 s) of left-stick pushes in the backpack: compare never flipped (%d)" % flips)
	# C4: on a ring, RS right switches to the right ring; A equips into it.
	var left := st.new_item(Item.make_equip("ring", "magic", 3))
	left.affixes = [{"id": "of_marrow", "rank": 0, "value": 2}]
	var right := st.new_item(Item.make_equip("ring", "magic", 3))
	right.affixes = [{"id": "of_marrow", "rank": 0, "value": 3}]
	st.equip(left, "ring_l")
	st.equip(right, "ring_r")
	var rare := st.new_item(Item.make_equip("ring", "rare", 6))
	rare.affixes = [{"id": "of_marrow", "rank": 0, "value": 5}]
	st.backpack.place(rare, Vector2i(8, 3))
	view.set_cursor("pack", Vector2i(8, 3))
	await frames(3)
	check(view.compare_view().slot == "ring_l" and view.card.ring_tabs.size() == 2, "a ring with both rings worn compares with the left one by default (tabs shown)")
	check(menu.hint_bar.shown.has("RS %s" % GameData.text("hint_other_ring")), "the hint bar says RS Other ring")
	await _stick(JOY_AXIS_RIGHT_X, 1.0)
	await _stick(JOY_AXIS_RIGHT_X, 0.0)
	check(view.compare_view().slot == "ring_r" and view.compare_view().removed[0] == right, "C4 RS right switches to the right ring")
	await pad("A")
	check(st.equipment.get("ring_r") == rare and st.equipment.get("ring_l") == left and st.backpack.has(right), "C4 A equips into it (the right ring goes to the backpack)")
	st.backpack.remove(right)
	st.backpack.place(right, Vector2i(8, 3))
	view.set_cursor("pack", Vector2i(8, 3))
	await frames(2)
	check(view.compare_view().slot == "ring_r", "the ring choice is remembered while the menu is open")
	await _mouse_event(view.card.position + (view.card.ring_tabs.ring_l as Rect2).get_center(), MOUSE_BUTTON_LEFT)
	check(view.compare_view().slot == "ring_l", "a click on the Left ring tab picks it")
	view.set_cursor("pack", Vector2i(8, 3))
	await pad("X")
	check(st.equipment.get("ring_l") == right and st.backpack.has(left), "X (quick equip) also goes into the chosen ring")
	# C5: a staff shows the vessel's Warmth as lost (D4).
	var vessel := st.new_item(Item.make_equip("clay_vessel", "plain", 3))
	st.equip(vessel, "off_hand")
	var staff := st.new_item(Item.make_equip("driftwood_staff", "plain", 6, 0))
	st.backpack.clear()
	st.backpack.place(staff, Vector2i(0, 0))
	view.set_cursor("pack", Vector2i(0, 0))
	await frames(3)
	var cv := view.compare_view()
	var vw := _row("off:imp:warmth")
	check(cv.removed.size() == 2 and cv.removed[1] == vessel and vw.get("change") == "lost" and vw.get("delta", "").begins_with("▼") and str(vw.get("label", "")).contains(GameData.text("resource_warmth")),
		"C5 a staff shows the vessel's Warmth as lost (%s)" % str(vw))
	check(float(cv.totals.warmth[1]) < float(cv.totals.warmth[0]) and _card_has("▼ " + GameData.text("cmp_also_removes") % vessel.display_name()),
		"and the Warmth total drops; the Equipped side says it also takes off the vessel")
	await pad("B")
	check(not menu.is_open() and view.compare, "(cleanup) B closes the menu; compare stays on (B never turns it off)")
	view.compare = false

# --- S5: the shop in the frame --------------------------------------------------------------------------

func _s5_shop() -> void:
	var menu := strip.menu
	var st := hero.state
	st.level = 6
	st.gold = 2000
	st.backpack.clear()
	var junk := st.new_item(Item.make_equip("wool_hood", "plain", 2))
	st.backpack.place(junk, Vector2i(6, 2))
	view.compare = false
	strip.open_shop()
	await frames(3)
	check(menu.is_open() and view.side == "shop" and view.tab_order()[0] == "shop" and view.tab_order().has("pot"), "the shop opens in column A: the stock first, then the Hearth-Pot")
	var stock := view.grid("side")
	check(view.cs("side") == 56.0 and view.cell_rect("side", Vector2i(stock.width - 1, stock.height - 1)).end.x <= InventoryView.SIDE_RECT.end.x
		and view.cell_rect("side", Vector2i(stock.width - 1, stock.height - 1)).end.y <= InventoryView.SIDE_RECT.end.y, "the 10 x 8 stock is 56 px cells (560 x 448) inside column A")
	check(view.tab_glyph("shop") == "RT" and view.tab_glyph("pot") == "Y", "the stock's tab carries RT and the pot's Y")
	# S5.1: LT to the backpack, RT to the stock, each to its last cell; the dim outline shows the other.
	await _walk_to_pack(Vector2i(6, 2))
	await pad("RT")
	check(view.cursor.area == "side" and at() == Vector2i(0, 0), "RT jumps to the stock (its first cell the first time)")
	check(view.other_cursor().get("area") == "pack" and view.other_cursor().get("key") == Vector2i(6, 2), "on the stock, the dim outline marks the backpack's cell (6, 2)")
	await pad("right", 3)
	await pad("down", 2)
	var stock_at: Vector2i = at()
	await pad("LT")
	check(view.cursor.area == "pack" and at() == Vector2i(6, 2), "S5.1 LT goes back to the backpack's last cell")
	check(view.other_cursor().get("area") == "side" and view.other_cursor().get("key") == stock_at, "on the backpack, the dim outline marks the stock's cell %s" % str(stock_at))
	await pad("RT")
	check(view.cursor.area == "side" and at() == stock_at, "S5.1 RT goes back to the stock's last cell")
	# S5.2: X quick-sells, A buys, prices show.
	await pad("LT")
	var g0 := st.gold
	check(_card_has(GameData.text("tip_price_sell") % Vendor.sell_price(junk)) and _card_has(GameData.text("card_gold_have") % st.gold), "the card shows the sell price and your gold")
	await pad("X")
	check(not st.backpack.has(junk) and st.gold == g0 + Vendor.sell_price(junk), "S5.2 X quick-sells (+%d gold)" % Vendor.sell_price(junk))
	await pad("RT")
	view.set_cursor("side", stock.pos_of(stock.items()[0]))
	await frames(3)
	var offer: Item = view.cursor_item()
	var price := strip.shop_vendor().buy_price(offer, st.level)
	check(_card_has(GameData.text("tip_price_buy") % price), "on the stock the card shows the buy price (%d)" % price)
	check(menu.hint_bar.shown.has("A %s" % GameData.text("hint_buy")) and menu.hint_bar.shown.has("X %s" % GameData.text("hint_quick_buy")),
		"on the stock the hints say A Buy and X Quick buy (%s)" % str(menu.hint_bar.shown))
	var g1 := st.gold
	await pad("A")
	check(st.backpack.has(offer) and st.gold == g1 - price, "S5.2 A buys it for %d" % price)
	# S5.3: Y opens the pot; LT / RT come back to the shop pair.
	var before: Vector2i = at()
	await pad("Y")
	check(view.side == "pot", "S5.3 Y opens the Hearth-Pot")
	await pad("RT")
	check(view.side == "shop" and view.cursor.area == "side" and at() == before, "RT from the pot comes back to the stock's cell")
	await pad("Y")
	await pad("LT")
	check(view.side == "shop" and view.cursor.area == "pack", "LT from the pot comes back to the backpack")
	check(menu.hint_bar.shown.has("LT / RT %s" % GameData.text("hint_shop_pair")) and menu.hint_bar.shown.has("Y %s" % GameData.text("panel_pot")),
		"the hint bar says LT / RT Backpack / Stock and Y Hearth-Pot (%s)" % str(menu.hint_bar.shown))
	await _buyback()
	await pad("B")
	check(not menu.is_open() and not strip.shop_open, "(cleanup) B closes the menu and leaves the shop")

## The buyback is never saved: a reload (a new world) starts with it empty.
func _buyback_cleared_on_reload() -> void:
	strip.buyback.add(hero.state.new_item(Item.make_equip("wool_hood", "plain", 1)), 4)
	strip.save_game()
	strip.queue_free()
	await frames(3)
	strip = await make_strip(UI_SAVE, false, true)
	hero = strip.player
	view = strip.menu.inventory
	check(strip.buyback.entries.is_empty() and not FileAccess.get_file_as_string(UI_SAVE).contains("buyback"), "a reload clears the buyback (it is never saved)")

# --- S9: the Skills trees ------------------------------------------------------------------------------

func _s9_skills() -> void:
	var menu := strip.menu
	var st := hero.state
	var sv := menu.skills
	st.level = 8
	st.skill_points = 3
	await pad("Start")
	await pad("RB", 2)
	check(menu.tabs.current_tab == GameMenu.TAB_SKILLS and sv.active, "(setup) RB twice: the Skills tab")
	var ids: Array = []
	for t: Dictionary in sv.trees():
		for n: Dictionary in t.nodes:
			ids.append(n.id)
	var later := ids.filter(func(i: String) -> bool: return sv.node_state(i) == "later")
	check(sv.trees().size() == 3 and ids.size() == 30 and later.size() == 18, "3 trees, 30 nodes, the 18 not yet in the game locked as later")
	var rows_ok := true
	for t: Dictionary in sv.trees():
		for n: Dictionary in t.nodes:
			rows_ok = rows_ok and int(n.row) >= 0 and int(n.row) < 6 and int(n.col) >= 0 and int(n.col) < 2
	check(rows_ok and Array(sv.layout.gates).map(func(g: Variant) -> int: return int(g)) == [1, 6, 12, 18, 24, 30], "6 rows at the gates 1, 6, 12, 18, 24, 30, two nodes a row at most")
	# Owner playtest 2026-12-01: a locked node says "Unlocks at level n", whole (no ellipsis), and not "you are level".
	var lock_text := GameData.text("skills_gate_node") % 30
	var lock_w := UiSkin.font().get_string_size(lock_text, HORIZONTAL_ALIGNMENT_LEFT, -1, mini(UiSkin.fs(14), 17)).x
	check(lock_text == "Unlocks at level 30" and lock_w <= SkillsView.NODE.x - 40 and not GameData.text("skills_gate_line").contains("you are"),
		"a locked node reads \"%s\" and fits (%.0f of %.0f px)" % [lock_text, lock_w, SkillsView.NODE.x - 40])
	# A places a point; the d-pad moves across nodes; up from the top row reaches the slot bar.
	sv.set_cursor("vein", "leech_bolt")
	await pad("down")
	check(sv.cursor.key == "open_vein", "the d-pad moves down the Vein tree to Open Vein")
	await pad("right")
	check(sv.cursor.key == "heartburst", "and right to Heartburst")
	var r0 := st.placed_rank("heartburst")
	await pad("A")
	check(st.placed_rank("heartburst") == r0 + 1 and st.skill_points == 2, "A places a point in Heartburst")
	# S9.1: LT / RT jump trees and come back to the same node.
	await pad("RT")
	check(sv.cursor.zone == "clot", "S9.1 RT jumps to the Clot tree")
	await pad("RT")
	check(sv.cursor.zone == "choir", "and on to the Thrall Choir")
	await pad("LT", 2)
	check(sv.cursor.zone == "vein" and sv.cursor.key == "heartburst", "LT twice comes back to Vein, to Heartburst")
	# S9.2: X on Heartburst, then RB: it is on slot RB and the HUD agrees.
	await pad("X")
	check(sv.prompt == "heartburst" and menu.hint_bar.shown.any(func(h: String) -> bool: return h.contains(GameData.text("hint_press_slot"))), "S9.2 X asks for a slot's button")
	await pad("RB")
	var rb := CharacterState.SLOT_ACTIONS.find("skill_3")
	await frames(3)
	check(sv.prompt == "" and st.slots[rb] == "heartburst" and menu.tabs.current_tab == GameMenu.TAB_SKILLS, "RB puts Heartburst on the RB slot (and does not switch tabs)")
	check((strip.hud._slots[rb][1] as Label).text == GameData.skill_name("heartburst"), "the HUD's action bar agrees")
	await pad("X")
	await pad("B")
	check(sv.prompt == "" and menu.is_open(), "B cancels the prompt (the menu stays open)")
	# A on a slot opens the list; the d-pad and A pick from it.
	sv.set_cursor("slots", 4)
	await pad("A")
	check(sv.chooser == 4 and menu._choosing == 4, "A on a slot opens the list")
	sv.chooser_at = sv.chooser_options.find("leech_bolt")
	await pad("A")
	check(sv.chooser == -1 and st.slots[4] == "leech_bolt", "A picks from it")
	# S9.3: refused in combat, with the message.
	var foe: Enemy = strip.crowd.spawn_enemy(load("res://data/enemies/hollowed.tres"), hero.global_position + Vector3(3, 0, 0), {"level": 1, "aggro": true})
	hero.in_combat()
	sv.set_cursor("vein", "heartburst")
	var before: Array = st.slots.duplicate()
	await pad("X")
	await pad("Y")
	check(st.slots == before and menu.last_message == GameData.text("msg_in_combat"), "S9.3 in combat a slot change is refused (%s)" % menu.last_message)
	strip.crowd.enemies.erase(foe)
	foe.queue_free()
	# The mouse: right click a skill, then click a slot.
	hero._combat_t = -100.0
	await pad("B")
	check(not menu.is_open(), "(cleanup) B closes the menu")

# --- S10: accessibility options --------------------------------------------------------------------------

static func _no_overlap(rects: Array) -> bool:
	for i in rects.size():
		for j in range(i + 1, rects.size()):
			if (rects[i] as Rect2).grow(-0.5).intersects((rects[j] as Rect2).grow(-0.5)):
				return false
	return true

func _s10_options() -> void:
	var menu := strip.menu
	var st := hero.state
	await pad("Start")
	await pad("LB")
	check(menu.tabs.current_tab == GameMenu.TAB_OPTIONS, "(setup) LB to Options")
	var ov := menu.options
	ov.set_page("interface")
	ov.set_cursor("rows", "interface/text_size")
	await pad("A", 2)
	check(is_equal_approx(Tuning.text_size, 1.5) and is_equal_approx(UiSkin.text_scale, 1.5) and ov.value_text(ov.row("interface/text_size"), Settings.get_value("interface", "text_size")) == "150%",
		"A on Text size steps 100 -> 125 -> 150%% (%s)" % str(Settings.get_value("interface", "text_size")))
	check(UiSkin.theme().default_font_size == 27, "body text is 27 px at 150%% (%d)" % UiSkin.theme().default_font_size)
	# S10.1: at 150% the compare table scrolls with RS and nothing overlaps.
	st.backpack.clear()
	for sl: String in st.equipment.keys():
		st.unequip(sl)
	var steaming := st.new_item(Item.make_equip("gutting_lancet", "magic", 4, 1))
	steaming.affixes = [{"id": "steaming", "rank": 0, "value": 7}]
	steaming.socketed.append(Item.make("cinder", "smoor"))
	st.level = 12
	st.equip(steaming, "main_hand")
	var bf := st.new_item(Item.make_equip("gutting_lancet", "plain", 4, 2))
	var rng := RandomNumberGenerator.new()
	rng.seed = 3
	Forging.insert(bf, Item.make("cinder", "tallow"), rng)
	Forging.insert(bf, Item.make("cinder", "soot"), rng)
	st.backpack.place(bf, Vector2i(0, 0))
	await pad("RB")
	view.set_compare(true)
	view.set_cursor("pack", Vector2i(0, 0))
	await frames(4)
	check(view.card.showing_compare and view.card.max_scroll() > 0.0, "S10.1 at 150%% the compare table is taller than the card (it scrolls: %.0f px)" % view.card.max_scroll())
	check(_no_overlap(view.card.cells_drawn) and view.card.cells_drawn.size() >= 16, "and no two of its cells overlap (%d cells)" % view.card.cells_drawn.size())
	await _rs(1.0, 30)
	check(view.card.scroll > 0.0, "RS scrolls it (%.0f px)" % view.card.scroll)
	await frames(3)
	var bar := Rect2(Vector2.ZERO, menu.hint_bar.size)
	check(_no_overlap(menu.hint_bar.entry_rects) and menu.hint_bar.entry_rects.all(func(r: Rect2) -> bool: return bar.encloses(r)),
		"the hint bar's %d hints fit and do not overlap" % menu.hint_bar.entry_rects.size())
	check(_no_overlap(view.status_rects) and view.status_rects.size() == 8, "the status strip's 8 cells do not overlap")
	view.set_compare(false)
	# S10.2: PlayStation glyphs: every hint changes.
	await frames(3)
	var xbox := menu.hint_bar.shown.duplicate()
	menu.set_glyph_set("playstation")
	await frames(3)
	var ps := menu.hint_bar.shown
	var changed := 0
	var could := 0
	for i in mini(xbox.size(), ps.size()):
		var g: String = xbox[i].get_slice(" ", 0)
		if Bindings.PLAYSTATION.has(g):
			could += 1
			if ps[i] != xbox[i]:
				changed += 1
	check(could > 0 and changed == could and ps.any(func(h: String) -> bool: return h.begins_with("✕") or h.begins_with("□")),
		"S10.2 PlayStation glyphs: every face, shoulder, trigger and Start hint changes (%d of %d: %s)" % [changed, could, str(ps)])
	check(Bindings.label("inv_select", true) == "✕" and Bindings.label("menu_next_tab", true) == "R1" and Bindings.label("inv_select", false) == "Enter",
		"the bindings read ✕ / R1 on the pad, keys unchanged")
	menu.set_glyph_set("xbox")
	# Rarity letters off.
	await pad("LB")
	menu.options.set_page("interface")
	menu.options.set_cursor("rows", "interface/rarity_letters")
	await pad("A")
	check(not Tuning.rarity_letters and not ItemMarks.letters, "A on Rarity letters turns the corner letters off")
	await pad("A")
	check(ItemMarks.letters, "and on again")
	menu.set_text_size(1.0)
	check(is_equal_approx(UiSkin.text_scale, 1.0), "(cleanup) back to 100%")
	await pad("B")

# --- Vendor buyback (owner 2026-11-30) ---------------------------------------------------------------------

func _buyback() -> void:
	var menu := strip.menu
	var st := hero.state
	var bb := strip.buyback
	bb.clear()
	st.backpack.clear()
	check(Array(view.tab_order()) == ["shop", "buyback", "pot"], "the shop's tabs: the stock, Buyback, the Hearth-Pot")
	# Sell a socketed Forging lancet with X: it appears first in the buyback, at the gold paid.
	var bf := st.new_item(Item.make_equip("gutting_lancet", "plain", 4, 2))
	var rng := RandomNumberGenerator.new()
	rng.seed = 5
	Forging.insert(bf, Item.make("cinder", "tallow"), rng)
	Forging.insert(bf, Item.make("cinder", "soot"), rng)
	var before := bf.to_dict()
	st.backpack.place(bf, Vector2i(0, 0))
	await pad("LT")
	view.set_cursor("pack", Vector2i(0, 0))
	var g0 := st.gold
	await pad("X")
	var paid := st.gold - g0
	check(not st.backpack.has(bf) and bb.entries.size() == 1 and bb.entries[0].item == bf and bb.price_of(bf) == paid and paid == Vendor.sell_price(bf),
		"X sells the Banked Fire lancet (+%d gold) and it goes to the top of the buyback" % paid)
	# RT: the stock; RT again: the Buyback tab, where A buys it back for the same gold: the identical item.
	await pad("RT")
	check(view.side == "shop", "RT goes to the stock")
	await pad("RT")
	check(view.side == "buyback" and view.cursor.area == "side", "RT again goes to the Buyback tab")
	view.set_cursor("side", bb.grid.pos_of(bf))
	await frames(3)
	check(_card_has(GameData.text("tip_price_buy_back") % paid) and menu.hint_bar.shown.has("A %s" % GameData.text("hint_buy_back")), "its card and hints say Buy back for %d" % paid)
	var g1 := st.gold
	await pad("A")
	check(st.backpack.has(bf) and st.gold == g1 - paid and bb.entries.is_empty(), "A buys it back for the same %d gold" % paid)
	check(bf.to_dict() == before and bf.forging == "banked_fire" and bf.socketed.size() == 2, "the very item: Forging, sockets and Cinders unchanged")
	await pad("LT")
	check(view.cursor.area == "pack", "LT goes back to the backpack")
	await pad("RT")
	check(view.side == "buyback", "and RT returns to the vendor panel last used (the Buyback)")
	# Cap 12, newest first; refusals.
	for i in 14:
		var it := st.new_item(Item.make_equip("wool_hood", "plain", 1))
		it.fine = i
		bb.add(it, 3 + i)
	check(bb.entries.size() == Buyback.CAP and int(bb.entries[0].price) == 16 and int(bb.entries[-1].price) == 5, "it keeps the last 12 sold, newest first")
	st.gold = 0
	var top: Item = bb.entries[0].item
	view.set_cursor("side", bb.grid.pos_of(top))
	await pad("A")
	check(bb.entries.size() == Buyback.CAP and view.last_message == GameData.text("msg_no_gold"), "without the gold it is refused, as the shop refuses (%s)" % view.last_message)
	st.gold = 1000
	for y in st.backpack.height:
		for x in st.backpack.width:
			st.backpack.place(st.new_item(Item.make("cinder", "soot")), Vector2i(x, y))
	await pad("A")
	check(bb.entries.size() == Buyback.CAP and view.last_message == GameData.text("msg_no_room"), "with no room in the backpack too")
	st.backpack.clear()
	await _mouse_event(view.side_tab_rect("shop").get_center(), MOUSE_BUTTON_LEFT)
	await _mouse_event(view.side_tab_rect("buyback").get_center(), MOUSE_BUTTON_LEFT)
	check(view.side == "buyback", "a click on the Buyback tab opens it")
	await _mouse_event(view.item_rect("side", top).get_center(), MOUSE_BUTTON_LEFT)
	check(st.backpack.has(top) and st.gold == 1000 - 16, "and a click on an item buys it back")
# --- S8: the Character sheet ---------------------------------------------------------------------------

func _hold_a(n: int) -> void:
	var b := InputEventJoypadButton.new()
	b.button_index = JOY_BUTTON_A
	b.pressed = true
	b.pressure = 1.0
	b.device = DEVICE
	Input.parse_input_event(b)
	await frames(n)
	var u := b.duplicate() as InputEventJoypadButton
	u.pressed = false
	u.pressure = 0.0
	Input.parse_input_event(u)
	await frames(2)

func _s8_character() -> void:
	var menu := strip.menu
	var st := hero.state
	var cv := menu.character
	st.stat_points = 12
	await pad("Start")
	await pad("RB")
	check(menu.tabs.current_tab == GameMenu.TAB_CHARACTER and cv.active and get_tree().paused, "(setup) RB to the Character tab")
	var b := cv.get_global_rect().position
	check(Rect2(CharacterView.SURVIVAL.position + b, CharacterView.SURVIVAL.size) == Rect2(32, 210, 600, 620)
		and Rect2(CharacterView.OFFENCE.position + b, CharacterView.OFFENCE.size) == Rect2(656, 210, 640, 620)
		and Rect2(CharacterView.ATTRS.position + b, CharacterView.ATTRS.size) == Rect2(1320, 210, 568, 400), "the zones sit where §5.3 puts them (Attributes 60 px shorter for Respec)")
	await frames(2)
	check(cv.respec_bottom > CharacterView.RESPEC.position.y and cv.respec_bottom <= CharacterView.RESPEC.end.y - 8.0, "the Respec text, body size, fits its box (ends at %.0f of %.0f)" % [cv.respec_bottom, CharacterView.RESPEC.end.y])
	cv.set_cursor("attr", "strength")
	await pad("down", 2)
	check(cv.cursor.key == "vitality", "the d-pad walks the attribute rows to Vitality")
	# S8.2: hold A on Vitality: points go in steadily, pause at each 5, stop at 0.
	var v0 := int(st.stats.vitality)
	await _hold_a(90)
	check(int(st.stats.vitality) == v0 + 5 and st.stat_points == 7, "S8.2 holding A places points steadily and pauses at 5 (%d placed)" % (int(st.stats.vitality) - v0))
	await _hold_a(10)
	check(int(st.stats.vitality) == v0 + 6, "a short press places one")
	await _hold_a(200)
	check(st.stat_points == 1 and int(st.stats.vitality) == v0 + 11, "holding again places 5 more and pauses (%d left)" % st.stat_points)
	await _hold_a(200)
	check(st.stat_points == 0 and int(st.stats.vitality) == v0 + 12, "and the next hold stops at 0 points (%d left)" % st.stat_points)
	await _hold_a(30)
	check(int(st.stats.vitality) == v0 + 12, "with no points A places nothing")
	# S8.3: LT / RT jump between the Attributes and Offence columns, each remembering its row.
	await pad("RT")
	check(cv.cursor.zone == "offence", "S8.3 RT jumps to the Offence column")
	await pad("down")
	var off_key: Variant = cv.cursor.key
	await pad("LT")
	check(cv.cursor.zone == "attr" and cv.cursor.key == "vitality", "LT jumps back to Attributes, to Vitality")
	await pad("RT")
	check(cv.cursor.zone == "offence" and cv.cursor.key == off_key, "and RT back to the Offence row it left (%s)" % str(off_key))
	check(cv.offence_ids()[0] == st.slots[0] and CharacterView.skill_line("leech_bolt", hero).contains("gear ×"), "Offence lists the slotted skills first, in slot order, with their numbers")
	check(menu.hint_bar.shown.has("LT / RT %s" % GameData.text("hint_columns")), "the hint bar names the column jump")
	# The mouse: a click on a row's + places a point.
	st.stat_points = 1
	await _mouse_event(cv.attr_rect(3).get_center() + cv.position, MOUSE_BUTTON_LEFT)
	check(st.stat_points == 0 and cv.cursor.key == "spirit", "a click on Spirit's row places a point there")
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

# --- The M+KB pass (owner 2026-12-03) ---------------------------------------------------------------------------------

func _mouse_button(c: Control, local: Vector2, pressed: bool, button := MOUSE_BUTTON_LEFT) -> void:
	var gp := c.get_global_transform_with_canvas() * local
	var m := InputEventMouseMotion.new()
	m.position = gp
	m.global_position = gp
	Input.parse_input_event(m)
	await frames(1)
	var b := InputEventMouseButton.new()
	b.button_index = button
	b.pressed = pressed
	b.position = gp
	b.global_position = gp
	Input.parse_input_event(b)
	await frames(2)

func _kbm_pass() -> void:
	var menu := strip.menu
	var st := hero.state
	if menu.is_open():
		menu.close()
	await frames(2)
	hero.device = Player.Device.KBM
	check(strip.hud.visible and (strip.rig.camera.cull_mask & GameWorld.SIGN_LAYER) != 0, "(setup) the HUD and world signs show in play")
	menu.open_inventory("pot")
	await frames(3)
	check(not strip.hud.visible and (strip.rig.camera.cull_mask & GameWorld.SIGN_LAYER) == 0,
		"M+KB: the open menu hides the HUD (its skill bar peeked under the hint bar) and the world's floating text")
	st.backpack.clear()
	var lancet := st.new_item(Item.make_equip("gutting_lancet", "plain", 1, 2))
	st.backpack.place(lancet, Vector2i(0, 0))
	await frames(2)
	var cell := func(c: Vector2i) -> Vector2: return InventoryView.PACK_ORIGIN + (Vector2(c) + Vector2(0.5, 0.5)) * InventoryView.C
	# Drag and drop: press on the lancet, let go three cells to the right.
	await _mouse_button(view, cell.call(Vector2i(0, 0)), true)
	check(view.held == lancet, "M+KB: a press on an item picks it up")
	await _mouse_button(view, cell.call(Vector2i(3, 0)), false)
	check(view.held == null and st.backpack.pos_of(lancet) == Vector2i(3, 0), "M+KB: letting go over another cell drops it there (drag and drop; at %s)" % str(st.backpack.pos_of(lancet)))
	# Click, move, click still works (a release where it was picked up keeps it in hand).
	await _mouse_at(view, cell.call(Vector2i(3, 0)), MOUSE_BUTTON_LEFT)
	check(view.held == lancet, "M+KB: a click still picks up and keeps the item in hand")
	# A click on a panel with nothing under it never throws the item down; a right click puts it back.
	await _mouse_at(view, InventoryView.CARD_RECT.get_center(), MOUSE_BUTTON_LEFT)
	check(view.held == lancet, "M+KB: a click on the card panel with an item in hand does not drop it")
	await _mouse_at(view, cell.call(Vector2i(6, 2)), MOUSE_BUTTON_RIGHT)
	check(view.held == null and st.backpack.pos_of(lancet) == Vector2i(3, 0) and strip.ground.count() == 0,
		"M+KB: a right click with an item in hand puts it back where it came from (not on the ground)")
	# The hint bar on keyboard and mouse: the pot's Stoke on F, no key-plus-click pairs, the recipe line only once.
	view.set_cursor("pack", Vector2i(9, 3))
	await frames(3)
	var shown := menu.hint_bar.shown
	check(shown.has("F %s" % GameData.text("hint_stoke")) and shown.has("R %s" % GameData.text("hint_recipes"))
		and not shown.any(func(e: String) -> bool: return e.contains(" / LMB") or e.contains("Click ") or e.contains("Delete")),
		"M+KB: hints read F Stoke, R Recipes, and never pair a key with a click (%s)" % str(shown))
	menu.close()
	await frames(2)
	check(strip.hud.visible and (strip.rig.camera.cull_mask & GameWorld.SIGN_LAYER) != 0, "M+KB: closing the menu brings the HUD and the signs back")
	# The game cursor: four looks drawn in code, each with something in it, sized to the window.
	var ok := true
	for shape: int in [Input.CURSOR_ARROW, Input.CURSOR_POINTING_HAND, Input.CURSOR_CROSS, Input.CURSOR_DRAG]:
		var img := GameCursor.image(shape, 32, GameCursor.COLORS.ember)
		ok = ok and img.get_width() == 32 and not img.is_invisible()
	check(ok and GameCursor.size_for(1080) == 32 and GameCursor.size_for(1440) == 43 and GameCursor.size_for(2160) == 64,
		"M+KB: the game cursor's four looks draw, 32 px at 1080p up to 64 px at 4K")
	menu.set_cursor_color("frost")
	check(Tuning.cursor_color == "frost" and Settings.get_value("interface", "cursor_color") == "frost",
		"M+KB: the cursor colour is a setting (Options > Interface) and reaches Tuning")
	var row_ok := false
	for r: Dictionary in menu.options.rows_for("interface"):
		row_ok = row_ok or str(r.get("id", r.get("key", ""))) == "interface/cursor_color"
	check(row_ok, "M+KB: Options > Interface has a Cursor colour row")
	Settings.set_value("interface", "cursor_size", 1.5)
	check(is_equal_approx(Tuning.cursor_size, 1.5) and GameCursor.size_for(1080) == 48 and GameCursor.size_for(2160) == 96,
		"M+KB: the cursor size option scales it (150%: 48 px at 1080p, 96 px at 4K)")
	Settings.set_value("interface", "cursor_size", 1.0)
	menu.set_cursor_color("ember")
	strip.update_cursor()
	check(strip.cursor_shape == Input.CURSOR_ARROW, "M+KB: over open ground the world cursor is the pointer")
	hero.device = Player.Device.PAD
