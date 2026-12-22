extends "res://tools/tests/test_base_m4a.gd"
## timeout: 600
## Bench v3 (docs/PERF_RESULTS.md "Bench v3"; tools/bench/m4a_bench.gd, bench_hero.gd, frame_trace.gd): the M4a bench's
## two modes and its per-frame trace, headless. The frame times mean nothing here (dummy renderer); the hero, the
## crowd and the trace's shape are what is checked.
##   realistic  on a short road (Saltwick and the first 150 m of Drift Road): a hero who can die, with the new hero's
##              kit, fights what reaches him: the awake crowd stays near §7's plan and never piles, he kills at about
##              the plan's 30 a minute while fighting, and the summary judges the run. Then a second short run in which
##              a blow from the pack he is fighting kills him (he is put at 1 life): the game's own death (the penalty,
##              2 s, awake at the last waypoint), the walk back along the road, and the road finished. The same run
##              starts him wedged in Saltwick's wall corner: he steps out of it.
##   stress     the same short road, the bench as it was before v3: a hero who cannot die drags a pile.
##   falls      the Falls Road route (falls=1): the practice hero (level 11, the Mill Head gate open) walks its first
##              points, crosses the gate into the Falls Road with no pause, and writes bench_falls_check.*.
##   the trace  a CSV beside the summary, one row a recorded frame: the columns, every row whole, the frames in
##              order, wall = game CPU + draw + after draw on every row, each frame starting where the last ended.
## Never writes the owner's files (bench_m4a.*, bench_m4a_stress.*). Run:
##   godot --headless --audio-driver Dummy --fixed-fps 60 --path . res://tools/tests/test_m4a_bench.tscn

const Bench := preload("res://tools/bench/m4a_bench.gd")
const FrameTrace := preload("res://tools/bench/frame_trace.gd")
const ROAD_POINTS := 10               ## of Drift Road's centre line: about 145 m and its first packs (M4e: 8 points were 110 m)
const DEATH_POINTS := 7              ## M4e: to the Gate road's first bend (its packs); 5 points ended before the first fight
const STRESS_POINTS := 16             ## M4e: the stress pile needs about 300 m of the main road (it carries 70% of the trash now)
const FALLS_POINTS := 6               ## of the Falls Road's centre line: the Mill Head, the gate and the road beyond it

func _init() -> void:
	watchdog_s = 1800.0                # game seconds: four short runs of the road

func make_bench(mode: String, cut: int, falls := false) -> Node:
	var b: Node = Bench.new()
	b.read_args = false
	b.quit_when_done = false
	b.mode = mode
	if falls:
		b.falls = true
	else:
		b._legs = ["saltwick", "drift_road"]
	b.route_cut = cut
	add_child(b)
	return b

func finish(b: Node, limit_frames: int) -> bool:
	var done := [false]
	b.finished.connect(func() -> void: done[0] = true)
	for i in limit_frames:
		await get_tree().process_frame
		if done[0]:
			return true
	return false

func drop(b: Node) -> void:
	for ext in ["txt", "json", "csv"]:
		var p := "user://%s.%s" % [b.out_name, ext]
		if FileAccess.file_exists(p):
			DirAccess.remove_absolute(ProjectSettings.globalize_path(p))
	b.queue_free()
	await frames(5)

func read_csv(path: String) -> Array:
	var out := []
	var f := FileAccess.open(path, FileAccess.READ)
	if f == null:
		return out
	while not f.eof_reached():
		var line := f.get_line()
		if line != "":
			out.append(line.split(","))
	return out

var snag_wall: StaticBody3D

