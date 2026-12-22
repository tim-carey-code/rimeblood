class_name ZoneEvents
extends Node
## Zone events (GAME_PLAN.md §8). C1: every event is a row in data/world/zones.json "events" that names a **template**
## and that template's fields; this script runs one routine per template, reading data (C1_BRIEF §4.5). An event runs
## once per area reset (resting at the town fire, or a reload).
##
## World events framework (owner-approved plan, 2026-12-03, docs/planning/WORLD_EVENTS_PLAN.md; Diablo IV's events as
## the model): every template shares
## - **starting**: `start` "use" (the start stone: the layout event's `start` spot, else the Event marker; the default) or
##   "enter" (walking within `area` m of the event point starts it);
## - **the tracker**: `objectives(zone_id)` gives the HUD (EventTracker) the name, the main line with its count, one bar,
##   a timer, the bonus and a warning, so the HUD needs nothing per template; `banner` holds the start and end banners;
## - **using things**: `usables(zone_id)` adds the start stone and the event's objects to the world's things to use
##   (a click picks them by where they are on screen; A / F in reach); a rescue target is thawed by a **channel**
##   (`use_target`): the hero stands and works, a bar fills, moving or dodging stops it and the progress drains slowly;
## - **event allies**: a freed person may fight beside the hero (`freed` "fight", a crowd body with `Enemy.guest`, kept
##   off the Thrall cap), is downed at 0 life and raised by a channel at its side, and walks off when the event ends;
## - **failing**, with the reason shown: the hero dies; the hero stays more than `area` m from the event point for
##   AWAY_S; the event's timer runs out; every target is a downed ally;
## - **the bonus** (`bonus`): "no_undo" (no re-seal or re-stake lands), "kills:N" (N event bodies killed), "time:S" (done
##   within S s). Done with the bonus: `bonus_picks` more picks (Tim's call; placeholder 2);
## - **the reward**: `reward_picks` of `reward_tc` at the zone's level there, in a chest at the start stone when
##   `reward_chest` (gold-trimmed with the bonus), else on the ground; and `xp` (from the events line, N6).
##
## The templates and their own fields (every row also has zone, reward_tc, reward_picks, xp, and may set `start_text`,
## `goal_text` (the banner's line), `objective_text` (the tracker's main line), `area`):
## - **defend**: hold a radius for a time against waves. `hold` s, `radius` m, `waves` (s after the start), `wave_size`,
##   `family`, `light` (a fire glow at the event point). Keep the Cairn Lit (Drift Road).
## - **rescue**: thaw each of `targets` sealed figures with a `thaw_time` s channel. `undoers` bodies of `undoer_family`
##   (woken at the start) re-seal one every `undo_every` s with an `undo_tell` s beam the hero can see and break (hit or
##   kill the caster); `escort` [family, n] also come, and `push` [family, n, after] when `after` are free. `freed`:
##   "stay" (the figure stands there; M4a), "fight" (an event ally of `ally_family`, life `ally_life` x R(L), blows as
##   Raise Thrall at `ally_rank`) or "flee" (walks off; a re-seal can only undo a thaw in progress). `leader` {family,
##   variant, title, affixes, minions}: when all are free it comes out at the event point and must die. Done when all
##   are free and the leader (if any) is dead, with no re-seal in the air. Free the Frozen (Blackpine Wood), The Sealed
##   Cutters (the Ice Mine).
## - **break**: destroy `targets` objects (bodies of `target_family`, an EnemyDef with `inert`: any damage counts; their
##   life x `target_life`) within `time` s while waves of `family` (`wave_size` at each of `waves`) come up at them; a
##   living wave body that stands within `restake_reach` m of a broken one for `restake_tell` s re-stakes it (full life).
##   All down at once: done. Time runs out: failed. The Lowering (the Falls Road, C1).
## - **hunt**: a named elite (`quarry_family`, `quarry_variant`, `quarry_affixes`, `quarry_minions`, its name
##   `quarry_title`) walks from the layout's first spot to each next one; once the hero is `break_off` m away it gives
##   up the fight and walks on. The map may show it after `marker_delay` s (`quarry_marker()`). Killed: done. It
##   reaches its last spot: failed. First used in Act 2; a test fixture until then.
## The layout's event ({id, at}) may also carry `targets` (break, rescue: Vector2 spots; by default a ring of `ring` m
## round `at`), `spots` (hunt: Vector2, in order) and `start` (Vector2: the start stone, away from the targets).

signal finished(event_id: String, success: bool)

const AWAY_S := 6.0
const TEMPLATES := ["defend", "rescue", "break", "hunt"]
const BANNER_S := 3.5                 ## the start and end banners stay this long
const RESULT_S := 6.0                 ## the tracker shows the result this long after the end
const NEAR_M := 22.0                  ## within this of the start the tracker shows the event's card (how to begin)
## The use reach, channels, helping up and walking off: placeholder numbers in Tuning (event_*).

