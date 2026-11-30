extends "res://tools/tests/test_inventory.gd"
## M4d section 1: Frozen loot and Tinder (GAME_PLAN.md §6, "Frozen drops: the exact rule", and the Hearth-Pot's Thaw).
## The live rates (4% normal, 8% Whiteout, 10% bosses) per equipment roll from monsters and chests, never vendors,
## gambling or the Hearth-Pot; seed determinism; the full output space of a thaw; Tinder (none, a stack, exactly one
## burned); the stored snapshot (type, ilvl + 3, magic find, source) through a save and reload, not the hero's gear;
## a block cannot be worn or socketed but can be stashed; its beam and cracking cue in every filter preset; the pot on a
## pad (X in, Y stokes) and with the mouse (click Stoke); and Banked Fire made end to end on a thawed lancet.
## Uses only user://test_* saves. Run:
##   godot --headless --audio-driver Dummy --fixed-fps 60 --path . res://tools/tests/test_frozen.tscn

const FZ_SAVE := "user://test_frozen_save.json"

func rng(s: int) -> RandomNumberGenerator:
	var r := RandomNumberGenerator.new()
	r.seed = s
	return r

func dicts(drops: Array) -> Array:
	return drops.map(func(d: Dictionary) -> Variant:
		return d.item.to_dict() if d.kind == "item" else d)

func types() -> Array[String]:
	var out: Array[String] = []
	for b: Dictionary in GameData.items().bases.values():
		if not out.has(str(b.type)):
			out.append(str(b.type))
	return out

func run() -> void:
	_rates()
	_determinism()
	_output_space()
	_pot_rules()
	_snapshot_save()
	_cannot_wear()
	_beam_and_cue()
	_forging_end_to_end()
	await _pot_ui()

# --- The rates ----------------------------------------------------------------------------------

func _rates() -> void:
	check(is_equal_approx(Loot.frozen_rate("normal"), 0.04) and is_equal_approx(Loot.frozen_rate("champion"), 0.04)
			and is_equal_approx(Loot.frozen_rate("unique"), 0.04), "Frozen: 4% from normal, champion and unique monsters")
	check(is_equal_approx(Loot.frozen_rate("normal", true), 0.08) and is_equal_approx(Loot.frozen_rate("champion", true), 0.08),
		"Frozen: 8% in the Whiteout")
	check(is_equal_approx(Loot.frozen_rate("boss"), 0.10), "Frozen: 10% from bosses")
	# Measured per equipment roll: 20,000 each, within 4 standard errors.
	for row: Array in [["normal", false], ["normal", true], ["boss", false]]:
		var p := Loot.frozen_rate(row[0], row[1])
		var r := rng(11 + int(p * 1000))
		var n := 20000
		var fz := 0
		for i in n:
			var it := Loot.roll_equipment(8, 0.0, str(row[0]), r, p)
			if it and it.kind == "frozen":
				fz += 1
		var se := sqrt(p * (1.0 - p) / n)
		check(absf(fz / float(n) - p) < 4.0 * se, "measured Frozen share %.4f against %.2f (%s%s)" % [fz / float(n), p, row[0], ", Whiteout" if row[1] else ""])
	# Every source that is not a monster or chest roll makes its items without the Frozen step.
	var r2 := rng(5)
	var any := false
	for i in 3000:
		var bids: Array = GameData.items().bases.keys()
		var g := Gambler.roll(str(bids[i % bids.size()]), 10, r2)
		any = any or g.kind == "frozen"
	check(not any, "gambling never gives a Frozen block (3,000 gambles)")
	var v := Vendor.new()
	var vany := false
	for i in 40:
		v.restock(5, float(i) * 400.0)
		vany = vany or v.stock.items().any(func(it: Item) -> bool: return it.kind == "frozen")
	check(not vany, "Brannoc never sells a Frozen block (40 restocks)")
	var pot_any := false
	for i in 500:
		var t := Loot.thaw(Loot.make_frozen(types()[i % types().size()], 6, 0.0, "normal"), r2)
		pot_any = pot_any or (t != null and t.kind == "frozen")
	check(not pot_any, "a thaw never gives another Frozen block")
	var old := Tuning.frozen_drops
	Tuning.frozen_drops = false
	var w := GameWorld.new()
	check(w.frozen_chance("normal") == 0.0 and w.frozen_chance("boss") == 0.0, "Tuning.frozen_drops off: no Frozen anywhere")
	Tuning.frozen_drops = true
	check(is_equal_approx(w.frozen_chance("normal"), 0.04) and is_equal_approx(w.frozen_chance("boss"), 0.10),
		"the world's chance: 4% per kill, 10% for a boss, outside the Whiteout")
	Tuning.frozen_drops = old
	w.free()

