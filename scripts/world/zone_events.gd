class_name ZoneEvents
extends Node
## The two M4a events (GAME_PLAN.md §8), numbers in data/world/zones.json "events":
## - **Keep the Cairn Lit** (Drift Road): light the cairn's fire (A at it), then keep it lit for 60 s against waves of
##   the Leeched that come for its heat; stray more than the radius from it for 6 s and it goes out (fail; try again).
## - **Free the Frozen** (Blackpine Wood): three villagers frozen in ice; stand by one for 2 s to thaw it. Starting
##   the event (A at the clearing's stone) wakes Rime-Callers that refreeze a freed villager every 9 s (a 1 s blue
##   tell on the ice first). All three free at once, or all free with no Rime-Caller left: done.
## Success drops a reward (the cellar treasure class, at the zone's level there) and gives XP. An event runs once per
## area reset (resting at the town fire, or a reload).

signal finished(event_id: String, success: bool)

const AWAY_S := 6.0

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
var _callers: Array[Enemy] = []
var _light: OmniLight3D
var completions := 0

func cfg(zone_id: String) -> Dictionary:
	var id := str(GameData.zone(zone_id).get("event", ""))
	return (GameData.world().events as Dictionary).get(id, {})

func event_id(zone_id: String) -> String:
	return str(GameData.zone(zone_id).get("event", ""))

func can_start(zone_id: String) -> bool:
	return event_id(zone_id) != "" and running == "" and str(state.get(zone_id, "idle")) in ["idle", "failed"]

func status(zone_id: String) -> String:
	return str(state.get(zone_id, "idle"))

func reset() -> void:
	_stop()
	state = {}

func start(zone_id: String) -> bool:
	if not can_start(zone_id):
		return false
	running = zone_id
	state[zone_id] = "running"
	t = 0.0
	_away = 0.0
	_waves_done = 0
	var z: Zone = world.zones[zone_id]
	var c := cfg(zone_id)
	match event_id(zone_id):
		"keep_the_cairn_lit":
			_light = OmniLight3D.new()
			_light.light_color = Color(1.0, 0.54, 0.16)
			_light.light_energy = 3.0
			_light.omni_range = 12.0
			_light.position = z.place("Event").global_position + Vector3(0, 2.2, 0)
			z.add_child(_light)
			_light.global_position = z.place("Event").global_position + Vector3(0, 2.2, 0)
			if world.hud:
				world.hud.show_message(GameData.text("event_cairn_start") % int(c.hold), 3.0)
		"free_the_frozen":
			_freed = [false, false, false]
			_thaw = [0.0, 0.0, 0.0]
			_tell = [-1.0, -1.0, -1.0]
			_refreeze_t = float(c.refreeze_every)
			_callers = _spawn(z, "rime_caller", int(c.callers), 13.0)
			_spawn(z, "hollowed", 4, 15.0)
			if world.hud:
				world.hud.show_message(GameData.text("event_frozen_start"), 3.0)
	return true

func _event_point() -> Vector3:
	var z: Zone = world.zones.get(running)
	return z.place("Event").global_position if z else Vector3.ZERO

func _spawn(z: Zone, family: String, n: int, radius: float) -> Array[Enemy]:
	var at := z.place("Event").global_position
	var map := world.get_world_3d().navigation_map
	var lvl := z.monster_level(z.layout.progress(Vector2(at.x, at.z)), Tuning.world_tier + 1)
	var out: Array[Enemy] = []
	for i in n:
		var a := TAU * (i + 0.5) / n + t
		var p := world.crowd.ground(NavigationServer3D.map_get_closest_point(map, at + Vector3(cos(a), 0, sin(a)) * radius))
		var e := world.crowd.spawn_enemy(GameData.enemy_def(family), p, {"level": lvl, "variant": "normal", "aggro": true, "pack": 900 + i})
		e.set_meta("zone", z.zone_id)
		e.set_meta("event", running)
		out.append(e)
	return out

func on_enemy_died(e: Enemy) -> void:
	_callers.erase(e)

func _process(delta: float) -> void:
	if running == "":
		return
	if not world.zones.has(running) or not world.player.alive:
		_end(false)
		return
	t += delta
	var c := cfg(running)
	var z: Zone = world.zones[running]
	var hero := world.player.global_position
	match event_id(running):
		"keep_the_cairn_lit":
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
		"free_the_frozen":
			var nodes: Array[Node3D] = z.dressing.event_nodes if z.dressing else []
			for i in mini(3, nodes.size()):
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
				_refreeze_t = float(c.refreeze_every)
				if _live_callers() > 0:
					for i in 3:
						if _freed[i] and _tell[i] < 0.0:
							_tell[i] = float(c.refreeze_tell)
							_glow(i, true)
							break
			var all_free := not _freed.has(false)
			if all_free and (_live_callers() == 0 or _tell.max() < 0.0):
				_end(true)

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
	var z: Zone = world.zones.get(running)
	if z and z.dressing and i < z.dressing.event_nodes.size():
		var ice := z.dressing.event_nodes[i].get_node_or_null("Ice") as MeshInstance3D
		if ice:
			ice.visible = not on
	if world.hud:
		world.hud.show_message(GameData.text("event_frozen_freed" if on else "event_frozen_refrozen") % freed_count(), 1.5)

func _glow(i: int, on: bool) -> void:
	var z: Zone = world.zones.get(running)
	if z and z.dressing and i < z.dressing.event_nodes.size():
		var ice := z.dressing.event_nodes[i].get_node_or_null("Ice") as MeshInstance3D
		if ice:
			var m := ice.material_override as StandardMaterial3D
			m.emission_energy_multiplier = 2.5 if on else 0.3
			if on:
				ice.visible = true

func _end(success: bool) -> void:
	var zid := running
	var id := event_id(zid)
	state[zid] = "done" if success else "failed"
	if success:
		completions += 1
		var c := cfg(zid)
		var z: Zone = world.zones[zid]
		var at := _event_point()
		var lvl := z.monster_level(z.layout.progress(Vector2(at.x, at.z)), Tuning.world_tier + 1)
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
	_stop()
	finished.emit(id, success)

func _stop() -> void:
	if _light and is_instance_valid(_light):
		_light.queue_free()
	_light = null
	running = ""
	_callers.clear()
