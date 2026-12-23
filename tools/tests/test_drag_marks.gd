extends "res://tools/tests/test_base_m4a.gd"
## C1 (docs/planning/briefs/C1_BRIEF.md §4.2, slice S3): quest 8, The Drag Marks, and Act 1's act card.
## - The quest, pure: its data (the bible's locked title, Tova gives it, every step's line, the DRAFT talk), it runs as soon
##   as Skarrow's Table is done (so the Mill Head gate, which opens on it, is open from then on; an old hero past Skarrow
##   gets it on load), its steps (Tova; through the gate onto the Falls Road; near the windlass, with the hero's line; near
##   the Mirewold edge), the talk never skipped, its reward (150 XP, the act moves on to 2 and never back, the chapter stays
##   1, the card), town talk after the act moves on, the card's data, the save.
## - In the world: Tova's ember rune and her conversation through the panel, the map marker on the way to the gate, the
##   "near" steps found by a Places marker's kind or name (and an edge marker's id), the hero's line on the message line,
##   the card at the end (paused world, buttons held, A turns the line, B skips, nothing under it acts), the card marked
##   seen, and the Journal's Cards page (listed once seen, A replays it over the Journal, B ends it without closing the
##   menu).
## The Falls Road itself (the zone, the gate, the real markers) is the Falls Road slice's: this test stands quest markers
## up in Saltwick. Writes nothing. Run:
##   godot --headless --audio-driver Dummy --fixed-fps 60 --path . res://tools/tests/test_drag_marks.tscn

const Q := "the_drag_marks"
const ACT1 := ["the_relief_sledge", "the_quay_pot", "tallow_then_soot", "what_the_ice_keeps", "the_sledge_going_north", "the_kept_dead", "skarrows_table"]

var w: Overworld
var st: CharacterState

func run() -> void:
	_data()
	_steps()
	_town_and_save()
	await _in_world()

func after_skarrow() -> CharacterState:
	var s := CharacterState.new()
	s.reset_new(0)
	for q: String in ACT1:
		s.quests[q] = true
	QuestBook.refresh(s)
	return s

func _data() -> void:
	var q := QuestBook.quest(Q)
	check(GameData.text("quest_" + Q) == "The Drag Marks" and q.giver == "tova" and q.requires == ["skarrows_table"] and int(q.order) == 8,
		"The Drag Marks: the bible's locked title, Tova gives it, after Skarrow's Table, eighth")
	var ids: Array = QuestBook.steps(Q).map(func(s: Dictionary) -> String: return str(s.id))
	check(ids == ["talk", "gate", "falls", "edge"], "its steps: Tova, the gate, the falls, the edge (%s)" % ", ".join(ids))
	var s := QuestBook.steps(Q)
	check(s[1].where == {"zone": "frostgate_mill", "place": "mill_head"} and s[2].where == {"zone": "falls_road", "place": "windlass"}
		and s[3].where == {"zone": "falls_road", "place": "mirewold_edge"} and s[1].target == "falls_road" and s[2].target == "windlass" and s[3].target == "mirewold_edge",
		"the markers: the Mill Head gate in the mill's yard, the Windlass Head and the Mirewold edge on the Falls Road")
	var conv := QuestBook.conversation("drag_marks_give")
	var ok := conv.size() >= 4 and GameData.has_text(str(s[2].get("line", "")))
	for l: String in conv + [str(s[2].line)]:
		ok = ok and GameData.has_text(l) and not QuestBook.is_final(l)
	check(ok and TalkPanel.speaker_of(str(conv[0])) == "tova" and TalkPanel.speaker_of(str(s[2].line)) == "hero",
		"Tova's give and the hero's line at the falls have words, all DRAFT until Tim signs them off")
	var r: Dictionary = q.reward
	check(int(r.xp) == 150 and int(r.act) == 2 and not r.has("chapter") and r.card == "act_1" and int(r.get("skill_points", 0)) == 0 and int(r.get("stat_points", 0)) == 0,
		"its reward: 150 XP, the act moves on to 2 (the chapter stays 1), Act 1's card; no points (Act 1's are spent)")
	var c := QuestBook.card("act_1")
	var lines_ok := (c.lines as Array).size() == 5 and GameData.has_text(str(c.title))
	for l: String in c.lines:
		lines_ok = lines_ok and GameData.has_text(l) and not QuestBook.is_final(l) and l.begins_with("card_")
	check(lines_ok and QuestBook.card_ids() == ["act_1"] and str(c.picture).begins_with("res://") and QuestBook.card("nope").is_empty(),
		"Act 1's card: a title, a picture slot, five lines, every one DRAFT (Tim writes the card)")

