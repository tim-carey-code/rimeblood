extends "res://tools/tests/test_base_m4a.gd"
## C1 (C1_BRIEF §4.5): the event templates. Every event row names a template ZoneEvents knows; the two shipped events
## (defend, rescue) are covered end to end by test_town_events at today's numbers. Here the two new ones, on Drift
## Road's event clearing with test rows swapped in for the run (the data file is not touched):
## - break: three inert targets stand where the dressing's stand-ins were; any damage breaks one; a wave body at a
##   broken one re-stakes it; all three down pays the reward and XP, and breaking a target gives no XP, loot or kill;
##   the timer running out fails it and puts the stand-ins back.
## - hunt: the quarry walks from spot to spot while the hero is away, the map may show it after the delay, killing it
##   completes the hunt; reaching its last spot fails it and it is gone.
## Writes nothing. Run:
##   godot --headless --audio-driver Dummy --fixed-fps 60 --path . res://tools/tests/test_event_templates.tscn
## timeout: 240

const EVENT := "keep_the_cairn_lit"   ## Drift Road's event id: its row is swapped for the test rows below

const BREAK_ROW := {"template": "break", "zone": "drift_road", "targets": 3, "target_family": "break_target", "target_life": 1.0,
	"target_name": "enemy_break_target", "time": 60.0, "waves": [0.0], "wave_size": 3, "family": "hollowed",
	"restake_tell": 1.5, "restake_reach": 2.5, "reward_tc": "cellar", "reward_picks": 2, "xp": 150}
const HUNT_ROW := {"template": "hunt", "zone": "drift_road", "quarry_family": "hollowed", "quarry_variant": "unique",
	"quarry_affixes": ["swift"], "quarry_minions": 0, "quarry_title": "", "marker_delay": 3.0, "break_off": 25.0,
	"reward_tc": "cellar", "reward_picks": 2, "xp": 150}

func _init() -> void:
	watchdog_s = 230.0

func run() -> void:
	_rows()
	var events: Dictionary = GameData.world().events
	var shipped: Dictionary = events[EVENT]
	events[EVENT] = BREAK_ROW.duplicate(true)
	var w := await make_world()
	w.player.god = true
	w.player.state.find_waypoint("drift_road")
	await w.travel_to("drift_road")
	await _break(w)
	events[EVENT] = HUNT_ROW.duplicate(true)
	await _hunt(w)
	events[EVENT] = shipped

func _rows() -> void:
	var ok := true
	var names: Array[String] = []
	for id: String in GameData.world().events:
		if id.begins_with("_"):
			continue
		var row: Dictionary = GameData.world().events[id]
		ok = ok and str(row.get("template", "")) in ZoneEvents.TEMPLATES and GameData.zone(str(row.zone)).get("event", "") == id
		names.append("%s: %s" % [id, row.get("template", "?")])
	check(ok, "every event row names a known template and its zone names it back (%s)" % ", ".join(names))

func _targets(w: Overworld) -> Array:
	return w.events.break_targets().filter(func(e: Variant) -> bool: return e != null)

