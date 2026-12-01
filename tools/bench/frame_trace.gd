extends Node
## The M4a bench's per-frame trace (bench v3, docs/PERF_RESULTS.md "Bench v3"). One row per recorded frame, every
## part measured on the frame it belongs to, written as a CSV beside the summary.
##
## A frame here is one turn of Godot's main loop: from its first callback (a physics tick if the frame has one, else
## the first node's _process) to the next frame's first callback. Inside it, in order:
##   game CPU     first callback -> the renderer starts drawing (physics ticks with the navigation and physics steps,
##                every node's _process, deferred calls)
##   draw         RenderingServer.frame_pre_draw -> frame_post_draw: culling, the viewport's render commands
##                ("render CPU", Godot's own measure, a part of it), the blit to the window and the present
##   after draw   frame_post_draw -> the next frame's first callback: the OS event pump, audio, any frame pacing sleep
## So wall = game CPU + draw + after draw, exactly.
##
## The GPU's times are read back by Godot two or three frames late. Each frame puts a GPU timestamp named with its own
## frame number in front of its draw ("bf<frame>", at frame_pre_draw); when a set of timestamps comes back, that name
## says which frame it is, and the row of that frame is filled in. Nothing is paired by guessing the delay.
##   gpu viewport   vp_begin -> vp_end on the GPU (the 3D and 2D render of the window's viewport)
##   gpu frame      bf -> vp_end: the same plus what Godot does before the viewport (skinning, particles)
##   gpu interval   bf of this frame -> bf of the next: the GPU-side length of the frame, so it also holds the blit, the
##                  present and any time the GPU sat waiting for the next frame's commands
##   render CPU     vp_begin -> vp_end on the CPU clock, from the same set
## A frame whose set comes back without its name (Godot flushed the GPU frame half way: it happens while a zone
## loads) keeps those four columns empty rather than borrow another frame's.
## unaccounted = wall - max(game CPU + render CPU, gpu frame). The CPU and the GPU work at the same time, so the
## measured part of a frame is the larger of the two; what is left is time nobody was measured working: the blit, the
## present, the compositor, a swapchain or pacing wait, the OS. Empty where the frame's GPU times are.
## Headless there is no draw and no GPU: those columns are empty and unaccounted (wall - game CPU) is the main loop's
## own sleep.

const SLOW_MS := 33.0
const BURST_GAP_MS := 250.0           ## slow frames closer than this (end to start) are one burst
const HERO := ["alive", "dead", "returning"]
const COLUMNS := ["frame", "t_ms", "leg", "edge", "wall_ms", "game_cpu_ms", "render_cpu_ms", "draw_ms", "after_draw_ms",
	"gpu_viewport_ms", "gpu_frame_ms", "gpu_interval_ms", "unaccounted_ms", "awake", "on_screen", "alive", "draw_calls", "hero", "hero_level"]
## The stored fields of a row (floats; -1 = not measured).
enum { F_FRAME, F_LEG, F_EDGE, F_WALL, F_GAME, F_RCPU, F_DRAW, F_AFTER, F_GVP, F_GFRAME, F_GINT, F_AWAKE, F_SEEN, F_ALIVE, F_DRAWS, F_HERO, F_LEVEL, STRIDE }

var legs: Array = []                  ## leg names; a row stores the index
var frame := 0                        ## the frame being run (the main loop's turns since the trace started)
var rows := PackedFloat32Array()      ## STRIDE floats a recorded frame
var t_ms := PackedFloat64Array()      ## each recorded frame's start, ms since the first recorded frame
var gpu_tags_read := 0                ## timestamp sets matched to a frame by name (0 headless)
var gpu_tags_lost := 0                ## sets that named a frame with no row (not recorded, or too old)

