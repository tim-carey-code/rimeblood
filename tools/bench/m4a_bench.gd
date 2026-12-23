extends Node
## M4a's performance check (GAME_PLAN.md §10 "Performance", §11 M4 "cross the Drift Road -> Blackpine edge without a
## pause"), for the owner's machine: run tools/bench/run_m4a_bench.sh (one window, V-Sync off, audio muted).
## The world as the game plays it (the night look in every zone, the packs, drops) with a fresh, never-saved hero: he
## walks Saltwick Hold from the fire to the gate, the whole of Drift Road fighting on the way, over the bridge into
## Blackpine Wood while it loads in the background, and on to Blackpine's waypoint. Every frame is timed (wall clock)
## per leg; the 60 m either side of the bridge are also timed on their own ("edge"). Pass (§10): the 95th-percentile
## frame under 16.6 ms and no frame over 33 ms.
##
## The Falls Road route (falls=1, run_m4a_bench.sh --falls): the falls practice hero (level 11, the Mill relit,
## Skarrow done, so the Mill Head gate is open) walks from the Mill Head gate down the Falls Road — its main line
## and the Cutters' Track loop, the way a player who explores a little walks it — on to the Mirewold edge. The
## "edge" is the 60 m round the Mill Head gate (§11 again: cross it with no pause). Files bench_falls.* (an agent
## check writes bench_falls_check.*).
##
## Two modes (bench v3, docs/PERF_RESULTS.md "Bench v3"):
##   realistic (the default, the pass/fail run): a hero who plays like a player (tools/bench/bench_hero.gd): he can
##     die, has a kit for each zone's level band, and fights what wakes before walking on, so the crowd round him is
##     the one §7 plans (30-45 on screen at peak, about 30 kills a minute). The summary prints the awake crowd and the
##     kill rate per leg and marks the run UNREPRESENTATIVE if they fall far outside the plan.
##   stress (mode=stress): the bench as it was before v3: a level 1 hero who cannot die and fights 2 s in every 3 while
##     walking on, so every pack he passes piles up behind him (100+ awake). Labelled STRESS, written to its own files,
##     not the pass/fail run.
## Both write user://<out>.txt, .json and .csv (one row per recorded frame: tools/bench/frame_trace.gd) and quit.
## User args after "--": mode=stress, quick=1 (agent check: the legs cut short; never writes the owner's files),
## out=<name>, expect=WxH, tune=<name>:<value>[,...].

const M2 := preload("res://tools/bench/m2_bench.gd")
const FrameTrace := preload("res://tools/bench/frame_trace.gd")
const BenchHero := preload("res://tools/bench/bench_hero.gd")
const OWNER_OUT := "bench_m4a"
const CHECK_OUT := "bench_m4a_check"
const STRESS_OUT := "bench_m4a_stress"
const STRESS_CHECK_OUT := "bench_m4a_stress_check"
const FALLS_OUT := "bench_falls"
const FALLS_CHECK_OUT := "bench_falls_check"
const FALLS_STRESS_OUT := "bench_falls_stress"
const FALLS_STRESS_CHECK_OUT := "bench_falls_stress_check"
const BRIDGE := Vector3(-34, 0, -480)
const FALLS_GATE := Vector3(-104, 0, -1100)
const EDGE_SPAN := 60.0
const LEG_NAMES := {"saltwick": "Saltwick Hold", "drift_road": "Drift Road", "blackpine": "Blackpine Wood", "falls_road": "Falls Road", "edge": "edge (bridge)"}
## GAME_PLAN §7 "Density": 30-45 on screen at peak, about 30 kills a minute on average. The run is UNREPRESENTATIVE
## when a zone's awake crowd peaks under half or over double the plan, or the outdoor kill rate while fighting (an
## enemy awake, the hero alive and not walking back) is under half or over double it.
const PLAN_AWAKE_PEAK := [30, 45]
const PLAN_KILLS_PER_MIN := 30.0
const DEAD_SHARE_MAX := 0.2           ## or when the hero was dead or walking back for more than this share of the leg

var mode := "realistic"               ## or "stress"
var quick := false
var out_name := ""
var read_args := true
var quit_when_done := true
var route_cut := 0                    ## tests: only the first N points of each leg's road outside the town (0: all)
var leg_limit := 0.0                  ## s a leg may take before the bench moves on (0: 900 realistic, 600 stress, 25 quick)
var results: Array = []
var legs_info := {}                   ## leg -> the crowd and the hero in it (awake, kills a minute, deaths ...)
var flags: Array[String] = []         ## why the run is UNREPRESENTATIVE (empty: it is not)
var info := {}
var summary_text := ""
var txt_path := ""
var json_path := ""
var csv_path := ""
var world: Overworld
var trace: Node                       ## FrameTrace
var bot: RefCounted                   ## BenchHero (realistic mode)
var reached := {}                     ## leg -> "points reached / route length"
var crossed := false
var falls := false                    ## the Falls Road route (falls=1): the practice hero, the Mill Head gate -> the Mirewold edge

