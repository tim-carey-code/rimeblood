class_name Loot
extends RefCounted
## The drop roll (GAME_PLAN.md §6, "Treasure classes and the drop roll"), step by step, pure: every function
## takes its random numbers from the RandomNumberGenerator it is given, so tests can seed it.
##   1. roll each pick on the source's row (roll_pick)
##   2. equipment: pick an item type by the eligible bases' weights (pick_type)
##   3. roll Frozen; if Frozen, store it and stop (roll_frozen, make_frozen)
##   4. pick the base of that type from the level window (pick_base)
##   5. roll quality one check at a time on what is left, with magic find and the source bonus (roll_quality)
##   6. failed rolls: a Unique with no unique for the base at <= ilvl becomes Rare; a failed Set becomes Magic
##      (resolve_quality)
##   7. roll affixes, then sockets (roll_affixes, roll_sockets); the filter's label, beam and sound are applied
##      where the drop lands (systems/items/loot_filter.gd).

const PICK_ORDER := ["nodrop", "gold", "potion", "equipment", "cinder", "gem"]
const WINDOW := 25            ## a base can drop when ilvl - 25 <= base level <= ilvl

static func db() -> Dictionary:
	return GameData.items()

# --- Step 1 -------------------------------------------------------------------------------------

static func roll_pick(tc: Dictionary, rng: RandomNumberGenerator) -> String:
	var total := 0.0
	for k: String in PICK_ORDER:
		total += float(tc.get(k, 0.0))
	var r := rng.randf() * total
	for k: String in PICK_ORDER:
		r -= float(tc.get(k, 0.0))
		if r < 0.0:
			return k
	return "nodrop"

## Every pick of a source. Returns drops: {"kind": "gold", "amount": n} or {"kind": "item", "item": Item}.
## variant: normal, minion, champion, unique (the treasure class and the source bonus follow it).
## cinder_mult (M4d, the Whiteout's x1.5): scales the row's Cinder weight, taken out of NoDrop (cinder_row).
static func roll_source(tc_id: String, monster_level: int, variant: String, mf: float, rng: RandomNumberGenerator, frozen_chance := 0.0, cinder_mult := 1.0) -> Array:
	var tc: Dictionary = cinder_row(db().treasure.get(tc_id, {}), cinder_mult)
	var out := []
	var ilvl := maxi(1, monster_level)
	var source := "normal" if variant == "minion" else variant
	source = str(tc.get("source", source))        # owner 2026-12-01: a cache's equipment rolls as a champion's
	for i in int(tc.get("picks", 1)):
		match roll_pick(tc, rng):
			"gold": out.append({"kind": "gold", "amount": gold_amount(monster_level, variant, rng)})
			"potion": out.append({"kind": "item", "item": roll_potion(ilvl, rng)})
			"equipment":
				var it := roll_equipment(ilvl, mf, source, rng, frozen_chance)
				if it:
					out.append({"kind": "item", "item": it})
			"cinder":
				var c := roll_cinder(ilvl, rng)
				if c:
					out.append({"kind": "item", "item": c})
			"gem": out.append({"kind": "item", "item": roll_gem(ilvl, rng)})
	if int(tc.get("magic_floor", 0)) > 0:
		magic_floor(out, int(tc.magic_floor), ilvl, mf, source, rng)
	return out

const GOOD := ["magic", "rare", "set", "unique"]

## C1-6: a named unique's or boss's own drop (items.json "signature_drops"), rolled after its treasure class with the
## same draw so the roll stays a pure function of its seed. `key` is the monster's title (a named unique) or its family
## (a boss); `variant` picks the chance. Null for no drop, no entry, or an item above `ilvl`.
static func roll_signature(key: String, variant: String, ilvl: int, rng: RandomNumberGenerator) -> Item:
	var sd: Dictionary = db().get("signature_drops", {})
	var what := str((sd.get("by", {}) as Dictionary).get(key, ""))
	if what == "":
		return null
	if rng.randf() >= float((sd.get("chance", {}) as Dictionary).get(variant, 0.0)):
		return null
	return signature_item(what, ilvl, rng)