var world: Overworld
var state := {}                       ## zone id -> "idle", "running", "done", "failed"
var running := ""                     ## the zone whose event is running
var t := 0.0
var clock := 0.0                      ## s since this node started (banners)
var completions := 0
var bonus_ok := true                  ## the bonus is still to be had (a re-seal or a re-stake loses it)
var kills := 0                        ## event bodies killed this run (the "kills:N" bonus)
var fail_reason := ""                 ## strings key of the last failure's reason
var banner := {}                      ## {title, line, kind: "start"/"done"/"bonus"/"failed", t}
var last := {}                        ## the last result: {zone, ok, bonus, reason, t}
var markers: EventMarkers             ## the running event's ring, target markers and the re-seal beam
var _away := 0.0
var _area := 0.0
var _waves_done := 0
var _light: OmniLight3D
var _callers: Array[Enemy] = []       ## rescue: the undoers
var _leaving: Array = []              ## [{ally, t}] event allies walking off after their event
# rescue
var _sealed: Array[bool] = []         ## per target: in the ice
var _progress: Array[float] = []      ## per target: s of thaw done
var _allies: Array = []               ## per target: its event ally (Enemy) or null
var _undo_t := 0.0                    ## s to the next re-seal
var _reseal := {}                     ## {caller, i, t, hp}: a re-seal in the air
var _channel := {}                    ## {i, kind: "thaw"/"raise", from, dodges, casts, t}
var _pushed := false
var _leader: Enemy
var _leader_out := false
var reseals := 0                      ## re-seals that landed (tests)
var reseals_broken := 0               ## re-seals the hero broke (tests)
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

func title(zone_id: String) -> String:
	return GameData.text("event_" + event_id(zone_id))

func start_mode(zone_id: String) -> String:
	return str(cfg(zone_id).get("start", "use"))

func reset() -> void:
	for zid: String in state:
		if world.zones.has(zid):
			if template(zid) == "break":
				_show_props(world.zones[zid], true)
			if template(zid) == "rescue":
				_restore_figures(world.zones[zid])
	if running != "":
		_cleanup(false)
	_stop()
	state = {}

## Where the event starts: the layout event's `start` spot (on the navmesh), else its Event marker.
func start_point(zone_id: String) -> Vector3:
	var z: Zone = world.zones.get(zone_id)
	if z == null:
		return Vector3.INF
	# Asked several times a frame (the tracker, the hints, the cursor): worked out once per loaded zone.
	if z.has_meta("event_start"):
		return z.get_meta("event_start")
	var s: Variant = z.layout.event.get("start", null)
	if s is Vector2:
		var p := Vector3((s as Vector2).x, 0.0, (s as Vector2).y)
		var map := world.get_world_3d().navigation_map
		if NavigationServer3D.map_get_iteration_id(map) == 0:
			return world.crowd.ground(p)
		# Asked of this zone's own region, so a neighbouring zone's walk nearer the spot never answers (or keeps it
		# from being kept).
		var q := NavigationServer3D.region_get_closest_point(z.region.get_rid(), p)
		if q == Vector3.ZERO or Vector2(q.x - p.x, q.z - p.z).length() > 6.0:
			return world.crowd.ground(p)   # this zone's navmesh is not in yet
		var at := world.crowd.ground(q)
		z.set_meta("event_start", at)
		return at
	var m := z.place("Event")
	if m == null:
		return Vector3.INF
	z.set_meta("event_start", m.global_position)
	return m.global_position

## The test flags' F12 "monsters off" (debug builds) has cleared the hostiles: this run ends quietly, with no reward,
## no fail banner and no reason, and the event can be started again (the figures back in the ice, the allies, the
## leader and the event's own bodies gone).
func cancel_for_nomobs() -> void:
	if running == "":
		return
	var zid := running
	_cleanup(false)
	_clear_bodies(zid)
	state[zid] = "failed"                 # can start again, as after a fail (but no banner, no reason, no result card)
	_stop()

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
	bonus_ok = true
	kills = 0
	fail_reason = ""
	_channel = {}
	_reseal = {}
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
			_restore_figures(z)
			var n := int(c.targets)
			_sealed = []
			_progress = []
			_allies = []
			for i in n:
				_sealed.append(true)
				_progress.append(0.0)
				_allies.append(null)
			_undo_t = float(c.undo_every)
			_pushed = false
			_leader = null
			_leader_out = false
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
	_area = area(zone_id)
	markers = EventMarkers.new()
	markers.name = "EventMarkers"
	z.add_child(markers)
	markers.ring(_event_point(), _area if _area > 0.0 else 8.0)
	var goal := ""
	if c.has("goal_text"):
		goal = GameData.text(str(c.goal_text))
	elif c.has("start_text"):
		goal = GameData.text(str(c.start_text))
	if goal.contains("%d"):
		goal = goal % int(c.get("hold", c.get("time", 0)))
	banner = {"title": title(zone_id), "line": goal, "kind": "start", "t": clock}
	return true