signal finished

var _label: Label
var _vp := RID()
var _legs := ["saltwick", "drift_road", "blackpine"]
var _bench_name := "M4a"              ## the label and the summary's route name
var _title := "Saltwick -> Drift Road -> Blackpine Wood"
var _edge_at := BRIDGE                ## the edge frames are the 60 m round this point
var _edge_txt := "Drift Road -> Blackpine Wood"
var _crossed_txt := "the bridge"
var _leg_names: Dictionary = LEG_NAMES.duplicate()
var _leg := -1
var _route: Array[Vector3] = []
var _reach: Array[float] = []         ## how near each route point counts as reached
var _wp := 0
var _route_from := 0                  ## where _route starts in the leg's full road (the quick check walks its tail)
var _wp_t := 0.0
var _leg_t := 0.0
var _started_us := 0
var _warm := 2.0
var _expect := "1920x1080"        ## expect=WxH: the window size this run must render at
var _win_sizes := {}                  ## real window sizes seen on recorded frames
var _game := {}                       ## leg -> {kills, leg_s, fight_s, dead_s, back_s, deaths, level_in, level_out}
var _repath_t := 0.0
const STILL_S := 1.5                  ## realistic hero: walking but not 0.4 m further in this long: he is stuck
const ASIDE_S := 0.6                  ## then he steps another way for this long
var _still_t := 0.0
var _still_p := Vector3.ZERO
var _aside_t := 0.0
var _aside_n := 0
var _deaths_seen := 0

## The output name a run may write: quick and headless runs are agent checks and never get the owner's files.
static func resolve_out_name(asked: String, run_mode: String, is_quick: bool, headless: bool, falls := false) -> String:
	var check := is_quick or headless
	# --stress --falls is its own run (the worst-case pile dragged down the Falls Road): it must never write the
	# plain stress files, whose numbers the owner compares against the M4a zones'.
	var own := FALLS_STRESS_OUT if (falls and run_mode == "stress") else STRESS_OUT if run_mode == "stress" else FALLS_OUT if falls else OWNER_OUT
	var chk := FALLS_STRESS_CHECK_OUT if (falls and run_mode == "stress") else STRESS_CHECK_OUT if run_mode == "stress" else FALLS_CHECK_OUT if falls else CHECK_OUT
	if asked == "" or (check and asked in [OWNER_OUT, STRESS_OUT, FALLS_OUT, FALLS_STRESS_OUT]):
		return chk if check else own
	return asked

func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	for action in InputMap.get_actions():
		for e in InputMap.action_get_events(action):
			if e is InputEventJoypadButton or e is InputEventJoypadMotion:
				InputMap.action_erase_event(action, e)
	if read_args:
		for a in OS.get_cmdline_user_args():
			var kv := a.split("=", true, 1)
			if kv.size() == 2 and kv[0] == "quick" and kv[1] == "1":
				quick = true
			elif kv.size() == 2 and kv[0] == "out":
				out_name = kv[1]
			elif kv.size() == 2 and kv[0] == "expect":
				_expect = kv[1]
			elif kv.size() == 2 and kv[0] == "tune":
				_tune(kv[1])
			elif kv.size() == 2 and kv[0] == "mode" and kv[1] in ["realistic", "stress"]:
				mode = kv[1]
			elif kv.size() == 2 and kv[0] == "falls" and kv[1] == "1":
				falls = true
	if falls:
		_bench_name = "Falls Road"
		_title = "the Mill -> the Falls Road -> the Mirewold edge"
		_edge_at = FALLS_GATE
		_edge_txt = "the Mill Head gate into the Falls Road"
		_crossed_txt = "the Mill Head gate"
		_leg_names["edge"] = "edge (Mill Head gate)"
		_legs = ["falls_road"]
	var headless := DisplayServer.get_name() == "headless"
	out_name = resolve_out_name(out_name, mode, quick, headless, falls)
	if leg_limit <= 0.0:
		leg_limit = 25.0 if quick else (600.0 if mode == "stress" else 900.0)
	if headless:
		get_window().size = Vector2i(1920, 1080)
	DisplayServer.window_set_vsync_mode(DisplayServer.VSYNC_DISABLED)
	Tuning.hit_stop = false
	Tuning.whiteout = false
	world = load("res://scenes/main/world.tscn").instantiate()
	world.save_enabled = false
	world.load_on_start = false
	if falls:
		world.falls_practice = true
	add_child(world)
	_vp = get_viewport().get_viewport_rid()
	trace = FrameTrace.new()
	trace.name = "FrameTrace"
	trace.legs = _legs
	add_child(trace)
	world.crowd.enemy_died.connect(_on_enemy_died)
	var layer := CanvasLayer.new()
	layer.layer = 30
	add_child(layer)
	_label = Label.new()
	_label.position = Vector2(24, 140)
	_label.add_theme_font_size_override("font_size", 18)
	layer.add_child(_label)
	_started_us = Time.get_ticks_usec()

