extends "res://tools/tests/test_base_m4a.gd"
## C1 (C1_BRIEF §4.4, GAME_PLAN §6 "Sets and uniques"): Act 1's other uniques, its two sets and the signature drops.
## - Data: every unique and set piece has a base, a level, a shown name and tooltip lines for each of its mods.
## - Sets: a Set roll gives a piece for the base at that ilvl (else Magic); pieces save and load; 2 worn add the 2-piece
##   bonus, all add the full one; Varn's Cord adds a belt row; the Watch's Defence %.
## - Signature drops: a pure function of the seed; an entry never drops above its item's level; a set entry gives a
##   piece; the share over many seeded rolls matches the placeholder chance.
## - Each effect, on the M1 strip: +1 Vein skills, can't be slowed, the third dodge charge, the Millstone's block
##   slow, Red Mist's lower cost and its slowing trail, Leech Bolt piercing once, Open Vein's extra heal, +1 Thrall,
##   a dying Thrall's burst, Skarrow's Tooth's kill heal with no corpse, the Watch's light, adds physical, gold find;
##   then, in Saltwick, Grandmother's Mitten's regeneration by the town fire.
## Writes nothing. Run:
##   godot --headless --audio-driver Dummy --fixed-fps 60 --path . res://tools/tests/test_act1_loot.tscn
## timeout: 240

const NEW_UNIQUES := ["grandmothers_mitten", "skarrows_tooth", "saltwifes_bargain", "weeping_hood", "the_millstone", "sunless_path", "throat_torc"]

var strip: Strip
var hero: Player
var crowd: Crowd
var hol: EnemyDef

func _init() -> void:
	watchdog_s = 230.0

func rng(s: int) -> RandomNumberGenerator:
	var r := RandomNumberGenerator.new()
	r.seed = s
	return r

func run() -> void:
	_data()
	_sets()
	_signature()
	hol = GameData.enemy_def("hollowed")
	strip = await make_strip("", false, true)
	hero = strip.player
	crowd = strip.crowd
	hero.god = true
	await _effects()
	strip.queue_free()
	await frames(30)
	await _mitten_fire()

# --- Data ---------------------------------------------------------------------------------------

func _data() -> void:
	var db := GameData.items()
	var ok := true
	var bad: Array[String] = []
	for uid: String in NEW_UNIQUES:
		var u: Dictionary = db.uniques.get(uid, {})
		var it := Loot.make_unique(uid)
		var tip := it.describe()
		var good: bool = not u.is_empty() and db.bases.has(str(u.base)) and GameData.has_text("unique_" + uid)
		for k: String in u.get("mods", {}):
			if not k.begins_with("adds_physical") and not GameData.has_text("mod_" + k):
				good = false
		good = good and tip[0] == GameData.text("unique_" + uid) and tip.size() >= 4
		if not good:
			bad.append(uid)
		ok = ok and good
	check(ok, "the 7 uniques: base, level, name and a tooltip line for every mod (%s)" % (", ".join(bad) if not bad.is_empty() else "all"))
	check(int(db.uniques.the_millstone.level) == 7, "The Millstone is level 7 (C1-6), so the level-7 Sledge-Hound can drop it")
	var sb := Loot.make_unique("saltwifes_bargain").describe()
	check(sb.has("-10% all resistances") and not "".join(sb).contains("+-"), "a negative mod reads \"-10%% all resistances\" (%s)" % ", ".join(sb))
	var st := Loot.make_unique("skarrows_tooth").describe()
	check(st.has(GameData.text("mod_adds_physical") % [4, 9]), "Skarrow's Tooth: adds 4-9 physical")

