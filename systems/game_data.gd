class_name GameData
extends RefCounted
## Loads the JSON tables once: shown names (strings/en.json) and the Leechwright's skills
## (data/skills/leechwright.json). IDs are snake_case; shown names live only in strings/.

const STRINGS_PATH := "res://strings/en.json"
const SKILLS_PATH := "res://data/skills/leechwright.json"

static var _strings := {}
static var _skills := {}

static func _load_json(path: String) -> Dictionary:
	var text := FileAccess.get_file_as_string(path)
	var parsed: Variant = JSON.parse_string(text)
	if parsed is Dictionary:
		return parsed
	push_error("GameData: cannot parse %s" % path)
	return {}

## The shown text for an id; the id itself if it has none (so a missing string is visible, not blank).
static func text(id: String) -> String:
	if _strings.is_empty():
		_strings = _load_json(STRINGS_PATH)
	return str(_strings.get(id, id))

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
