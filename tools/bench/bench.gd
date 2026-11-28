extends Node
## M0 CPU bench (not a test). Loads the arena, spawns N enemies that chase the player on the navmesh with
## avoidance, walks the player in a slow circle and fires the area burst on every cooldown (killed enemies
## respawn at the ring, so N stays constant). Then measures frames and prints a table.
## Headless, silent, one physics tick per frame:
##   godot --headless --audio-driver Dummy --fixed-fps 60 --path . res://tools/bench/bench.tscn -- count=150 preset=c
## User args after "--" (all optional): count=150 preset=a|a_tree|b|c|c_only|off frames=600 warmup=480
##   enemy=skeleton_minion|zombie_light merge=1|0 hp=160 vat_distance=12
## Bench enemies take 4 bursts (hp=160) so a dense mob forms round the player, as in a real pack fight.
## Every count and preset in one go, with a combined table: tools/bench/run_cpu_bench.sh
## Columns (ms of main-thread CPU per frame, from the bench's own clocks; Godot's Performance TIME_* monitors
## are once-a-second maxima, not per-frame values, so they are not used):
##   frame      whole frame, wall clock between frame starts (headless: no rendering work)
##   process    every node's _process and internal process (bench brackets the pass itself)
##   physics    the physics iteration (every _physics_process: AI, path following, move_and_slide; then the
##              Jolt step) minus the navigation parts below
##   navigation path queries (timed in Enemy.ai_tick) + the navigation server step (end of the scene's
##              physics pass to the last avoidance callback; Godot runs that step right after the pass)
##   other      frame - process - physics - navigation: skeleton pose updates Godot defers to the end of the
##              frame, message queue, engine sync
##   animation  part of process: advancing every enemy's AnimationPlayer/AnimationTree (the deferred
##              skeleton updates are in "other": compare with preset "off")

signal finished

const BUDGET_MS := 16.6
const CPU_SHARE_MS := 6.0   ## suggested share of the frame for the crowd on the main thread (see docs/M0_RESULTS.md)

var count := 150
var preset := "a"
var frames := 600
var warmup := 480
var enemy := "skeleton_minion"
var merge := true
var hp := 160.0
var vat_distance := -1.0      ## < 0: keep Tuning.vat_distance
var read_args := true        ## false when a test embeds the bench and sets the fields itself
var quit_when_done := true
var table_text := ""
var result := {}

var arena: Arena
var _measuring := false
var _done := false
var _frame := 0
var _last_frame_us := 0
var _proc_start := 0
var _phys_start := 0
var _proc_ms := 0.0
var _phys_tail_us := 0
var _samples := {}          # column -> PackedFloat32Array
var _counts := {"skinned": 0.0, "vat": 0.0, "vat_drawn": 0.0, "queries": 0.0}
var _kills0 := 0
var _casts0 := 0
var _t := 0.0

const COLUMNS := ["frame", "process", "physics", "navigation", "other", "animation", "ai", "move", "vat"]

## Runs first and last in each pass, so the bench can time the whole process and physics passes.
class Edge extends Node:
	var bench: Node
	var first := true
	func _process(_d: float) -> void:
		bench._edge_process(first)
	func _physics_process(_d: float) -> void:
		bench._edge_physics(first)

func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	for action in InputMap.get_actions():   # a controller plugged into this PC must not steer the bench
		for e in InputMap.action_get_events(action):
			if e is InputEventJoypadButton or e is InputEventJoypadMotion:
				InputMap.action_erase_event(action, e)
	if read_args:
		_parse_args(OS.get_cmdline_user_args())
	# Headless windows are 64x64; the camera's view (and so what counts as off-screen for LOD and the far
	# tier) must match the game's 16:9 screen.
	get_window().size = Vector2i(1920, 1080)
	for c in COLUMNS:
		_samples[c] = PackedFloat32Array()
	var head := Edge.new()
	head.bench = self
	head.first = true
	head.process_priority = -1000000
	head.process_physics_priority = -1000000
	add_child(head)
	var tail := Edge.new()
	tail.bench = self
	tail.first = false
	tail.process_priority = 1000000
	tail.process_physics_priority = 1000000
	add_child(tail)
	Tuning.enemy_health = hp
	if vat_distance >= 0.0:
		Tuning.vat_distance = vat_distance
	arena = load("res://scenes/main/arena.tscn").instantiate()
	arena.auto_spawn = false
	add_child(arena)
	await arena.navigation_ready()
	var crowd := arena.crowd
	crowd.def = load("res://data/enemies/%s.tres" % enemy)
	crowd.merge_meshes = merge
	crowd.respawn = true
	crowd.spawn_ring = Vector2(16.0, 32.0)
	crowd.set_preset(preset)
	crowd.spawn(count)
	_kills0 = crowd.kills
	_measuring = true

func _parse_args(args: PackedStringArray) -> void:
	for a in args:
		var kv := a.split("=", true, 1)
		if kv.size() != 2:
			continue
		match kv[0]:
			"count": count = int(kv[1])
			"preset": preset = kv[1]
			"frames": frames = int(kv[1])
			"warmup": warmup = int(kv[1])
			"enemy": enemy = kv[1]
			"merge": merge = kv[1] != "0"
			"hp": hp = float(kv[1])
			"vat_distance": vat_distance = float(kv[1])