func _route_for(leg: String) -> Array[Vector3]:
	var out: Array[Vector3] = []
	match leg:
		"saltwick":
			out = [Vector3(12, 0, 0), Vector3(23, 0, -9), Vector3(23, 0, -30), Vector3(23, 0, -44)]
		"drift_road", "blackpine", "falls_road":
			var lay: ZoneLayout = Zone.layout_for(leg)     # shared and warmed (M4e: a fresh build costs ~70 ms in the frame)
			# M4e S9: the main road plus each loop (taken at its fork: Drift Road's shore path; Blackpine's Stream walk to
			# its waypoint; the Falls Road route the same, its Cutters' Track loop), the way a player who explores a
			# little walks it.
			for st: Array in lay.route("loop"):
				if st[0] == "go":
					out.append(Vector3((st[1] as Vector2).x, 0, (st[1] as Vector2).y))
			if leg == "blackpine":
				var cut := 0
				for i in out.size():
					if Overworld._flat_dist(out[i], Vector3(lay.waypoint.x, 0, lay.waypoint.y)) < 25.0:
						cut = i
						break
				out = out.slice(0, cut)
				out.append(Vector3(lay.waypoint.x, 0, lay.waypoint.y + 1.0))
	return out

## Realistic mode: the same road, and on Drift Road the few steps to its waypoint (half way, beside the road), which
## a player touches: it is where he wakes after a death. Returns [points, how near each counts as reached].
func _real_route(leg: String) -> Array:
	var pts := _route_for(leg)
	var reach: Array[float] = []
	reach.resize(pts.size())
	reach.fill(2.5)
	if leg == "drift_road":
		var lay: ZoneLayout = Zone.layout_for("drift_road")
		var wp := Vector3(lay.waypoint.x, 0, lay.waypoint.y + 1.0)
		var at := 0
		for i in pts.size():
			if Overworld._flat_dist(pts[i], wp) < Overworld._flat_dist(pts[at], wp):
				at = i
		pts.insert(at + 1, wp)
		reach.insert(at + 1, 1.4)
	return [pts, reach]

func _start_leg(i: int) -> void:
	_leg = i
	_wp = 0
	_wp_t = 0.0
	_leg_t = 0.0
	var leg: String = _legs[i]
	_route_from = 0
	if mode == "stress":
		_route = _route_for(leg)
		_reach.resize(_route.size())
		_reach.fill(2.5)
	else:
		var rr := _real_route(leg)
		_route = rr[0]
		_reach = rr[1]
	if route_cut > 0 and leg != "saltwick":
		_route = _route.slice(0, route_cut)
		_reach = _reach.slice(0, route_cut)
	if quick:
		if falls:
			# The agent check: the head of the road — from the Mill Head across the gate (the edge the real run
			# times) and into the first packs beyond it.
			var keep := mini(6, _route.size())
			_reach = _reach.slice(0, keep)
			_route = _route.slice(0, keep)
			world.put_hero(world.crowd.ground(NavigationServer3D.map_get_closest_point(world.get_world_3d().navigation_map, _route[0])))
		else:
			# The agent check: start each leg near its end, and the road leg just before the bridge.
			var keep := 3 if leg != "drift_road" else 4
			_route_from = maxi(0, _route.size() - keep)
			_reach = _reach.slice(maxi(0, _route.size() - keep))
			_route = _route.slice(maxi(0, _route.size() - keep))
			world.put_hero(world.crowd.ground(NavigationServer3D.map_get_closest_point(world.get_world_3d().navigation_map, _route[0])))
	if bot:
		bot.enter_leg(leg)
	_game[leg] = {"kills": 0, "leg_s": 0.0, "fight_s": 0.0, "dead_s": 0.0, "back_s": 0.0, "deaths": 0, "unstuck": 0, "given_up": 0,
		"level_in": world.player.state.level, "level_out": world.player.state.level}

func _on_enemy_died(e: Enemy, _killer: Node) -> void:
	if e.team == Enemy.Team.HOSTILE and _leg >= 0 and _leg < _legs.size():
		_game[_legs[_leg]].kills += 1

