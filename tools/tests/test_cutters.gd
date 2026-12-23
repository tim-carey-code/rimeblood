extends "res://tools/tests/test_base_m4a.gd"
## C1 (docs/planning/briefs/C1_BRIEF.md §4.3): the Ice Mine's side quest, The Cutters (working title).
## - Pure: its data (Old Hessa gives it, a side quest, every line DRAFT, gold and 2 Tinder, never Frozen), it starts once
##   Skarrow's Table is done, the talk is never skipped, Mother Seamfast's death finishes it (also when she died first),
##   it never takes the tracker from the main quest unless pinned, the save keeps it.
## - In the world: Hessa's conversation through the panel, the map marker, killing Mother Seamfast on floor 2 pays it.
## Writes nothing. Run:
##   godot --headless --audio-driver Dummy --fixed-fps 60 --path . res://tools/tests/test_cutters.tscn

const Q := "the_cutters"
const SEAMFAST := "unique_ice_mine_2_0"
const ACT1 := ["the_relief_sledge", "the_quay_pot", "tallow_then_soot", "what_the_ice_keeps", "the_sledge_going_north", "the_kept_dead", "skarrows_table"]

func run() -> void:
	_data()
	_steps()
	await _in_world()

func after_skarrow(act1 := ACT1) -> CharacterState:
	var s := CharacterState.new()
	s.reset_new(0)
	for q: String in act1:
		s.quests[q] = true
	QuestBook.refresh(s)
	return s

func _data() -> void:
	var q := QuestBook.quest(Q)
	check(q.kind == "side" and q.giver == "hessa" and q.requires == ["skarrows_table"] and GameData.has_text("quest_" + Q),
		"The Cutters: a side quest, Old Hessa gives it, after Skarrow's Table")
	var ids: Array = QuestBook.steps(Q).map(func(s: Dictionary) -> String: return str(s.id))
	var texts := ids == ["talk", "seamfast"]
	for id: String in ids:
		texts = texts and GameData.has_text("quest_%s_%s" % [Q, id])
	check(texts, "its steps: Hessa, then Mother Seamfast (%s)" % ", ".join(ids))
	var conv := QuestBook.conversation("cutters_give")
	var draft := conv.size() == 4
	for l: String in conv:
		draft = draft and GameData.has_text(l) and not QuestBook.is_final(l)
	check(draft and TalkPanel.speaker_of(str(conv[0])) == "hessa", "Hessa's lines have words, all DRAFT until Tim signs them off")
	var r: Dictionary = q.reward
	check(int(r.gold) == 150 and r.items == [["tinder", "tinder", 2.0]] and not r.has("xp") and not r.has("skill_points") and not r.has("stat_points"),
		"its reward: gold and 2 Tinder; no XP, no points, nothing Frozen")

func _steps() -> void:
	check(not QuestBook.is_active(after_skarrow(ACT1.slice(0, 6)), Q), "during Skarrow's Table: not offered")
	var st := after_skarrow()
	check(QuestBook.is_active(st, Q) and QuestBook.talk_for(st, "hessa").get("talk") == "cutters_give"
		and QuestBook.tracked(st) == "the_drag_marks", "Skarrow's Table done: Hessa's talk waits; the main quest keeps the tracker")
	check(QuestBook.track(st, Q) == Q and QuestBook.where(st, Q).place == "hessa", "pinned in the Journal: the tracker follows it")
	QuestBook.handle(st, "talk", ["hessa"])
	check(QuestBook.step_index(st, Q) == 1 and QuestBook.where(st, Q) == {"zone": "ice_mine_2", "unique": SEAMFAST},
		"Hessa asked: the marker leads to the Red Seam")
	var gold := st.gold
	var ch := QuestBook.handle(st, "kill", ["rime_caller", "unique", SEAMFAST])
	check(QuestBook.is_done(st, Q) and st.gold == gold + 150 and ch.any(func(c: Dictionary) -> bool: return c.type == "done"),
		"Mother Seamfast slain: done, 150 gold")
	QuestBook.handle(st, "kill", ["rime_caller", "unique", SEAMFAST])
	check(st.gold == gold + 150, "once per hero: a second kill pays nothing")
	# Slain before Hessa asks: the talk still plays, then the quest is done at once.
	var early := after_skarrow()
	early.quests["slain_" + SEAMFAST] = true
	QuestBook.refresh(early)
	check(QuestBook.step_index(early, Q) == 0, "slain first: Hessa's talk is still not skipped")
	QuestBook.handle(early, "talk", ["hessa"])
	check(QuestBook.is_done(early, Q), "slain first: done as soon as she has asked")
	var mid := after_skarrow()
	QuestBook.handle(mid, "talk", ["hessa"])
	var back := CharacterState.new()
	var err := back.from_dict(JSON.parse_string(JSON.stringify(mid.to_dict())))
	check(err == "" and QuestBook.step_index(back, Q) == 1, "a save keeps the quest half done")

func _in_world() -> void:
	var w := await make_world()
	var st := w.player.state
	for q: String in ACT1:
		st.quests[q] = true
	st.quests["the_drag_marks"] = true
	st.quests["what_the_ice_keeps"] = true
	st.quest_steps.clear()
	w._start_quests()
	await frames(2)
	var m := w.current.place("Hessa")
	w.put_hero(w.crowd.ground(NavigationServer3D.map_get_closest_point(w.get_world_3d().navigation_map, m.global_position + Vector3(0, 0, -1.5))))
	await frames(2)
	w.use(w.nearest_use(w.player))
	await frames(2)
	var tp := w.talk
	check(tp.is_open and tp.current_line() == "hessa_cut_1", "Old Hessa: her question plays first")
	for i in 8:
		if tp.mode != "pages":
			break
		tp.next_page()
		await frames(1)
	tp.close()
	await frames(4)
	check(QuestBook.step_index(st, Q) == 1, "told: on to the Red Seam")
	st.tracked = Q
	var mk := w.quest_marker()
	check(not mk.is_empty() and not mk.here and mk.quest == Q, "the map marker leads out of Saltwick towards the mine")
	st.find_waypoint("ice_mine_2")
	await w.travel_to("ice_mine_2")
	await frames(10)
	var z := w.current
	check(z.zone_id == "ice_mine_2", "(setup) at the Red Seam's floor")
	var seam: Array = z.spawn_markers().filter(func(x: Marker3D) -> bool: return x.get_meta("variant") == "unique")
	var pack := w.spawn_pack(z, seam[0])
	var boss: Array = pack.filter(func(e: Enemy) -> bool: return e.variant == "unique")
	var gold := st.gold
	var tinder := _tinder(st)
	w.crowd.damage_enemy(boss[0], (boss[0] as Enemy).max_health * 3.0, w.player)
	await frames(10)
	check(QuestBook.is_done(st, Q) and st.gold >= gold + 150 and _tinder(st) == tinder + 2 and w.quest_log.has("done:%s" % Q),
		"Mother Seamfast slain in the mine: done, 150 gold and 2 Tinder (%d, %d)" % [st.gold - gold, _tinder(st) - tinder])

func _tinder(st: CharacterState) -> int:
	var n := 0
	for it: Item in st.backpack.items():
		if it.kind == "tinder":
			n += it.count
	return n
