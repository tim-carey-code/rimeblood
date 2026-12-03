class_name QuestBook
extends RefCounted
## M4f (docs/planning/QUESTS_PLAN.md §8): the quests, pure. No nodes: `handle(state, kind, tags)` takes one event, moves
## the hero's quests on and pays what they give, and returns the changes for the world to show (messages, drops on the
## ground, the tracker). Unit-tested in tools/tests/test_quests.gd.
##
## Data: data/quests/act_<n>.json (one file per act; ids snake_case) and data/quests/talk.json (who says what). A quest is
## active once every id in its `requires` is done and, when it has `start`, one of those events happened; with no `start`
## it is active as soon as its requirements are. Its steps run in order. An event matching a later step completes every
## step before it too (a thaw means you had the block and the Tinder), except that a talk step is never skipped. A
## `flag` step is done as soon as the flag is set (Shipped flags: sledge_hound_slain, frostgate_relit, skarrow_slain),
## even if it was set before the quest began. Once per character (Decided Q5): a done quest never starts again.
##
## Events (`kind`, with the tags it is matched against):
##   talk [npc]              the talk panel finished a quest conversation with that person
##   reach [zone id]         the hero entered a zone
##   near [thing]            the hero came within reach of a quest place (Drift Road's wrecked sledges: "sledge")
##   waypoint [zone id]      a waypoint touched
##   portal ["town"]         a town portal taken home
##   home ["town"]           the hero came back to a town by any way (a portal, a waypoint, on foot)
##   kill [family, variant, title id]   an enemy died (a unique's title id: unique_barrows_3_0 is the Kept Thane)
##   pickup / buy [kind, id, base/sockets]   an item picked up or bought ("frozen", "tinder", "gutting_lancet/2")
##   stoke [recipe id]       the Hearth-Pot made a recipe
##   forge [forging id]      a Forging formed
##   open_panel [panel]      a screen opened ("pot")
##   event_done [event id]   a zone event won
##   flag [flag id]          a quest flag set (the Overworld raises one per Shipped flag)
##
## Changes returned (Array of Dictionary): {"type": "start", "quest"}, {"type": "step", "quest", "step"} (the step now
## current), {"type": "give", "quest", "items": [Item], "spill": [Item]} (spill: no room, for the ground),
## {"type": "line", "quest", "line"} (a step's own short line, said as it is done: C1),
## {"type": "done", "quest", "reward", "levels", "spill"} (a reward's "card" is the act card the world then shows).

const QUEST_FILES := ["res://data/quests/act_1.json"]
const TALK_PATH := "res://data/quests/talk.json"

static var _defs := {}
static var _order: Array[String] = []
static var _talk := {}

# --- Data ---------------------------------------------------------------------------------------

static func defs() -> Dictionary:
	if _defs.is_empty():
		var rows := []
		for path: String in QUEST_FILES:
			var d: Variant = JSON.parse_string(FileAccess.get_file_as_string(path))
			if not d is Dictionary:
				push_error("QuestBook: cannot parse %s" % path)
				continue
			for qid: String in (d.quests as Dictionary):
				var q: Dictionary = d.quests[qid]
				q["id"] = qid
				q["act"] = int(d.get("act", 1))
				q["chapter"] = int(d.get("chapter", 1))
				_defs[qid] = q
				rows.append([int(q.act), int(q.get("order", 0)), qid])
		rows.sort()
		_order.clear()
		for r: Array in rows:
			_order.append(str(r[2]))
	return _defs

static func quest(qid: String) -> Dictionary:
	return defs().get(qid, {})

## Every quest id, by act then order.
static func ids() -> Array[String]:
	defs()
	return _order

static func steps(qid: String) -> Array:
	return quest(qid).get("steps", [])

static func talk_data() -> Dictionary:
	if _talk.is_empty():
		var d: Variant = JSON.parse_string(FileAccess.get_file_as_string(TALK_PATH))
		_talk = d if d is Dictionary else {}
	return _talk

## A conversation's line ids, in order.
static func conversation(id: String) -> Array:
	return (talk_data().get("conversations", {}) as Dictionary).get(id, [])

## A town person's talk: {"greet", "service", "act_1": [...], ...} or {}.
static func town(npc: String) -> Dictionary:
	return (talk_data().get("town", {}) as Dictionary).get(npc, {})