func _process(delta: float) -> void:
	if world == null or not world.ready_done:
		return
	if _leg < 0:
		world.player.god = mode == "stress"
		_warm -= delta
		if _warm <= 0.0:
			if mode != "stress":
				bot = BenchHero.new()
				bot.setup(world)
			_start_leg(0)
		return
	if _leg >= _legs.size():
		return
	var leg: String = _legs[_leg]
	_leg_t += delta
	var hero := world.player
	var awake := 0
	var seen := 0
	for e in world.crowd.enemies:
		if e.alive:
			if e.aggro:
				awake += 1
			if world.crowd.in_view(e.global_position):
				seen += 1
	var g: Dictionary = _game[leg]
	g.leg_s += delta
	g.level_out = hero.state.level
	if world.deaths > _deaths_seen:
		g.deaths += world.deaths - _deaths_seen
		_deaths_seen = world.deaths
	if not hero.alive:
		g.dead_s += delta
	elif bot and bot.returning:
		g.back_s += delta
	elif awake > 0:
		g.fight_s += delta
	if not world._busy:
		var ws := get_window().size
		_win_sizes["%dx%d" % [ws.x, ws.y]] = true
		trace.note(_leg, Overworld._flat_dist(hero.global_position, _edge_at) < EDGE_SPAN, awake, seen, world.crowd.enemies.size(),
			bot.state_code() if bot else 0, hero.state.level)
	if world.current and world.current.zone_id == _legs[_legs.size() - 1]:
		crossed = true
	if mode == "stress":
		_drive(delta)
	else:
		_drive_real(delta)
	if _wp >= _route.size() or _leg_t > leg_limit:
		reached[leg] = "%d/%d" % [mini(_wp, _route.size()), _route.size()]
		if _leg + 1 < _legs.size():
			_start_leg(_leg + 1)
		else:
			_leg += 1
			_finish()
	_label.text = "Rimeblood %s bench%s (%s)\n%s, %d fps\nPlease don't touch anything; it closes itself." % [
		_bench_name, ", STRESS" if mode == "stress" else "", _title, leg if _leg < _legs.size() else "done", Engine.get_frames_per_second()]

## Stress mode, the bench as it was before v3: walk the route; fight whatever is awake within 12 m (Leech Bolt, Clot
## Shards) for 2 s in every 3 and walk on in the third, so nothing he passes is ever left behind.
func _drive(delta: float) -> void:
	var hero := world.player
	if _wp >= _route.size():
		return
	_wp_t += delta
	var target := _route[_wp]
	if Overworld._flat_dist(hero.global_position, target) < 2.5 or _wp_t > 40.0:
		_wp += 1
		_wp_t = 0.0
		return
	var foe: Enemy = null
	var bd := 144.0
	for e in world.crowd.enemies:
		if e.alive and e.aggro:
			var d := e.global_position.distance_squared_to(hero.global_position)
			if d < bd:
				bd = d
				foe = e
	if foe and fmod(_leg_t, 3.0) < 2.0:
		hero.path = PackedVector3Array()
		hero.lock_target = foe
		hero.skills.cast("clot_shards" if int(_leg_t * 4.0) % 3 == 0 else "leech_bolt")
		return
	if hero.path.is_empty() or int(_wp_t * 60.0) % 60 == 0:
		hero.move_to(NavigationServer3D.map_get_closest_point(world.get_world_3d().navigation_map, target))

## Realistic mode: the hero fights what is near until it is dead, then walks on (BenchHero). After a death he wakes
## where the game puts him and walks the road again from there to where he had got to.
func _drive_real(delta: float) -> void:
	var hero := world.player
	if bot.woke():
		_plan_walk_back()
	if _aside_t > 0.0:
		_aside_t -= delta
		if _aside_t <= 0.0 or not hero.alive:
			hero.scripted_stick = Vector2.ZERO
			_aside_t = 0.0
	if not hero.alive or world._busy or _wp >= _route.size():
		return
	if bot.fight(delta):
		_still_t = 0.0
		_still_p = hero.global_position
		return
	bot.at_ease()
	if _aside_t > 0.0:
		return
	var back: bool = bot.returning and not bot.resume.is_empty()
	var target: Vector3 = bot.resume[0] if back else _route[_wp]
	var reach := 2.5 if back else _reach[_wp]
	_wp_t += delta                      # walking time only: a fight does not run this clock
	if Overworld._flat_dist(hero.global_position, target) < reach or _wp_t > 40.0:
		if _wp_t > 40.0:
			_game[_legs[_leg]].given_up += 1
		_wp_t = 0.0
		_repath_t = 0.0
		if back:
			bot.resume.pop_front()
		else:
			_wp += 1
		if bot.resume.is_empty():
			bot.returning = false
		return
	_repath_t -= delta
	if hero.path.is_empty() or _repath_t <= 0.0:
		_repath_t = 1.0
		hero.move_to(NavigationServer3D.map_get_closest_point(world.get_world_3d().navigation_map, target))
	# Walking and not moving (wedged in a wall's corner, pressed on a prop): what a player does, a step another way
	# (the stick, which wins over the click-move; each try a different way), then the road again.
	_still_t += delta
	if _still_t >= STILL_S:
		if hero.global_position.distance_to(_still_p) < 0.4:
			var g: Dictionary = _game[_legs[_leg]]
			g.unstuck += 1
			hero.scripted_stick = [Vector2(1, 0), Vector2(0, 1), Vector2(-1, 0), Vector2(0, -1)][_aside_n % 4]
			_aside_n += 1
			_aside_t = ASIDE_S
		_still_t = 0.0
		_still_p = hero.global_position