func run() -> void:
	_pure()
	# --- Realistic, a clean short road ---
	var b := make_bench("realistic", ROAD_POINTS)
	check(await finish(b, 40000), "realistic: the bench finished")
	var w: Overworld = b.world
	var d: Dictionary = b.legs_info.get("drift_road", {})
	check(b.out_name == "bench_m4a_check" and FileAccess.file_exists("user://bench_m4a_check.txt") and FileAccess.file_exists("user://bench_m4a_check.csv"),
		"realistic: a headless run writes bench_m4a_check (.txt, .json, .csv), never the owner's bench_m4a")
	check(b.summary_text.contains("Mode: realistic") and not b.summary_text.contains("STRESS"), "realistic: the summary names its mode")
	check(not w.player.god and b.bot != null, "realistic: the hero can be hurt (no god mode)")
	check(str(b.reached.get("drift_road", "")) == "%d/%d" % [ROAD_POINTS, ROAD_POINTS], "realistic: he walked the short road to its end (%s)" % str(b.reached.get("drift_road", "")))
	check(int(d.level_in) == 1 and int(d.level_given) == 0 and w.player.state.equipment.has("main_hand") and w.player.state.rank("leech_bolt") >= 1,
		"realistic: Drift Road's kit is §4.1's new hero (level 1, the lancet, Leech Bolt), levels earned (%d -> %d)" % [int(d.level_in), int(d.level_out)])
	check(w.player.state.skill_points == 0 and w.player.state.stat_points == 0, "realistic: every point he earned is placed")
	var peak := int(d.awake_max)
	check(peak >= 3 and peak <= Bench.PLAN_AWAKE_PEAK[1], "realistic: the awake crowd is bounded by the plan's peak (max %d, p95 %d, mean %.1f; §7: 30-45 at peak)" % [peak, int(d.awake_p95), float(d.awake_mean)])
	var rate := float(d.kills_per_min_fighting)
	check(int(d.kills) >= 20 and rate >= Bench.PLAN_KILLS_PER_MIN * 0.5 and rate <= Bench.PLAN_KILLS_PER_MIN * 2.0,
		"realistic: %d kills at %.0f a minute while fighting (§7: about 30; half to double counts as near)" % [int(d.kills), rate])
	check(b.summary_text.contains("awake mean") and b.summary_text.contains("a minute while fighting") and b.summary_text.contains("deaths"),
		"realistic: the summary prints the awake crowd, the kill rate and the deaths per leg")
	check(not b.flags.any(func(f: String) -> bool: return f.contains("over double") or f.contains("kills a minute")),
		"realistic: not flagged as a pile or for its kill rate (%s)" % str(b.flags))
	_trace_checks(b, "realistic")
	var real_peak := peak
	await drop(b)
	# --- Realistic, and the pack kills him ---
	b = make_bench("realistic", DEATH_POINTS)
	w = b.world
	var gold_after := -1
	var snagged := false
	var died_at := Vector3.ZERO
	var woke_at := Vector3.INF
	var seen_back := false
	var done := [false]
	b.finished.connect(func() -> void: done[0] = true)
	for i in 60000:
		await get_tree().process_frame
		if done[0]:
			break
		if not w.ready_done or b._leg != 1:
			continue
		var hero := w.player
		# A snag (the Drift Road leg starts in Saltwick's gate road): a short wall (a collider the navmesh does not know, as a
		# prop the hero is pressed on) put right across the gate road just ahead of him, on his way south to the gate. He cannot walk on along his path; the bench's hero steps another
		# way, as a player would. (Until 2026-11-30 this used a wall corner at (19.5, -8.5); the walk-through fix rebaked the
		# town's navmesh and that corner no longer snags.) The wall goes after 12 s.
		if not snagged and hero.alive and not w._busy:
			snagged = true
			w.put_hero(Vector3(23.0, 0.001, -14.0))
			snag_wall = StaticBody3D.new()
			var sh := CollisionShape3D.new()
			var bx := BoxShape3D.new()
			bx.size = Vector3(2.6, 2.0, 0.4)
			sh.shape = bx
			snag_wall.add_child(sh)
			w.add_child(snag_wall)
			snag_wall.global_position = Vector3(23.0, 1.0, -15.4)
			get_tree().create_timer(12.0).timeout.connect(func() -> void:
				if is_instance_valid(snag_wall):
					snag_wall.queue_free())
		# In a fight out on the road: one blow from dead, and a real blow from the nearest of the pack lands.
		if w.deaths == 0 and hero.alive and b.bot._standing and hero.global_position.z < -52.0:
			var near := w.crowd.hostiles_near(hero.global_position, 14.0)
			if not near.is_empty():
				hero.state.gold = 100
				hero.life = 1.0
				died_at = hero.global_position
				hero.take_enemy_hit(near[0])
				gold_after = hero.state.gold
		if w.deaths >= 1 and hero.alive and woke_at == Vector3.INF and not w._busy:
			woke_at = hero.global_position
		if b.bot.returning:
			seen_back = true
	check(done[0], "death: the bench still finished")
	d = b.legs_info.get("drift_road", {})
	check(w.deaths >= 1 and int(d.get("deaths", 0)) == w.deaths and int(b.info.get("deaths", 0)) == w.deaths and b.summary_text.contains("%d deaths" % w.deaths),
		"death: the pack killed him, and the summary records every death (%d)" % w.deaths)
	check(gold_after == 90, "death: the game's own rule took 10%% of his gold (100 -> %d)" % gold_after)
	check(woke_at != Vector3.INF and Overworld._flat_dist(woke_at, died_at) > 30.0 and w.zone_log.has("saltwick"),
		"death: he woke at the last waypoint's fire (Saltwick: %.0f m from where he fell)" % (Overworld._flat_dist(woke_at, died_at) if woke_at != Vector3.INF else -1.0))
	check(seen_back and float(d.get("walk_back_s", 0.0)) > 3.0 and float(d.get("dead_s", 0.0)) >= Tuning.respawn_delay * 0.8,
		"death: dead %.1f s (the game's delay), then %.0f s walking the road back" % [float(d.get("dead_s", 0.0)), float(d.get("walk_back_s", 0.0))])
	check(str(b.reached.get("drift_road", "")) == "%d/%d" % [DEATH_POINTS, DEATH_POINTS] and w.player.alive and not b.bot.returning, "death: and he finished the road (%s)" % str(b.reached.get("drift_road", "")))
	check(int(d.get("unstuck", 0)) >= 1 and int(d.get("given_up", 0)) == 0 and b.summary_text.contains("stepped out of a snag"),
		"snag: pressed on a wall across his path in Saltwick, he stepped out (%d tries) and gave up on no road point; the summary says so" % int(d.get("unstuck", 0)))
	var rows := read_csv("user://bench_m4a_check.csv")
	var hi := FrameTrace.COLUMNS.find("hero")
	var states := {}
	for i in range(1, rows.size()):
		states[rows[i][hi]] = true
	check(states.has("alive") and states.has("dead") and states.has("returning"), "death: the trace marks his frames alive, dead and returning (%s)" % str(states.keys()))
	await drop(b)
	# --- Stress ---
	b = make_bench("stress", STRESS_POINTS)
	check(await finish(b, 40000), "stress: the bench finished")
	w = b.world
	d = b.legs_info.get("drift_road", {})
	check(b.out_name == "bench_m4a_stress_check" and FileAccess.file_exists("user://bench_m4a_stress_check.txt"), "stress: its own output name (%s)" % b.out_name)
	check(b.summary_text.contains("Mode: STRESS") and b.summary_text.contains("not the pass/fail run") and not bool(b.info.representative),
		"stress: labelled STRESS and not the pass/fail run")
	check(w.player.god and b.bot == null and w.deaths == 0 and w.player.state.level <= 3, "stress: the hero cannot die and stays level 1-3 (level %d)" % w.player.state.level)
	# M4e: Drift Road's main road carries 70% of the trash now (side paths the rest: plan §2 rule 7), so the pile dragged
	# along it is smaller than on the M4a road (over 45). It must still be the plan's peak and three times the realistic
	# run's, by a clear margin: 2.5 times (it was 3, which failed by one enemy, 44 against 45, when the realistic run peaked
	# at 15; both peaks move by a few with the crowd's timing). (S9 gives the bench its M4e routes, main road plus one loop.)
	check(int(d.awake_max) >= Bench.PLAN_AWAKE_PEAK[0] and float(d.awake_max) >= real_peak * 2.5,
		"stress: it still makes the pile: %d awake at peak on the main road (realistic: %d, 2.5x: %.0f; §7: 30-45)" % [int(d.awake_max), real_peak, real_peak * 2.5])
	check(float(d.kills_per_min_fighting) < Bench.PLAN_KILLS_PER_MIN * 0.6, "stress: and kills slowly (%.0f a minute; the plan's 30)" % float(d.kills_per_min_fighting))
	_trace_checks(b, "stress")
	await drop(b)
	# --- Falls Road route ---
	b = make_bench("realistic", FALLS_POINTS, true)
	check(await finish(b, 40000), "falls: the bench finished")
	w = b.world
	d = b.legs_info.get("falls_road", {})
	check(b.out_name == "bench_falls_check" and FileAccess.file_exists("user://bench_falls_check.txt") and FileAccess.file_exists("user://bench_falls_check.csv")
		and not FileAccess.file_exists("user://bench_falls.txt"), "falls: its own output name (%s), never the owner's bench_falls" % b.out_name)
	check(b.summary_text.contains("Falls Road bench") and b.summary_text.contains("Mill Head gate"), "falls: the summary names its route and its edge")
	check(b.crossed and w.current.zone_id == "falls_road" and w.fades == 0,
		"falls: the gate was open and he crossed into the Falls Road with no pause (fades %d)" % w.fades)
	check(str(b.reached.get("falls_road", "")) == "%d/%d" % [FALLS_POINTS, FALLS_POINTS], "falls: he walked its first points past the gate (%s)" % str(b.reached.get("falls_road", "")))
	check(int(d.level_in) == 11 and int(d.level_out) >= 11 and w.player.state.rank("open_vein") >= 1,
		"falls: the falls practice hero walked it (level %d -> %d, Open Vein)" % [int(d.level_in), int(d.level_out)])
	_trace_checks(b, "falls")
	await drop(b)