## True when Tim has written or signed off this line (no DRAFT tag).
## A town person's view of what is happening: their "after" lines for the latest done quest that has some (by the act's
## order), else their act's lines; with none for the hero's act yet, the latest act's that has some (C1: The Drag Marks
## moves the act on before Act 2's talk exists). Tova stops saying the sledge is late once you have found it (owner,
## 2026-12-02).
static func town_lines(st: CharacterState, npc: String) -> Array:
	var t := town(npc)
	var after: Dictionary = t.get("after", {})
	for a in range(st.act, 0, -1):
		# An act's "after" lines only win within that act: Act 2's own lines beat an Act 1 quest's.
		var best := ""
		for qid: String in after.keys():
			if int(quest(qid).get("act", 0)) == a and is_done(st, qid) and (best == "" or int(quest(qid).get("order", 0)) > int(quest(best).get("order", 0))):
				best = qid
		if best != "":
			return after[best]
		if t.has("act_%d" % a):
			return t["act_%d" % a]
	return []

## An act card (data/quests/talk.json "cards"): {"title", "picture", "lines"} or {}.
static func card(id: String) -> Dictionary:
	return (talk_data().get("cards", {}) as Dictionary).get(id, {})

## Every act card, in the book's order (act_1, act_2, ...).
static func card_ids() -> Array[String]:
	var out: Array[String] = []
	for k: String in (talk_data().get("cards", {}) as Dictionary).keys():
		out.append(k)
	out.sort_custom(func(a: String, b: String) -> bool: return a.naturalnocasecmp_to(b) < 0)
	return out

static func is_final(line_id: String) -> bool:
	return (talk_data().get("final", []) as Array).has(line_id.split("@")[0])

# --- Reading the hero's quests -------------------------------------------------------------------

static func is_done(st: CharacterState, qid: String) -> bool:
	return bool(st.quests.get(qid, false))

static func is_active(st: CharacterState, qid: String) -> bool:
	return st.quest_steps.has(qid)

## The index of an active quest's current step (-1 if it is not active).
static func step_index(st: CharacterState, qid: String) -> int:
	return int((st.quest_steps.get(qid, {}) as Dictionary).get("step", -1)) if is_active(st, qid) else -1

static func current_step(st: CharacterState, qid: String) -> Dictionary:
	var i := step_index(st, qid)
	var s := steps(qid)
	return s[i] if i >= 0 and i < s.size() else {}

## Active quests, by act then order (main first within an act).
static func active(st: CharacterState) -> Array[String]:
	var out: Array[String] = []
	for qid in ids():
		if is_active(st, qid):
			out.append(qid)
	return out

## The quest the tracker shows: the one pinned in the Journal while it runs, else the active main quest of lowest order
## whose current step is not 'background' (a drop to find), else the first background one ("" if none).
static func tracked(st: CharacterState) -> String:
	if st.tracked != "" and is_active(st, st.tracked):
		return st.tracked
	var first := ""
	for qid in active(st):
		if str(quest(qid).get("kind", "main")) == "main":
			if not bool(current_step(st, qid).get("background", false)):
				return qid
			if first == "":
				first = qid
	return first                                  # only background steps left (a drop to find): the first of them

## The tracker's line for a quest's current step: the string id quest_<id>_<step>.
static func step_text_id(st: CharacterState, qid: String) -> String:
	var s := current_step(st, qid)
	return "quest_%s_%s" % [qid, str(s.get("id", ""))] if not s.is_empty() else ""

## The quest conversation waiting for `npc`: {"quest", "talk"} for the first active quest whose current step is a talk
## with them, else {}.
static func talk_for(st: CharacterState, npc: String) -> Dictionary:
	for qid in active(st):
		var s := current_step(st, qid)
		if str(s.get("on", "")) == "talk" and str(s.get("target", "")) == npc:
			return {"quest": qid, "talk": str(s.get("talk", ""))}
	return {}

## People with a quest conversation waiting (the ember mark over their heads).
static func npcs_waiting(st: CharacterState) -> Array[String]:
	var out: Array[String] = []
	for qid in active(st):
		var s := current_step(st, qid)
		if str(s.get("on", "")) == "talk" and not out.has(str(s.get("target", ""))):
			out.append(str(s.target))
	return out

## Pins an active quest in the Journal (the tracker and the map marker follow it); pinning the pinned one, or a quest
## not running, unpins (the tracker falls back to the main quest). Returns the quest tracked now.
static func track(st: CharacterState, qid: String) -> String:
	st.tracked = "" if qid == st.tracked or not is_active(st, qid) else qid
	return tracked(st)

