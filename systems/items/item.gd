class_name Item
extends RefCounted
## One item (GAME_PLAN.md §6): equipment, a Cinder, a gem, Tinder, a potion or a Frozen block. Pure data
## plus the numbers it gives; saved as a plain dictionary (to_dict / from_dict). Shown names come from
## strings/items_en.json. Rolling items is systems/items/loot.gd; the Forging rule is systems/items/forging.gd.

const KINDS := ["equip", "cinder", "gem", "tinder", "potion", "frozen"]
## Quality colours (§6; Diablo II's convention, ART_DIRECTION: rarity colour is the only saturated hue in
## the UI). "material" is for Cinders, gems and Tinder; "forging" pale red.
const COLOURS := {
	"worn": Color(0.42, 0.42, 0.42), "plain": Color(0.92, 0.92, 0.9), "fine": Color(0.92, 0.92, 0.9),
	"socketed": Color(0.62, 0.62, 0.64), "magic": Color(0.42, 0.52, 1.0), "rare": Color(1.0, 0.95, 0.35),
	"set": Color(0.2, 0.9, 0.25), "unique": Color(0.80, 0.68, 0.42), "forging": Color(1.0, 0.62, 0.58),
	"smithed": Color(1.0, 0.6, 0.2), "material": Color(0.93, 0.72, 0.5), "gold": Color(0.95, 0.85, 0.55),
	"frozen": Color(0.6, 0.8, 1.0), "potion": Color(0.85, 0.82, 0.78),
}

var uid := 0
var kind := "equip"
var id := ""                 ## base id (equip), Cinder id, gem id ("amber_rough"), "tinder", potion id, or (frozen) the item type
var quality := "plain"       ## worn, plain, fine, magic, rare, set, unique (equipment only)
var ilvl := 1
var fine := 0                ## Fine: +% enhanced damage or defence
var affixes: Array = []      ## [{"id": affix id, "rank": index into its ranks, "value": int, "value2": int (fixed ranges)}]
var sockets := 0
var socketed: Array[Item] = []   ## in the order they went in
var forging := ""            ## Forging id once formed
var forging_roll := {}       ## stat -> value rolled when the Forging formed
var unique_id := ""
var set_id := ""             ## C1: a set piece's id (items.json "set_items"), quality "set"
var rare_name: Array = []    ## [index into rare_a, index into rare_b]
var count := 1               ## stack size (Tinder)
var frozen := {}             ## Frozen: {"type", "ilvl", "mf", "source"} (the stored values, §6)

static func items_db() -> Dictionary:
	return GameData.items()

func base() -> Dictionary:
	return items_db().bases.get(id, {}) if kind == "equip" else {}

func type() -> String:
	if kind == "frozen":
		return id
	return str(base().get("type", ""))

func tags() -> Array:
	return base().get("tags", [])

func is_equipment() -> bool:
	return kind == "equip"

## Grid size in cells (§3 table).
func size() -> Vector2i:
	if kind == "equip":
		var s: Array = base().get("size", [1, 1])
		return Vector2i(int(s[0]), int(s[1]))
	if kind == "frozen":
		for b: Dictionary in items_db().bases.values():
			if b.type == id:
				return Vector2i(int(b.size[0]), int(b.size[1]))
	return Vector2i.ONE

func stack_max() -> int:
	return int(items_db().tinder.stack) if kind == "tinder" else 1

## "weapon", "armour" (helm, body) or "offhand" (shield, vessel): which column of a Cinder or gem applies.
func socket_context() -> String:
	var t := tags()
	if t.has("weapon"):
		return "weapon"
	if t.has("offhand"):
		return "offhand"
	if t.has("armour"):
		return "armour"
	return ""

func cinder() -> Dictionary:
	return items_db().cinders.get(id, {}) if kind == "cinder" else {}

func gem_type() -> String:
	return id.get_slice("_", 0) if kind == "gem" else ""

func gem_grade() -> int:
	return (items_db().gems.grades as Array).find(id.get_slice("_", 1)) if kind == "gem" else -1

func is_socketable() -> bool:
	return kind == "cinder" or kind == "gem"

func empty_sockets() -> int:
	return sockets - socketed.size()

# --- Names --------------------------------------------------------------------------------------

## The colour id the label and the frame use.
func colour_id() -> String:
	match kind:
		"cinder", "gem", "tinder": return "material"
		"potion": return "potion"
		"frozen": return "frozen"
	if forging != "":
		return "forging"
	if (quality == "plain" or quality == "fine") and sockets > 0:
		return "socketed"
	return quality