## The event's circle (m round the event point; 0 = none): `area` in its row, else the defend radius, or the farthest
## target plus 6 m (at least 16 m) for rescue and break. Leaving it for AWAY_S fails the event.
func area(zone_id: String) -> float:
	var c := cfg(zone_id)
	if c.has("area"):
		return float(c.area)
	match str(c.get("template", "")):
		"defend":
			return float(c.radius)
		"rescue", "break":
			var at := (world.zones[zone_id] as Zone).place("Event").global_position
			var far := 0.0
			for p in target_spots(zone_id):
				far = maxf(far, Overworld._flat_dist(p, at))
			return maxf(16.0, far + 6.0)
	return 0.0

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
	var title_id := str(c.get("quarry_title", ""))
	var e: Enemy = _spawn_at(z, str(c.quarry_family), [_spots[0]] as Array[Vector3], {"pack": HUNT_PACK, "aggro": false,
			"variant": str(c.get("quarry_variant", "unique")), "affixes": c.get("quarry_affixes", []),
			"name": GameData.text("unique_" + title_id) if title_id != "" else ""})[0]
	if title_id != "":
		e.set_meta("title", title_id)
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
	if str(e.get_meta("event", "")) == running and not e.def.inert:
		kills += 1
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
	clock += delta
	_tick_leaving(delta)
	if running == "":
		_auto_start()
		return
	if not world.zones.has(running):
		_fail("event_fail_left")
		return
	if not world.player.alive:
		_fail("event_fail_dead")
		return
	t += delta
	var c := cfg(running)
	var z: Zone = world.zones[running]
	if _area > 0.0 and str(c.template) != "hunt":
		if Overworld._flat_dist(world.player.global_position, _event_point()) > _area:
			_away += delta
			if _away >= AWAY_S:
				_fail("event_fail_away")
				return
		else:
			_away = 0.0
	match str(c.template):
		"defend": _tick_defend(delta, c, z)
		"rescue": _tick_rescue(delta, c, z)
		"break": _tick_break(delta, c, z)
		"hunt": _tick_hunt(c)
	if running != "":
		_bonus_tick(c)
		_update_markers(c)

## `start` "enter": the event starts when the hero walks within its circle (after a fail, only once he has been out of
## it, so standing where it failed does not start it again at once).
var _outside := {}                    ## zone id -> the hero has been outside its circle since its last run

func _auto_start() -> void:
	var z := world.current
	if z == null or not world.player.alive or world.player.in_town:
		return
	var zid := z.zone_id
	if start_mode(zid) != "enter" or not can_start(zid):
		return
	var at := z.place("Event")
	if at == null:
		return
	var reach := area(zid) if area(zid) > 0.0 else Tuning.event_enter_default_r   # a template without a circle (hunt)
	if Overworld._flat_dist(world.player.global_position, at.global_position) > reach:
		_outside[zid] = true
	elif status(zid) == "idle" or _outside.get(zid, false):
		_outside[zid] = false
		start(zid)

func _bonus_tick(c: Dictionary) -> void:
	var b := str(c.get("bonus", ""))
	if b.begins_with("time:") and t > float(b.trim_prefix("time:")):
		bonus_ok = false

## The bonus: "open", "done" or "lost" ("" when the event has none).
func bonus_state(zone_id := "") -> String:
	var zid := zone_id if zone_id != "" else running
	var b := str(cfg(zid).get("bonus", ""))
	if b == "":
		return ""
	if not bonus_ok:
		return "lost"
	if b.begins_with("kills:") and kills >= int(b.trim_prefix("kills:")):
		return "done"
	return "open"

func _bonus_won(c: Dictionary) -> bool:
	var b := str(c.get("bonus", ""))
	if b == "" or not bonus_ok:
		return false
	if b.begins_with("kills:"):
		return kills >= int(b.trim_prefix("kills:"))
	return true

func _tick_defend(_delta: float, c: Dictionary, z: Zone) -> void:
	var waves: Array = c.waves
	while _waves_done < waves.size() and t >= float(waves[_waves_done]):
		_spawn(z, str(c.family), int(c.wave_size), 16.0)
		_waves_done += 1
	if _light:
		_light.light_energy = 3.0 * (0.85 + 0.1 * sin(t * 9.0))
	if t >= float(c.hold):
		_end(true)

# --- Rescue --------------------------------------------------------------------------------------------

func _figures() -> Array[Node3D]:
	var z: Zone = world.zones.get(running)
	if z and z.dressing:
		return z.dressing.event_nodes
	return [] as Array[Node3D]

## Where target i is now: its ally if one stands for it, else its figure in the ice.
func target_pos(i: int) -> Vector3:
	if i < _allies.size() and is_instance_valid(_allies[i]) and _allies[i] is Enemy:
		return (_allies[i] as Enemy).global_position
	var f := _figures()
	return f[i].global_position if i < f.size() else Vector3.INF

func _tick_rescue(delta: float, c: Dictionary, z: Zone) -> void:
	var thaw := float(c.thaw_time)
	_tick_channel(delta, thaw)
	for i in _sealed.size():
		if _sealed[i] and not (int(_channel.get("i", -1)) == i and str(_channel.get("kind", "")) == "thaw"):
			_progress[i] = maxf(0.0, _progress[i] - thaw * Tuning.event_channel_drain * delta)
	# The Rime-Callers' re-seal: a beam from a caller to a freed one (or to ice being thawed) for undo_tell s.
	if _reseal.is_empty():
		_undo_t -= delta
		if _undo_t <= 0.0:
			_undo_t = float(c.undo_every)
			_begin_reseal(c)
	else:
		_tick_reseal(delta, c)
	# A second push of the escort when `after` are free.
	var push: Array = c.get("push", [])
	if not _pushed and push.size() == 3 and freed_count() >= int(push[2]):
		_pushed = true
		_spawn(z, str(push[0]), int(push[1]), 15.0)
	var all_free := not _sealed.has(true)
	if str(c.get("freed", "stay")) == "fight" and _allies.size() > 0:
		var down := 0
		for a: Variant in _allies:
			if is_instance_valid(a) and a is Enemy and (a as Enemy).downed:
				down += 1
		if down == _allies.size():
			_fail("event_fail_allies")
			return
	var lead: Dictionary = c.get("leader", {})
	if all_free and not lead.is_empty() and not _leader_out:
		_leader_out = true
		_leader = _spawn_leader(z, lead)
		banner = {"title": title(running), "line": GameData.text(str(c.get("leader_text", "event_leader_comes"))) % _leader_name(c), "kind": "start", "t": clock}
	var leader_dead := lead.is_empty() or (_leader_out and (not is_instance_valid(_leader) or not _leader.alive))
	if all_free and leader_dead and _reseal.is_empty():
		_end(true)

