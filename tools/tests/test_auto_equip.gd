extends "res://tools/tests/test_base_m4a.gd"
## Auto-equip on pickup (owner 2026-12-03): picked-up gear goes straight into its slot when that slot is empty and the
## hero can wear it (level met; the first empty ring slot for a ring; no two-hander and off-hand clash). Worn gear is
## never swapped. The rule (`CharacterState.auto_equip_slot`), the pickup in the world with its "Equipped:" message,
## the Options toggle (Gameplay, on by default, off sends everything to the backpack) and the `tools/play.sh autoequip`
## start (a new level 2 hero with gear on the ground, never saved).
## Run:
##   godot --headless --audio-driver Dummy --fixed-fps 60 --path . res://tools/tests/test_auto_equip.tscn

var w: Overworld

func run() -> void:
	_rule()
	_setting()
	await _world()
	Tuning.auto_equip = true

func _eq(bid: String, lvl := 1) -> Item:
	return Item.make_equip(bid, "plain", lvl)

## The rule alone, on a bare CharacterState.
func _rule() -> void:
	var st := CharacterState.new()
	st.reset_new(0)
	check(st.equipment.has("main_hand") and st.auto_equip_slot(_eq("gutting_lancet")) == "",
		"a weapon with the main hand worn is not auto-equipped (worn gear is never swapped)")
	check(st.auto_equip_slot(_eq("wool_hood")) == "helm", "a hood with no helm worn goes on the head")
	check(st.auto_equip_slot(_eq("rope_belt", 3)) == "", "a level 3 belt on a level 1 hero is not auto-equipped")
	check(st.auto_equip_slot(Item.make("cinder", "smoor")) == "" and st.auto_equip_slot(null) == "",
		"a Cinder (not equipment) and nothing are not auto-equipped")
	check(st.auto_equip_slot(Loot.make_frozen("ring", 5, 0.0, "normal")) == "", "a Frozen block is not auto-equipped")
	check(st.auto_equip_slot(_eq("ring")) == "ring_l", "a ring goes to the first empty ring slot (left)")
	st.equipment["ring_l"] = st.new_item(_eq("ring"))
	check(st.auto_equip_slot(_eq("ring")) == "ring_r", "with the left ring worn, a ring goes to the right")
	st.equipment["ring_r"] = st.new_item(_eq("ring"))
	check(st.auto_equip_slot(_eq("ring")) == "", "with both rings worn, a ring is not auto-equipped")
	# Two-hander clashes: nothing is moved to make room.
	st.add_xp(Rules.xp_for_level(5) - st.xp)
	st.equipment.erase("main_hand")
	st.equipment["off_hand"] = st.new_item(_eq("clay_vessel"))
	check(st.auto_equip_slot(_eq("driftwood_staff", 3)) == "", "a two-handed staff is not auto-equipped while an off-hand is worn")
	check(st.auto_equip_slot(_eq("gutting_lancet")) == "main_hand", "a one-handed lancet with an empty main hand goes on")
	st.equipment.erase("off_hand")
	check(st.auto_equip_slot(_eq("driftwood_staff", 3)) == "main_hand", "a two-handed staff with both hands empty goes on")
	st.equipment["main_hand"] = st.new_item(_eq("driftwood_staff", 3))
	check(st.auto_equip_slot(_eq("clay_vessel")) == "", "an off-hand is not auto-equipped while a two-hander is worn")

## The Options entry: Gameplay, on by default, and it drives Tuning.auto_equip.
func _setting() -> void:
	check(Settings.DEFAULTS.gameplay.get("auto_equip", false) == true, "the Auto-equip setting is on by default")
	check(Settings.TUNING.get("gameplay/auto_equip", "") == "auto_equip", "the setting drives Tuning.auto_equip")
	check(GameData.text("set_gameplay_auto_equip") != "set_gameplay_auto_equip" and GameData.text("msg_auto_equipped").contains("%s"),
		"the option's name and the 'Equipped:' message have strings")
	var before: Variant = Settings.get_value("gameplay", "auto_equip")
	Settings.set_value("gameplay", "auto_equip", false)
	check(Tuning.auto_equip == false, "turning the setting off turns auto-equip off")
	Settings.set_value("gameplay", "auto_equip", before)
	check(Tuning.auto_equip == true, "and on again")

