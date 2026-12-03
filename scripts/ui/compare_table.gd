class_name CompareTable
extends RefCounted
## The compare view's numbers (UI_OVERHAUL_SPEC §6): one aligned table of the selected item's lines against what wearing it
## would take off (the slot's item, and for a two-handed staff the off-hand too: D4), then four totals the sheet already
## computes as plain sums (D3): Life, Warmth, Defence and the gear multiplier of the class's main damage type. Item-local
## sums only, no DPS prediction. Pure functions of the items and the hero's state, so tests can check them.
##
## A row: {key, label, old (text or ""), new (text or ""), change ("up", "down", "same", "new", "lost", "changed"),
## delta (text)}. Rows come in §6.2's fixed order: damage or Defence first, then implicit, affixes, Forging, unique, each
## socket, and last the off-hand lines a two-handed weapon would remove.

const GROUPS := ["base", "imp", "aff", "forg", "uniq", "sock", "off"]

## An item's lines: [{key, group, label, value (float, or NAN for text), text}].
static func item_lines(it: Item, prefix := "") -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	if it == null:
		return out
	var grp := func(g: String) -> String: return "off" if prefix != "" else g
	var add := func(g: String, key: String, label: String, v: float, text: String) -> void:
		out.append({"key": prefix + key, "group": grp.call(g), "label": (GameData.text("cmp_off_prefix") % label) if prefix != "" else label, "value": v, "text": text})
	var wd := it.weapon_damage()
	if wd != Vector2.ZERO:
		var e := 1.0 + it.enhanced_damage() / 100.0
		var lo := int(round(wd.x * e))
		var hi := int(round(wd.y * e))
		add.call("base", "damage", GameData.text("cmp_damage"), (lo + hi) * 0.5, "%d–%d" % [lo, hi])
	if it.defence_value() > 0:
		add.call("base", "defence", GameData.text("stat_defence"), float(it.defence_value()), str(it.defence_value()))
	if it.block() > 0:
		add.call("base", "block", stat_label("block"), float(it.block()), "%d%%" % it.block())
	var b := it.base()
	var worn := float(GameData.items().quality.worn_share) if it.quality == "worn" else 1.0
	var imp: Dictionary = b.get("implicit", {})
	for k: String in imp:
		var v := float(imp[k]) * (worn if k == "warmth" else 1.0)
		add.call("imp", "imp:" + k, stat_label(k) + GameData.text("cmp_implicit"), v, fmt(k, v))
	for af: Dictionary in it.affixes:
		var d: Dictionary = GameData.items().affixes[af.id]
		var stat: String = d.stat
		if stat == "adds_fire":
			add.call("aff", "aff:adds_fire", stat_label("adds_fire"), float(af.value) + float(af.get("value2", af.value)), "%d–%d" % [int(af.value), int(af.get("value2", af.value))])
		else:
			add.call("aff", "aff:" + stat, stat_label(stat), float(af.value), fmt(stat, float(af.value)))
	if it.forging != "":
		var f: Dictionary = GameData.items().forgings[it.forging]
		var fm := it.forging_roll.duplicate()
		for k: String in f.get("fixed", {}):
			fm[k] = float(fm.get(k, 0.0)) + float(f.fixed[k])
		for k: String in fm:
			add.call("forg", "forg:" + k, GameData.text("cmp_forging") % stat_label(k), float(fm[k]), fmt(k, float(fm[k])))
	if it.quality == "unique" and GameData.items().uniques.has(it.unique_id):
		var u: Dictionary = GameData.items().uniques[it.unique_id]
		for k: String in u.get("mods", {}):
			add.call("uniq", "uniq:" + k, stat_label(k), float(u.mods[k]), fmt(k, float(u.mods[k])))
		if u.has("signature"):
			add.call("uniq", "uniq:" + str(u.signature), stat_label(str(u.signature)), 1.0, GameData.text("cmp_yes"))
	if it.quality == "set" and GameData.items().get("set_items", {}).has(it.set_id):
		var si: Dictionary = GameData.items().set_items[it.set_id]   # C1: a set piece's own stats
		for k: String in si.get("mods", {}):
			add.call("uniq", "uniq:" + k, stat_label(k), float(si.mods[k]), fmt(k, float(si.mods[k])))
	var ctx := it.socket_context()
	for i in it.sockets:
		var n := i + 1
		var s: Item = it.socketed[i] if i < it.socketed.size() else null
		var name := GameData.text("card_socket_empty")
		if s:
			name = GameData.text("cinder_" + s.id) if s.kind == "cinder" else s.display_name()
		add.call("sock", "sock%d" % n, GameData.text("cmp_socket") % n, NAN, name)
		if s:
			var sm := s.socket_mods(ctx)
			for k: String in sm:
				add.call("sock", "sock%d:%s" % [n, k], "  " + stat_label(k), float(sm[k]), fmt(k, float(sm[k])))
	return out