## The road from where he woke to where he had got to: every point of the full route up to the one he was walking to,
## from the nearest to him on.
func _plan_walk_back() -> void:
	var pts: Array[Vector3] = []
	for i in _leg:
		pts.append_array(_real_route(_legs[i])[0])
	var full: Array[Vector3] = _real_route(_legs[_leg])[0]
	pts.append_array(full.slice(0, _route_from + _wp))
	var at := -1
	var here := world.player.global_position
	for i in pts.size():
		if at < 0 or Overworld._flat_dist(pts[i], here) < Overworld._flat_dist(pts[at], here):
			at = i
	bot.resume = pts.slice(at) if at >= 0 else pts
	bot.returning = not bot.resume.is_empty()
	_wp_t = 0.0

## tune=<name>:<value>[,<name>:<value>]: Tuning values for an A/B run (perf part 2: hostile_leash_m, lod_near ...).
## Printed with the results; the route and the pass rule are unchanged.
var tuned := {}
func _tune(spec: String) -> void:
	for pair in spec.split(",", false):
		var nv := pair.split(":", true, 1)
		if nv.size() != 2 or not (nv[0] in Tuning):
			push_error("m4a_bench: unknown tune %s" % pair)
			continue
		var cur: Variant = Tuning.get(nv[0])
		var v: Variant = nv[1]
		match typeof(cur):
			TYPE_BOOL:
				v = nv[1] in ["1", "true", "on"]
			TYPE_INT:
				v = int(nv[1])
			TYPE_FLOAT:
				v = float(nv[1])
		Tuning.set(nv[0], v)
		tuned[nv[0]] = v

## A leg's crowd and hero, from the trace's rows and the game's own counters.
func _leg_info(i: int) -> Dictionary:
	var leg: String = _legs[i]
	var g: Dictionary = _game.get(leg, {})
	var aw: Array = trace.spread(i, FrameTrace.F_AWAKE)
	var sn: Array = trace.spread(i, FrameTrace.F_SEEN)
	var p: Dictionary = trace.parts(i)
	var fight_min := float(g.get("fight_s", 0.0)) / 60.0
	var leg_min := float(g.get("leg_s", 0.0)) / 60.0
	var kills := int(g.get("kills", 0))
	return {"awake_mean": maxf(0.0, float(p.all.awake)), "awake_p95": maxf(0.0, float(aw[1])), "awake_max": maxf(0.0, float(aw[2])),
		"on_screen_mean": maxf(0.0, float(p.all.on_screen)), "on_screen_p95": maxf(0.0, float(sn[1])), "on_screen_max": maxf(0.0, float(sn[2])),
		"alive_max": maxf(0.0, float(trace.spread(i, FrameTrace.F_ALIVE)[2])),
		"kills": kills, "leg_s": float(g.get("leg_s", 0.0)), "fight_s": float(g.get("fight_s", 0.0)),
		"kills_per_min_fighting": kills / fight_min if fight_min > 0.0 else 0.0, "kills_per_min_leg": kills / leg_min if leg_min > 0.0 else 0.0,
		"deaths": int(g.get("deaths", 0)), "dead_s": float(g.get("dead_s", 0.0)), "walk_back_s": float(g.get("back_s", 0.0)),
		"level_in": int(g.get("level_in", 0)), "level_out": int(g.get("level_out", 0)),
		"unstuck": int(g.get("unstuck", 0)), "given_up": int(g.get("given_up", 0)),
		"level_given": (bot.raised[leg] as Array)[1] if bot and bot.raised.has(leg) else 0,
		"level_arrived": (bot.raised[leg] as Array)[0] if bot and bot.raised.has(leg) else int(g.get("level_in", 0)),
		"route": str(reached.get(leg, ""))}

