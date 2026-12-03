extends "res://tools/tests/test_base_m4a.gd"
## The test flags (DebugFlags; owner 2026-12-03): `tools/play.sh road -- god nomobs unlock`. They parse and combine, any
## of them turns saving off (no file is written), `unlock` makes a level 30 hero in Rare gear with every waypoint found
## and every quest and boss flag done (the Mill Head gate passable, the mill relit), `god` spends no Warmth and cannot
## die, `nomobs` blocks packs and events, and F11 / F12 (toggle_debug) flip them in play. Run:
##   godot --headless --audio-driver Dummy --fixed-fps 60 --path . res://tools/tests/test_debug_flags.tscn

const SAVE := "user://test_debug_flags.json"

func run() -> void:
	check(DebugFlags.allowed(), "the test run is a debug build (a release export ignores every flag)")
	DebugFlags.parse(PackedStringArray(["save_path=x", "god", "unlock"]))
	check(DebugFlags.god_on() and DebugFlags.unlock_on() and not DebugFlags.nomobs_on() and DebugFlags.any(), "flags parse and combine")
	DebugFlags.parse(PackedStringArray([]))
	check(not DebugFlags.any(), "no flag: nothing on")
	DebugFlags.parse(PackedStringArray(["god", "nomobs", "unlock"]))
	if FileAccess.file_exists(SAVE):
		DirAccess.remove_absolute(SAVE)
	var w := await make_world(SAVE)
	var st := w.player.state
	check(w.debug_run, "a flagged run does not save")
	w.save_game()
	check(not FileAccess.file_exists(SAVE), "save_game writes nothing")
	check(st.skill_points == 18, "unlock: 18 unspent skill points")
	check(st.level == DebugFlags.UNLOCK_LEVEL, "unlock: a level %d hero (%d)" % [DebugFlags.UNLOCK_LEVEL, st.level])
	var worn := 0
	for s: String in CharacterState.EQUIP_SLOTS:
		if st.equipment.get(s) != null:
			worn += 1
	check(worn == CharacterState.EQUIP_SLOTS.size(), "unlock: gear in every slot (%d)" % worn)
	var missing := []
	for id: String in WaypointMenu.ORDER:
		if not st.waypoints.has(id):
			missing.append(id)
	check(missing.is_empty(), "unlock: every waypoint found (missing %s)" % str(missing))
	check(w.mill_relit() and w.boss_slain("sledge_hound") and QuestBook.is_done(st, "the_drag_marks"),
		"unlock: the mill relit, the Barrow Door open, the Mill Head gate's quest done")
	check(st.act >= 2 and st.recipes_known.has("kindle_up") and st.recipes_known.has("brighten") and st.recipes_known.has("thaw"),
		"unlock: the done quests' act and recipes apply (act %d, recipes %s)" % [st.act, str(st.recipes_known)])
	check(w.player.god and w.player.debug_god, "god: the hero is in god mode")
	var warmth := w.player.warmth
	check(w.player.spend_warmth(10000.0) and is_equal_approx(w.player.warmth, warmth), "god: skills spend no Warmth")
	w.player.life = 1.0
	w.player.die()
	check(w.player.alive and w.player.life >= w.player.max_life() - 0.01, "god: he cannot die")
	var ok: bool = await w.travel_to("blackpine")
	await frames(240)
	check(ok and _hostiles(w) == 0, "nomobs: no pack spawns in Blackpine Wood (%d hostiles)" % _hostiles(w))
	w.toggle_debug("nomobs")
	await frames(240)
	check(not DebugFlags.nomobs_on() and _hostiles(w) > 0, "F12 off: packs spawn again (%d)" % _hostiles(w))
	w.toggle_debug("nomobs")
	await frames(2)
	check(DebugFlags.nomobs_on() and _hostiles(w) == 0, "F12 on: the hostiles about are cleared")
	for zid: String in ["drift_road", "blackpine", "falls_road"]:
		await _check_event(w, zid)
	w.toggle_debug("god")
	check(not w.player.god and not w.player.debug_god and not DebugFlags.god_on(), "F11: god off")
	w.save_game()
	check(not FileAccess.file_exists(SAVE), "still nothing saved after the toggles")
	w._setup_falls_practice()
	w.setup_unlock()
	check(st.level == 30 and st.skill_points == 18 and st.gold == 50000, "unlock: practice setup has the same skill budget")
	await _free_world(w)
	await _check_strip("strip", 45)
	await _check_strip("square", 20)
	await _check_read_only()
	_check_rebound_key()
	DebugFlags.reset()

## `god` / `nomobs` alone: the slot's hero loads, read-only (owner review of PR #64). The file is never written.
func _check_read_only() -> void:
	DebugFlags.reset()
	var fixture := CharacterState.new()
	fixture.reset_new(0)
	fixture.add_xp(Rules.xp_for_level(8) - fixture.xp)
	fixture.find_waypoint("saltwick")
	fixture.save_to(SAVE)
	var before := FileAccess.get_file_as_string(SAVE)
	DebugFlags.parse(PackedStringArray(["god", "nomobs"]))
	var w := await make_world(SAVE, true)
	check(w.player.state.level == 8, "god nomobs: the slot's level 8 hero loads (%d)" % w.player.state.level)
	w.player.gain_xp(5000.0)
	w.save_game()
	check(FileAccess.get_file_as_string(SAVE) == before, "god nomobs: the save file is never written")
	await _free_world(w)
	DirAccess.remove_absolute(SAVE)

## Frees a world once its zone loads in flight are in: quitting while a neighbour zone still loads on a thread (the
## town's road, a few frames after the start) cut the load off and failed the run on a parse error.
func _free_world(w: Overworld) -> void:
	for zid: String in w._loading.keys():
		ResourceLoader.load_threaded_get(w._loading[zid])
	w._loading.clear()
	w.queue_free()
	await frames(2)

