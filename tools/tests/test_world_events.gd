extends "res://tools/tests/test_base_m4a.gd"
## World events (owner-approved plan, 2026-12-03, docs/planning/WORLD_EVENTS_PLAN.md) on The Sealed Cutters, the Ice
## Mine's rescue: the button prompts ("{use}" as A, the PlayStation glyph, "LMB / F", a rebind); the click on a block of
## ice (picked where it shows on screen, not on the ground behind it; never the start stone); the start stone; a 3 s
## channel thaws a cutter, who fights beside the hero (a pick in hand, off the Thrall cap); a cutter brought down sits
## until the hero helps it up (a channel); all three down fails the event (the reason shown, the cutters back in the
## ice, the leader gone); a second run: a re-seal beam at a freed cutter (the marker turns to threat, the tracker warns)
## broken by hitting the caster; the second push; the Rime-Warden steps out when all three are free and the event ends
## when it dies, with the bonus chest (3 + 2 picks) and a bonus banner; the cutters cheer and walk off. Run:
##   godot --headless --audio-driver Dummy --fixed-fps 60 --path . res://tools/tests/test_world_events.tscn
## timeout: 300

const ZID := "ice_mine_1"

func _init() -> void:
	watchdog_s = 280.0

func run() -> void:
	_prompts()
	var w := await make_world()
	w.player.god = true
	w.player.state.quests["skarrow_slain"] = true
	await w.take_stair(ZID)
	check(w.current.zone_id == ZID and w.events.event_id(ZID) == "the_sealed_cutters", "the Ice Mine's first floor has The Sealed Cutters")
	await _near_and_click(w)
	await _first_run(w)
	await _second_run(w)
	w.queue_free()
	await frames(2)

# --- Prompts --------------------------------------------------------------------------------------------

func _prompts() -> void:
	var a := InputEventJoypadButton.new()
	a.button_index = JOY_BUTTON_A
	a.device = -1
	InputMap.action_add_event("basic_attack", a)
	check(Prompt.fill("{use} Thaw", true) == "A Thaw", "pad: {use} shows the pad's use button (A Thaw)")
	Bindings.glyph_set = "playstation"
	check(Prompt.fill("{use} Thaw", true) == "✕ Thaw", "pad, PlayStation glyphs: ✕ Thaw")
	Bindings.glyph_set = "xbox"
	InputMap.action_erase_event("basic_attack", a)
	check(Prompt.fill("{use} Thaw", true) == "A Thaw", "pad with no binding left (the tests strip them): still A")
	check(Prompt.fill("{use} Thaw", false) == "LMB / F Thaw", "keyboard and mouse: LMB / F Thaw (%s)" % Prompt.fill("{use} Thaw", false))
	var old := InputMap.action_get_events("interact")
	InputMap.action_erase_events("interact")
	var g := InputEventKey.new()
	g.physical_keycode = KEY_G
	InputMap.action_add_event("interact", g)
	check(Prompt.fill("{use} Thaw", false) == "LMB / G Thaw", "a rebind shows at once: LMB / G Thaw")
	InputMap.action_erase_events("interact")
	for e in old:
		InputMap.action_add_event("interact", e)
	check(Prompt.fill("{no_such_action} x", false) == "{no_such_action} x" and Prompt.fill("plain", true) == "plain",
		"an unknown token is left as written; text with no token is unchanged")

# --- Near the event, and the click on the ice ------------------------------------------------------------

func _near_and_click(w: Overworld) -> void:
	var z := w.current
	var sp := w.events.start_point(ZID)
	var figs := z.dressing.event_nodes
	check(figs.size() == 3, "three cutters stand sealed in the ice")
	check(z.has_meta("event_start") and Overworld._flat_dist(z.get_meta("event_start"), sp) < 0.01, "the start stone's spot is worked out once and kept (not every frame)")
	w.put_hero(sp + Vector3(0, 0, 2.0))
	await frames(4)
	w.player.device = Player.Device.KBM
	await frames(2)
	var o: Dictionary = w.event_tracker.shown
	check(str(o.get("state", "")) == "near" and w.event_tracker.showing() and (o.lines as Array).size() == 2
		and str(o.lines[1]).begins_with("LMB / F "), "near the start stone the tracker shows the event's card, how to begin in the mouse's words (%s)" % str(o.get("lines", [])))
	w.player.device = Player.Device.PAD
	await frames(2)
	check(str(w.event_tracker.shown.lines[1]).begins_with("A "), "the same card with the pad in hand: A (%s)" % str(w.event_tracker.shown.lines[1]))
	# The ice is not a thing to use before the start, and a click on it never starts the event.
	var cam := w.rig.camera
	for f in figs:
		var top := cam.unproject_position(f.global_position + Vector3(0, 2.2, 0))
		var pk := w.pick_on_screen(top)
		check(str(pk.get("kind", "")) != "event", "a click on the top of a sealed cutter's ice is not the start stone (%s)" % str(pk.get("kind", "none")))
	var stone := cam.unproject_position(sp + Vector3(0, 0.8, 0))
	check(str(w.pick_on_screen(stone).get("kind", "")) == "event", "a click on the start stone's lantern picks the start stone")
	check(w.events.running == "" and w.events.status(ZID) == "idle", "nothing has started yet")

