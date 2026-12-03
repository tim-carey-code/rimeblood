class_name FpsLayer
extends CanvasLayer
## Options > Video > Show frame rate (owner 2026-12-03): a small counter at the top right, just left of the corner map,
## over the game and every menu (layer 30: above the menu at 20). It reads "144 fps  6.9 ms  1% low 112": frames in
## the last second, their mean time, and the 1% low (the frame rate of the slowest 1% of frames over the last few
## seconds, where stutter shows). Frame times are wall-clock (hit-stop slows Engine.time_scale, not the screen). It
## grows with Options > Interface > HUD size. Off by default; hidden, it does no work. Made by the Settings autoload.

const LAYER := 30
const WINDOW := 5.0                     ## seconds of frames the 1% low looks over
const MAX_SAMPLES := 4096               ## a cap on the frames kept (5 s at 800 fps)
const REFRESH := 0.5                    ## seconds between text updates
const MAP_GAP := 312.0                  ## its right edge sits this far from the screen's (the corner map is 280 + 20)
const TOP := 20.0
const FONT_SIZE := 17

var label: Label
var hud_scale := 1.0
var samples := PackedFloat32Array()     ## frame times in ms, oldest first (from _head on)
var _head := 0
var _total := 0.0                       ## the sum of the kept frames
var _last_us := 0
var _refresh_t := 0.0

func _ready() -> void:
	layer = LAYER
	process_mode = Node.PROCESS_MODE_ALWAYS
	label = Label.new()
	label.name = "Fps"
	label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	label.add_theme_font_size_override("font_size", FONT_SIZE)
	label.add_theme_color_override("font_color", Color(0.86, 0.88, 0.92))
	label.add_theme_color_override("font_outline_color", Color.BLACK)
	label.add_theme_constant_override("outline_size", 4)
	var sb := StyleBoxFlat.new()
	sb.bg_color = Color(0.03, 0.04, 0.06, 0.6)
	sb.set_corner_radius_all(4)
	sb.content_margin_left = 8.0
	sb.content_margin_right = 8.0
	sb.content_margin_top = 2.0
	sb.content_margin_bottom = 2.0
	label.add_theme_stylebox_override("normal", sb)
	add_child(label)
	get_viewport().size_changed.connect(_place)
	set_shown(visible)

## Shows or hides the counter; shown, it starts counting afresh.
func set_shown(on: bool) -> void:
	visible = on
	set_process(on)
	samples.clear()
	_head = 0
	_total = 0.0
	_last_us = 0
	_refresh_t = 0.0
	if label:
		label.text = GameData.text("fps_overlay_wait") if on else ""
		_place()

func set_hud_scale(s: float) -> void:
	hud_scale = clampf(s, 0.5, 2.0)
	_place()

func _process(_delta: float) -> void:
	var now := Time.get_ticks_usec()
	if _last_us > 0:
		var ms := (now - _last_us) / 1000.0
		add_sample(ms)
		_refresh_t -= ms / 1000.0
	_last_us = now
	if _refresh_t <= 0.0:
		_refresh_t = REFRESH
		refresh()

## Adds one frame and drops the oldest past WINDOW seconds (or MAX_SAMPLES frames): a running total and a head index,
## so a frame costs no copy (the array is compacted now and then).
func add_sample(ms: float) -> void:
	samples.append(ms)
	_total += ms
	while samples.size() - _head > 1 and (_total - samples[_head] >= WINDOW * 1000.0 or samples.size() - _head > MAX_SAMPLES):
		_total -= samples[_head]
		_head += 1
	if _head >= 1024:
		samples = samples.slice(_head)
		_head = 0

## The kept frame times in ms, oldest first.
func frame_times() -> PackedFloat32Array:
	return samples.slice(_head)

## Puts the latest numbers in the label.
func refresh() -> void:
	var s := stats(frame_times())
	if s.frames == 0:
		return
	label.text = GameData.text("fps_overlay") % [int(round(s.fps)), s.ms, int(round(s.low1))]
	_place()

## The numbers from frame times in ms (oldest first): `fps` and `ms` over the last second, `low1` the frame rate of
## the slowest 1% of all the frames given (at least one frame), `frames` how many frames the last second held.
static func stats(frame_ms: PackedFloat32Array) -> Dictionary:
	var out := {"fps": 0.0, "ms": 0.0, "low1": 0.0, "frames": 0}
	if frame_ms.is_empty():
		return out
	var sum := 0.0
	var n := 0
	for i in range(frame_ms.size() - 1, -1, -1):
		if sum >= 1000.0:
			break
		sum += frame_ms[i]
		n += 1
	out.frames = n
	out.ms = sum / n
	out.fps = 1000.0 * n / sum if sum > 0.0 else 0.0
	var sorted := frame_ms.duplicate()
	sorted.sort()
	var worst := maxi(1, int(ceil(sorted.size() * 0.01)))
	var wsum := 0.0
	for i in range(sorted.size() - worst, sorted.size()):
		wsum += sorted[i]
	out.low1 = 1000.0 * worst / wsum if wsum > 0.0 else 0.0
	return out

## The screen y just below the counter (0 when hidden): the F3 overlay starts there so the two never overlap.
func bottom() -> float:
	if not visible or label == null:
		return 0.0
	return label.position.y + label.size.y * hud_scale

## Right edge just left of the corner map, at the HUD's size.
func _place() -> void:
	if label == null or not is_inside_tree():
		return
	label.scale = Vector2(hud_scale, hud_scale)
	label.reset_size()
	var vis := get_viewport().get_visible_rect().size
	label.position = Vector2(vis.x - MAP_GAP - label.size.x * hud_scale, TOP)
