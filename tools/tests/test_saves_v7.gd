extends "res://tools/tests/test_base_m4a.gd"
## M4f (QUESTS_PLAN §8.3): save version 7, the quest book. A v6 hero's Act 1 progress is inferred from the Shipped flags
## (fixtures written by the v6 code, tools/tests/fixtures/save_v6_*.json): sledge_hound_slain means Q1-Q4 are behind him
## and The Sledge Going North waits at the relight; frostgate_relit means it is done; skarrow_slain means The Kept Dead and
## Skarrow's Table are done. Inferred quests pay their points (2 stat for The Relief Sledge, 1 skill for Skarrow's Table),
## never items, gold or XP; the recipes stay as v6 had them; an old hero who opened the start chest is not given Brannoc's
## kit again. The world loads a migrated hero with his quests running and saves him as v7. Only user://test_* files are
## written, and deleted. Run:
##   godot --headless --audio-driver Dummy --fixed-fps 60 --path . res://tools/tests/test_saves_v7.tscn

const FIX := "res://tools/tests/fixtures/save_v6_%s.json"
const SAVE := "user://test_m4f_v7.json"

func _init() -> void:
	watchdog_s = 200.0

func run() -> void:
	_cleanup()
	_migrations()
	await _world()
	_cleanup()
	check(not FileAccess.file_exists(SAVE), "test save files cleaned up")

func _cleanup() -> void:
	CharacterState.delete_save(SAVE)
	SharedStash.delete_save(SharedStash.path_for(SAVE))

func _load(name: String) -> Array:
	var raw: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(FIX % name))
	var st := CharacterState.new()
	var err := st.from_dict(raw)
	QuestBook.refresh(st)
	return [st, raw, err]

func _migrations() -> void:
	var r := _load("new")
	var st: CharacterState = r[0]
	var raw: Dictionary = r[1]
	check(r[2] == "" and int(raw.save_version) == 6, "the v6 fixtures are real v6 saves (%s)" % r[2])
	check(st.quest_steps.keys() == ["the_relief_sledge"] and QuestBook.step_index(st, "the_relief_sledge") == 0 and st.chapter == 1 and st.act == 1
		and st.stat_points == int(raw.stat_points) and st.skill_points == int(raw.skill_points),
		"a v6 hero with no flags: The Relief Sledge from its start; Chapter I, Act 1; no points added")
	r = _load("hound")
	st = r[0]
	raw = r[1]
	var done := ["the_quay_pot", "the_relief_sledge", "what_the_ice_keeps", "tallow_then_soot"].all(func(q: String) -> bool: return QuestBook.is_done(st, q))
	check(done and QuestBook.step_index(st, "the_sledge_going_north") == 2 and QuestBook.tracked(st) == "the_sledge_going_north",
		"sledge_hound_slain: Q1-Q4 done, The Sledge Going North waits at the relight (step %d)" % QuestBook.step_index(st, "the_sledge_going_north"))
	check(st.stat_points == int(raw.stat_points) + 2 and st.skill_points == int(raw.skill_points) and st.gold == int(raw.gold) and st.xp == int(raw.xp)
		and st.backpack.count() == 0 and st.recipes_known == ["kindle_up", "thaw"],
		"the inferred quests pay their points (2 stat), not items, gold, XP or recipes (recipes stay as v6: %s)" % ", ".join(st.recipes_known))
	check(st.quests.has("the_quay_pot_talk_given") and st.quests.has("the_relief_sledge_wreck_given"), "he opened the start chest: the wreck's coals and Brannoc's amber are marked given")
	r = _load("relit")
	st = r[0]
	raw = r[1]
	check(QuestBook.is_done(st, "the_sledge_going_north") and QuestBook.step_index(st, "the_kept_dead") == 0 and st.stat_points == int(raw.stat_points) + 2
		and st.skill_points == int(raw.skill_points),
		"frostgate_relit: The Sledge Going North done (its point was the relight's, already paid); The Kept Dead running")
	r = _load("skarrow")
	st = r[0]
	raw = r[1]
	check(QuestBook.is_done(st, "the_kept_dead") and QuestBook.is_done(st, "skarrows_table") and QuestBook.active(st).has("the_drag_marks")   # plus the side quest (the_cutters), open now that Skarrow is slain
		and st.skill_points == int(raw.skill_points) + 1 and st.stat_points == int(raw.stat_points) + 2,
		"skarrow_slain: The Kept Dead and Skarrow's Table done; 1 skill and 2 stat points; The Drag Marks (C1) starts on load, so the Mill Head gate is open")
	check(st.to_dict().save_version == 7 and CharacterState.SAVE_VERSION == 7, "a migrated hero saves as version 7")
	# Every older fixture still loads through the chain to v7.
	var ok := true
	for f: String in ["save_v1", "save_v2", "save_v3", "save_v4", "save_v5", "save_v5_m4e"]:
		var o := CharacterState.new()
		var e := o.load_from("res://tools/tests/fixtures/%s.json" % f)
		ok = ok and e == "" and o.to_dict().save_version == 7
	check(ok, "the v1-v5 fixtures still load and save as v7")

func _world() -> void:
	DirAccess.copy_absolute(ProjectSettings.globalize_path(FIX % "hound"), ProjectSettings.globalize_path(SAVE))
	var w := await make_world(SAVE, true)
	var st := w.player.state
	check(QuestBook.step_index(st, "the_sledge_going_north") == 2 and w.tracker and w.tracker.title == "The Sledge Going North"
		and w.tracker.line == GameData.text("quest_the_sledge_going_north_relight"),
		"the world loads the migrated hero: the tracker shows '%s: %s'" % [w.tracker.title if w.tracker else "", w.tracker.line if w.tracker else ""])
	var sign := (w.npcs.brannoc as Node3D).get_node("Sign") as Label3D
	var rn := (w.npcs.brannoc as Node3D).get_node_or_null("QuestRune") as Sprite3D
	check(sign.text == GameData.text("npc_brannoc") and (rn == null or not rn.visible), "Brannoc has no mark: his quests are behind this hero")
	check(w.current.place("Chest") == null or not w._places().any(func(p: Dictionary) -> bool: return p.kind == "chest"),
		"the opened start chest is not offered")
	w.save_game()
	var d: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(SAVE))
	check(int(d.save_version) == 7 and (d.quest_steps as Dictionary).has("the_sledge_going_north") and bool(d.quests.get("the_relief_sledge", false)),
		"saved as v7 with the quest book")
	w.queue_free()
	await frames(3)