func _determinism() -> void:
	var same := true
	var saw_frozen := false
	for s in 60:
		var a := dicts(Loot.roll_source("act_boss", 9, "boss", 40.0, rng(100 + s), 0.10))
		var b := dicts(Loot.roll_source("act_boss", 9, "boss", 40.0, rng(100 + s), 0.10))
		same = same and JSON.stringify(a) == JSON.stringify(b)
		saw_frozen = saw_frozen or a.any(func(d: Variant) -> bool: return d is Dictionary and d.get("kind") == "frozen")
	check(same and saw_frozen, "the drop roll with Frozen on is a pure function of its seed (60 seeds; Frozen seen)")
	var fz := Loot.make_frozen("staff", 10, 30.0, "unique")
	check(JSON.stringify(Loot.thaw(fz, rng(7)).to_dict()) == JSON.stringify(Loot.thaw(fz, rng(7)).to_dict()), "a thaw is a pure function of its seed")
	check(Loot.make_frozen("ring", 82, 0.0, "normal").ilvl == 83, "a block's ilvl + 3 stops at 83")

# --- What a thaw gives --------------------------------------------------------------------------

func _output_space() -> void:
	var db := GameData.items()
	var r := rng(31)
	for t: String in types():
		var bases := {}
		var qualities := {}
		var wrong := 0
		var plain_bad := 0
		var low_sockets := 0
		for i in 1500:
			var it := Loot.thaw(Loot.make_frozen(t, 10 + (i % 4), 120.0, "champion"), r)
			if it == null or it.kind != "equip" or it.type() != t:
				wrong += 1
				continue
			bases[it.id] = true
			qualities[it.quality] = true
			if it.quality == "plain" and not db.bases[it.id].get("no_fine", false):
				plain_bad += 1
			# A white that came out Fine: sockets 0 or the top half of the cap (at ilvl 13+: 3-4, never 1-2).
			if it.quality == "fine" and it.sockets > 0:
				var cap := Loot.socket_cap(it.id, "fine", it.ilvl)
				if it.sockets < int(ceil((cap + 1) / 2.0)):
					low_sockets += 1
		var expect_bases: Array = db.bases.keys().filter(func(b: String) -> bool:
			return str(db.bases[b].type) == t and Loot.eligible_bases(13).any(func(e: Array) -> bool: return e[0] == b))
		var ok_q: bool = qualities.has("magic") and qualities.has("rare") and (qualities.has("fine") or db.bases[expect_bases[0]].get("no_fine", false) or db.bases[expect_bases[0]].get("min_magic", false))
		check(wrong == 0 and bases.size() == expect_bases.size() and ok_q and plain_bad == 0 and low_sockets == 0,
			"Frozen %s thaws only into its type (%d bases), as %s; no Plain (%d), Fine sockets in the top half (%d low)" %
			[t, bases.size(), ",".join(qualities.keys()), plain_bad, low_sockets])
	# Frozen whites at ilvl 13+ on a 4-socket staff: Fine, 3-4 sockets about half the time.
	var socks := {}
	var fines := 0
	for i in 4000:
		var it := Loot.thaw(Loot.make_frozen("staff", 12, 0.0, "normal"), r)
		if it.quality == "fine":
			fines += 1
			socks[it.sockets] = int(socks.get(it.sockets, 0)) + 1
	var socketed := int(socks.get(3, 0)) + int(socks.get(4, 0))
	check(not socks.has(1) and not socks.has(2) and socks.has(3) and socks.has(4) and absf(socketed / float(fines) - 0.5) < 0.06,
		"Frozen staves (ilvl 15) thaw Fine with 3-4 sockets about half the time (%s of %d Fine)" % [str(socks), fines])

# --- The Hearth-Pot's Thaw ----------------------------------------------------------------------

