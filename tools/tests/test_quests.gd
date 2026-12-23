extends "res://tools/tests/test_base.gd"
## M4f (docs/planning/QUESTS_PLAN.md §8, slice Q-1): the quest book, pure. Act 1's data (titles locked by the story bible,
## every step's tracker line, every conversation and line present, the drafts tagged), each event kind moving a step on,
## the rules (a later step completes the ones before it, a talk is never skipped, flags already set are caught up, once per
## character), what quests give and pay (points, gold, XP, recipes, items, the backpack full), the recipe book's data.
## Writes nothing. Run:
##   godot --headless --audio-driver Dummy --fixed-fps 60 --path . res://tools/tests/test_quests.tscn

const LOCKED := {"the_quay_pot": "The Quay Pot", "the_relief_sledge": "The Relief Sledge", "what_the_ice_keeps": "What the Ice Keeps",
	"tallow_then_soot": "Tallow, Then Soot", "the_sledge_going_north": "The Sledge Going North", "the_kept_dead": "The Kept Dead",
	"skarrows_table": "Skarrow's Table", "the_drag_marks": "The Drag Marks"}
const KINDS := ["talk", "reach", "near", "waypoint", "portal", "home", "kill", "pickup", "buy", "stoke", "forge", "open_panel", "event_done", "flag"]

func run() -> void:
	_data()
	_events()
	_rules()
	_rewards()
	_recipes()

func fresh() -> CharacterState:
	var st := CharacterState.new()
	st.reset_new(0)
	QuestBook.refresh(st)
	return st

func _data() -> void:
	var ids := QuestBook.ids()
	check(ids == ["the_relief_sledge", "the_quay_pot", "tallow_then_soot", "what_the_ice_keeps", "the_sledge_going_north", "the_kept_dead", "skarrows_table", "the_drag_marks", "the_cutters"],
		"Act 1's eight main quests in order plus the side quest (C1): %s" % ", ".join(ids))
	var titles_ok := true
	for qid: String in LOCKED:
		titles_ok = titles_ok and GameData.text("quest_" + qid) == LOCKED[qid]
	check(titles_ok, "every title is the bible's locked title")
	var lines_ok := true
	var missing: Array[String] = []
	for qid in ids:
		for s: Dictionary in QuestBook.steps(qid):
			var kinds: Array = s.on if s.on is Array else [s.on]
			for k: String in kinds:
				if not KINDS.has(k):
					missing.append("%s: kind %s" % [qid, k])
			if not GameData.has_text("quest_%s_%s" % [qid, s.id]):
				missing.append("quest_%s_%s" % [qid, s.id])
			if str(s.get("line", "")) != "" and not GameData.has_text(str(s.line)):
				missing.append(str(s.line))
			if str(s.on) == "talk":
				var conv := QuestBook.conversation(str(s.get("talk", "")))
				if conv.is_empty():
					missing.append("conversation " + str(s.get("talk", "")))
				for l: String in conv:
					if not GameData.has_text(l):
						missing.append(l)
		var sl := str(QuestBook.quest(qid).get("start_line", ""))
		if sl != "" and not GameData.has_text(sl):
			missing.append(sl)
	for npc: String in ["brannoc", "tova", "hessa", "edda"]:
		var t := QuestBook.town(npc)
		var all := [str(t.get("greet", "")), str(t.get("service", ""))] + Array(t.get("act_1", []))
		for qid: String in (t.get("after", {}) as Dictionary).keys():
			if not QuestBook.ids().has(qid):
				missing.append("after " + qid)
			all += Array(t.after[qid])
		for l: String in all:
			if not GameData.has_text(l):
				missing.append(l)
	lines_ok = missing.is_empty()
	check(lines_ok, "every step has a tracker line, every talk step a conversation, every line its words, every town person a greeting, a service and Act 1's view (%s)" % ", ".join(missing))
	check(not QuestBook.is_final("brannoc_qp_1") and QuestBook.is_final("brannoc_ts_4") and (QuestBook.talk_data().final as Array) == ["brannoc_ts_4"],
		"every line is a DRAFT until Tim signs it off (talk.json 'final': only the Banked Fire line he picked, 2026-12-03)")
	var st_t := fresh()
	var before := QuestBook.town_lines(st_t, "tova")
	st_t.quests["the_relief_sledge"] = true
	check(before == QuestBook.town("tova").act_1 and QuestBook.town_lines(st_t, "tova") != before and QuestBook.town_lines(st_t, "brannoc") == QuestBook.town("brannoc").act_1,
		"Tova stops saying the sledge is late once The Relief Sledge is done (her 'after' lines); the others keep their act's")
	check(TalkPanel.speaker_of("hero_qp_1") == "hero" and TalkPanel.speaker_of("brannoc_qp_1") == "brannoc", "a line's speaker is its id's first word")
	# Act 1's points (Decided Q6, N2): the quests here give 1 skill (Skarrow's Table; the relight's is zones.json's) and 2
	# stat (The Relief Sledge; The Miller's Ledger, a side quest, gives the other 2).
	var skill := 0
	var stat := 0
	var xp := 0
	var xp_all := 0
	for qid in ids:
		var r: Dictionary = QuestBook.quest(qid).get("reward", {})
		skill += int(r.get("skill_points", 0))
		stat += int(r.get("stat_points", 0))
		xp_all += int(r.get("xp", 0))
		if qid != "the_drag_marks":
			xp += int(r.get("xp", 0))     # The Drag Marks' 150 is carved from the Falls Road's event (the Lowering), not these two
	check(skill == 1 and stat == 2 and int(GameData.zone("frostgate_mill").relight.get("skill_points", 1)) == 1,
		"Act 1's main quests give 1 skill and 2 stat points; the relight's point stays in zones.json (2 skill in all)")
	var events: Dictionary = GameData.world().events
	check(xp_all <= int(0.03 * Rules.xp_for_level(11)) and int(events.keep_the_cairn_lit.xp) + int(events.free_the_frozen.xp) + xp == 780,
		"quest XP (%d) is at most 3%% of Act 1's (%d) and carved out of the events line (Q1-Q7's from the two events: still 780 with it)" % [xp_all, Rules.xp_for_level(11)])
	var ts := QuestBook.steps("tallow_then_soot")
	check(str(ts[0].get("gives", [])).replace(".0", "") == str([["equip", "gutting_lancet", "plain", 1, 2]]) and not ts.any(func(x: Dictionary) -> bool: return x.on == "buy")
		and int(QuestBook.quest("tallow_then_soot").reward.get("gold", 0)) == 0,
		"Tallow, Then Soot: Brannoc gives the 2-socket lancet (owner playtest: a new hero has no gold), nothing to buy, no refund")
	for qid in ids:
		var r: Dictionary = QuestBook.quest(qid).get("reward", {})
		for row: Array in r.get("items", []):
			if str(row[0]) == "frozen":
				check(false, "%s gives a Frozen block (never: AGENTS.md)" % qid)

