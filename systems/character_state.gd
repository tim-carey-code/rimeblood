class_name CharacterState
extends RefCounted
## The hero's persistent state: level, XP, stats, points, skill ranks, belt and gold. Saved as JSON with
## save_version and a chain of migrations (plan §10): written to a temporary file, then renamed, keeping
## 3 backups. One slot in M1a. Life and Warmth are not saved (you load at the fire, full).

const SAVE_VERSION := 1
const DEFAULT_PATH := "user://saves/character.json"
const BACKUPS := 3
## A 1-row belt (plan §4.1: no belt = 1 row): 4 columns, each column holds one potion type.
const BELT_COLUMNS: Array[String] = ["blood", "blood", "warmth", "warmth"]

signal changed

var level := 1
var xp := 0
var stats := Rules.BASE_STATS.duplicate()     ## current totals (base + placed)
var stat_points := 0
var skill_points := 0
var ranks := {}                               ## skill id -> placed points (the free Leech Bolt rank is not here)
var belt: Array[String] = ["blood", "blood", "warmth", "warmth"]   ## "" = empty slot
var gold := 0
var kills := 0                                ## refill-counting kills (boss-summoned monsters count for nothing)

func reset_new(start_gold: int) -> void:
	level = 1
	xp = 0
	stats = Rules.BASE_STATS.duplicate()
	stat_points = 0
	skill_points = 0
	ranks = {}
	belt = BELT_COLUMNS.duplicate()
	gold = start_gold
	kills = 0
	changed.emit()

# --- Derived numbers ---

func max_life() -> float:
	return Rules.max_life(level, int(stats.vitality))

func max_warmth() -> float:
	return Rules.max_warmth(level, int(stats.spirit))

func defence() -> float:
	return Rules.defence(int(stats.agility))

## Effective rank: placed points plus Leech Bolt's free rank.
func rank(skill_id: String) -> int:
	var r := int(ranks.get(skill_id, 0))
	if GameData.skill(skill_id).get("free_rank", false):
		r += 1
	return r

func can_place_skill(skill_id: String) -> bool:
	var s := GameData.skill(skill_id)
	if s.is_empty() or not s.get("in_m1a", false) or skill_points <= 0:
		return false
	for need: String in s.get("needs", []):
		if rank(need) <= 0:
			return false
	var cap := Rules.max_rank(level, int(s.get("gate", 1)))
	if s.get("free_rank", false):
		cap = maxi(cap, 1)
	return rank(skill_id) < cap

func place_skill(skill_id: String) -> bool:
	if not can_place_skill(skill_id):
		return false
	ranks[skill_id] = int(ranks.get(skill_id, 0)) + 1
	skill_points -= 1
	changed.emit()
	return true

func place_stat(stat: String) -> bool:
	if stat_points <= 0 or not stats.has(stat):
		return false
	stats[stat] = int(stats[stat]) + 1
	stat_points -= 1
	changed.emit()
	return true

## Adds XP; returns how many levels were gained.
func add_xp(amount: float) -> int:
	if level >= Rules.LEVEL_CAP:
		return 0
	xp += int(round(amount))
	var gained := 0
	while level < Rules.LEVEL_CAP and xp >= Rules.xp_for_level(level + 1):
		level += 1
		stat_points += Rules.STAT_POINTS_PER_LEVEL
		skill_points += Rules.SKILL_POINTS_PER_LEVEL
		gained += 1
	changed.emit()
	return gained

## Death penalty: a share of gold always; a share of the XP for the next level on harder tiers (never a level).
func apply_death_penalty(gold_share: float, xp_share: float) -> Dictionary:
	var lost_gold := int(floor(gold * gold_share))
	gold -= lost_gold
	var floor_xp := Rules.xp_for_level(level)
	var lost_xp := mini(int(floor(Rules.xp_to_next(level) * xp_share)), xp - floor_xp)
	xp -= lost_xp
	changed.emit()
	return {"gold": lost_gold, "xp": lost_xp}

## Kill refill (plan §4.1): every N counted kills, one Small Blood or Warmth Draught goes into an empty
## column of that type (Blood first). Returns the potion type added, or "".
func count_kill(every: int) -> String:
	kills += 1
	if every <= 0 or kills % every != 0:
		return ""
	for want in ["blood", "warmth"]:
		for i in BELT_COLUMNS.size():
			if BELT_COLUMNS[i] == want and belt[i] == "":
				belt[i] = want
				changed.emit()
				return want
	return ""