func _pot_rules() -> void:
	var st := CharacterState.new()
	var pot := st.pot
	var fz := st.new_item(Loot.make_frozen("helm", 6, 0.0, "normal"))
	pot.add(fz)
	check(HearthPot.thaw_problem(pot.items()) == "need_tinder" and HearthPot.stoke(pot, st.new_uid, rng(1)) == "" and pot.has(fz) and pot.count() == 1,
		"no Tinder: the pot refuses and keeps the block")
	var tinder := st.new_item(Item.make("tinder", "tinder", 5))
	pot.add(tinder)
	check(HearthPot.stoke(pot, st.new_uid) == "" and pot.has(fz) and tinder.count == 5, "without a random number generator nothing burns")
	var fz2 := st.new_item(Loot.make_frozen("boots", 6, 0.0, "normal"))
	pot.add(fz2)
	check(HearthPot.thaw_problem(pot.items()) == "one_block" and HearthPot.stoke(pot, st.new_uid, rng(1)) == "" and pot.count() == 3 and tinder.count == 5,
		"two blocks: the pot thaws one at a time, nothing burns")
	pot.remove(fz2)
	var soot := st.new_item(Item.make("cinder", "soot"))
	pot.add(soot)
	check(HearthPot.stoke(pot, st.new_uid, rng(1)) == "" and pot.count() == 3, "a block, Tinder and anything else: no recipe")
	pot.remove(soot)
	check(HearthPot.stoke(pot, st.new_uid, rng(2)) == "thaw", "a block and Tinder: Stoke thaws")
	var out: Array = pot.items().filter(func(it: Item) -> bool: return it.kind == "equip")
	check(not pot.has(fz) and out.size() == 1 and (out[0] as Item).type() == "helm" and (out[0] as Item).uid > 0,
		"the block is gone and a helm with its own id is in the pot")
	check(pot.has(tinder) and tinder.count == 4, "exactly one Tinder burned (5 -> %d)" % tinder.count)
	pot.clear()
	var last := st.new_item(Item.make("tinder", "tinder", 1))
	pot.add(st.new_item(Loot.make_frozen("ring", 4, 0.0, "normal")))
	pot.add(last)
	check(HearthPot.stoke(pot, st.new_uid, rng(3)) == "thaw" and not pot.has(last) and pot.count() == 1, "the last Tinder of a stack burns away")
	# The thawed item takes the block's cell (same type, same size), so a full pot never loses it.
	pot.clear()
	var coat := st.new_item(Loot.make_frozen("body", 6, 0.0, "normal"))
	pot.place(coat, Vector2i(0, 0))
	var t3 := st.new_item(Item.make("tinder", "tinder", 3))
	pot.place(t3, Vector2i(2, 0))
	check(HearthPot.stoke(pot, st.new_uid, rng(4)) == "thaw" and t3.count == 2 and pot.pos_of(pot.items().filter(func(i: Item) -> bool: return i.kind == "equip")[0]) == Vector2i(0, 0),
		"the thawed coat takes the block's place")
	check(HearthPot.match_recipe([Item.make("frozen", "helm"), Item.make("tinder", "tinder")]).get("recipe", "") == "thaw", "match_recipe names Thaw")
	check(GameData.has_text("recipe_thaw") and GameData.has_text("msg_thaw_need_tinder") and GameData.has_text("msg_thaw_one_block"), "Thaw's texts exist")

# --- The snapshot through a save ----------------------------------------------------------------