func colour() -> Color:
	return COLOURS.get(colour_id(), Color.WHITE)

func base_name() -> String:
	return GameData.text("base_" + id)

## The name shown on the label and the first tooltip line.
func display_name() -> String:
	match kind:
		"cinder": return "%s %s" % [GameData.text("cinder_" + id), GameData.text("cinder_suffix")]
		"gem": return "%s %s" % [GameData.text("grade_" + id.get_slice("_", 1)), GameData.text("gem_" + id.get_slice("_", 0))]
		"tinder": return GameData.text("item_tinder") + (" (%d)" % count if count > 1 else "")
		"potion": return GameData.text("potion_" + id)
		"frozen": return GameData.text("item_frozen") % GameData.text("type_" + id)
	if forging != "":
		return GameData.text("forging_" + forging)
	match quality:
		"unique": return GameData.text("unique_" + unique_id)
		"set": return GameData.text("setitem_" + set_id) if set_id != "" else base_name()
		"rare":
			var a := GameData.text_list("rare_a")
			var b := GameData.text_list("rare_b")
			if rare_name.size() == 2 and a.size() > 0 and b.size() > 0:
				return "%s %s" % [a[int(rare_name[0]) % a.size()], b[int(rare_name[1]) % b.size()]]
			return base_name()
		"magic":
			var pre := ""
			var suf := ""
			for af: Dictionary in affixes:
				var d: Dictionary = items_db().affixes[af.id]
				if d.kind == "P":
					pre = GameData.text("affix_" + af.id) + " "
				else:
					suf = " " + GameData.text("affix_" + af.id)
			return pre + base_name() + suf
		"fine": return "%s %s" % [GameData.text("quality_fine"), base_name()]
		"worn": return "%s %s" % [GameData.text("quality_worn"), base_name()]
	return base_name()

## Rare, unique and Forging items show the base on a second line.
func second_line() -> String:
	if kind == "equip" and (quality == "rare" or quality == "unique" or quality == "set" or forging != ""):
		return base_name()
	return ""

# --- Numbers ------------------------------------------------------------------------------------

func _worn_mult() -> float:
	return float(items_db().quality.worn_share) if quality == "worn" else 1.0

func affix_value(stat: String) -> int:
	var v := 0
	for af: Dictionary in affixes:
		if items_db().affixes[af.id].stat == stat:
			v += int(af.value)
	return v

## Weapon damage range after Worn (not counting enhanced %, which the attack formula applies).
func weapon_damage() -> Vector2:
	var d: Array = base().get("damage", [])
	if d.is_empty():
		return Vector2.ZERO
	return Vector2(float(d[0]), float(d[1])) * _worn_mult()

## Enhanced weapon damage % (Fine and Keen; §4.2's first attack bracket).
func enhanced_damage() -> int:
	if not base().has("damage"):
		return 0
	return fine + affix_value("enhanced_damage")

## The item's own Defence: base × Worn × (1 + Fine % + Stout %).
func defence_value() -> int:
	var d := float(base().get("defence", 0))
	if d <= 0.0:
		return 0
	return int(floor(d * _worn_mult() * (1.0 + (fine + affix_value("defence_local")) / 100.0)))

func block() -> int:
	return int(base().get("block", 0))

## What a socketed Cinder or gem gives in a host of `context`.
func socket_mods(context: String) -> Dictionary:
	var out := {}
	if kind == "cinder":
		var c := cinder()
		var col: Dictionary = c.get(context, {})
		for k: String in col:
			out[k] = float(col[k])
	elif kind == "gem":
		var t: Dictionary = items_db().gems.types.get(gem_type(), {})
		var row: Array = t.get(context, [])
		if row.size() == 4:
			out[str(row[0])] = float(row[1 + gem_grade()])
	return out

