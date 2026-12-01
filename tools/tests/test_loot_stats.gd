extends "res://tools/tests/test_base.gd"
## The statistics test (GAME_PLAN.md §6; M1b's test list): large seeded samples of the drop roll match the
## plan's weights. Tolerance: every share is within 4 standard errors of its expected value (binomial,
## sqrt(p (1 - p) / N)); whole distributions pass a chi-square test at p = 0.001. Seeded, so it is the same
## every run. Prints a table of observed against expected. Run:
##   godot --headless --audio-driver Dummy --fixed-fps 60 --path . res://tools/tests/test_loot_stats.tscn

const N_QUALITY := 200000
const N_PICKS := 200000
const N_BASES := 120000
const N_AFFIX := 60000
const N_RARE := 40000
const N_CINDER := 60000
## chi-square critical values at p = 0.001 by degrees of freedom
const CHI_001 := {1: 10.83, 2: 13.82, 3: 16.27, 4: 18.47, 5: 20.52, 6: 22.46, 7: 24.32, 8: 26.12, 9: 27.88, 10: 29.59,
	11: 31.26, 12: 32.91, 13: 34.53, 14: 36.12, 15: 37.70, 16: 39.25, 17: 40.79, 18: 42.31, 19: 43.82, 20: 45.31}

var table: Array[String] = []

func _init() -> void:
	watchdog_s = 400.0

func rng(s: int) -> RandomNumberGenerator:
	var r := RandomNumberGenerator.new()
	r.seed = s
	return r

func within(observed: float, expected: float, n: int, what: String) -> bool:
	var se := sqrt(maxf(expected * (1.0 - expected), 1e-12) / n)
	var ok := absf(observed - expected) <= 4.0 * se
	table.append("| %s | %d | %.4f | %.4f | ±%.4f | %s |" % [what, n, observed, expected, 4.0 * se, "ok" if ok else "OUT"])
	return ok

## Chi-square of counts against expected shares; true if below the p = 0.001 critical value.
func chi(counts: Dictionary, expected: Dictionary, n: int, what: String) -> bool:
	var x2 := 0.0
	for k: Variant in expected:
		var e := float(expected[k]) * n
		var o := float(counts.get(k, 0))
		x2 += (o - e) * (o - e) / maxf(e, 1e-9)
	var dof := expected.size() - 1
	var crit: float = CHI_001.get(dof, 50.0)
	var ok := x2 < crit
	table.append("| %s | %d | chi2 %.1f | < %.1f (dof %d) | p = 0.001 | %s |" % [what, n, x2, crit, dof, "ok" if ok else "OUT"])
	return ok