func _sets() -> void:
	var db := GameData.items()
	var ok := true
	for sid: String in db.sets:
		if sid.begins_with("_"):
			continue
		for pid: String in db.sets[sid].pieces:
			var si: Dictionary = db.set_items[pid]
			ok = ok and str(si.set) == sid and db.bases.has(str(si.base)) and GameData.has_text("setitem_" + pid)
		ok = ok and GameData.has_text("set_" + sid)
	check(ok, "both sets: every piece has its set, a base and a name; each set has a name")
	check(Loot.resolve_quality("set", "wool_hood", 4) == "set" and Loot.resolve_quality("set", "wool_hood", 3) == "magic"
		and Loot.resolve_quality("set", "skinning_knife", 20) == "magic", "a Set roll keeps Set only where a piece exists at that ilvl, else Magic")
	var it := Loot.make_item("wool_hood", "set", 9, rng(5))
	check(it.quality == "set" and it.set_id == "watchmans_hood" and it.display_name() == GameData.text("setitem_watchmans_hood"),
		"a Set roll on a Wool Hood gives the Watchman's Hood (%s)" % it.display_name())
	var back := Item.from_dict(JSON.parse_string(JSON.stringify(it.to_dict())))
	check(back.set_id == it.set_id and back.quality == "set" and back.mods() == it.mods(), "a set piece saves and loads")
	var tip := it.describe()
	check(tip.has(GameData.text("tip_set") % GameData.text("set_saltwick_watch")) and "".join(tip).contains("2 pieces:"), "its tooltip names the set and its bonuses")
	# Worn pieces and their bonuses.
	var stt := CharacterState.new()
	stt.level = 20
	var hood := Loot.make_set_item("watchmans_hood", 9)
	var coat := Loot.make_set_item("watch_coat", 9)
	var board := Loot.make_set_item("watch_board", 9)
	stt.equip(hood, "helm")
	check(stt.mod("all_resist") == 0.0, "one Watch piece: no set bonus")
	stt.equip(coat, "body")
	check(stt.mod("all_resist") == 10.0 and stt.mod("light_vuln") == 0.0, "two: +10%% all resistances (%.0f)" % stt.mod("all_resist"))
	var d2 := stt.defence()
	stt.equip(board, "off_hand")
	var raw := Rules.defence(stt.stat("agility")) + stt.mod("defence")
	check(stt.mod("light_vuln") == 10.0 and stt.mod("skills_leechwright") == 1.0 and is_equal_approx(stt.defence(), raw * 1.25) and stt.defence() > d2,
		"all three: the full bonus, +25%% Defence (%.0f from %.0f)" % [stt.defence(), raw])
	var rows := stt.belt_rows()
	stt.equip(Loot.make_set_item("varns_cord", 9), "belt")
	check(stt.belt_rows() == int(db.bases.rope_belt.rows) + 1 and stt.belt_rows() == rows + int(db.bases.rope_belt.rows), "Varn's Cord: a Rope Belt with one more row (%d)" % stt.belt_rows())
	check(CharacterState.skill_tab("red_mist") == "vein" and CharacterState.skill_tab("raise_thrall") == "choir", "skills know their tree tab")

func _signature() -> void:
	var a := Loot.roll_signature("sledge_hound", "boss", 7, rng(77))
	var b := Loot.roll_signature("sledge_hound", "boss", 7, rng(77))
	check((a == null) == (b == null) and (a == null or a.unique_id == b.unique_id), "a signature roll is a pure function of its seed")
	var hits := 0
	var n := 20000
	var r := rng(4242)
	for i in n:
		var it := Loot.roll_signature("sledge_hound", "boss", 7, r)
		if it:
			hits += 1
			if it.unique_id != "the_millstone":
				hits = -n
	var p := float(GameData.items().signature_drops.chance.boss)
	var se := sqrt(p * (1.0 - p) / n)
	check(absf(float(hits) / n - p) <= 4.0 * se, "the Sledge-Hound drops The Millstone at the placeholder boss chance (%.3f of %d, want %.2f)" % [float(hits) / n, n, p])
	var low := 0
	for i in 2000:
		if Loot.roll_signature("unique_falls_road_0", "unique", 6, r) != null:
			low += 1
	check(low == 0, "never below the item's level (Weeping Hood is 7; a level-6 roll gives nothing)")
	check(Loot.signature_item("set:varns_letting_kit", 6, r).set_id == "varns_lancet", "a set entry gives a piece at or under the level (only Varn's Lancet at 6)")
	check(Loot.roll_signature("unique_nobody", "unique", 20, r) == null, "a monster with no entry drops nothing extra")
	# Blackpine's two named uniques stand at levels 5 and 7: each entry can drop from its own monster.
	var at5 := 0
	var at7 := 0
	for i in 500:
		at5 += 1 if Loot.roll_signature("unique_blackpine_0", "unique", 5, r) != null else 0
		at7 += 1 if Loot.roll_signature("unique_blackpine_1", "unique", 7, r) != null else 0
	check(at5 > 0 and at7 > 0, "Blackpine's named uniques can drop their items at their own levels (%d, %d of 500)" % [at5, at7])
	var mill := Loot.make_unique("the_millstone", 20)
	var tip := "\n".join(mill.describe())
	check(tip.contains(GameData.text("mod_block") % 20), "The Millstone's tooltip shows its +20%% block beside the base's")

