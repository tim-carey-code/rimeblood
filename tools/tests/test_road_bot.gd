extends "res://tools/tests/test_base_m4a.gd"
## timeout: 1500
## M4a's road bot: a new level 1 hero walks Saltwick Hold -> Drift Road -> Blackpine Wood -> its waypoint -> home, on
## foot (click-to-move along the road), fighting what wakes with the real skills (Leech Bolt, Clot Shards, the basic
## attack; Open Vein from level 6), drinking when hurt, placing every point like a player would. It goes down both of
## Drift Road's cellars and keeps the cairn lit on the way, and stops in Blackpine Wood at its waypoint (half way:
## "early in Blackpine"), then travels home by the waypoint menu. It can die; the game brings it back at the last
## waypoint and it walks on. It reports its level and time per zone against §7's XP plan (level 6 early in Blackpine
## Wood). M4e: two routes on Drift Road, the full clear (every spur and the shore loop) and, with a new hero, the main road
## only; both report their time and level. Writes nothing. Run:
##   godot --headless --audio-driver Dummy --fixed-fps 60 --path . res://tools/tests/test_road_bot.tscn

const PLAN := ["clot_shards", "leech_bolt", "clot_shards", "leech_bolt", "open_vein", "clot_shards", "leech_bolt", "open_vein"]

var w: Overworld
var hero: Player
var game_t := 0.0
var placed := 0
var report := {}                      ## zone -> {"in_t", "in_level", "out_t", "out_level", "kills"}
var kills := 0
var _zone := ""
const BRIDGE_DRIFT := Vector3(-33, 0, -466)       ## Drift Road's side of the bridge (the edge is at (-34, -480))
const BRIDGE_BLACKPINE := Vector3(-36, 0, -496)   ## Blackpine Wood's side

func _init() -> void:
	watchdog_s = 1480.0

func run() -> void:
	w = await make_world()
	hero = w.player
	Tuning.hit_stop = false
	w.crowd.enemy_died.connect(func(e: Enemy, _k: Node) -> void:
		if e.team == Enemy.Team.HOSTILE:
			kills += 1)
	hero.leveled.connect(func(_l: int) -> void: _place())
	_enter("saltwick")
	var drift: ZoneLayout = load("res://scripts/world/zones/drift_road_layout.gd").new()
	var wood: ZoneLayout = load("res://scripts/world/zones/blackpine_layout.gd").new()
	# Saltwick: the fire to the gate.
	await go(Vector3(12, 0, 0))
	await go(Vector3(23, 0, -9))
	await go(Vector3(23, 0, -30))
	# Drift Road: the full clear (M4e: every spur out and back, the shore loop, both cellars and the cairn on the way).
	await walk_route(route(drift, true))
	# Over the bridge, back onto Drift Road and over again, on purpose: the report keeps each zone's first entry.
	await go(BRIDGE_BLACKPINE)
	var drift_in: float = report.drift_road.in_t if report.has("drift_road") else -1.0
	await go(BRIDGE_DRIFT)
	var stepped_back := w.current.zone_id == "drift_road"
	await go(BRIDGE_BLACKPINE)
	check(stepped_back and w.current.zone_id == "blackpine" and reentries >= 2 and report.has("drift_road") and is_equal_approx(float(report.drift_road.in_t), drift_in),
			"stepping back over the bridge and on again kept Drift Road's clock from its first entry (%d re-entries)" % reentries)
	# Blackpine Wood: from the bridge to its waypoint.
	for i in range(1, wood.centre.size()):
		var c: Array = wood.centre[i]
		var p := Vector3(c[0], 0, c[1])
		if Overworld._flat_dist(p, Vector3(wood.waypoint.x, 0, wood.waypoint.y)) < 20.0:
			break
		await go(p)
	await go(Vector3(wood.waypoint.x, 0, wood.waypoint.y + 1.0))
	await idle(1.0)
	var lvl_at_wp := hero.state.level
	# Home by the waypoint menu.
	w.use(w.nearest_use(hero))
	await idle(0.2)
	var menu_open := w.waypoint_menu.is_open
	w.waypoint_menu.cursor = 0
	w.waypoint_menu._armed = true
	w.waypoint_menu.choose()
	for i in 120:
		await idle(1.0 / 60.0)
		if not w._busy and w.current.zone_id == "saltwick":
			break
	_enter("saltwick_home")
	_close()
	# The report.
	print("ROAD BOT (headless, game time; §7 XP plan: level 6 early in Blackpine Wood, the Sledge-Hound at 8):")
	for z: String in ["saltwick", "drift_road", "blackpine"]:
		if report.has(z):
			var r: Dictionary = report[z]
			print("  %-11s  %5.1f min  level %d -> %d  kills %d" % [z, (float(r.out_t) - float(r.in_t)) / 60.0, int(r.in_level), int(r.out_level), int(r.kills)])
	print("  total %.1f min, level %d (%d XP), %d kills, %d deaths, %d refills, %d zone re-entries, cellars %s, cairn %s" % [game_t / 60.0, hero.state.level, hero.state.xp, kills, w.deaths, w.refills, reentries,
			str(["cellar_drift_1", "cellar_drift_2"].filter(func(c: String) -> bool: return report.has(c))), w.events.status("drift_road")])
	check(report.has("drift_road") and report.has("blackpine"), "the bot walked Saltwick -> Drift Road -> Blackpine Wood on foot")
	check(report.has("cellar_drift_1") and report.has("cellar_drift_2"), "it cleared both of Drift Road's cellars on the way")
	check(int(report.drift_road.out_level) >= 4 and int(report.drift_road.out_level) <= 6, "it left Drift Road at level %d (the plan's XP sum puts it at about 5)" % int(report.drift_road.out_level))
	check(lvl_at_wp >= 5 and lvl_at_wp <= 7, "it reached Blackpine Wood's waypoint at level %d (§7: level 6 early in Blackpine Wood)" % lvl_at_wp)
	var drift_min := (float(report.drift_road.out_t) - float(report.drift_road.in_t)) / 60.0
	check(drift_min >= 3.0 and drift_min <= 15.0, "Drift Road took %.1f min of game time (§7: a 5-6 min clear; the bot also did 2 cellars and the cairn)" % drift_min)
	check(menu_open and w.current.zone_id == "saltwick" and hero.alive, "from Blackpine Wood's waypoint the menu took it home to Saltwick Hold")
	await _main_only(drift, wood, drift_min, int(report.drift_road.out_level), lvl_at_wp)