func _tick_channel(delta: float, thaw: float) -> void:
	if _channel.is_empty():
		return
	var hero := world.player
	var i := int(_channel.i)
	var ok: bool = hero.alive and Overworld._flat_dist(hero.global_position, _channel.from) <= Tuning.event_channel_step \
		and hero.dodges == int(_channel.dodges) and hero.casts == int(_channel.casts)
	if _channel.kind == "thaw":
		ok = ok and i < _sealed.size() and _sealed[i]
	else:
		ok = ok and i < _allies.size() and is_instance_valid(_allies[i]) and _allies[i] is Enemy and (_allies[i] as Enemy).downed
	if not ok:
		_channel = {}
		return
	_channel.t = float(_channel.t) + delta
	if _channel.kind == "thaw":
		_progress[i] += delta
		if _progress[i] >= thaw:
			_channel = {}
			_free(i)
	elif float(_channel.t) >= Tuning.event_raise_time:
		_channel = {}
		(_allies[i] as Enemy).raise(Tuning.event_raise_share)

## What the hero is working on now: {i, kind, share (0..1)} or {}.
func channel() -> Dictionary:
	if _channel.is_empty() or running == "":
		return {}
	var share := 0.0
	if _channel.kind == "thaw":
		share = _progress[int(_channel.i)] / maxf(0.01, float(cfg(running).thaw_time))
	else:
		share = float(_channel.t) / Tuning.event_raise_time
	return {"i": int(_channel.i), "kind": _channel.kind, "share": clampf(share, 0.0, 1.0)}

func _free(i: int) -> void:
	var c := cfg(running)
	_sealed[i] = false
	_progress[i] = 0.0
	var f := _figures()
	var mode := str(c.get("freed", "stay"))
	if i < f.size():
		var fig := f[i]
		_ice(fig, false, false)
		if mode != "stay":
			fig.visible = false
			var z: Zone = world.zones[running]
			var lvl := _level_at(z, fig.global_position)
			var a := _spawn_ally(str(c.get("ally_family", "cutter")), fig.global_position, lvl, c, mode)
			a.rotation.y = fig.rotation.y
			_allies[i] = a
			if mode == "flee":
				a.leave_to = _leave_point()
				_leaving.append({"ally": a, "t": 0.0})
				_allies[i] = null
	if world.hud and c.has("freed_text"):
		world.hud.show_message(GameData.text(str(c.freed_text)) % [freed_count(), _sealed.size()], 1.5)

func _spawn_ally(family: String, at: Vector3, lvl: int, c: Dictionary, mode: String) -> Enemy:
	var e: Enemy = world.crowd.spawn_enemy(GameData.enemy_def(family), at, {"team": Enemy.Team.ALLY, "level": lvl, "aggro": true})
	e.guest = mode
	e.guard_at = _event_point()
	e.guard_r = _area
	e.set_meta("event", running)
	var life := float(c.get("ally_life", 0.4)) * Rules.ref_life(lvl)
	e.max_health = life
	e.health = life
	var s := GameData.skill("raise_thrall")
	var dmg: Array = s.get("damage", [5, 9])
	var m := Rules.rank_mult(float(s.get("per_rank", 0.15)), int(c.get("ally_rank", 2)))
	e.hit_roll = Vector2(float(dmg[0]) * m, float(dmg[1]) * m)
	e.hit_damage = (e.hit_roll.x + e.hit_roll.y) * 0.5
	if mode == "fight":
		_give_pick(e)
	return e

## A cutter's pick in its right hand (grey-box: a haft and a head) on the Kenney townsfolk's arm bone.
func _give_pick(e: Enemy) -> void:
	var sk := e.model.find_children("*", "Skeleton3D")
	if sk.is_empty():
		return
	var skel := sk[0] as Skeleton3D
	if skel.find_bone("arm-right") < 0:
		return
	var att := BoneAttachment3D.new()
	att.name = "Pick"
	att.bone_name = "arm-right"
	skel.add_child(att)
	var wood := StandardMaterial3D.new()
	wood.albedo_color = Color(0.32, 0.24, 0.16)
	var haft := MeshInstance3D.new()
	var hm := CylinderMesh.new()
	hm.top_radius = 0.025
	hm.bottom_radius = 0.025
	hm.height = 0.5
	haft.mesh = hm
	haft.material_override = wood
	haft.position = Vector3(0.0, -0.22, 0.12)
	haft.rotation_degrees = Vector3(90, 0, 0)
	att.add_child(haft)
	var head := MeshInstance3D.new()
	var bm := BoxMesh.new()
	bm.size = Vector3(0.04, 0.05, 0.36)
	head.mesh = bm
	var iron := StandardMaterial3D.new()
	iron.albedo_color = Color(0.5, 0.52, 0.55)
	iron.metallic = 0.6
	head.material_override = iron
	head.position = Vector3(0.0, -0.22, 0.36)
	head.rotation_degrees = Vector3(0, 0, 90)
	att.add_child(head)

