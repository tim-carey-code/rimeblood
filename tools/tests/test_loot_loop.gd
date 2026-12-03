extends "res://tools/tests/test_base.gd"
## A scripted M1b playthrough on the strip with drops on: the plan's seven owner checks at the rules level,
## plus the skill-slot screen. A new hero farms two clears (every kill rolls §6's table; gold is walked over),
## opens the start chest, buys the 2-socket lancet from Brannoc, socket Tallow then Soot (Banked Fire) and the
## wrong order in a second lancet (nothing), stokes the Hearth-Pot (3 Soot -> Peat, 3 Rough Amber -> Cut Amber),
## watches Leech Bolt's sheet damage go 1.05 -> 1.20, stashes an item, moves Clot Shards to the core slot, and
## reloads the save to find the stash and the slots as they were. Gamepad presses are real joypad events on a
## private device id (see test_inventory.gd). Uses only user://test_* saves. Run:
##   godot --headless --audio-driver Dummy --fixed-fps 60 --path . res://tools/tests/test_loot_loop.tscn

const SAVE := "user://test_loot_loop_save.json"
const DEVICE := 7
const BUTTONS := {"A": JOY_BUTTON_A, "B": JOY_BUTTON_B, "X": JOY_BUTTON_X, "Y": JOY_BUTTON_Y, "Start": JOY_BUTTON_START,
	"Back": JOY_BUTTON_BACK, "LB": JOY_BUTTON_LEFT_SHOULDER, "RB": JOY_BUTTON_RIGHT_SHOULDER,
	"up": JOY_BUTTON_DPAD_UP, "down": JOY_BUTTON_DPAD_DOWN, "left": JOY_BUTTON_DPAD_LEFT, "right": JOY_BUTTON_DPAD_RIGHT}

var strip: Strip
var hero: Player
var gold_per_clear: Array[int] = []
var drops_per_clear: Array[int] = []

func _init() -> void:
	watchdog_s = 300.0

func bind_test_pad() -> void:
	for prop in ProjectSettings.get_property_list():
		var pname: String = prop.name
		if not pname.begins_with("input/") or not InputMap.has_action(pname.trim_prefix("input/")):
			continue
		for e: InputEvent in ProjectSettings.get_setting(pname).events:
			if e is InputEventJoypadButton or e is InputEventJoypadMotion:
				var c := e.duplicate() as InputEvent
				c.device = DEVICE
				InputMap.action_add_event(pname.trim_prefix("input/"), c)
	# Godot's built-in menu navigation (focus moves, A presses a focused button) for the test pad.
	for pair: Array in [["ui_accept", JOY_BUTTON_A], ["ui_up", JOY_BUTTON_DPAD_UP], ["ui_down", JOY_BUTTON_DPAD_DOWN],
			["ui_left", JOY_BUTTON_DPAD_LEFT], ["ui_right", JOY_BUTTON_DPAD_RIGHT]]:
		var b := InputEventJoypadButton.new()
		b.button_index = pair[1]
		b.device = DEVICE
		InputMap.action_add_event(pair[0], b)

func pad(button: String, times := 1) -> void:
	for t in times:
		for pressed in [true, false]:
			var b := InputEventJoypadButton.new()
			b.button_index = BUTTONS[button]
			b.pressed = pressed
			b.pressure = 1.0 if pressed else 0.0
			b.device = DEVICE
			Input.parse_input_event(b)
			await frames(2)

func key_action(action: String, hold := 1) -> void:
	var e := InputEventAction.new()
	e.action = action
	e.pressed = true
	Input.parse_input_event(e)
	await frames(hold + 1)
	e = InputEventAction.new()
	e.action = action
	e.pressed = false
	Input.parse_input_event(e)
	await frames(2)

func put_hero(p: Vector3) -> void:
	var map := strip.get_world_3d().navigation_map
	hero.global_position = strip.crowd.ground(NavigationServer3D.map_get_closest_point(map, p))
	hero.reset_physics_interpolation()
	hero.path = PackedVector3Array()
	strip.rig.snap()