## Everything this equipped item adds to the hero, as stat -> value (its Defence counted as "defence";
## local stats — weapon damage, enhanced %, Stout — are folded into weapon_damage / defence_value).
func mods() -> Dictionary:
	var out := {}
	if kind != "equip":
		return out
	var b := base()
	var add := func(k: String, v: float) -> void:
		out[k] = float(out.get(k, 0.0)) + v
	var worn := _worn_mult()
	var imp: Dictionary = b.get("implicit", {})
	for k: String in imp:
		add.call(k, float(imp[k]) * (worn if k == "warmth" else 1.0))
	var dv := defence_value()
	if dv > 0:
		add.call("defence", float(dv))
	if block() > 0:
		add.call("block", float(block()))
	for af: Dictionary in affixes:
		var d: Dictionary = items_db().affixes[af.id]
		var stat: String = d.stat
		if stat == "defence_local" or stat == "enhanced_damage":
			continue
		if stat == "adds_fire":
			add.call("adds_fire_min", float(af.value))
			add.call("adds_fire_max", float(af.get("value2", af.value)))
			continue
		add.call(stat, float(af.value))
	var ctx := socket_context()
	for s in socketed:
		var sm := s.socket_mods(ctx)
		for k: String in sm:
			add.call(k, sm[k])
	if forging != "":
		var f: Dictionary = items_db().forgings[forging]
		for k: String in forging_roll:
			add.call(k, float(forging_roll[k]))
		for k: String in f.get("fixed", {}):
			add.call(k, float(f.fixed[k]))
	if quality == "unique" and items_db().uniques.has(unique_id):    # a test piece (GearKit "glows") has no entry
		var u: Dictionary = items_db().uniques[unique_id]
		for k: String in u.get("mods", {}):
			add.call(k, float(u.mods[k]))
		if u.has("signature"):
			add.call(str(u.signature), 1.0)
	if quality == "set" and items_db().get("set_items", {}).has(set_id):
		var si: Dictionary = items_db().set_items[set_id]
		for k: String in si.get("mods", {}):
			add.call(k, float(si.mods[k]))
	return out

## C1: the set this piece belongs to ("" for none).
func set_name() -> String:
	if quality != "set" or not items_db().get("set_items", {}).has(set_id):
		return ""
	return str(items_db().set_items[set_id].set)

## C1: the set bonuses for `worn` pieces of set `sid` (the 2-piece bonus at 2 or more, the full one with every piece).
static func set_bonus(sid: String, worn: int) -> Dictionary:
	var sets: Dictionary = items_db().get("sets", {})
	var out := {}
	if not sets.has(sid) or worn < 2:
		return out
	var st: Dictionary = sets[sid]
	var parts: Array = [st.get("bonus_2", {})]
	if worn >= (st.pieces as Array).size():
		parts.append(st.get("bonus_full", {}))
	for b: Dictionary in parts:
		for k: String in b:
			out[k] = float(out.get(k, 0.0)) + float(b[k])
	return out

## Required level: the base's level, any socketed Cinder's, any Forging's.
func req_level() -> int:
	var r := 1
	if kind == "equip":
		r = int(base().get("level", 1))
		for s in socketed:
			if s.kind == "cinder":
				r = maxi(r, int(s.cinder().req))
		if forging != "":
			r = maxi(r, int(items_db().forgings[forging].req))
	elif kind == "cinder":
		r = int(cinder().req)
	return r

## What a draught does, from Tuning (the numbers Player.drink_kind uses): {"life", "warmth"} as points restored
## over "seconds" (Blood, Warmth), or {"share"} of max Life and max Warmth restored at once (Fireside).
## `effect_pct` is the hero's "+% potion effect" (of the Brewer), which scales every number as drinking does.
func potion_effect(effect_pct := 0) -> Dictionary:
	var pe := 1.0 + effect_pct / 100.0
	match CharacterState.potion_kind(id):
		"blood": return {"life": Tuning.small_blood * pe, "warmth": 0.0, "seconds": Tuning.potion_time}
		"warmth": return {"life": 0.0, "warmth": Tuning.small_warmth * pe, "seconds": Tuning.potion_time}
		"fireside_plain": return {"share": minf(1.0, Tuning.fireside_plain * pe)}   # drinking caps at max too
		"fireside_full": return {"share": minf(1.0, Tuning.fireside_full * pe)}
	return {}

## A draught's tooltip lines: what it restores and how fast, how it stacks with another, where it goes in the belt,
## and (with `effect_pct` from the hero's gear) the bonus it already counts.
func potion_lines(effect_pct := 0) -> Array[String]:
	var lines: Array[String] = []
	var e := potion_effect(effect_pct)
	if e.is_empty():
		return lines
	var secs := _num(float(e.get("seconds", 0.0)))
	if e.has("share"):
		lines.append(GameData.text("tip_potion_fireside") % _num(float(e.share) * 100.0))
	elif float(e.life) > 0.0:
		lines.append(GameData.text("tip_potion_life") % [_num(float(e.life)), secs])
		lines.append(GameData.text("tip_potion_pool"))
	else:
		lines.append(GameData.text("tip_potion_warmth") % [_num(float(e.warmth)), secs])
		lines.append(GameData.text("tip_potion_pool"))
	if effect_pct != 0:
		lines.append(GameData.text("tip_potion_bonus") % effect_pct)
	if id == "fireside_plain":
		lines.append(GameData.text("tip_potion_full_is") % _num(Tuning.fireside_full * 100.0))
	var k := CharacterState.potion_kind(id)
	lines.append(GameData.text("tip_potion_belt_any") if CharacterState.FIRESIDE.has(k) else GameData.text("tip_potion_belt_" + k))
	lines.append(GameData.text("tip_potion"))
	return lines

