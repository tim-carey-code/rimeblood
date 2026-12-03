extends Node
## Renders the UI overhaul's menu screens to PNG (UI_OVERHAUL_SPEC §13, slices S1-S7) on a virtual display, never the
## owner's desktop, with the hero `tools/play.sh ui` starts (a never-saved level 11 hero in Saltwick Hold with the check
## kit): the inventory with compare off and on (Banked Fire against the worn Steaming lancet), a ring compare, the staff
## compare (the vessel's lines lost), the Balefire lancet's card and a greyscale copy, empty slots beside filled ones, Brannoc's shop, the stash (personal
## and material tabs), draughts' cards (draught_*), the Hearth-Pot with 3 Smoor, the backpack before and after the sort button, and the character, skills and options tabs. Silent; the owner's save is
## never touched. Run at 1920 x 1080 under Xvfb with software Vulkan, frames outside the repo:
##   env -u WAYLAND_DISPLAY VK_ICD_FILENAMES=/usr/share/vulkan/icd.d/lvp_icd.json \
##     xvfb-run -a -s "-screen 0 1920x1080x24" godot --display-driver x11 --audio-driver Dummy --resolution 1920x1080 \
##     --path . res://tools/capture/capture_ui.tscn -- out=$HOME/.local/share/rimeblood-agents/ui-overhaul/build-shots
## `shots=a,b` picks shots by name; `prefix=` prefixes the file names; `window=1280x720` renders at another window size
## (run xvfb and --resolution at that size too). `device=kbm` shows the screens as on keyboard and mouse (the hint bar's
## keys and clicks, the mouse-only hints); the default is the gamepad.

var out_dir := ""
var prefix := ""
var only: Array[String] = []
var world: Overworld
var kbm := false