func _events() -> void:
	var st := fresh()
	check(QuestBook.active(st) == ["the_relief_sledge"] and QuestBook.tracked(st) == "the_relief_sledge" and QuestBook.talk_for(st, "tova").talk == "relief_sledge_give",
		"a new hero: only The Relief Sledge is running, and Tova has its first conversation (owner 2026-12-02: the road first)")
	check(QuestBook.npcs_waiting(st) == ["tova"], "Tova carries the mark")
	var count := func(kind: String, id: String) -> int:
		var n := 0
		for it: Item in st.backpack.items():
			if it.kind == kind and it.id == id:
				n += it.count if it.stack_max() > 1 else 1
		return n
	# near, waypoint, portal
	QuestBook.handle(st, "near", ["sledge"])
	check(QuestBook.step_index(st, "the_relief_sledge") == 0, "a talk step is never skipped (the sledges before Tova's job count for nothing)")
	QuestBook.handle(st, "talk", ["tova"])
	var found := QuestBook.handle(st, "near", ["sledge"])
	check(QuestBook.step_index(st, "the_relief_sledge") == 2 and count.call("cinder", "soot") == 4 and count.call("cinder", "tallow") == 1
		and found.any(func(c: Dictionary) -> bool: return c.type == "give" and c.from == ""), "near: the wrecked sledge, and its coals (4 Soot, 1 Tallow) found")
	QuestBook.handle(st, "near", ["sledge"])
	check(count.call("cinder", "soot") == 4, "the wreck's coals are found once")
	QuestBook.handle(st, "waypoint", ["blackpine"])
	check(QuestBook.step_index(st, "the_relief_sledge") == 2, "waypoint: another zone's does not count")
	QuestBook.handle(st, "home", ["town"])
	check(QuestBook.step_index(st, "the_relief_sledge") == 2, "audit: going home before the waystone skips nothing (the home step counts only when current)")
	QuestBook.handle(st, "waypoint", ["drift_road"])
	QuestBook.handle(st, "home", ["town"])
	check(QuestBook.step_index(st, "the_relief_sledge") == 4, "waypoint, then home by any way (a portal, the waystone or the road)")
	var stat0 := st.stat_points
	QuestBook.handle(st, "talk", ["tova"])
	check(QuestBook.is_done(st, "the_relief_sledge") and st.stat_points == stat0 + 2 and QuestBook.active(st) == ["the_quay_pot", "what_the_ice_keeps", "the_sledge_going_north"]
		and QuestBook.tracked(st) == "the_quay_pot" and QuestBook.npcs_waiting(st) == ["brannoc", "hessa"],
		"Tova: done, 2 stat points; The Quay Pot starts (tracked), Brannoc and Hessa carry the mark; the drag marks north start The Sledge Going North")
	# talk (gives the amber)
	var ch := QuestBook.handle(st, "talk", ["brannoc"])
	check(QuestBook.step_index(st, "the_quay_pot") == 1 and count.call("gem", "amber_rough") == 3
		and ch.any(func(c: Dictionary) -> bool: return c.type == "give" and c.from == "brannoc"), "talk: Brannoc gives 3 Rough Amber, and the step moves on")
	QuestBook.handle(st, "talk", ["brannoc"])
	check(QuestBook.step_index(st, "the_quay_pot") == 1, "talking again does not skip the pot")
	# open_panel
	QuestBook.handle(st, "open_panel", ["stash"])
	check(QuestBook.step_index(st, "the_quay_pot") == 1, "open_panel: another screen is not the pot")
	QuestBook.handle(st, "open_panel", ["pot"])
	check(QuestBook.step_index(st, "the_quay_pot") == 2, "open_panel: opening the pot")
	# stoke
	QuestBook.handle(st, "stoke", ["brighten"])
	check(QuestBook.step_index(st, "the_quay_pot") == 4, "stoke: Brighten first counts for Kindle Up too (a later step completes the ones before it)")
	QuestBook.handle(st, "talk", ["brannoc"])
	check(QuestBook.is_done(st, "the_quay_pot") and st.recipes_known.has("kindle_up") and st.recipes_known.has("brighten") and QuestBook.is_active(st, "tallow_then_soot"),
		"talk: done; Kindle Up and Brighten learned; Tallow, Then Soot starts at once")
	# his lancet given, forge
	var lancets := func() -> int:
		return st.backpack.items().filter(func(it: Item) -> bool: return it.id == "gutting_lancet" and it.sockets == 2).size()
	var l0: int = lancets.call()
	var lancet_gift := QuestBook.handle(st, "talk", ["brannoc"])
	check(lancets.call() == l0 + 1 and lancet_gift.any(func(c: Dictionary) -> bool: return c.type == "give"), "Brannoc's talk gives the 2-socket Plain Gutting Lancet")
	QuestBook.handle(st, "forge", ["banked_fire"])
	var gold0 := st.gold
	QuestBook.handle(st, "talk", ["brannoc"])
	check(QuestBook.is_done(st, "tallow_then_soot") and st.gold == gold0, "forge and show: done (the lancet was the reward)")
	# Hessa in person (owner 2026-12-02): her quest runs once the road is done; a block found before she asks counts.
	check(QuestBook.step_index(st, "what_the_ice_keeps") == 0 and QuestBook.npcs_waiting(st).has("hessa"), "What the Ice Keeps runs once the road is done: Hessa carries the mark")
	var ice_block := Loot.make_frozen("lancet", 5, 0.0, "normal")
	st.backpack.add(ice_block)
	QuestBook.handle(st, "pickup", QuestBook.item_tags(ice_block))
	check(QuestBook.step_index(st, "what_the_ice_keeps") == 0, "a block picked up before Hessa talks does not skip her talk")
	QuestBook.handle(st, "talk", ["hessa"])
	check(QuestBook.step_index(st, "what_the_ice_keeps") == 2, "talk: Hessa asks; the block already carried counts (next: Tinder)")
	QuestBook.handle(st, "buy", ["tinder", "tinder"])
	QuestBook.handle(st, "stoke", ["thaw"])
	check(QuestBook.step_index(st, "what_the_ice_keeps") == 4 and QuestBook.npcs_waiting(st).has("hessa"), "buy (Tinder) and stoke (Thaw): back to Hessa")
	QuestBook.handle(st, "talk", ["hessa"])
	check(QuestBook.is_done(st, "what_the_ice_keeps") and st.recipes_known.has("thaw"), "show Hessa: done, Thaw known")
	# reach, flag, kill
	QuestBook.handle(st, "reach", ["frostgate_mill"])
	check(QuestBook.step_index(st, "the_sledge_going_north") == 1, "reach: the mill starts The Sledge Going North and does its first step")
	st.quests["sledge_hound_slain"] = true
	QuestBook.handle(st, "flag", ["sledge_hound_slain"])
	st.quests["frostgate_relit"] = true
	QuestBook.handle(st, "flag", ["frostgate_relit"])
	QuestBook.handle(st, "talk", ["edda"])
	check(QuestBook.is_done(st, "the_sledge_going_north") and QuestBook.is_active(st, "the_kept_dead"), "flag: the hound and the relight; Edda; The Kept Dead starts")
	QuestBook.handle(st, "reach", ["barrows_1"])
	QuestBook.handle(st, "reach", ["barrows_3"])
	QuestBook.handle(st, "kill", ["barrow_kin", "unique", "unique_barrows_1_0"])
	check(QuestBook.step_index(st, "the_kept_dead") == 2, "kill: another unique is not the Kept Thane")
	var xp0 := st.xp
	QuestBook.handle(st, "kill", ["barrow_kin", "unique", "unique_barrows_3_0"])
	check(QuestBook.is_done(st, "the_kept_dead") and st.xp == xp0 + 200 and QuestBook.is_active(st, "skarrows_table"), "kill: the Kept Thane; 200 XP; Skarrow's Table starts")
	QuestBook.handle(st, "event_done", ["keep_the_cairn_lit"])
	check(QuestBook.step_index(st, "skarrows_table") == 0, "event_done raises nothing Act 1 waits on")
	st.quests["skarrow_slain"] = true
	QuestBook.handle(st, "flag", ["skarrow_slain"])
	check(QuestBook.step_index(st, "skarrows_table") == 2, "flag: Skarrow slain without stepping into the hall first still counts (the hall step is behind it)")
	var sk0 := st.skill_points
	QuestBook.handle(st, "talk", ["tova"])
	check(QuestBook.is_done(st, "skarrows_table") and st.skill_points == sk0 + 1 and QuestBook.active(st) == ["the_drag_marks", "the_cutters"], "Tova: Skarrow's Table done, 1 skill point; The Drag Marks starts, and the Cutters with it")

