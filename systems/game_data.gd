class_name GameData
extends RefCounted
## Loads the JSON tables once: shown names (strings/en.json and strings/items_en.json), the Leechwright's
## skills (data/skills/leechwright.json), items (data/items/items.json) and loot-filter presets
## (data/items/filters.json), and the world (data/world/zones.json, M4a). IDs are snake_case; shown names live only
## in strings/.

const STRINGS_PATHS := ["res://strings/en.json", "res://strings/items_en.json", "res://strings/world_en.json", "res://strings/ui_en.json",
		"res://strings/quests_en.json", "res://strings/talk_en.json", "res://strings/options_en.json"]
const SKILLS_PATH := "res://data/skills/leechwright.json"
const ITEMS_PATH := "res://data/items/items.json"
const FILTERS_PATH := "res://data/items/filters.json"

static var _strings := {}
static var _skills := {}
static var _items := {}
static var _filters := {}

static func _load_json(path: String) -> Dictionary:
	var text := FileAccess.get_file_as_string(path)
	var parsed: Variant = JSON.parse_string(text)
	if parsed is Dictionary:
		return parsed
	push_error("GameData: cannot parse %s" % path)
	return {}

static func _ensure_strings() -> void:
	if _strings.is_empty():
		for p: String in STRINGS_PATHS:
			_strings.merge(_load_json(p), true)

## The shown text for an id; the id itself if it has none (so a missing string is visible, not blank).
static func text(id: String) -> String:
	_ensure_strings()
	return str(_strings.get(id, id))

static func has_text(id: String) -> bool:
	_ensure_strings()
	return _strings.has(id)

## A list of shown words (e.g. the Rare name parts).
static func text_list(id: String) -> Array:
	_ensure_strings()
	var v: Variant = _strings.get(id, [])
	return v if v is Array else []

static func skills() -> Dictionary:
	if _skills.is_empty():
		_skills = _load_json(SKILLS_PATH)
	return _skills

static func skill(id: String) -> Dictionary:
	return skills().get("skills", {}).get(id, {})

static func basic_attack() -> Dictionary:
	return skills().get("basic_attack", {})

static func tabs() -> Array:
	return skills().get("tabs", [])

static func skill_name(id: String) -> String:
	return text("skill_" + id)

static func items() -> Dictionary:
	if _items.is_empty():
		_items = _load_json(ITEMS_PATH)
	return _items

static func filters() -> Dictionary:
	if _filters.is_empty():
		_filters = _load_json(FILTERS_PATH)
	return _filters

# --- M4a: the world (data/world/zones.json) -----------------------------------------------------------

const WORLD_PATH := "res://data/world/zones.json"
static var _world := {}
static var _defs := {}

static func world() -> Dictionary:
	if _world.is_empty():
		_world = _load_json(WORLD_PATH)
	return _world

static func zone(id: String) -> Dictionary:
	return (world().zones as Dictionary).get(id, {})

static func zone_ids() -> Array:
	return (world().zones as Dictionary).keys()

## An enemy family's data (data/enemies/<family>.tres), loaded once.
static func enemy_def(family: String) -> EnemyDef:
	if not _defs.has(family):
		_defs[family] = load("res://data/enemies/%s.tres" % family_swaps().get(family, family))
	return _defs[family]

static var _swaps: Variant = null

## C0's test flag: `-- swap=hollowed:hollowed_meshy` (the `tools/play.sh creature` start) puts another family's body and
## clips where a family spawns, for the whole run, without touching the zone data. Several swaps: one arg each.
static func family_swaps() -> Dictionary:
	if _swaps == null:
		_swaps = parse_swaps(OS.get_cmdline_user_args())
	return _swaps

static func parse_swaps(args: PackedStringArray) -> Dictionary:
	var out := {}
	for a in args:
		if a.begins_with("swap=") and a.count(":") == 1:
			var p := a.trim_prefix("swap=").split(":")
			if ResourceLoader.exists("res://data/enemies/%s.tres" % p[1]):
				out[p[0]] = p[1]
			else:
				push_warning("GameData: no enemy family %s to swap in for %s" % [p[1], p[0]])
	return out

## Tests: set the swaps (and forget the loaded families, so the next enemy_def() sees them).
static func set_swaps(swaps: Dictionary) -> void:
	_swaps = swaps
	_defs.clear()