## The item a signature entry names: a unique id, or "set:<set id>" for a random piece of that set at or under `ilvl`.
static func signature_item(what: String, ilvl: int, rng: RandomNumberGenerator) -> Item:
	if what.begins_with("set:"):
		var sid := what.substr(4)
		var ok := []
		for pid: String in db().sets[sid].pieces:
			if int(db().set_items[pid].level) <= ilvl:
				ok.append(pid)
		return make_set_item(str(ok[rng.randi_range(0, ok.size() - 1)]), ilvl) if not ok.is_empty() else null
	if not db().uniques.has(what) or int(db().uniques[what].level) > ilvl:
		return null
	return make_unique(what, ilvl)

## Owner 2026-12-01 (a cellar chest): at least `n` Magic-or-better items (a Frozen block counts). A lesser equipment
## pick is re-rolled at Magic or better on its own base; with none to re-roll, a Magic-or-better item is added.
static func magic_floor(out: Array, n: int, ilvl: int, mf: float, source: String, rng: RandomNumberGenerator) -> void:
	var good := 0
	for dr: Dictionary in out:
		var it: Item = dr.get("item", null)
		if it and (it.kind == "frozen" or (it.kind == "equip" and GOOD.has(it.quality))):
			good += 1
	for dr: Dictionary in out:
		if good >= n:
			return
		var it: Item = dr.get("item", null)
		if it and it.kind == "equip" and not GOOD.has(it.quality):
			dr["item"] = make_item(it.id, _at_least_magic(roll_quality(mf, source, rng)), ilvl, rng)
			good += 1
	while good < n:
		var t := pick_type(ilvl, rng)
		if t == "":
			return
		out.append({"kind": "item", "item": make_item(pick_base(t, ilvl, rng), _at_least_magic(roll_quality(mf, source, rng)), ilvl, rng)})
		good += 1

static func _at_least_magic(q: String) -> String:
	return q if GOOD.has(q) else "magic"

## A treasure class row with its Cinder weight times `mult`; the added weight comes out of NoDrop so the other picks
## keep their odds (a row with too little NoDrop scales what it can and leaves the rest to the total).
static func cinder_row(tc: Dictionary, mult: float) -> Dictionary:
	if is_equal_approx(mult, 1.0) or tc.is_empty():
		return tc
	var out := tc.duplicate()
	var add := float(tc.get("cinder", 0.0)) * (mult - 1.0)
	out["cinder"] = float(tc.get("cinder", 0.0)) + add
	out["nodrop"] = maxf(0.0, float(tc.get("nodrop", 0.0)) - add)
	return out

static func tc_for_variant(variant: String) -> String:
	match variant:
		"champion": return "champion"
		"unique": return "unique"
		"boss": return "mini_boss"
	return "trash"

## Gold per pile: 4 x monster level (±50%); champions x2, unique monsters x3.
static func gold_amount(monster_level: int, variant: String, rng: RandomNumberGenerator) -> int:
	var g: Dictionary = db().gold
	var mid := float(g.per_level) * maxi(1, monster_level) * float(g.mult.get(variant, 1))
	var spread := float(g.spread)
	return maxi(1, int(round(mid * rng.randf_range(1.0 - spread, 1.0 + spread))))

# --- Steps 2-4 ----------------------------------------------------------------------------------

## [base id, weight] for every base in the level window (rings and amulets x0.5).
static func eligible_bases(ilvl: int) -> Array:
	var out := []
	for bid: String in db().bases:
		var b: Dictionary = db().bases[bid]
		var lv := int(b.level)
		if ilvl - WINDOW <= lv and lv <= ilvl:
			out.append([bid, float(b.get("weight", 1.0))])
	return out