## The table: `candidate` against `removed` (the first is the compared slot's item; any second one is the off-hand a
## two-handed weapon takes off, or the two-handed weapon an off-hand would take off).
static func rows(candidate: Item, removed: Array) -> Array[Dictionary]:
	var old_lines: Array[Dictionary] = []
	for i in removed.size():
		old_lines.append_array(item_lines(removed[i] as Item, "" if i == 0 else "off:"))
	var new_lines := item_lines(candidate)
	var order: Array[String] = []
	var info := {}
	for l: Dictionary in old_lines + new_lines:
		if not info.has(l.key):
			order.append(l.key)
			info[l.key] = {"group": l.group, "label": l.label}
	var old := {}
	for l: Dictionary in old_lines:
		old[l.key] = l
	var neu := {}
	for l: Dictionary in new_lines:
		neu[l.key] = l
	var idx := {}
	for i in order.size():
		idx[order[i]] = i
	order.sort_custom(func(a: String, b: String) -> bool:
		var ga := GROUPS.find(info[a].group)
		var gb := GROUPS.find(info[b].group)
		# the sockets keep socket order (each socket's header before its stats)
		if ga == gb and info[a].group == "sock":
			return _sock_key(a) < _sock_key(b) or (_sock_key(a) == _sock_key(b) and idx[a] < idx[b])
		return ga < gb if ga != gb else idx[a] < idx[b])
	var out: Array[Dictionary] = []
	for k in order:
		var o: Dictionary = old.get(k, {})
		var n: Dictionary = neu.get(k, {})
		var row := {"key": k, "label": info[k].label, "group": info[k].group, "old": o.get("text", ""), "new": n.get("text", ""), "change": "same", "delta": "="}
		if o.is_empty():
			row.change = "new"
			row.delta = "▲ " + GameData.text("cmp_new")
		elif n.is_empty():
			row.change = "lost"
			row.delta = "▼ " + GameData.text("cmp_lost")
		elif is_nan(float(o.value)) or is_nan(float(n.value)):
			if o.text != n.text:
				row.change = "changed"
				row.delta = GameData.text("cmp_changed")
		else:
			var d := float(n.value) - float(o.value)
			if not is_zero_approx(d):
				row.change = "up" if d > 0.0 else "down"
				var pct := str(n.text).ends_with("%")
				var mag := str(int(round(absf(d)))) if absf(d - round(d)) < 0.05 else ("%.1f" % absf(d))
				row.delta = ("▲ +" if d > 0.0 else "▼ −") + mag + ("%" if pct else "")
		out.append(row)
	return out

static func _sock_key(k: String) -> int:
	return int(k.trim_prefix("sock").get_slice(":", 0))

## The hero's four totals now and with `candidate` worn in place of `removed`: {life: [now, then], warmth, defence,
## gear: [multiplier now, then]} (gear = 1 + "+% damage" + the class's main damage type %, §4.2's bracket).
static func totals(st: CharacterState, candidate: Item, removed: Array) -> Dictionary:
	var now := st.gear_mods()
	var then := now.duplicate()
	for it: Item in removed:
		if it == null:
			continue
		var m := it.mods()
		for k: String in m:
			then[k] = float(then.get(k, 0.0)) - float(m[k])
	var cm := candidate.mods()
	for k: String in cm:
		then[k] = float(then.get(k, 0.0)) + float(cm[k])
	var g := func(m: Dictionary, k: String) -> float: return float(m.get(k, 0.0))
	var dtype := str(GameData.skill("leech_bolt").get("type", "blood"))
	var stat := func(m: Dictionary, k: String) -> int: return int(st.stats.get(k, 0)) + int(float(g.call(m, k)))
	var out := {}
	for m: Dictionary in [now, then]:
		var life: float = Rules.max_life(st.level, stat.call(m, "vitality")) + g.call(m, "life")
		var warmth: float = Rules.max_warmth(st.level, stat.call(m, "spirit")) + g.call(m, "warmth")
		var defence: float = Rules.defence(stat.call(m, "agility")) + g.call(m, "defence")
		var gear: float = 1.0 + (g.call(m, "damage_pct") + g.call(m, dtype + "_damage")) / 100.0
		for pair: Array in [["life", life], ["warmth", warmth], ["defence", defence], ["gear", gear]]:
			if not out.has(pair[0]):
				out[pair[0]] = []
			(out[pair[0]] as Array).append(pair[1])
	out["type"] = dtype
	return out

## A stat's short name for the table, from its mod line ("+%d%% Blood damage" -> "Blood damage").
static func stat_label(k: String) -> String:
	if GameData.has_text("cmp_stat_" + k):
		return GameData.text("cmp_stat_" + k)
	var key := "mod_" + k
	if not GameData.has_text(key):
		return k.replace("_", " ").capitalize()
	var t := GameData.text(key).replace("%d%%", "").replace("%d", "").replace("+", "").replace("  ", " ").strip_edges()
	return t.substr(0, 1).to_upper() + t.substr(1)

## A value as the mod line writes it: "+7%" or "+3".
static func fmt(k: String, v: float) -> String:
	var t := GameData.text("mod_" + k) if GameData.has_text("mod_" + k) else ""
	var n := str(int(round(v))) if absf(v - round(v)) < 0.05 else ("%.1f" % v)
	var sign := "+" if v >= 0.0 else "−"
	n = n.trim_prefix("-")
	return sign + n + ("%" if t.contains("%d%%") else "")