func _snapshot_save() -> void:
	CharacterState.delete_save(FZ_SAVE)
	var st := CharacterState.new()
	st.reset_new(0)
	var fz := st.new_item(Loot.make_frozen("lancet", 7, 150.0, "boss"))
	st.backpack.add(fz)
	var fz_stash := st.new_item(Loot.make_frozen("staff", 9, 0.0, "champion"))
	check(st.stash.add(fz_stash), "a Frozen block can be stashed")
	var expect := JSON.stringify(Loot.thaw(fz, rng(77)).to_dict())
	check(st.save_to(FZ_SAVE) == OK, "(setup) the save is written")
	var st2 := CharacterState.new()
	var err := st2.load_from(FZ_SAVE)
	var back: Array = st2.backpack.items().filter(func(it: Item) -> bool: return it.kind == "frozen")
	var back_s: Array = st2.stash.items().filter(func(it: Item) -> bool: return it.kind == "frozen")
	check(err == "" and back.size() == 1 and back_s.size() == 1, "the blocks come back from the save (%s)" % err)
	if back.size() == 1:
		var b: Item = back[0]
		check(b.id == "lancet" and b.ilvl == 10 and b.frozen.type == "lancet" and int(b.frozen.ilvl) == 10 and is_equal_approx(float(b.frozen.mf), 150.0)
				and b.frozen.source == "boss", "the block keeps its type, ilvl + 3 (10), magic find 150 and source boss")
		# The hero's gear changes (magic find from a ring) after the drop: the thaw still uses the snapshot.
		var ring := st2.new_item(Item.make_equip("ring", "magic", 5))
		ring.affixes = [{"id": "of_the_lantern", "rank": 0, "value": 20}] if GameData.items().affixes.has("of_the_lantern") else ring.affixes
		st2.backpack.add(ring)
		st2.equip(ring, "ring_l")
		var got := Loot.thaw(b, rng(77))
		got.uid = Loot.thaw(fz, rng(77)).uid
		check(JSON.stringify(got.to_dict()) == expect, "after a reload and new gear the same seed thaws the same item (the stored roll, not the hero's)")
	if back_s.size() == 1:
		check((back_s[0] as Item).frozen.source == "champion" and (back_s[0] as Item).ilvl == 12, "the stashed block keeps its roll too")
	# A shared tab holds a block, through its own save.
	var sh := SharedStash.new()
	var shared_path := "user://test_frozen_shared.json"
	check(sh.tabs[0].add(Loot.make_frozen("axe", 5, 10.0, "normal")), "a shared stash tab takes a Frozen block")
	sh.save_to(shared_path)
	var sh2 := SharedStash.new()
	sh2.load_from(shared_path)
	var sb: Array = sh2.tabs[0].items()
	check(sb.size() == 1 and (sb[0] as Item).kind == "frozen" and (sb[0] as Item).frozen.type == "axe" and (sb[0] as Item).ilvl == 8, "and it comes back from the shared save")
	check(Item.from_dict({"kind": "frozen", "id": "nonsense", "frozen": {"type": "nonsense"}}) == null, "a block of a type this build lacks loads as nothing")
	SharedStash.delete_save(shared_path)
	CharacterState.delete_save(FZ_SAVE)

func _cannot_wear() -> void:
	var st := CharacterState.new()
	st.reset_new(0)
	st.level = 30
	var fz := st.new_item(Loot.make_frozen("helm", 3, 0.0, "normal"))
	st.backpack.add(fz)
	check(st.can_equip(fz, "helm") == "wrong_slot" and st.slot_for(fz).is_empty(), "a Frozen helm cannot be worn (no slot takes it)")
	st.equip(fz, "helm")
	check(not st.equipment.has("helm"), "equip() leaves the helm slot empty")
	var lancet := Item.make_equip("gutting_lancet", "plain", 1, 2)
	check(Forging.can_insert(lancet, fz) != "", "a block cannot go into a socket")
	check(Forging.can_insert(fz, Item.make("cinder", "soot")) == "not_host", "and nothing can be socketed into a block")
	check(Vendor.sell_price(fz) == 1, "a block sells for 1 gold (%d)" % Vendor.sell_price(fz))

func _beam_and_cue() -> void:
	var fz := Loot.make_frozen("staff", 5, 0.0, "normal")
	var all_ok := true
	for p: String in LootFilter.presets():
		for lvl in [1, 12, 30]:
			var d := LootFilter.decide(p, fz, lvl)
			all_ok = all_ok and d.show and d.beam == "frozen" and d.sound == "frozen"
	check(all_ok, "every filter preset shows a Frozen block with the frozen beam and cue, at every level")
	check(GroundItems.BEAM_COLOURS.has("frozen") and GroundItems.BEAM_COLOURS.frozen != GroundItems.BEAM_COLOURS.rare
			and GroundItems.BEAM_COLOURS.frozen != GroundItems.BEAM_COLOURS.cinder, "the frozen beam is its own cold blue")
	var slot: Dictionary = SoundBank.SLOTS.get("drop_frozen", {})
	check(not slot.is_empty() and FileAccess.file_exists("res://assets/sounds/" + str(slot.get("stand_in", ""))), "the cracking cue has its own sound slot and file")

# --- A Forging on a thawed base -----------------------------------------------------------------

func _forging_end_to_end() -> void:
	# Look for the first seed whose thawed lancet is a 2-socket Fine (the Frozen white rule): Banked Fire's base.
	var base: Item = null
	for s in 400:
		var it := Loot.thaw(Loot.make_frozen("lancet", 2, 0.0, "normal"), rng(900 + s))
		if it and it.quality == "fine" and it.sockets == 2:
			base = it
			break
	check(base != null, "a Frozen lancet thaws into a 2-socket Fine lancet (Banked Fire's base) within 400 seeds")
	if base == null:
		return
	var st := CharacterState.new()
	st.reset_new(0)
	st.new_item(base)
	var tallow := st.new_item(Item.make("cinder", "tallow"))
	var soot := st.new_item(Item.make("cinder", "soot"))
	var r := rng(5)
	check(Forging.insert(base, tallow, r) == "" and Forging.insert(base, soot, r) == "banked_fire" and base.forging == "banked_fire",
		"Tallow then Soot in the thawed lancet forms Banked Fire (%s)" % base.forging)
	check(base.display_name() != "" and base.colour() == Item.COLOURS.forging, "it shows as a Forging")