func _steps() -> void:
	var fresh := CharacterState.new()
	fresh.reset_new(0)
	QuestBook.refresh(fresh)
	check(not QuestBook.is_active(fresh, Q), "a new hero: not running (the Mill Head gate shut)")
	var s := CharacterState.new()
	s.reset_new(0)
	for q: String in ACT1.slice(0, 6):
		s.quests[q] = true
	QuestBook.refresh(s)
	check(QuestBook.is_active(s, "skarrows_table") and not QuestBook.is_active(s, Q), "during Skarrow's Table: not running yet")
	st = after_skarrow()
	check(QuestBook.is_active(st, Q) and QuestBook.step_index(st, Q) == 0 and QuestBook.talk_for(st, "tova").get("talk") == "drag_marks_give"
		and QuestBook.npcs_waiting(st) == ["tova", "hessa"] and QuestBook.tracked(st) == Q,   # Hessa has the Cutters ready too
		"Skarrow's Table done: running at once (the gate opens), Tova's talk waiting, tracked")
	QuestBook.handle(st, "near", ["mirewold_edge"])
	QuestBook.handle(st, "reach", ["falls_road"])
	check(QuestBook.step_index(st, Q) == 0, "Tova's talk is never skipped (the gate and the edge before it count for nothing)")
	QuestBook.handle(st, "talk", ["tova"])
	check(QuestBook.step_index(st, Q) == 1 and QuestBook.where(st, Q).place == "mill_head", "Tova: on to the Mill Head gate")
	var ch := QuestBook.handle(st, "reach", ["falls_road"])
	check(QuestBook.step_index(st, Q) == 2 and ch.filter(func(c: Dictionary) -> bool: return c.type == "line").is_empty(), "onto the Falls Road: follow the marks to the falls")
	ch = QuestBook.handle(st, "near", ["windlass"])
	var said: Array = ch.filter(func(c: Dictionary) -> bool: return c.type == "line")
	check(QuestBook.step_index(st, Q) == 3 and said.size() == 1 and said[0].line == "hero_dm_3", "at the windlass: the hero's line, then on to the Mirewold edge")
	var xp0 := st.xp
	ch = QuestBook.handle(st, "near", ["mirewold_edge"])
	var done: Array = ch.filter(func(c: Dictionary) -> bool: return c.type == "done")
	check(QuestBook.is_done(st, Q) and st.xp == xp0 + 150 and st.act == 2 and st.chapter == 1 and done.size() == 1 and done[0].reward.card == "act_1"
		and not QuestBook.active(st).any(func(q: String) -> bool: return q == Q),
		"at the Mirewold edge: done, 150 XP, act 2 (chapter 1), the card; the Drag Marks no longer running")
	# A later step's event also completes the ones before it (no talk between): the edge reached straight from the gate.
	var s2 := after_skarrow()
	QuestBook.handle(s2, "talk", ["tova"])
	ch = QuestBook.handle(s2, "near", ["mirewold_edge"])
	check(QuestBook.is_done(s2, Q) and not ch.filter(func(c: Dictionary) -> bool: return c.type == "line").is_empty(),
		"the edge first: the steps before it count too, and the hero's line is still said")
	# The act only moves on.
	var s3 := CharacterState.new()
	s3.reset_new(0)
	s3.act = 3
	QuestBook.pay(s3, {"act": 2})
	check(s3.act == 3, "a reward's act never moves the story back")

func _town_and_save() -> void:
	var s := after_skarrow()
	var lines_1 := QuestBook.town_lines(s, "brannoc")
	s.act = 2
	check(QuestBook.town_lines(s, "brannoc") == lines_1 and lines_1 == QuestBook.town("brannoc").act_1,
		"act 2 before its town talk exists: people keep Act 1's lines (Talk never goes empty)")
	s.cards_seen.append("act_1")
	var back := CharacterState.new()
	var err := back.from_dict(JSON.parse_string(JSON.stringify(s.to_dict())))
	check(err == "" and back.act == 2 and back.cards_seen == ["act_1"] and back.to_dict().save_version == 7,
		"the save keeps the act and the cards seen (save v7 already had both; no version change)")

# --- In the world ----------------------------------------------------------------------------------------

func _marker(parent: String, name: String, kind: String) -> Marker3D:
	var m := Marker3D.new()
	m.name = name
	if kind != "":
		m.set_meta("kind", kind)
	w.current.get_node(parent).add_child(m)
	m.global_position = w.player.global_position
	return m

func key_action(action: String) -> void:
	var e := InputEventAction.new()
	e.action = action
	e.pressed = true
	Input.parse_input_event(e)
	await frames(2)
	e = InputEventAction.new()
	e.action = action
	e.pressed = false
	Input.parse_input_event(e)
	await frames(2)