func _rules() -> void:
	# Flags set before a quest begins are caught up when it does.
	var st := fresh()
	st.quests["sledge_hound_slain"] = true
	st.quests["frostgate_relit"] = true
	QuestBook.handle(st, "reach", ["frostgate_mill"])
	check(QuestBook.step_index(st, "the_sledge_going_north") == 3, "a quest that starts after its flags are set catches up to its talk step")
	# Once per character.
	st.quests["the_quay_pot"] = true
	st.quest_steps.erase("the_quay_pot")
	QuestBook.refresh(st)
	check(not QuestBook.is_active(st, "the_quay_pot"), "a done quest never starts again")
	# The kit (the wreck's coals, Brannoc's amber) is given once: an old hero who opened the start chest has it already.
	var st2 := fresh()
	st2.quests["the_relief_sledge_wreck_given"] = true
	QuestBook.handle(st2, "talk", ["tova"])
	QuestBook.handle(st2, "near", ["sledge"])
	check(st2.backpack.count() == 0 and QuestBook.step_index(st2, "the_relief_sledge") == 2, "an old hero who opened the start chest is not given the kit again")
	# A recipe found by stoking before The Quay Pot reached it counts (the pot is open from the start).
	var st_k := fresh()
	st_k.recipes_known.append("kindle_up")
	for ev: Array in [["talk", ["tova"]], ["near", ["sledge"]], ["waypoint", ["drift_road"]], ["portal", ["town"]], ["talk", ["tova"]], ["talk", ["brannoc"]], ["open_panel", ["pot"]]]:
		QuestBook.handle(st_k, ev[0], ev[1])
	check(QuestBook.step_index(st_k, "the_quay_pot") == 3, "Kindle Up already found by stoking: that step is caught up")
	# Audit 2026-12-02: a Forging already made, and a named enemy already slain, count when the quest reaches them.
	var st_f := fresh()
	st_f.forgings_known.append("banked_fire")
	st_f.quests["the_quay_pot"] = true
	QuestBook.handle(st_f, "talk", ["brannoc"])
	check(QuestBook.step_index(st_f, "tallow_then_soot") == 2, "Banked Fire made before Brannoc asked: the socket step is caught up")
	var st_t := fresh()
	st_t.quests["slain_unique_barrows_3_0"] = true
	st_t.quests["the_sledge_going_north"] = true
	QuestBook.refresh(st_t)
	check(QuestBook.is_done(st_t, "the_kept_dead") and QuestBook.is_active(st_t, "skarrows_table"),
		"the Kept Thane slain before Edda sent you down: The Kept Dead is caught up and Skarrow's Table starts")
	# A full backpack: what does not fit is returned for the ground.
	var st3 := fresh()
	while st3.backpack.add(Item.make_equip("ring", "plain", 1, 0)):
		pass
	QuestBook.handle(st3, "talk", ["tova"])
	var ch := QuestBook.handle(st3, "near", ["sledge"])
	var give: Dictionary = ch.filter(func(c: Dictionary) -> bool: return c.type == "give")[0]
	check((give.spill as Array).size() == 5 and (give.items as Array).size() == 5, "a full backpack: the wreck's 5 coals come back as spill (for the ground at his feet)")
	# A drop to find ('background') never leads the tracker while another main quest can.
	var st_b := fresh()
	st_b.quest_steps = {"what_the_ice_keeps": {"step": 1}, "the_sledge_going_north": {"step": 0}}
	check(QuestBook.tracked(st_b) == "the_sledge_going_north", "the tracker leads with the road north while a Frozen block is still to find")
	st_b.quest_steps = {"what_the_ice_keeps": {"step": 1}}
	check(QuestBook.tracked(st_b) == "what_the_ice_keeps", "with nothing else running, it shows the block")
	# Review 2026-12-03: a saved step past the quest's end (an older build's save) goes to the last step; a quest the act
	# no longer has is dropped.
	var st_s := fresh()
	for q: String in ["the_relief_sledge", "the_quay_pot"]:
		st_s.quests[q] = true
	st_s.quest_steps = {"tallow_then_soot": {"step": 3}, "no_such_quest": {"step": 0}}
	QuestBook.refresh(st_s)
	check(QuestBook.step_index(st_s, "tallow_then_soot") == 2 and not st_s.quest_steps.has("no_such_quest"),
		"an old save's step past the end goes to the last step (Show Brannoc); an unknown quest is dropped")
	QuestBook.handle(st_s, "talk", ["brannoc"])
	check(QuestBook.is_done(st_s, "tallow_then_soot"), "and the quest can still finish")
	# The save keeps the steps.
	var st4 := fresh()
	QuestBook.handle(st4, "talk", ["tova"])
	st4.ui_folds = ["forgings"] as Array[String]
	st4.events_done = ["free_the_frozen"] as Array[String]
	var back := CharacterState.new()
	var err := back.from_dict(JSON.parse_string(JSON.stringify(st4.to_dict())))
	check(err == "" and QuestBook.step_index(back, "the_relief_sledge") == 1 and back.chapter == 1 and back.act == 1
		and back.ui_folds == ["forgings"] and back.events_done == ["free_the_frozen"] and back.to_dict().save_version == 7,
		"save v7 round-trips quest steps, flags, chapter and act, folds and events done (%s)" % err)

func _rewards() -> void:
	var st := fresh()
	var lv := QuestBook.pay(st, {"xp": Rules.xp_for_level(3), "gold": 7, "skill_points": 1, "stat_points": 2, "recipes": ["thaw"], "flags": ["x_flag"]})
	check(lv == 2 and st.gold == 7 and st.skill_points == 1 + Rules.SKILL_POINTS_PER_LEVEL * 2 and st.stat_points == 2 + Rules.STAT_POINTS_PER_LEVEL * 2 and st.recipes_known == ["thaw"] and st.quests.has("x_flag"),
		"a reward pays XP (and levels), gold, points, recipes and flags")

func _recipes() -> void:
	var db := InventoryView.recipe_db()
	var ok := true
	for r: String in HearthPot.RECIPES:
		ok = ok and (db.recipes as Dictionary).has(r) and GameData.has_text(str(db.recipes[r].name))
	check(ok and InventoryView.recipe_groups() == ["hearth_pot", "forgings"], "recipes.json names every Hearth-Pot recipe; two groups, Hearth-Pot then Forgings")
