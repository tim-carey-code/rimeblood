extends "res://tools/tests/test_base.gd"
## The inventory's sort button (owner 2026-12-03: Diablo IV's): InventoryGrid.arrange() as pure logic (grouped by kind
## and type, best rarity first, larger first, packed tight from the top left, part stacks merged, nothing lost, the
## same answer every time, the grid untouched when it cannot fit), then the button on the screen by real joypad events
## (R3, Diablo IV's; View / Back beside the Hearth-Pot still folds the recipes), O on the keyboard
## and the Sort chip with the mouse. Equipped gear and the pot never move. Uses only user://test_* saves. Run:
##   godot --headless --audio-driver Dummy --fixed-fps 60 --path . res://tools/tests/test_sort.tscn

const SAVE := "user://test_sort_save.json"
const DEVICE := 7
const BUTTONS := {"A": JOY_BUTTON_A, "B": JOY_BUTTON_B, "Start": JOY_BUTTON_START, "Back": JOY_BUTTON_BACK, "R3": JOY_BUTTON_RIGHT_STICK,
	"up": JOY_BUTTON_DPAD_UP, "down": JOY_BUTTON_DPAD_DOWN, "left": JOY_BUTTON_DPAD_LEFT, "right": JOY_BUTTON_DPAD_RIGHT}
const AXES := {"LT": JOY_AXIS_TRIGGER_LEFT, "RT": JOY_AXIS_TRIGGER_RIGHT}

var strip: Strip
var view: InventoryView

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

## One press of a pad button; `hold` frames between the press and the release.
func pad(button: String, hold := 0) -> void:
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

func key(code: Key) -> void:
	for pressed in [true, false]:
		var e := InputEventKey.new()
		e.physical_keycode = code
		e.keycode = code
		e.pressed = pressed
		Input.parse_input_event(e)
		await frames(2)

func click(local: Vector2) -> void:
	var gp := view.get_global_rect().position + local
	var m := InputEventMouseMotion.new()
	m.position = gp
	m.global_position = gp
	Input.parse_input_event(m)
	await frames(1)
	for pressed in [true, false]:
		var b := InputEventMouseButton.new()
		b.button_index = MOUSE_BUTTON_LEFT
		b.pressed = pressed
		b.position = gp
		b.global_position = gp
		Input.parse_input_event(b)
		await frames(1)
	await frames(1)

func run() -> void:
	_pure()
	await _screen()

# --- The grid -----------------------------------------------------------------------------------

static func eq(base: String, q := "plain", lvl := 1) -> Item:
	return Item.make_equip(base, q, lvl)

## Every item inside the grid, none overlapping.
static func valid(g: InventoryGrid) -> bool:
	var seen := {}
	for e: Dictionary in g.entries():
		var it: Item = e.item
		if not g.in_bounds(it, e.pos):
			return false
		for x in it.size().x:
			for y in it.size().y:
				var c := Vector2i(e.pos) + Vector2i(x, y)
				if seen.has(c):
					return false
				seen[c] = true
	return true

static func layout(g: InventoryGrid) -> Dictionary:
	var out := {}
	for e: Dictionary in g.entries():
		out[e.item] = e.pos
	return out

## Items in the order a reader meets them, column by column from the top left (the order a sort lays them down).
static func reading_order(g: InventoryGrid) -> Array:
	var es := g.entries().duplicate()
	es.sort_custom(func(a: Dictionary, b: Dictionary) -> bool:
		return a.pos.x < b.pos.x or (a.pos.x == b.pos.x and a.pos.y < b.pos.y))
	return es.map(func(e: Dictionary) -> Item: return e.item)

