class_name CharacterState
extends RefCounted
## The hero's persistent state: level, XP, stats, points, skill ranks, belt and gold (M1a); equipment, the
## backpack, the stash, the Hearth-Pot's contents, the six skill slots, the start chest and the loot filter
## (M1b); where the hero is (the last waypoint, or the town), the waypoints found and the map explored per zone
## (M4a); the Whiteout's clock (M4d, WhiteoutClock: play time, so it is saved). Saved as JSON with save_version and a chain of migrations (plan §10): written to a temporary file,
## then renamed, keeping 3 backups. One slot. Life and Warmth are not saved (you load at the fire, full).
## The shared stash and the material tab are a separate file (systems/items/shared_stash.gd).

const SAVE_VERSION := 7
const TOWN := "saltwick"                      ## M4a: where a new hero starts and where every old save wakes
const DEFAULT_PATH := "user://saves/character.json"
const BACKUPS := 3
## One belt row (plan §4.1): 4 columns, each column holds one potion type; a Fireside Draught fits any column.
const BELT_COLUMNS: Array[String] = ["blood", "blood", "warmth", "warmth"]
const FIRESIDE: Array[String] = ["fireside_plain", "fireside_full"]
## The paper doll (§6: helm, amulet, body, main hand, off-hand, gloves, belt, boots, two rings).
const EQUIP_SLOTS: Array[String] = ["helm", "amulet", "body", "main_hand", "off_hand", "gloves", "belt", "boots", "ring_l", "ring_r"]
## The six skill slots (plan §3, owner 2026-11-28): basic, core, 1-4, and the actions that use them.
const SLOT_ACTIONS: Array[String] = ["basic_attack", "skill_1", "skill_2", "skill_3", "skill_4", "skill_5"]
## A new hero has only what it starts with on a slot: the basic attack and Leech Bolt (its first rank is free); the
## rest stay empty until a skill is learned (owner playtest 2026-12-01). A skill's first point puts it on the first
## empty slot (place_skill); the skill screen moves it.
const DEFAULT_SLOTS: Array[String] = ["basic_attack", "leech_bolt", "", "", "", ""]
## M1a-M4e's starting layout (kept for old tests and the version 1 migration's record; never given to a new hero).
const M1A_SLOTS: Array[String] = ["basic_attack", "leech_bolt", "clot_shards", "raise_thrall", "red_mist", ""]
const BACKPACK := Vector2i(10, 4)
const STASH := Vector2i(10, 10)
const POT := Vector2i(3, 4)
const FILTERS: Array[String] = ["show_all", "default", "strict", "very_strict"]

signal changed