## Why a leg with packs is far outside §7's plan (empty: it is not). Pure: the tests call it.
static func judge(name: String, m: Dictionary) -> Array[String]:
	var out: Array[String] = []
	var peak := float(m.awake_max)
	if peak < PLAN_AWAKE_PEAK[0] * 0.5:
		out.append("%s: the awake crowd peaked at %d, under half of the plan's %d-%d" % [name, int(peak), PLAN_AWAKE_PEAK[0], PLAN_AWAKE_PEAK[1]])
	elif peak > PLAN_AWAKE_PEAK[1] * 2.0:
		out.append("%s: the awake crowd peaked at %d, over double the plan's %d-%d" % [name, int(peak), PLAN_AWAKE_PEAK[0], PLAN_AWAKE_PEAK[1]])
	if float(m.leg_s) > 0.0 and (float(m.dead_s) + float(m.walk_back_s)) / float(m.leg_s) > DEAD_SHARE_MAX:
		out.append("%s: dead or walking back for %d%% of the leg (%d deaths)" % [name, int(round(100.0 * (float(m.dead_s) + float(m.walk_back_s)) / float(m.leg_s))), int(m.deaths)])
	if int(m.get("given_up", 0)) > 0:
		out.append("%s: %d road points given up on after 40 s without reaching them (the hero was stuck)" % [name, int(m.given_up)])
	var r := str(m.route).split("/")
	if r.size() == 2 and int(r[0]) < int(r[1]):
		out.append("%s: the road was not finished (%s points)" % [name, str(m.route)])
	return out

## §7's kill rate is an outdoor average ("about 30 kills a minute on average"), so it is judged over the legs with
## packs together: every hostile killed there over the minutes spent fighting there. Pure.
static func judge_rate(kills: int, fight_s: float) -> Array[String]:
	var rate := kills / (fight_s / 60.0) if fight_s > 0.0 else 0.0
	if rate < PLAN_KILLS_PER_MIN * 0.5 or rate > PLAN_KILLS_PER_MIN * 2.0:
		return ["outdoors: %.0f kills a minute while fighting, far from the plan's %d" % [rate, int(PLAN_KILLS_PER_MIN)]]
	return []

## Under the table: where each leg's time goes (every part on its own frame), on all frames and on the slow ones, and
## how the slow ones sit in time.
func diag_lines() -> Array[String]:
	var out: Array[String] = ["Where the time goes, each part on its own frame (ms; '-' = not measured; unaccounted = wall - max(game cpu + render cpu, gpu frame): the present, the blit, the compositor, waits):"]
	var v := func(x: float) -> String: return "-" if x < 0.0 else "%.2f" % x
	for i in _legs.size():
		var nm: String = _leg_names[_legs[i]]
		var p: Dictionary = trace.parts(i)
		if int(p.all.frames) == 0:
			continue
		var f3 := func(f: int) -> String:
			var s: Array = trace.spread(i, f)
			return "%s / %s / %s" % [v.call(s[0]), v.call(s[1]), v.call(s[2])]
		out.append("%-16s p50 / p95 / max: game cpu %s | render cpu %s | gpu viewport %s | gpu frame (with skinning, particles) %s | gpu interval %s" % [
			nm, f3.call(FrameTrace.F_GAME), f3.call(FrameTrace.F_RCPU), f3.call(FrameTrace.F_GVP), f3.call(FrameTrace.F_GFRAME), f3.call(FrameTrace.F_GINT)])
		for which: String in ["all", "slow"]:
			var m: Dictionary = p[which]
			out.append("%-16s means, %s (%d): wall %s = game cpu %s + draw %s (of it render cpu %s) + after draw %s | gpu viewport %s, gpu frame %s, gpu interval %s | unaccounted %s | awake %s, on screen %s" % [
				"", "all frames" if which == "all" else "frames over 33 ms", int(m.frames), v.call(m.wall), v.call(m.game_cpu), v.call(m.draw), v.call(m.render_cpu),
				v.call(m.after_draw), v.call(m.gpu_viewport), v.call(m.gpu_frame), v.call(m.gpu_interval), v.call(m.unaccounted), v.call(m.awake), v.call(m.on_screen)])
		var lt: Array = trace.leg_times(i)
		out.append("%-16s slow frames: %s" % ["", str(FrameTrace.slow_pattern(lt[0], lt[1]).text)])
	return out

