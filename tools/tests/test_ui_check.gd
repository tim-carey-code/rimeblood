extends "res://tools/tests/test_base_m4a.gd"
## `tools/play.sh ui` (the UI overhaul's owner pad checks): the world started with `ui_check` gives a new level 11 hero,
## never saved, standing in Saltwick Hold between the stash and Brannoc with points unspent, gold and a kit that covers
## every check of S1-S7. Then, with that hero and the real joypad events of the tests' private pad, the slices that
## need the world: S6 the stash in the frame (the six tabs' order on LT / RT, X to the open tab, the material counts);
## S7 the Hearth-Pot panel (the lit recipe and the "Stoke gives" line, deterministic recipes only).
## Run:
##   godot --headless --audio-driver Dummy --fixed-fps 60 --path . res://tools/tests/test_ui_check.tscn

const DEVICE := 7
const BUTTONS := {"A": JOY_BUTTON_A, "B": JOY_BUTTON_B, "X": JOY_BUTTON_X, "Y": JOY_BUTTON_Y, "Start": JOY_BUTTON_START, "Back": JOY_BUTTON_BACK,
	"up": JOY_BUTTON_DPAD_UP, "down": JOY_BUTTON_DPAD_DOWN, "left": JOY_BUTTON_DPAD_LEFT, "right": JOY_BUTTON_DPAD_RIGHT}
const AXES := {"LT": JOY_AXIS_TRIGGER_LEFT, "RT": JOY_AXIS_TRIGGER_RIGHT}

var w: Overworld
var view: InventoryView

## The project's joypad bindings copied for the tests' private pad (as test_inventory does).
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

## `hold` frames between the press and the release (Back beside the Hearth-Pot: a hold folds the recipes, a tap sorts).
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

## The d-pad to a backpack cell (or onto the item covering it).
func walk_pack(cell: Vector2i) -> void:
	var bp := w.player.state.backpack
	var target := bp.item_at(cell)
	for i in 40:
		var c: Variant = view.cursor.key
		if view.cursor.area == "pack" and (c == cell or (target != null and bp.item_at(c) == target)):
			return
		if view.cursor.area != "pack":
			await pad("right")
			continue
		if c.y < cell.y:
			await pad("down")
		elif c.y > cell.y:
			await pad("up")
		elif c.x < cell.x:
			await pad("right")
		else:
			await pad("left")
	check(false, "the d-pad reaches backpack cell %s" % str(cell))

func pack_find(f: Callable) -> Item:
	for it: Item in w.player.state.backpack.items():
		if f.call(it):
			return it
	return null

func run() -> void:
	bind_test_pad()
	await _start()
	await _s6_stash()
	await _s7_pot()

func _start() -> void:
	Tuning.hit_stop = false
	Tuning.whiteout = false
	w = load("res://scenes/main/world.tscn").instantiate()
	w.ui_check = true
	w.save_path = "user://test_ui_check_unused.json"
	add_child(w)
	for i in 600:
		if w.ready_done:
			break
		await frames(1)
	await frames(2)
	var st := w.player.state
	check(w.ready_done and w.current.zone_id == CharacterState.TOWN, "the ui start wakes in Saltwick Hold")
	check(not w.save_enabled and w.new_hero and not w.load_on_start, "a new hero, never saved (the owner's save is not read or written)")
	check(st.level == 11 and st.stat_points > 0 and st.skill_points > 0 and st.gold >= 1000,
		"level 11 with stat (%d) and skill (%d) points unspent and %d gold" % [st.stat_points, st.skill_points, st.gold])
	var hero := w.player.global_position
	var near_stash := Vector2(hero.x, hero.z).distance_to(Vector2(w.current.place("Stash").global_position.x, w.current.place("Stash").global_position.z))
	var near_smith := Vector2(hero.x, hero.z).distance_to(Vector2(w.current.place("Brannoc").global_position.x, w.current.place("Brannoc").global_position.z))
	var map := w.get_world_3d().navigation_map
	var on_nav := NavigationServer3D.map_get_closest_point(map, hero)
	check(near_stash < 10.0 and near_smith < 10.0 and Vector2(on_nav.x - hero.x, on_nav.z - hero.z).length() < 0.6,
		"he stands on the navmesh %.1f m from the stash and %.1f m from Brannoc" % [near_stash, near_smith])
	check(reachable(w, hero, w.current.place("Stash").global_position) and reachable(w, hero, w.current.place("Brannoc").global_position),
		"both are a walk away")
	var pack := st.backpack.items()
	var has := func(f: Callable) -> bool: return pack.any(f)
	check(has.call(func(i: Item) -> bool: return i.id == "gutting_lancet" and i.sockets == 2 and i.socketed.size() == 1 and i.socketed[0].id == "bale" and i.forging == ""),
		"S3: a Socketed Gutting Lancet with Balefire in one of two sockets")
	var worn_ring: Item = st.equipment.get("ring_l")
	check(worn_ring != null and worn_ring.quality == "magic" and has.call(func(i: Item) -> bool: return i.id == "ring" and i.quality == "rare"),
		"S3 / S4: a Magic ring worn and a Rare ring carried")
	check(has.call(func(i: Item) -> bool: return i.id == "driftwood_staff") and st.equipment.has("off_hand") and (st.equipment.off_hand as Item).id == "clay_vessel",
		"S4 C5: a two-handed staff carried while a vessel is worn off-hand")
	check(has.call(func(i: Item) -> bool: return i.forging == "banked_fire") and st.equipment.has("main_hand"), "S4 C1: a Banked Fire lancet to compare with the worn one")
	check(has.call(func(i: Item) -> bool: return i.quality == "worn") and has.call(func(i: Item) -> bool: return i.quality == "unique"), "a Worn item and a Unique (frame patterns)")
	check(pack.filter(func(i: Item) -> bool: return i.kind == "cinder" and i.id == "smoor").size() == 3 and has.call(func(i: Item) -> bool: return i.kind == "tinder")
		and has.call(func(i: Item) -> bool: return i.kind == "frozen"), "S7: 3 Smoor, Tinder and a Frozen block")
	check(not FileAccess.file_exists(w.save_path), "nothing was written")
	view = w.menu.inventory
	w.player.device = Player.Device.PAD