func run() -> void:
	var db := GameData.items()
	table.append("| sample | N | observed | expected | tolerance | |")
	table.append("|---|---:|---:|---:|---:|---|")
	# 1. The trash row.
	var r := rng(101)
	var picks := {}
	for i in N_PICKS:
		var k := Loot.roll_pick(db.treasure.trash, r)
		picks[k] = int(picks.get(k, 0)) + 1
	var row_ok := true
	var exp_row := {}
	for k: String in Loot.PICK_ORDER:
		exp_row[k] = float(db.treasure.trash[k]) / 100.0
		row_ok = within(picks.get(k, 0) / float(N_PICKS), exp_row[k], N_PICKS, "trash pick: " + k) and row_ok
	check(row_ok and chi(picks, exp_row, N_PICKS, "trash row"), "trash picks match the treasure class (66 / 15 / 6 / 12 / 0.6 / 0.4)")
	var champ := {}
	for i in N_PICKS:
		var k := Loot.roll_pick(db.treasure.champion, r)
		champ[k] = int(champ.get(k, 0)) + 1
	check(within(champ.get("equipment", 0) / float(N_PICKS), 0.32, N_PICKS, "champion pick: equipment") and within(champ.get("nodrop", 0) / float(N_PICKS), 0.35, N_PICKS, "champion pick: nodrop"),
		"champion picks match their row (equipment 32%, no drop 35%)")
	# 2. Raw quality from trash at 0 MF.
	r = rng(202)
	var q := {}
	for i in N_QUALITY:
		var k := Loot.roll_quality(0.0, "normal", r)
		q[k] = int(q.get(k, 0)) + 1
	var shares := Loot.quality_shares(0.0, "normal")
	var q_ok := true
	for k: String in ["unique", "set", "rare", "magic", "fine", "worn", "plain"]:
		q_ok = within(q.get(k, 0) / float(N_QUALITY), float(shares[k]), N_QUALITY, "quality (trash, 0 MF): " + k) and q_ok
	check(q_ok and chi(q, shares, N_QUALITY, "quality (trash, 0 MF)"), "quality shares at 0 MF from trash match §6 (Unique 0.25%, Set 0.50%, Rare 5.96%, Magic 27.99%, Fine 6.53%, Worn 3.53%, Plain 55.25%)")
	# Source bonus and magic find.
	for src: String in ["champion", "unique"]:
		var qs := {}
		for i in N_QUALITY / 2:
			var k := Loot.roll_quality(0.0, src, r)
			qs[k] = int(qs.get(k, 0)) + 1
		var sh := Loot.quality_shares(0.0, src)
		check(within(qs.get("rare", 0) / float(N_QUALITY / 2), float(sh.rare), N_QUALITY / 2, "quality (%s): rare" % src)
			and within(qs.get("magic", 0) / float(N_QUALITY / 2), float(sh.magic), N_QUALITY / 2, "quality (%s): magic" % src),
			"the %s source bonus shows in the Rare share (%.4f)" % [src, float(sh.rare)])
	var mf := {}
	for i in N_QUALITY / 2:
		var k := Loot.roll_quality(100.0, "normal", r)
		mf[k] = int(mf.get(k, 0)) + 1
	var shm := Loot.quality_shares(100.0, "normal")
	check(within(mf.get("magic", 0) / float(N_QUALITY / 2), float(shm.magic), N_QUALITY / 2, "quality (100% MF): magic")
		and within(mf.get("rare", 0) / float(N_QUALITY / 2), float(shm.rare), N_QUALITY / 2, "quality (100% MF): rare"),
		"100%% magic find: Magic x2, Rare x1.8 before the sequence (%.4f, %.4f)" % [float(shm.magic), float(shm.rare)])
	# 3. After the failure rules, on a base with no unique: Unique -> Rare, Set -> Magic.
	r = rng(303)
	var post := {}
	for i in N_QUALITY / 2:
		var it := Loot.make_item("quilted_coat", Loot.roll_quality(0.0, "normal", r), 3, r)
		post[it.quality] = int(post.get(it.quality, 0)) + 1
	check(within(post.get("rare", 0) / float(N_QUALITY / 2), float(shares.rare) + float(shares.unique), N_QUALITY / 2, "quilted coat after step 6: rare")
		and within(post.get("magic", 0) / float(N_QUALITY / 2), float(shares.magic) + float(shares.set), N_QUALITY / 2, "quilted coat after step 6: magic")
		and not post.has("unique") and not post.has("set"),
		"after the failure rules (no unique for the base, no sets): Rare = Rare + Unique, Magic = Magic + Set")
	# 4. Item types by the eligible bases' weights (ilvl 3: 11 bases at 1, ring and amulet at 0.5).
	r = rng(404)
	var types := {}
	for i in N_BASES:
		var t := Loot.pick_type(3, r)
		types[t] = int(types.get(t, 0)) + 1
	var exp_t := {}
	var total := 0.0
	for e: Array in Loot.eligible_bases(3):
		total += float(e[1])
	for e: Array in Loot.eligible_bases(3):
		exp_t[db.bases[e[0]].type] = float(e[1]) / total
	# Owner 2026-12-01: the two knives (Gutting Lancet, Skinning Knife) at 0.5 like rings and amulets: total 11.
	check(is_equal_approx(total, 11.0) and float(db.bases.gutting_lancet.weight) == 0.5 and float(db.bases.skinning_knife.weight) == 0.5,
		"the knives weigh half (owner 2026-12-01): the ilvl 3 weights total %.1f" % total)
	check(chi(types, exp_t, N_BASES, "item type at ilvl 3") and within(types.get("ring", 0) / float(N_BASES), 0.5 / 11.0, N_BASES, "item type at ilvl 3: ring")
		and within((types.get("lancet", 0) + types.get("dagger", 0)) / float(N_BASES), 1.0 / 11.0, N_BASES, "item type at ilvl 3: knives"),
		"item types follow the eligible bases' weights (each 1/11, rings, amulets and the two knives 1/22)")
	# 5. Magic affixes: 25% both, 25% prefix only, 50% suffix only; every eligible rank equally likely.
	r = rng(505)
	var shape := {"both": 0, "prefix": 0, "suffix": 0}
	var pre_counts := {}
	var suf_counts := {}
	for i in N_AFFIX:
		var it := Item.make_equip("quilted_coat", "magic", 30)
		Loot.roll_affixes(it, r)
		var p := 0
		var s := 0
		for af: Dictionary in it.affixes:
			var key := "%s#%d" % [af.id, af.rank]
			if db.affixes[af.id].kind == "P":
				p += 1
				pre_counts[key] = int(pre_counts.get(key, 0)) + 1
			else:
				s += 1
				suf_counts[key] = int(suf_counts.get(key, 0)) + 1
		shape["both" if p == 1 and s == 1 else ("prefix" if p == 1 else "suffix")] += 1
	check(chi(shape, {"both": 0.25, "prefix": 0.25, "suffix": 0.5}, N_AFFIX, "magic affix shape"), "Magic items: 25% both, 25% prefix only, 50% suffix only")
	var pre_e := {}
	var pre_list := Loot.eligible_affixes("quilted_coat", 30, "P")
	for e: Array in pre_list:
		pre_e["%s#%d" % [e[0], e[1]]] = 1.0 / pre_list.size()
	var pre_n := 0
	for k: String in pre_counts:
		pre_n += int(pre_counts[k])
	var suf_e := {}
	var suf_list := Loot.eligible_affixes("quilted_coat", 30, "S")
	for e: Array in suf_list:
		suf_e["%s#%d" % [e[0], e[1]]] = 1.0 / suf_list.size()
	var suf_n := 0
	for k: String in suf_counts:
		suf_n += int(suf_counts[k])
	check(chi(pre_counts, pre_e, pre_n, "magic prefixes, %d ranks" % pre_list.size()) and chi(suf_counts, suf_e, suf_n, "magic suffixes, %d ranks" % suf_list.size()),
		"every eligible affix rank is equally likely (%d prefix ranks, %d suffix ranks at ilvl 30)" % [pre_list.size(), suf_list.size()])
	# 6. Rare affix counts: 3 (40%), 4 (35%), 5 (18%), 6 (7%).
	r = rng(606)
	var rc := {}
	for i in N_RARE:
		var it := Item.make_equip("quilted_coat", "rare", 30)
		Loot.roll_affixes(it, r)
		rc[it.affixes.size()] = int(rc.get(it.affixes.size(), 0)) + 1
	check(chi(rc, {3: 0.40, 4: 0.35, 5: 0.18, 6: 0.07}, N_RARE, "rare affix count"), "Rare affix counts: 3 (40%%), 4 (35%%), 5 (18%%), 6 (7%%) (%s)" % str(rc))
	# 7. Cinders by the ladder's weights (ilvl 4: Soot to Wick).
	r = rng(707)
	var cc := {}
	for i in N_CINDER:
		var c := Loot.roll_cinder(4, r)
		cc[c.id] = int(cc.get(c.id, 0)) + 1
	var ce := {}
	var cw := 0.0
	for e: Array in Loot.cinder_weights(4):
		cw += float(e[1])
	for e: Array in Loot.cinder_weights(4):
		ce[e[0]] = float(e[1]) / cw
	check(chi(cc, ce, N_CINDER, "cinders at ilvl 4") and within(cc.get("soot", 0) / float(N_CINDER), 1000.0 / 3362.0, N_CINDER, "cinder: soot"),
		"Cinders follow the ladder's weights (Soot 1000, Peat 800, Tallow 640, Flint 512, Wick 410)")
	# 8. Socket counts are even from 1 to the cap.
	r = rng(808)
	var sc := {}
	var socketed := 0
	for i in 40000:
		var it := Item.make_equip("quilted_coat", "plain", 15)
		Loot.roll_sockets(it, r)
		if it.sockets > 0:
			socketed += 1
			sc[it.sockets] = int(sc.get(it.sockets, 0)) + 1
	check(within(socketed / 40000.0, 0.25, 40000, "plain socket chance") and chi(sc, {1: 0.25, 2: 0.25, 3: 0.25, 4: 0.25}, socketed, "socket count, ilvl 15 coat"),
		"sockets: 25% of Plain items, the count even from 1 to the cap (4 at ilvl 15)")
	# 9. End to end: a 30-minute Tier I session's trash (840 kills x 20 sessions) through roll_source.
	r = rng(909)
	var eq := 0
	var kills := 840 * 20
	var cinders := 0
	var gems := 0
	for i in kills:
		for d: Dictionary in Loot.roll_source("trash", 3, "normal", 0.0, r):
			if d.kind == "item":
				var it: Item = d.item
				if it.kind == "equip":
					eq += 1
				elif it.kind == "cinder":
					cinders += 1
				elif it.kind == "gem":
					gems += 1
	check(within(eq / float(kills), 0.12, kills, "trash kills: equipment per kill") and within(cinders / float(kills), 0.006, kills, "trash kills: cinders per kill"),
		"end to end: %.1f equipment drops per 840 trash kills (plan: 100.8), %.1f Cinders (5.04), %.1f gems (3.36)" % [eq / 20.0, cinders / 20.0, gems / 20.0])
	print("\n".join(table))
