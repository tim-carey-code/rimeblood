class_name ZoneEvents
extends Node
## Zone events (GAME_PLAN.md §8). C1: every event is a row in data/world/zones.json "events" that names a **template**
## and that template's fields; this script runs one routine per template, reading data (C1_BRIEF §4.5). An event runs
## once per area reset (resting at the town fire, or a reload); success drops a reward (`reward_tc`, `reward_picks`, at
## the zone's level there) and gives `xp` (from the events line, N6).
##
## The templates and their fields (every row also has zone, reward_tc, reward_picks, xp, and may set `start_text`, and
## `reward_chest`: the reward is a chest that appears at the event point and rolls when opened, not drops on the ground):
## - **defend**: hold a radius for a time against waves. `hold` s, `radius` m, `waves` (s after the start), `wave_size`,
##   `family`, `light` (a fire glow at the event point). Fails after AWAY_S away from the radius.
##   Keep the Cairn Lit (Drift Road).
## - **rescue**: stand by each of `targets` frozen figures for `thaw_time` s to free it; `undoers` bodies of
##   `undoer_family` (woken at the start) take a freed one back every `undo_every` s after an `undo_tell` s tell;
##   `escort` [family, n] also come. Done when all are free and no undoer lives (or none is mid-tell). No fail.
##   Free the Frozen (Blackpine Wood).
## - **break**: destroy `targets` objects (bodies of `target_family`, an EnemyDef with `inert`: any damage counts; their
##   life x `target_life`) within `time` s while waves of `family` (`wave_size` at each of `waves`) come up at them; a
##   living wave body that stands within `restake_reach` m of a broken one for `restake_tell` s re-stakes it (full life).
##   All down at once: done. Time runs out: failed. The Lowering (the Falls Road, C1).
## - **hunt**: a named elite (`quarry_family`, `quarry_variant`, `quarry_affixes`, `quarry_minions`, its name
##   `quarry_title`) walks from the layout's first spot to each next one; once the hero is `break_off` m away it gives
##   up the fight and walks on. The map may show it after `marker_delay` s (`quarry_marker()`). Killed: done. It
##   reaches its last spot: failed. First used in Act 2; a test fixture until then.
## The layout's event ({id, at}) may also carry `targets` (break, rescue: Vector2 spots; by default a ring of `ring` m
## round `at`) and `spots` (hunt: Vector2, in order).

signal finished(event_id: String, success: bool)

const AWAY_S := 6.0
const TEMPLATES := ["defend", "rescue", "break", "hunt"]

var world: Overworld
var state := {}                       ## zone id -> "idle", "running", "done", "failed"
var running := ""                     ## the zone whose event is running
var t := 0.0
var _away := 0.0
var _waves_done := 0
var _freed: Array[bool] = []
var _thaw: Array[float] = []
var _tell: Array[float] = []
var _refreeze_t := 0.0
var _callers: Array[Enemy] = []       ## rescue: the undoers
var _light: OmniLight3D
var completions := 0
# break
var _targets: Array = []              ## Enemy or null (broken), one per spot
var _restake: Array[float] = []       ## s a wave body has stood at a broken target
var _spots: Array[Vector3] = []
var _wave: Array[Enemy] = []          ## break: the wave bodies
var restakes := 0                     ## tests
# hunt
var _quarry: Enemy
var _minions: Array[Enemy] = []       ## hunt: the quarry's escort
var _leg := 0
const HUNT_PACK := 950                ## the quarry and its escort wake together

func cfg(zone_id: String) -> Dictionary:
	var id := str(GameData.zone(zone_id).get("event", ""))
	return (GameData.world().events as Dictionary).get(id, {})

func event_id(zone_id: String) -> String:
	return str(GameData.zone(zone_id).get("event", ""))

func template(zone_id: String) -> String:
	return str(cfg(zone_id).get("template", ""))

func can_start(zone_id: String) -> bool:
	return not DebugFlags.nomobs_on() and event_id(zone_id) != "" and running == "" \
		and str(state.get(zone_id, "idle")) in ["idle", "failed"]

