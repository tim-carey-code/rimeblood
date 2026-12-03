extends "res://tools/tests/test_base.gd"
## M1b unit tests (GAME_PLAN.md §6): every step of the drop roll, sockets and the Forging matcher, the
## Hearth-Pot's Kindle Up and Brighten, the grid, the loot filter's presets, the smith's prices, gear numbers
## (Leech Bolt's gear bracket 1.05 -> 1.20), Brannoc pulling coals (Smith), equipping rules, saves with items (round trip and the version 1
## fixture's migration) and the drop sounds being distinct. Pure: no scene. Run:
##   godot --headless --audio-driver Dummy --fixed-fps 60 --path . res://tools/tests/test_items.tscn

const SAVE := "user://test_items_save.json"

func rng(s: int) -> RandomNumberGenerator:
	var r := RandomNumberGenerator.new()
	r.seed = s
	return r

func run() -> void:
	var db := GameData.items()
	_data(db)
	_step1_picks(db)
	_step2_4_bases()
	_step5_quality()
	_step6_failures()
	_step7_affixes_sockets()
	_materials()
	_forging()
	_smith()
	_pot()
	_grid()
	_filter()
	_vendor()
	_gear()
	_saves()
	_sounds()
	_chests_2026_12_01()

func _data(db: Dictionary) -> void:
	var names := ["gutting_lancet", "skinning_knife", "hatchet", "driftwood_staff", "clay_vessel", "hide_shield", "wool_hood",
		"quilted_coat", "mittens", "fur_boots", "rope_belt", "ring", "amulet"]
	check((db.bases.keys() as Array).size() == 13 and names.all(func(n: String) -> bool: return db.bases.has(n)), "the 13 Homespun bases plus ring and amulet are in the data")
	var want_affixes := ["stout", "keen", "steaming", "smouldering", "gravewise", "ruddy", "banked", "tarred", "furred", "scarred", "salted",
		"of_thews", "of_nimbleness", "of_marrow", "of_embers", "of_thirst", "of_mending", "of_the_torch", "of_brambles", "of_the_brewer"]
	var lowest_ok := true
	for a: String in db.affixes:
		if int(db.affixes[a].ranks[0][0]) > 4:
			lowest_ok = false
	check((db.affixes.keys() as Array).size() == 20 and want_affixes.all(func(n: String) -> bool: return db.affixes.has(n)) and lowest_ok,
		"affixes #1-7, 14-21, 25-28 and 30 (every one with a rank at alvl <= 4)")
	var drops := []
	for c: String in db.cinder_order:
		if db.cinders[c].drops:
			drops.append(c)
	check(drops == ["soot", "peat", "tallow", "flint", "wick"], "Cinders Soot to Wick drop in M1b (%s)" % str(drops))
	var total := 0.0
	for k: String in ["nodrop", "gold", "potion", "equipment", "cinder", "gem"]:
		total += float(db.treasure.trash[k])
	check(is_equal_approx(total, 100.0), "the trash treasure class sums to 100")
	var missing := []
	for id: String in db.bases:
		if not GameData.has_text("base_" + id):
			missing.append(id)
	for id: String in db.affixes:
		if not GameData.has_text("affix_" + id):
			missing.append(id)
	check(missing.is_empty(), "every base and affix has a shown name in strings/items_en.json %s" % str(missing))

func _step1_picks(db: Dictionary) -> void:
	var r := rng(1)
	var counts := {}
	for i in 20000:
		var k := Loot.roll_pick(db.treasure.trash, r)
		counts[k] = int(counts.get(k, 0)) + 1
	check(absf(counts.get("nodrop", 0) / 20000.0 - 0.66) < 0.015 and absf(counts.get("equipment", 0) / 20000.0 - 0.12) < 0.01,
		"step 1: a trash pick rolls its row (no drop %.3f, equipment %.3f)" % [counts.get("nodrop", 0) / 20000.0, counts.get("equipment", 0) / 20000.0])
	var picks := 0
	for i in 200:
		picks = maxi(picks, Loot.roll_source("champion", 3, "champion", 0.0, r).size())
	check(picks == 2, "a champion rolls 2 picks, at most 2 drops")
	var g := []
	for i in 400:
		g.append(Loot.gold_amount(3, "normal", r))
	check(g.min() >= 6 and g.max() <= 18, "gold per pile is 4 x monster level ±50%% (level 3: %d-%d)" % [g.min(), g.max()])
	var gc := Loot.gold_amount(3, "champion", rng(9))
	var gu := Loot.gold_amount(3, "unique", rng(9))
	var gn := Loot.gold_amount(3, "normal", rng(9))
	check(gc == roundi(gn * 2.0) or absi(gc - gn * 2) <= 1, "champions drop twice the gold (%d vs %d)" % [gc, gn])
	check(absi(gu - gn * 3) <= 1, "unique monsters drop three times the gold (%d vs %d)" % [gu, gn])