var _vp := RID()
var _rd: RenderingDevice
var _open := false                    ## the current frame's first callback has been seen
var _b := 0                           ## its time (usec)
var _p1 := 0                          ## the last node's _process
var _d0 := 0
var _d1 := 0
var _drew := false
var _note := []                       ## [leg index, edge, awake, on screen, alive, hero, level] if the bench records this frame
var _t0 := 0
var _row_of := {}                     ## frame -> row index, until its GPU times have come back
var _last_tag := -1
var _marks: Array[Node] = []
var _last_tag_t0 := -1

class _Mark extends Node:
	var trace: Node
	var last := false
	func _process(_d: float) -> void:
		if last:
			trace.call("_proc_last")
		else:
			trace.call("_proc_first")
	func _physics_process(_d: float) -> void:
		if not last:
			trace.call("_first_callback")

func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	_vp = get_viewport().get_viewport_rid()
	RenderingServer.viewport_set_measure_render_time(_vp, true)
	if DisplayServer.get_name() != "headless":
		_rd = RenderingServer.get_rendering_device()
	RenderingServer.frame_pre_draw.connect(_pre_draw)
	RenderingServer.frame_post_draw.connect(_post_draw)
	for last: bool in [false, true]:
		var m := _Mark.new()
		m.trace = self
		m.last = last
		m.name = "TraceLast" if last else "TraceFirst"
		m.process_priority = 1000000 if last else -1000000
		m.process_physics_priority = -1000000
		m.process_mode = Node.PROCESS_MODE_ALWAYS
		m.set_physics_process(not last)
		_marks.append(m)
		get_tree().root.add_child.call_deferred(m)

func _exit_tree() -> void:
	for m in _marks:
		if is_instance_valid(m):
			m.queue_free()
	_marks.clear()

## The bench calls this from its own _process on a frame it records.
func note(leg: int, edge: bool, awake: int, on_screen: int, alive: int, hero: int, level: int) -> void:
	_note = [leg, 1.0 if edge else 0.0, awake, on_screen, alive, hero, level]

func _first_callback() -> void:
	if _open:
		return
	var now := Time.get_ticks_usec()
	if _b > 0:
		_close(now)
	frame += 1
	_b = now
	_open = true
	_drew = false
	_note = []

func _proc_first() -> void:
	_first_callback()
	if _rd:
		_read_gpu()

func _proc_last() -> void:
	_p1 = Time.get_ticks_usec()
	_open = false

func _pre_draw() -> void:
	_d0 = Time.get_ticks_usec()
	# This frame's name on the GPU, as late as it can go: a flush before it (a zone's meshes going up during _process)
	# would end the GPU frame early and take the timestamp with it.
	if _rd:
		_rd.capture_timestamp("bf%d" % frame)

func _post_draw() -> void:
	_d1 = Time.get_ticks_usec()
	_drew = _d0 >= _p1 and _p1 >= _b

## The frame that just ended (at `now`, the next one's first callback): its row, if the bench recorded it.
func _close(now: int) -> void:
	if _note.is_empty() or _p1 < _b:
		return
	var draw_start := _d0 if _drew else _p1
	var draw_end := _d1 if _drew else _p1
	if t_ms.is_empty():
		_t0 = _b
	var at := rows.size()
	rows.resize(at + STRIDE)
	rows[at + F_FRAME] = frame
	rows[at + F_LEG] = _note[0]
	rows[at + F_EDGE] = _note[1]
	rows[at + F_WALL] = (now - _b) / 1000.0
	rows[at + F_GAME] = (draw_start - _b) / 1000.0
	rows[at + F_RCPU] = -1.0
	rows[at + F_DRAW] = (draw_end - draw_start) / 1000.0 if _drew else -1.0
	rows[at + F_AFTER] = (now - draw_end) / 1000.0
	rows[at + F_GVP] = -1.0
	rows[at + F_GFRAME] = -1.0
	rows[at + F_GINT] = -1.0
	rows[at + F_AWAKE] = _note[2]
	rows[at + F_SEEN] = _note[3]
	rows[at + F_ALIVE] = _note[4]
	# The draw-call counter is of the last frame drawn: read after this frame's draw, it is this frame's.
	rows[at + F_DRAWS] = Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME) if _drew else -1.0
	rows[at + F_HERO] = _note[5]
	rows[at + F_LEVEL] = _note[6]
	t_ms.append((_b - _t0) / 1000.0)
	if _rd:
		_row_of[frame] = at