func status(zone_id: String) -> String:
	return str(state.get(zone_id, "idle"))

func reset() -> void:
	for zid: String in state:
		if template(zid) == "break" and world.zones.has(zid):
			_show_props(world.zones[zid], true)
	_stop()
	state = {}

## F12 has cleared the hostiles. End this attempt without rewards so it can be started again.
func cancel_for_nomobs() -> void:
	if running == "":
		return
	if template(running) == "rescue":
		for i in _freed.size():
			var ice := _ice(i)
			if ice:
				ice.visible = true
				_glow(i, false)
	_end(false)

func start(zone_id: String) -> bool:
	if not can_start(zone_id):
		return false
	var c := cfg(zone_id)
	if not str(c.get("template", "")) in TEMPLATES:
		push_error("ZoneEvents: event %s has no known template" % event_id(zone_id))
		return false
	running = zone_id
	state[zone_id] = "running"
	t = 0.0
	_away = 0.0
	_waves_done = 0
	var z: Zone = world.zones[zone_id]
	match str(c.template):
		"defend":
			if c.get("light", false):
				_light = OmniLight3D.new()
				_light.light_color = Color(1.0, 0.54, 0.16)
				_light.light_energy = 3.0
				_light.omni_range = 12.0
				z.add_child(_light)
				_light.global_position = z.place("Event").global_position + Vector3(0, 2.2, 0)
		"rescue":
			var n := int(c.targets)
			_freed = []
			_thaw = []
			_tell = []
			for i in n:
				_freed.append(false)
				_thaw.append(0.0)
				_tell.append(-1.0)
			_refreeze_t = float(c.undo_every)
			_callers = _spawn(z, str(c.undoer_family), int(c.undoers), 13.0)
			var esc: Array = c.get("escort", [])
			if esc.size() == 2:
				_spawn(z, str(esc[0]), int(esc[1]), 15.0)
		"break":
			_spots = target_spots(zone_id)
			_targets = []
			_restake = []
			_wave = []
			for i in _spots.size():
				_targets.append(_spawn_target(z, c, i))
				_restake.append(0.0)
			_show_props(z, false)
		"hunt":
			var spots := _layout_spots(z, "spots")
			if spots.size() < 2:
				push_error("ZoneEvents: hunt %s needs 2 or more spots in its layout's event" % event_id(zone_id))
				running = ""
				state[zone_id] = "idle"
				return false
			_spots = spots
			_quarry = _spawn_quarry(z, c)
			_leg = 0
			_next_leg()
	if world.hud and c.has("start_text"):
		var msg := GameData.text(str(c.start_text))
		if msg.contains("%d"):
			msg = msg % int(c.get("hold", c.get("time", 0)))
		world.hud.show_message(msg, 3.0)
	return true

func _event_point() -> Vector3:
	var z: Zone = world.zones.get(running)
	return z.place("Event").global_position if z else Vector3.ZERO

## The break and rescue targets' spots: the layout event's `targets`, else `targets` spots on a ring of `ring` m round
## the event point (the frozen villagers' ring).
func target_spots(zone_id: String) -> Array[Vector3]:
	var z: Zone = world.zones[zone_id]
	var c := cfg(zone_id)
	var out := _layout_spots(z, "targets")
	if out.is_empty():
		var at := z.place("Event").global_position
		var ring := float(c.get("ring", 6.0))
		var n := int(c.get("targets", 3))
		for k in n:
			var a := TAU * k / n + 0.3
			out.append(at + Vector3(cos(a), 0, sin(a)) * ring)
	var map := world.get_world_3d().navigation_map
	for i in out.size():
		out[i] = world.crowd.ground(NavigationServer3D.map_get_closest_point(map, out[i]))
	return out

func _layout_spots(z: Zone, key: String) -> Array[Vector3]:
	var out: Array[Vector3] = []
	for p: Vector2 in z.layout.event.get(key, []):
		out.append(Vector3(p.x, 0.0, p.y))
	return out

func _level_at(z: Zone, at: Vector3) -> int:
	return z.monster_level(z.layout.progress(Vector2(at.x, at.z)))