func crowd_lines() -> Array[String]:
	var out: Array[String] = ["The crowd and the hero (GAME_PLAN §7: %d-%d on screen at peak, about %d kills a minute):" % [PLAN_AWAKE_PEAK[0], PLAN_AWAKE_PEAK[1], int(PLAN_KILLS_PER_MIN)]]
	for i in _legs.size():
		var leg: String = _legs[i]
		var m: Dictionary = legs_info[leg]
		var lvl := "level %d -> %d" % [int(m.level_in), int(m.level_out)]
		if int(m.level_given) > 0:
			lvl += " (arrived at %d, given §7's level %d)" % [int(m.level_arrived), int(m.level_given)]
		out.append("%-16s awake mean %.1f, p95 %d, max %d | on screen mean %.1f, p95 %d, max %d (alive max %d) | %d kills in %.1f min: %.1f a minute while fighting (%.1f min), %.1f over the leg | deaths %d (dead %.0f s, walking back %.0f s)%s | hero %s" % [
			_leg_names[leg], float(m.awake_mean), int(m.awake_p95), int(m.awake_max), float(m.on_screen_mean), int(m.on_screen_p95), int(m.on_screen_max), int(m.alive_max), int(m.kills), float(m.leg_s) / 60.0,
			float(m.kills_per_min_fighting), float(m.fight_s) / 60.0, float(m.kills_per_min_leg), int(m.deaths), float(m.dead_s), float(m.walk_back_s),
			(", stepped out of a snag %d times" % int(m.unstuck)) if int(m.unstuck) > 0 else "", lvl])
	var o: Dictionary = legs_info.outdoors
	out.append("%-16s %d kills in %.1f min of fighting: %.1f a minute (the plan's rate is an outdoor average: this is the number judged)" % [
		"Outdoors", int(o.kills), float(o.fight_s) / 60.0, float(o.kills_per_min_fighting)])
	return out