## Step 2: an item type, by the eligible bases' weights.
static func pick_type(ilvl: int, rng: RandomNumberGenerator) -> String:
	var bases := eligible_bases(ilvl)
	var total := 0.0
	for e: Array in bases:
		total += float(e[1])
	var r := rng.randf() * total
	for e: Array in bases:
		r -= float(e[1])
		if r < 0.0:
			return str(db().bases[e[0]].type)
	return str(db().bases[bases[bases.size() - 1][0]].type) if bases.size() > 0 else ""

## Step 3.
static func roll_frozen(chance: float, rng: RandomNumberGenerator) -> bool:
	return chance > 0.0 and rng.randf() < chance

## The Frozen chance of one equipment roll from a monster or chest (§6 Frozen rule 1): bosses 10%, in the Whiteout
## 8%, else 4%. Vendors, gambling, the Hearth-Pot and a boss's guaranteed Rare never call the roll with a chance
## (they build items with make_item), so they are never Frozen.
static func frozen_rate(variant: String, whiteout := false) -> float:
	var f: Dictionary = db().frozen
	if variant == "boss":
		return float(f.boss)
	return float(f.whiteout) if whiteout else float(f.normal)

const MAX_ILVL := 83

## A Frozen block (§6 Frozen rule 3): it stores the type, ilvl + 3 (at most 83), the magic find at the drop and the
## source, and thawing rolls from these, never from the hero's gear at the time.
static func make_frozen(item_type: String, ilvl: int, mf: float, source: String) -> Item:
	var it := Item.make("frozen", item_type)
	var stored := mini(ilvl + int(db().frozen.ilvl_bonus), MAX_ILVL)
	it.ilvl = stored
	it.frozen = {"type": item_type, "ilvl": stored, "mf": mf, "source": source}
	return it

## Step 4: the base of that type from the level window (equal weights within the type).
static func pick_base(item_type: String, ilvl: int, rng: RandomNumberGenerator) -> String:
	var options := []
	for e: Array in eligible_bases(ilvl):
		if db().bases[e[0]].type == item_type:
			options.append(e[0])
	if options.is_empty():
		return ""
	return options[rng.randi_range(0, options.size() - 1)]

# --- Step 5 -------------------------------------------------------------------------------------

## The chance of each check (before "on what is left"): base × magic find × source bonus.
static func quality_chances(mf: float, source: String) -> Dictionary:
	var q: Dictionary = db().quality
	var bonus := float(q.source_bonus.get(source, 1.0))
	var out := {}
	for k: String in q.order:
		var c := float(q.base[k])
		match k:
			"magic": c *= 1.0 + mf / 100.0
			"rare", "set", "unique":
				var soft := float(q.mf_soft[k])
				c *= (1.0 + (mf * soft / (mf + soft)) / 100.0 if mf > 0.0 else 1.0) * bonus
		out[k] = minf(c, 1.0)
	return out

## One check at a time, on what is left: unique, set, rare, magic, fine, worn; else plain.
static func roll_quality(mf: float, source: String, rng: RandomNumberGenerator) -> String:
	var ch := quality_chances(mf, source)
	for k: String in db().quality.order:
		if rng.randf() < float(ch[k]):
			return k
	return "plain"

## The expected share of each raw quality (what the sequential checks give); the statistics test compares.
static func quality_shares(mf: float, source: String) -> Dictionary:
	var ch := quality_chances(mf, source)
	var left := 1.0
	var out := {}
	for k: String in db().quality.order:
		out[k] = left * float(ch[k])
		left -= out[k]
	out["plain"] = left
	return out

# --- Step 6 -------------------------------------------------------------------------------------

## Uniques that can drop on this base at this ilvl.
static func uniques_for(base_id: String, ilvl: int) -> Array:
	var out := []
	for uid: String in db().uniques:
		var u: Dictionary = db().uniques[uid]
		if u.base == base_id and int(u.level) <= ilvl:
			out.append(uid)
	return out

