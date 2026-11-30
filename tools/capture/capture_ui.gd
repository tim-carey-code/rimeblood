extends Node
## Renders the UI overhaul's menu screens to PNG (UI_OVERHAUL_SPEC §13, slices S1-S4) on a virtual display, never the
## owner's desktop: the inventory with compare off and on (a Banked Fire lancet in the backpack against an equipped
## Steaming lancet), a ring compare, a staff compare (the vessel's lines as losses), the character, skills and options
## tabs, and a greyscale copy of the inventory (the socket pips and rarity cues must read without colour). Silent; the
## owner's save is never touched. Run at 1920 x 1080 under Xvfb with software Vulkan, frames outside the repo:
##   env -u WAYLAND_DISPLAY VK_ICD_FILENAMES=/usr/share/vulkan/icd.d/lvp_icd.json \
##     xvfb-run -a -s "-screen 0 1920x1080x24" godot --display-driver x11 --audio-driver Dummy --resolution 1920x1080 \
##     --path . res://tools/capture/capture_ui.tscn -- out=$HOME/.local/share/openclaw/rimeblood/ui-overhaul/build-shots
## `shots=a,b` picks shots by name; `prefix=` prefixes the file names.

var out_dir := ""
var prefix := ""
var only: Array[String] = []
var strip: Strip