var level := 1
var xp := 0
var stats := Rules.BASE_STATS.duplicate()     ## placed totals (base + placed); gear adds on top (stat())
var stat_points := 0
var skill_points := 0
var ranks := {}                               ## skill id -> placed points (the free Leech Bolt rank is not here)
var belt: Array[String] = ["blood", "blood", "warmth", "warmth"]   ## 4 x rows; "" = empty slot
var gold := 0
var kills := 0                                ## refill-counting kills (boss-summoned monsters count for nothing)
var equipment := {}                           ## slot -> Item
var backpack := InventoryGrid.new(BACKPACK.x, BACKPACK.y)
var stash := InventoryGrid.new(STASH.x, STASH.y)
var pot := InventoryGrid.new(POT.x, POT.y)
var slots: Array[String] = DEFAULT_SLOTS.duplicate()
var chest_opened := false
var filter := "default"
var labels := true
var forgings_known: Array[String] = []
## Owner 2026-12-01: the Hearth-Pot recipes this hero has found (HearthPot.RECIPES); the pot lists only these and the
## Forgings found. Learned by stoking one, or by learn_recipe (a quest's hook). A save from before has every recipe:
## it showed them all.
var recipes_known: Array[String] = []
var next_uid := 1
var portal := {}                             ## the open town portal: {"zone", "pos": [x, y, z], "town"} or {} (TownPortal)
var last_town := TOWN                        ## the last town (or relit stronghold) visited: where a town portal goes
var location := TOWN                          ## M4a: the zone of the last waypoint touched (or the town); a load puts you there
var waypoints: Array[String] = [TOWN]         ## M4a: waypoints found (by zone id), in the order found
var explored := {}                            ## M4a: zone id -> PackedByteArray, one bit per map cell (WorldMap.CELL m)
var explored_grid := {}                       ## M4e (v6): zone id -> the grid those bits lie on [origin x, origin z, cells x, cells z]
var quests := {}                              ## M4b: quest id -> true when done (sledge_hound_slain, frostgate_relit); M4f: quest ids too
## M4f (save v7, QUESTS_PLAN §8.3): the quest book's progress (QuestBook). quest id -> {"step": index} for quests in progress.
var quest_steps := {}
var chapter := 1                              ## the story position: drives town talk and, later, the act cards (not Tuning.world_tier)
var act := 1
var tracked := ""                             ## the pinned side quest, or "" (the Journal, later)
var story_items: Array[String] = []           ## Sun-shards and other story items, never in the backpack
var lore_found: Array[String] = []
var cards_seen: Array[String] = []
var events_done: Array[String] = []           ## zone events won at least once (their first win: the journal's tick)
var ui_folds: Array[String] = []              ## folded recipe-book groups ("hearth_pot", "forgings")
## Teaching tips already learned (owner playtest 2026-12-01): "town_portal" once a portal has been opened. Saved
## (optional: an older save has none).
var tips_seen: Array[String] = []
var whiteout := WhiteoutClock.fresh()         ## C1: the rotating storm, its zone, phase and seconds left in play time
## The play clock and run log (owner 2026-12-02, PlayLog): saved (optional: an older save starts its clock at 0).
var play := PlayLog.fresh()
## Ranks a scene lends the hero without saving them (M2's look test makes Open Vein usable at any level).
## They count as a rank, like item "+skills", never as placed points, so they add no synergy.
var granted := {}
var _mods_cache := {}
var _mods_dirty := true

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
	equipment = {}
	backpack.clear()
	stash.clear()
	pot.clear()
	slots = DEFAULT_SLOTS.duplicate()
	chest_opened = false
	filter = "default"
	labels = true
	forgings_known = []
	recipes_known = []
	next_uid = 1
	location = TOWN
	portal = {}
	last_town = TOWN
	waypoints = [TOWN]
	explored = {}
	explored_grid = {}
	quests = {}
	quest_steps = {}
	chapter = 1
	act = 1
	tracked = ""
	story_items = []
	lore_found = []
	cards_seen = []
	events_done = []
	ui_folds = []
	tips_seen = []
	whiteout = WhiteoutClock.fresh()
	play = PlayLog.fresh()
	# The starting kit (M1a's stub weapon, now an item): a Plain Gutting Lancet, no sockets.
	equipment["main_hand"] = new_item(Item.make_equip("gutting_lancet", "plain", 1, 0))
	gear_changed()

func new_uid() -> int:
	next_uid += 1
	return next_uid - 1

func new_item(it: Item) -> Item:
	if it.uid == 0:
		it.uid = new_uid()
	return it

# --- Gear ---------------------------------------------------------------------------------------

func gear_changed() -> void:
	_mods_dirty = true
	_fit_belt()
	changed.emit()

## Every equipped item's mods, summed (stat -> value).
func gear_mods() -> Dictionary:
	if _mods_dirty:
		_mods_cache = {}
		for s: String in equipment:
			var it: Item = equipment[s]
			var m := it.mods()
			for k: String in m:
				_mods_cache[k] = float(_mods_cache.get(k, 0.0)) + float(m[k])
		# C1: set bonuses, by how many pieces of each set are worn.
		var worn := {}
		for s: String in equipment:
			var sn := (equipment[s] as Item).set_name()
			if sn != "":
				worn[sn] = int(worn.get(sn, 0)) + 1
		for sn: String in worn:
			var b := Item.set_bonus(sn, int(worn[sn]))
			for k: String in b:
				_mods_cache[k] = float(_mods_cache.get(k, 0.0)) + float(b[k])
		_mods_dirty = false
	return _mods_cache

func mod(k: String) -> float:
	return float(gear_mods().get(k, 0.0))

## A stat with gear: placed points plus "+N Strength" and the like.
func stat(k: String) -> int:
	return int(stats.get(k, 0)) + int(mod(k))

func weapon() -> Item:
	return equipment.get("main_hand", null)