func _in_world() -> void:
	w = await make_world()
	st = w.player.state
	var c := w.card
	check(c != null and not c.is_open and w.menu.journal.PAGES.has("cards"), "(setup) the world has an act card and the Journal a Cards page")
	# The Cards page before any card.
	w.menu.open(GameMenu.TAB_JOURNAL)
	w.menu.journal.set_page("cards")
	await frames(2)
	var es: Array = w.menu.journal.entries()
	check(es.size() == 1 and es[0].kind == "none", "the Cards page: nothing yet")
	w.menu.close()
	await frames(4)
	# Past Skarrow: Tova's rune, her give through the panel.
	for q: String in ACT1:
		st.quests[q] = true
	st.quest_steps.clear()
	w._start_quests()
	await frames(2)
	var rune := (w.npcs.tova as Node3D).get_node_or_null("QuestRune") as Sprite3D
	check(QuestBook.is_active(st, Q) and rune != null and rune.visible, "past Skarrow: The Drag Marks runs and Tova has the ember rune")
	var tp := w.talk
	var m := w.current.place("Tova")
	w.put_hero(w.crowd.ground(NavigationServer3D.map_get_closest_point(w.get_world_3d().navigation_map, m.global_position + Vector3(0, 0, -1.5))))
	await frames(2)
	var u := w.nearest_use(w.player)
	w.use(u)
	await frames(2)
	check(tp.is_open and tp.mode == "pages" and tp.current_line() == "tova_dm_1", "Tova: her give plays first")
	for i in 12:
		if tp.mode != "pages":
			break
		tp.next_page()
		await frames(1)
	tp.close()
	await frames(4)
	check(QuestBook.step_index(st, Q) == 1 and w.quest_log.has("step:%s:1" % Q), "told: on to the Mill Head gate")
	var mk := w.quest_marker()
	check(not mk.is_empty() and not mk.here and mk.quest == Q, "the map marker leads out of Saltwick towards the mill")
	# The Falls Road's places, stood up here: the windlass by its kind, the edge by its name.
	QuestBook.handle(st, "reach", ["falls_road"])
	check(QuestBook.step_index(st, Q) == 2 and w.near_targets() == ["windlass"], "on the Falls Road: the near step waits on the windlass")
	var e_mark := _marker("Edges", "mirewold_edge", "")
	check(w._near_points("mirewold_edge").size() == 1, "an edge marker counts by its id (the Mirewold edge)")
	e_mark.free()
	var wl := _marker("Places", "WindlassHead", "windlass")
	await frames(30)
	check(QuestBook.step_index(st, Q) == 3 and w.quest_log.has("line:%s:hero_dm_3" % Q), "near the Windlass Head marker: the step is done and the hero says his line")
	wl.free()
	var edge := _marker("Places", "mirewold_edge", "")
	var input_ok := true
	for i in 40:
		await frames(1)
		if c.is_open:
			break
	edge.free()
	check(QuestBook.is_done(st, Q) and st.act == 2 and c.is_open and c.card_id == "act_1" and st.cards_seen == ["act_1"],
		"at the Mirewold edge: done, act 2, Act 1's card shows and is marked seen")
	check(get_tree().paused and w.player.input_locked and c.current_line() == "card_act_1_1" and c.voice_log == ["card_act_1_1"],
		"the card pauses the world, holds the buttons, starts on its first line (silent with no voice file)")
	await frames(3)
	await key_action("inv_select")
	await frames(2)
	check(c.is_open and c.current_line() == "card_act_1_2", "A: the next line")
	c.click()
	await frames(2)
	check(c.current_line() == "card_act_1_3", "a click: the next line")
	await key_action("ui_cancel")
	await frames(4)
	check(not c.is_open and not get_tree().paused and not w.menu.is_open(), "B skips the card; the world runs again; the menu did not open on that press")
	await frames(4)
	input_ok = not w.player.input_locked
	check(input_ok, "the buttons come back once let go")
	# The Journal's Cards page: listed, replayed over the Journal, B ends it and leaves the menu open.
	w.menu.open(GameMenu.TAB_JOURNAL)
	var j := w.menu.journal
	j.set_page("cards")
	await frames(2)
	es = j.entries()
	check(es.size() == 1 and es[0].key == "card:act_1" and es[0].text == GameData.text("card_act_1_title"), "the Cards page lists Act 1's card")
	j.cursor = {"zone": "list", "key": "card:act_1"}
	j.select()
	await frames(2)
	check(c.is_open and c.current_line() == "card_act_1_1" and not j.active and w.menu.is_open(), "A on it: the card plays over the Journal")
	await frames(3)
	await key_action("ui_cancel")
	await frames(4)
	check(not c.is_open and w.menu.is_open() and j.active and get_tree().paused and w.player.input_locked,
		"B ends the card; the Journal is back and still holds the buttons (the menu stays open and paused)")
	w.menu.close()
	await frames(4)
	check(st.cards_seen == ["act_1"], "replaying does not list it twice")
	# A card earned but never shown (the game quit first) plays on the next start.
	st.cards_seen.clear()
	w._start_quests()
	for i in 20:
		await frames(1)
		if c.is_open:
			break
	check(c.is_open and c.card_id == "act_1" and st.cards_seen == ["act_1"], "a card earned but never seen plays on the next start")
	c.close()
	await frames(4)
	# The full map holds the buttons: a card earned under it waits for it to close.
	w.world_map.set_full(true)
	w._card_waiting = "act_1"
	await frames(4)
	check(not c.is_open, "no card over the full map")
	w.world_map.set_full(false)
	for i in 10:
		await frames(1)
		if c.is_open:
			break
	check(c.is_open, "the map closed: the card shows")
	c.close()
	await frames(4)
