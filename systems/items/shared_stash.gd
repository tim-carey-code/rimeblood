class_name SharedStash
extends RefCounted
## The stash every hero shares (GAME_PLAN.md §3 and §6, M4a): 3 shared 10 x 10 tabs and the material tab, in their
## own save file next to the character's (plan §10: characters and the shared stash are separate files). The
## personal 10 x 10 tab stays in the character's save (CharacterState.stash).
## The material tab holds Cinders, gems, Tinder and Ice Cores as counts, one slot per material, each up to 999
## (§6 "stacks to 999", PROPOSED: the grid game is kept for gear). Ice Cores have no drop yet (M5); their slot is
## there and empty.
## Saved as JSON with save_version and a chain of migrations: written to a temporary file, then renamed, keeping 3
## backups, like the character.

const SAVE_VERSION := 1
const DEFAULT_PATH := "user://saves/shared_stash.json"
const BACKUPS := 3
const TABS := 3
const TAB_SIZE := Vector2i(10, 10)
const MATERIAL_MAX := 999

signal changed

var tabs: Array[InventoryGrid] = []
var materials := {}                   ## material key -> count (0 keys are left out)

func _init() -> void:
	for i in TABS:
		tabs.append(InventoryGrid.new(TAB_SIZE.x, TAB_SIZE.y))

## The material tab's slots, in the order it shows them: the 10 Cinders by rank, the 12 gems (type by grade),
## Tinder, then Ice Cores.
static func material_keys() -> Array[String]:
	var out: Array[String] = []
	var db := Item.items_db()
	for c: String in db.cinder_order:
		out.append("cinder:" + c)
	for t: String in db.gems.types:
		for g: String in db.gems.grades:
			out.append("gem:%s_%s" % [t, g])
	out.append("tinder")
	out.append("ice_core")
	return out

## The material key an item goes under, or "" if it is not a material.
static func key_for(it: Item) -> String:
	if it == null:
		return ""
	match it.kind:
		"cinder": return "cinder:" + it.id
		"gem": return "gem:" + it.id
		"tinder": return "tinder"
	return ""

## An item standing for a material key (to draw it, or to take one out). Null for Ice Cores (no item yet: M5).
static func item_for(key: String, n := 1) -> Item:
	if key.begins_with("cinder:"):
		return Item.make("cinder", key.trim_prefix("cinder:"))
	if key.begins_with("gem:"):
		return Item.make("gem", key.trim_prefix("gem:"))
	if key == "tinder":
		return Item.make("tinder", "tinder", n)
	return null

func count(key: String) -> int:
	return int(materials.get(key, 0))

## Puts a material in its slot. All or nothing: refuses what is not a material or would pass 999.
func deposit(it: Item) -> bool:
	var key := key_for(it)
	if key == "":
		return false
	var n := maxi(1, it.count)
	if count(key) + n > MATERIAL_MAX:
		return false
	materials[key] = count(key) + n
	changed.emit()
	return true

## Takes one item's worth out (Tinder: up to a full stack of 20; anything else: one). Null if the slot is empty.
func withdraw(key: String) -> Item:
	var have := count(key)
	if have <= 0:
		return null
	var it := item_for(key)
	if it == null:
		return null
	var n := mini(have, it.stack_max())
	it.count = n
	if have - n > 0:
		materials[key] = have - n
	else:
		materials.erase(key)
	changed.emit()
	return it

func clear() -> void:
	for t in tabs:
		t.clear()
	materials = {}

# --- Saving ---------------------------------------------------------------------------------------

func to_dict() -> Dictionary:
	var t := []
	for g in tabs:
		t.append(g.to_list())
	return {"save_version": SAVE_VERSION, "kind": "shared_stash", "tabs": t, "materials": materials.duplicate()}

## Loads from a dictionary (after migrations). Returns an error message, or "" when it worked.
func from_dict(d: Dictionary) -> String:
	var data := migrate(d)
	if data.is_empty():
		return "unknown save_version %s" % str(d.get("save_version"))
	if not data.has("tabs") or not data.tabs is Array:
		return "missing field 'tabs'"
	clear()
	var spill := []
	var list: Array = data.tabs
	for i in mini(list.size(), TABS):
		spill.append_array(tabs[i].from_list(list[i]))
	var keys := material_keys()
	var m: Variant = data.get("materials", {})
	if m is Dictionary:
		for k: String in (m as Dictionary):
			if keys.has(k):
				var n := clampi(int(m[k]), 0, MATERIAL_MAX)
				if n > 0:
					materials[k] = n
	for it: Item in spill:        # nothing is lost: what no longer fits goes to the first tab with room
		for g in tabs:
			if g.add(it):
				break
	changed.emit()
	return ""

## The migration chain (version 1 is the first shared-stash format, M4a).
static func migrate(d: Dictionary) -> Dictionary:
	var v := int(d.get("save_version", 0))
	if v < 1 or v > SAVE_VERSION:
		return {}
	return d.duplicate(true)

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

## Loads `path`. Returns "" on success, or why it failed (the stash is unchanged on failure).
func load_from(path := DEFAULT_PATH) -> String:
	if not FileAccess.file_exists(path):
		return "no save"
	var json := JSON.new()
	if json.parse(FileAccess.get_file_as_string(path)) != OK:
		return "not JSON (line %d: %s)" % [json.get_error_line(), json.get_error_message()]
	if not json.data is Dictionary:
		return "not a JSON object"
	var probe := SharedStash.new()
	var err := probe.from_dict(json.data)
	if err != "":
		return err
	from_dict(json.data)
	return ""

## The shared stash file that goes with a character save: the default pair, or "<name>_shared.json" beside a
## test's or another slot's file.
static func path_for(character_path: String) -> String:
	if character_path == CharacterState.DEFAULT_PATH:
		return DEFAULT_PATH
	return character_path.get_basename() + "_shared.json"

static func delete_save(path := DEFAULT_PATH) -> void:
	for p in [path, path + ".tmp", path + ".bak1", path + ".bak2", path + ".bak3"]:
		if FileAccess.file_exists(p):
			DirAccess.remove_absolute(p)