## The basic attack's weapon damage range (unarmed 1-2 with nothing in the main hand: our placeholder).
func weapon_damage() -> Vector2:
	var w := weapon()
	if w == null or w.weapon_damage() == Vector2.ZERO:
		return Vector2(1, 2)
	return w.weapon_damage()

func belt_rows() -> int:
	var b: Item = equipment.get("belt", null)
	return (int(b.base().get("rows", 1)) if b else 1) + int(mod("belt_rows"))   # C1: Varn's Cord, +1 row

## Belt size follows the worn belt (no belt 1 row, Rope Belt 2); potions in rows that went away are returned.
func _fit_belt() -> Array[String]:
	var want := 4 * belt_rows()
	var spilled: Array[String] = []
	while belt.size() > want:
		var k: String = belt.pop_back()
		if k != "":
			spilled.append(k)
	while belt.size() < want:
		belt.append("")
	_belt_spill.append_array(spilled)
	return spilled

var _belt_spill: Array[String] = []

## Potions pushed out of the belt by taking a belt off (the world puts them in the backpack or on the ground).
func take_belt_spill() -> Array[String]:
	var s := _belt_spill.duplicate()
	_belt_spill.clear()
	return s

func slot_for(it: Item) -> Array[String]:
	if not it.is_equipment():
		return []
	var s: String = it.base().slot
	if s == "ring":
		return ["ring_l", "ring_r"]
	return [s]

## Why `it` cannot be worn in `slot` ("" if it can). Two-handed staves need the off-hand free and the other
## way round: equip() moves the blocking item to the backpack when there is room.
func can_equip(it: Item, slot: String) -> String:
	if it == null or not it.is_equipment():
		return "wrong_slot"
	if not slot_for(it).has(slot):
		return "wrong_slot"
	if it.req_level() > level:
		return "level"
	var other: Item = null
	if it.base().get("two_handed", false):
		other = equipment.get("off_hand", null)
	elif slot == "off_hand":
		var mh: Item = equipment.get("main_hand", null)
		if mh and mh.base().get("two_handed", false):
			other = mh
	if other and backpack.find_space(other).x < 0:
		return "no_room"
	return ""

## Wears `it` in `slot`; returns the item that was there (now the caller's to place), or null.
func equip(it: Item, slot: String) -> Item:
	if can_equip(it, slot) != "":
		return it
	var blocker := ""
	if it.base().get("two_handed", false) and equipment.has("off_hand"):
		blocker = "off_hand"
	elif slot == "off_hand" and equipment.has("main_hand") and (equipment.main_hand as Item).base().get("two_handed", false):
		blocker = "main_hand"
	if blocker != "":
		backpack.add(equipment[blocker])
		equipment.erase(blocker)
	var old: Item = equipment.get(slot, null)
	equipment[slot] = it
	gear_changed()
	return old

func unequip(slot: String) -> Item:
	var it: Item = equipment.get(slot, null)
	if it:
		equipment.erase(slot)
		gear_changed()
	return it

## Auto-equip on pickup (owner 2026-12-03): the empty slot a picked-up item would be worn in, or "" when it must go to
## the backpack. Only into an empty slot (the first empty ring slot for a ring), never swapping worn gear, only when the
## hero meets its level, and never when a two-hander and an off-hand would clash (nothing is moved to make room).
func auto_equip_slot(it: Item) -> String:
	if it == null or not it.is_equipment():
		return ""
	var slot := ""
	for s in slot_for(it):
		if not equipment.has(s):
			slot = s
			break
	if slot == "" or can_equip(it, slot) != "":
		return ""
	if it.base().get("two_handed", false) and equipment.has("off_hand"):
		return ""
	if slot == "off_hand" and equipment.has("main_hand") and (equipment.main_hand as Item).base().get("two_handed", false):
		return ""
	return slot

## Where an item from the backpack would go with one press (a free ring slot first).
func best_slot(it: Item) -> String:
	var options := slot_for(it)
	for s in options:
		if not equipment.has(s):
			return s
	return options[0] if options.size() > 0 else ""

# --- Derived numbers ----------------------------------------------------------------------------

func max_life() -> float:
	return Rules.max_life(level, stat("vitality")) + mod("life")