## One clear: every hostile dies to the hero; the hero then walks over every gold pile and potion.
func clear_road() -> void:
	hero.god = true
	var g0 := hero.state.gold
	var d0 := strip.ground.drops
	for i in 6:
		for e in strip.crowd.enemies.duplicate():
			if e.alive and e.team == Enemy.Team.HOSTILE:
				strip.crowd.damage_enemy(e, 1.0e5, hero)
		await frames(5)
	await frames(60)
	for e in strip.ground.entries().duplicate():
		if GroundItems.is_auto(e) and e.decision.show:
			put_hero(e.pos)
			await frames(2)
	gold_per_clear.append(hero.state.gold - g0)
	drops_per_clear.append(strip.ground.drops - d0)
	put_hero(strip.respawn_point())
	await frames(2)
	strip.rest()
	await frames(5)

func run() -> void:
	CharacterState.delete_save(SAVE)
	bind_test_pad()
	strip = await make_strip(SAVE, true, true)
	strip.loot_rng.seed = 20261128
	hero = strip.player
	var st := hero.state
	check(st.gold == 0 and st.equipment.get("main_hand", null) != null and not st.chest_opened, "a new M1b hero: no gold, a Plain Gutting Lancet in hand, the chest still shut")

	# --- Check 3: the equipped lancet shows on the hero's hand ---
	await frames(5)
	var gv := hero.gear_view
	var sk := gv.skeleton()
	check(gv.main_attachment != null and gv.main_attachment.bone_name == HeroGear.MAIN_BONE and gv.main_attachment.get_parent() == sk,
		"check 3: the main hand is a BoneAttachment3D on the rig's right-hand socket '%s' (M3: a real hand)" % HeroGear.MAIN_BONE)
	check(gv.main_node != null and gv.main_node.name == "Item_gutting_lancet" and gv.main_node.get_parent() == gv.main_attachment, "check 3: the lancet's mesh hangs on that attachment")
	var bone := sk.find_bone(HeroGear.MAIN_BONE)
	var want := (sk.global_transform * sk.get_bone_global_pose(bone)).origin
	check(gv.main_attachment.global_position.distance_to(want) < 0.02, "check 3: the attachment follows the bone's pose")
	hero.play_action(&"attack")
	var p0 := gv.main_node.global_position
	await frames(12)
	check(gv.main_node.global_position.distance_to(p0) > 0.05, "check 3: it moves with the arm when the hero swings (%.2f m)" % gv.main_node.global_position.distance_to(p0))

	# --- Two clears: the drop roll on the strip, gold walked over ---
	await clear_road()
	await clear_road()
	check(strip.loot_rolls >= 90, "every kill rolled the drop table (%d rolls in two clears of 45)" % strip.loot_rolls)
	check(gold_per_clear[0] > 0 and gold_per_clear[1] > 0, "gold drops and is picked up by walking over it (%s gold per clear)" % str(gold_per_clear))
	print("  drops per clear %s, gold per clear %s" % [str(drops_per_clear), str(gold_per_clear)])

	# --- Check 1: labels show quality; the sound tells a Rare ---
	strip.ground.clear()
	var at := strip.respawn_point() + Vector3(4, 0, -3)
	var rare := Loot.make_item("wool_hood", "rare", 3, strip.loot_rng)
	var magic := Loot.make_item("wool_hood", "magic", 3, strip.loot_rng)
	var plain := Item.make_equip("wool_hood", "plain", 3)
	var sock := Item.make_equip("gutting_lancet", "plain", 3, 2)
	var fine := Item.make_equip("quilted_coat", "fine", 3)
	fine.fine = 9
	var worn := Item.make_equip("fur_boots", "worn", 3)
	var made := {}
	for pair: Array in [["rare", rare], ["magic", magic], ["plain", plain], ["socketed", sock], ["fine", fine], ["worn", worn]]:
		var n0 := strip.ground.sound_log.size()
		made[pair[0]] = strip.ground.drop(pair[1], 0, at + Vector3(made.size() * 0.9, 0, 0))
		made[pair[0] + "_sound"] = strip.ground.sound_log[n0] if strip.ground.sound_log.size() > n0 else ""
	var lr: Label3D = made.rare.label
	check(lr.modulate == Item.COLOURS.rare and lr.text.begins_with(rare.display_name()) and lr.text.contains("Wool Hood"),
		"check 1: a Rare's label is yellow and names it, with the base under (%s)" % lr.text.replace("\n", " / "))
	check((made.magic.label as Label3D).modulate == Item.COLOURS.magic and (made.plain.label as Label3D).modulate == Item.COLOURS.plain and (made.socketed.label as Label3D).modulate == Item.COLOURS.socketed,
		"check 1: Magic labels are blue, Plain white, socketed whites grey")
	check(made.rare_sound == "rare" and made.magic_sound == "magic" and made.plain_sound == "plain" and made.socketed_sound == "socketed",
		"check 1: each quality plays its own drop sound (rare: %s, magic: %s, plain: %s)" % [made.rare_sound, made.magic_sound, made.plain_sound])
	check(made.rare.beam != null and made.magic.beam == null, "check 1: a Rare gets a beam, a Magic item does not")
	# View / Back is the full map since the M4a owner playtest: labels are L (and the Options tab on a pad).
	await key_action("toggle_labels")
	await frames(2)
	check(not st.labels and not lr.visible, "L turns item labels off")
	var alt := InputEventAction.new()
	alt.action = "show_labels"
	alt.pressed = true
	Input.parse_input_event(alt)
	await frames(3)
	check(lr.visible, "holding Alt shows them while they are off")
	alt = InputEventAction.new()
	alt.action = "show_labels"
	alt.pressed = false
	Input.parse_input_event(alt)
	await key_action("toggle_labels")
	await frames(2)
	check(st.labels and lr.visible, "L turns them on again")

	# --- Check 2: the Default filter ---
	check(st.filter == "default" and not (made.worn.node as Node3D).visible and made.worn_sound == "", "check 2: the Default filter hides Worn junk (no label, no sound)")
	check((made.socketed.node as Node3D).visible and (made.fine.node as Node3D).visible and (made.plain.node as Node3D).visible,
		"check 2: it keeps socketed and Fine whites (and plain ones before level 11)")
	await key_action("cycle_filter")
	check(st.filter == "strict" and not (made.plain.node as Node3D).visible and (made.socketed.node as Node3D).visible, "Z cycles to Strict: unsocketed Plain hides, socketed stays")
	for i in 3:
		await key_action("cycle_filter")
	check(st.filter == "default", "Z cycles round to Default")
	strip.ground.clear()

	# --- Owner playtest 2026-12-01: items on top of each other, chosen on the pad ---
	var pile_at := strip.respawn_point() + Vector3(4, 0, -3)
	var pile: Array[Dictionary] = []
	for base: String in ["wool_hood", "fur_boots", "quilted_coat"]:
		pile.append(strip.ground.drop(Item.make_equip(base, "plain", 3), 0, pile_at + Vector3(0.05 * pile.size(), 0, 0)))
	put_hero(pile_at + Vector3(0, 0, 0.6))
	await frames(3)
	var first: Dictionary = strip.nearest_use(hero).get("entry", {})
	check(strip.loot_in_reach(hero).size() == 3 and pile.has(first), "three drops in one spot: all three in reach, A would take one")
	hero.device = Player.Device.PAD
	strip.hud._msg_t = 0.0      # (the filter's message would hold the line for 2.5 s)
	await frames(3)
	check(strip.hud.message_label.text.contains(GameData.text("hint_loot_next") % ["D-right", pile.find(first) + 1, 3]),
		"the hint says D-right picks the next (%s)" % strip.hud.message_label.text)
	await pad("right")
	var second_pick: Dictionary = strip.nearest_use(hero).get("entry", {})
	check(pile.has(second_pick) and second_pick != first and strip.ground.highlighted() == second_pick, "D-right moves A's pick to another drop (its label grows)")
	await pad("right")
	var third_pick: Dictionary = strip.nearest_use(hero).get("entry", {})
	check(pile.has(third_pick) and third_pick != first and third_pick != second_pick, "D-right again: the third")
	var chosen: Item = third_pick.item
	await pad("A")
	check((st.backpack.has(chosen) or st.equipment.values().has(chosen)) and strip.ground.count() == 2, "A takes the chosen drop, not the nearest (to the backpack, or worn by auto-equip)")
	await pad("right")
	await pad("right")
	await pad("A")
	await pad("A")
	check(strip.ground.count() == 0, "D-right and A pick up the rest")
	for it: Item in st.backpack.items():
		if it.id in ["wool_hood", "fur_boots", "quilted_coat"]:
			st.backpack.remove(it)

	# --- Check 4: buy the lancet; Tallow then Soot makes Banked Fire; the wrong order does not ---
	if st.gold < 300:
		print("  topping gold up from %d to 300 (two lancets)" % st.gold)
		st.gold = 300
	st.level = maxi(st.level, 4)
	put_hero(strip.chest.global_position + Vector3(0, 0, -1.6))
	await frames(3)
	await pad("A")
	check(st.chest_opened and strip.ground.count() == 8, "the start chest opens once (A next to it): 8 things on the ground")
	var picked := 0
	for i in 12:
		var e := strip.ground.nearest(hero.global_position, 50.0)
		if e.is_empty():
			break
		put_hero(e.pos)
		await frames(2)
		await pad("A")
		picked += 1
	var have := func(id: String) -> int:
		return st.backpack.items().filter(func(it: Item) -> bool: return it.id == id).size()
	check(have.call("tallow") == 1 and have.call("soot") == 4 and have.call("amber_rough") == 3, "it held 1 Tallow, 4 Soot and 3 Rough Amber, picked up with A (%d presses)" % picked)
	put_hero(strip.chest.global_position + Vector3(0, 0, -1.6))
	await frames(2)
	await pad("A")
	check(strip.ground.count() == 0, "a second A on the chest finds it empty (once per save)")
	strip.menu.close()
	put_hero(strip.brannoc.global_position + Vector3(0.8, 0, -1.2))
	await frames(3)
	await pad("A")
	var view := strip.menu.inventory
	check(strip.menu.is_open() and view.side == "shop", "A next to Brannoc opens his stock beside the backpack")
	var g0 := st.gold
	var bought := strip.vendor.guaranteed
	view.set_cursor("side", Vector2i(0, 0))
	await pad("A")
	check(st.backpack.has(bought) and st.gold == g0 - 150 and bought.sockets == 2 and bought.quality == "plain", "check 4: the 2-socket Plain Gutting Lancet costs 150 and goes in the backpack")
	var second := strip.vendor.guaranteed
	await pad("A")
	check(st.backpack.has(second) and second != bought, "Brannoc restocks one: a second 2-socket lancet bought")
	var sheet_before: float = hero.skills.leech_bolt_sheet()[2]
	var rng := RandomNumberGenerator.new()
	rng.seed = 4
	var cinder := func(id: String) -> Item:
		return st.backpack.items().filter(func(it: Item) -> bool: return it.id == id)[0]
	# Socket through the screen: hold the Cinder (A), A on the lancet.
	for id in ["tallow", "soot"]:
		var c: Item = cinder.call(id)
		view.set_cursor("pack", st.backpack.pos_of(c))
		await pad("A")
		view.set_cursor("pack", st.backpack.pos_of(bought))
		await pad("A")
	check(bought.forging == "banked_fire", "check 4: Tallow, then Soot, in the 2-socket lancet makes Banked Fire (%s)" % view.last_message)
	await key_action("debug_drop_cinders")
	for i in 4:
		var e := strip.ground.nearest(hero.global_position, 50.0)
		if e.is_empty():
			break
		put_hero(e.pos)
		await frames(2)
		strip.pick_up(e)
	for id in ["soot", "tallow"]:
		var c: Item = cinder.call(id)
		view.set_cursor("pack", st.backpack.pos_of(c))
		await pad("A")
		view.set_cursor("pack", st.backpack.pos_of(second))
		await pad("A")
	check(second.socketed.size() == 2 and second.forging == "" and second.display_name() == "Gutting Lancet", "check 4: the wrong order (Soot, then Tallow) in the second lancet makes nothing")

	# --- Check 6: the sheet's Leech Bolt damage, plain lancet -> Banked Fire ---
	check(is_equal_approx(sheet_before, 1.05), "check 6: with the plain lancet the sheet's Leech Bolt gear bracket is x1.05")
	await pad("B")
	await key_action("inventory")
	check(view.side == "pot", "away from the smith, the inventory's side panel is the Hearth-Pot (X equips instead of selling)")
	view.set_cursor("pack", st.backpack.pos_of(bought))
	await pad("X")
	var roll := int(bought.forging_roll.damage_pct)
	var after: float = hero.skills.leech_bolt_sheet()[2]
	check(st.equipment.main_hand == bought and is_equal_approx(after, 1.11 + roll / 100.0) and after >= 1.16 and after <= 1.24,
		"check 6: wielding Banked Fire it is x%.2f (its roll +%d%%; +16-24%%, x1.20 on an average roll)" % [after, roll])
	strip.menu.switch_tab(1)
	await frames(2)
	var sheet: String = CharacterView.skill_line("leech_bolt", hero)
	check(sheet.contains("gear ×%.2f" % after), "the character sheet shows it (%s)" % sheet)
	bought.forging_roll.damage_pct = 9
	st.gear_changed()
	check(is_equal_approx(hero.skills.leech_bolt_sheet()[2], 1.20), "with the average roll (+9%) the sheet reads x1.20: about 15% over the plain lancet")
	bought.forging_roll.damage_pct = roll
	st.gear_changed()
	strip.menu.switch_tab(-1)
	await frames(2)

	# --- Check 5: the Hearth-Pot ---
	check(view.side == "pot", "the side panel is the Hearth-Pot")
	for id in ["soot", "soot", "soot"]:
		view.set_cursor("pack", st.backpack.pos_of(cinder.call(id)))
		await pad("X")
	await pad("Y")
	check(st.pot.count() == 1 and (st.pot.items()[0] as Item).id == "peat", "check 5: 3 Soot become 1 Peat (%s)" % view.last_message)
	view.set_cursor("side", Vector2i(0, 0))
	await pad("X")
	for i in 3:
		view.set_cursor("pack", st.backpack.pos_of(cinder.call("amber_rough")))
		await pad("X")
	await pad("Y")
	check(st.pot.count() == 1 and (st.pot.items()[0] as Item).id == "amber_cut", "check 5: 3 Rough Amber become 1 Cut Amber")
	check(st.forgings_known.has("banked_fire"), "the recipe list now shows Banked Fire (made once)")
	await pad("B")

	# --- Check 7 (part 1): stash an item ---
	put_hero(strip.stash_box.global_position + Vector3(0, 0, -1.6))
	await frames(3)
	await pad("A")
	check(view.side == "stash", "A next to the stash opens it")
	view.set_cursor("pack", st.backpack.pos_of(second))
	await pad("X")
	check(st.stash.has(second), "check 7: the wrong-order lancet goes into the stash")
	var stashed_uid := second.uid
	await pad("B")

	# --- The skill-slot screen ---
	check(st.slots == CharacterState.DEFAULT_SLOTS and st.slots == ["basic_attack", "leech_bolt", "", "", "", ""],
		"a new hero's slots hold only what it starts with: basic and Leech Bolt, the rest empty (owner playtest 2026-12-01)")
	st.skill_points += 1
	check(st.place_skill("clot_shards") and st.slots[2] == "clot_shards", "a skill's first point puts it on the first empty slot")
	st.ranks["red_mist"] = 1
	st.ranks["raise_thrall"] = 1
	st.slots = CharacterState.M1A_SLOTS.duplicate()     # the layout the rest of this check was written on
	await key_action("skills_menu")
	check(strip.menu.is_open() and strip.menu.tabs.current_tab == GameMenu.TAB_SKILLS and get_tree().paused, "K opens the skills tab (it pauses)")
	strip.menu.skills.set_cursor("slots", 1)
	await pad("A")
	check(strip.menu._choosing == 1, "A on the core slot (X / right mouse) opens the skill list")
	var target_i: int = strip.menu.skills.chooser_options.find("clot_shards")
	strip.menu.skills.chooser_at = 0
	await pad("down", target_i)
	await pad("A")
	check(st.slots[1] == "clot_shards" and st.slots[2] == "leech_bolt", "the d-pad and A put Clot Shards on the core slot; Leech Bolt swaps to slot 1")
	await pad("B")
	await frames(30)       # buttons held while a menu closes wait for a release (skills.block_held)
	var shards0 := int(hero.skills.used.get("clot_shards", 0))
	var bolts0 := int(hero.skills.used.get("leech_bolt", 0))
	await key_action("skill_1", 20)
	check(int(hero.skills.used.get("clot_shards", 0)) > shards0 and int(hero.skills.used.get("leech_bolt", 0)) == bolts0, "now X / right mouse casts Clot Shards, not Leech Bolt")
	await frames(30)
	await key_action("skill_2", 20)
	check(int(hero.skills.used.get("leech_bolt", 0)) > bolts0, "and Y / 1 casts Leech Bolt")
	check(strip.hud._slots[1][1].text == GameData.skill_name("clot_shards"), "the HUD's action bar shows it")
	# In combat the swap is refused.
	var foe: Enemy = strip.crowd.spawn_enemy(load("res://data/enemies/hollowed.tres"), hero.global_position + Vector3(3, 0, 0), {"level": 1, "aggro": true})
	await frames(2)
	strip.menu.open(GameMenu.TAB_SKILLS)
	check(not strip.menu.assign(4, "") and st.slots[4] == "red_mist" and strip.menu.last_message == GameData.text("msg_in_combat"), "in combat the slot screen refuses (%s)" % strip.menu.last_message)
	strip.menu.close()
	strip.crowd.damage_enemy(foe, 1.0e5, hero)
	strip.crowd.clear_hostiles()
	await frames(300)
	strip.menu.open(GameMenu.TAB_SKILLS)
	check(strip.menu.assign(5, "red_mist") and st.slots[5] == "red_mist" and st.slots[4] == "", "out of combat it works (Red Mist to slot 4; slot 3 empties)")
	strip.menu.close()

	# --- Check 7 (part 2), and the slots: save, reload, still there ---
	strip.save_game()
	var slots_before := st.slots.duplicate()
	var main_before: Item = st.equipment.main_hand
	strip.queue_free()
	await frames(3)
	strip = await make_strip(SAVE, false, true)
	hero = strip.player
	var st2 := hero.state
	var back: Array = st2.stash.items().filter(func(it: Item) -> bool: return it.uid == stashed_uid)
	check(back.size() == 1 and (back[0] as Item).socketed.size() == 2 and (back[0] as Item).socketed[0].id == "soot", "check 7: after a reload the stashed lancet is still there, Cinders and all")
	check(st2.slots == slots_before, "the skill slots survive the reload (%s)" % str(st2.slots))
	var m2: Item = st2.equipment.get("main_hand", null)
	check(m2 and m2.forging == "banked_fire" and m2.forging_roll == main_before.forging_roll and hero.gear_view.main_node != null, "Banked Fire is still in hand, on the hand bone")
	check(st2.chest_opened, "the chest stays opened for this save")
	var s1 := int(hero.skills.used.get("clot_shards", 0))
	await key_action("skill_1", 20)
	check(int(hero.skills.used.get("clot_shards", 0)) > s1, "after the reload X / right mouse still casts Clot Shards")
	# The Last Wick, the debug unique.
	await key_action("debug_drop_unique")
	var wick := strip.ground.nearest(hero.global_position, 10.0)
	check(not wick.is_empty() and (wick.item as Item).unique_id == "the_last_wick" and (wick.label as Label3D).modulate == Item.COLOURS.unique and wick.beam != null,
		"F7 drops The Last Wick: a gold label and a beam")
	# A left click on an item's label walks there and picks it up (keyboard and mouse).
	strip.ground.clear()
	var ring := Item.make_equip("ring", "magic", 1)
	ring.affixes = [{"id": "of_marrow", "rank": 0, "value": 1}]
	var spot := hero.global_position + Vector3(3.5, 0, -3.5)
	var e := strip.ground.drop(ring, 0, strip.crowd.ground(NavigationServer3D.map_get_closest_point(strip.get_world_3d().navigation_map, spot)))
	await frames(2)
	var sp := strip.rig.camera.unproject_position((e.pos as Vector3) + Vector3(0, GroundItems.LABEL_HEIGHT, 0))
	for pressed in [true, false]:
		var b := InputEventMouseButton.new()
		b.button_index = MOUSE_BUTTON_LEFT
		b.pressed = pressed
		b.position = sp
		b.global_position = sp
		Input.parse_input_event(b)
		await frames(1)
	for i in 120:
		await frames(1)
		if hero.state.backpack.has(ring) or hero.state.equipment.values().has(ring):
			break
	check((hero.state.backpack.has(ring) or hero.state.equipment.values().has(ring)) and strip.ground.count() == 0, "a left click on an item's label walks there and picks it up")
	CharacterState.delete_save(SAVE)