func _step2_4_bases() -> void:
	var at1 := Loot.eligible_bases(1).map(func(e: Array) -> String: return e[0])
	var at3 := Loot.eligible_bases(3).map(func(e: Array) -> String: return e[0])
	check(not at1.has("hatchet") and not at1.has("driftwood_staff") and not at1.has("rope_belt") and at1.has("gutting_lancet"),
		"step 2: the level window: at ilvl 1 only level-1 bases (%d)" % at1.size())
	check(at3.size() == 13, "at ilvl 3 all 13 bases are in the window")
	var w := 0.0
	for e: Array in Loot.eligible_bases(3):
		if e[0] == "ring":
			w = e[1]
	check(is_equal_approx(w, 0.5), "rings and amulets weigh 0.5")
	check(Loot.roll_frozen(0.0, rng(2)) == false, "step 3: no Frozen when the chance is 0 (M1b in play)")
	var fz := 0
	var r := rng(3)
	for i in 10000:
		if Loot.roll_frozen(0.04, r):
			fz += 1
	check(absf(fz / 10000.0 - 0.04) < 0.006, "step 3: Frozen at 4%% (%.3f)" % (fz / 10000.0))
	var f := Loot.make_frozen("staff", 5, 25.0, "champion")
	check(f.kind == "frozen" and f.ilvl == 8 and f.frozen.type == "staff" and is_equal_approx(float(f.frozen.mf), 25.0) and f.frozen.source == "champion",
		"step 3: a Frozen item stores its type, ilvl + 3, magic find and the source bonus")
	var th := Loot.thaw(Loot.make_frozen("helm", 13, 0.0, "normal"), rng(4))
	check(th != null and th.id == "wool_hood" and th.quality != "plain", "a Frozen item thaws into its type, never Plain (%s)" % (th.quality if th else "null"))
	check(Loot.pick_base("lancet", 3, rng(5)) == "gutting_lancet" and Loot.pick_base("staff", 1, rng(5)) == "", "step 4: the base of a type comes from the level window")

func _step5_quality() -> void:
	var sh := Loot.quality_shares(0.0, "normal")
	var want := {"unique": 0.0025, "set": 0.0050, "rare": 0.0596, "magic": 0.2799, "fine": 0.0653, "worn": 0.0353, "plain": 0.5525}
	var ok := true
	for k: String in want:
		if absf(float(sh[k]) - want[k]) > 0.0002:
			ok = false
			print("  share %s %.4f want %.4f" % [k, sh[k], want[k]])
	check(ok, "step 5: the resulting shares at 0 MF from trash match the plan's (Plain 55.25%, Magic 27.99%, Rare 5.96%)")
	var ch := Loot.quality_chances(100.0, "normal")
	check(is_equal_approx(float(ch.magic), 0.60) and is_equal_approx(float(ch.rare), 0.06 * 1.8) and is_equal_approx(float(ch.unique), 0.0025 * (1.0 + 200.0 / 3.0 / 100.0)),
		"magic find: Magic linear, Rare softened (100%% MF: +80%%), Unique +67%%")
	var cc := Loot.quality_chances(0.0, "champion")
	var cu := Loot.quality_chances(0.0, "unique")
	check(is_equal_approx(float(cc.rare), 0.09) and is_equal_approx(float(cu.rare), 0.15) and is_equal_approx(float(cc.magic), 0.30),
		"the source bonus: champions x1.5, unique monsters x2.5, on Rare, Set and Unique only")

func _step6_failures() -> void:
	check(Loot.resolve_quality("unique", "quilted_coat", 10) == "rare", "step 6: a Unique with no unique for the base becomes Rare")
	check(Loot.resolve_quality("unique", "clay_vessel", 3) == "rare", "a Unique below the unique's level becomes Rare (The Last Wick is level 6)")
	check(Loot.resolve_quality("unique", "clay_vessel", 6) == "unique", "at ilvl 6 a Clay Vessel can be The Last Wick")
	check(Loot.resolve_quality("set", "quilted_coat", 5) == "magic", "a failed Set becomes Magic (no sets in M1b)")
	check(Loot.resolve_quality("plain", "ring", 1) == "magic", "rings and amulets are at least Magic (our rule; the plan is silent)")
	var w := Loot.make_unique("the_last_wick")
	var m := w.mods()
	check(w.display_name() == "The Last Wick" and int(m.get("skills_leechwright", 0)) == 1 and int(m.get("warmth", 0)) == 30 and m.has("leech_bolt_split"),
		"The Last Wick: +1 Leechwright skills, +20 Warmth (+10 the vessel's), Leech Bolt splits")