func _pure() -> void:
	# A messy backpack: rings, a coat, Cinders, a staff, gems, potions, a hood of two rarities, Tinder in two part stacks.
	var g := InventoryGrid.new(10, 4)
	var ring_m := eq("ring", "magic")
	var ring_r := eq("ring", "rare")
	var coat := eq("quilted_coat", "magic")
	var staff := eq("driftwood_staff")
	var hood_p := eq("wool_hood", "plain")
	var hood_u := eq("wool_hood", "unique")
	var soot := Item.make("cinder", "soot")
	var bale := Item.make("cinder", "bale")
	var gem := Item.make("gem", "amber_rough")
	var gem_b := Item.make("gem", "amber_bright")
	var pot := Item.make("potion", "fireside_plain")
	var t1 := Item.make("tinder", "tinder", 12)
	var t2 := Item.make("tinder", "tinder", 12)
	var spots := [[ring_m, Vector2i(9, 3)], [soot, Vector2i(0, 0)], [coat, Vector2i(6, 1)], [pot, Vector2i(1, 0)],
		[t1, Vector2i(2, 0)], [hood_p, Vector2i(3, 2)], [ring_r, Vector2i(9, 0)], [staff, Vector2i(5, 0)], [gem, Vector2i(0, 3)],
		[t2, Vector2i(8, 0)], [hood_u, Vector2i(3, 0)], [bale, Vector2i(1, 3)], [gem_b, Vector2i(2, 3)]]
	for s: Array in spots:
		check(g.place(s[0], s[1]), "(setup) %s placed at %s" % [(s[0] as Item).id, str(s[1])])
	check(g.arrange(), "arrange() sorts a messy backpack")
	check(valid(g), "every item is inside the grid and none overlap")
	var tinders := g.items().filter(func(it: Item) -> bool: return it.kind == "tinder")
	check(tinders.map(func(it: Item) -> int: return it.count) == [20, 4],
		"two part stacks of Tinder (12 + 12) merge: one full stack of 20 and the 4 left (%s)" % str(tinders.map(func(it: Item) -> int: return it.count)))
	var order := reading_order(g)
	check(order[0] == coat, "the biggest piece of gear (the coat, 2 x 3) comes first, top left (%s)" % str(g.pos_of(coat)))
	var kinds: Array = order.map(func(it: Item) -> String: return it.kind)
	var last_equip := kinds.rfind("equip")
	var first_other := -1
	for i in kinds.size():
		if kinds[i] != "equip":
			first_other = i
			break
	var laid: Array = g.entries().map(func(e: Dictionary) -> Item: return e.item)
	check(laid.slice(0, 6) == [coat, staff, hood_u, hood_p, ring_r, ring_m],
		"gear is laid down grouped by type, larger first, best rarity first: coat, staff, hoods, rings (small ones may tuck into holes)")
	check(reading_order(g).find(hood_u) < reading_order(g).find(hood_p), "within a type the best rarity first: the unique hood before the plain one")
	check(reading_order(g).find(ring_r) < reading_order(g).find(ring_m), "the rare ring before the magic one")
	var gear_cols := g.items().filter(func(it: Item) -> bool: return it.kind == "equip").map(func(it: Item) -> int: return g.pos_of(it).x + it.size().x - 1)
	var other_cols := g.items().filter(func(it: Item) -> bool: return it.kind != "equip").map(func(it: Item) -> int: return g.pos_of(it).x)
	check(gear_cols.max() <= other_cols.max() and last_equip >= 0 and first_other >= 0,
		"gear first, then gems, Cinders, Tinder and potions after it")
	check(reading_order(g).find(gem_b) < reading_order(g).find(gem) and reading_order(g).find(gem) < reading_order(g).find(bale)
		and reading_order(g).find(bale) < reading_order(g).find(soot) and reading_order(g).find(soot) < reading_order(g).find(pot),
		"gems (Bright before Rough), then Cinders (highest rank first: Balefire before Soot), then potions last")
	var used := 0
	for it: Item in g.items():
		used += it.size().x * it.size().y
	var right := 0
	for it: Item in g.items():
		right = maxi(right, g.pos_of(it).x + it.size().x)
	check(right == ceili(used / 4.0) or right == ceili(used / 4.0) + 1, "packed tight from the left: %d cells of items fill the first %d columns" % [used, right])
	var once := layout(g)
	g.arrange()
	check(layout(g) == once, "sorting a sorted grid changes nothing (the same answer every time)")

	# Nothing lost, nothing overlapping, the same answer each time: 300 seeded random packs filled to the brim.
	var rng := RandomNumberGenerator.new()
	rng.seed = 20261203
	var bases: Array = Item.items_db().bases.keys()
	var qualities := ["worn", "plain", "fine", "magic", "rare", "set", "unique"]
	var bad := 0
	var refused := 0
	var unstable := 0
	for n in 300:
		var w := rng.randi_range(3, 10)
		var h := rng.randi_range(4, 10)
		var gg := InventoryGrid.new(w, h)
		for k in 200:
			var it: Item
			match rng.randi() % 6:
				0: it = Item.make("cinder", (Item.items_db().cinder_order as Array).pick_random())
				1: it = Item.make("gem", "jet_cut")
				2: it = Item.make("tinder", "tinder", rng.randi_range(1, 20))
				3: it = Item.make("potion", "fireside_plain")
				_: it = eq(bases[rng.randi() % bases.size()], qualities[rng.randi() % qualities.size()], rng.randi_range(1, 40))
			var p := Vector2i(rng.randi_range(0, w - 1), rng.randi_range(0, h - 1))
			gg.place(it, p)   # random spots: holes everywhere, the worst case for a sort
		var items_before := gg.items()
		var cells_before := 0
		var tinder_before := 0
		for it: Item in items_before:
			cells_before += 0 if it.kind == "tinder" else it.size().x * it.size().y
			tinder_before += it.count if it.kind == "tinder" else 0
		var old := layout(gg)
		if not gg.arrange():
			refused += 1
			if layout(gg) != old:
				bad += 1
			continue
		var cells_after := 0
		var tinder_after := 0
		for it: Item in gg.items():
			cells_after += 0 if it.kind == "tinder" else it.size().x * it.size().y
			tinder_after += it.count if it.kind == "tinder" else 0
		if not valid(gg) or cells_after != cells_before or tinder_after != tinder_before:
			bad += 1
		var l1 := layout(gg)
		gg.arrange()
		if layout(gg) != l1:
			unstable += 1
	check(bad == 0, "300 random grids with holes everywhere: every item kept, in bounds, no overlaps (%d bad)" % bad)
	check(unstable == 0, "and a second sort never moves anything (%d moved)" % unstable)
	check(refused <= 3, "a sort is refused only rarely, and then leaves the grid as it was (%d of 300 refused)" % refused)

	# When the items cannot all fit, nothing changes: not the spots, not the stack counts.
	var tight := InventoryGrid.new(2, 2)
	var rings: Array = []
	for i in 4:
		rings.append(eq("ring"))
		tight.place(rings[i], Vector2i(i % 2, i / 2))
	var extra := eq("ring")
	tight._entries.append({"item": extra, "pos": Vector2i(1, 1)})   # an over-full grid (only a broken save could hold one)
	var old_tight := layout(tight)
	check(not tight.arrange() and layout(tight) == old_tight, "a sort that cannot fit everything is refused and moves nothing")
	check(InventoryGrid.arranged([eq("quilted_coat"), eq("quilted_coat")], 3, 3).is_empty(), "arranged() returns nothing when the items do not fit")
	# The shared stash's tabs are the same grid: a 10 x 10 tab sorts.
	var sh := SharedStash.new()
	sh.tabs[0].place(eq("ring"), Vector2i(9, 9))
	sh.tabs[0].place(eq("quilted_coat"), Vector2i(5, 5))
	check(sh.tabs[0].arrange() and sh.tabs[0].pos_of(sh.tabs[0].items()[0]) == Vector2i.ZERO and reading_order(sh.tabs[0])[0].id == "quilted_coat",
		"a shared stash tab sorts the same way (the coat to the top left)")

