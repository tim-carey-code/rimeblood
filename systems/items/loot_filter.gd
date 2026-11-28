class_name LootFilter
extends RefCounted
## The loot filter (GAME_PLAN.md §6, from M1b): presets Show all, Default, Strict, Very strict, each a list of
## rules in data/items/filters.json; the first rule that matches decides whether a drop shows and with which
## colour, beam and sound. Default hides Worn items, and after level 10 Plain items that are unsocketed, not
## Fine and below your current tier; it always shows socketed or Fine whites, Frozen items, Cinders, Tinder
## and Rare or better. The rule editor is M4.

const TIER_LEVELS := [22, 45]   ## the hero's tier: Homespun below 22, Raider below 45, then Rimeforged

static func presets() -> Array:
	return GameData.filters().order

static func hero_tier(hero_level: int) -> int:
	var t := 0
	for lv: int in TIER_LEVELS:
		if hero_level >= lv:
			t += 1
	return t

## The facts a rule can match, for an item (or gold: item null, gold > 0).
static func facts(it: Item, hero_level: int, gold := 0) -> Dictionary:
	if it == null:
		return {"kind": "gold", "quality": "", "sockets": 0, "socketed": false, "below_tier": false, "hero_level": hero_level, "ilvl": 0}
	var f := {"kind": it.kind, "quality": it.quality if it.kind == "equip" else "", "sockets": it.sockets,
		"socketed": it.sockets > 0, "hero_level": hero_level, "ilvl": it.ilvl, "type": it.type(),
		"below_tier": it.kind == "equip" and int(it.base().get("tier", 0)) < hero_tier(hero_level),
		"cinder_rank": int(it.cinder().get("rank", 0)), "gem_grade": it.id.get_slice("_", 1) if it.kind == "gem" else ""}
	return f

static func matches(m: Dictionary, f: Dictionary) -> bool:
	for k: String in m:
		var want: Variant = m[k]
		match k:
			"kind", "quality", "type", "gem_grade":
				if not (want as Array).has(f.get(k, "")):
					return false
			"socketed", "below_tier":
				if bool(f.get(k, false)) != bool(want):
					return false
			"sockets_min":
				if int(f.get("sockets", 0)) < int(want):
					return false
			"hero_level_min":
				if int(f.get("hero_level", 1)) < int(want):
					return false
			"ilvl_min":
				if int(f.get("ilvl", 0)) < int(want):
					return false
			"cinder_rank_min":
				if int(f.get("cinder_rank", 0)) < int(want):
					return false
	return true

## What the filter does with a drop: {"show", "colour" (Color), "beam" (colour id or ""), "sound" (id or ""),
## "rule" (index)}.
static func decide(preset: String, it: Item, hero_level: int, gold := 0) -> Dictionary:
	var rules: Array = GameData.filters().presets.get(preset, GameData.filters().presets["default"])
	var f := facts(it, hero_level, gold)
	for i in rules.size():
		var r: Dictionary = rules[i]
		if matches(r.get("match", {}), f):
			var col: Color = Item.COLOURS.gold if it == null else it.colour()
			if r.has("colour"):
				col = Item.COLOURS.get(str(r.colour), col)
			return {"show": bool(r.get("show", true)), "colour": col, "beam": str(r.get("beam", "")),
				"sound": str(r.get("sound", "")), "rule": i}
	return {"show": true, "colour": Color.WHITE, "beam": "", "sound": "", "rule": -1}