func _spawn_leader(z: Zone, lead: Dictionary) -> Enemy:
	var title_id := str(lead.get("title", ""))
	var at := _event_point()
	var e: Enemy = _spawn_at(z, str(lead.family), [at] as Array[Vector3], {"variant": str(lead.get("variant", "champion")),
			"affixes": lead.get("affixes", []), "aggro": true, "pack": 960,
			"name": GameData.text("unique_" + title_id) if title_id != "" else ""})[0]
	if title_id != "":
		e.set_meta("title", title_id)
	var mins := int(lead.get("minions", 0))
	if mins > 0:
		var pts: Array[Vector3] = []
		for k in mins:
			var a := TAU * k / mins
			pts.append(at + Vector3(cos(a), 0, sin(a)) * 2.5)
		_spawn_at(z, str(lead.family), pts, {"variant": "minion", "aggro": true, "pack": 960})
	if world.feedback:
		world.feedback.burst(at)
	return e

func _leader_name(c: Dictionary) -> String:
	var lead: Dictionary = c.get("leader", {})
	var title_id := str(lead.get("title", ""))
	return GameData.text("unique_" + title_id) if title_id != "" else GameData.text(GameData.enemy_def(str(lead.get("family", "rime_caller"))).name_id)

func leader() -> Enemy:
	return _leader if is_instance_valid(_leader) else null

func _begin_reseal(c: Dictionary) -> void:
	var best := -1
	var mode := str(c.get("freed", "stay"))
	# A freed one first (not for "flee": they are gone), else ice that is being thawed.
	for i in _sealed.size():
		if not _sealed[i] and mode != "flee":
			if mode == "fight" and not (is_instance_valid(_allies[i]) and _allies[i] is Enemy):
				continue
			best = i
			break
	if best < 0:
		for i in _sealed.size():
			if _sealed[i] and _progress[i] > 0.15 * float(c.thaw_time):
				best = i
				break
	if best < 0:
		return
	var to := target_pos(best)
	var caller: Enemy = null
	var cd := INF
	for e in _callers:
		if is_instance_valid(e) and e.alive:
			var d := Overworld._flat_dist(e.global_position, to)
			if d < cd:
				cd = d
				caller = e
	if caller == null:
		return
	_reseal = {"caller": caller, "i": best, "t": 0.0, "struck": caller.struck}
	if world.hud:
		world.hud.show_message(GameData.text(str(c.get("reseal_text", "event_reseal_warn"))), float(c.undo_tell))

func _tick_reseal(delta: float, c: Dictionary) -> void:
	var caller: Variant = _reseal.caller
	var i := int(_reseal.i)
	if not is_instance_valid(caller) or not (caller as Enemy).alive or (caller as Enemy).struck > int(_reseal.struck):
		_reseal = {}
		reseals_broken += 1
		if world.hud:
			world.hud.show_message(GameData.text("event_reseal_broken"), 1.5)
		return
	var on_ice := _sealed[i]
	if on_ice and _progress[i] <= 0.0:
		_reseal = {}                      # nothing left to undo
		return
	_reseal.t = float(_reseal.t) + delta
	if float(_reseal.t) < float(c.undo_tell):
		return
	_reseal = {}
	reseals += 1
	bonus_ok = false
	if on_ice:
		_progress[i] = 0.0                # the thaw is undone
		if _channel.get("i", -1) == i:
			_channel = {}
		if world.hud:
			world.hud.show_message(GameData.text("event_reseal_thaw"), 1.5)
		return
	_seal(i)
	if world.hud and c.has("undone_text"):
		world.hud.show_message(GameData.text(str(c.undone_text)) % [freed_count(), _sealed.size()], 1.5)

## Target i goes back into the ice where it stands (its ally, if any, leaves the crowd).
func _seal(i: int) -> void:
	var f := _figures()
	var at := target_pos(i)
	if i < _allies.size() and is_instance_valid(_allies[i]) and _allies[i] is Enemy:
		world.crowd.remove_ally(_allies[i])
	if i < _allies.size():
		_allies[i] = null
	_sealed[i] = true
	_progress[i] = 0.0
	if int(_channel.get("i", -1)) == i:
		_channel = {}
	if i < f.size():
		var fig := f[i]
		fig.global_position = Vector3(at.x, fig.global_position.y, at.z)
		fig.visible = true
		_ice(fig, true, false)

func _ice(fig: Node3D, on: bool, glow: bool) -> void:
	var ice := fig.get_node_or_null("Ice") as MeshInstance3D
	if ice:
		ice.visible = on
		var m := ice.material_override as StandardMaterial3D
		if m:
			m.emission_energy_multiplier = 2.5 if glow else 0.3

## The figures back in the ice where the dressing put them (a new run, a fail, the area reset).
func _restore_figures(z: Zone) -> void:
	if z == null or z.dressing == null:
		return
	for fig in z.dressing.event_nodes:
		if not fig.has_meta("home"):
			fig.set_meta("home", fig.position)
		fig.position = fig.get_meta("home")
		fig.visible = true
		_ice(fig, true, false)