func _step7_affixes_sockets() -> void:
	check(Loot.affix_fits("steaming", "gutting_lancet") and not Loot.affix_fits("steaming", "skinning_knife"), "Steaming (spell pool) fits a lancet, not a dagger")
	check(Loot.affix_fits("keen", "skinning_knife") and not Loot.affix_fits("keen", "gutting_lancet"), "Keen (attack pool) fits a dagger, not a lancet")
	check(Loot.affix_fits("stout", "wool_hood") and not Loot.affix_fits("stout", "ring") and Loot.affix_fits("ruddy", "ring"), "Stout is armour only; Ruddy fits jewellery")
	check(Loot.affix_fits("of_the_brewer", "rope_belt") and not Loot.affix_fits("of_the_brewer", "fur_boots"), "of the Brewer is belts only")
	var e1 := Loot.eligible_affixes("quilted_coat", 1, "P")
	var ids1 := e1.map(func(e: Array) -> String: return e[0])
	check(ids1.has("stout") and not ids1.has("tarred"), "alvl <= ilvl: Tarred (alvl 4) cannot roll at ilvl 1")
	check(Loot.eligible_affixes("quilted_coat", 12, "P").filter(func(e: Array) -> bool: return e[0] == "stout").size() == 2, "at ilvl 12 both Stout ranks are eligible (equal weight)")
	var r := rng(7)
	var both := 0
	var groups_ok := true
	var caps_ok := true
	var counts := {}
	for i in 3000:
		var it := Item.make_equip("quilted_coat", "rare", 30)
		Loot.roll_affixes(it, r)
		var seen := {}
		var p := 0
		var s := 0
		for af: Dictionary in it.affixes:
			if seen.has(af.id):
				groups_ok = false
			seen[af.id] = true
			if GameData.items().affixes[af.id].kind == "P":
				p += 1
			else:
				s += 1
		if p > 3 or s > 3:
			caps_ok = false
		counts[it.affixes.size()] = int(counts.get(it.affixes.size(), 0)) + 1
		var m := Item.make_equip("quilted_coat", "magic", 30)
		Loot.roll_affixes(m, r)
		if m.affixes.size() == 2:
			both += 1
	check(groups_ok, "never two affixes from one group")
	check(caps_ok, "a Rare has at most 3 prefixes and 3 suffixes")
	check(counts.keys().all(func(k: int) -> bool: return k >= 3 and k <= 6), "a Rare has 3-6 affixes (%s)" % str(counts))
	check(absf(both / 3000.0 - 0.25) < 0.03, "a Magic item has both a prefix and a suffix 25%% of the time (%.3f)" % (both / 3000.0))
	var v := Item.make_equip("clay_vessel", "magic", 1)
	Loot.roll_affixes(v, rng(8))
	check(v.affixes.size() >= 1, "a Magic Clay Vessel at ilvl 1 (no prefix eligible) still gets an affix")
	var sm := Item.make_equip("skinning_knife", "magic", 2)
	sm.affixes = [{"id": "smouldering", "rank": 0, "value": 1, "value2": 3}]
	check(int(sm.mods().adds_fire_min) == 1 and int(sm.mods().adds_fire_max) == 3, "Smouldering adds a fixed 1-3 fire")
	check(Loot.socket_cap("driftwood_staff", "plain", 3) == 2 and Loot.socket_cap("driftwood_staff", "plain", 10) == 3 and Loot.socket_cap("driftwood_staff", "plain", 20) == 4 and Loot.socket_cap("driftwood_staff", "plain", 40) == 5,
		"the socket cap follows ilvl (1-6: 2, 7-12: 3, 13-29: 4, 30+: the base's 5)")
	check(Loot.socket_cap("quilted_coat", "rare", 40) == 2 and Loot.socket_cap("quilted_coat", "magic", 40) == 4 and Loot.socket_cap("mittens", "plain", 40) == 0,
		"the quality cap: Rare 2, Magic 4; gloves have none")
	var worn := Item.make_equip("quilted_coat", "worn", 20)
	Loot.roll_sockets(worn, rng(1))
	check(worn.sockets == 0 and worn.defence_value() == 9, "Worn: never socketed, 75%% of base stats (12 -> %d Defence)" % worn.defence_value())
	var sk := 0
	var rr := rng(10)
	var maxs := 0
	for i in 4000:
		var it := Item.make_equip("quilted_coat", "plain", 3)
		Loot.roll_sockets(it, rr)
		if it.sockets > 0:
			sk += 1
		maxs = maxi(maxs, it.sockets)
	check(absf(sk / 4000.0 - 0.25) < 0.025 and maxs == 2, "Plain items are socketed 25%% of the time, 1-2 sockets at ilvl 3 (%.3f, max %d)" % [sk / 4000.0, maxs])
	var fine := Loot.make_item("quilted_coat", "fine", 3, rng(11))
	check(fine.fine >= 5 and fine.fine <= 15 and fine.defence_value() == int(floor(12 * (1.0 + fine.fine / 100.0))), "Fine: +5-15%% enhanced Defence (%d%%: %d)" % [fine.fine, fine.defence_value()])

func _materials() -> void:
	var w1 := Loot.cinder_weights(1).map(func(e: Array) -> String: return e[0])
	var w3 := Loot.cinder_weights(3).map(func(e: Array) -> String: return e[0])
	var w4 := Loot.cinder_weights(4).map(func(e: Array) -> String: return e[0])
	check(w1 == ["soot", "peat", "tallow"] and w3 == ["soot", "peat", "tallow", "flint"] and w4.has("wick"), "Cinder n drops only at ilvl >= its required level - 2 (ilvl 1: %s; 3: %s)" % [str(w1), str(w3)])
	var g := Loot.roll_gem(5, rng(1))
	check(g.kind == "gem" and g.id.ends_with("_rough"), "gems at ilvl < 12 are Rough")
	var r := rng(2)
	var fs := 0
	for i in 20000:
		var p := Loot.roll_potion(1, r)
		if p.id.begins_with("fireside"):
			fs += 1
	check(absf(fs / 20000.0 - 0.035) < 0.005, "potions: 3%% Plain and 0.5%% Full Fireside (%.4f)" % (fs / 20000.0))
	_potion_tooltips()

## Every draught's tooltip states its effect with Tuning's numbers (the ones Player.drink_kind uses), and counts
## the hero's +% potion effect.
func _potion_tooltips() -> void:
	var secs := str(int(Tuning.potion_time))
	var want := {
		"blood_small": GameData.text("tip_potion_life") % [str(int(Tuning.small_blood)), secs],
		"warmth_small": GameData.text("tip_potion_warmth") % [str(int(Tuning.small_warmth)), secs],
		"fireside_plain": GameData.text("tip_potion_fireside") % str(int(round(Tuning.fireside_plain * 100.0))),
		"fireside_full": GameData.text("tip_potion_fireside") % str(int(round(Tuning.fireside_full * 100.0))),
	}
	for id: String in want:
		var lines := Item.make("potion", id).describe()
		check(lines.has(want[id]) and lines.has(GameData.text("tip_potion")), "%s's tooltip says what it does: \"%s\"" % [id, want[id]])
		check(lines.size() >= 4 and lines.all(func(l: String) -> bool: return not (l.contains("%s") or l.contains("%d"))), "%s's tooltip has every number filled in (%s)" % [id, str(lines)])
	var plain := Item.make("potion", "fireside_plain").describe()
	check(plain.has(GameData.text("tip_potion_full_is") % str(int(round(Tuning.fireside_full * 100.0)))), "the Plain Fireside Draught says what the Full one restores")
	var boosted := Item.make("potion", "blood_small").describe(20)
	check(boosted.has(GameData.text("tip_potion_life") % [str(int(round(Tuning.small_blood * 1.2))), secs]) and boosted.has(GameData.text("tip_potion_bonus") % 20),
		"with +20%% potion effect the Blood Draught shows the boosted heal (%s)" % str(boosted))
	var full := Item.make("potion", "fireside_full").describe(30)
	check(full.has(GameData.text("tip_potion_fireside") % "100"), "a Full Fireside Draught never claims more than 100%% (%s)" % str(full))