## Where an active quest's current step is, for the map marker: the step's `where` ({zone, and place, obstacle or
## unique}), or {} for a step done in a screen (the pot, sockets, a portal).
static func where(st: CharacterState, qid: String) -> Dictionary:
	return current_step(st, qid).get("where", {})

## Done quests, in the book's order.
static func done_ids(st: CharacterState) -> Array[String]:
	var out: Array[String] = []
	for qid in ids():
		if is_done(st, qid):
			out.append(qid)
	return out

## The Journal's step list for a quest: [string id, "done" | "now"] for each step reached so far (all done once the
## quest is). Steps ahead are not shown.
static func journal_steps(st: CharacterState, qid: String) -> Array:
	var out := []
	var s := steps(qid)
	var upto := s.size() if is_done(st, qid) else step_index(st, qid) + 1
	for i in mini(upto, s.size()):
		var now := not is_done(st, qid) and i == upto - 1
		out.append(["quest_%s_%s" % [qid, str(s[i].get("id", ""))], "now" if now else "done"])
	return out

## A reward in words ("2 stat points, 150 gold, Recipe: Thaw").
static func reward_text(r: Dictionary) -> String:
	var parts: Array[String] = []
	if int(r.get("skill_points", 0)) > 0:
		parts.append(GameData.text("reward_skill_points") % int(r.skill_points))
	if int(r.get("stat_points", 0)) > 0:
		parts.append(GameData.text("reward_stat_points") % int(r.stat_points))
	if int(r.get("gold", 0)) > 0:
		parts.append(GameData.text("reward_gold") % int(r.gold))
	if int(r.get("xp", 0)) > 0:
		parts.append(GameData.text("reward_xp") % int(r.xp))
	var recs: Array[String] = []
	for rec: String in r.get("recipes", []):
		recs.append(GameData.text("recipe_name_" + rec))
	if not recs.is_empty():
		parts.append(GameData.text("reward_recipes") % ", ".join(recs))
	for row: Array in r.get("items", []):
		var it := Item.make(str(row[0]), str(row[1]), int(row[2]) if row.size() > 2 else 1)
		parts.append(("%d x %s" % [int(row[2]), it.display_name()]) if row.size() > 2 and int(row[2]) > 1 and it.stack_max() == 1 else it.display_name())
	return ", ".join(parts)

## True when an active quest's current step waits on this event kind (the Overworld checks quest places only then).
static func wants(st: CharacterState, kind: String) -> bool:
	for qid in active(st):
		if _kinds(current_step(st, qid)).has(kind):
			return true
	return false

# --- Events ---------------------------------------------------------------------------------------

## Takes one event; returns the changes (see the top). Starts quests whose requirements are met, moves each active quest
## on, pays rewards, and repeats until nothing more changes (a quest done can start the next).
static func handle(st: CharacterState, kind: String, tags: Array) -> Array:
	var changes := []
	_check_saved_steps(st)
	_start_quests(st, kind, tags, changes)
	for qid in active(st):
		_advance(st, qid, kind, tags, changes)
	_settle(st, changes)
	if not changes.is_empty():
		st.changed.emit()
	return changes

## No event: starts what a new or loaded hero should have running, and catches up flags already set. Safe to call any time.
static func refresh(st: CharacterState) -> Array:
	var changes := []
	_settle(st, changes)
	if not changes.is_empty():
		st.changed.emit()
	return changes

static func _settle(st: CharacterState, changes: Array) -> void:
	_check_saved_steps(st)
	for guard in 32:
		var before := changes.size()
		_start_quests(st, "", [], changes)
		for qid in active(st):
			_catch_up(st, qid, changes)
		if changes.size() == before:
			return

## A saved step that no longer fits the quest's data (review 2026-12-03: Tallow, Then Soot lost a step, What the Ice Keeps
## gained two, under the same save version): a quest the act no longer has is dropped; an index past the end goes to the
## last step, so the quest can still finish.
static func _check_saved_steps(st: CharacterState) -> void:
	for qid: String in st.quest_steps.keys():
		var n := steps(qid).size()
		if not defs().has(qid) or n == 0:
			st.quest_steps.erase(qid)
		elif int((st.quest_steps[qid] as Dictionary).get("step", 0)) >= n:
			st.quest_steps[qid] = {"step": n - 1}

static func _kinds(step: Dictionary) -> Array:
	var on: Variant = step.get("on", "")
	return on if on is Array else [str(on)]

static func _matches(step: Dictionary, kind: String, tags: Array) -> bool:
	return kind != "" and _kinds(step).has(kind) and tags.has(str(step.get("target", "")))

