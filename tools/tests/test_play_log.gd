extends "res://tools/tests/test_base_m4a.gd"
## The play clock and run log (owner 2026-12-02: "i need an actual timer"; PlayLog): it counts play time only (not while
## paused), files it per zone, logs each level, each zone's first visit, boss kills and deaths, is saved with the hero
## (an older save without it loads and starts at 0, marked), and writes its report next to the save. Only user://test_*
## files are written, and deleted. Run:
##   godot --headless --audio-driver Dummy --fixed-fps 60 --path . res://tools/tests/test_play_log.tscn

const SAVE := "user://test_play_log.json"

func run() -> void:
	_cleanup()
	_pure()
	await _in_world()
	_cleanup()
	check(not FileAccess.file_exists(SAVE) and not FileAccess.file_exists("user://test_play_log_play_log.txt"), "test files cleaned up")

func _cleanup() -> void:
	CharacterState.delete_save(SAVE)
	SharedStash.delete_save(SharedStash.path_for(SAVE))
	if FileAccess.file_exists("user://test_play_log_play_log.txt"):
		DirAccess.remove_absolute("user://test_play_log_play_log.txt")

func _pure() -> void:
	check(PlayLog.clock_text(0.0) == "0:00:00" and PlayLog.clock_text(3723.9) == "1:02:03", "the clock reads h:mm:ss")
	var st := CharacterState.new()
	st.reset_new(0)
	check(st.play.play_s == 0.0 and st.play.events.size() == 1 and st.play.events[0].kind == "start", "a new hero's clock starts at 0 with a start mark")
	st.play.tick(90.0, "drift_road")
	st.play.tick(-5.0, "drift_road")
	st.add_xp(Rules.xp_for_level(3) - st.xp)
	check(is_equal_approx(st.play.play_s, 90.0) and is_equal_approx(float(st.play.zone_s.drift_road), 90.0), "ticks add play time and file it under the zone; a negative step adds nothing")
	check(st.play.level_at(2) == 90.0 and st.play.level_at(3) == 90.0 and st.play.level_at(4) == -1.0, "each level gained is logged with its time (two at once both logged)")
	check(st.play.note_zone("drift_road", 3) and not st.play.note_zone("drift_road", 3), "a zone's first visit is logged once")
	st.play.note("death", "drift_road", 3)
	st.play.note("boss", "sledge_hound", 3)
	st.play.kills = 12
	var d: Dictionary = JSON.parse_string(JSON.stringify(st.to_dict()))
	var again := CharacterState.new()
	check(again.from_dict(d) == "" and is_equal_approx(again.play.play_s, 90.0) and again.play.kills == 12 and again.play.deaths() == 1
			and again.play.events.size() == st.play.events.size() and not again.play.from_old_save, "the clock and log round-trip through a save")
	d.erase("play")
	var old := CharacterState.new()
	check(old.from_dict(d) == "" and old.play.play_s == 0.0 and old.play.from_old_save and old.play.events.size() == 1, "a save from before the clock loads, starting at 0 and marked")
	var rep := st.play.report(st.level, st.xp, "test")
	check(rep.contains("Play time 0:01:30") and rep.contains("level 2") and rep.contains("level 1 -> 2: 1.5 min") and rep.contains("died") and rep.contains("12 kills"),
			"the report has the totals, each level's minutes and the deaths")
	check(old.play.report(1, 0).contains("before it existed"), "an old save's report says its time is partial")

func _in_world() -> void:
	var w := await make_world(SAVE)
	var play := w.player.state.play
	check(play.events.any(func(e: Dictionary) -> bool: return e.kind == "zone" and e.id == "saltwick"), "the start zone's first visit is logged")
	var t0 := play.play_s
	await frames(120)
	check(play.play_s - t0 > 1.9 and play.play_s - t0 < 2.2 and float(play.zone_s.get("saltwick", 0.0)) > 1.9, "120 frames at 60 fps add about 2 s of play in Saltwick Hold (%.2f)" % (play.play_s - t0))
	get_tree().paused = true
	var t1 := play.play_s
	await frames(60)
	get_tree().paused = false
	check(is_equal_approx(play.play_s, t1), "the clock stops while the game is paused")
	var k0 := play.kills
	w.player.state.find_waypoint("drift_road")
	await w.travel_to("drift_road")
	check(play.events.any(func(e: Dictionary) -> bool: return e.kind == "zone" and e.id == "drift_road"), "travelling to the Drift Road logs its first visit")
	var foe: Enemy = null
	for i in 600:
		for e: Enemy in w.crowd.enemies:
			if e.team == Enemy.Team.HOSTILE and e.alive:
				foe = e
				break
		if foe:
			break
		await frames(1)
	if foe:
		w.crowd.damage_enemy(foe, 1.0e6, w.player)
		await frames(10)
	check(foe != null and play.kills == k0 + 1, "a hostile kill counts (%s, %d)" % [foe != null, play.kills - k0])
	w.player.life = 0.0
	w.player.die()
	await frames(5)
	check(play.deaths() == 1 and play.events.back().id == "drift_road", "a death is logged in the zone it happened")
	check(w.ticks_play_clock() and w.hud.info_text.text.contains("Play "), "the HUD shows the clock (%s)" % w.hud.info_text.text)
	w.save_game()
	var txt := FileAccess.get_file_as_string(w.play_log_path())
	check(w.play_log_path() == "user://test_play_log_play_log.txt" and txt.contains("Play time") and txt.contains("first time in"), "a save writes the report next to it")
	var saved: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(SAVE))
	check(saved.has("play") and float(saved.play.play_s) > 1.9, "the save holds the clock")
	w.queue_free()
	await frames(3)