func _entry_for(bid: String) -> Dictionary:
	for e: Dictionary in w.ground.entries():
		if e.item != null and e.item.id == bid:
			return e
	return {}

## The `tools/play.sh autoequip` start, then each pickup in the world.
func _world() -> void:
	Tuning.hit_stop = false
	Tuning.whiteout = false
	w = load("res://scenes/main/world.tscn").instantiate()
	w.auto_equip_check = true
	w.save_path = "user://test_auto_equip_unused.json"
	add_child(w)
	for i in 600:
		if w.ready_done:
			break
		await frames(1)
	await frames(2)
	var st := w.player.state
	check(w.ready_done and w.current.zone_id == CharacterState.TOWN and not w.save_enabled and w.new_hero,
		"the autoequip start: a new hero in Saltwick Hold, never saved")
	check(st.level == 2 and st.equipment.size() == 1 and st.equipment.has("main_hand"), "level 2, wearing only the starting lancet")
	check(w.ground.count() == 11, "eleven pieces of gear on the ground (%d)" % w.ground.count())
	var on_nav := 0
	for e: Dictionary in w.ground.entries():
		if reachable(w, w.player.global_position, e.pos):
			on_nav += 1
	check(on_nav == w.ground.count(), "every piece is a walk away (%d of %d)" % [on_nav, w.ground.count()])
	Tuning.auto_equip = true
	var def0 := st.defence()
	var worn := {"wool_hood": "helm", "quilted_coat": "body", "mittens": "gloves", "fur_boots": "boots",
		"clay_vessel": "off_hand", "amulet": "amulet"}
	for bid: String in worn:
		var e := _entry_for(bid)
		var it: Item = e.item
		var pack := st.backpack.items().size()
		check(w.pick_up(e), "%s picked up" % bid)
		check(st.equipment.get(worn[bid]) == it and st.backpack.items().size() == pack and not w.ground.entries().has(e),
			"%s goes straight on (%s), not into the backpack" % [bid, worn[bid]])
		check(w.hud.message_label.text == GameData.text("msg_auto_equipped") % it.display_name(),
			"the message says '%s'" % w.hud.message_label.text)
	var r1: Item = _entry_for("ring").item
	w.pick_up(_entry_for("ring"))
	var r2: Item = _entry_for("ring").item
	w.pick_up(_entry_for("ring"))
	check(st.equipment.get("ring_l") == r1 and st.equipment.get("ring_r") == r2, "the first ring goes left, the second right")
	for bid: String in ["rope_belt", "driftwood_staff", "gutting_lancet"]:
		var it: Item = _entry_for(bid).item
		var mh: Item = st.equipment.main_hand
		check(w.pick_up(_entry_for(bid)) and st.backpack.has(it) and not st.equipment.values().has(it) and st.equipment.main_hand == mh,
			"%s goes to the backpack (level, two-hander or full slot), worn gear unchanged" % bid)
	check(st.defence() > def0, "the worn gear counts (Defence %.0f, was %.0f)" % [st.defence(), def0])
	# Off: gear goes to the backpack even with its slot empty.
	var hood: Item = st.unequip("helm")
	st.gear_changed()
	var e2 := w.ground.drop(hood, 0, w.player.global_position + Vector3(1, 0, 0))
	Settings.set_value("gameplay", "auto_equip", false)
	check(w.pick_up(e2) and st.backpack.has(hood) and not st.equipment.has("helm"), "with the option off, a hood goes to the backpack though the head is bare")
	Settings.set_value("gameplay", "auto_equip", true)
	# A full backpack does not stop gear that goes straight on.
	st.backpack.remove(hood)
	while st.backpack.add(st.new_item(Item.make("cinder", "smoor"))):
		pass
	var e3 := w.ground.drop(hood, 0, w.player.global_position + Vector3(1, 0, 0))
	check(w.pick_up(e3) and st.equipment.get("helm") == hood, "with the backpack full, a hood still goes on an empty head")