## C1: set pieces that can drop on this base at this ilvl.
static func set_items_for(base_id: String, ilvl: int) -> Array:
	var out := []
	var si: Dictionary = db().get("set_items", {})
	for sid: String in si:
		if str(si[sid].base) == base_id and int(si[sid].level) <= ilvl:
			out.append(sid)
	return out

## Failed rolls (Unique -> Rare when none exists; Set -> Magic when no piece exists for the base at that ilvl), plus two base rules the plan
## leaves open (our choice, reported): rings and amulets are at least Magic (as in Diablo II), and a base with
## nothing to enhance (the vessel) cannot be Fine, so it is Plain.
static func resolve_quality(q: String, base_id: String, ilvl: int) -> String:
	var b: Dictionary = db().bases[base_id]
	if q == "unique" and uniques_for(base_id, ilvl).is_empty():
		q = "rare"
	if q == "set" and set_items_for(base_id, ilvl).is_empty():
		q = "magic"
	if b.get("min_magic", false) and (q == "plain" or q == "fine" or q == "worn"):
		q = "magic"
	if b.get("no_fine", false) and q == "fine":
		q = "plain"
	return q

# --- Step 7 -------------------------------------------------------------------------------------

## Can affix `aid` go on base `bid` (its Pool and Slots columns)?
static func affix_fits(aid: String, bid: String) -> bool:
	var a: Dictionary = db().affixes[aid]
	var b: Dictionary = db().bases[bid]
	var tags: Array = b.tags
	var pool := str(a.pool)
	if pool != "any":
		var bp := str(b.pool)
		if not (bp == pool or bp == "armour" or bp == "jewellery"):
			return false
	for s: String in a.slots:
		if s == "any" or tags.has(s):
			return true
	return false

## [affix id, rank index] for every rank eligible on this base at this ilvl (alvl <= ilvl), of kind P or S.
static func eligible_affixes(bid: String, ilvl: int, kind: String) -> Array:
	var out := []
	for aid: String in db().affixes:
		var a: Dictionary = db().affixes[aid]
		if a.kind != kind or not affix_fits(aid, bid):
			continue
		var ranks: Array = a.ranks
		for i in ranks.size():
			if int(ranks[i][0]) <= ilvl:
				out.append([aid, i])
	return out

static func _roll_affix(entry: Array, rng: RandomNumberGenerator) -> Dictionary:
	var a: Dictionary = db().affixes[entry[0]]
	var r: Array = a.ranks[entry[1]]
	if a.get("fixed_range", false):
		return {"id": entry[0], "rank": entry[1], "value": int(r[1]), "value2": int(r[2])}
	return {"id": entry[0], "rank": entry[1], "value": rng.randi_range(int(r[1]), int(r[2]))}

## Magic: 1 prefix and/or 1 suffix (25% both, 25% prefix only, 50% suffix only); Rare: 3-6 affixes, at most 3
## of each kind. All eligible ranks have equal weight; never two from one group (one affix id = one group).
static func roll_affixes(it: Item, rng: RandomNumberGenerator) -> void:
	it.affixes = []
	var q: Dictionary = db().quality
	if it.quality == "magic":
		var r := rng.randf()
		var ma: Dictionary = q.magic_affixes
		var want_p := r < float(ma.both) + float(ma.prefix)
		var want_s := r < float(ma.both) or r >= float(ma.both) + float(ma.prefix)
		var pre := eligible_affixes(it.id, it.ilvl, "P")
		var suf := eligible_affixes(it.id, it.ilvl, "S")
		if want_p and pre.is_empty():
			want_p = false
			want_s = true
		if want_s and suf.is_empty():
			want_s = false
			want_p = not pre.is_empty()
		if want_p:
			it.affixes.append(_roll_affix(pre[rng.randi_range(0, pre.size() - 1)], rng))
		if want_s:
			it.affixes.append(_roll_affix(suf[rng.randi_range(0, suf.size() - 1)], rng))
	elif it.quality == "rare":
		var n := rare_count(rng)
		var pool := eligible_affixes(it.id, it.ilvl, "P") + eligible_affixes(it.id, it.ilvl, "S")
		var kinds := {"P": 0, "S": 0}
		while it.affixes.size() < n and pool.size() > 0:
			var e: Array = pool[rng.randi_range(0, pool.size() - 1)]
			var k: String = db().affixes[e[0]].kind
			it.affixes.append(_roll_affix(e, rng))
			kinds[k] = int(kinds[k]) + 1
			pool = pool.filter(func(x: Array) -> bool:
				return x[0] != e[0] and not (int(kinds[db().affixes[x[0]].kind]) >= 3))
		it.rare_name = [rng.randi_range(0, 63), rng.randi_range(0, 63)]

