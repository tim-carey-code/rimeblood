extends "res://tools/tests/test_base.gd"
## The inventory on a gamepad (M1b's named risk), driven only through the real input actions a controller
## sends: Start opens it, the d-pad / stick moves the cursor, A picks up and places, X is the quick move
## (equip, stash, sell), Y stokes or drinks, B puts back and closes, LT / RT switch the side panel, LB / RB the
## tabs. Every pad press is sent as all the actions that button is bound to (A is also the basic attack, X
## Leech Bolt, B the dodge), so the test also proves the menu keeps them from play. Then the same with the
## mouse. Uses only user://test_* saves. Run:
##   godot --headless --audio-driver Dummy --fixed-fps 60 --path . res://tools/tests/test_inventory.tscn

const SAVE := "user://test_inventory_save.json"
## The test's own controller: real joypad events from a device id no physical pad has, matched by copies of the
## project's joypad bindings made for that device only (test_base strips the all-devices ones, so a pad plugged
## into this PC still cannot steer the test). One press is one event, exactly as a controller sends it.
const DEVICE := 7
const BUTTONS := {"A": JOY_BUTTON_A, "B": JOY_BUTTON_B, "X": JOY_BUTTON_X, "Y": JOY_BUTTON_Y, "LB": JOY_BUTTON_LEFT_SHOULDER,
	"RB": JOY_BUTTON_RIGHT_SHOULDER, "Start": JOY_BUTTON_START, "Back": JOY_BUTTON_BACK, "R3": JOY_BUTTON_RIGHT_STICK,
	"up": JOY_BUTTON_DPAD_UP, "down": JOY_BUTTON_DPAD_DOWN, "left": JOY_BUTTON_DPAD_LEFT, "right": JOY_BUTTON_DPAD_RIGHT}
const AXES := {"LT": JOY_AXIS_TRIGGER_LEFT, "RT": JOY_AXIS_TRIGGER_RIGHT}

var strip: Strip
var hero: Player
var view: InventoryView

## Copies the project's joypad bindings (project.godot, written by tools/setup_input.gd) for DEVICE.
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

## `hold` frames between the press and the release (a hold of X drops).
func pad(button: String, times := 1, hold := 0) -> void:
	for t in times:
		for pressed in [true, false]:
			if not pressed and hold > 0:
				await frames(hold)
			var e: InputEvent
			if AXES.has(button):
				var m := InputEventJoypadMotion.new()
				m.axis = AXES[button]
				m.axis_value = 1.0 if pressed else 0.0
				e = m
			else:
				var b := InputEventJoypadButton.new()
				b.button_index = BUTTONS[button]
				b.pressed = pressed
				b.pressure = 1.0 if pressed else 0.0
				e = b
			e.device = DEVICE
			Input.parse_input_event(e)
			await frames(2)

## The sound slots played since the last call (the feel's log; under the Dummy driver nothing is heard).
func heard() -> Array:
	var log: Array = strip.feel.sfx_log.duplicate()
	strip.feel.sfx_log.clear()
	return log

func at() -> Variant:
	return view.cursor.key