## A zone dressed again (it was unloaded and comes back) while its event is done this area reset: show it as it was
## left. A rescue's freed are gone (or stand free, for "stay"); a break's targets stay down.
func on_zone_dressed(z: Zone) -> void:
	if z == null or z.dressing == null or status(z.zone_id) != "done":
		return
	match template(z.zone_id):
		"rescue":
			var stay := str(cfg(z.zone_id).get("freed", "stay")) == "stay"
			for fig in z.dressing.event_nodes:
				_ice(fig, false, false)
				fig.visible = stay
		"break":
			_show_props(z, false)

func _leave_point() -> Vector3:
	var z: Zone = world.zones.get(running)
	return z.start_point() if z else _event_point()

## Event allies walking off: gone when they arrive, or after Tuning.event_leave_s.
func _tick_leaving(delta: float) -> void:
	for k in range(_leaving.size() - 1, -1, -1):
		var l: Dictionary = _leaving[k]
		var a: Variant = l.ally
		l.t = float(l.t) + delta
		if not is_instance_valid(a) or Overworld._flat_dist((a as Enemy).global_position, (a as Enemy).leave_to) < 1.5 or float(l.t) >= Tuning.event_leave_s:
			if is_instance_valid(a):
				world.crowd.remove_ally(a)
			_leaving.remove_at(k)

## The event allies standing now (tests).
func allies() -> Array[Enemy]:
	var out: Array[Enemy] = []
	for a: Variant in _allies:
		if is_instance_valid(a) and a is Enemy:
			out.append(a)
	return out

func leaving_count() -> int:
	return _leaving.size()

func freed_count() -> int:
	return _sealed.count(false)

func sealed(i: int) -> bool:
	return i < _sealed.size() and _sealed[i]

func thaw_share(i: int) -> float:
	if running == "" or i >= _progress.size():
		return 0.0
	return clampf(_progress[i] / maxf(0.01, float(cfg(running).thaw_time)), 0.0, 1.0)

## The re-seal in the air: {caller, i, share} or {}.
func reseal() -> Dictionary:
	if _reseal.is_empty():
		return {}
	return {"caller": _reseal.caller, "i": int(_reseal.i), "share": clampf(float(_reseal.t) / float(cfg(running).undo_tell), 0.0, 1.0)}

func _live_callers() -> int:
	var n := 0
	for e in _callers:
		if is_instance_valid(e) and e.alive:
			n += 1
	return n

# --- Using things ---------------------------------------------------------------------------------------

## The event's things to use in `zone_id`, as the world's places: the start stone while the event can start (`start`
## "use"), and while a rescue runs, each sealed target ("Thaw") and each downed ally ("Help up"). `hint` carries
## Prompt tokens; `pick_h` is the height the click picks them at on screen.
func usables(zone_id: String) -> Array:
	var out := []
	if can_start(zone_id) and start_mode(zone_id) == "use":
		var p := start_point(zone_id)
		if p != Vector3.INF:
			out.append({"kind": "event", "pos": p, "reach": Tuning.event_start_reach, "pick_h": 0.8,
				"hint": "{use} " + GameData.text("hint_event_begin") % title(zone_id)})
	if running != zone_id or template(zone_id) != "rescue":
		return out
	var c := cfg(zone_id)
	for i in _sealed.size():
		var p := target_pos(i)
		if p == Vector3.INF:
			continue
		if _sealed[i]:
			out.append({"kind": "event_use", "i": i, "use": "thaw", "pos": p, "reach": Tuning.event_use_reach, "pick_h": 1.3,
				"hint": "{use} " + GameData.text(str(c.get("thaw_hint", "hint_event_thaw")))})
		elif is_instance_valid(_allies[i]) and _allies[i] is Enemy and (_allies[i] as Enemy).downed:
			out.append({"kind": "event_use", "i": i, "use": "raise", "pos": p, "reach": Tuning.event_use_reach, "pick_h": 0.6,
				"hint": "{use} " + GameData.text("hint_event_raise")})
	return out

## Uses an event object (a usables() entry): starts the hero's channel on it.
func use_target(what: Dictionary) -> bool:
	if running == "" or template(running) != "rescue":
		return false
	var i := int(what.get("i", -1))
	if i < 0 or i >= _sealed.size():
		return false
	var kind := "thaw" if str(what.get("use", "thaw")) == "thaw" else "raise"
	if kind == "thaw" and not _sealed[i]:
		return false
	if int(_channel.get("i", -1)) == i and str(_channel.get("kind", "")) == kind:
		return true                       # already at it: a second press keeps the channel going
	var hero := world.player
	hero.path = PackedVector3Array()
	var to := target_pos(i) - hero.global_position
	to.y = 0.0
	if to.length() > 0.05:
		hero.face_toward(to.normalized())
	_channel = {"i": i, "kind": kind, "from": hero.global_position, "dodges": hero.dodges, "casts": hero.casts, "t": 0.0}
	return true

# --- Break and hunt ------------------------------------------------------------------------------------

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
			bonus_ok = false
			if world.hud:
				world.hud.show_message(GameData.text(str(c.get("restaked_text", "event_target_restaked"))) % [broken_count(), _targets.size()], 1.5)
	if t >= float(c.time):
		_fail("event_fail_time")