func _spawn(z: Zone, family: String, n: int, radius: float) -> Array[Enemy]:
	var at := z.place("Event").global_position
	var pts: Array[Vector3] = []
	for i in n:
		var a := TAU * (i + 0.5) / n + t
		pts.append(at + Vector3(cos(a), 0, sin(a)) * radius)
	return _spawn_at(z, family, pts)

func _spawn_at(z: Zone, family: String, pts: Array[Vector3], opts := {}) -> Array[Enemy]:
	var map := world.get_world_3d().navigation_map
	var lvl := _level_at(z, z.place("Event").global_position)
	var out: Array[Enemy] = []
	for i in pts.size():
		var p := world.crowd.ground(NavigationServer3D.map_get_closest_point(map, pts[i]))
		var o := {"level": lvl, "variant": "normal", "aggro": true, "pack": 900 + i}
		o.merge(opts, true)
		var e := world.crowd.spawn_enemy(GameData.enemy_def(family), p, o)
		e.set_meta("zone", z.zone_id)
		e.set_meta("event", running)
		out.append(e)
	return out

func _spawn_target(z: Zone, c: Dictionary, i: int) -> Enemy:
	var name_id := str(c.get("target_name", ""))
	var e: Enemy = _spawn_at(z, str(c.get("target_family", "break_target")), [_spots[i]] as Array[Vector3],
			{"pack": -1, "aggro": false, "name": GameData.text(name_id) if name_id != "" else ""})[0]
	e.max_health *= float(c.get("target_life", 1.0))
	e.health = e.max_health
	e.set_meta("target", i)
	return e

func _spawn_quarry(z: Zone, c: Dictionary) -> Enemy:
	var title := str(c.get("quarry_title", ""))
	var e: Enemy = _spawn_at(z, str(c.quarry_family), [_spots[0]] as Array[Vector3], {"pack": HUNT_PACK, "aggro": false,
			"variant": str(c.get("quarry_variant", "unique")), "affixes": c.get("quarry_affixes", []),
			"name": GameData.text("unique_" + title) if title != "" else ""})[0]
	if title != "":
		e.set_meta("title", title)
	var mins := int(c.get("quarry_minions", 0))
	if mins > 0:
		var pts: Array[Vector3] = []
		for k in mins:
			var a := TAU * k / mins
			pts.append(_spots[0] + Vector3(cos(a), 0, sin(a)) * 2.5)
		_minions = _spawn_at(z, str(c.quarry_family), pts, {"variant": "minion", "aggro": false, "pack": HUNT_PACK})
	return e

func on_enemy_died(e: Enemy) -> void:
	_callers.erase(e)
	_wave.erase(e)
	if running == "":
		return
	match template(running):
		"break":
			var i := _targets.find(e)
			if i >= 0:
				_targets[i] = null
				_restake[i] = 0.0
				if world.hud:
					world.hud.show_message(GameData.text(str(cfg(running).get("broken_text", "event_target_broken"))) % [broken_count(), _targets.size()], 1.5)
				if broken_count() == _targets.size():
					_end(true)
		"hunt":
			if e == _quarry:
				_end(true)

func _process(delta: float) -> void:
	if running == "":
		return
	if not world.zones.has(running) or not world.player.alive:
		_end(false)
		return
	t += delta
	var c := cfg(running)
	var z: Zone = world.zones[running]
	match str(c.template):
		"defend": _tick_defend(delta, c, z)
		"rescue": _tick_rescue(delta, c, z)
		"break": _tick_break(delta, c, z)
		"hunt": _tick_hunt(c)

func _tick_defend(delta: float, c: Dictionary, z: Zone) -> void:
	var hero := world.player.global_position
	var waves: Array = c.waves
	while _waves_done < waves.size() and t >= float(waves[_waves_done]):
		_spawn(z, str(c.family), int(c.wave_size), 16.0)
		_waves_done += 1
	if Overworld._flat_dist(hero, _event_point()) > float(c.radius):
		_away += delta
		if _away >= AWAY_S:
			_end(false)
			return
	else:
		_away = 0.0
	if _light:
		_light.light_energy = 3.0 * (0.85 + 0.1 * sin(t * 9.0))
	if t >= float(c.hold):
		_end(true)

