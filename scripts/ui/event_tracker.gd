class_name EventTracker
extends CanvasLayer
## World events (owner-approved plan, 2026-12-03; Diablo IV's event panel as the model): the event's box top right, in
## the quest tracker's place (the quest tracker steps aside while it shows), and the banners.
## - Near an event that can start: its name, what it is, and how to begin (the button for the device in hand).
## - While it runs: the main objective with its count, one bar (thaw, time held, the leader's life), a timer, the
##   bonus (ticked or crossed out once decided) and a red warning when something needs the hero now; it pulses when a
##   line changes.
## - For a few seconds after: complete (with the bonus) or failed, with the reason.
## Banners (top centre): the event's name and goal at the start, and complete / failed at the end.
## Everything comes from ZoneEvents.objectives() and ZoneEvents.banner, so a new template needs no HUD code.

const BOX := Rect2(-440, 372, 420, 92)     ## the quest tracker's box (anchored top right, under the corner map)
const TEXT_WIDTH := BOX.size.x - 28.0
const BANNER_Y := 150.0
const PULSE_S := 0.6

var world: Overworld
var shown: Dictionary = {}                 ## what the box shows now, its strings filled (tests)
var banner_shown: Dictionary = {}          ## the banner on screen now (tests)
var _root: Control
var _banner: Control
var _key := ""
var _pulse := 0.0

func _ready() -> void:
	layer = 6
	_root = Control.new()
	_root.set_anchors_preset(Control.PRESET_TOP_RIGHT)
	_root.position = BOX.position
	_root.size = BOX.size
	_root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_root.draw.connect(_draw_box)
	add_child(_root)
	_banner = Control.new()
	_banner.set_anchors_preset(Control.PRESET_CENTER_TOP)
	_banner.position = Vector2(-600, BANNER_Y)
	_banner.size = Vector2(1200, 120)
	_banner.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_banner.draw.connect(_draw_banner)
	add_child(_banner)

## True while the box is showing (the quest tracker hides then).
func showing() -> bool:
	return not shown.is_empty() and _root.visible

func _process(delta: float) -> void:
	if world == null or world.events == null or world.player == null:
		return
	var o: Dictionary = {}
	if world.current != null:
		o = world.events.objectives(world.current.zone_id)
	var pad := world.player.device == Player.Device.PAD
	o = _filled(o, pad)
	var key := str(o)
	_pulse = maxf(0.0, _pulse - delta)
	if key != _key:
		if not shown.is_empty() and not o.is_empty() and str(o.get("lines", [])) != str(shown.get("lines", [])):
			_pulse = PULSE_S
		_key = key
		shown = o
	_root.visible = not shown.is_empty() and not (world.menu and world.menu.is_open())
	if _root.visible:
		_root.queue_redraw()
	var b: Dictionary = world.events.banner
	var on := not b.is_empty() and world.events.clock - float(b.t) < ZoneEvents.BANNER_S
	banner_shown = b if on else {}
	_banner.visible = on and not (world.menu and world.menu.is_open())
	if _banner.visible:
		_banner.queue_redraw()

func _filled(o: Dictionary, pad: bool) -> Dictionary:
	if o.is_empty():
		return o
	var out := o.duplicate(true)
	var lines: Array = []
	for l: String in o.lines:
		lines.append(Prompt.fill(l, pad))
	out.lines = lines
	return out

func _line_height(line: String, size: int) -> float:
	return maxf(26.0, UiSkin.font().get_multiline_string_size(line, HORIZONTAL_ALIGNMENT_LEFT, TEXT_WIDTH, size).y + 4.0)

func _box_height() -> float:
	var h := 50.0
	for i in shown.lines.size():
		h += _line_height(shown.lines[i], UiSkin.fs(16 if i == 0 else 14))
	if float(shown.bar) >= 0.0:
		h += 16.0
	if not (shown.bonus as Dictionary).is_empty():
		h += 26.0
	if str(shown.warn) != "":
		h += _line_height(shown.warn, UiSkin.fs(15))
	return h + 8.0