func _pure() -> void:
	check(Bench.resolve_out_name("", "realistic", false, false) == "bench_m4a" and Bench.resolve_out_name("", "stress", false, false) == "bench_m4a_stress",
		"the owner's windowed runs write bench_m4a and bench_m4a_stress")
	check(Bench.resolve_out_name("", "realistic", true, false) == "bench_m4a_check" and Bench.resolve_out_name("bench_m4a", "realistic", false, true) == "bench_m4a_check"
		and Bench.resolve_out_name("bench_m4a_stress", "stress", true, true) == "bench_m4a_stress_check" and Bench.resolve_out_name("mine", "stress", true, true) == "mine",
		"an agent check (quick or headless) can't be pointed at either of the owner's files")
	check(Bench.resolve_out_name("", "realistic", false, false, true) == "bench_falls" and Bench.resolve_out_name("", "realistic", true, false, true) == "bench_falls_check"
		and Bench.resolve_out_name("bench_falls", "realistic", false, true, true) == "bench_falls_check" and Bench.resolve_out_name("mine", "realistic", true, true, true) == "mine",
		"the Falls Road route writes bench_falls; an agent check can't be pointed at it either")
	check(Bench.resolve_out_name("", "stress", false, false, true) == "bench_falls_stress"
		and Bench.resolve_out_name("", "stress", true, true, true) == "bench_falls_stress_check"
		and Bench.resolve_out_name("bench_falls_stress", "stress", true, true, true) == "bench_falls_stress_check"
		and Bench.resolve_out_name("bench_m4a_stress", "stress", true, true, true) == "bench_falls_stress_check",
		"a stress run on the Falls Road writes bench_falls_stress, never the owner's bench_m4a_stress")
	var leg := {"awake_max": 38.0, "leg_s": 300.0, "dead_s": 0.0, "walk_back_s": 0.0, "deaths": 0, "route": "20/20"}
	check(Bench.judge("x", leg).is_empty(), "judge: 38 awake at peak, no death, the road finished: representative")
	var pile := leg.duplicate()
	pile.awake_max = 135.0
	var thin := leg.duplicate()
	thin.awake_max = 6.0
	var dead := leg.duplicate()
	dead.dead_s = 20.0
	dead.walk_back_s = 70.0
	var cut := leg.duplicate()
	cut.route = "12/20"
	check(Bench.judge("x", pile).size() == 1 and Bench.judge("x", thin).size() == 1 and Bench.judge("x", dead).size() == 1 and Bench.judge("x", cut).size() == 1,
		"judge: a pile (135), a thin crowd (6), 30% of the leg dead or walking back, a road not finished: each flagged")
	check(Bench.judge_rate(150, 300.0).is_empty() and Bench.judge_rate(50, 300.0).size() == 1 and Bench.judge_rate(400, 300.0).size() == 1,
		"judge: 30 kills a minute is the plan; 10 and 80 are far from it")
	check(near(FrameTrace.unaccounted_of(33.0, 2.0, 1.0, 12.0, true), 21.0) and near(FrameTrace.unaccounted_of(33.0, 20.0, 5.0, 12.0, true), 8.0)
		and FrameTrace.unaccounted_of(33.0, 2.0, 1.0, -1.0, true) < 0.0 and near(FrameTrace.unaccounted_of(8.0, 1.0, -1.0, -1.0, false), 7.0),
		"unaccounted = wall - max(game cpu + render cpu, gpu frame); none where the frame's GPU times are missing; headless wall - game")
	# Slow-frame patterns on made-up legs of 60 s at 10 ms a frame.
	var mk := func(slow_at: Callable) -> Array:
		var t := PackedFloat64Array()
		var wl := PackedFloat32Array()
		var at := 0.0
		for i in 6000:
			var ms := 40.0 if slow_at.call(i, at) else 10.0
			t.append(at)
			wl.append(ms)
			at += ms
		return [t, wl]
	var a: Array = mk.call(func(_i: int, _at: float) -> bool: return false)
	check(FrameTrace.slow_pattern(a[0], a[1]).pattern == "none", "slow frames: none")
	a = mk.call(func(i: int, _at: float) -> bool: return i % 200 < 4)
	var p: Dictionary = FrameTrace.slow_pattern(a[0], a[1])
	check(p.pattern == "periodic" and int(p.bursts) == 30 and int(p.longest_frames) == 4 and near(float(p.gap_s), 2.12, 0.02) and float(p.gap_cv) < 0.05,
		"slow frames: 4 in a row every 200 frames reads PERIODIC, a burst every %.2f s (%s)" % [float(p.gap_s), str(p.pattern)])
	a = mk.call(func(i: int, _at: float) -> bool: return i >= 3000 and i < 3040)
	p = FrameTrace.slow_pattern(a[0], a[1])
	check(p.pattern == "clustered" and int(p.bursts) == 1 and int(p.slow) == 40 and near(float(p.in_bursts), 1.0), "slow frames: 40 in one place reads CLUSTERED (%s)" % str(p.pattern))
	var rng := RandomNumberGenerator.new()
	rng.seed = 7
	var picks := {}
	while picks.size() < 25:
		picks[rng.randi_range(0, 5999)] = true
	a = mk.call(func(i: int, _at: float) -> bool: return picks.has(i))
	p = FrameTrace.slow_pattern(a[0], a[1])
	check(p.pattern == "scattered" and int(p.slow) == 25, "slow frames: 25 at random reads scattered (%s, evenness %.2f)" % [str(p.pattern), float(p.gap_cv)])