func run() -> void:
	CharacterState.delete_save(SAVE)
	bind_test_pad()
	strip = await make_strip(SAVE, false, true)
	hero = strip.player
	var st := hero.state
	st.level = 4
	st.gold = 500
	view = strip.menu.inventory
	var lancet := st.new_item(Item.make_equip("gutting_lancet", "plain", 1, 2))
	var hood := st.new_item(Item.make_equip("wool_hood", "plain", 1))
	var tallow := st.new_item(Item.make("cinder", "tallow"))
	var soot := st.new_item(Item.make("cinder", "soot"))
	st.backpack.place(lancet, Vector2i(0, 0))
	st.backpack.place(hood, Vector2i(2, 0))
	st.backpack.place(tallow, Vector2i(4, 0))
	st.backpack.place(soot, Vector2i(5, 0))
	var casts0 := int(hero.skills.used.get("leech_bolt", 0)) + int(hero.skills.used.get("basic_attack", 0))
	var dodges0 := hero.dodges

	heard()
	await pad("Start")
	check(strip.menu.is_open() and strip.menu.tabs.current_tab == GameMenu.TAB_INVENTORY and get_tree().paused, "Start opens the inventory (it pauses the game, owner 2026-11-30)")
	check(heard().has("ui_open"), "sound: opening the menu plays ui_open")
	check(strip.feel._players.all(func(p: AudioStreamPlayer) -> bool: return p.can_process()), "the sound players still run while the menu pauses the game")
	check(view.cursor.area == "pack" and at() == Vector2i(0, 0), "the cursor starts on the backpack's first cell")
	# Move: right steps one cell (the lancet is 1 wide), then onto the hood.
	await pad("right")
	check(at() == Vector2i(1, 0), "d-pad right moves the cursor one cell")
	await pad("right")
	check(view.cursor_item() == hood, "and onto the hood")
	await pad("right")
	check(at() == Vector2i(4, 0), "moving right off a 2-wide item skips its second column")
	await pad("left", 2)
	check(at() == Vector2i(1, 0), "left skips back over it too")
	# Pick up and place.
	await pad("right")
	await pad("A")
	check(view.held == hood and not st.backpack.has(hood), "A picks the hood up")
	check(heard().has("ui_pickup"), "sound: picking up in the grid plays ui_pickup")
	await pad("down", 2)
	await pad("A")
	check(view.held == null and st.backpack.pos_of(hood) == Vector2i(2, 2), "A places it where the cursor is (2, 2)")
	check(heard().has("ui_place"), "sound: placing plays ui_place")
	# Equip with X, then take it off and put it back with B.
	await pad("X")
	check(st.equipment.get("helm", null) == hood and not st.backpack.has(hood), "X equips the hood")
	check(heard().has("ui_equip"), "sound: equipping plays ui_equip")
	for i in 6:
		await pad("up")
	check(view.cursor.area == "doll", "up from the backpack reaches the paper doll (%s)" % str(view.cursor.key))
	for i in 8:
		if view.cursor.area != "doll" or view.cursor.key == "helm":
			break
		var k: String = view.cursor.key
		await pad("up" if DOLL_ROW.get(k, 0) > 0 else ("right" if InventoryView.doll_rect(k).get_center().x < InventoryView.doll_rect("helm").get_center().x else "left"))
	check(view.cursor.key == "helm", "the cursor walks the doll to the helm")
	await pad("A")
	check(view.held == hood and not st.equipment.has("helm"), "A on the helm slot takes the hood off into the hand")
	await pad("B")
	check(view.held == null and st.equipment.get("helm", null) == hood and strip.menu.is_open(), "B puts it back on (and does not close the menu)")
	# Socket: Tallow then Soot into the lancet gives Banked Fire.
	await _walk_to_pack(Vector2i(4, 0))
	await pad("A")
	check(view.held == tallow, "A picks up the Tallow")
	await _walk_to_pack(Vector2i(0, 0))
	await pad("A")
	check(view.held == null and lancet.socketed.size() == 1 and lancet.socketed[0] == tallow, "A on the lancet sockets it")
	check(heard().has("ui_socket"), "sound: socketing plays ui_socket")
	await _walk_to_pack(Vector2i(5, 0))
	await pad("A")
	await _walk_to_pack(Vector2i(0, 1))
	await pad("A")
	check(lancet.forging == "banked_fire", "then the Soot: Banked Fire forms (%s)" % view.last_message)
	await _walk_to_pack(Vector2i(0, 0))
	await pad("X")
	check(st.equipment.get("main_hand", null) == lancet and st.backpack.items().any(func(i: Item) -> bool: return i.id == "gutting_lancet"),
		"X wields Banked Fire; the old lancet goes to the backpack")
	# The Hearth-Pot: three Soot in, Y stokes.
	for i in 3:
		st.backpack.place(st.new_item(Item.make("cinder", "soot")), Vector2i(6 + i, 3))
	await _walk_to_pack(Vector2i(6, 3))
	await pad("X")
	await _walk_to_pack(Vector2i(7, 3))
	await pad("X")
	await _walk_to_pack(Vector2i(8, 3))
	await pad("X")
	check(st.pot.count() == 3 and view.side == "pot", "X moves Cinders into the Hearth-Pot")
	heard()
	await pad("Y")
	check(st.pot.count() == 1 and (st.pot.items()[0] as Item).id == "peat", "Y stokes: 3 Soot become a Peat")
	check(heard().has("ui_stoke"), "sound: stoking plays ui_stoke")
	await pad("Y")
	check(heard().has("ui_error"), "sound: stoking nothing (one Peat) plays ui_error")
	await pad("left", 12)
	check(view.cursor.area == "side" or view.cursor.area == "stoke", "left from the backpack's edge reaches the side panel (column A, UI overhaul S2)")
	if view.cursor.area == "stoke":
		await pad("up")
	view.set_cursor("side", Vector2i(0, 0))
	await pad("X")
	check(st.pot.count() == 0 and st.backpack.items().any(func(i: Item) -> bool: return i.id == "peat"), "X brings the Peat back to the backpack")
	heard()
	await pad("B")
	check(not strip.menu.is_open(), "B closes the menu when nothing is held")
	check(heard().has("ui_close"), "sound: closing the menu plays ui_close")
	await frames(10)
	check(int(hero.skills.used.get("leech_bolt", 0)) + int(hero.skills.used.get("basic_attack", 0)) == casts0 and hero.dodges == dodges0,
		"no A, X or B press inside the menu attacked, cast or dodged in the game")

	# The stash: open it at the stash, X moves things over and back, A places inside it.
	heard()
	strip.open_stash()
	await frames(2)
	check(strip.menu.is_open() and view.side == "stash", "the stash opens beside the backpack")
	check(heard().has("ui_chest_open"), "sound: opening the stash plays ui_chest_open")
	var peat: Item = st.backpack.items().filter(func(i: Item) -> bool: return i.id == "peat")[0]
	await _walk_to_pack(st.backpack.pos_of(peat))
	await pad("X")
	check(st.stash.has(peat), "X stashes the Peat")
	heard()
	await pad("RT")
	check(view.side == "pot", "RT switches the side panel (to the Hearth-Pot)")
	check(heard().has("ui_tab"), "sound: switching a panel plays ui_tab")
	await pad("LT")
	check(view.side == "stash", "LT switches it back")
	view.set_cursor("side", st.stash.pos_of(peat))
	await pad("A")
	await pad("down", 3)
	await pad("right", 2)
	await pad("A")
	check(st.stash.pos_of(peat) == Vector2i(2, 3), "A moves it inside the stash (to %s)" % str(st.stash.pos_of(peat)))
	heard()
	await pad("B")
	check(heard().has("ui_chest_close"), "sound: leaving the stash plays ui_chest_close")

	# The smith: sell with X, buy with A, side panels with LT / RT.
	strip.open_shop()
	await frames(2)
	check(view.side == "shop" and strip.shop_open, "Brannoc's stock opens beside the backpack")
	view.set_cursor("pack", Vector2i(2, 1))
	await pad("RT")
	check(view.cursor.area == "side", "RT focuses vendor stock")
	view.set_cursor("side", Vector2i(1, 1))
	await pad("LT")
	check(view.cursor.area == "pack" and view.cursor.key == Vector2i(2, 1), "LT restores backpack focus")
	await pad("RT")
	check(view.cursor.area == "side" and view.cursor.key == Vector2i(1, 1), "RT restores vendor focus")
	await pad("Y")
	check(view.side == "pot", "Y keeps the Hearth-Pot reachable from the shop")
	await pad("LT")
	check(view.side == "shop" and view.cursor.area == "pack", "LT returns from the pot to the backpack")
	var socketed := Item.make_equip("gutting_lancet")
	var plain := Item.make_equip("gutting_lancet")
	socketed.sockets = 2
	socketed.socketed.append(Item.make("cinder", "soot"))
	check(InventoryView.comparison_deltas(socketed, plain).get("damage_pct") == 6.0, "comparison includes socket bonuses")
	check(InventoryView.comparison_deltas(plain, socketed).get("damage_pct") == -6.0, "comparison shows removed bonuses")
	var old: Item = st.backpack.items().filter(func(i: Item) -> bool: return i.id == "gutting_lancet")[0]
	var g0 := st.gold
	await _walk_to_pack(st.backpack.pos_of(old))
	await pad("X")
	check(not st.backpack.has(old) and st.gold == g0 + Vendor.sell_price(old), "X sells the old lancet (+%d gold)" % Vendor.sell_price(old))
	check(heard().has("ui_gold"), "sound: selling plays ui_gold")
	view.set_cursor("side", Vector2i(0, 0))
	var g1 := st.gold
	var offered := strip.vendor.guaranteed
	await pad("A")
	check(st.gold == g1 - 150 and st.backpack.has(offered), "A on the 2-socket lancet buys it for 150")
	check(strip.vendor.guaranteed != offered and strip.vendor.guaranteed.sockets == 2, "and Brannoc has another")
	# Hold an item over the shop: A sells it.
	await _walk_to_pack(st.backpack.pos_of(offered))
	await pad("A")
	view.set_cursor("side", Vector2i(5, 5))
	var g2 := st.gold
	await pad("A")
	check(view.held == null and st.gold == g2 + Vendor.sell_price(offered), "a held item placed on his stock is sold")
	# Drop: hold something and press X.
	var drops0 := strip.ground.count()
	var hood2 := st.new_item(Item.make_equip("wool_hood"))
	st.backpack.place(hood2, Vector2i(8, 0))
	await _walk_to_pack(Vector2i(8, 0))
	await pad("A")
	await pad("X")
	check(view.held == null and strip.ground.count() == drops0 + 1, "with an item held, X drops it on the ground")
	await _mouse_event(view.side_tab_rect("pot").get_center(), MOUSE_BUTTON_LEFT)
	check(view.side == "pot", "a click on the Hearth-Pot's name switches the side panel")
	await _mouse_event(view.side_tab_rect("shop").get_center(), MOUSE_BUTTON_LEFT)
	check(view.side == "shop", "a click on Brannoc's name switches back")
	await pad("LB")
	check(strip.menu.tabs.current_tab == GameMenu.TAB_OPTIONS and get_tree().paused, "LB goes to the previous tab (Options, which pauses)")
	await pad("RB")
	check(strip.menu.tabs.current_tab == GameMenu.TAB_INVENTORY and get_tree().paused, "RB comes back to the inventory (still paused)")
	await pad("B")
	check(not strip.shop_open and not strip.menu.is_open(), "closing the menu leaves the shop")

	await _pad_drop()
	await _mouse()
	CharacterState.delete_save(SAVE)