# --- S6: the stash in the frame -------------------------------------------------------------------------

func _s6_stash() -> void:
	var st := w.player.state
	var menu := w.menu
	w.open_stash()
	await frames(3)
	check(menu.is_open() and view.side == "stash" and view.panel_name("stash") == GameData.text("panel_personal"), "the stash opens on the Personal tab")
	var seen: Array[String] = [view.side]
	for i in 6:
		await pad("RT")
		seen.append(view.side)
	check(seen == ["stash", "materials", "shared_1", "shared_2", "shared_3", "pot", "stash"],
		"S6.1 RT steps Personal, Materials, Shared I, II, III, Hearth-Pot and wraps (%s)" % str(seen))
	await pad("LT")
	check(view.side == "pot", "LT steps back (to the Hearth-Pot)")
	await pad("RT")
	var last := view.side_tab_rect(view.tab_order()[-1])
	var rt_x := InventoryView.SIDE_RECT.end.x - 18 - UiSkin.glyph_width("RT", 28.0)
	check(view.tab_fs() >= 12 and last.end.x <= rt_x and view.side_tab_rect("stash").position.x >= InventoryView.SIDE_RECT.position.x + 20 + UiSkin.glyph_width("LT", 28.0),
		"all six tabs fit between the LT and RT glyphs (font %d)" % view.tab_fs())
	# S6.2: X moves an item to the open tab.
	var knife := pack_find(func(i: Item) -> bool: return i.quality == "worn")
	await walk_pack(st.backpack.pos_of(knife))
	await pad("X")
	check(st.stash.has(knife) and not st.backpack.has(knife), "S6.2 X moves the Worn knife to the Personal tab")
	var ring := pack_find(func(i: Item) -> bool: return i.id == "ring" and i.quality == "rare")
	await pad("RT", 2)
	check(view.side == "shared_1", "(setup) RT twice: Shared I")
	await walk_pack(st.backpack.pos_of(ring))
	await pad("X")
	check(w.shared.tabs[0].has(ring) and not st.backpack.has(ring), "X moves the Rare ring to Shared I")
	# Materials: X deposits, the count updates; A on its slot takes one out.
	await pad("LT")
	check(view.side == "materials", "(setup) LT: Materials")
	var smoor := pack_find(func(i: Item) -> bool: return i.kind == "cinder" and i.id == "smoor")
	var n0 := w.shared.count("cinder:smoor")
	await walk_pack(st.backpack.pos_of(smoor))
	await pad("X")
	check(w.shared.count("cinder:smoor") == n0 + 1 and not st.backpack.has(smoor), "S6.2 X puts a Smoor in the material tab: its count goes %d -> %d" % [n0, n0 + 1])
	var slot := SharedStash.material_keys().find("cinder:smoor")
	view.set_cursor("side", Vector2i(slot % InventoryView.MAT_COLS, slot / InventoryView.MAT_COLS))
	await frames(3)
	check(view.card.lines_drawn.has(GameData.text("card_stored") % [n0 + 1, SharedStash.MATERIAL_MAX]), "on its slot the card says how many are stored")
	await pad("A")
	check(view.held != null and view.held.id == "smoor" and w.shared.count("cinder:smoor") == n0, "A on the slot takes one out (the count goes back)")
	await pad("B")
	check(view.held == null and st.backpack.items().any(func(i: Item) -> bool: return i.id == "smoor"), "B puts the held Smoor in the backpack")
	var empty := SharedStash.material_keys().find("gem:jet_rough")
	if empty >= 0 and w.shared.count("gem:jet_rough") == 0:
		view.set_cursor("side", Vector2i(empty % InventoryView.MAT_COLS, empty / InventoryView.MAT_COLS))
		await frames(3)
		check(view.card.lines_drawn.has(GameData.text("card_stored") % [0, SharedStash.MATERIAL_MAX]), "an empty material slot's card names it and says none are stored")
	await pad("B")
	check(not menu.is_open(), "(cleanup) B closes the stash")