## The GPU timestamps that have come back: which frame they are of is in the name of ours.
func _read_gpu() -> void:
	var tag := -1
	var t0 := -1
	var tb := -1
	var te := -1
	var cb := -1
	var ce := -1
	for i in _rd.get_captured_timestamps_count():
		var nm := _rd.get_captured_timestamp_name(i)
		if nm.begins_with("bf"):
			tag = int(nm.substr(2))
			t0 = _rd.get_captured_timestamp_gpu_time(i)
		elif nm.begins_with("vp_begin") and tb < 0:
			tb = _rd.get_captured_timestamp_gpu_time(i)
			cb = _rd.get_captured_timestamp_cpu_time(i)
		elif nm.begins_with("vp_end"):
			te = _rd.get_captured_timestamp_gpu_time(i)
			ce = _rd.get_captured_timestamp_cpu_time(i)
	if tag < 0 or tag == _last_tag:
		return
	# The frame before: its GPU-side length ends where this one starts.
	if tag == _last_tag + 1 and _last_tag_t0 >= 0 and t0 > _last_tag_t0 and _row_of.has(_last_tag):
		rows[int(_row_of[_last_tag]) + F_GINT] = (t0 - _last_tag_t0) / 1e6
	_row_of.erase(_last_tag)
	_last_tag = tag
	_last_tag_t0 = t0
	if not _row_of.has(tag):
		gpu_tags_lost += 1
		return
	gpu_tags_read += 1
	var at: int = _row_of[tag]
	if tb >= 0 and te > tb:
		rows[at + F_GVP] = (te - tb) / 1e6
		rows[at + F_RCPU] = (ce - cb) / 1000.0
	if te > t0:
		rows[at + F_GFRAME] = (te - t0) / 1e6
	for k: int in _row_of.keys():
		if k < tag - 8:
			_row_of.erase(k)

func count() -> int:
	return t_ms.size()

func field(i: int, f: int) -> float:
	return rows[i * STRIDE + f]

## wall - max(game CPU + render CPU, gpu frame). With a renderer (`drawn`) a frame whose GPU times did not come back
## has none (-1); without one it is wall - game CPU.
static func unaccounted_of(wall: float, game: float, rcpu: float, gframe: float, drawn: bool) -> float:
	if drawn and gframe < 0.0:
		return -1.0
	return maxf(0.0, wall - maxf(game + maxf(rcpu, 0.0), maxf(gframe, 0.0)))

func unaccounted(i: int) -> float:
	return unaccounted_of(field(i, F_WALL), field(i, F_GAME), field(i, F_RCPU), field(i, F_GFRAME), field(i, F_DRAW) >= 0.0)

## Each recorded frame's wall time for one leg (or every frame near the bridge: edge = true).
func wall_of(leg: int, edge := false) -> PackedFloat32Array:
	var out := PackedFloat32Array()
	for i in count():
		if (edge and field(i, F_EDGE) > 0.0) or (not edge and int(field(i, F_LEG)) == leg):
			out.append(field(i, F_WALL))
	return out

func write_csv(path: String) -> void:
	var f := FileAccess.open(path, FileAccess.WRITE)
	f.store_line(",".join(COLUMNS))
	var opt := func(v: float) -> String: return "" if v < 0.0 else "%.3f" % v
	for i in count():
		var at := i * STRIDE
		f.store_line(",".join([str(int(rows[at + F_FRAME])), "%.3f" % t_ms[i], str(legs[int(rows[at + F_LEG])]), str(int(rows[at + F_EDGE])),
			"%.3f" % rows[at + F_WALL], "%.3f" % rows[at + F_GAME], opt.call(rows[at + F_RCPU]), opt.call(rows[at + F_DRAW]),
			"%.3f" % rows[at + F_AFTER], opt.call(rows[at + F_GVP]), opt.call(rows[at + F_GFRAME]), opt.call(rows[at + F_GINT]),
			opt.call(unaccounted(i)), str(int(rows[at + F_AWAKE])), str(int(rows[at + F_SEEN])), str(int(rows[at + F_ALIVE])),
			"" if rows[at + F_DRAWS] < 0.0 else str(int(rows[at + F_DRAWS])), HERO[int(rows[at + F_HERO])], str(int(rows[at + F_LEVEL]))]))
	f.close()