## M4a owner playtest: no pad button dropped an item. Owner 2026-12-03: R3 now sorts, so a hold of X drops the held or
## focused item at the hero's feet (a tap of X is still the quick move); it lands on the navmesh and shows whatever the filter.
func _pad_drop() -> void:
	var st := hero.state
	var junk := st.new_item(Item.make_equip("wool_hood", "plain", 1))
	st.backpack.clear()
	st.backpack.place(junk, Vector2i(6, 1))
	st.filter = "very_strict"
	strip.ground.preset = st.filter
	check(not LootFilter.decide(st.filter, junk, st.level).show, "(setup) the Very strict filter would hide this plain hood on the ground")
	var n0 := strip.ground.count()
	await pad("Start")
	await _walk_to_pack(Vector2i(6, 1))
	check(view.cursor_item() == junk, "(setup) the cursor is on the hood")
	var prev_helm: Item = st.equipment.get("helm", null)
	await pad("X", 1, 20)
	check(strip.ground.count() == n0 and st.equipment.get("helm") == junk, "letting go of X before the bar fills drops nothing: it is the quick move (equip)")
	st.unequip("helm")
	if prev_helm:
		st.backpack.remove(prev_helm)
		st.equip(prev_helm, "helm")
	check(st.backpack.place(junk, Vector2i(6, 1)) and st.backpack.count() == 1, "(setup) the hood back in the backpack, alone")
	await _walk_to_pack(Vector2i(6, 1))
	await pad("X", 1, 45)
	check(not st.backpack.has(junk) and view.held == null and strip.ground.count() == n0 + 1, "holding X drops the focused item from the backpack")
	var e: Dictionary = {}
	for x: Dictionary in strip.ground._entries:
		if x.item == junk:
			e = x
	var nav := strip.get_world_3d().navigation_map
	var on_nav := NavigationServer3D.map_get_closest_point(nav, e.pos) if not e.is_empty() else Vector3.INF
	check(not e.is_empty() and Strip._flat_dist(e.pos, hero.global_position) < 1.2 and Strip._flat_dist(on_nav, e.pos) < 0.05,
		"it lands at the hero's feet, on the navmesh")
	check(not e.is_empty() and (e.node as Node3D).visible, "a drop by hand shows even where the filter hides that item")
	# Held: A picks up, holding X drops.
	var held_it := st.new_item(Item.make_equip("gutting_lancet", "plain", 1, 0))
	st.backpack.place(held_it, Vector2i(0, 0))
	await _walk_to_pack(Vector2i(0, 0))
	await pad("A")
	await pad("X", 1, 45)
	check(view.held == null and not st.backpack.has(held_it) and strip.ground.count() == n0 + 2, "holding X drops a held item too")
	# Owner 2026-12-03 (PR 42 review): a hold of X never drops worn gear: on the doll it is only the quick move.
	var worn: Item = st.equipment.get("main_hand", null)
	if worn == null:
		worn = st.new_item(Item.make_equip("gutting_lancet", "plain", 1, 0))
		st.equip(worn, "main_hand")
	st.backpack.clear()
	var n_worn := strip.ground.count()
	view.set_cursor("doll", "main_hand")
	await frames(2)
	check(view.hold_drop_target() == null and not view.hints().any(func(h: Array) -> bool: return str(h[1]) == GameData.text("hint_drop_feet_hold")),
		"on worn gear a hold of X offers no drop")
	await pad("X", 1, 45)
	check(strip.ground.count() == n_worn and st.backpack.has(worn) and st.equipment.get("main_hand", null) == null,
		"holding X on the worn lancet never drops it: it only goes to the backpack (the quick move)")
	st.backpack.remove(worn)
	st.equip(worn, "main_hand")
	# The keyboard: G twice (the first asks).
	var kb := st.new_item(Item.make_equip("mittens", "plain", 1))
	st.backpack.place(kb, Vector2i(4, 0))
	view.set_cursor("pack", Vector2i(4, 0))
	view.drop_action()
	check(st.backpack.has(kb) and view.drop_armed == kb and view.last_message.begins_with("G again"), "G once only asks (%s)" % view.last_message)
	view.drop_action()
	check(not st.backpack.has(kb) and strip.ground.count() == n0 + 3, "G twice drops it")
	for x: Dictionary in strip.ground._entries.duplicate():
		if x.item == kb:
			strip.ground.remove_entry(x)
	# The cap: 200 more drops fade the oldest, never the ones put down by hand.
	for i in 200:
		strip.ground.drop(null, 1, hero.global_position + Vector3(30, 0, 30), false)
	var kept := 0
	for x: Dictionary in strip.ground._entries:
		if x.item == junk or x.item == held_it:
			kept += 1
	check(kept == 2, "past the ground's cap the hand drops are kept (%d of 2)" % kept)
	await pad("B")
	check(not strip.menu.is_open(), "(setup) the menu closed")
	for x: Dictionary in strip.ground._entries.duplicate():
		if x.item != junk:
			strip.ground.remove_entry(x)
	await frames(10)
	await pad("A")
	await frames(5)
	check(st.backpack.has(junk), "A picks the dropped hood up again")
	st.filter = "default"
	strip.ground.preset = st.filter
	strip.ground.refilter()