# --- The first run: allies, downed and raised, then all down: failed -----------------------------------

func _first_run(w: Overworld) -> void:
	var z := w.current
	var sp := w.events.start_point(ZID)
	w.put_hero(sp)
	await frames(2)
	var starts := w.events.usables(ZID).filter(func(u: Dictionary) -> bool: return u.kind == "event")
	check(starts.size() == 1, "the start stone is a thing to use")
	w.use(starts[0])
	await frames(2)
	var callers := _event_hostiles(w).filter(func(e: Enemy) -> bool: return e.def.id == &"rime_caller")
	var escort := _event_hostiles(w).filter(func(e: Enemy) -> bool: return e.def.id == &"hollowed")
	check(w.events.running == ZID and callers.size() == 3 and escort.size() == 6, "starting it wakes 3 Rime-Callers and 6 Leeched (%d, %d)" % [callers.size(), escort.size()])
	check(str(w.events.banner.get("kind", "")) == "start" and str(w.events.banner.title) == w.events.title(ZID), "a start banner with the event's name")
	check(w.events.usables(ZID).filter(func(u: Dictionary) -> bool: return u.kind == "event").is_empty(), "the start stone is no longer a thing to use")
	# This run checks the allies: the fight is cleared, and no re-seal comes.
	w.events._undo_t = 1.0e6
	_clear(w)
	await frames(2)
	# The click on a block of ice: picked on screen, even though the ground under the cursor lies behind it.
	var figs := z.dressing.event_nodes
	var f1: Node3D = figs[1]
	w.put_hero(f1.global_position + Vector3(2.0, 0, 0.6))
	await frames(4)
	var cam := w.rig.camera
	var top := cam.unproject_position(f1.global_position + Vector3(0, 2.2, 0))
	var away := f1.global_position - cam.global_position
	away.y = 0.0
	var behind := f1.global_position + away.normalized() * 4.0      # where the ground ray from the ice's top lands, about
	var ct := w.click_target(top, behind)
	check(str(ct.get("kind", "")) == "event_use" and int(ct.get("i", -1)) == 1 and str(ct.get("use", "")) == "thaw",
		"a click on the top of the middle block of ice uses that cutter (%s)" % str(ct))
	check(w.click_interact(top, behind) and int(w.events.channel().get("i", -1)) == 1 and str(w.events.channel().kind) == "thaw",
		"clicking it from beside it starts the thaw (a channel)")
	for i in 220:
		await frames(1)
		if w.events.freed_count() == 1:
			break
	var al := w.events.allies()
	check(w.events.freed_count() == 1 and al.size() == 1 and not w.events.sealed(1), "a 3 s channel frees the cutter")
	if al.is_empty():
		return
	var cut: Enemy = al[0]
	check(cut.team == Enemy.Team.ALLY and cut.guest == "fight" and w.crowd.thrall_count() == 0 and cut.def.id == &"cutter",
		"the cutter fights on the hero's side and does not count to the Thrall cap")
	check(cut.model.find_child("Pick", true, false) != null, "the cutter has a pick in hand")
	check(str(w.events.markers.shown.get(1, "")) == "ally" and str(w.events.markers.shown.get(0, "")) == "wait", "its marker is green (ally); the sealed ones wait (pale blue)")
	# It fights: a Leeched by its side gets hit (the hero does nothing).
	var foe: Enemy = w.crowd.spawn_enemy(GameData.enemy_def("hollowed"), w.crowd.ground(cut.global_position + Vector3(1.6, 0, 0)), {"level": 12, "aggro": true})
	var hp0 := foe.health
	for i in 360:
		await frames(1)
		if not foe.alive or foe.health < hp0:
			break
	check(not foe.alive or foe.health < hp0, "a freed cutter attacks the Leeched next to it")
	if foe.alive:
		w.crowd.damage_enemy(foe, 99999.0, w.player)
	await frames(2)
	# Down, and helped up.
	w.crowd.damage_enemy(cut, cut.max_health * 2.0, null)
	await frames(2)
	check(is_instance_valid(cut) and cut.downed and cut.alive, "a cutter brought to 0 life is down, not dead")
	var raises := w.events.usables(ZID).filter(func(u: Dictionary) -> bool: return str(u.get("use", "")) == "raise")
	check(raises.size() == 1 and int(raises[0].i) == 1, "a downed cutter is a thing to use (Help up)")
	check(str(w.events.markers.shown.get(1, "")) == "down" and (w.events.objectives(ZID).lines as Array).has(GameData.text("event_line_downed") % 1),
		"its marker turns grey-red and the tracker says one is down")
	w.ground.clear()                    # the slain foe's random loot would be the nearer thing to use
	w.put_hero(cut.global_position + Vector3(1.4, 0, 0))
	await frames(2)
	var u := w.nearest_use(w.player)
	check(str(u.get("use", "")) == "raise", "beside it, the thing to use is Help up")
	w.use(u)
	for i in 160:
		await frames(1)
		if i == 60:
			w.use(u)                      # a second press keeps the channel going (it does not start it again)
		if not cut.downed:
			break
	check(not cut.downed and absf(cut.health - cut.max_health * Tuning.event_raise_share) < 1.0, "a 2 s channel helps it up with half its life (a second press does not restart it)")
	# Free the other two (the second push comes at two), then all three down: the event fails.
	for k in [0, 2]:
		var f: Node3D = figs[k]
		await _thaw(w, f, k)
		if k == 0:
			await frames(2)
			check(_event_hostiles(w).filter(func(e: Enemy) -> bool: return e.def.id == &"hollowed").size() >= 4, "two free: the second push of Leeched comes")
			_clear(w)
	await frames(2)
	check(w.events.freed_count() == 3 and w.events.allies().size() == 3 and w.events.leader() != null, "all three free: three cutters fight, and the Rime-Warden steps out")
	for c in w.events.allies():
		w.crowd.damage_enemy(c, c.max_health * 2.0, null)
	await frames(3)
	check(w.events.status(ZID) == "failed" and str(w.events.last.get("reason", "")) == "event_fail_allies", "all three down at once: the event fails (the cutters fell)")
	check(str(w.events.banner.get("kind", "")) == "failed" and str(w.event_tracker.shown.get("state", "")) == "failed"
		and (w.event_tracker.shown.lines as Array).has(GameData.text("event_fail_allies")), "the banner and the tracker say it failed, and why")
	var iced := true
	for f in figs:
		iced = iced and f.visible and (f.get_node("Ice") as Node3D).visible
	check(w.events.allies().is_empty() and w.crowd.thrall_count() == 0 and iced and w.events.leader() == null, "the cutters are back in the ice and the Rime-Warden is gone")
	check(z.place("Cache_event_the_sealed_cutters") == null, "no chest for a fail")