static func _start_quests(st: CharacterState, kind: String, tags: Array, changes: Array) -> void:
	for qid in ids():
		if is_done(st, qid) or is_active(st, qid):
			continue
		var q := quest(qid)
		var ok := true
		for need: String in q.get("requires", []):
			ok = ok and is_done(st, need)
		if not ok:
			continue
		var starts: Array = q.get("start", [])
		if not starts.is_empty():
			var fired := false
			for s: Dictionary in starts:
				fired = fired or _matches(s, kind, tags) or (str(s.get("on", "")) == "flag" and st.quests.has(str(s.get("target", ""))))
			if not fired:
				continue
		st.quest_steps[qid] = {"step": 0}
		changes.append({"type": "start", "quest": qid})

## An event against one active quest: the first step it matches, scanning from the current one and stopping at the first
## talk step (a talk is never skipped, and a talk counts only when it is the current step).
static func _advance(st: CharacterState, qid: String, kind: String, tags: Array, changes: Array) -> void:
	var s := steps(qid)
	var cur := step_index(st, qid)
	for j in range(cur, s.size()):
		var step: Dictionary = s[j]
		if str(step.get("on", "")) == "talk" and j > cur:
			return                                # a talk is never skipped, and counts only when it is the current step
		if bool(step.get("current_only", false)) and j > cur:
			continue                              # e.g. "go home": walking home early must not skip the steps before it
		if _matches(step, kind, tags):
			_complete_through(st, qid, j, changes)
			return
		if str(step.get("on", "")) == "talk":
			return

## Flag steps whose flag is already set, stoke steps whose recipe is already known, forge steps whose Forging is already
## known and kill steps whose named enemy is already slain (and every non-talk step before them), are done.
static func _catch_up(st: CharacterState, qid: String, changes: Array) -> void:
	var s := steps(qid)
	var cur := step_index(st, qid)
	if cur < 0:
		return
	var upto := -1
	for j in range(cur, s.size()):
		var step: Dictionary = s[j]
		if str(step.get("on", "")) == "talk":
			break
		if _kinds(step).has("flag") and bool(st.quests.get(str(step.get("target", "")), false)):
			upto = j
		# A recipe already found by stoking before the quest reached it (the pot is open from the start) counts.
		if _kinds(step).has("stoke") and st.recipes_known.has(str(step.get("target", ""))):
			upto = j
		# A Forging already made, and a named enemy already slain (the Kept Thane killed before Edda sent you), count.
		# An item already in the backpack (a Frozen block found before Hessa asked) counts for a pickup step.
		if _kinds(step).has("pickup") and _carries(st, str(step.get("target", ""))):
			upto = j
		if _kinds(step).has("forge") and st.forgings_known.has(str(step.get("target", ""))):
			upto = j
		if _kinds(step).has("kill") and bool(st.quests.get("slain_" + str(step.get("target", "")), false)):
			upto = j
	if upto >= 0:
		_complete_through(st, qid, upto, changes)

static func _complete_through(st: CharacterState, qid: String, j: int, changes: Array) -> void:
	var s := steps(qid)
	var cur := step_index(st, qid)
	for k in range(cur, j + 1):
		var step: Dictionary = s[k]
		if step.has("gives"):
			var flag := "%s_%s_given" % [qid, str(step.get("id", k))]
			if not bool(st.quests.get(flag, false)):
				st.quests[flag] = true
				var given := _give_items(st, step.gives)
				var from := str(step.target) if str(step.get("on", "")) == "talk" else ""   # "" = found (the relief sledge's coals)
				changes.append({"type": "give", "quest": qid, "items": given[0], "spill": given[1], "from": from})
		if str(step.get("line", "")) != "":
			changes.append({"type": "line", "quest": qid, "line": str(step.line)})
	if j + 1 >= s.size():
		_finish(st, qid, changes)
	else:
		st.quest_steps[qid] = {"step": j + 1}
		changes.append({"type": "step", "quest": qid, "step": j + 1})

static func _finish(st: CharacterState, qid: String, changes: Array) -> void:
	st.quest_steps.erase(qid)
	st.quests[qid] = true
	var r: Dictionary = quest(qid).get("reward", {})
	var levels := pay(st, r)
	var given := _give_items(st, r.get("items", []))
	changes.append({"type": "done", "quest": qid, "reward": r, "levels": levels, "spill": given[1]})

