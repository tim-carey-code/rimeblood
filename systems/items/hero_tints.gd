class_name HeroTints
extends RefCounted
## M3, gear on the character (GAME_PLAN §9 "B + C first"): body, gloves, boots and belt tint the hero's model by the
## worn item's tier and quality. The model (tools/art/build_hero.py) names its material slots coat, gloves, boots
## and belt; only those surfaces change. Pure functions of data/items/tints.json (tested), plus a material cache.

const PATH := "res://data/items/tints.json"
static var _db: Dictionary
static var _cache := {}

static func db() -> Dictionary:
	if _db.is_empty():
		_db = JSON.parse_string(FileAccess.get_file_as_string(PATH))
	return _db

## The model's material slot an equipment slot tints ("" if it tints none).
static func material_slot(equip_slot: String) -> String:
	return str(db().slots.get(equip_slot, ""))

static func tier_count() -> int:
	return (db().tiers as Array).size()

## The albedo for an equipment slot at a tier (clamped to the table) and quality.
static func colour(equip_slot: String, tier: int, quality: String) -> Color:
	var row: Dictionary = db().tiers[clampi(tier, 0, tier_count() - 1)]
	var c := Color(str(row.get(equip_slot, "#808080")))
	var q: Dictionary = db().quality.get(quality, db().quality.plain)
	if q.has("dye"):
		c = c.lerp(Color(str(q.dye)), float(q.mix))
	var h := c.h
	var s := clampf(c.s * float(q.get("sat", 1.0)), 0.0, 1.0)
	var v := clampf(c.v * float(q.get("value", 1.0)), 0.0, 1.0)
	return Color.from_hsv(h, s, v)

## Sets and uniques carry a glow trim: [colour, energy]; others [black, 0].
static func trim(quality: String) -> Array:
	var q: Dictionary = db().quality.get(quality, {})
	if q.has("trim"):
		return [Color(str(q.trim)), float(q.trim_energy)]
	return [Color.BLACK, 0.0]

## A shared material per (slot, tier, quality).
static func material(equip_slot: String, tier: int, quality: String) -> StandardMaterial3D:
	var key := "%s/%d/%s" % [equip_slot, tier, quality]
	if _cache.has(key):
		return _cache[key]
	var row: Dictionary = db().tiers[clampi(tier, 0, tier_count() - 1)]
	var m := StandardMaterial3D.new()
	m.resource_name = "tint_" + key.replace("/", "_")
	m.albedo_color = colour(equip_slot, tier, quality)
	m.metallic = float(row.get("metallic", 0.0))
	m.roughness = float(row.get("roughness", 0.85))
	var t := trim(quality)
	if float(t[1]) > 0.0:
		m.emission_enabled = true
		m.emission = t[0]
		m.emission_energy_multiplier = float(t[1])
		m.rim_enabled = true
		m.rim = 0.6
		m.rim_tint = 0.8
	_cache[key] = m
	return m

## The tint over a textured body (the owner's Meshy hero, 2026-12-02): the model's own material with its texture kept,
## multiplied by the tint relative to the plain first-tier colour (so plain Homespun leaves the texture as it is), with
## the tier's metal. Magic, Rare, Set and Unique add their colour as a faint light that follows the texture (tints.json
## "tex", "tex_glow"): a dark texture shows the dye, and the brighter straps and buckles carry the set or unique trim,
## not the whole surface (owner playtest, 2026-12-02: the flat trim looked radioactive, the dyes hardly showed).
static func textured_material(src: StandardMaterial3D, equip_slot: String, tier: int, quality: String) -> StandardMaterial3D:
	var key := "tex/%d/%s/%d/%s" % [src.get_instance_id(), equip_slot, tier, quality]
	if _cache.has(key):
		return _cache[key]
	var flat := material(equip_slot, tier, quality)
	var m := src.duplicate() as StandardMaterial3D
	m.resource_name = "tint_" + key.replace("/", "_")
	m.albedo_color = src.albedo_color * tint_factor(equip_slot, tier, quality)
	m.metallic = flat.metallic
	m.roughness = flat.roughness
	var g := texture_glow(quality)
	m.emission_enabled = float(g[1]) > 0.0
	if m.emission_enabled:
		m.emission = g[0]
		m.emission_energy_multiplier = float(g[1])
		m.emission_texture = src.albedo_texture
		m.emission_operator = BaseMaterial3D.EMISSION_OP_MULTIPLY
	m.rim_enabled = false
	_cache[key] = m
	return m

## A quality's light over a textured body: [colour, energy] (tints.json "tex", "tex_glow"; none: [black, 0]).
static func texture_glow(quality: String) -> Array:
	var q: Dictionary = db().quality.get(quality, {})
	if q.has("tex"):
		return [Color(str(q.tex)), float(q.get("tex_glow", 0.0))]
	return [Color.BLACK, 0.0]

## The multiplier a tint lays over a texture: the slot's colour over its plain first-tier colour, per channel
## (clamped to 0.25 .. 1.75 so a texture never goes black or blows out).
static func tint_factor(equip_slot: String, tier: int, quality: String) -> Color:
	var c := colour(equip_slot, tier, quality)
	var base := colour(equip_slot, 0, "plain")
	var f := func(a: float, b: float) -> float: return clampf(a / maxf(b, 0.02), 0.25, 1.75)
	return Color(f.call(c.r, base.r), f.call(c.g, base.g), f.call(c.b, base.b))