func _forging() -> void:
	var r := rng(3)
	var lancet := Item.make_equip("gutting_lancet", "plain", 1, 2)
	check(Forging.insert(lancet, Item.make("cinder", "tallow"), r) == "", "Tallow in the first socket: no Forging yet")
	check(Forging.insert(lancet, Item.make("cinder", "soot"), r) == "banked_fire", "Tallow then Soot in a 2-socket Plain lancet makes Banked Fire")
	var roll := int(lancet.forging_roll.get("damage_pct", 0))
	check(lancet.forging == "banked_fire" and roll >= 5 and roll <= 13 and lancet.display_name() == "Banked Fire" and lancet.colour_id() == "forging",
		"Banked Fire's +5-13%% damage rolls once when it forms (%d); the label is pale red" % roll)
	var m := lancet.mods()
	check(int(m.warmth_per_kill) == 5 and int(m.cast_speed) == 10 and is_equal_approx(float(m.damage_pct), 6.0 + roll),
		"Banked Fire keeps each Cinder's own bonus (+6% damage, +2 Warmth a kill) plus its own (+3, +10% cast speed)")
	check(lancet.req_level() == 3, "Banked Fire requires level 3 (owner 2026-12-02: wearable when the hero comes home from the road)")
	var wrong := Item.make_equip("gutting_lancet", "plain", 1, 2)
	Forging.insert(wrong, Item.make("cinder", "soot"), r)
	check(Forging.insert(wrong, Item.make("cinder", "tallow"), r) == "" and wrong.forging == "", "the wrong order (Soot then Tallow) makes no Forging")
	check(int(wrong.mods().get("damage_pct", 0)) == 6 and int(wrong.mods().get("warmth_per_kill", 0)) == 2, "the wrong order still gives the Cinders' own bonuses")
	var three := Item.make_equip("hatchet", "plain", 2, 2)
	Forging.insert(three, Item.make("cinder", "tallow"), r)
	check(Forging.insert(three, Item.make("cinder", "soot"), r) == "", "the type must match (a hatchet is not a lancet or dagger)")
	var dagger := Item.make_equip("skinning_knife", "fine", 1, 2)
	Forging.insert(dagger, Item.make("cinder", "tallow"), r)
	check(Forging.insert(dagger, Item.make("cinder", "soot"), r) == "banked_fire", "a Fine 2-socket dagger takes Banked Fire too")
	var magic := Item.make_equip("gutting_lancet", "magic", 1, 2)
	Forging.insert(magic, Item.make("cinder", "tallow"), r)
	check(Forging.insert(magic, Item.make("cinder", "soot"), r) == "", "a Magic base never forms a Forging")
	var worn := Item.make_equip("gutting_lancet", "worn", 1, 2)
	Forging.insert(worn, Item.make("cinder", "tallow"), r)
	check(Forging.insert(worn, Item.make("cinder", "soot"), r) == "", "a Worn base never forms a Forging")
	var one := Item.make_equip("gutting_lancet", "plain", 1, 1)
	check(Forging.insert(one, Item.make("cinder", "tallow"), r) == "" and one.forging == "", "the socket count must match exactly (1 socket: no)")
	var gem_first := Item.make_equip("gutting_lancet", "plain", 1, 2)
	Forging.insert(gem_first, Item.make("gem", "amber_rough"), r)
	check(Forging.insert(gem_first, Item.make("cinder", "soot"), r) == "", "a gem in a socket: the sockets did not start empty of anything else")
	check(Forging.insert(lancet, Item.make("cinder", "soot"), r) == "!no_socket", "a full item takes nothing more")
	var amber := Item.make_equip("wool_hood", "plain", 1, 1)
	Forging.insert(amber, Item.make("gem", "amber_rough"), r)
	check(int(amber.mods().get("fire_resist", 0)) == 8, "a Rough Amber in a helm gives +8% fire resistance")