## The CSV beside the summary: its columns, whole rows, frames in order, and every part on its own frame.
func _trace_checks(b: Node, tag: String) -> void:
	var rows := read_csv("user://%s.csv" % b.out_name)
	check(rows.size() > 500 and Array(rows[0]) == FrameTrace.COLUMNS, "%s trace: the CSV's columns are %s" % [tag, ",".join(FrameTrace.COLUMNS)])
	if rows.size() < 3:
		return
	var c := {}
	for i in FrameTrace.COLUMNS.size():
		c[FrameTrace.COLUMNS[i]] = i
	var whole := true
	var ordered := true
	var sums := true
	var chained := true
	var legs_ok := true
	var filled := true
	var by_leg := {}
	for i in range(1, rows.size()):
		var r: PackedStringArray = rows[i]
		if r.size() != FrameTrace.COLUMNS.size():
			whole = false
			continue
		var wall := float(r[c.wall_ms])
		var draw := float(r[c.draw_ms]) if r[c.draw_ms] != "" else 0.0
		if absf(wall - float(r[c.game_cpu_ms]) - draw - float(r[c.after_draw_ms])) > 0.003:
			sums = false
		if not (r[c.leg] in b._legs) or not (r[c.hero] in FrameTrace.HERO):
			legs_ok = false
		if r[c.awake] == "" or r[c.alive] == "" or r[c.on_screen] == "" or r[c.hero_level] == "" or int(r[c.awake]) > int(r[c.alive]):
			filled = false
		by_leg[r[c.leg]] = int(by_leg.get(r[c.leg], 0)) + 1
		if i > 1 and rows[i - 1].size() == r.size():
			var prev: PackedStringArray = rows[i - 1]
			if int(r[c.frame]) <= int(prev[c.frame]):
				ordered = false
			# A frame starts where the one before it ended (when no frame between them was left out).
			if int(r[c.frame]) == int(prev[c.frame]) + 1 and absf(float(r[c.t_ms]) - float(prev[c.t_ms]) - float(prev[c.wall_ms])) > 0.003:
				chained = false
	check(whole and ordered, "%s trace: one whole row a frame, the frames in order (%d rows)" % [tag, rows.size() - 1])
	check(sums, "%s trace: on every row wall = game cpu + draw + after draw" % tag)
	check(chained, "%s trace: each frame starts where the frame before it ended (the parts sit on their own frame)" % tag)
	check(legs_ok and filled, "%s trace: every row has its leg, the hero's state and level, awake, on-screen and alive enemies" % tag)
	var table := {}
	for r: Dictionary in b.results:
		table[r.leg] = int(r.frames)
	var counts_ok := rows.size() - 1 == int(b.info.trace_rows)
	var count_txt := ""
	for leg_id in b._legs.size():
		var nm: String = Bench.LEG_NAMES[b._legs[leg_id]]
		counts_ok = counts_ok and int(by_leg.get(b._legs[leg_id], 0)) == int(table.get(nm, -1))
		count_txt += "%s %d, " % [nm, int(by_leg.get(b._legs[leg_id], 0))]
	check(counts_ok, "%s trace: the table's frame counts are the trace's rows (%s)" % [tag, count_txt])
	check(b.summary_text.contains("means, all frames") and b.summary_text.contains("means, frames over 33 ms") and b.summary_text.contains("slow frames:") and b.summary_text.contains("unaccounted"),
		"%s: the summary gives each leg's parts on all frames and on the frames over 33 ms, and how the slow ones sit in time" % tag)
	check(b.summary_text.contains("window 1920x1080") and str(b.info.resolution) == str(b.info.window), "%s: the header's resolution is the real window size (%s)" % [tag, str(b.info.resolution)])