func _break(w: Overworld) -> void:
	var z := w.current
	var posts := z.dressing.event_nodes
	check(posts.size() == 3 and posts.all(func(n: Node3D) -> bool: return n.visible), "break: the dressing stands three targets' stand-ins round the clearing")
	var at := z.place("Event").global_position
	w.put_hero(at + Vector3(2.5, 0, 0))
	await frames(2)
	w.use(w.nearest_use(w.player))
	check(w.events.running == "drift_road" and w.events.template("drift_road") == "break", "A at the clearing starts the break event")
	var ts := _targets(w)
	check(not w.player.is_in_combat() or w.crowd.enemies.any(func(e: Enemy) -> bool: return not e.def.inert and e.aggro), "standing targets alone never count as a fight (skills can still be set)")
	check(ts.size() == 3 and ts.all(func(e: Enemy) -> bool: return e.def.inert and e.alive and not e.aggro and w.crowd.enemies.has(e))
		and not posts.any(func(n: Node3D) -> bool: return n.visible), "three inert targets stand in the stand-ins' place (hidden now)")
	var p0 := Vector2(posts[0].global_position.x, posts[0].global_position.z)
	var t0 := ts[0] as Enemy
	check(Vector2(t0.global_position.x, t0.global_position.z).distance_to(p0) < 1.5, "each target stands on its stand-in's spot")
	# Break one: no XP, no loot, no kill.
	var xp0 := w.player.state.xp
	var kills0 := w.crowd.kills
	var rolls0 := w.loot_rolls
	w.crowd.damage_enemy(t0, t0.max_health + 1.0, w.player, "physical")
	await frames(2)
	check(w.events.broken_count() == 1 and is_equal_approx(w.player.state.xp, xp0) and w.crowd.kills == kills0
		and w.loot_rolls == rolls0, "any damage breaks a target; it gives no XP, kill or loot")
	# A wave body standing at the broken one stakes it again: stand the hero there so the wave comes to it.
	w.put_hero(t0.global_position if is_instance_valid(t0) else posts[0].global_position)
	var restaked := false
	for i in 20 * 60:
		await frames(1)
		if w.events.restakes > 0:
			restaked = true
			break
	check(restaked and w.events.broken_count() == 0, "a Leeched that reaches a broken target re-stakes it after its tell (%d re-stakes)" % w.events.restakes)
	# Clear the wave, then break all three.
	for e: Enemy in w.crowd.enemies.duplicate():
		if e.get_meta("event", "") == "drift_road" and not e.def.inert:
			w.crowd.damage_enemy(e, e.max_health + 1.0, w.player)
	await frames(2)
	var lvl0 := w.player.state.level
	xp0 = w.player.state.xp
	for e: Enemy in _targets(w):
		w.crowd.damage_enemy(e, e.max_health + 1.0, w.player)
	await frames(3)
	var gained: float = w.player.state.xp - xp0 if w.player.state.level == lvl0 else 150.0
	check(w.events.status("drift_road") == "done" and w.events.running == "" and is_equal_approx(gained, 150.0),
		"all three down at once: done, with the row's XP (%.0f)" % gained)
	check(not w.events.can_start("drift_road") and not posts.any(func(n: Node3D) -> bool: return n.visible),
		"it runs once until the area resets; the broken targets stay down")
	# The timer runs out: failed, the leftover targets go, the stand-ins come back.
	w.events.reset()
	check(posts.all(func(n: Node3D) -> bool: return n.visible), "a reset (resting at the fire) stands the stand-ins again")
	GameData.world().events[EVENT].time = 4.0
	w.put_hero(at + Vector3(2.5, 0, 0))
	await frames(2)
	check(w.events.start("drift_road"), "after a reset it starts again")
	var left := _targets(w)
	for i in 6 * 60:
		await frames(1)
		if w.events.running == "":
			break
	await frames(2)
	check(w.events.status("drift_road") == "failed" and left.all(func(e: Variant) -> bool: return not is_instance_valid(e) or not w.crowd.enemies.has(e))
		and posts.all(func(n: Node3D) -> bool: return n.visible), "the timer running out fails it: the targets go and the stand-ins stand again")
	for e: Enemy in w.crowd.enemies.duplicate():
		if e.get_meta("event", "") == "drift_road":
			w.crowd.remove_enemy(e)
	w.events.reset()

## Spots along the navmesh path from the event clearing back towards the waypoint, `gap` m apart.
func _spots(w: Overworld, n: int, gap: float) -> Array:
	var map := w.get_world_3d().navigation_map
	var a := NavigationServer3D.map_get_closest_point(map, w.current.place("Event").global_position)
	var b := NavigationServer3D.map_get_closest_point(map, w.current.start_point())
	var path := NavigationServer3D.map_get_path(map, a, b, true)
	var out: Array = [Vector2(a.x, a.z)]
	var walked := 0.0
	var next := gap
	for i in range(1, path.size()):
		var seg := path[i] - path[i - 1]
		seg.y = 0.0
		while walked + seg.length() >= next and out.size() < n:
			var p := path[i - 1] + seg.normalized() * (next - walked)
			out.append(Vector2(p.x, p.z))
			next += gap
		walked += seg.length()
	return out

func _hunt(w: Overworld) -> void:
	var lay := w.current.layout
	var spots := _spots(w, 3, 9.0)
	check(spots.size() == 3, "hunt: three spots along the road from the clearing (%d)" % spots.size())
	lay.event["spots"] = spots
	w.put_hero(w.current.start_point())          # far off: the quarry walks on unmet
	await frames(2)
	check(w.events.start("drift_road") and w.events.quarry() != null, "the hunt starts and its quarry stands at the first spot")
	var q := w.events.quarry()
	check(q.variant == "unique" and q.affixes.has("swift") and w.events.quarry_marker() == Vector3.INF, "it is the row's unique, unseen on the map at first")
	var first := w.events.quarry_leg()
	var moved := false
	for i in 4 * 60:
		await frames(1)
	var d1 := Vector2(q.global_position.x, q.global_position.z).distance_to(spots[1])
	moved = d1 < 9.0 - 1.0 or w.events.quarry_leg() > first
	check(moved and w.events.quarry_marker() != Vector3.INF, "it walks towards the next spot, and after the delay the map may show it (%.1f m to go)" % d1)
	var xp0 := w.player.state.xp
	var lvl0 := w.player.state.level
	w.crowd.damage_enemy(q, q.max_health + 1.0, w.player)
	await frames(3)
	var gained: float = w.player.state.xp - xp0
	check(w.events.status("drift_road") == "done" and (w.player.state.level > lvl0 or gained >= 150.0), "killing it completes the hunt (+%.0f XP with the kill's)" % gained)
	# Let it get away: it reaches its last spot and the hunt fails.
	w.events.reset()
	check(w.events.start("drift_road"), "after a reset the hunt starts again")
	var q2 := w.events.quarry()
	for i in 60 * 60:
		await frames(1)
		if w.events.running == "":
			break
	await frames(2)
	check(w.events.status("drift_road") == "failed" and (not is_instance_valid(q2) or not w.crowd.enemies.has(q2)),
		"the quarry reaching its last spot fails the hunt, and it is gone")
	lay.event.erase("spots")