## A number for shown text: whole numbers without decimals, else one decimal.
static func _num(v: float) -> String:
	return str(int(round(v))) if is_equal_approx(v, round(v)) else "%.1f" % v

## Tooltip lines (shown text, built from the mod strings). `potion_effect_pct`: the hero's "+% potion effect", which
## a draught's lines count in.
func describe(potion_effect_pct := 0) -> Array[String]:
	var lines: Array[String] = []
	lines.append(display_name())
	var sl := second_line()
	if sl != "":
		lines.append(sl)
	match kind:
		"cinder":
			if id == "glede" or id == "smoor":
				lines.append(GameData.text("tip_cinder_" + id))
			lines.append(GameData.text("tip_cinder_req") % req_level())
			lines.append(GameData.text("tip_cinder"))
			for ctx: String in ["weapon", "armour", "offhand"]:
				lines.append(GameData.text("tip_" + ctx) % ", ".join(_mod_lines(socket_mods(ctx))))
			return lines
		"gem":
			for ctx: String in ["weapon", "armour", "offhand"]:
				lines.append(GameData.text("tip_" + ctx) % ", ".join(_mod_lines(socket_mods(ctx))))
			return lines
		"tinder":
			lines.append(GameData.text("tip_tinder") % stack_max())
			return lines
		"potion":
			lines.append_array(potion_lines(potion_effect_pct))
			return lines
		"frozen":
			lines.append(GameData.text("tip_frozen"))
			return lines
	var b := base()
	var wd := weapon_damage()
	if wd != Vector2.ZERO:
		var e := 1.0 + enhanced_damage() / 100.0
		lines.append(GameData.text("tip_damage") % [int(round(wd.x * e)), int(round(wd.y * e))])
	if defence_value() > 0:
		lines.append(GameData.text("tip_defence") % defence_value())
	if block() > 0:
		lines.append(GameData.text("tip_block") % block())
	if b.has("rows"):
		lines.append(GameData.text("tip_rows") % int(b.rows))
	if b.get("two_handed", false):
		lines.append(GameData.text("tip_two_hands"))
	if fine > 0:
		lines.append((GameData.text("mod_enhanced_damage") if b.has("damage") else GameData.text("mod_defence_local")) % fine)
	var m := mods()
	for k: String in ["defence", "block"]:   # the base's own Defence and block have their lines above; show only the rest
		m[k] = float(m.get(k, 0.0)) - float(defence_value() if k == "defence" else block())
		if float(m[k]) <= 0.0:
			m.erase(k)
	for af: Dictionary in affixes:
		var st: String = items_db().affixes[af.id].stat
		if st == "defence_local" or st == "enhanced_damage":
			lines.append(GameData.text("mod_" + st) % int(af.value))
	lines.append_array(_mod_lines(m))
	if sockets > 0:
		lines.append(GameData.text("tip_sockets") % [sockets, empty_sockets()])
		for s in socketed:
			lines.append("  " + s.display_name())
	var sn := set_name()
	if sn != "":
		var st: Dictionary = items_db().sets[sn]
		lines.append(GameData.text("tip_set") % GameData.text("set_" + sn))
		var two := _mod_lines(st.get("bonus_2", {}))
		if not two.is_empty():
			lines.append(GameData.text("tip_set_2") % ", ".join(two))
		var full := _mod_lines(st.get("bonus_full", {}))
		if not full.is_empty():
			lines.append(GameData.text("tip_set_full") % [(st.pieces as Array).size(), ", ".join(full)])
	lines.append(GameData.text("tip_req") % req_level())
	lines.append(GameData.text("tip_ilvl") % ilvl)
	return lines

static func _mod_lines(m: Dictionary) -> Array[String]:
	var out: Array[String] = []
	if m.has("adds_fire_min"):
		out.append(GameData.text("mod_adds_fire") % [int(m.adds_fire_min), int(m.adds_fire_max)])
	if m.has("adds_physical_min"):
		out.append(GameData.text("mod_adds_physical") % [int(m.adds_physical_min), int(m.adds_physical_max)])
	for k: String in m:
		if k.begins_with("adds_fire"):
			continue
		var key := "mod_" + k
		if not GameData.has_text(key):
			continue
		var t := GameData.text(key)
		var v := int(round(float(m[k])))
		if v < 0 and t.begins_with("+"):
			t = t.substr(1)                   # "-10% all resistances", not "+-10%"
		out.append(t % v if t.contains("%d") else t)
	return out