## Pays a reward's points, gold, XP, recipes, flags and the story position (`act`: it only moves on, never back; the act card
## is the world's to show, and the card is seen once shown). Items are given by the caller. Returns levels gained.
static func pay(st: CharacterState, r: Dictionary) -> int:
	st.skill_points += int(r.get("skill_points", 0))
	st.stat_points += int(r.get("stat_points", 0))
	st.gold += int(r.get("gold", 0))
	for rec: String in r.get("recipes", []):
		st.learn_recipe(rec)
	for f: String in r.get("flags", []):
		st.quests[f] = true
	if r.has("act"):
		st.act = maxi(st.act, int(r.act))
	if r.has("chapter"):
		st.chapter = maxi(st.chapter, int(r.chapter))
	var levels := 0
	if int(r.get("xp", 0)) > 0:
		levels = st.add_xp(float(r.xp))
	return levels

## Makes [[kind, id, n], ...] into items in the backpack. Returns [given items, spill (no room)].
static func _give_items(st: CharacterState, rows: Array) -> Array:
	var given: Array[Item] = []
	var spill: Array[Item] = []
	for row: Array in rows:
		if str(row[0]) == "equip":        # ["equip", base, rarity, level, sockets]: one piece of equipment
			var eq := Item.make_equip(str(row[1]), str(row[2]), int(row[3]), int(row[4]) if row.size() > 4 else 0)
			st.new_item(eq)
			given.append(eq)
			if not st.backpack.add(eq):
				spill.append(eq)
			continue
		var n := int(row[2]) if row.size() > 2 else 1
		var batch: Array[Item] = []
		var probe := Item.make(str(row[0]), str(row[1]))
		if probe.stack_max() > 1:
			batch.append(Item.make(str(row[0]), str(row[1]), n))
		else:
			for i in n:
				batch.append(Item.make(str(row[0]), str(row[1])))
		for it in batch:
			st.new_item(it)
			given.append(it)
			if not st.backpack.add(it):
				spill.append(it)
	return [given, spill]

static func _carries(st: CharacterState, tag: String) -> bool:
	for it: Item in st.backpack.items():
		if item_tags(it).has(tag):
			return true
	return false

## The tags an item raises for pickup and buy events: its kind, its id, and base/sockets for equipment.
static func item_tags(it: Item) -> Array:
	var tags := [it.kind, it.id]
	if it.is_equipment():
		tags.append("%s/%d" % [it.id, it.sockets])
	return tags

# --- Save v6 -> v7 ---------------------------------------------------------------------------------

## What a v6 hero's flags say about Act 1 (QUESTS_PLAN §8.3, the 2026-12-02 review): sledge_hound_slain means Q1-Q4 are
## behind him and Q5 waits at the relight; frostgate_relit means Q5 is done; skarrow_slain means Q6 and Q7 are done.
## Inferred quests pay their points (not items, gold, XP or recipes: the recipes stay as v6 has them; the relight point is
## already paid). Works on the save
## dictionary (CharacterState.migrate); returns it.
static func infer_v6(d: Dictionary) -> Dictionary:
	var flags: Dictionary = d.get("quests", {}) if d.get("quests") is Dictionary else {}
	var done: Array[String] = []
	var at := {}
	if bool(flags.get("sledge_hound_slain", false)):
		done.append_array(["the_quay_pot", "the_relief_sledge", "what_the_ice_keeps", "tallow_then_soot"])
		at["the_sledge_going_north"] = 2
	if bool(flags.get("frostgate_relit", false)):
		at.erase("the_sledge_going_north")
		done.append("the_sledge_going_north")
	if bool(flags.get("skarrow_slain", false)):
		done.append_array(["the_kept_dead", "skarrows_table"])
	var skill := 0
	var stat := 0
	for qid in done:
		flags[qid] = true
		var r: Dictionary = quest(qid).get("reward", {})
		skill += int(r.get("skill_points", 0))
		stat += int(r.get("stat_points", 0))
	# An old hero who opened the start chest already has its kit (the Soot, Rough Amber and Tallow that the relief
	# sledge's wreck and Brannoc give now): neither gives it twice.
	if bool(d.get("chest_opened", false)):
		flags["the_quay_pot_talk_given"] = true
		flags["the_relief_sledge_wreck_given"] = true
	var steps_out := {}
	for qid: String in at:
		steps_out[qid] = {"step": int(at[qid])}
	d["quests"] = flags
	d["quest_steps"] = steps_out
	d["skill_points"] = int(d.get("skill_points", 0)) + skill
	d["stat_points"] = int(d.get("stat_points", 0)) + stat
	return d