func max_warmth() -> float:
	return Rules.max_warmth(level, stat("spirit")) + mod("warmth")

## Defence: 2 per Agility point plus armour (and Soot's flat Defence).
func defence() -> float:
	return (Rules.defence(stat("agility")) + mod("defence")) * (1.0 + mod("defence_pct") / 100.0)   # C1: the Saltwick Watch

## Effective elemental resistance as a fraction, including the penalty for the chapter reached.
func resistance(element: String) -> float:
	return Rules.resistance(mod(element + "_resist") + mod("all_resist"), chapter)

## Effective rank: placed points plus Leech Bolt's free rank, plus item "+skills" (which never unlock a skill).
func rank(skill_id: String) -> int:
	var r := int(ranks.get(skill_id, 0))
	if GameData.skill(skill_id).get("free_rank", false):
		r += 1
	r += int(granted.get(skill_id, 0))
	if r > 0:
		r += int(mod("skills_leechwright")) + int(mod("skills_" + skill_tab(skill_id)))   # C1: "+1 Vein skills" and the like
	return r

## The skill tree tab a skill sits in ("vein", "clot", "choir"; "" for none).
static func skill_tab(skill_id: String) -> String:
	for t: Dictionary in GameData.skills().get("tabs", []):
		if (t.skills as Array).has(skill_id):
			return str(t.id)
	return ""

func placed_rank(skill_id: String) -> int:
	var r := int(ranks.get(skill_id, 0))
	if GameData.skill(skill_id).get("free_rank", false):
		r += 1
	return r

## A skill's synergy bracket share (§4.2): the sum, over its synergy sources, of the % per placed point. Placed
## points only (the free Leech Bolt rank, item "+skills" and granted ranks do not count).
func synergy(skill_id: String) -> float:
	var total := 0.0
	var syn: Dictionary = GameData.skill(skill_id).get("synergy", {})
	for src: String in syn:
		total += float(syn[src]) * int(ranks.get(src, 0))
	return total

## The gear bracket of §4.2 for a spell of `damage_type` (blood, physical): 1 + "+% damage" + matching %.
func spell_gear(damage_type: String) -> float:
	return (mod("damage_pct") + mod(damage_type + "_damage")) / 100.0

## The attack bracket's gear part: matching "+% damage" for a physical attack (Strength % is separate).
func attack_gear() -> float:
	return (mod("damage_pct") + mod("physical_damage")) / 100.0

func cast_speed() -> float:
	return mod("cast_speed") / 100.0

func can_place_skill(skill_id: String) -> bool:
	var s := GameData.skill(skill_id)
	if s.is_empty() or not s.get("in_m1a", false) or skill_points <= 0:
		return false
	for need: String in s.get("needs", []):
		if placed_rank(need) <= 0:
			return false
	var cap := Rules.max_rank(level, int(s.get("gate", 1)))
	if s.get("free_rank", false):
		cap = maxi(cap, 1)
	return placed_rank(skill_id) < cap

func place_skill(skill_id: String) -> bool:
	if not can_place_skill(skill_id):
		return false
	var first := placed_rank(skill_id) == 0
	ranks[skill_id] = int(ranks.get(skill_id, 0)) + 1
	skill_points -= 1
	if first:
		_auto_slot(skill_id)
	changed.emit()
	return true

func place_stat(stat_id: String) -> bool:
	if stat_points <= 0 or not stats.has(stat_id):
		return false
	stats[stat_id] = int(stats[stat_id]) + 1
	stat_points -= 1
	changed.emit()
	return true

# --- The Hearth-Pot's recipe book --------------------------------------------------------------

## Learns a Hearth-Pot recipe (stoking it, or a quest step). True if it is new.
func learn_recipe(recipe_id: String) -> bool:
	if not HearthPot.RECIPES.has(recipe_id) or recipes_known.has(recipe_id):
		return false
	recipes_known.append(recipe_id)
	changed.emit()
	return true

# --- Skill slots --------------------------------------------------------------------------------

## A newly learned active skill goes on the first empty slot (none empty: it waits for the skill screen).
func _auto_slot(skill_id: String) -> void:
	if slots.has(skill_id) or not learned_actives().has(skill_id):
		return
	var i := slots.find("")
	if i >= 0:
		slots[i] = skill_id