## Brannoc pulls coals (owner 2026-12-03): a small fee by item level, the coals back whole in the backpack, the sockets
## empty again so the right order still forms the Forging, and nothing changes on a refusal.
func _smith() -> void:
	var r := rng(5)
	var st := CharacterState.new()
	st.gold = 1000
	var lancet := st.new_item(Item.make_equip("gutting_lancet", "plain", 1, 2))
	st.backpack.add(lancet)
	check(not Smith.forging_blocked(st, "banked_fire") and Smith.items_with_coals(st).is_empty(), "an empty lancet: nothing to pull, nothing blocked")
	var soot := st.new_item(Item.make("cinder", "soot"))
	var tallow := st.new_item(Item.make("cinder", "tallow"))
	Forging.insert(lancet, soot, r)
	check(Smith.forging_blocked(st, "banked_fire"), "Soot first in a 2-socket lancet: Banked Fire is blocked (the tracker points to Brannoc)")
	Forging.insert(lancet, tallow, r)
	check(lancet.forging == "" and Smith.items_with_coals(st) == [lancet], "Soot then Tallow: no Forging, and the lancet is on Brannoc's list")
	var fee := Smith.fee(lancet)
	check(fee == Tuning.unsocket_fee_base + Tuning.unsocket_fee_per_ilvl and fee < 50, "the fee is small: %d gold for an item level 1 lancet" % fee)
	check(Smith.fee(Item.make_equip("gutting_lancet", "plain", 30, 2)) > fee, "and a little more for a higher item level")
	st.gold = fee - 1
	check(Smith.pull(st, lancet) == "no_gold" and lancet.socketed.size() == 2 and st.gold == fee - 1, "short of the fee: he pulls nothing")
	st.gold = 1000
	var full := InventoryGrid.new(1, 1)
	var keep := st.backpack
	st.backpack = full
	full.add(st.new_item(Item.make("potion", "blood_small")))
	check(Smith.pull(st, lancet) == "no_room" and lancet.socketed.size() == 2 and st.gold == 1000 and full.count() == 1,
		"no room for the coals: he pulls nothing and takes nothing")
	st.backpack = keep
	check(Smith.pull(st, lancet) == "" and st.gold == 1000 - fee and lancet.socketed.is_empty() and lancet.empty_sockets() == 2,
		"he pulls both coals for the fee; the lancet keeps its 2 sockets, empty")
	check(st.backpack.has(soot) and st.backpack.has(tallow) and soot.id == "soot" and tallow.id == "tallow", "the Soot and the Tallow are back in the backpack, whole")
	check(not Smith.forging_blocked(st, "banked_fire") and Smith.pull(st, lancet) == "empty", "nothing blocked now; an empty item is refused")
	st.backpack.remove(tallow)
	st.backpack.remove(soot)
	check(Forging.insert(lancet, tallow, r) == "" and Forging.insert(lancet, soot, r) == "banked_fire", "set again, Tallow then Soot: Banked Fire forms")
	check(Smith.pull(st, lancet) == "" and lancet.forging == "" and lancet.forging_roll.is_empty() and lancet.colour_id() != "forging",
		"pulling a formed Forging's coals breaks it (its roll goes; set again, it rolls afresh)")
	var magic := st.new_item(Item.make_equip("gutting_lancet", "magic", 1, 2))
	Forging.insert(magic, st.new_item(Item.make("cinder", "soot")), r)
	st.backpack.add(magic)
	check(not Smith.forging_blocked(st, "banked_fire"), "a Magic lancet never forms a Forging, so it never blocks one")
	var worn := st.new_item(Item.make_equip("wool_hood", "plain", 1, 1))
	st.equipment["helm"] = worn
	Forging.insert(worn, st.new_item(Item.make("gem", "amber_rough")), r)
	st.gear_changed()
	var listed := Smith.items_with_coals(st)
	check(listed.size() == 2 and listed[0] == worn and listed[1] == magic, "worn gear is listed first, then the backpack; gems count too")
	check(Smith.pull(st, worn) == "" and worn.socketed.is_empty() and st.backpack.items().any(func(it: Item) -> bool: return it.id == "amber_rough"),
		"a worn item's gem comes out to the backpack")

func _pot() -> void:
	var pot := InventoryGrid.new(3, 4)
	var uid := [100]
	var next := func() -> int:
		uid[0] += 1
		return uid[0]
	for i in 3:
		pot.add(Item.make("cinder", "soot"))
	check(HearthPot.stoke(pot, next) == "kindle_up" and pot.count() == 1 and (pot.items()[0] as Item).id == "peat", "Kindle Up: 3 Soot become 1 Peat")
	pot.clear()
	for i in 3:
		pot.add(Item.make("gem", "amber_rough"))
	check(HearthPot.stoke(pot, next) == "brighten" and pot.count() == 1 and (pot.items()[0] as Item).id == "amber_cut", "Brighten: 3 Rough Amber become 1 Cut Amber")
	pot.clear()
	pot.add(Item.make("cinder", "soot"))
	pot.add(Item.make("cinder", "soot"))
	pot.add(Item.make("cinder", "peat"))
	check(HearthPot.stoke(pot, next) == "" and pot.count() == 3, "mixed Cinders: the coals take nothing")
	pot.clear()
	for i in 4:
		pot.add(Item.make("cinder", "soot"))
	check(HearthPot.stoke(pot, next) == "" and pot.count() == 4, "4 Soot is not a recipe (exactly 3)")
	pot.clear()
	for i in 3:
		pot.add(Item.make("gem", "jet_bright"))
	check(HearthPot.stoke(pot, next) == "", "Bright is the top grade")
	pot.clear()
	for i in 3:
		pot.add(Item.make("cinder", "flint"))
	HearthPot.stoke(pot, next)
	check((pot.items()[0] as Item).id == "wick", "3 Flint kindle into a Wick")

func _grid() -> void:
	var g := InventoryGrid.new(10, 4)
	var staff := Item.make_equip("driftwood_staff")
	var coat := Item.make_equip("quilted_coat")
	check(g.place(staff, Vector2i(0, 0)) and not g.place(coat, Vector2i(0, 1)) and g.place(coat, Vector2i(1, 0)), "items take their size (1x4 staff, 2x3 coat) and cannot overlap")
	check(g.item_at(Vector2i(0, 3)) == staff and g.item_at(Vector2i(2, 2)) == coat and g.item_at(Vector2i(3, 0)) == null, "item_at finds an item by any of its cells")
	check(not g.can_place(coat, Vector2i(9, 0)), "an item cannot hang off the edge")
	var ring := Item.make_equip("ring", "magic")
	var res := g.place_or_swap(ring, Vector2i(1, 1))
	check(res[0] and res[1] == coat and g.item_at(Vector2i(1, 1)) == ring, "placing over exactly one item swaps it into the hand")
	var two := InventoryGrid.new(4, 4)
	two.place(Item.make("cinder", "soot"), Vector2i(0, 0))
	two.place(Item.make("cinder", "peat"), Vector2i(1, 1))
	var shield := Item.make_equip("hide_shield")
	var res2 := two.place_or_swap(shield, Vector2i(0, 0))
	check(not res2[0] and res2[1] == shield and two.count() == 2, "covering two items is refused")
	var full := InventoryGrid.new(2, 2)
	full.add(Item.make_equip("wool_hood"))
	check(not full.add(Item.make("cinder", "soot")), "no room: add says so")
	var t := InventoryGrid.new(2, 1)
	var a := Item.make("tinder", "tinder", 5)
	var b := Item.make("tinder", "tinder", 18)
	t.add(a)
	t.add(b)
	check(a.count == 20 and b.count == 3 and t.count() == 2, "Tinder stacks to 20")
	var list := g.to_list()
	var g2 := InventoryGrid.new(10, 4)
	g2.from_list(list)
	check(g2.count() == g.count() and g2.to_list() == g.to_list(), "a grid round-trips through its list")