# --- The second run: the re-seal, the leader, the bonus chest, the cutters walk off ---------------------

func _second_run(w: Overworld) -> void:
	var z := w.current
	var figs: Array[Node3D] = z.dressing.event_nodes
	w.put_hero(w.events.start_point(ZID))
	await frames(2)
	var starts := w.events.usables(ZID).filter(func(u: Dictionary) -> bool: return u.kind == "event")
	check(starts.size() == 1, "after a fail the start stone is a thing to use again")
	if starts.is_empty():
		return
	w.use(starts[0])
	await frames(2)
	check(w.events.running == ZID and w.events.bonus_state(ZID) == "open", "it starts again, the bonus open")
	w.events._undo_t = 1.0e6
	var callers := _event_hostiles(w).filter(func(e: Enemy) -> bool: return e.def.id == &"rime_caller")
	_clear(w, callers)
	var f0: Node3D = figs[0]
	await _thaw(w, f0, 0)
	check(w.events.freed_count() == 1, "the first cutter is thawed")
	w.events._undo_t = 0.0
	await frames(2)
	var rs := w.events.reseal()
	check(not rs.is_empty() and int(rs.i) == 0, "a Rime-Caller starts a re-seal at the freed cutter")
	await frames(2)
	check(w.events.markers.beam_shown() and str(w.events.markers.shown.get(0, "")) == "threat" and str(w.events.objectives(ZID).warn) != "",
		"the beam shows, the cutter's marker flashes red, the tracker warns")
	if not rs.is_empty():
		var shielded: Enemy = rs.caller
		shielded.shield = 100.0           # another caller's ice shield soaks the whole blow
		shielded.shield_t = 6.0
		w.crowd.damage_enemy(shielded, 1.0, w.player)
	await frames(2)
	check(w.events.reseal().is_empty() and w.events.reseals_broken == 1 and w.events.freed_count() == 1 and w.events.bonus_state(ZID) == "open",
		"hitting the caster breaks it: the cutter stays free, the bonus is still open")
	w.events._undo_t = 1.0e6
	_clear(w)
	for k in [1, 2]:
		var f: Node3D = figs[k]
		await _thaw(w, f, k)
		_clear(w, [w.events.leader()] if w.events.leader() else [])
	await frames(2)
	var lead := w.events.leader()
	check(lead != null and str(lead.get_meta("title", "")) == "rime_warden" and w.events.running == ZID,
		"all three free: the Rime-Warden steps out, and the event runs on until it dies")
	check(str(w.events.banner.get("line", "")).contains(GameData.text("unique_rime_warden")) and str(w.events.objectives(ZID).lines[0]).contains(GameData.text("unique_rime_warden")),
		"a banner and the tracker name it")
	if lead:
		w.crowd.damage_enemy(lead, 999999.0, w.player)
	for i in 30:
		await frames(1)
		if w.events.running == "":
			break
	await frames(2)
	var chest := z.place("Cache_event_the_sealed_cutters")
	check(w.events.status(ZID) == "done" and bool(w.events.last.get("bonus", false)) and chest != null and int(chest.get_meta("picks", 0)) == 5,
		"it dies: the event is done with the bonus, a chest of 3 + 2 picks at the start stone (%s)" % str(w.events.last))
	check(str(w.events.banner.get("kind", "")) == "bonus" and str(w.event_tracker.shown.get("state", "")) == "done", "a bonus banner; the tracker shows it done")
	check(w.events.leaving_count() == 3 and w.crowd.thrall_count() == 0, "the three cutters cheer and walk off")
	for i in int((Tuning.event_leave_s + 1.0) * 60):
		await frames(1)
		if w.events.leaving_count() == 0:
			break
	check(w.events.leaving_count() == 0 and w.crowd.allies.filter(func(a: Enemy) -> bool: return a.guest != "").is_empty(), "then they are gone")
	check(w.events.usables(ZID).is_empty(), "a done event offers nothing more to use")
	# Down the stair and back before opening the chest: the chest is still there, and the cutters are not back in the ice.
	await w.use_stair(w.current.place("Stair Down"))
	await w.use_stair(w.current.place("Stair Up"))
	z = w.current
	figs = z.dressing.event_nodes
	var back := z.place("Cache_event_the_sealed_cutters")
	var gone := true
	for f in figs:
		gone = gone and not f.visible
	check(z.zone_id == ZID and back != null and int(back.get_meta("picks", 0)) == 5 and bool(back.get_meta("bonus", false)) and gone,
		"down the stair and back: the unopened bonus chest still waits, and the cutters stay gone from the ice")
	check(w.events.usables(ZID).is_empty() and w.events.status(ZID) == "done", "and the event stays done")
	w.open_cache(back)
	check(not w.memory[ZID].has("event_chest"), "opened, the chest is spent")

# --- Helpers -----------------------------------------------------------------------------------------

## Thaws target k (figure f): stands beside it and uses it, again if a shove from the fight stopped the channel.
func _thaw(w: Overworld, f: Node3D, k: int) -> void:
	w.put_hero(f.global_position + Vector3(1.4, 0, 0))
	await frames(2)
	for i in 400:
		if not w.events.sealed(k) or w.events.running == "":
			return
		if w.events.channel().is_empty():
			w.put_hero(f.global_position + Vector3(1.4, 0, 0))
			w.use(w.nearest_use(w.player))
		await frames(1)

func _event_hostiles(w: Overworld) -> Array:
	return w.crowd.enemies.filter(func(e: Enemy) -> bool: return e.alive and str(e.get_meta("event", "")) == ZID)

## Kills every hostile within 45 m of the event (but those in `keep`): the event's own and the floor's trash.
func _clear(w: Overworld, keep: Array = []) -> void:
	var at := w.current.place("Event").global_position
	for e in w.crowd.enemies.duplicate():
		if e.alive and not keep.has(e) and Overworld._flat_dist(e.global_position, at) < 45.0:
			w.crowd.damage_enemy(e, 999999.0, w.player)