# --- Saving -------------------------------------------------------------------------------------

func to_dict() -> Dictionary:
	var d := {"uid": uid, "kind": kind, "id": id}
	if kind == "equip":
		d.merge({"quality": quality, "ilvl": ilvl, "fine": fine, "affixes": affixes.duplicate(true), "sockets": sockets,
				"socketed": socketed.map(func(s: Item) -> Dictionary: return s.to_dict())})
		if forging != "":
			d["forging"] = forging
			d["forging_roll"] = forging_roll.duplicate()
		if unique_id != "":
			d["unique"] = unique_id
		if set_id != "":
			d["set"] = set_id
		if not rare_name.is_empty():
			d["rare_name"] = rare_name.duplicate()
	elif kind == "frozen":
		d["frozen"] = frozen.duplicate()
		d["ilvl"] = ilvl
	elif kind == "tinder":
		d["count"] = count
	return d

## Rebuilds an item; null if the dictionary names nothing this build knows.
static func from_dict(d: Dictionary) -> Item:
	var it := Item.new()
	it.uid = int(d.get("uid", 0))
	it.kind = str(d.get("kind", ""))
	it.id = str(d.get("id", ""))
	if not KINDS.has(it.kind):
		return null
	var db := items_db()
	match it.kind:
		"equip":
			if not db.bases.has(it.id):
				return null
			it.quality = str(d.get("quality", "plain"))
			it.ilvl = int(d.get("ilvl", 1))
			it.fine = int(d.get("fine", 0))
			it.affixes = []
			for af: Variant in d.get("affixes", []):
				if af is Dictionary and db.affixes.has(str(af.get("id", ""))):
					var a := {"id": str(af.id), "rank": int(af.get("rank", 0)), "value": int(af.get("value", 0))}
					if af.has("value2"):
						a["value2"] = int(af.value2)
					it.affixes.append(a)
			it.sockets = clampi(int(d.get("sockets", 0)), 0, int(it.base().max_sockets))
			for s: Variant in d.get("socketed", []):
				if s is Dictionary and it.socketed.size() < it.sockets:
					var si := Item.from_dict(s)
					if si and si.is_socketable():
						it.socketed.append(si)
			it.forging = str(d.get("forging", ""))
			if it.forging != "" and not db.forgings.has(it.forging):
				it.forging = ""
			it.forging_roll = {}
			var fr: Dictionary = d.get("forging_roll", {})
			for k: String in fr:
				it.forging_roll[k] = int(fr[k])
			it.unique_id = str(d.get("unique", ""))
			it.set_id = str(d.get("set", ""))
			if it.set_id != "" and not db.get("set_items", {}).has(it.set_id):
				it.set_id = ""
			it.rare_name = (d.get("rare_name", []) as Array).map(func(v: Variant) -> int: return int(v))
		"cinder":
			if not db.cinders.has(it.id) or it.id.begins_with("_"):
				return null
		"gem":
			if not db.gems.types.has(it.gem_type()) or it.gem_grade() < 0:
				return null
		"tinder":
			it.count = clampi(int(d.get("count", 1)), 1, it.stack_max())
		"frozen":
			# The stored roll (§6 Frozen rule 3), typed again (JSON keeps numbers as floats); a type this build has
			# no base for names nothing.
			var f: Dictionary = d.get("frozen", {}) if d.get("frozen") is Dictionary else {}
			var t := str(f.get("type", it.id))
			if not db.bases.values().any(func(b: Dictionary) -> bool: return str(b.type) == t):
				return null
			it.id = t
			it.ilvl = int(f.get("ilvl", d.get("ilvl", 1)))
			it.frozen = {"type": t, "ilvl": it.ilvl, "mf": float(f.get("mf", 0.0)), "source": str(f.get("source", "normal"))}
	return it

func duplicate_item() -> Item:
	return Item.from_dict(to_dict())

# --- Makers -------------------------------------------------------------------------------------

static func make_equip(base_id: String, q := "plain", item_level := 1, socket_count := 0) -> Item:
	var it := Item.new()
	it.kind = "equip"
	it.id = base_id
	it.quality = q
	it.ilvl = item_level
	it.sockets = socket_count
	return it

static func make(kind_id: String, item_id: String, n := 1) -> Item:
	var it := Item.new()
	it.kind = kind_id
	it.id = item_id
	it.count = n
	return it