func _filter() -> void:
	var worn := Item.make_equip("wool_hood", "worn", 3)
	var plain := Item.make_equip("wool_hood", "plain", 3)
	var sock := Item.make_equip("wool_hood", "plain", 3, 2)
	var fine := Item.make_equip("wool_hood", "fine", 3)
	fine.fine = 8
	var rare := Item.make_equip("wool_hood", "rare", 3)
	var cinder := Item.make("cinder", "soot")
	check(not LootFilter.decide("default", worn, 3).show, "Default hides Worn items")
	check(LootFilter.decide("default", plain, 3).show, "Default shows Plain items before level 11")
	check(LootFilter.decide("default", sock, 30).show and LootFilter.decide("default", fine, 30).show, "Default always keeps socketed and Fine whites")
	check(LootFilter.decide("default", rare, 3).beam == "rare" and LootFilter.decide("default", rare, 3).sound == "rare", "a Rare gets a beam and the Rare sound")
	check(LootFilter.decide("default", cinder, 3).show and LootFilter.decide("default", cinder, 3).beam == "cinder", "Cinders always show, with a beam")
	check(LootFilter.decide("default", plain, 30).show == false, "after level 10, an unsocketed Plain below your tier is hidden (Homespun at level 30)")
	check(LootFilter.decide("show_all", worn, 3).show, "Show all shows Worn")
	check(not LootFilter.decide("strict", plain, 3).show and LootFilter.decide("strict", sock, 3).show, "Strict hides unsocketed Plain, keeps socketed")
	check(not LootFilter.decide("very_strict", Item.make_equip("wool_hood", "magic", 3), 3).show and LootFilter.decide("very_strict", rare, 3).show, "Very strict hides Magic, keeps Rare")
	check(LootFilter.decide("default", null, 3, 10).show and LootFilter.decide("default", null, 3, 10).sound == "gold", "gold shows, with the gold sound")
	check(LootFilter.decide("default", rare, 3).colour == Item.COLOURS.rare and LootFilter.decide("default", sock, 3).colour == Item.COLOURS.socketed, "labels take the quality's colour (Rare yellow, socketed grey)")

func _vendor() -> void:
	var v := Vendor.new(42)
	v.on_open(1, 0.0)
	check(v.guaranteed != null and v.guaranteed.id == "gutting_lancet" and v.guaranteed.quality == "plain" and v.guaranteed.sockets == 2, "Brannoc always stocks a 2-socket Plain Gutting Lancet")
	check(v.buy_price(v.guaranteed, 1) == 150, "it costs about 150 gold (%d)" % v.buy_price(v.guaranteed, 1))
	check(Vendor.tinder_price(10) == 340, "Tinder costs 40 + 30 x level (340 at level 10)")
	var st := CharacterState.new()
	st.reset_new(100)
	check(v.buy(v.guaranteed, st) == "no_gold" and st.gold == 100, "not enough gold: nothing happens")
	st.gold = 400
	var first := v.guaranteed
	check(v.buy(first, st) == "" and st.gold == 250 and st.backpack.has(first), "buying puts it in the backpack and takes the gold")
	check(v.guaranteed != first and v.guaranteed.sockets == 2 and v.stock.has(v.guaranteed), "and another 2-socket lancet takes its place")
	var price := v.sell(Item.make_equip("wool_hood", "plain", 1), st)
	check(price == 10 and st.gold == 260, "selling pays its value (a Plain Wool Hood: %d)" % price)
	var g0 := v.stock.count()
	v.on_close(10.0)
	v.on_open(1, 100.0)
	var same := v.stock.count() == g0
	v.on_close(100.0)
	v.on_open(1, 100.0 + Vendor.RESTOCK_S)
	check(same and v.restocked_at == 100.0 + Vendor.RESTOCK_S, "his stock restocks after 5 minutes away, not before")
	var no_frozen := true
	for it: Item in v.stock.items():
		if it.kind == "frozen" or it.quality == "rare" or it.quality == "unique":
			no_frozen = false
	check(no_frozen, "vendors never sell Frozen (nor Rare or better, in this stub)")