## Means of every part over one leg's frames, all of them and the ones over 33 ms. A part that was not measured on a
## frame (GPU times headless, or the last frames of a run) is left out of its own mean; "n" says how many had it.
func parts(leg: int) -> Dictionary:
	var keys := ["wall", "game_cpu", "render_cpu", "draw", "after_draw", "gpu_viewport", "gpu_frame", "gpu_interval", "unaccounted", "awake", "on_screen"]
	var fields := [F_WALL, F_GAME, F_RCPU, F_DRAW, F_AFTER, F_GVP, F_GFRAME, F_GINT, -1, F_AWAKE, F_SEEN]
	var out := {}
	for which: String in ["all", "slow"]:
		var sum := {}
		var n := {}
		for k: String in keys:
			sum[k] = 0.0
			n[k] = 0
		var frames := 0
		for i in count():
			if int(field(i, F_LEG)) != leg or (which == "slow" and field(i, F_WALL) <= SLOW_MS):
				continue
			frames += 1
			for j in keys.size():
				var v := unaccounted(i) if fields[j] < 0 else field(i, fields[j])
				if v >= 0.0:
					sum[keys[j]] += v
					n[keys[j]] += 1
		var m := {"frames": frames}
		for k: String in keys:
			m[k] = float(sum[k]) / int(n[k]) if int(n[k]) > 0 else -1.0
		m["gpu_n"] = n["gpu_frame"]
		out[which] = m
	return out

## p50 / p95 / max of one field over a leg's frames that have it.
func spread(leg: int, f: int) -> Array:
	var a := PackedFloat32Array()
	for i in count():
		if int(field(i, F_LEG)) == leg and field(i, f) >= 0.0:
			a.append(field(i, f))
	if a.is_empty():
		return [-1.0, -1.0, -1.0]
	a.sort()
	return [a[clampi(int(ceil(a.size() * 0.5)) - 1, 0, a.size() - 1)], a[clampi(int(ceil(a.size() * 0.95)) - 1, 0, a.size() - 1)], a[a.size() - 1]]

func leg_times(leg: int) -> Array:
	var t := PackedFloat64Array()
	var w := PackedFloat32Array()
	for i in count():
		if int(field(i, F_LEG)) == leg:
			t.append(t_ms[i])
			w.append(field(i, F_WALL))
	return [t, w]