func _finish() -> void:
	var all := PackedFloat32Array()
	var mean_of := func(leg: int, edge: bool, f: int) -> float:
		var sum := 0.0
		var n := 0
		for i in trace.count():
			if ((edge and trace.field(i, FrameTrace.F_EDGE) > 0.0) or (not edge and int(trace.field(i, FrameTrace.F_LEG)) == leg)) and trace.field(i, f) >= 0.0:
				sum += trace.field(i, f)
				n += 1
		return sum / n if n > 0 else 0.0
	for leg: String in _legs + ["edge"]:
		var li := _legs.find(leg)
		var ms: PackedFloat32Array = trace.wall_of(li, leg == "edge")
		if leg != "edge":
			all.append_array(ms)
		var r := M2.summarise(_leg_names[leg], ms)
		r.draws_avg = mean_of.call(li, leg == "edge", FrameTrace.F_DRAWS)
		r.gpu_ms_avg = mean_of.call(li, leg == "edge", FrameTrace.F_GVP)
		r.enemies_avg = mean_of.call(li, leg == "edge", FrameTrace.F_ALIVE)
		results.append(r)
	var total := M2.summarise("whole run", all)
	results.append(total)
	var deaths := 0
	var out_kills := 0
	var out_fight := 0.0
	for i in _legs.size():
		var leg: String = _legs[i]
		legs_info[leg] = _leg_info(i)
		deaths += int(legs_info[leg].deaths)
		if leg != "saltwick":                       # the town has no packs: nothing to judge
			flags.append_array(judge(_leg_names[leg], legs_info[leg]))
			out_kills += int(legs_info[leg].kills)
			out_fight += float(legs_info[leg].fight_s)
	flags.append_array(judge_rate(out_kills, out_fight))
	legs_info["outdoors"] = {"kills": out_kills, "fight_s": out_fight, "kills_per_min_fighting": out_kills / (out_fight / 60.0) if out_fight > 0.0 else 0.0}
	var stress := mode == "stress"
	var win := get_window().size
	var hz := DisplayServer.screen_get_refresh_rate()
	if is_nan(hz) or hz <= 0.0:
		hz = -1.0
	info = {
		"godot": Engine.get_version_info().string, "renderer": RenderingServer.get_current_rendering_method(),
		"gpu": RenderingServer.get_video_adapter_name(), "cpu": OS.get_processor_name(), "resolution": "%dx%d" % [win.x, win.y],
		"display_server": DisplayServer.get_name(), "vsync_off": DisplayServer.window_get_vsync_mode() == DisplayServer.VSYNC_DISABLED,
		"screen_hz": hz, "max_fps": Engine.max_fps,
		"date": Time.get_datetime_string_from_system(), "wall_seconds": (Time.get_ticks_usec() - _started_us) / 1e6,
		"mode": mode, "falls": falls, "kills": world.crowd.kills, "deaths": deaths, "level": world.player.state.level, "fades": world.fades, "crossed": crossed, "routes": reached, "quick": quick,
		"window": ",".join(_win_sizes.keys()), "window_expected": _expect,
		"window_ok": _win_sizes.size() == 1 and _win_sizes.has(_expect), "tuned": tuned,
		"representative": flags.is_empty() and not stress and not quick, "flags": flags,
		"gpu_frames_matched": trace.gpu_tags_read, "gpu_frames_unmatched": trace.gpu_tags_lost, "trace_rows": trace.count(),
		"whiteout": world.player.state.whiteout.to_dict(), "whiteout_log": world.whiteout_log.duplicate(),
	}
	var lines: Array[String] = []
	lines.append("Rimeblood %s bench (%s), %s" % [_bench_name, ("the road out: " if not falls else "") + _title, info.date])
	lines.append("Mode: %s" % ("STRESS (a hero who cannot die drags every pack he passes: the worst-case pile, not the pass/fail run)" if stress
		else "realistic (a hero who can die, with a kit for each zone, fighting as he goes: the pass/fail run)"))
	lines.append("Godot %s | %s | GPU: %s | window %s | V-Sync %s | %s | screen %s | fps cap %s" % [info.godot, info.renderer, info.gpu, info.resolution,
		"off" if info.vsync_off else "ON", info.display_server, ("%.0f Hz" % hz) if hz > 0.0 else "refresh unknown", "none" if Engine.max_fps == 0 else str(Engine.max_fps)])
	lines.append("CPU: %s | %d kills, %d deaths, hero level %d | crossed %s: %s, edge fades: %d | routes %s | output %s" % [info.cpu,
		info.kills, deaths, info.level, _crossed_txt, "yes" if crossed else "NO", info.fades, str(reached), out_name])
	if not tuned.is_empty():
		lines.append("Tuning changed for this run: %s" % str(tuned))
	lines.append("Whiteout (M4d) at the end: %s, %s left; phases begun during the run: %s" % [info.whiteout.phase,
		WhiteoutClock.clock_text(float(info.whiteout.left)), str(info.whiteout_log)])
	lines.append("%-16s %6s %7s %7s %7s %7s %7s %6s %5s %6s %7s %s" % ["leg", "frames", "fps_avg", "p50_ms", "p95_ms",
		"p99_ms", "max_ms", ">16.6", ">33", "draws", "gpu_ms", "pass"])
	for r: Dictionary in results:
		lines.append("%-16s %6d %7.1f %7.2f %7.2f %7.2f %7.2f %6d %5d %6s %7s %s" % [r.leg, r.frames, r.fps_avg, r.ms_p50,
			r.ms_p95, r.ms_p99, r.ms_max, r.over_16_6, r.over_33, ("%.0f" % r.draws_avg) if r.has("draws_avg") else "",
			("%.2f" % r.gpu_ms_avg) if r.has("gpu_ms_avg") else "", "PASS" if r.pass else "FAIL"])
	var edge: Dictionary = results[_legs.size()]
	lines.append("Pass rule (GAME_PLAN §10): 95th-percentile frame under 16.6 ms and no frame over 33 ms. Whole run: %s. The edge (§11 M4: no pause crossing %s): %s" % [
		"PASS" if total.pass else "FAIL", _edge_txt, "PASS" if edge.pass and crossed and world.fades == 0 else "FAIL"])
	lines.append("Real window size (every recorded frame): %s, expected %s: %s" % [info.window, _expect,
		"VALID" if info.window_ok else "INVALID RUN, the numbers are not comparable"])
	lines.append_array(crowd_lines())
	if stress:
		lines.append("STRESS run: the pile is the point; it is not judged against §7 and it is not the pass/fail run.%s" % (
			"" if flags.is_empty() else " Against the plan it reads: " + "; ".join(flags)))
	elif quick:
		lines.append("Quick check (the legs cut short): not judged against §7.%s" % ("" if flags.is_empty() else " It would read: " + "; ".join(flags)))
	elif flags.is_empty():
		lines.append("Representative: each zone's awake crowd peaks within half to double §7's 30-45, and so does the outdoor kill rate against its 30 a minute.")
	else:
		lines.append("UNREPRESENTATIVE: " + "; ".join(flags))
	lines.append_array(diag_lines())
	json_path = "user://%s.json" % out_name
	txt_path = "user://%s.txt" % out_name
	csv_path = "user://%s.csv" % out_name
	lines.append("Per-frame trace (%d rows; GPU times matched to their frame on %d): %s" % [trace.count(), trace.gpu_tags_read, ProjectSettings.globalize_path(csv_path)])
	summary_text = "\n".join(lines)
	var f := FileAccess.open(json_path, FileAccess.WRITE)
	f.store_string(JSON.stringify({"info": info, "results": results, "legs": legs_info}, "  "))
	f.close()
	f = FileAccess.open(txt_path, FileAccess.WRITE)
	f.store_string(summary_text + "\n")
	f.close()
	trace.write_csv(csv_path)
	print(summary_text)
	print("M4A_BENCH_JSON " + ProjectSettings.globalize_path(json_path))
	print("M4A_BENCH_TXT " + ProjectSettings.globalize_path(txt_path))
	print("M4A_BENCH_CSV " + ProjectSettings.globalize_path(csv_path))
	finished.emit()
	if quit_when_done:
		world.queue_free()
		get_tree().quit()