func _gear() -> void:
	var st := CharacterState.new()
	st.reset_new(0)
	var w: Item = st.equipment.main_hand
	check(w and w.id == "gutting_lancet" and w.quality == "plain" and w.sockets == 0, "a new hero holds a Plain Gutting Lancet (M1a's stub weapon, now an item)")
	check(is_equal_approx(1.0 + st.spell_gear("blood"), 1.05), "Leech Bolt's gear bracket with a plain lancet: 1.05 (the implicit +5% Blood)")
	var bf := Item.make_equip("gutting_lancet", "plain", 1, 2)
	var r := rng(5)
	Forging.insert(bf, Item.make("cinder", "tallow"), r)
	Forging.insert(bf, Item.make("cinder", "soot"), r)
	bf.forging_roll["damage_pct"] = 9       # the average roll
	st.level = 4
	st.new_item(bf)
	var old := st.equip(bf, "main_hand")
	check(old == w and is_equal_approx(1.0 + st.spell_gear("blood"), 1.20), "with an average Banked Fire: 1.20 (implicit 5% + Soot 6% + Forging 9%)")
	var lo := 1.0 + 0.05 + 0.06 + 0.05
	var hi := 1.0 + 0.05 + 0.06 + 0.13
	check(is_equal_approx(lo, 1.16) and is_equal_approx(hi, 1.24), "Banked Fire's range on a Gutting Lancet: +16-24% to Blood spells")
	var ratio := (1.0 + st.spell_gear("blood")) / 1.05
	check(ratio > 1.13 and ratio < 1.16, "Leech Bolt's sheet damage rises about 15%% from a plain lancet to Banked Fire (x%.3f)" % ratio)
	st.level = 2
	check(st.can_equip(bf, "main_hand") == "level", "Banked Fire needs level 3 (Tallow is a level-3 Cinder)")
	st.level = 4
	var hood := Item.make_equip("wool_hood", "plain", 1)
	var d0 := st.defence()
	st.equip(hood, "helm")
	check(is_equal_approx(st.defence(), d0 + 5.0), "a Wool Hood adds 5 Defence")
	check(st.can_equip(hood, "boots") == "wrong_slot", "a hood does not go on the feet")
	var staff := Item.make_equip("driftwood_staff", "plain", 3)
	var vessel := Item.make_equip("clay_vessel", "plain", 1)
	st.equip(vessel, "off_hand")
	st.equip(staff, "main_hand")
	check(not st.equipment.has("off_hand") and st.backpack.has(vessel), "a staff takes both hands: the vessel goes to the backpack")
	var life0 := st.max_life()
	var ring := Item.make_equip("ring", "magic", 1)
	ring.affixes = [{"id": "of_marrow", "rank": 0, "value": 2}]
	st.equip(ring, st.best_slot(ring))
	check(st.equipment.has("ring_l") and is_equal_approx(st.max_life(), life0 + 6.0), "+2 Vitality from a ring is +6 life")
	var belt := Item.make_equip("rope_belt", "plain", 3)
	st.equip(belt, "belt")
	check(st.belt.size() == 8 and st.belt_rows() == 2, "a Rope Belt gives the belt a second row")
	st.belt[5] = "blood"
	st.unequip("belt")
	var spill := st.take_belt_spill()
	check(st.belt.size() == 4 and spill == ["blood"], "taking it off returns the second row's potions")
	var wick := Loot.make_unique("the_last_wick")
	st.equip(Item.make_equip("gutting_lancet"), "main_hand")
	st.level = 6
	st.equip(wick, "off_hand")
	check(st.rank("leech_bolt") == 2 and st.rank("clot_shards") == 0, "+1 to Leechwright skills raises Leech Bolt to rank 2 but never unlocks Clot Shards")

func _saves() -> void:
	CharacterState.delete_save(SAVE)
	var st := CharacterState.new()
	st.reset_new(55)
	st.level = 5
	var lancet := st.new_item(Item.make_equip("gutting_lancet", "plain", 1, 2))
	var r := rng(6)
	Forging.insert(lancet, Item.make("cinder", "tallow"), r)
	Forging.insert(lancet, Item.make("cinder", "soot"), r)
	st.equip(lancet, "main_hand")
	var rare := st.new_item(Loot.make_item("quilted_coat", "rare", 3, r))
	st.backpack.place(rare, Vector2i(4, 1))
	st.stash.add(st.new_item(Item.make("gem", "garnet_cut")))
	st.stash.add(st.new_item(Item.make("tinder", "tinder", 7)))
	st.pot.add(st.new_item(Item.make("cinder", "peat")))
	st.assign_slot(1, "basic_attack")
	st.chest_opened = true
	st.filter = "strict"
	st.forgings_known = ["banked_fire"]
	check(st.save_to(SAVE) == OK, "a save with items writes")
	var back := CharacterState.new()
	check(back.load_from(SAVE) == "", "and loads")
	var bl: Item = back.equipment.get("main_hand", null)
	check(bl and bl.forging == "banked_fire" and bl.forging_roll == lancet.forging_roll and bl.socketed.size() == 2 and bl.socketed[0].id == "tallow",
		"the equipped Banked Fire comes back with its roll and its Cinders in order")
	var br := back.backpack.item_at(Vector2i(4, 1))
	check(br and br.quality == "rare" and br.affixes == rare.affixes and br.display_name() == rare.display_name(), "a Rare comes back with the same affixes and name")
	check(back.stash.count() == 2 and back.pot.count() == 1 and (back.stash.items().filter(func(i: Item) -> bool: return i.kind == "tinder")[0] as Item).count == 7,
		"the stash (with a Tinder stack) and the Hearth-Pot come back")
	check(back.slots == st.slots and back.chest_opened and back.filter == "strict" and back.forgings_known == ["banked_fire"] and back.gold == 55,
		"slots, the chest, the filter, known Forgings and gold come back")
	check(back.to_dict() == st.to_dict(), "the whole save round-trips exactly")
	# The M1a fixture (save_version 1) migrates.
	var v1 := CharacterState.new()
	var err := v1.load_from("res://tools/tests/fixtures/save_v1.json")
	check(err == "", "the M1a version 1 fixture loads into version %d (%s)" % [CharacterState.SAVE_VERSION, err])
	var vl: Item = v1.equipment.get("main_hand", null)
	check(v1.level == 3 and v1.gold == 123 and v1.ranks.get("raise_thrall", 0) == 1 and v1.belt == ["blood", "", "", "warmth"], "its hero is unchanged (level 3, 123 gold, ranks, belt)")
	check(vl and vl.id == "gutting_lancet" and vl.quality == "plain" and v1.backpack.count() == 0 and v1.stash.count() == 0 and v1.slots == ["basic_attack", "leech_bolt", "", "raise_thrall", "", ""] and not v1.chest_opened,
		"migration: the stub lancet becomes a Plain Gutting Lancet in the main hand; empty backpack and stash; the M1a slot layout without the skills it never learned (%s); the chest still shut" % str(v1.slots))
	check(v1.to_dict().save_version == CharacterState.SAVE_VERSION, "and it saves as the current version (%d)" % CharacterState.SAVE_VERSION)
	var bad := {"save_version": CharacterState.SAVE_VERSION + 1, "level": 1}
	check(CharacterState.new().from_dict(bad) != "", "an unknown version is still refused")
	var odd := back.to_dict()
	odd.equipment["helm"] = Item.make_equip("fur_boots").to_dict()
	var o := CharacterState.new()
	o.from_dict(odd)
	check(not o.equipment.has("helm") and (o.stash.items() + o.backpack.items()).any(func(i: Item) -> bool: return i.id == "fur_boots"), "an item in the wrong slot is not lost: it goes to the stash")
	CharacterState.delete_save(SAVE)