## Rows on the doll above the backpack (for walking the cursor up to the helm).
const DOLL_ROW := {"gloves": 1, "boots": 1, "ring_l": 1, "ring_r": 1, "belt": 1, "main_hand": 1, "off_hand": 1, "body": 1, "amulet": 0, "helm": 0}

## Moves the cursor to a backpack cell (or onto the item covering it) with d-pad presses only.
func _walk_to_pack(cell: Vector2i) -> void:
	var bp := hero.state.backpack
	var target := bp.item_at(cell)
	for i in 40:
		if view.cursor.area == "pack" and (at() == cell or (target != null and bp.item_at(at()) == target)):
			return
		if view.cursor.area != "pack":
			await pad("down")
			continue
		var c: Vector2i = at()
		if c.y < cell.y:
			await pad("down")
		elif c.y > cell.y:
			await pad("up")
		elif c.x < cell.x:
			await pad("right")
		else:
			await pad("left")
	check(false, "the d-pad reaches backpack cell %s" % str(cell))

func _mouse_event(local: Vector2, button := MOUSE_BUTTON_NONE) -> void:
	var gp := view.get_global_rect().position + local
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

## The same grid with the mouse: hover moves the cursor, left click picks up and places, right click equips.
func _mouse() -> void:
	var st := hero.state
	var ring := st.new_item(Item.make_equip("ring", "magic", 1))
	ring.affixes = [{"id": "of_marrow", "rank": 0, "value": 1}]
	st.backpack.clear()
	st.backpack.place(ring, Vector2i(3, 1))
	await press_key_action("inventory")
	check(strip.menu.is_open() and strip.menu.tabs.current_tab == GameMenu.TAB_INVENTORY, "I opens the inventory")
	await _mouse_event(InventoryView.PACK_ORIGIN + Vector2(3.5, 1.5) * InventoryView.C)
	check(view.cursor.area == "pack" and at() == Vector2i(3, 1), "hovering moves the cursor to the ring")
	await _mouse_event(InventoryView.PACK_ORIGIN + Vector2(3.5, 1.5) * InventoryView.C, MOUSE_BUTTON_LEFT)
	check(view.held == ring, "left click picks it up")
	await _mouse_event(InventoryView.PACK_ORIGIN + Vector2(7.5, 2.5) * InventoryView.C, MOUSE_BUTTON_LEFT)
	check(st.backpack.pos_of(ring) == Vector2i(7, 2), "left click places it")
	await _mouse_event(InventoryView.PACK_ORIGIN + Vector2(7.5, 2.5) * InventoryView.C, MOUSE_BUTTON_RIGHT)
	check(st.equipment.get("ring_l", null) == ring or st.equipment.get("ring_r", null) == ring, "right click wears it")
	await press_key_action("inventory")
	check(not strip.menu.is_open(), "I closes it again")

func press_key_action(action: String) -> void:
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