func _tick_rescue(delta: float, c: Dictionary, z: Zone) -> void:
	var hero := world.player.global_position
	var nodes: Array[Node3D] = z.dressing.event_nodes if z.dressing else []
	var n := _freed.size()
	for i in mini(n, nodes.size()):
		var v := nodes[i]
		if not _freed[i]:
			if Overworld._flat_dist(hero, v.global_position) <= 2.2:
				_thaw[i] += delta
				if _thaw[i] >= float(c.thaw_time):
					_set_freed(i, true)
			else:
				_thaw[i] = 0.0
		if _tell[i] >= 0.0:
			_tell[i] -= delta
			if _tell[i] < 0.0 and _freed[i] and _live_callers() > 0:
				_set_freed(i, false)
	_refreeze_t -= delta
	if _refreeze_t <= 0.0:
		_refreeze_t = float(c.undo_every)
		if _live_callers() > 0:
			for i in n:
				if _freed[i] and _tell[i] < 0.0:
					_tell[i] = float(c.undo_tell)
					_glow(i, true)
					break
	var all_free := not _freed.has(false)
	if all_free and (_live_callers() == 0 or _tell.max() < 0.0):
		_end(true)

func _tick_break(delta: float, c: Dictionary, z: Zone) -> void:
	var waves: Array = c.get("waves", [])
	while _waves_done < waves.size() and t >= float(waves[_waves_done]):
		# They come up the ropes: each wave splits over the targets' spots.
		var pts: Array[Vector3] = []
		var n := int(c.wave_size)
		for k in n:
			var a := TAU * k / n + t
			pts.append(_spots[k % _spots.size()] + Vector3(cos(a), 0, sin(a)) * 1.8)
		_wave.append_array(_spawn_at(z, str(c.family), pts))
		_waves_done += 1
	var reach2 := float(c.get("restake_reach", 2.5)) ** 2
	for i in _targets.size():
		if _targets[i] != null:
			continue
		var near := false
		for e in _wave:
			if is_instance_valid(e) and e.alive and Overworld._flat_dist(e.global_position, _spots[i]) ** 2 <= reach2:
				near = true
				break
		if near and _restake[i] == 0.0 and world.feedback:
			world.feedback.ring(_spots[i], 1.6, float(c.get("restake_tell", 1.5)), Color(0.55, 0.8, 1.0))   # the tell
		_restake[i] = _restake[i] + delta if near else 0.0
		if _restake[i] >= float(c.get("restake_tell", 1.5)):
			_restake[i] = 0.0
			_targets[i] = _spawn_target(z, c, i)
			restakes += 1
			if world.hud:
				world.hud.show_message(GameData.text(str(c.get("restaked_text", "event_target_restaked"))) % [broken_count(), _targets.size()], 1.5)
	if t >= float(c.time):
		_end(false)

func _tick_hunt(c: Dictionary) -> void:
	if not is_instance_valid(_quarry):
		_end(false)                       # gone without a kill (on_enemy_died ends a kill)
		return
	if not _quarry.alive:
		return
	var hero := world.player.global_position
	if _quarry.aggro and Overworld._flat_dist(hero, _quarry.global_position) > float(c.get("break_off", 25.0)):
		_quarry.give_up()                 # walks on to the spot it was making for
	if not _quarry.aggro and not _quarry.returning:
		if _leg >= _spots.size() - 1:
			_end(false)
			return
		_next_leg()

func _next_leg() -> void:
	_leg += 1
	for v: Variant in [_quarry] + _minions:
		if not is_instance_valid(v):
			continue
		var e := v as Enemy
		if e.alive and not e.aggro:
			e.home = _spots[_leg] + (e.global_position - _quarry.global_position if e != _quarry else Vector3.ZERO)
			e.returning = true