func _draw_box() -> void:
	if shown.is_empty():
		return
	var state := str(shown.state)
	var r := Rect2(Vector2.ZERO, Vector2(BOX.size.x, _box_height()))
	var rim := UiSkin.FOCUS
	match state:
		"done": rim = UiSkin.GAIN
		"failed": rim = UiSkin.RED
		"near": rim = UiSkin.COLD
	_root.draw_rect(r, Color(UiSkin.PANEL, 0.86))
	_root.draw_rect(Rect2(r.position, Vector2(3, r.size.y)), rim)
	if _pulse > 0.0:
		_root.draw_rect(r, Color(rim, 0.6 * _pulse / PULSE_S), false, 2.0)
	var font := UiSkin.font()
	var tag := GameData.text("event_tag_" + state)
	var timer := float(shown.timer)
	_root.draw_string(font, Vector2(14, 20), tag, HORIZONTAL_ALIGNMENT_LEFT, -1, UiSkin.fs(12), rim)
	if timer >= 0.0:
		var tt := "%d:%02d" % [int(timer) / 60, int(timer) % 60]
		_root.draw_string(font, Vector2(r.size.x - 70, 20), tt, HORIZONTAL_ALIGNMENT_RIGHT, 56, UiSkin.fs(15), UiSkin.HEAD if timer > 10.0 else UiSkin.RED.lightened(0.3))
	UiSkin.draw_header(_root, Vector2(14, 42), str(shown.title), 19)
	var y := 68.0
	var first := true
	for l: String in shown.lines:
		var size := UiSkin.fs(16 if first else 14)
		_root.draw_multiline_string(font, Vector2(14, y), l, HORIZONTAL_ALIGNMENT_LEFT, TEXT_WIDTH, size, -1, UiSkin.TEXT if first else UiSkin.DIM)
		y += _line_height(l, size)
		first = false
	if float(shown.bar) >= 0.0:
		var bar := Rect2(14, y - 12, r.size.x - 28, 8)
		_root.draw_rect(bar, UiSkin.INSET)
		_root.draw_rect(Rect2(bar.position, Vector2(bar.size.x * clampf(float(shown.bar), 0.0, 1.0), bar.size.y)), rim)
		y += 16.0
	var bonus: Dictionary = shown.bonus
	if not bonus.is_empty():
		var bs := str(bonus.state)
		var mark := "○" if bs == "open" else ("✓" if bs == "done" else "✗")
		var c := Color(0.95, 0.75, 0.4) if bs != "lost" else UiSkin.DIM
		_root.draw_string(font, Vector2(14, y), mark + "  " + str(bonus.text), HORIZONTAL_ALIGNMENT_LEFT, r.size.x - 28, UiSkin.fs(14), c)
		if bs == "lost":
			var w := font.get_string_size(mark + "  " + str(bonus.text), HORIZONTAL_ALIGNMENT_LEFT, -1, UiSkin.fs(14)).x
			_root.draw_line(Vector2(14, y - 5), Vector2(14 + minf(w, r.size.x - 28), y - 5), Color(UiSkin.DIM, 0.8), 1.0)
		y += 26.0
	if str(shown.warn) != "":
		var a := 0.6 + 0.4 * sin(Time.get_ticks_msec() / 120.0)
		_root.draw_multiline_string(font, Vector2(14, y), str(shown.warn), HORIZONTAL_ALIGNMENT_LEFT, TEXT_WIDTH, UiSkin.fs(15), -1, Color(UiSkin.RED.lightened(0.35), a))

func _draw_banner() -> void:
	if banner_shown.is_empty():
		return
	var age := world.events.clock - float(banner_shown.t)
	var a := clampf(minf(age / 0.25, (ZoneEvents.BANNER_S - age) / 0.6), 0.0, 1.0)
	var kind := str(banner_shown.kind)
	var c := UiSkin.FOCUS
	match kind:
		"done": c = UiSkin.GAIN
		"bonus": c = Color(0.98, 0.75, 0.35)
		"failed": c = UiSkin.RED.lightened(0.2)
	var w := _banner.size.x
	_banner.draw_rect(Rect2(w * 0.2, 0, w * 0.6, 96), Color(UiSkin.PANEL, 0.75 * a))
	_banner.draw_rect(Rect2(w * 0.2, 0, w * 0.6, 2), Color(c, a))
	_banner.draw_rect(Rect2(w * 0.2, 94, w * 0.6, 2), Color(c, a))
	var tf := UiSkin.header_font()
	var title := str(banner_shown.title)
	var ts := UiSkin.fs(34)
	_banner.draw_string(tf, Vector2(0, 46), title, HORIZONTAL_ALIGNMENT_CENTER, w, ts, Color(UiSkin.HEAD, a))
	var line := Prompt.fill(str(banner_shown.line), world.player.device == Player.Device.PAD)
	_banner.draw_string(UiSkin.font(), Vector2(0, 80), line, HORIZONTAL_ALIGNMENT_CENTER, w, UiSkin.fs(18), Color(c.lightened(0.2), a))