func _tick_hunt(c: Dictionary) -> void:
	if not is_instance_valid(_quarry):
		_fail("event_fail_escaped")       # gone without a kill (on_enemy_died ends a kill)
		return
	if not _quarry.alive:
		return
	var hero := world.player.global_position
	if _quarry.aggro and Overworld._flat_dist(hero, _quarry.global_position) > float(c.get("break_off", 25.0)):
		_quarry.give_up()                 # walks on to the spot it was making for
	if not _quarry.aggro and not _quarry.returning:
		if _leg >= _spots.size() - 1:
			_fail("event_fail_escaped")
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

## Break: the stand-ins for the targets (shown while no event body stands there).
func _show_props(z: Zone, on: bool) -> void:
	if z and z.dressing:
		for n in z.dressing.event_nodes:
			n.visible = on

# --- The tracker ----------------------------------------------------------------------------------------

## What the event tracker shows for `zone_id`, or {} for nothing:
## {title, state: "near" (it can start and the hero is close: what it is and how to begin), "running", "done",
## "failed" (for RESULT_S after it ends), lines: [String] (the main objective first), bar (0..1, or -1), timer (s left,
## or -1), bonus: {text, state: "open"/"done"/"lost"} or {}, warn: String (red: something needs the hero now)}.
## Strings may hold Prompt tokens ({use}); the HUD fills them for the device.
func objectives(zone_id: String) -> Dictionary:
	var id := event_id(zone_id)
	if id == "" or not world.zones.has(zone_id):
		return {}
	var c := cfg(zone_id)
	var o := {"title": title(zone_id), "state": "running", "lines": [], "bar": -1.0, "timer": -1.0, "bonus": {}, "warn": ""}
	if running != zone_id:
		if not last.is_empty() and last.zone == zone_id and clock - float(last.t) < RESULT_S:
			o.state = "done" if last.ok else "failed"
			if last.ok:
				o.lines = [GameData.text("event_result_bonus" if last.bonus else "event_result_done")]
			else:
				o.lines = [GameData.text(str(last.reason))]
			return o
		var p := start_point(zone_id)
		if can_start(zone_id) and p != Vector3.INF and Overworld._flat_dist(world.player.global_position, p) <= NEAR_M:
			o.state = "near"
			o.lines = [GameData.text(str(c.get("intro_text", "event_intro_" + str(c.template))))]
			if start_mode(zone_id) == "use":
				o.lines.append("{use} " + GameData.text("event_how_begin"))
			else:
				o.lines.append(GameData.text("event_how_enter"))
			return o
		return {}
	var obj := str(c.get("objective_text", "event_obj_" + str(c.template)))
	match str(c.template):
		"defend":
			o.lines.append(GameData.text(obj))
			o.bar = clampf(t / float(c.hold), 0.0, 1.0)
			o.timer = maxf(0.0, float(c.hold) - t)
		"rescue":
			if _leader_out and is_instance_valid(_leader) and _leader.alive:
				o.lines.append(GameData.text("event_obj_leader") % _leader_name(c))
				o.bar = clampf(_leader.health / maxf(1.0, _leader.max_health), 0.0, 1.0)
				if freed_count() < _sealed.size():
					o.lines.append(GameData.text(obj) % [freed_count(), _sealed.size()])
			else:
				o.lines.append(GameData.text(obj) % [freed_count(), _sealed.size()])
				var ch := channel()
				o.bar = float(ch.share) if not ch.is_empty() else float(freed_count()) / maxf(1.0, _sealed.size())
			var down := 0
			for a in allies():
				if a.downed:
					down += 1
			if down > 0:
				o.lines.append(GameData.text("event_line_downed") % down)
			if not _reseal.is_empty():
				o.warn = GameData.text(str(c.get("reseal_text", "event_reseal_warn")))
		"break":
			o.lines.append(GameData.text(obj) % [broken_count(), _targets.size()])
			o.bar = float(broken_count()) / maxf(1.0, _targets.size())
			o.timer = maxf(0.0, float(c.time) - t)
		"hunt":
			var q := quarry()
			o.lines.append(GameData.text(obj) % (q.display_name if q and q.display_name != "" else GameData.text("unique_" + str(c.get("quarry_title", "")))))
			o.bar = float(_leg) / maxf(1.0, _spots.size() - 1)
	var b := str(c.get("bonus", ""))
	if b != "":
		var text := GameData.text(str(c.get("bonus_text", "event_bonus_" + b.get_slice(":", 0))))
		if text.contains("%d"):
			var n := int(b.get_slice(":", 1))
			text = text % ([kills, n] if b.begins_with("kills:") else [n])
		o.bonus = {"text": text, "state": bonus_state(zone_id)}
	if _away > 0.0:
		o.warn = GameData.text("event_warn_away") % int(ceil(AWAY_S - _away))
	return o