## Picks up a potion into an empty column of its type. False if the belt has no room for it.
func add_potion(kind: String) -> bool:
	for i in BELT_COLUMNS.size():
		if BELT_COLUMNS[i] == kind and belt[i] == "":
			belt[i] = kind
			changed.emit()
			return true
	return false

func take_potion(slot: int) -> String:
	if slot < 0 or slot >= belt.size():
		return ""
	var kind := belt[slot]
	belt[slot] = ""
	if kind != "":
		changed.emit()
	return kind

# --- Saving ---

func to_dict() -> Dictionary:
	return {
		"save_version": SAVE_VERSION,
		"class": "leechwright",
		"level": level, "xp": xp, "stats": stats.duplicate(),
		"stat_points": stat_points, "skill_points": skill_points,
		"ranks": ranks.duplicate(), "belt": belt.duplicate(), "gold": gold, "kills": kills,
	}

## Loads from a dictionary (after migrations). Returns an error message, or "" when it worked.
func from_dict(d: Dictionary) -> String:
	var data := migrate(d)
	if data.is_empty():
		return "unknown save_version %s" % str(d.get("save_version"))
	for key in ["level", "xp", "stats", "ranks", "belt", "gold"]:
		if not data.has(key):
			return "missing field '%s'" % key
	level = clampi(int(data.level), 1, Rules.LEVEL_CAP)
	xp = maxi(0, int(data.xp))
	stats = Rules.BASE_STATS.duplicate()
	for k: String in stats:
		stats[k] = int((data.stats as Dictionary).get(k, stats[k]))
	stat_points = maxi(0, int(data.get("stat_points", 0)))
	skill_points = maxi(0, int(data.get("skill_points", 0)))
	ranks = {}
	for k: String in (data.ranks as Dictionary):
		ranks[k] = maxi(0, int(data.ranks[k]))
	var b: Array[String] = []
	for i in BELT_COLUMNS.size():
		var v := str((data.belt as Array)[i]) if i < (data.belt as Array).size() else ""
		b.append(v if v == "" or v == BELT_COLUMNS[i] else "")
	belt = b
	gold = maxi(0, int(data.gold))
	kills = maxi(0, int(data.get("kills", 0)))
	changed.emit()
	return ""

## The migration chain: each step lifts one version. Version 1 is the first shipped format.
static func migrate(d: Dictionary) -> Dictionary:
	var v := int(d.get("save_version", 0))
	var out := d.duplicate(true)
	if v < 1 or v > SAVE_VERSION:
		return {}
	# while v < SAVE_VERSION: out = _migrate_from_N(out); v += 1   (none yet)
	return out

func save_to(path := DEFAULT_PATH) -> Error:
	DirAccess.make_dir_recursive_absolute(path.get_base_dir())
	var tmp := path + ".tmp"
	var f := FileAccess.open(tmp, FileAccess.WRITE)
	if f == null:
		return FileAccess.get_open_error()
	f.store_string(JSON.stringify(to_dict(), "\t"))
	f.close()
	if FileAccess.file_exists(path):
		for i in range(BACKUPS, 1, -1):
			var older := "%s.bak%d" % [path, i - 1]
			if FileAccess.file_exists(older):
				DirAccess.rename_absolute(older, "%s.bak%d" % [path, i])
		DirAccess.rename_absolute(path, path + ".bak1")
	return DirAccess.rename_absolute(tmp, path)

## Loads `path`. Returns "" on success, or why it failed (the state is unchanged on failure).
func load_from(path := DEFAULT_PATH) -> String:
	if not FileAccess.file_exists(path):
		return "no save"
	var json := JSON.new()
	if json.parse(FileAccess.get_file_as_string(path)) != OK:
		return "not JSON (line %d: %s)" % [json.get_error_line(), json.get_error_message()]
	var parsed: Variant = json.data
	if not parsed is Dictionary:
		return "not a JSON object"
	var probe := CharacterState.new()
	var err := probe.from_dict(parsed)
	if err != "":
		return err
	from_dict(parsed)
	return ""

static func delete_save(path := DEFAULT_PATH) -> void:
	for p in [path, path + ".tmp", path + ".bak1", path + ".bak2", path + ".bak3"]:
		if FileAccess.file_exists(p):
			DirAccess.remove_absolute(p)
