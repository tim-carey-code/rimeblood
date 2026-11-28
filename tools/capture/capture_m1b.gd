extends Node
## Renders M1b's loot loop to PNG frames on a virtual display (never the owner's desktop): the start square
## (chest, Brannoc, stash), drops with labels and beams, Banked Fire in the hero's hand (close camera), the
## inventory with a tooltip, Brannoc's stock, the Hearth-Pot, the skill-slot screen and the character sheet.
## Silent; the owner's save is never touched. Run under Xvfb with software Vulkan, frames outside the repo:
##   env -u WAYLAND_DISPLAY VK_ICD_FILENAMES=/usr/share/vulkan/icd.d/lvp_icd.json \
##     xvfb-run -a -s "-screen 0 1280x720x24" godot --display-driver x11 --audio-driver Dummy --resolution 1280x720 \
##     --path . res://tools/capture/capture_m1b.tscn -- out=$HOME/.cache/openclaw/project-scratch/rimeblood-capture

var out_dir := ""
var strip: Strip

func _ready() -> void:
	for action in InputMap.get_actions():
		for e in InputMap.action_get_events(action):
			if e is InputEventJoypadButton or e is InputEventJoypadMotion:
				InputMap.action_erase_event(action, e)
	for a in OS.get_cmdline_user_args():
		if a.begins_with("out="):
			out_dir = a.trim_prefix("out=")
	if out_dir == "" or out_dir.begins_with("res://"):
		push_error("capture_m1b: give out=<absolute dir outside the repo>")
		get_tree().quit(1)
		return
	DirAccess.make_dir_recursive_absolute(out_dir)
	Tuning.hit_stop = false
	strip = load("res://scenes/main/strip.tscn").instantiate()
	strip.save_enabled = false
	strip.load_on_start = false
	add_child(strip)
	for i in 120:
		await get_tree().physics_frame
		if strip.crowd.enemies.size() > 0:
			break
	var hero := strip.player
	var st := hero.state
	hero.god = true
	st.add_xp(Rules.xp_for_level(4))
	for id in ["clot_shards", "raise_thrall", "red_mist"]:
		st.place_skill(id)
	hero.refill()
	st.gold = 420
	await _wait(30)
	_place(strip.fire.global_position + Vector3(0, 0, -2.5))
	await _wait(10)
	await _shot("08_start_square")
	# Drops of every kind round the hero.
	var rng := RandomNumberGenerator.new()
	rng.seed = 7
	var at := strip.fire.global_position + Vector3(2.0, 0, -9.0)
	var items := [Loot.make_item("wool_hood", "rare", 3, rng), Loot.make_item("quilted_coat", "magic", 3, rng),
		Loot.make_unique("the_last_wick"), Item.make("cinder", "tallow"), Item.make_equip("gutting_lancet", "plain", 3, 2),
		Item.make_equip("skinning_knife", "fine", 3), Item.make("gem", "garnet_rough"), Item.make_equip("fur_boots", "plain", 2)]
	(items[5] as Item).fine = 11
	for i in items.size():
		var a := TAU * i / items.size()
		strip.ground.drop(items[i], 0, at + Vector3(cos(a) * 2.2, 0, sin(a) * 2.2))
	strip.ground.drop(null, 14, at)
	_place(at + Vector3(0, 0, 3.5))
	await _wait(10)
	await _shot("09_drops_labels_beams")
	# Banked Fire in hand, close.
	var bf := st.new_item(Item.make_equip("gutting_lancet", "plain", 1, 2))
	Forging.insert(bf, Item.make("cinder", "tallow"), rng)
	Forging.insert(bf, Item.make("cinder", "soot"), rng)
	st.equip(bf, "main_hand")
	st.equip(st.new_item(Item.make_equip("clay_vessel", "plain", 1)), "off_hand")
	# A side camera at the hero's height (the game camera looks down on his back).
	var cam := Camera3D.new()
	add_child(cam)
	hero.face_toward(Vector3(1, 0, 0))
	await _wait(5)
	cam.global_position = hero.global_position + Vector3(1.2, 1.1, 2.6)
	cam.look_at(hero.global_position + Vector3(0, 0.7, 0))
	cam.current = true
	await _wait(20)
	print("capture_m1b: lancet at %s, hero at %s" % [hero.gear_view.main_node.global_position, hero.global_position])
	await _shot("10_lancet_in_hand")
	hero.play_action(&"attack-melee-right")
	await _wait(9)
	await _shot("11_lancet_swing")
	cam.current = false
	strip.rig.camera.current = true
	cam.queue_free()
	# The inventory with things in it, the cursor on a Rare.
	for it: Item in [Loot.make_item("quilted_coat", "rare", 3, rng), Item.make_equip("driftwood_staff", "plain", 3, 2),
			Item.make("cinder", "soot"), Item.make("cinder", "soot"), Item.make("cinder", "soot"), Item.make("gem", "amber_rough"),
			Item.make("tinder", "tinder", 4), Item.make("potion", "blood_small"), Item.make_equip("ring", "magic", 1)]:
		if it.quality == "magic" and it.affixes.is_empty():
			it.affixes = [{"id": "of_marrow", "rank": 0, "value": 2}]
		st.backpack.add(st.new_item(it))
	st.equip(st.new_item(Item.make_equip("wool_hood", "fine", 1)), "helm")
	strip.menu.open_inventory("pot")
	strip.menu.inventory.set_cursor("pack", Vector2i(0, 0))
	await _wait(3)
	await _shot("12_inventory_rare_tooltip")
	strip.menu.close()
	strip.open_shop()
	strip.menu.inventory.set_cursor("side", Vector2i(0, 0))
	await _wait(3)
	await _shot("13_brannoc")
	strip.menu.close()
	strip.menu.open_inventory("pot")
	for it: Item in st.backpack.items().filter(func(i: Item) -> bool: return i.id == "soot"):
		st.backpack.remove(it)
		st.pot.add(it)
	strip.menu.inventory.set_cursor("stoke", "stoke")
	await _wait(3)
	await _shot("14_hearth_pot")
	strip.menu.open(GameMenu.TAB_SKILLS)
	strip.menu.open_chooser(1)
	await _wait(3)
	await _shot("15_skill_slots")
	strip.menu.close_chooser()
	strip.menu.open(GameMenu.TAB_CHARACTER)
	await _wait(3)
	await _shot("16_character_sheet")
	strip.menu.close()
	get_tree().quit()

func _place(p: Vector3) -> void:
	var hero := strip.player
	hero.global_position = strip.crowd.ground(p)
	hero.reset_physics_interpolation()
	hero.face_toward(Vector3(0, 0, -1))
	strip.rig.snap()

func _wait(n: int) -> void:
	for i in n:
		await get_tree().process_frame

func _shot(name: String) -> void:
	await RenderingServer.frame_post_draw
	var img := get_viewport().get_texture().get_image()
	var path := out_dir.path_join(name + ".png")
	img.save_png(path)
	print("capture_m1b: ", path)