## Empties every slot holding a skill the hero can no longer use (an old save's layout, or after a respec).
func prune_slots() -> void:
	var learned := learned_actives()
	for i in slots.size():
		if slots[i] != "" and not learned.has(slots[i]):
			slots[i] = ""

## Active skills the hero can put on a slot: the basic attack, and every skill with a rank.
func learned_actives() -> Array[String]:
	var out: Array[String] = ["basic_attack"]
	for tab: Dictionary in GameData.tabs():
		for id: String in tab.skills:
			var s := GameData.skill(id)
			if s.get("in_m1a", false) and str(s.get("kind", "")) != "passive" and (placed_rank(id) > 0 or int(granted.get(id, 0)) > 0):
				out.append(id)
	return out

func slot_skill(action: String) -> String:
	var i := SLOT_ACTIONS.find(action)
	return slots[i] if i >= 0 else ""

func slot_of(skill_id: String) -> int:
	return slots.find(skill_id) if skill_id != "" else -1

## Puts a learned skill (or "" to empty it) on slot `i`; a skill already on another slot swaps with it.
func assign_slot(i: int, skill_id: String) -> bool:
	if i < 0 or i >= slots.size():
		return false
	if skill_id != "" and not learned_actives().has(skill_id):
		return false
	var was := slots.find(skill_id) if skill_id != "" else -1
	if was >= 0 and was != i:
		slots[was] = slots[i]
	slots[i] = skill_id
	changed.emit()
	return true

# --- XP, death, potions -------------------------------------------------------------------------

## Adds XP; returns how many levels were gained.
func add_xp(amount: float) -> int:
	if level >= Rules.LEVEL_CAP:
		return 0
	xp += int(round(amount))
	var gained := 0
	while level < Rules.LEVEL_CAP and xp >= Rules.xp_for_level(level + 1):
		level += 1
		play.note("level", "", level)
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

func column_type(i: int) -> String:
	return BELT_COLUMNS[i % 4]

## Kill refill (plan §4.1): every N counted kills, one Small Blood or Warmth Draught goes into an empty
## slot of that type (Blood first). Returns the potion type added, or "".
func count_kill(every: int) -> String:
	kills += 1
	if every <= 0 or kills % every != 0:
		return ""
	for want in ["blood", "warmth"]:
		if add_potion(want):
			return want
	return ""

## Puts a potion in the belt: Blood and Warmth in an empty slot of their column type, a Fireside Draught in
## any empty slot. False if there is no room.
func add_potion(kind: String) -> bool:
	for i in belt.size():
		if belt[i] == "" and (FIRESIDE.has(kind) or column_type(i) == kind):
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

## The belt slot Q / LB drinks next: columns left to right, the bottom row of each column first.
func next_potion_slot() -> int:
	for col in 4:
		for row in belt_rows():
			var i := row * 4 + col
			if i < belt.size() and belt[i] != "":
				return i
	return -1

## Potion item id ("blood_small") -> belt kind ("blood").
static func potion_kind(item_id: String) -> String:
	if item_id.begins_with("blood"):
		return "blood"
	if item_id.begins_with("warmth"):
		return "warmth"
	return item_id

static func potion_item_id(kind: String) -> String:
	return kind + "_small" if kind == "blood" or kind == "warmth" else kind

# --- Saving -------------------------------------------------------------------------------------

func to_dict() -> Dictionary:
	var eq := {}
	for s: String in equipment:
		eq[s] = (equipment[s] as Item).to_dict()
	return {
		"save_version": SAVE_VERSION,
		"class": "leechwright",
		"level": level, "xp": xp, "stats": stats.duplicate(),
		"stat_points": stat_points, "skill_points": skill_points,
		"ranks": ranks.duplicate(), "belt": belt.duplicate(), "gold": gold, "kills": kills,
		"equipment": eq, "backpack": backpack.to_list(), "stash": stash.to_list(), "pot": pot.to_list(),
		"slots": slots.duplicate(), "chest_opened": chest_opened, "filter": filter, "labels": labels,
		"forgings_known": forgings_known.duplicate(), "recipes_known": recipes_known.duplicate(), "next_uid": next_uid,
		"location": location, "waypoints": waypoints.duplicate(), "explored": _explored_out(), "explored_grid": explored_grid.duplicate(true),
		"quests": quests.duplicate(), "whiteout": whiteout.to_dict(), "play": play.to_dict(),
		"portal": portal.duplicate(true), "last_town": last_town, "tips_seen": tips_seen.duplicate(),
		"quest_steps": quest_steps.duplicate(true), "chapter": chapter, "act": act, "tracked": tracked,
		"story_items": story_items.duplicate(), "lore_found": lore_found.duplicate(), "cards_seen": cards_seen.duplicate(),
		"events_done": events_done.duplicate(), "ui_folds": ui_folds.duplicate(),
	}