func _edge_physics(first: bool) -> void:
	if first:
		_phys_start = Time.get_ticks_usec()
		_drive_player(1.0 / Engine.physics_ticks_per_second)
	else:
		_phys_tail_us = Time.get_ticks_usec()

func _edge_process(first: bool) -> void:
	var now := Time.get_ticks_usec()
	if not first:
		_proc_ms = (now - _proc_start) / 1000.0
		return
	# Start of a new frame: record the frame that just ended.
	if _measuring and not _done:
		_frame += 1
		if _frame > warmup and _last_frame_us > 0:
			_record((now - _last_frame_us) / 1000.0, now)
		if _frame >= warmup + frames:
			_finish()
	_last_frame_us = now
	_proc_start = now

func _drive_player(dt: float) -> void:
	if not _measuring or not arena:
		return
	_t += dt
	arena.player.scripted_stick = Vector2(cos(_t * 0.5), sin(_t * 0.5)) * 0.4
	arena.player.skill_requested = true

func _record(frame_ms: float, now: int) -> void:
	var crowd := arena.crowd
	# This frame's physics iteration ran from _phys_start to just before now (one tick per frame with
	# --fixed-fps 60); the navigation server step starts at _phys_tail_us.
	var phys_iter_ms := (now - _phys_start) / 1000.0 if _phys_start > _last_frame_us else 0.0
	var nav_server_ms := 0.0
	if crowd.last_avoidance_cb_us > _phys_tail_us and _phys_tail_us > _last_frame_us:
		nav_server_ms = (crowd.last_avoidance_cb_us - _phys_tail_us) / 1000.0
	var nav_ms := crowd.nav_query_us / 1000.0 + nav_server_ms
	var phys_ms := maxf(0.0, phys_iter_ms - nav_ms)
	_samples.frame.append(frame_ms)
	_samples.process.append(_proc_ms)
	_samples.physics.append(phys_ms)
	_samples.navigation.append(nav_ms)
	_samples.other.append(maxf(0.0, frame_ms - _proc_ms - phys_ms - nav_ms))
	_samples.animation.append(crowd.anim_us / 1000.0)
	_samples.ai.append(crowd.ai_us / 1000.0)
	_samples.move.append(crowd.move_us / 1000.0)
	_samples.vat.append(crowd.vat_us / 1000.0)
	_counts.skinned += crowd.skinned_count
	_counts.vat += crowd.vat_count
	_counts.vat_drawn += crowd.vat_drawn
	_counts.queries += crowd.nav_queries

static func stats(a: PackedFloat32Array) -> Dictionary:
	if a.is_empty():
		return {"avg": 0.0, "p95": 0.0, "max": 0.0}
	var s := a.duplicate()
	s.sort()
	var total := 0.0
	for v in s:
		total += v
	return {"avg": total / s.size(), "p95": s[mini(s.size() - 1, int(ceil(s.size() * 0.95)) - 1)], "max": s[s.size() - 1]}

func _finish() -> void:
	_done = true
	var crowd := arena.crowd
	var n := float(_samples.frame.size())
	var cols := {}
	for c in COLUMNS:
		cols[c] = stats(_samples[c])
	result = {
		"count": count, "preset": preset, "enemy": enemy, "merge": merge, "frames": int(n),
		"desc": crowd.describe(), "ms": cols,
		"skinned_avg": _counts.skinned / n, "vat_avg": _counts.vat / n, "vat_drawn_avg": _counts.vat_drawn / n, "queries_per_frame": _counts.queries / n,
		"kills": crowd.kills - _kills0, "hp": hp, "vat_distance": Tuning.vat_distance, "godot": Engine.get_version_info().string,
		"physics_engine": ProjectSettings.get_setting("physics/3d/physics_engine"),
	}
	var lines: Array[String] = []
	lines.append("Rimeblood M0 CPU bench: %d x %s, preset %s, %d frames after %d warm-up (Godot %s, %s physics)" % [
		count, enemy, crowd.describe(), int(n), warmup, result.godot, result.physics_engine])
	lines.append("%-24s %7s %7s %7s" % ["ms per frame", "avg", "p95", "max"])
	var labels := {"frame": "frame (main thread)", "process": "process", "physics": "physics",
		"navigation": "navigation", "other": "other", "animation": "  of process: animation", "ai": "  ai decisions", "move": "  movement", "vat": "  VAT buffer"}
	for c in COLUMNS:
		var st: Dictionary = cols[c]
		lines.append("%-24s %7.2f %7.2f %7.2f" % [labels[c], st.avg, st.p95, st.max])
	lines.append("avg skinned %.0f, VAT %.0f (%.0f on screen); path queries %.1f per frame; %d kills" % [
		result.skinned_avg, result.vat_avg, result.vat_drawn_avg, result.queries_per_frame, result.kills])
	var f: Dictionary = cols.frame
	var verdict := "within" if f.p95 <= CPU_SHARE_MS else ("over the %.0f ms crowd share but within" % CPU_SHARE_MS if f.p95 <= BUDGET_MS else "OVER")
	lines.append("budget: p95 frame %.2f ms is %s the 16.6 ms frame (60 fps)" % [f.p95, verdict])
	table_text = "\n".join(lines)
	print(table_text)
	print("BENCH_JSON " + JSON.stringify(result))
	finished.emit()
	if quit_when_done:
		get_tree().quit()