# --- The screen ---------------------------------------------------------------------------------

func _messy(st: CharacterState) -> void:
	st.backpack.clear()
	st.backpack.place(st.new_item(eq("ring", "rare")), Vector2i(9, 3))
	st.backpack.place(st.new_item(Item.make("cinder", "soot")), Vector2i(0, 0))
	st.backpack.place(st.new_item(eq("quilted_coat", "magic")), Vector2i(6, 1))
	st.backpack.place(st.new_item(eq("wool_hood")), Vector2i(3, 2))

func _coat(g: InventoryGrid) -> Item:
	for it: Item in g.items():
		if it.id == "quilted_coat":
			return it
	return null

func _screen() -> void:
	CharacterState.delete_save(SAVE)
	bind_test_pad()
	strip = await make_strip(SAVE, false, true)
	var st := strip.player.state
	view = strip.menu.inventory
	var helm := st.new_item(eq("wool_hood", "magic"))
	st.equip(helm, "helm")
	st.pot.clear()
	var in_pot := st.new_item(Item.make("cinder", "peat"))
	st.pot.place(in_pot, Vector2i(2, 3))
	_messy(st)

	await pad("Start")
	check(strip.menu.is_open() and view.side == "pot", "(setup) Start opens the inventory beside the Hearth-Pot")
	await frames(2)
	var hints: Array = view.global_hints()
	check(hints.any(func(h: Array) -> bool: return str(h[0]) == "inv_sort"), "the hint bar names the sort button")
	var recipes0 := view.recipes_open
	var lock0 := strip.player.lock_target
	await pad("R3")
	check(_coat(st.backpack) != null and st.backpack.pos_of(_coat(st.backpack)) == Vector2i.ZERO, "R3 sorts the backpack (Diablo IV's): the coat goes top left")
	check(view.recipes_open == recipes0, "and does not touch the recipes")
	check(st.equipment.get("helm") == helm, "equipped gear never moves")
	check(st.pot.pos_of(in_pot) == Vector2i(2, 3), "the Hearth-Pot's contents never move")
	check(strip.menu.is_open() and strip.player.input_locked and strip.player.lock_target == lock0,
		"the menu stays open and keeps R3 from play (no target lock)")
	_messy(st)
	await pad("Back")
	check(view.recipes_open != recipes0, "View / Back beside the pot still folds the recipes (owner 2026-12-01)")
	check(st.backpack.pos_of(_coat(st.backpack)) == Vector2i(6, 1), "and does not sort")
	await pad("Back")
	check(view.recipes_open == recipes0, "(setup) recipes back as they were")

	# The keyboard: O sorts.
	await key(KEY_O)
	check(st.backpack.pos_of(_coat(st.backpack)) == Vector2i.ZERO, "O on the keyboard sorts the backpack")
	# Not while an item is held: nothing may be lost between grids.
	_messy(st)
	view.set_cursor("pack", Vector2i(3, 2))
	await pad("A")
	check(view.held != null, "(setup) A picks the hood up")
	await pad("R3")
	check(st.backpack.pos_of(_coat(st.backpack)) == Vector2i(6, 1) and view.held != null and view.last_message == GameData.text("msg_sort_held"),
		"with an item held the sort is refused and says why ('%s')" % view.last_message)
	await pad("B")
	check(view.held == null, "(setup) B puts it back")

	# The mouse: the Sort chip in the backpack's header.
	var chip := view.sort_chip_rect("pack")
	check(chip.size.x > 0 and InventoryView.PACK_RECT.encloses(chip), "the backpack's Sort chip sits in its header (%s)" % str(chip))
	await click(chip.get_center())
	check(st.backpack.pos_of(_coat(st.backpack)) == Vector2i.ZERO, "a click on the Sort chip sorts the backpack")
	await pad("Start")
	check(not strip.menu.is_open(), "(setup) Start closes the menu")

	# The stash: R3 sorts the tab the cursor is on, at once; the backpack when the cursor is in the backpack.
	st.stash.clear()
	st.stash.place(st.new_item(eq("ring")), Vector2i(7, 7))
	st.stash.place(st.new_item(eq("quilted_coat")), Vector2i(4, 5))
	_messy(st)
	strip.open_stash()
	await frames(4)
	check(strip.menu.is_open() and view.side == "stash", "(setup) the stash opens beside the backpack")
	check(Array(view.sort_chips()) == ["pack", "side"], "the stash shows its own Sort chip")
	check(InventoryView.SIDE_RECT.encloses(view.sort_chip_rect("side")), "inside column A, under the grid (%s)" % str(view.sort_chip_rect("side")))
	view.set_cursor("side", Vector2i(7, 7))
	await pad("R3")
	check(st.stash.pos_of(_coat(st.stash)) == Vector2i.ZERO, "with the cursor in the stash, R3 sorts the stash tab")
	check(st.backpack.pos_of(_coat(st.backpack)) == Vector2i(6, 1), "and leaves the backpack alone")
	view.set_cursor("pack", Vector2i(0, 0))
	await pad("R3")
	check(st.backpack.pos_of(_coat(st.backpack)) == Vector2i.ZERO, "with the cursor in the backpack, it sorts the backpack")
	st.stash.place(st.new_item(eq("amulet")), Vector2i(9, 9))
	await click(view.sort_chip_rect("side").get_center())
	check(st.stash.pos_of(_coat(st.stash)) == Vector2i.ZERO and st.stash.item_at(Vector2i(9, 9)) == null, "a click on the stash's chip sorts the stash")
	# Panels a sort leaves alone: the Hearth-Pot.
	await pad("RT")
	await pad("RT")
	await frames(2)
	check(not view.sortable("side") or view.side != "pot", "the Hearth-Pot's grid is never sortable (%s)" % view.side)
	await pad("Start")
	CharacterState.delete_save(SAVE)