## M4e (roadmap M4E plan §2 rule 10, §5.2 S2): the second style, a new hero on Drift Road's main road only (no spur, no
## loop, no cellar, no cairn), gate to bridge. It reports its time and level against the full clear's: shorter, and the
## same level or lower (the plan's estimate: about 4-4.5 min against 6-7, about a level lower by Skarrow).
func _main_only(drift: ZoneLayout, wood: ZoneLayout, full_min: float, full_level: int, full_wp_level: int) -> void:
	w.queue_free()
	await frames(3)
	w = await make_world()
	hero = w.player
	hero.leveled.connect(func(_l: int) -> void: _place())
	placed = 0
	report = {}                         # a new hero: its own zone clocks (the full clear's are already checked)
	_zone = ""
	var t0 := game_t
	await go(Vector3(12, 0, 0))
	await go(Vector3(23, 0, -9))
	await go(Vector3(23, 0, -30))
	var in_t := game_t
	await walk_route(route(drift, false))
	await go(Vector3(-38, 0, -500))
	var main_min := (game_t - in_t) / 60.0
	var drift_level := hero.state.level
	print("ROAD BOT, main road only: Drift Road %.1f min, level %d (the full clear: %.1f min, level %d); %d deaths" % [main_min, drift_level, full_min, full_level, w.deaths])
	check(w.current.zone_id == "blackpine" or Overworld._flat_dist(hero.global_position, Vector3(-38, 0, -500)) < 6.0, "main road only: the bot walked Drift Road from the gate to the bridge")
	check(main_min < full_min and drift_level <= full_level and drift_level >= 2,
		"main road only took %.1f min (the full clear %.1f) and left at level %d (the full clear %d)" % [main_min, full_min, drift_level, full_level])
	# M4e S9: on through Blackpine Wood's main road to its waypoint, as the full-clear bot went.
	var wood_t := game_t
	for st: Array in route(wood, false):
		if Overworld._flat_dist(st[1], Vector3(wood.waypoint.x, 0, wood.waypoint.y)) < 20.0:
			break
		await go(st[1])
	await go(Vector3(wood.waypoint.x, 0, wood.waypoint.y + 1.0))
	print("ROAD BOT, main road only: Blackpine Wood to its waypoint %.1f min, level %d there (the full clear: %d)" % [(game_t - wood_t) / 60.0, hero.state.level, full_wp_level])
	check(Overworld._flat_dist(hero.global_position, Vector3(wood.waypoint.x, 0, wood.waypoint.y)) < 4.0 and hero.state.level <= full_wp_level,
		"main road only, end to end: at Blackpine Wood's waypoint at level %d (the full clear %d)" % [hero.state.level, full_wp_level])