# --- On the pad and with the mouse --------------------------------------------------------------

func _pot_ui() -> void:
	CharacterState.delete_save(FZ_SAVE)
	bind_test_pad()
	strip = await make_strip(FZ_SAVE, false, true)
	hero = strip.player
	view = strip.menu.inventory
	var st := hero.state
	st.level = 5
	st.backpack.clear()
	st.pot.clear()
	var fz := st.new_item(Loot.make_frozen("dagger", 4, 0.0, "normal"))
	var tinder := st.new_item(Item.make("tinder", "tinder", 3))
	st.backpack.place(fz, Vector2i(0, 0))
	st.backpack.place(tinder, Vector2i(2, 0))
	await pad("Start")
	check(strip.menu.is_open() and view.side == "pot", "(pad) Start opens the inventory beside the Hearth-Pot")
	await _walk_to_pack(Vector2i(0, 0))
	await pad("X")
	check(st.pot.has(fz), "(pad) X moves the Frozen block into the pot")
	heard()
	await pad("Y")
	check(st.pot.has(fz) and view.last_message == GameData.text("msg_thaw_need_tinder") and heard().has("ui_error"), "(pad) Y with no Tinder: refused (%s)" % view.last_message)
	await _walk_to_pack(Vector2i(2, 0))
	await pad("X")
	check(st.pot.has(tinder), "(pad) X moves the Tinder in")
	heard()
	await pad("Y")
	var outs: Array = st.pot.items().filter(func(it: Item) -> bool: return it.kind == "equip")
	check(not st.pot.has(fz) and outs.size() == 1 and (outs[0] as Item).type() == "dagger" and tinder.count == 2, "(pad) Y thaws: a dagger, one Tinder burned (%d left)" % tinder.count)
	check(heard().has("ui_stoke"), "(pad) the thaw plays the stoke sound")
	await pad("B")
	check(not strip.menu.is_open(), "(pad) B closes")
	# The mouse: click the block and the Tinder into the pot, click Stoke.
	st.pot.clear()
	var fz2 := st.new_item(Loot.make_frozen("shield", 4, 0.0, "normal"))
	st.backpack.clear()
	st.backpack.place(fz2, Vector2i(0, 0))
	st.backpack.place(tinder, Vector2i(3, 0))
	await press_key_action("inventory")
	check(strip.menu.is_open() and view.side == "pot", "(mouse) I opens the inventory beside the pot")
	await _mouse_event(view.cell_rect("pack", Vector2i(0, 0)).get_center(), MOUSE_BUTTON_LEFT)
	check(view.held == fz2, "(mouse) a click picks the block up")
	await _mouse_event(view.cell_rect("side", Vector2i(0, 0)).get_center(), MOUSE_BUTTON_LEFT)
	check(st.pot.has(fz2), "(mouse) a click in the pot puts it there")
	await _mouse_event(view.cell_rect("pack", Vector2i(3, 0)).get_center(), MOUSE_BUTTON_LEFT)
	await _mouse_event(view.cell_rect("side", Vector2i(2, 0)).get_center(), MOUSE_BUTTON_LEFT)
	check(st.pot.has(tinder), "(mouse) and the Tinder")
	await _mouse_event(view.stoke_rect().get_center(), MOUSE_BUTTON_LEFT)
	var outs2: Array = st.pot.items().filter(func(it: Item) -> bool: return it.kind == "equip")
	check(not st.pot.has(fz2) and outs2.size() == 1 and (outs2[0] as Item).type() == "shield" and tinder.count == 1, "(mouse) a click on Stoke thaws a shield, one Tinder burned")
	# The frozen drop on the ground: beam and sound.
	await press_key_action("inventory")
	strip.ground.sound_log.clear()
	var e := strip.ground.drop(Loot.make_frozen("boots", 4, 0.0, "normal"), 0, hero.global_position + Vector3(2, 0, 0))
	check(e.beam != null and e.decision.beam == "frozen" and strip.ground.sound_log.has("frozen"), "a Frozen drop on the ground has its beam and plays the frozen cue")
	CharacterState.delete_save(FZ_SAVE)