# --- Effects ------------------------------------------------------------------------------------

func spawn(offset: Vector3, level := 5, aggro := false) -> Enemy:
	var map := strip.get_world_3d().navigation_map
	var p := crowd.ground(NavigationServer3D.map_get_closest_point(map, hero.global_position + offset))
	return crowd.spawn_enemy(hol, p, {"level": level, "variant": "normal", "aggro": aggro})

func wear(uid: String, slot: String) -> void:
	hero.state.equipment[slot] = hero.state.new_item(Loot.make_unique(uid, 20))
	hero.state.gear_changed()

func reset_gear() -> void:
	hero.state.equipment.clear()
	hero.state.gear_changed()
	crowd.clear()
	crowd.corpses.clear()
	await frames(2)

func _effects() -> void:
	var st := hero.state
	st.level = 20
	st.ranks = {"leech_bolt": 1, "red_mist": 1, "open_vein": 1, "raise_thrall": 1, "red_thaw": 1}
	hero.refill()
	# Weeping Hood: +1 Vein skills.
	var r0 := st.rank("red_mist")
	wear("weeping_hood", "helm")
	check(st.rank("red_mist") == r0 + 1 and st.rank("raise_thrall") == 1, "Weeping Hood: +1 to Vein skills only (Red Mist %d -> %d)" % [r0, st.rank("red_mist")])
	# Its trail: mist past a Leeched, it is slowed after the mist has gone.
	var e := spawn(Vector3(0, 0, -5))
	await frames(2)
	hero.face_toward(Vector3(0, 0, -1))
	hero.skills.mist_trails.clear()
	hero.start_mist(hero.global_position + Vector3(0, 0, -9), 0.25)
	hero.skills.mist_sweep({})
	await frames(40)
	check(hero.skills.mist_trails.size() == 1, "one mist leaves one trail (%d)" % hero.skills.mist_trails.size())
	check(not hero.skills.mist_trails.is_empty() and e.slow_t > 0.0 and is_equal_approx(e.slow, Tuning.mist_trail_slow),
		"its Red Mist leaves a trail that slows an enemy in it by %d%%" % int(Tuning.mist_trail_slow * 100))
	await frames(int(Tuning.mist_trail_s * 60) + 5)
	check(hero.skills.mist_trails.is_empty(), "the trail fades after %.0f s" % Tuning.mist_trail_s)
	await reset_gear()
	# Sunless Path: Red Mist half price, a third dodge charge, +20% run speed.
	var c0 := hero.skills.cost("red_mist")
	var normal_distance := await _run_distance()
	wear("sunless_path", "boots")
	var boot_distance := await _run_distance()
	check(normal_distance > 0.5 and is_equal_approx(boot_distance, normal_distance * 1.2),
		"Sunless Path: normal movement goes 20%% farther (%.2f m vs %.2f m)" % [boot_distance, normal_distance])
	check(is_equal_approx(hero.skills.cost("red_mist"), c0 * 0.5) and st.mod("run_speed") == 20.0, "Sunless Path: Red Mist costs half (%.1f from %.1f), +20%% run speed" % [hero.skills.cost("red_mist"), c0])
	await frames(int(Tuning.dodge_recharge * 60) + 10)
	check(hero.max_dodge_charges() == Tuning.dodge_charges + 1 and hero.dodge_charges == Tuning.dodge_charges + 1, "and the dodge gains a third charge (%d)" % hero.dodge_charges)
	await reset_gear()
	await frames(2)
	check(hero.dodge_charges == Tuning.dodge_charges, "boots off: back to %d charges" % Tuning.dodge_charges)
	# Grandmother's Mitten: no slow lands.
	wear("grandmothers_mitten", "gloves")
	check(not hero.apply_slow(0.5, 2.0) and hero.speed_mult() == 1.0, "Grandmother's Mitten: the hero can't be slowed by the cold")
	check(hero.apply_slow(0.3, 0.1, false), "but a slow that is not the cold (Belly Roar's) still lands")
	await reset_gear()
	check(hero.apply_slow(0.5, 0.1), "without it a slow lands")
	await frames(10)
	# The Millstone: a block slows the attacker.
	wear("the_millstone", "off_hand")
	var att := spawn(Vector3(1.5, 0, 0), 5)
	await frames(2)
	var slowed := false
	for i in 200:
		if hero.take_blow(att, 1.0) < 0.0 and hero.blocks > 0:
			slowed = att.slow_t > 0.0 and is_equal_approx(att.slow, Tuning.millstone_slow)
			break
	check(slowed, "The Millstone: blocking slows the attacker %d%% for %.0f s" % [int(Tuning.millstone_slow * 100), Tuning.millstone_slow_s])
	await reset_gear()
	# Varn's Letting Kit, full: Leech Bolt pierces once; Open Vein heals 5% more.
	for pair: Array in [["varns_lancet", "main_hand"], ["varns_bowl", "off_hand"], ["varns_cord", "belt"]]:
		st.equipment[pair[1]] = st.new_item(Loot.make_set_item(str(pair[0]), 20))
	st.gear_changed()
	check(st.mod("leech_bolt_pierce") == 1.0 and st.mod("blood_damage") >= 15.0 and st.mod("open_vein_heal") == 5.0, "Varn's Letting Kit worn whole: its 2-piece and full bonuses")
	var line: Array[Enemy] = []
	for k in 3:
		line.append(spawn(Vector3(0, 0, -4.0 - 2.0 * k), 20))
	await frames(2)
	for x in line:
		x.health = x.max_health
	hero.face_toward(Vector3(0, 0, -1))
	hero.skills.cast("leech_bolt")
	await frames(60)
	var hit := 0
	for x in line:
		if x.health < x.max_health:
			hit += 1
	check(hit == 2, "Leech Bolt pierces once: 2 of 3 in a line hit (%d)" % hit)
	await reset_gear()
	# Throat-Torc: +1 Thrall, +1 Thrall Choir skills, a dying Thrall bursts.
	var lim := hero.skills.minion_limit("raise_thrall")
	wear("throat_torc", "amulet")
	check(hero.skills.minion_limit("raise_thrall") >= lim + 1 and st.rank("raise_thrall") == 2, "Throat-Torc: one more Thrall (%d from %d) and +1 Thrall Choir skills" % [hero.skills.minion_limit("raise_thrall"), lim])
	var foe := spawn(Vector3(0, 0, -3), 5)
	var th := crowd.spawn_thrall(GameData.enemy_def("thrall"), hero.global_position + Vector3(0, 0, -2.2), st.level, 1, false)
	await frames(2)
	var h0 := foe.health
	crowd.damage_enemy(th, th.max_health + 1.0, foe)
	await frames(2)
	check(foe.health < h0, "a dying Thrall bursts like Red Thaw (a foe beside it took %.0f)" % (h0 - foe.health))
	await reset_gear()
	# Skarrow's Tooth: the hero's kill leaves no corpse and heals him.
	wear("skarrows_tooth", "main_hand")
	var v := spawn(Vector3(0, 0, -2), 1)
	await frames(2)
	hero.life = hero.max_life() * 0.5
	var l0 := hero.life
	var corpses0 := crowd.corpses.count() if crowd.corpses.has_method("count") else -1
	hero.skills._deal(v, v.max_health + 1.0)
	await frames(150)
	var healed := hero.life - l0
	check(healed >= hero.max_life() * 0.03 - 0.5, "Skarrow's Tooth: a kill heals 3%% of Life (+%.1f)" % healed)
	check(corpses0 < 0 or crowd.corpses.count() == corpses0, "and leaves no corpse")
	check(st.mod("adds_physical_max") == 9.0 and st.mod("life_on_hit") == 3.0, "adds 4-9 physical, 3% life on hit")
	await reset_gear()
	# The Saltwick Watch, full: enemies in the hero's light take 10% more.
	for pair: Array in [["watchmans_hood", "helm"], ["watch_coat", "body"], ["watch_board", "off_hand"]]:
		st.equipment[pair[1]] = st.new_item(Loot.make_set_item(str(pair[0]), 20))
	st.gear_changed()
	var near := spawn(Vector3(0, 0, -3), 20)
	var far := spawn(Vector3(0, 0, -(hero.skills.hero_light_reach() + 6.0)), 20)
	await frames(2)
	var hn := near.health
	var hf := far.health
	hero.skills._deal(near, 10.0)
	hero.skills._deal(far, 10.0)
	check(is_equal_approx(hn - near.health, 11.0) and is_equal_approx(hf - far.health, 10.0), "the Watch: an enemy in the light takes 10%% more (%.1f), one beyond it does not (%.1f)" % [hn - near.health, hf - far.health])
	await reset_gear()
	# Rime-Caller shards use cold resistance through the same hit path as their projectile.
	var shard := crowd.spawn_enemy(GameData.enemy_def("rime_caller"), hero.global_position + Vector3(0, 0, -8),
		{"level": 10, "variant": "normal", "aggro": false})
	var bite := spawn(Vector3(0, 0, -5))
	hero.take_enemy_hit(shard)
	var cold_hit := hero.last_blow
	hero.take_enemy_hit(bite)
	var physical_hit := hero.last_blow
	wear("grandmothers_mitten", "gloves")
	hero.take_enemy_hit(shard)
	check(is_equal_approx(hero.last_blow, cold_hit * 0.88), "Grandmother's Mitten cuts shard damage by 12%%")
	st.equipment.erase("gloves")
	# Saltwife's Bargain: gold find and increased elemental damage taken.
	wear("saltwifes_bargain", "ring_l")
	hero.take_enemy_hit(shard)
	check(cold_hit > 0.0 and is_equal_approx(hero.last_blow, cold_hit * 1.1), "Saltwife's Bargain increases shard damage by 10%%")
	hero.take_enemy_hit(bite)
	check(physical_hit > 0.0 and is_equal_approx(hero.last_blow, physical_hit), "negative resistance leaves physical damage alone")
	var ground: Object = strip.get("ground")   # untyped: naming GroundItems here leaks its preloads at exit
	var n0: int = ground.call("count")
	strip.scatter([{"kind": "gold", "amount": 100}], hero.global_position + Vector3(0, 0, -3))
	await frames(2)
	var drops: Array = ground.call("entries")
	var gold_drop: int = int(drops[-1].get("gold", -1)) if drops.size() > n0 else -1
	check(gold_drop == 110, "gold find: 100 gold drops as %d" % gold_drop)
	check(st.mod("gold_find") == 10.0 and st.mod("magic_find") == 25.0 and st.mod("all_resist") == -10.0, "Saltwife's Bargain: +25% magic find, +10% gold, -10% all resistances")
	await reset_gear()

func _run_distance() -> float:
	var start := hero.global_position
	Input.action_press("move_up")
	await frames(15)
	Input.action_release("move_up")
	return hero.global_position.distance_to(start)

func _mitten_fire() -> void:
	var w := await make_world()
	var p := w.player
	p.state.equipment["gloves"] = p.state.new_item(Loot.make_unique("grandmothers_mitten", 20))
	p.state.gear_changed()
	var fire := w.current.place("Fire")
	w.put_hero(fire.global_position + Vector3(0, 0, 3.0))
	await frames(20)
	p.life = p.max_life() * 0.5
	var l0 := p.life
	await frames(60)
	var near_gain := p.life - l0
	w.put_hero(fire.global_position + Vector3(0, 0, Tuning.fire_regen_m + 8.0))
	await frames(20)
	p.life = p.max_life() * 0.5
	l0 = p.life
	await frames(60)
	var far_gain := p.life - l0
	check(w.near_fire(fire.global_position + Vector3(0, 0, 3.0)) and near_gain > far_gain + 2.0,
		"Grandmother's Mitten: +3 Life a second by the town fire (%.1f in 1 s there, %.1f away)" % [near_gain, far_gain])