## A game action rebound to F12 (here Dodge): the key is that action's alone, the test flag does not flip.
func _check_rebound_key() -> void:
	var key := InputMap.action_get_events("debug_nomobs")[0].duplicate() as InputEventKey
	key.pressed = true
	var w := GameWorld.new()
	check(w.debug_key_free(key), "F12 is free with the project's bindings")
	InputMap.action_add_event("dodge", key)
	check(not w.debug_key_free(key), "F12 bound to Dodge: the test flag key stands down")
	InputMap.action_erase_event("dodge", key)
	w.free()

func _check_strip(scene: String, pack_size: int) -> void:
	DebugFlags.parse(PackedStringArray(["god", "nomobs", "unlock"]))
	var strip: Strip = load("res://scenes/main/%s.tscn" % scene).instantiate()
	strip.save_path = SAVE
	add_child(strip)
	await strip.navigation_ready()
	await frames(2)
	check(strip.player.state.level == 30 and strip.player.state.skill_points == 18 and strip.player.state.gold == 50000, "%s: unlock preset" % scene)
	check(_hostiles(strip) == 0, "%s: starts with zero hostiles under nomobs" % scene)
	check(strip.player.god and strip.player.debug_god, "%s: starts in god mode" % scene)
	strip.rest()
	check(_hostiles(strip) == 0 and strip.pickups_left() == 4, "%s: resting restocks potions with no hostiles" % scene)
	_press_nomobs(strip)
	check(not DebugFlags.nomobs_on() and _hostiles(strip) == pack_size, "%s: F12 brings the packs back" % scene)
	_press_nomobs(strip)
	await frames(2)
	check(DebugFlags.nomobs_on() and _hostiles(strip) == 0, "%s: F12 clears the packs again" % scene)
	_press_nomobs(strip)
	check(not DebugFlags.nomobs_on() and _hostiles(strip) == pack_size, "%s: F12 repopulates a cleared strip" % scene)
	check(strip.debug_run and not FileAccess.file_exists(SAVE), "%s: the rest and toggles write no save" % scene)
	strip.queue_free()
	await frames(2)

## Check every live event while exploring with and without mobs. The wave templates would repopulate after F12.
func _check_event(w: Overworld, zid: String) -> void:
	var arrived := await w.travel_to(zid)
	check(arrived, "%s: the event's zone is reachable" % zid)
	var marker := w.current.place("Event")
	check(marker != null, "%s: an event marker exists" % zid)
	if not arrived or marker == null:
		return
	var at := marker.global_position + Vector3(2.5, 0, 0)
	w.put_hero(at)
	await frames(2)
	check(not w._places().any(func(p: Dictionary) -> bool: return p.kind == "event") and not w.events.start(zid),
		"%s: nomobs hides the event prompt and rejects a start" % zid)
	# The explicit start check also starts the event on a broken build. Clear it there before the live-toggle test.
	if w.events.running != "":
		w.events.reset()
		w.crowd.clear_hostiles()
	_press_nomobs(w)
	w.use({"kind": "event"})
	await frames(2)
	check(w.events.running == zid and _event_hostiles(w, zid) > 0, "%s: mobs on, the event starts and spawns" % zid)
	var figures := w.current.dressing.event_nodes
	if w.events.template(zid) == "rescue":
		# World events: a thaw is a channel on the ice (use it, then stand still).
		w.put_hero(figures[0].global_position + Vector3(1.2, 0, 0))
		await frames(2)
		w.use(w.nearest_use(w.player))
		for i in 240:
			await frames(1)
			if w.events.freed_count() == 1:
				break
		check(w.events.freed_count() == 1, "%s: a villager thawed before F12" % zid)
	var completions := w.events.completions
	var xp := w.player.state.xp
	_press_nomobs(w)
	check(w.events.running == "" and w.events.status(zid) == "failed", "%s: F12 ends the active attempt" % zid)
	await frames(930)    # past the second Cairn and Lowering waves
	check(_event_hostiles(w, zid) == 0, "%s: F12 leaves no event enemies, even past the next wave" % zid)
	check(w.events.completions == completions and is_equal_approx(w.player.state.xp, xp),
		"%s: cancelling pays no event rewards" % zid)
	match w.events.template(zid):
		"rescue":
			check(figures[0].visible and (figures[0].get_node("Ice") as Node3D).visible and w.events.allies().is_empty(),
				"%s: the thawed villager is back in its ice (no event ally left standing)" % zid)
		"break":
			check(figures.all(func(n: Node3D) -> bool: return n.visible), "%s: the rope anchors are restored" % zid)
	_press_nomobs(w)
	w.put_hero(at)
	await frames(2)
	w.use({"kind": "event"})
	await frames(2)
	check(w.events.running == zid and _event_hostiles(w, zid) > 0, "%s: F12 off, the event can be played again" % zid)
	_press_nomobs(w)
	w.events.reset()

func _press_nomobs(w: GameWorld) -> void:
	var key := InputMap.action_get_events("debug_nomobs")[0].duplicate() as InputEventKey
	key.pressed = true
	w._unhandled_input(key)

func _event_hostiles(w: Overworld, zid: String) -> int:
	return w.crowd.enemies.filter(func(e: Enemy) -> bool: return e.get_meta("event", "") == zid).size()

func _hostiles(w: GameWorld) -> int:
	var n := 0
	for e in w.crowd.enemies:
		if is_instance_valid(e) and e.team == Enemy.Team.HOSTILE and e.alive:
			n += 1
	return n