## The drop sounds differ in length and brightness, so a Rare can be told by sound alone.
func _sounds() -> void:
	var sig := {}
	for id: String in GroundItems.SOUND_IDS:
		var s: AudioStreamWAV = load("res://assets/sounds/drop_%s.wav" % id)
		if s == null:
			check(false, "drop sound %s exists" % id)
			continue
		# The source WAV (16-bit PCM from tools/gen_sounds.py); the imported stream is QOA-compressed.
		var raw := FileAccess.get_file_as_bytes("res://assets/sounds/drop_%s.wav" % id)
		var at := 12
		var pcm := PackedByteArray()
		while at + 8 <= raw.size():
			var tag := raw.slice(at, at + 4).get_string_from_ascii()
			var size := raw.decode_u32(at + 4)
			if tag == "data":
				pcm = raw.slice(at + 8, at + 8 + size)
				break
			at += 8 + size
		var n := pcm.size() / 2
		var zc := 0
		var prev := 0
		for i in n:
			var v := pcm.decode_s16(i * 2)
			if (v >= 0) != (prev >= 0):
				zc += 1
			prev = v
		var secs := s.get_length()
		sig[id] = Vector2(secs, zc / maxf(0.01, n / 22050.0) / 1000.0)
	check(sig.size() == GroundItems.SOUND_IDS.size(), "every filter sound has a generated WAV (%d)" % sig.size())
	var rare: Vector2 = sig.get("rare", Vector2.ZERO)
	var distinct := true
	for id: String in sig:
		if id == "rare":
			continue
		var o: Vector2 = sig[id]
		# Different by at least 0.25 s in length or 0.6 k zero crossings a second (pitch / brightness).
		if absf(o.x - rare.x) < 0.25 and absf(o.y - rare.y) < 0.6:
			distinct = false
			print("  rare %s vs %s %s" % [str(rare), id, str(o)])
	check(distinct, "the Rare sound differs from every other drop sound in length or brightness (rare: %.2f s, %.1fk crossings/s)" % [rare.x, rare.y])
	check(rare.x > sig.magic.x + 0.4 and rare.x > sig.plain.x + 0.8, "the Rare sound rings longer than Magic and Plain")

## Owner 2026-12-01: a cellar chest always holds at least one Magic-or-better item; a cache's equipment rolls with the
## champion's quality bonus; both stay pure functions of the seed.
func _chests_2026_12_01() -> void:
	var good := ["magic", "rare", "set", "unique"]
	var r := rng(1201)
	var all_ok := true
	var n_items := 0
	for i in 2000:
		var drops := Loot.roll_source("cellar", 6, "normal", 0.0, r)
		var ok := drops.any(func(d: Dictionary) -> bool:
			var it: Item = d.get("item", null)
			return it != null and (it.kind == "frozen" or (it.kind == "equip" and good.has(it.quality))))
		all_ok = all_ok and ok
		n_items += drops.size()
	check(all_ok, "every one of 2000 cellar chests holds a Magic-or-better item (%.2f things a chest)" % (n_items / 2000.0))
	var a := Loot.roll_source("cellar", 6, "normal", 0.0, rng(77))
	var b := Loot.roll_source("cellar", 6, "normal", 0.0, rng(77))
	check(a.size() == b.size() and range(a.size()).all(func(k: int) -> bool: return str(a[k]) == str(b[k]) if a[k].get("item") == null else (a[k].item as Item).to_dict() == (b[k].item as Item).to_dict()),
		"the floor keeps a chest a pure function of its seed")
	var counts := {"cache": 0, "trash": 0}
	var eq := {"cache": 0, "trash": 0}
	for tc: String in counts:
		var rr := rng(4242)
		for i in 20000:
			for d: Dictionary in Loot.roll_source(tc, 6, "normal", 0.0, rr):
				var it: Item = d.get("item", null)
				if it and it.kind == "equip":
					eq[tc] += 1
					if it.quality == "rare":
						counts[tc] += 1
	var cache_rare: float = counts.cache / float(maxi(1, eq.cache))
	var trash_rare: float = counts.trash / float(maxi(1, eq.trash))
	check(str(Loot.db().treasure.cache.get("source", "")) == "champion" and cache_rare > trash_rare * 1.25,
		"a cache's equipment rolls as a champion's: Rare %.1f%% against a monster's %.1f%%" % [cache_rare * 100.0, trash_rare * 100.0])