## The layout's route (ZoneLayout.route): "full" or "main"; Vector2 steps become points on the ground.
static func route(lay: ZoneLayout, full: bool) -> Array:
	return lay.route("full" if full else "main").map(func(st: Array) -> Array: return [st[0], Vector3((st[1] as Vector2).x, 0, (st[1] as Vector2).y), st[2]])

func walk_route(steps: Array) -> void:
	for st: Array in steps:
		match str(st[0]):
			"go":
				await go(st[1])
			"cellar":
				if not report.has(str(st[2])):
					await cellar(str(st[2]), st[1])
			"event":
				await cairn(st[1])

func _place() -> void:
	var st := hero.state
	while st.skill_points > 0 and placed < PLAN.size():
		if not st.place_skill(PLAN[placed]):
			break
		placed += 1
	while st.stat_points > 0:
		st.place_stat("vitality" if st.stat_points % 2 == 0 else "spirit")
	if st.rank("open_vein") > 0:
		st.assign_slot(5, "open_vein")

## A zone's clock runs from its first entry to its last exit. The bot can be pushed back over an edge (the Drift Road /
## Blackpine bridge) and step in again: that re-entry keeps the first entry's time and level and adds on to its kills.
## (It used to restart the clock, so a step back near the bridge read as a 0.7 min clear of Drift Road: the flaky
## "Drift Road took" check, which failed only in full runs, where a busier CPU changes the threaded avoidance.)
var reentries := 0
func _enter(zid: String) -> void:
	if _zone != "":
		_close()
	_zone = zid
	if report.has(zid):
		var r: Dictionary = report[zid]
		r.kills = kills - int(r.kills)      # back to a start count, so _close gives every kill made here in all visits
		reentries += 1
		print("bot t=%.0fs: back into %s (its clock keeps its first entry, %.0fs)" % [game_t, zid, float(r.in_t)])
	else:
		report[zid] = {"in_t": game_t, "in_level": hero.state.level, "kills": kills}

func _close() -> void:
	if report.has(_zone):
		var r: Dictionary = report[_zone]
		r.out_t = game_t
		r.out_level = hero.state.level
		r.kills = kills - int(r.kills)

func idle(s: float) -> void:
	var n := maxi(1, int(s * 60.0))
	for i in n:
		await frames(1)
		game_t += 1.0 / 60.0
		_track()

var _print_t := 0.0
func _track() -> void:
	_print_t += 1.0 / 60.0
	if _print_t >= 30.0:
		_print_t = 0.0
		print("bot t=%.0fs zone=%s pos=%s level=%d kills=%d life=%d alive=%s enemies=%d busy=%s path=%d" % [game_t, w.current.zone_id if w.current else "-", str(hero.global_position.round()), hero.state.level, kills, int(hero.life), hero.alive, w.crowd.enemies.size(), w._busy, hero.path.size()])
	if w.current and not w.current.is_cellar() and w.current.zone_id != _zone and w.current.zone_id in ["drift_road", "blackpine"]:
		_enter(w.current.zone_id)

## The foe to shoot: the nearest awake (or very near) one, the pack's followers before its elites (as a player would).
func _foe(r: float) -> Enemy:
	var best: Enemy = null
	var bd := INF
	for e in w.crowd.enemies:
		if not e.alive:
			continue
		var d := e.global_position.distance_squared_to(hero.global_position)
		if not (e.aggro or d < 81.0) or d > r * r:
			continue
		var score := d + (400.0 if e.is_elite() else 0.0)
		if score < bd:
			bd = score
			best = e
	return best

var _kite_t := 0.0

## Crowded (2 or more within 2.5 m): step away from them for half a second, along the walkable ground.
func _kite() -> bool:
	if _kite_t > 0.0:
		_kite_t -= 1.0 / 60.0
		return true
	var near := w.crowd.hostiles_near(hero.global_position, 2.5)
	if near.size() < 2:
		return false
	var c := Vector3.ZERO
	for e in near:
		c += e.global_position
	c /= near.size()
	var away := hero.global_position - c
	away.y = 0.0
	away = away.normalized() if away.length() > 0.1 else -hero.facing
	var map := w.get_world_3d().navigation_map
	hero.move_to(NavigationServer3D.map_get_closest_point(map, hero.global_position + away * 6.0))
	_kite_t = 0.5
	return true

var _stall_t := 0.0
var _stall_hp := -1.0
var _stall_e: Enemy
var _close_t := 0.0