func _explored_out() -> Dictionary:
	var out := {}
	for z: String in explored:
		out[z] = Marshalls.raw_to_base64(explored[z])
	return out

## A reached zone is the current location or has a waypoint, play time, revealed cells or a logged first visit.
func has_reached_zone(zone_id: String) -> bool:
	if zone_id == location or waypoints.has(zone_id) or play.zone_s.has(zone_id):
		return true
	if explored.has(zone_id):
		for byte: int in explored[zone_id]:
			if byte != 0:
				return true
	return play.has_zone_visit(zone_id)

## Marks a zone's waypoint found; true if it is new.
func find_waypoint(zone_id: String) -> bool:
	if waypoints.has(zone_id):
		return false
	waypoints.append(zone_id)
	return true

## Loads from a dictionary (after migrations). Returns an error message, or "" when it worked.
func from_dict(d: Dictionary) -> String:
	var data := migrate(d)
	if data.is_empty():
		return "unknown save_version %s" % str(d.get("save_version"))
	for key in ["level", "xp", "stats", "ranks", "belt", "gold", "equipment", "backpack", "stash", "slots"]:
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
	gold = maxi(0, int(data.gold))
	kills = maxi(0, int(data.get("kills", 0)))
	next_uid = maxi(1, int(data.get("next_uid", 1)))
	equipment = {}
	var spill := []
	var eq: Dictionary = data.equipment
	for s: String in eq:
		var it := Item.from_dict(eq[s])
		if it == null:
			continue
		if EQUIP_SLOTS.has(s) and slot_for(it).has(s):
			equipment[s] = it
		else:
			spill.append(it)
	spill.append_array(backpack.from_list(data.backpack))
	spill.append_array(stash.from_list(data.stash))
	spill.append_array(pot.from_list(data.get("pot", [])))
	for it: Item in spill:        # nothing is lost: what no longer fits goes to the stash, else the backpack
		if not stash.add(it):
			backpack.add(it)
	var sl: Array = data.slots
	slots = DEFAULT_SLOTS.duplicate()
	for i in mini(sl.size(), slots.size()):
		slots[i] = str(sl[i])
	prune_slots()          # owner playtest 2026-12-01: a skill not learned yet never sits on a slot
	chest_opened = bool(data.get("chest_opened", false))
	filter = str(data.get("filter", "default"))
	if not FILTERS.has(filter):
		filter = "default"
	labels = bool(data.get("labels", true))
	recipes_known = []
	for r: Variant in data.get("recipes_known", HearthPot.RECIPES):
		if HearthPot.RECIPES.has(str(r)) and not recipes_known.has(str(r)):
			recipes_known.append(str(r))
	tips_seen = []
	for t: Variant in data.get("tips_seen", []):
		tips_seen.append(str(t))
	location = str(data.get("location", TOWN))
	waypoints = []
	for w: Variant in data.get("waypoints", [TOWN]):
		if not waypoints.has(str(w)):
			waypoints.append(str(w))
	if not waypoints.has(TOWN):
		waypoints.push_front(TOWN)
	if not waypoints.has(location):
		location = TOWN
	# The town portal (owner 2026-11-30): optional keys, so older saves load with none open.
	last_town = str(data.get("last_town", TOWN))
	if GameData.zone(last_town).get("kind", "") not in ["town", "stronghold"]:
		last_town = TOWN
	portal = {}
	var pd: Variant = data.get("portal", {})
	if pd is Dictionary and (pd as Dictionary).has("zone") and (pd as Dictionary).has("town") and pd.get("pos") is Array and (pd.pos as Array).size() == 3 \
			and GameData.zone(str(pd.zone)).get("kind", "") in ["outdoor", "dungeon", "stronghold", "arena", "cellar"] and GameData.zone(str(pd.town)).get("kind", "") in ["town", "stronghold"]:
		portal = {"zone": str(pd.zone), "town": str(pd.town), "pos": [float(pd.pos[0]), float(pd.pos[1]), float(pd.pos[2])]}
		if GameData.zone(str(pd.zone)).get("kind", "") == "cellar":
			# A portal in a cellar also keeps the road it opens from and that cellar's door (owner 2026-11-30).
			var dr: Variant = pd.get("door", [])
			if dr is Array and (dr as Array).size() == 3 and str(pd.get("parent", "")) != "":
				portal["parent"] = str(pd.parent)
				portal["door"] = [float(dr[0]), float(dr[1]), float(dr[2])]
			else:
				portal = {}
	quests = {}
	var qd: Variant = data.get("quests", {})
	if qd is Dictionary:
		for q: String in (qd as Dictionary):
			if bool(qd[q]):
				quests[q] = true
	quest_steps = {}
	var qs: Variant = data.get("quest_steps", {})
	if qs is Dictionary:
		for q: String in (qs as Dictionary):
			var v: Variant = qs[q]
			if v is Dictionary and not quests.has(q):
				quest_steps[q] = {"step": maxi(0, int((v as Dictionary).get("step", 0)))}
	chapter = clampi(int(data.get("chapter", 1)), 1, 3)
	act = clampi(int(data.get("act", 1)), 1, 10)
	tracked = str(data.get("tracked", ""))
	story_items = _strings(data.get("story_items", []))
	lore_found = _strings(data.get("lore_found", []))
	cards_seen = _strings(data.get("cards_seen", []))
	events_done = _strings(data.get("events_done", []))
	ui_folds = _strings(data.get("ui_folds", []))
	var saved_whiteout: Variant = data.get("whiteout", {})
	whiteout = WhiteoutClock.from_dict(saved_whiteout)
	play = PlayLog.from_dict(data.get("play", null), level)
	# The XP curve got cheaper from level 12 (owner, 2026-12-03): a hero saved under the old curve may already hold the
	# XP for later levels, so take them now (with their points) rather than at the next kill.
	if xp >= Rules.xp_for_level(level + 1):
		add_xp(0)
	explored = {}
	var ex: Variant = data.get("explored", {})
	if ex is Dictionary:
		for z: String in (ex as Dictionary):
			explored[z] = Marshalls.base64_to_raw(str(ex[z]))
	explored_grid = {}
	var eg: Variant = data.get("explored_grid", {})
	if eg is Dictionary:
		for z: String in (eg as Dictionary):
			var g: Variant = eg[z]
			if g is Array and (g as Array).size() == 4 and explored.has(z):
				explored_grid[z] = [float(g[0]), float(g[1]), int(g[2]), int(g[3])]
	# Legacy clocks used Blackpine even before the hero reached it.
	if whiteout.zone_id != "" and saved_whiteout is Dictionary and not saved_whiteout.has("zone") \
		and not has_reached_zone(whiteout.zone_id):
		whiteout.zone_id = ""
		if whiteout.is_on():
			whiteout.phase = "off"
			whiteout.left = 0.0
	forgings_known = []
	for f: Variant in data.get("forgings_known", []):
		forgings_known.append(str(f))
	_mods_dirty = true
	var b: Array[String] = []
	var want := 4 * belt_rows()
	for i in want:
		var v := str((data.belt as Array)[i]) if i < (data.belt as Array).size() else ""
		b.append(v if v == "" or FIRESIDE.has(v) or v == column_type(i) else "")
	belt = b
	# Keep every uid unique even if the file was edited by hand.
	for it: Item in _all_items():
		next_uid = maxi(next_uid, it.uid + 1)
	changed.emit()
	return ""