func _update_markers(c: Dictionary) -> void:
	if markers == null or not is_instance_valid(markers):
		return
	match str(c.template):
		"rescue":
			var ch := channel()
			var rs := reseal()
			for i in _sealed.size():
				var p := target_pos(i)
				if p == Vector3.INF:
					markers.hide_target(i)
					continue
				var st := "wait"
				var fill := -1.0
				var a: Variant = _allies[i] if i < _allies.size() else null
				if _sealed[i]:
					fill = thaw_share(i) if thaw_share(i) > 0.0 else -1.0
					st = "work" if fill > 0.0 else "wait"
				elif is_instance_valid(a) and a is Enemy:
					var ae := a as Enemy
					if ae.downed:
						st = "down"
						fill = float(ch.share) if not ch.is_empty() and int(ch.i) == i and ch.kind == "raise" else -1.0
					else:
						st = "ally"
						fill = ae.health / maxf(1.0, ae.max_health)
				else:
					st = "done"
				if not rs.is_empty() and int(rs.i) == i:
					st = "threat"
				var h := 2.7 if _sealed[i] else (1.6 if st == "down" else 2.3)
				markers.target(i, p + Vector3(0, h, 0), st, fill, GameData.text("event_mark_" + st) if st in ["wait", "down", "threat"] else "")
			if not rs.is_empty() and is_instance_valid(rs.caller):
				markers.beam((rs.caller as Enemy).global_position + Vector3(0, 1.5, 0), target_pos(int(rs.i)) + Vector3(0, 1.2, 0), float(rs.share))
			else:
				markers.beam_off()
		"break":
			for i in _spots.size():
				var standing: bool = _targets[i] != null
				var st := "wait" if standing else ("threat" if _restake[i] > 0.0 else "done")
				markers.target(i, _spots[i] + Vector3(0, 2.4, 0), st, -1.0, "")
		"hunt":
			var q := quarry()
			if q and q.alive:
				markers.target(0, q.global_position + Vector3(0, 3.0, 0), "threat", -1.0, "")

# --- The end --------------------------------------------------------------------------------------------

func _fail(reason: String) -> void:
	fail_reason = reason
	_end(false)

func _end(success: bool) -> void:
	var zid := running
	var id := event_id(zid)
	var c := cfg(zid)
	state[zid] = "done" if success else "failed"
	var z: Zone = world.zones.get(zid)
	var won_bonus := success and _bonus_won(c)
	if success:
		completions += 1
		var at := _event_point()
		var lvl := _level_at(z, at)
		var picks := int(c.reward_picks) + (int(c.get("bonus_picks", 2)) if won_bonus else 0)
		if c.get("reward_chest", false):
			# C1 (Tim's playtest, 2026-12-03): the reward is a chest at the start stone; it rolls when opened.
			world.place_event_chest(z, start_point(zid), id, str(c.reward_tc), picks, lvl, won_bonus)
		else:
			var drops := []
			for k in picks:
				drops.append_array(Loot.roll_source(str(c.reward_tc), lvl, "normal", world.player.state.mod("magic_find"), world.loot_rng, world.frozen_chance("normal", world.whiteout_active())))
			world.scatter(drops, at + Vector3(0, 0, 2.0))
		world.player.gain_xp(float(c.xp))
		world.xp_gained += float(c.xp)
		world.quest_event("event_done", [id])
	var reason := "" if success else (fail_reason if fail_reason != "" else "event_fail_left")
	last = {"zone": zid, "ok": success, "bonus": won_bonus, "reason": reason, "t": clock}
	banner = {"title": title(zid), "line": GameData.text(("event_result_bonus" if won_bonus else "event_result_done") if success else reason),
		"kind": ("bonus" if won_bonus else "done") if success else "failed", "t": clock}
	if world.hud:
		world.hud.show_message((GameData.text("event_done") % title(zid)) if success else (GameData.text("event_failed") % title(zid)), 3.0)
	_cleanup(success)
	if not success:
		_clear_bodies(zid)
	_stop()
	finished.emit(id, success)

## The end of a run: what it leaves behind.
func _cleanup(success: bool) -> void:
	var zid := running
	var z: Zone = world.zones.get(zid)
	match template(zid):
		"break":
			# Targets left standing go (a failed break shows the dressing's again; a done one leaves them down).
			for e in _targets:
				if e != null and is_instance_valid(e):
					world.crowd.remove_enemy(e)
			if not success:
				_show_props(z, true)
		"hunt":
			if not success:
				for e: Variant in [_quarry] + _minions:  # it got away, with its escort
					if is_instance_valid(e) and (e as Enemy).alive:
						world.crowd.remove_enemy(e as Enemy)
		"rescue":
			# Done: the freed walk off (a cheer first). Failed: they are sealed again where the dressing stands them.
			for a in allies():
				if success:
					a.downed = false
					a.health = a.max_health       # walking off: never downed again on the way
					a.leave_to = _leave_point()
					a.foe = null
					if a.anim_player.has_animation(&"emote-yes"):
						a.anim_player.play(&"emote-yes", 0.1)
					_leaving.append({"ally": a, "t": 0.0})
				else:
					world.crowd.remove_ally(a)
			_allies = []
			if not success:
				_restore_figures(z)
				# The leader goes back into the dark with the fail: a new run brings its own.
				if is_instance_valid(_leader) and _leader.alive:
					world.crowd.remove_enemy(_leader)
				_leader = null

## A failed run's own bodies (callers, escort, waves, a leader's minions) leave with it, so a retry starts clean and
## their deaths never count toward the next run's bonus.
func _clear_bodies(zid: String) -> void:
	for e in world.crowd.enemies.duplicate():
		if is_instance_valid(e) and e.alive and str(e.get_meta("event", "")) == zid:
			world.crowd.remove_enemy(e)

func _stop() -> void:
	if _light and is_instance_valid(_light):
		_light.queue_free()
	_light = null
	if markers and is_instance_valid(markers):
		markers.queue_free()
	markers = null
	running = ""
	_callers.clear()
	_targets = []
	_wave.clear()
	_quarry = null
	_minions.clear()
	_channel = {}
	_reseal = {}
	_leader = null