## One frame of fighting if anything is near. True if it fought.
func fight_step() -> bool:
	if not hero.alive:
		return true
	if hero.life < hero.max_life() * 0.45:
		hero.drink_next()
	var e := _foe(14.0)
	if e == null:
		return false
	if _kite():
		return true
	# Blows not landing for 3 s (a tree or a hut in the way, an ice shield): close in for a second.
	if e != _stall_e:
		_stall_e = e
		_stall_hp = e.health + e.shield
		_stall_t = 0.0
	_stall_t += 1.0 / 60.0
	if e.health + e.shield < _stall_hp - 0.01:
		_stall_hp = e.health + e.shield
		_stall_t = 0.0
	if _stall_t > 3.0:
		_stall_t = 0.0
		_close_t = 1.2
	if _close_t > 0.0:
		_close_t -= 1.0 / 60.0
		hero.move_to(NavigationServer3D.map_get_closest_point(w.get_world_3d().navigation_map, e.global_position))
		if Overworld._flat_dist(hero.global_position, e.global_position) < 2.0:
			hero.skills.cast("basic_attack")
		return true
	hero.path = PackedVector3Array()
	hero.lock_target = e
	var near := w.crowd.hostiles_near(e.global_position, 4.0).size()
	var sk := hero.skills
	var dist := Overworld._flat_dist(hero.global_position, e.global_position)
	if hero.state.rank("open_vein") > 0 and e.is_elite() and hero.warmth > 20.0 and dist < 11.0:
		sk.cast("open_vein")
	elif hero.state.rank("clot_shards") > 0 and near >= 2 and hero.warmth > 6.0 and dist < 9.0:
		sk.cast("clot_shards")
	elif dist < 1.8 and hero.warmth < 3.0:
		sk.cast("basic_attack")
	else:
		sk.cast("leech_bolt")
	return true

## Walks to a point on the navmesh, fighting on the way.
func go(p: Vector3, limit_s := 240.0) -> void:
	var t := 0.0
	var map := w.get_world_3d().navigation_map
	var last_pos := hero.global_position
	var stuck := 0.0
	while t < limit_s:
		await idle(1.0 / 60.0)
		t += 1.0 / 60.0
		if w._busy:
			continue
		if not hero.alive:
			continue
		if fight_step():
			continue
		if Overworld._flat_dist(hero.global_position, p) < 2.5:
			return
		if hero.path.is_empty() or int(t * 60.0) % 90 == 0:
			hero.move_to(NavigationServer3D.map_get_closest_point(map, p))
		if int(t * 60.0) % 120 == 0:
			stuck = stuck + 2.0 if hero.global_position.distance_to(last_pos) < 0.5 else 0.0
			last_pos = hero.global_position
			if stuck >= 20.0:
				push_warning("road bot: stuck near %s going to %s" % [hero.global_position, p])
				return

func cellar(cid: String, door: Vector3) -> void:
	for attempt in 5:
		await go(door)
		await idle(0.3)
		if w._busy or not hero.alive:
			await idle(3.0)
			continue
		await w.enter_cellar(cid)
		if w.in_cellar():
			break
	if not w.in_cellar():
		push_warning("road bot: could not go down into %s" % cid)
		return
	report[cid] = {"in_t": game_t, "in_level": hero.state.level, "kills": kills}
	var t := 0.0
	while t < 60.0:
		var any := w.crowd.enemies.any(func(e: Enemy) -> bool: return e.alive and e.get_meta("zone", "") == cid)
		if not any:
			break
		var e := _foe(30.0)
		if e and Overworld._flat_dist(hero.global_position, e.global_position) > 12.0:
			hero.move_to(e.global_position)
		if e:
			e.aggro = true
		fight_step()
		await idle(1.0 / 60.0)
		t += 1.0 / 60.0
	# Died down there: the game took it back to its waypoint; the cellar is left for another time.
	if w.in_cellar() and w.current.zone_id == cid:
		await go(w.current.place("Chest").global_position + Vector3(0, 0, 1.2), 20.0)
	if w.in_cellar() and w.current.zone_id == cid:
		w.open_cellar_chest()
		await go(w.current.place("Exit").global_position, 20.0)
	if w.in_cellar():
		await w.leave_cellar()
	report[cid].out_t = game_t
	report[cid].out_level = hero.state.level

func cairn(at: Vector3) -> void:
	await go(at + Vector3(2.5, 0, 0))
	w.events.start("drift_road")
	var t := 0.0
	while t < 75.0 and w.events.running != "":
		if not fight_step() and Overworld._flat_dist(hero.global_position, at) > 4.0:
			hero.move_to(at + Vector3(2.5, 0, 0))
		await idle(1.0 / 60.0)
		t += 1.0 / 60.0