func _ready() -> void:
	Player.only_pad_device = 7     # a controller on this PC must not steer the capture (the glyphs keep the pad bindings)
	for a in OS.get_cmdline_user_args():
		if a.begins_with("out="):
			out_dir = a.trim_prefix("out=")
		elif a.begins_with("prefix="):
			prefix = a.trim_prefix("prefix=")
		elif a.begins_with("shots="):
			for s in a.trim_prefix("shots=").split(","):
				only.append(s)
	if out_dir == "" or out_dir.begins_with("res://") or out_dir.begins_with("/tmp"):
		push_error("capture_ui: give out=<absolute dir outside the repo and /tmp>")
		get_tree().quit(1)
		return
	DirAccess.make_dir_recursive_absolute(out_dir)
	get_window().size = Vector2i(1920, 1080)
	Tuning.hit_stop = false
	strip = load("res://scenes/main/strip.tscn").instantiate()
	strip.save_enabled = false
	strip.load_on_start = false
	strip.with_loot = false
	add_child(strip)
	await _wait(60)
	var hero := strip.player
	var st := hero.state
	hero.god = true
	st.add_xp(Rules.xp_for_level(9))
	hero.device = Player.Device.PAD
	st.gold = 4210
	for id in ["clot_shards", "raise_thrall", "red_mist"]:
		st.place_skill(id)
	var rng := RandomNumberGenerator.new()
	rng.seed = 11
	# Equipped: a Steaming Gutting Lancet with Smoor, a clay vessel, a magic ring, hood, coat, boots, gloves, belt.
	var steaming := st.new_item(Item.make_equip("gutting_lancet", "magic", 4, 1))
	steaming.affixes = [{"id": "steaming", "rank": 0, "value": 7}]
	steaming.socketed.append(Item.make("cinder", "smoor"))
	st.level = maxi(st.level, steaming.req_level())     # Smoor asks a higher level than the hero's 9
	st.equip(steaming, "main_hand")
	st.equip(st.new_item(Item.make_equip("clay_vessel", "plain", 3)), "off_hand")
	for b: String in ["wool_hood", "quilted_coat", "fur_boots"]:
		st.equip(st.new_item(Loot.make_item(b, "magic", 4, rng)), st.best_slot(Item.make_equip(b)))
	var ring_l := st.new_item(Item.make_equip("ring", "magic", 3))
	ring_l.affixes = [{"id": "of_marrow", "rank": 0, "value": 2}]
	st.equip(ring_l, "ring_l")
	# The backpack: Banked Fire (Tallow -> Soot), a rare ring, a staff, potions, Cinders, a Frozen block.
	st.backpack.clear()
	var bf := st.new_item(Item.make_equip("gutting_lancet", "plain", 4, 2))
	Forging.insert(bf, Item.make("cinder", "tallow"), rng)
	Forging.insert(bf, Item.make("cinder", "soot"), rng)
	st.backpack.place(bf, Vector2i(0, 0))
	var staff := st.new_item(Item.make_equip("driftwood_staff", "plain", 4, 3))
	staff.socketed.append(Item.make("gem", "garnet_rough"))
	st.backpack.place(staff, Vector2i(1, 0))
	var rare_ring := st.new_item(Loot.make_item("ring", "rare", 6, rng))
	st.backpack.place(rare_ring, Vector2i(2, 0))
	var magic_ring := st.new_item(Loot.make_item("ring", "magic", 6, rng))
	st.backpack.place(magic_ring, Vector2i(3, 0))
	st.backpack.place(st.new_item(Loot.make_item("wool_hood", "rare", 5, rng)), Vector2i(4, 0))
	st.backpack.place(st.new_item(Item.make("cinder", "bale")), Vector2i(6, 0))
	st.backpack.place(st.new_item(Item.make("cinder", "tallow")), Vector2i(7, 0))
	st.backpack.place(st.new_item(Item.make("potion", CharacterState.potion_item_id("blood"))), Vector2i(8, 0))
	st.backpack.place(st.new_item(Loot.make_unique("the_last_wick")), Vector2i(6, 2))
	var worn := st.new_item(Item.make_equip("skinning_knife", "worn", 2))
	st.backpack.place(worn, Vector2i(8, 1))
	# S3.1's check item: a Socketed Gutting Lancet with Balefire in one of its two sockets.
	var sock := st.new_item(Item.make_equip("gutting_lancet", "plain", 4, 2))
	sock.socketed.append(Item.make("cinder", "bale"))
	st.backpack.place(sock, Vector2i(9, 0))
	st.gear_changed()
	var menu := strip.menu
	var view := menu.inventory
	menu.open_inventory("pot")
	await _wait(20)
	view.set_cursor("pack", Vector2i(0, 0))
	if view.has_method("set_compare"):
		view.call("set_compare", false)
	await _wait(10)
	await _shot("inventory_compare_off")
	if view.has_method("set_compare"):
		view.call("set_compare", true)
		await _wait(10)
		await _shot("inventory_compare_on")
		view.set_cursor("pack", Vector2i(2, 0))
		await _wait(10)
		await _shot("inventory_compare_ring")
		view.set_cursor("pack", Vector2i(1, 0))
		await _wait(10)
		await _shot("inventory_compare_staff")
		view.call("set_compare", false)
	view.set_cursor("pack", Vector2i(9, 0))
	await _wait(10)
	await _shot("inventory_socketed")
	await _shot("inventory_greyscale", true)
	# S5: Brannoc's stock in column A (RT), the backpack's remembered cell as a dim outline.
	menu.close()
	await _wait(5)
	strip.open_shop()
	await _wait(10)
	view.set_cursor("pack", Vector2i(4, 0))
	view.panel_trigger(1)
	view.set_cursor("side", Vector2i(2, 2))
	await _wait(10)
	await _shot("shop")
	menu.close()
	await _wait(5)
	# S6: the stash (personal tab, LT / RT at the ends of its tab strip).
	st.stash.place(st.new_item(Loot.make_item("quilted_coat", "rare", 6, rng)), Vector2i(0, 0))
	st.stash.place(st.new_item(Item.make_equip("hatchet", "fine", 4)), Vector2i(2, 0))
	st.stash.place(st.new_item(Item.make("gem", "garnet_rough")), Vector2i(3, 0))
	strip.open_stash()
	await _wait(10)
	view.set_cursor("side", Vector2i(0, 0))
	await _wait(10)
	await _shot("stash")
	menu.close()
	await _wait(5)
	# S7: the Hearth-Pot with 3 Smoor: Kindle Up lit, "Stoke gives: Balefire".
	for i in 3:
		st.pot.add(st.new_item(Item.make("cinder", "smoor")))
	menu.open_inventory("pot")
	await _wait(10)
	view.set_cursor("side", Vector2i(0, 0))
	await _wait(10)
	await _shot("hearth_pot")
	menu.open(GameMenu.TAB_INVENTORY)
	await _wait(5)
	for t: Array in [[GameMenu.TAB_CHARACTER, "character"], [GameMenu.TAB_SKILLS, "skills"], [GameMenu.TAB_OPTIONS, "options"]]:
		menu.tabs.current_tab = t[0]
		await _wait(10)
		await _shot(t[1])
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