static func _strings(v: Variant) -> Array[String]:
	var out: Array[String] = []
	if v is Array:
		for x: Variant in v:
			if not out.has(str(x)):
				out.append(str(x))
	return out

func _all_items() -> Array:
	var out := []
	out.append_array(equipment.values())
	out.append_array(backpack.items())
	out.append_array(stash.items())
	out.append_array(pot.items())
	return out

## The migration chain: each step lifts one version.
static func migrate(d: Dictionary) -> Dictionary:
	var v := int(d.get("save_version", 0))
	var out := d.duplicate(true)
	if v < 1 or v > SAVE_VERSION:
		return {}
	if v == 1:
		out = _migrate_from_1(out)
		v = 2
	if v == 2:
		out = _migrate_from_2(out)
		v = 3
	if v == 3:
		out = _migrate_from_3(out)
		v = 4
	if v == 4:
		out = _migrate_from_4(out)
		v = 5
	if v == 5:
		out = _migrate_from_5(out)
		v = 6
	if v == 6:
		out = _migrate_from_6(out)
		v = 7
	return out

## Version 6 (M4e) -> 7 (M4f): the quest book. Act 1's progress is inferred from the Shipped flags and the inferred quests
## pay their points (QuestBook.infer_v6); the story starts at Chapter I, Act 1. Recipes stay as v6 has them.
static func _migrate_from_6(d: Dictionary) -> Dictionary:
	d = QuestBook.infer_v6(d)
	d["chapter"] = 1
	d["act"] = 1
	d["save_version"] = 7
	return d