## How one leg's slow frames sit in time, from each frame's start (`t`, ms) and length (`wall`, ms). Slow frames less
## than BURST_GAP_MS apart are one burst. Returns: slow (frames over the limit), bursts, longest_frames and longest_ms
## (the longest burst), in_bursts (the share of slow frames in bursts of 3 or more), gap_s (the median time between
## the starts of bursts) and gap_cv (how even those gaps are: 0 = a metronome), half_s (the shortest stretch holding half
## of the slow frames) of span_s (the leg), slow_p50 (a typical slow frame), pattern and a line of text.
##   pattern "none"      no slow frame
##           "isolated"  one or two
##           "periodic"  5 or more bursts at even gaps (gap_cv <= 0.25): something on a timer
##           "clustered" half of them or more in bursts of 3+, or half of them inside a tenth of the leg: one event
##           "scattered" spread over the leg with no rhythm: load, here and there
static func slow_pattern(t: PackedFloat64Array, wall: PackedFloat32Array, limit := SLOW_MS) -> Dictionary:
	var starts: Array = []              # each burst: [start ms, end ms, frames]
	var slow_t := PackedFloat64Array()
	var slow_w := PackedFloat32Array()
	for i in t.size():
		if wall[i] <= limit:
			continue
		slow_t.append(t[i])
		slow_w.append(wall[i])
		if not starts.is_empty() and t[i] - float(starts[-1][1]) < BURST_GAP_MS:
			starts[-1][1] = t[i] + wall[i]
			starts[-1][2] += 1
		else:
			starts.append([t[i], t[i] + wall[i], 1])
	var n := slow_t.size()
	var span := ((t[t.size() - 1] + wall[wall.size() - 1] - t[0]) / 1000.0) if t.size() > 0 else 0.0
	var out := {"slow": n, "bursts": starts.size(), "longest_frames": 0, "longest_ms": 0.0, "in_bursts": 0.0, "gap_s": -1.0,
		"gap_cv": -1.0, "half_s": -1.0, "span_s": span, "slow_p50": 0.0, "pattern": "none", "text": "no frame over %d ms" % int(limit)}
	if n == 0:
		return out
	var grouped := 0
	for b: Array in starts:
		if int(b[2]) > int(out.longest_frames):
			out.longest_frames = int(b[2])
			out.longest_ms = float(b[1]) - float(b[0])
		if int(b[2]) >= 3:
			grouped += int(b[2])
	out.in_bursts = float(grouped) / n
	var sw := slow_w.duplicate()
	sw.sort()
	out.slow_p50 = sw[(n - 1) / 2]
	if starts.size() >= 2:
		var gaps := PackedFloat64Array()
		for i in range(1, starts.size()):
			gaps.append((float(starts[i][0]) - float(starts[i - 1][0])) / 1000.0)
		var mean := 0.0
		for g in gaps:
			mean += g
		mean /= gaps.size()
		var dev := 0.0
		for g in gaps:
			dev += (g - mean) * (g - mean)
		out.gap_cv = sqrt(dev / gaps.size()) / mean if mean > 0.0 else -1.0
		gaps.sort()
		out.gap_s = gaps[(gaps.size() - 1) / 2]
	var need := int(ceil(n * 0.5))
	var best := INF
	for i in range(0, n - need + 1):
		best = minf(best, slow_t[i + need - 1] + slow_w[i + need - 1] - slow_t[i])
	out.half_s = best / 1000.0
	if n <= 2:
		out.pattern = "isolated"
	elif starts.size() >= 5 and float(out.gap_cv) >= 0.0 and float(out.gap_cv) <= 0.25:
		out.pattern = "periodic"
	elif float(out.in_bursts) >= 0.5 or (span > 0.0 and float(out.half_s) <= span * 0.1):
		out.pattern = "clustered"
	else:
		out.pattern = "scattered"
	if out.pattern == "isolated":
		out.text = "isolated: %d over %d ms (%.1f ms%s)" % [n, int(limit), float(slow_w[0]),
			(" and %.1f ms, %.1f s apart" % [float(slow_w[1]), (slow_t[1] - slow_t[0]) / 1000.0]) if n == 2 else ""]
		return out
	var words := {"periodic": "PERIODIC, a burst about every %.2f s" % float(out.gap_s), "clustered": "CLUSTERED", "scattered": "scattered"}
	var gaps_text := "n/a (one burst)"
	if starts.size() >= 4:
		gaps_text = "median %.2f s, evenness %.2f (0 = a metronome)" % [float(out.gap_s), float(out.gap_cv)]
	elif starts.size() >= 2:
		gaps_text = "median %.2f s" % float(out.gap_s)
	out.text = "%s: %d over %d ms in %d burst(s) (longest %d frames, %.0f ms; %d%% in bursts of 3+); between bursts %s; half of them inside %.1f s of the leg's %.0f s; a typical one %.1f ms" % [
		words[out.pattern], n, int(limit), starts.size(), int(out.longest_frames), float(out.longest_ms), int(round(float(out.in_bursts) * 100.0)),
		gaps_text, float(out.half_s), span, float(out.slow_p50)]
	return out