func _ready() -> void:
	# A controller on this PC must not steer the capture: every pad binding moves to a device id no pad has (the hints
	# still read them, so the glyphs show), and the hero ignores every other pad.
	Player.only_pad_device = 7
	for action in InputMap.get_actions():
		for e in InputMap.action_get_events(action):
			if e is InputEventJoypadButton or e is InputEventJoypadMotion:
				var c := e.duplicate() as InputEvent
				c.device = 7
				InputMap.action_erase_event(action, e)
				InputMap.action_add_event(action, c)
	for a in OS.get_cmdline_user_args():
		if a.begins_with("out="):
			out_dir = a.trim_prefix("out=")
		elif a.begins_with("prefix="):
			prefix = a.trim_prefix("prefix=")
		elif a == "device=kbm":
			kbm = true
		elif a.begins_with("shots="):
			for s in a.trim_prefix("shots=").split(","):
				only.append(s)
	if out_dir == "" or out_dir.begins_with("res://") or out_dir.begins_with("/tmp"):
		push_error("capture_ui: give out=<absolute dir outside the repo and /tmp>")
		get_tree().quit(1)
		return
	DirAccess.make_dir_recursive_absolute(out_dir)
	var win := Vector2i(1920, 1080)
	for a in OS.get_cmdline_user_args():
		if a.begins_with("window="):
			var wh := a.trim_prefix("window=").split("x")
			win = Vector2i(int(wh[0]), int(wh[1]))
	get_window().size = win
	Tuning.hit_stop = false
	Tuning.whiteout = false
	world = load("res://scenes/main/world.tscn").instantiate()
	world.ui_check = true
	world.save_path = "user://capture_ui_unused.json"
	add_child(world)
	for i in 900:
		if world.ready_done:
			break
		await get_tree().process_frame
	await _wait(30)
	var hero := world.player
	var st := hero.state
	hero.god = true
	hero.device = Player.Device.KBM if kbm else Player.Device.PAD
	var menu := world.menu
	var view := menu.inventory
	var at := func(id: String, q := "") -> Vector2i:
		for it: Item in st.backpack.items():
			if (it.id == id or it.forging == id) and (q == "" or it.quality == q):
				return st.backpack.pos_of(it)
		return Vector2i.ZERO
	var bf: Vector2i = at.call("banked_fire")
	menu.open_inventory("pot")
	await _wait(20)
	view.set_compare(false)
	view.set_cursor("pack", bf)
	await _wait(10)
	await _shot("inventory_compare_off")
	view.set_compare(true)
	await _wait(10)
	await _shot("inventory_compare_on")
	view.set_cursor("pack", at.call("ring", "rare"))
	await _wait(10)
	await _shot("inventory_compare_ring")
	view.set_cursor("pack", at.call("driftwood_staff"))
	await _wait(10)
	await _shot("inventory_compare_staff")
	# S10: the inventory at 150% text, compare on (the card scrolls; nothing overlaps); then the same in PlayStation glyphs.
	view.set_cursor("pack", bf)
	menu.set_text_size(1.5)
	await _wait(10)
	await _shot("inventory_text150")
	menu.set_glyph_set("playstation")
	menu.set_text_size(1.0)
	await _wait(10)
	await _shot("inventory_playstation")
	menu.set_glyph_set("xbox")
	view.set_compare(false)
	var balefire := Vector2i.ZERO
	for it: Item in st.backpack.items():
		if it.id == "gutting_lancet" and it.forging == "" and it.socketed.size() == 1:
			balefire = st.backpack.pos_of(it)
	view.set_cursor("pack", balefire)
	await _wait(10)
	await _shot("inventory_socketed")
	await _shot("inventory_greyscale", true)
	# Owner playtest 2026-12-03: a draught's card says what it does (numbers from Tuning) and has no compare chip.
	for pid: String in ["fireside_plain", "blood_small", "warmth_small"]:
		var d := st.new_item(Item.make("potion", pid))
		if st.backpack.add(d):
			view.set_compare(pid == "warmth_small")   # the last one with compare on: still no chip
			view.set_cursor("pack", st.backpack.pos_of(d))
			await _wait(10)
			await _shot("draught_" + pid)
			st.backpack.remove(d)
	view.set_compare(false)
	menu.close()
	await _wait(5)
	# S5: Brannoc's stock in column A (RT), the backpack's remembered cell as a dim outline.
	world.open_keeper("brannoc")
	await _wait(10)
	view.set_cursor("pack", at.call("skinning_knife"))
	view.panel_trigger(1)
	view.set_cursor("side", Vector2i(2, 2))
	await _wait(10)
	await _shot("shop")
	menu.close()
	await _wait(5)
	# S6: the stash: the personal tab, then the material tab with some Cinders and Tinder in it.
	var rng := RandomNumberGenerator.new()
	rng.seed = 11
	st.stash.place(st.new_item(Loot.make_item("quilted_coat", "rare", 9, rng)), Vector2i(0, 0))
	st.stash.place(st.new_item(Item.make_equip("hatchet", "fine", 8)), Vector2i(2, 0))
	st.stash.place(st.new_item(Item.make("gem", "garnet_rough")), Vector2i(3, 0))
	for k: String in ["cinder:soot", "cinder:tallow", "cinder:smoor"]:
		for i in 7:
			world.shared.deposit(SharedStash.item_for(k))
	world.shared.deposit(SharedStash.item_for("tinder", 12))
	world.open_stash()
	await _wait(10)
	view.set_cursor("side", Vector2i(0, 0))
	await _wait(10)
	await _shot("stash")
	view.cycle_side(1)
	view.set_cursor("side", Vector2i(2, 0))
	await _wait(10)
	await _shot("stash_materials")
	menu.close()
	await _wait(5)
	# S7: the Hearth-Pot with 3 Smoor: Kindle Up lit, "Stoke gives: Balefire".
	for it: Item in st.backpack.items():
		if it.kind == "cinder" and it.id == "smoor":
			st.backpack.remove(it)
			st.pot.add(it)
	menu.open_inventory("pot")
	await _wait(10)
	view.set_cursor("side", Vector2i(0, 0))
	await _wait(10)
	await _shot("hearth_pot")
	# Owner 2026-12-03: the sort button. The backpack scattered (seeded), then View / Back sorts it.
	var mess := RandomNumberGenerator.new()
	mess.seed = 3
	var loose := st.backpack.items()
	st.backpack.clear()
	for it: Item in loose:
		var spot := Vector2i(-1, -1)
		for k in 200:
			var p := Vector2i(mess.randi_range(0, st.backpack.width - it.size().x), mess.randi_range(0, st.backpack.height - it.size().y))
			if st.backpack.can_place(it, p):
				spot = p
				break
		if spot.x < 0 or not st.backpack.place(it, spot):
			st.backpack.add(it)
	view.set_cursor("pack", Vector2i(0, 0))
	await _wait(10)
	await _shot("sort_before")
	view.sort_grid("pack")
	await _wait(10)
	await _shot("sort_after")
	# Owner playtest: empty slots (name, faint outline) against filled ones (icon, rarity border, no name).
	var keep := {}
	for sl: String in ["helm", "body", "off_hand", "gloves", "ring_l"]:
		keep[sl] = st.equipment.get(sl)
		st.unequip(sl)
	await _wait(10)
	await _shot("inventory_empty_slots")
	for sl: String in keep:
		if keep[sl]:
			st.equip(keep[sl], sl)
	for t: Array in [[GameMenu.TAB_CHARACTER, "character"], [GameMenu.TAB_SKILLS, "skills"], [GameMenu.TAB_OPTIONS, "options"]]:
		menu.tabs.current_tab = t[0]
		await _wait(10)
		await _shot(t[1])
	menu.set_text_size(1.5)
	for t: Array in [[GameMenu.TAB_CHARACTER, "character_text150"], [GameMenu.TAB_SKILLS, "skills_text150"]]:
		menu.tabs.current_tab = t[0]
		await _wait(10)
		await _shot(t[1])
	menu.set_text_size(1.0)
	menu.close()
	get_tree().quit(0)

func _wait(n: int) -> void:
	for i in n:
		await get_tree().process_frame

func _shot(name: String, grey := false) -> void:
	if not only.is_empty() and not only.has(name):
		return
	await RenderingServer.frame_post_draw
	var img := get_viewport().get_texture().get_image()
	if grey:
		img.convert(Image.FORMAT_L8)
	var path := out_dir.path_join(prefix + name + ".png")
	img.save_png(path)
	print("capture_ui: ", path)
