extends "res://tools/tests/test_base.gd"
## Unit tests for the plan's formulas (GAME_PLAN.md §4, §5, §7) and the hero's saved state: life, Warmth,
## XP, damage brackets against the plan's worked sums, Defence, Thrall counts, skill-point rules, the belt
## and kill refill, the death penalty, and saving (round trip, the version-1 fixture, migration refusal,
## backups). Writes only user://test_* files and deletes them. Run:
##   godot --headless --audio-driver Dummy --fixed-fps 60 --path . res://tools/tests/test_rules.tscn

const SAVE := "user://test_rules_save.json"
const FIXTURE := "res://tools/tests/fixtures/save_v1.json"

func near(a: float, b: float, tol := 0.05) -> bool:
	return absf(a - b) <= tol

func run() -> void:
	# --- Hero numbers (§4.1) ---
	check(near(Rules.max_life(1, 18), 76.0), "level 1 life is 76 (%.1f)" % Rules.max_life(1, 18))
	check(near(Rules.max_warmth(1, 25), 61.0), "level 1 Warmth is 61 (%.1f)" % Rules.max_warmth(1, 25))
	check(near(Rules.max_life(10, 18 + 27), 175.0), "the reference build's level 10 life is 175 (%.1f)" % Rules.max_life(10, 45))
	check(near(Rules.max_warmth(10, 25 + 18), 111.0), "the reference build's level 10 Warmth is 111 (%.1f)" % Rules.max_warmth(10, 43))
	check(Rules.xp_to_next(1) == 60 and Rules.xp_for_level(4) == 840, "XP: 60 to level 2, 840 to level 4 (%d, %d)" % [Rules.xp_to_next(1), Rules.xp_for_level(4)])
	check(Rules.xp_for_level(11) == 23100, "XP to level 11 is 23,100 (%d)" % Rules.xp_for_level(11))
	# The curve from 12 (owner, 2026-12-03, XP_CURVE_CHECK.md X1/X2): kills of your own level x one kill's XP.
	check(Rules.xp_to_next(11) == 7260 and Rules.xp_for_level(12) == 30360, "levels 1-11 keep 60 x L^2 (11 -> 12 is 7,260)")
	check(Rules.xp_to_next(12) == 8610 and Rules.xp_to_next(39) == 38796, "Chapter I: 210 own-level kills at 12, 318 at 39 (%d, %d)" % [Rules.xp_to_next(12), Rules.xp_to_next(39)])
	check(Rules.xp_to_next(40) == 45000 and Rules.xp_to_next(52) == 77280, "Chapter II starts at 360 kills, Chapter III at 480 (%d, %d)" % [Rules.xp_to_next(40), Rules.xp_to_next(52)])
	check(Rules.xp_to_next(62) == 133700 and Rules.xp_to_next(63) == int(round(700.0 * 1.09 * 194.0)), "after the dawn: 700 kills at 62, 9% more each level")
	var rising := true
	for l in range(1, 99):
		rising = rising and Rules.xp_to_next(l + 1) > Rules.xp_to_next(l)
	check(rising, "every level from 1 to 99 costs more XP than the one before")
	check(Rules.xp_for_level(99) > 0 and Rules.xp_for_level(99) < 9223372036854775807 / 1000, "the XP to 99 fits easily in a save's int (%d)" % Rules.xp_for_level(99))
	check(near(Rules.monster_xp(2, 1.0, 1.0, 1), 11.0) and near(Rules.monster_xp(1, 1.0, 3.0, 1), 24.0), "monster XP (5 + 3 x level) x family x variant")
	check(near(Rules.monster_xp(1, 1.0, 1.0, 10), 8.0 * 0.4), "XP drops 15% a level past 5 levels below (level 10 vs a level 1: 40%)")
	# --- Monsters (§7) ---
	check(near(Rules.trash_life(1), 24.0) and near(Rules.trash_life(10), 66.6), "T(1) = 24, T(10) = 66.6 (%.1f)" % Rules.trash_life(10))
	check(near(Rules.ref_life(10), 180.0), "R(10) = 180")
	var hol: EnemyDef = load("res://data/enemies/hollowed.tres")
	check(near(hol.life_at(3, "champion"), 3.0 * Rules.trash_life(3)) and near(hol.life_at(3, "unique"), 6.0 * Rules.trash_life(3)), "champion x3 and unique x6 life")
	check(near(hol.hit_at(1, "normal"), 3.6) and near(hol.hit_at(3, "unique"), 0.05 * 96.0 * 2.0), "a Leeched hits 5% of R(L); a unique x2")
	# --- Damage (§4.2 and the §5 / §7 worked sums) ---
	check(near(Rules.spell_hit(8.0, 0.18, 1), 8.0), "Leech Bolt rank 1 averages 8")
	check(ceili(24.0 / 8.0) == 3 and ceili(24.0 / 10.0) == 3 and ceili(24.0 / 6.0) == 4, "level 1 trash dies to Leech Bolt in 3-4 hits by roll")
	check(near(Rules.spell_hit(24.0, 0.16, 5, 0.05, 0.20), 49.6, 0.06), "Open Vein at level 10 (Drain path): 49.6 (%.2f)" % Rules.spell_hit(24.0, 0.16, 5, 0.05, 0.20))
	check(near(Rules.spell_hit(10.0, 0.16, 6, 0.10, 0.15), 22.8, 0.06), "Clot Shards rank 6 (Wall path): 22.8 (%.2f)" % Rules.spell_hit(10.0, 0.16, 6, 0.10, 0.15))
	check(near(Rules.spell_hit(8.0, 0.18, 2, 0.30, 0.20), 14.7, 0.05), "Leech Bolt rank 2 filler: 14.7 (%.2f)" % Rules.spell_hit(8.0, 0.18, 2, 0.30, 0.20))
	check(near(Rules.spell_hit(10.0, 0.0, 1, 0.0, 0.0, 0.0, 0.9), 2.5), "resistance caps at 75%")
	check(near(Rules.attack_hit(4.0, 12), 4.48), "basic attack: weapon x (1 + Strength %%) (%.2f)" % Rules.attack_hit(4.0, 12))
	check(near(Rules.defence_reduction(30.0, 1), 30.0 / 290.0, 0.0001) and near(Rules.defence_reduction(1.0e6, 1), 0.75), "Defence: D / (D + 250 + 10 x attacker level), capped at 75%")
	check(near(Rules.defence_reduction(950.0, 70), 0.5, 0.0001) and near(Rules.defence_reduction(2850.0, 70), 0.75, 0.0001) and Rules.defence_reduction(2800.0, 70) < 0.75,
			"Defence of 250 + 10 x level halves a hit; the cap needs three times that (2,850 against level 70)")
	# The §7 ladder with Defence applied: an un-geared hero (the plan's reference growth, 3 Vitality and
	# 2 Spirit a level, Agility 15 = 30 Defence) at monster-level parity takes 15-29 Leeched blows (5% of
	# R(L)), near the middle; a plausibly geared one takes more (docs/M1A_RESULTS.md, the Defence table).
	var hits_by_level := {}
	var geared := {1: 53.0, 20: 92.5, 45: 205.5, 70: 538.2}
	var gear_more := true
	for lvl: int in [1, 20, 45, 70]:
		var hp := Rules.max_life(lvl, 18 + 3 * (lvl - 1))
		var blow := 0.05 * Rules.ref_life(lvl)
		var n := ceili(hp / Rules.damage_taken(blow, true, Rules.defence(15), lvl))
		var g := ceili(hp / Rules.damage_taken(blow, true, geared[lvl], lvl))
		hits_by_level[lvl] = [n, g]
		if g <= n:
			gear_more = false
	var in_ladder := true
	for lvl: int in hits_by_level:
		if hits_by_level[lvl][0] < 15 or hits_by_level[lvl][0] > 29:
			in_ladder = false
	check(in_ladder and hits_by_level[1][0] == 24, "un-geared at parity, Leeched blows to die stay in 15-29 (level: [un-geared, geared] %s)" % str(hits_by_level))
	check(gear_more and hits_by_level[70][1] >= 30, "armour makes a geared hero clearly tougher (level 70: %d blows vs %d)" % [hits_by_level[70][1], hits_by_level[70][0]])
	var champ := ceili(Rules.max_life(1, 18) / Rules.damage_taken(0.05 * 1.7 * Rules.ref_life(1), true, 30.0, 1))
	var uniq := ceili(Rules.max_life(1, 18) / Rules.damage_taken(0.05 * 2.0 * Rules.ref_life(1), true, 30.0, 1))
	check(champ >= 9 and champ <= 17 and uniq >= 8 and uniq <= 15, "level 1 champion and unique blows to die sit in their ladder rows (%d in 9-17, %d in 8-15)" % [champ, uniq])
	check(near(Rules.resistance(100.0, 1), 0.75), "resistance caps at 75%")
	check(near(Rules.resistance(100.0, 2), 0.70), "the Chapter II penalty applies before the cap")
	check(near(Rules.resistance(0.0, 3), -0.60), "the Chapter III penalty can make resistance negative")
	check(near(Rules.damage_taken(10.0, true, 0.0, 1, 0.0, 0.99), 1.5), "total reduction caps at 85%")
	# --- Skills (§5) ---
	var rt := GameData.skill("raise_thrall")
	var counts := []
	for r in [1, 3, 4, 8, 12, 16, 20]:
		counts.append(Rules.thrall_count(r, rt.count_by_rank))
	check(counts == [2, 2, 3, 4, 5, 6, 6], "Thrall count by rank 2/3/4/5/6 at ranks 1/4/8/12/16 (%s)" % str(counts))
	check(near(Rules.scaled(8.0, -0.25, 1, 4.0), 8.0) and near(Rules.scaled(8.0, -0.25, 30, 4.0), 4.0), "Red Mist costs 8, -0.25 a rank, at least 4")
	check(near(Rules.scaled(9.0, 0.2, 21, 0.0, 13.0), 13.0), "Red Mist's range tops out at 13 m")
	for id in ["leech_bolt", "red_mist", "clot_shards", "raise_thrall"]:
		check(GameData.skill(id).get("in_m1a", false) and GameData.skill_name(id) != "skill_" + id, "%s is in M1a and has a shown name" % id)

	# --- The hero's state: points, ranks, belt, refill, death ---
	var st := CharacterState.new()
	st.reset_new(200)
	check(st.rank("leech_bolt") == 1 and st.rank("clot_shards") == 0, "Leech Bolt starts with its free rank; the others at 0")
	check(not st.can_place_skill("clot_shards"), "no skill points at level 1")
	check(st.add_xp(60) == 1 and st.level == 2 and st.stat_points == 5 and st.skill_points == 1, "level 2 at 60 XP gives 5 stat and 1 skill point")
	check(not st.can_place_skill("open_vein"), "gate-6 skills cannot take points (and are not in M1a)")
	check(st.place_skill("clot_shards") and st.rank("clot_shards") == 1 and st.skill_points == 0, "placing a point raises a rank")
	st.add_xp(Rules.xp_for_level(4) - st.xp)
	check(st.level == 4 and st.skill_points == 2, "level 4 at 840 XP (level %d, %d skill points)" % [st.level, st.skill_points])
	st.place_skill("clot_shards")
	st.place_skill("clot_shards")
	check(st.rank("clot_shards") == 3, "ranks are capped by level - gate + 1 (rank %d at level 4)" % st.rank("clot_shards"))
	st.skill_points = 1
	check(st.place_skill("clot_shards") and st.rank("clot_shards") == 4, "a 4th point is allowed at level 4")
	st.skill_points = 1
	check(not st.can_place_skill("clot_shards") and st.can_place_skill("leech_bolt"), "a 5th is not (level - gate + 1 = 4); Leech Bolt can still rise")
	check(st.place_stat("vitality") and int(st.stats.vitality) == 19 and near(st.max_life(), Rules.max_life(4, 19)), "a Vitality point adds 3 life")
	st.belt = ["", "", "", ""] as Array[String]
	st.kills = 0
	var added := ""
	for i in 25:
		added = st.count_kill(25)
	check(added == "blood" and st.belt[0] == "blood", "the 25th kill puts a Small Blood Draught in the belt")
	for i in 25:
		added = st.count_kill(25)
	check(added == "blood" and st.belt[1] == "blood", "the 50th kill fills the second Blood column")
	for i in 25:
		added = st.count_kill(25)
	check(added == "warmth" and st.belt[2] == "warmth", "with the Blood columns full, the refill is a Warmth Draught")
	check(st.take_potion(0) == "blood" and st.belt[0] == "", "drinking empties the slot")
	check(st.add_potion("blood") and st.belt[0] == "blood", "a potion pickup goes into an empty column of its type")
	check(not st.add_potion("blood"), "a pickup with no room for its type stays on the ground")
	st.gold = 200
	var xp_before := st.xp
	var lost := st.apply_death_penalty(0.10, 0.0)
	check(lost.gold == 20 and st.gold == 180 and st.xp == xp_before, "death in Tier I: 10% of gold, no XP")
	st.xp = Rules.xp_for_level(st.level) + 300
	lost = st.apply_death_penalty(0.10, 0.08)
	check(lost.xp > 0 and st.xp >= Rules.xp_for_level(st.level), "death in Tier III: 8% of the next level's XP, never a level")
	# A hero saved under the old, dearer curve already holds the XP for later levels: loading takes them, with points.
	var old_hero := CharacterState.new()
	var od := old_hero.to_dict()
	od.level = 13
	od.xp = 49140   # the old curve's XP at level 14 (60 x the sum of L^2 to 13)
	var pts: int = int(od.get("stat_points", 0))
	check(old_hero.from_dict(od) == "" and old_hero.level == 14 and old_hero.stat_points == pts + Rules.STAT_POINTS_PER_LEVEL and old_hero.xp == 49140,
		"an old-curve hero at 13 with 49,140 XP loads as level 14 (new curve: 14 at 48,386), keeping every XP point (%d)" % old_hero.level)

	# --- Saving ---
	CharacterState.delete_save(SAVE)
	check(st.save_to(SAVE) == OK and FileAccess.file_exists(SAVE), "the hero saves")
	var back := CharacterState.new()
	check(back.load_from(SAVE) == "" and back.to_dict() == st.to_dict(), "loading gives back the same hero")
	st.gold = 5
	st.save_to(SAVE)
	st.gold = 6
	st.save_to(SAVE)
	st.gold = 7
	st.save_to(SAVE)
	st.gold = 8
	st.save_to(SAVE)
	check(FileAccess.file_exists(SAVE + ".bak1") and FileAccess.file_exists(SAVE + ".bak3") and not FileAccess.file_exists(SAVE + ".bak4"), "saving keeps 3 backups")
	var b1 := CharacterState.new()
	b1.load_from(SAVE + ".bak1")
	check(b1.gold == 7, "the newest backup is the previous save (gold %d)" % b1.gold)
	check(not FileAccess.file_exists(SAVE + ".tmp"), "no temporary file is left behind")
	var fixture := CharacterState.new()
	check(fixture.load_from(FIXTURE) == "", "the save_version 1 fixture loads")
	check(fixture.level == 3 and fixture.rank("leech_bolt") == 2 and fixture.rank("raise_thrall") == 1 and fixture.belt[3] == "warmth" and fixture.gold == 123,
			"the fixture's level, ranks, belt and gold come back")
	var future := {"save_version": 99, "level": 2, "xp": 0, "stats": {}, "ranks": {}, "belt": [], "gold": 0}
	var keep := CharacterState.new()
	keep.reset_new(50)
	check(keep.from_dict(future) != "" and keep.gold == 50, "an unknown save_version is refused and changes nothing")
	var f := FileAccess.open(SAVE, FileAccess.WRITE)
	f.store_string("{not json")
	f.close()
	check(keep.load_from(SAVE) != "" and keep.gold == 50, "a corrupt save is refused and changes nothing")
	CharacterState.delete_save(SAVE)
	check(not FileAccess.file_exists(SAVE) and not FileAccess.file_exists(SAVE + ".bak1"), "test save files cleaned up")