# --- S7: the Hearth-Pot panel ---------------------------------------------------------------------------

func _s7_pot() -> void:
	var st := w.player.state
	var menu := w.menu
	st.pot.clear()
	await pad("Start")
	check(menu.is_open() and view.side == "pot", "(setup) Start opens the inventory with the Hearth-Pot")
	# Owner 2026-12-01: the list shows only recipes found (stoked, or taught by a quest later), folded until opened.
	st.recipes_known = []
	var forg := st.forgings_known.size()
	check(not view.recipes_open and view.recipe_rows().all(func(r: Array) -> bool: return r[0] == "") and view.recipe_rows().size() == forg
		and view.recipes_to_find() == HearthPot.RECIPES.size() + GameData.items().forgings.size() - forg,
		"the recipe book is folded and lists only what is found: no recipes yet, %d Forging(s), %d to find" % [forg, view.recipes_to_find()])
	await pad("Back")
	check(not view.recipes_open and menu.is_open(), "a tap of View / Back beside the pot sorts the backpack, not the recipes (owner 2026-12-03)")
	await pad("Back", 1, 40)
	check(view.recipes_open and not w.world_map.full and menu.is_open(), "holding View / Back opens the recipe book (not the map: the menu owns the button)")
	await pad("Back", 1, 40)
	check(not view.recipes_open, "and folds it again")
	await pad("Back", 1, 40)
	check(view.pot_preview().recipe == "" and view.pot_preview().text == GameData.text("pot_gives_empty"), "an empty pot says: put ingredients in, then Stoke")
	# S7.1: 3 Smoor in: Kindle Up lights and says "Stoke gives: Balefire".
	for i in 3:
		var sm := pack_find(func(it: Item) -> bool: return it.kind == "cinder" and it.id == "smoor")
		await walk_pack(st.backpack.pos_of(sm))
		await pad("X")
	var pv := view.pot_preview()
	check(st.pot.count() == 3 and pv.recipe == "kindle_up" and pv.text == GameData.text("pot_gives") % Item.make("cinder", "bale").display_name() and pv.text.contains("Balefire"),
		"S7.1 3 Smoor in the pot: Kindle Up lights and the line says '%s'" % pv.text)
	# S7.2: Y stokes.
	await pad("Y")
	check(st.pot.count() == 1 and (st.pot.items()[0] as Item).id == "bale", "S7.2 Y stokes: a Balefire Cinder")
	check(st.recipes_known == ["kindle_up"] and view.recipe_rows()[0][0] == "kindle_up", "stoking Kindle Up finds it: the book lists it")
	check(not st.learn_recipe("kindle_up") and st.learn_recipe("thaw") and st.recipes_known.has("thaw"), "learn_recipe (the quest hook) adds a recipe once")
	check(view.pot_preview().recipe == "" and view.pot_preview().text == GameData.text("pot_gives_none"), "one Balefire alone matches nothing (and says so)")
	view.set_cursor("side", st.pot.pos_of(st.pot.items()[0]))
	await pad("X")
	check(st.pot.count() == 0, "(setup) X takes the Balefire back to the backpack")
	# S7.3: a Frozen block with Tinder says "a random roll" (Thaw is not deterministic: nothing is revealed).
	var fz := pack_find(func(it: Item) -> bool: return it.kind == "frozen")
	await walk_pack(st.backpack.pos_of(fz))
	await pad("X")
	check(view.pot_preview().recipe == "" and view.pot_preview().text == GameData.text("msg_thaw_need_tinder"), "a block alone: the line says it needs Tinder")
	var tinder := pack_find(func(it: Item) -> bool: return it.kind == "tinder")
	await walk_pack(st.backpack.pos_of(tinder))
	await pad("X")
	pv = view.pot_preview()
	check(st.pot.count() == 2 and pv.recipe == "thaw" and pv.text == GameData.text("pot_gives") % GameData.text("pot_gives_random"),
		"S7.3 a Frozen block with Tinder: Thaw lights and the line says '%s'" % pv.text)
	await pad("Y")
	check(st.pot.items().any(func(it: Item) -> bool: return it.kind == "equip"), "and Y thaws it as before")
	await pad("B")
	check(not menu.is_open(), "(cleanup) B closes the menu")