static func rare_count(rng: RandomNumberGenerator) -> int:
	var r := rng.randf()
	for pair: Array in db().quality.rare_counts:
		r -= float(pair[1])
		if r < 0.0:
			return int(pair[0])
	return 3

## The most sockets this base can roll: the lowest of the base max, the quality max (Magic 4, Rare 2) and the
## ilvl cap (1-6: 2, 7-12: 3, 13-29: 4, 30+: no cap).
static func socket_cap(bid: String, quality: String, ilvl: int) -> int:
	var q: Dictionary = db().quality
	var cap := int(db().bases[bid].max_sockets)
	if q.socket_quality_cap.has(quality):
		cap = mini(cap, int(q.socket_quality_cap[quality]))
	for pair: Array in q.socket_ilvl_caps:
		if ilvl <= int(pair[0]):
			cap = mini(cap, int(pair[1]))
			break
	return cap

## Sockets: Plain and Fine 25%, Magic 10%, Rare 5%; Worn and Unique never. The count is even from 1 to the cap.
static func roll_sockets(it: Item, rng: RandomNumberGenerator) -> void:
	it.sockets = 0
	var chance := float(db().quality.socket_chance.get(it.quality, 0.0))
	var cap := socket_cap(it.id, it.quality, it.ilvl)
	if cap <= 0 or chance <= 0.0:
		return
	if rng.randf() < chance:
		it.sockets = rng.randi_range(1, cap)

## A fixed-stat unique.
static func make_unique(unique_id: String, ilvl := -1) -> Item:
	var u: Dictionary = db().uniques[unique_id]
	var it := Item.make_equip(str(u.base), "unique", maxi(int(u.level), ilvl))
	it.unique_id = unique_id
	return it

## A set piece (fixed stats, as a unique).
static func make_set_item(set_item_id: String, ilvl := -1) -> Item:
	var si: Dictionary = db().set_items[set_item_id]
	var it := Item.make_equip(str(si.base), "set", maxi(int(si.level), ilvl))
	it.set_id = set_item_id
	return it

## Steps 5-7 for a known base: quality, failures, then affixes and sockets.
static func make_item(bid: String, raw_quality: String, ilvl: int, rng: RandomNumberGenerator) -> Item:
	var q := resolve_quality(raw_quality, bid, ilvl)
	if q == "unique":
		var us := uniques_for(bid, ilvl)
		return make_unique(us[rng.randi_range(0, us.size() - 1)], ilvl)
	if q == "set":
		var ss := set_items_for(bid, ilvl)
		return make_set_item(ss[rng.randi_range(0, ss.size() - 1)], ilvl)
	var it := Item.make_equip(bid, q, ilvl)
	if q == "fine":
		var fr: Array = db().quality.fine_range
		it.fine = rng.randi_range(int(fr[0]), int(fr[1]))
	roll_affixes(it, rng)
	roll_sockets(it, rng)
	return it

## Steps 2-7 for one equipment pick.
static func roll_equipment(ilvl: int, mf: float, source: String, rng: RandomNumberGenerator, frozen_chance := 0.0) -> Item:
	var t := pick_type(ilvl, rng)
	if t == "":
		return null
	if roll_frozen(frozen_chance, rng):
		return make_frozen(t, ilvl, mf, source)
	var bid := pick_base(t, ilvl, rng)
	return make_item(bid, roll_quality(mf, source, rng), ilvl, rng)