const MAP_GRIDS_V5 := "res://data/world/map_grids_v5.json"

## Version 5 (M4d) -> 6 (M4e): the explored map remembers the grid its bits lie on, so a zone whose ground changes keeps
## its map (WorldMap moves each explored cell by its place in the world). A v5 save's bits lie on the v5 grids, frozen in
## data/world/map_grids_v5.json; a zone missing there has its map cleared (it cannot be placed).
static func _migrate_from_5(d: Dictionary) -> Dictionary:
	var grids: Variant = JSON.parse_string(FileAccess.get_file_as_string(MAP_GRIDS_V5)) if FileAccess.file_exists(MAP_GRIDS_V5) else null
	var ex: Variant = d.get("explored", {})
	var out_ex := {}
	var out_grid := {}
	if ex is Dictionary and grids is Dictionary:
		for z: String in (ex as Dictionary):
			if (grids as Dictionary).has(z):
				out_ex[z] = ex[z]
				out_grid[z] = grids[z]
	d["explored"] = out_ex
	d["explored_grid"] = out_grid
	d["save_version"] = 6
	return d

## Version 4 (M4b-M4c) -> 5 (M4d): the Whiteout's clock starts as a new hero's (clear, the full 10 minutes to go).
static func _migrate_from_4(d: Dictionary) -> Dictionary:
	d["whiteout"] = WhiteoutClock.fresh().to_dict()
	d["save_version"] = 5
	return d

## Version 3 (M4a) -> 4 (M4b): no quests done yet (the Sledge-Hound alive, Frostgate Mill's fire cold).
static func _migrate_from_3(d: Dictionary) -> Dictionary:
	d["quests"] = {}
	d["save_version"] = 4
	return d

## Version 2 (M1b-M3) -> 3 (M4a): the hero wakes in Saltwick Hold, its waypoint already found, no map explored.
## Nothing else changes: Cinders, gems and Tinder in the personal stash stay there (the material tab is in the
## shared stash's own file; a character migration never writes another file).
static func _migrate_from_2(d: Dictionary) -> Dictionary:
	d["location"] = TOWN
	d["waypoints"] = [TOWN]
	d["explored"] = {}
	d["save_version"] = 3
	return d

## Version 1 (M1a) -> 2 (M1b): M1a's stub Gutting Lancet becomes a real item in the main hand; the backpack,
## stash and Hearth-Pot start empty; the six skill slots take the M1a layout; the start chest is still shut.
static func _migrate_from_1(d: Dictionary) -> Dictionary:
	var lancet := Item.make_equip("gutting_lancet", "plain", 1, 0)
	lancet.uid = 1
	d["equipment"] = {"main_hand": lancet.to_dict()}
	d["backpack"] = []
	d["stash"] = []
	d["pot"] = []
	d["slots"] = M1A_SLOTS.duplicate()
	d["chest_opened"] = false
	d["filter"] = "default"
	d["labels"] = true
	d["forgings_known"] = []
	d["next_uid"] = 2
	d["save_version"] = 2
	return d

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