## Hunt: where the quarry is once the map may show it (Vector3.INF before `marker_delay`, or when none runs).
func quarry_marker() -> Vector3:
	if running == "" or template(running) != "hunt" or not is_instance_valid(_quarry):
		return Vector3.INF
	return _quarry.global_position if t >= float(cfg(running).get("marker_delay", 0.0)) else Vector3.INF

## Hunt: the spot the quarry is walking to (its index in the layout's spots).
func quarry_leg() -> int:
	return _leg

func quarry() -> Enemy:
	return _quarry if is_instance_valid(_quarry) else null

## Break: the targets still standing (Enemy) and broken (null), one per spot.
func break_targets() -> Array:
	return _targets

func broken_count() -> int:
	return _targets.count(null)

func _live_callers() -> int:
	var n := 0
	for e in _callers:
		if is_instance_valid(e) and e.alive:
			n += 1
	return n

func freed_count() -> int:
	return _freed.count(true)

func _set_freed(i: int, on: bool) -> void:
	_freed[i] = on
	_thaw[i] = 0.0
	_tell[i] = -1.0
	_glow(i, false)
	var ice := _ice(i)
	if ice:
		ice.visible = not on
	if world.hud:
		var c := cfg(running)
		world.hud.show_message(GameData.text(str(c.get("freed_text" if on else "undone_text", ""))) % [freed_count(), _freed.size()], 1.5)

func _ice(i: int) -> MeshInstance3D:
	var z: Zone = world.zones.get(running)
	if z and z.dressing and i < z.dressing.event_nodes.size():
		return z.dressing.event_nodes[i].get_node_or_null("Ice") as MeshInstance3D
	return null

func _glow(i: int, on: bool) -> void:
	var ice := _ice(i)
	if ice:
		var m := ice.material_override as StandardMaterial3D
		m.emission_energy_multiplier = 2.5 if on else 0.3
		if on:
			ice.visible = true

## Break: the dressing's stand-ins for the targets (shown while no event body stands there).
func _show_props(z: Zone, on: bool) -> void:
	if z and z.dressing:
		for n in z.dressing.event_nodes:
			n.visible = on

func _end(success: bool) -> void:
	var zid := running
	var id := event_id(zid)
	state[zid] = "done" if success else "failed"
	var z: Zone = world.zones.get(zid)
	if success:
		completions += 1
		var c := cfg(zid)
		var at := _event_point()
		var lvl := _level_at(z, at)
		if c.get("reward_chest", false):
			# C1 (Tim's playtest, 2026-12-03): the reward is a chest that appears at the event; it rolls when opened.
			world.place_event_chest(z, at, id, str(c.reward_tc), int(c.reward_picks), lvl)
		else:
			var drops := []
			for k in int(c.reward_picks):
				drops.append_array(Loot.roll_source(str(c.reward_tc), lvl, "normal", world.player.state.mod("magic_find"), world.loot_rng, world.frozen_chance("normal", world.whiteout_active())))
			world.scatter(drops, at + Vector3(0, 0, 2.0))
		world.player.gain_xp(float(c.xp))
		world.xp_gained += float(c.xp)
		if world.hud:
			world.hud.show_message(GameData.text("event_done") % GameData.text("event_" + id), 3.0)
		world.quest_event("event_done", [id])
	elif world.hud:
		world.hud.show_message(GameData.text("event_failed") % GameData.text("event_" + id), 3.0)
	if template(zid) == "break":
		# Targets left standing go (a failed break shows the dressing's again; a done one leaves them down).
		for e in _targets:
			if e != null and is_instance_valid(e):
				world.crowd.remove_enemy(e)
		if not success:
			_show_props(z, true)
	if template(zid) == "hunt" and not success:
		for e: Variant in [_quarry] + _minions:  # it got away, with its escort
			if is_instance_valid(e) and (e as Enemy).alive:
				world.crowd.remove_enemy(e as Enemy)
	_stop()
	finished.emit(id, success)

func _stop() -> void:
	if _light and is_instance_valid(_light):
		_light.queue_free()
	_light = null
	running = ""
	_callers.clear()
	_targets = []
	_wave.clear()
	_quarry = null
	_minions.clear()