## Thawing a Frozen item (§6 Frozen rule 4-5): base, quality, affixes and sockets roll from the stored values; a
## Plain result becomes Fine with a 50% socket chance in the top half of its range. The Hearth-Pot's Thaw recipe
## (HearthPot.stoke) calls this; it never rolls Frozen again.
static func thaw(fz: Item, rng: RandomNumberGenerator) -> Item:
	var f := fz.frozen
	var ilvl := int(f.get("ilvl", fz.ilvl))
	var bid := pick_base(str(f.get("type", fz.id)), ilvl, rng)
	if bid == "":
		return null
	var raw := roll_quality(float(f.get("mf", 0.0)), str(f.get("source", "normal")), rng)
	var it := make_item(bid, raw, ilvl, rng)
	# Frozen whites (rule 5): Plain and Fine results alike come out Fine, with the white socket rule (M4d: a Fine roll
	# keeps its enhancement but takes this socket rule too, so at ilvl 13+ a thawed white is never 1-2 sockets).
	if (it.quality == "plain" or it.quality == "fine") and not db().bases[bid].get("no_fine", false):
		if it.quality == "plain":
			it.quality = "fine"
			var fr: Array = db().quality.fine_range
			it.fine = rng.randi_range(int(fr[0]), int(fr[1]))
		it.sockets = 0
		var cap := socket_cap(bid, "fine", ilvl)
		if cap > 0 and rng.randf() < 0.5:
			it.sockets = rng.randi_range(maxi(1, int(ceil((cap + 1) / 2.0))), cap)
	return it

# --- Cinders, gems, potions ---------------------------------------------------------------------

## A Cinder by the ladder's weights; Cinder n only at ilvl >= its required level - 2. Null if none can drop.
static func roll_cinder(ilvl: int, rng: RandomNumberGenerator) -> Item:
	var opts := cinder_weights(ilvl)
	var total := 0.0
	for e: Array in opts:
		total += float(e[1])
	if total <= 0.0:
		return null
	var r := rng.randf() * total
	for e: Array in opts:
		r -= float(e[1])
		if r < 0.0:
			return Item.make("cinder", e[0])
	return Item.make("cinder", opts[opts.size() - 1][0])

static func cinder_weights(ilvl: int) -> Array:
	var out := []
	for cid: String in db().cinder_order:
		var c: Dictionary = db().cinders[cid]
		if c.get("drops", false) and ilvl >= int(c.req) - 2:
			out.append([cid, float(c.weight)])
	return out

## A gem: the type evenly; Rough from ilvl 1, Cut from 12 (30%), Bright from 30 (15%).
static func roll_gem(ilvl: int, rng: RandomNumberGenerator) -> Item:
	var g: Dictionary = db().gems
	var types: Array = g.types.keys()
	var t: String = types[rng.randi_range(0, types.size() - 1)]
	var grade := 0
	var r := rng.randf()
	if ilvl >= int(g.grade_ilvl[2]) and r < float(g.grade_share[2]):
		grade = 2
	elif ilvl >= int(g.grade_ilvl[1]) and r < float(g.grade_share[2]) + float(g.grade_share[1]):
		grade = 1
	return Item.make("gem", "%s_%s" % [t, g.grades[grade]])

## A potion: Small at ilvl 1-11 (Medium and Large are later); 3% Plain Fireside, 0.5% Full; else Blood or
## Warmth evenly (the plan does not split them; our test value).
static func roll_potion(_ilvl: int, rng: RandomNumberGenerator) -> Item:
	var p: Dictionary = db().potions
	var r := rng.randf()
	if r < float(p.fireside_full):
		return Item.make("potion", "fireside_full")
	if r < float(p.fireside_full) + float(p.fireside_plain):
		return Item.make("potion", "fireside_plain")
	return Item.make("potion", "blood_small" if rng.randf() < float(p.blood_share) else "warmth_small")
