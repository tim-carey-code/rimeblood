class_name LabelOverlay
extends Control
## M2, the night look: item labels drawn on the screen (as Diablo II does) instead of in the 3D world, so the fog,
## the colour grade, the bloom and the vignette never touch them (§9: labels draw above fog; M1b's first risk, white
## labels on snow). Each label sits on a dark plate. It mirrors GroundItems: the same entries, text, colour,
## visibility and highlight (A's item is bigger), at the 3D label's projected position, so clicks on labels
## (GroundItems.at_screen) still line up.

const SIZE := 19                     ## px at 1080p for a label; the highlighted one is HIGHLIGHT
const HIGHLIGHT := 24
const PLATE := Color(0.02, 0.025, 0.04, 0.72)

var ground: GroundItems
var camera: Camera3D
var drawn := 0                       ## labels drawn last frame (tests)
var _font: Font

func _ready() -> void:
	set_anchors_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	_font = ThemeDB.fallback_font

func _process(_delta: float) -> void:
	queue_redraw()

## The entries whose label the overlay shows now (visible label, shown drop, on screen).
func shown() -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	if ground == null or camera == null:
		return out
	for e in ground.entries():
		var l: Label3D = e.label
		if l == null or not is_instance_valid(l) or not l.visible or not (e.node as Node3D).visible:
			continue
		if camera.is_position_behind(l.global_position):
			continue
		out.append(e)
	return out

func _draw() -> void:
	drawn = 0
	var scale := get_viewport_rect().size.y / 1080.0
	for e in shown():
		var l: Label3D = e.label
		var size := int(round((HIGHLIGHT if l.font_size > 26 else SIZE) * scale))
		var lines := l.text.split("\n")
		var at := camera.unproject_position(l.global_position)
		var line_h := size + 2.0
		var w := 0.0
		for s in lines:
			w = maxf(w, _font.get_string_size(s, HORIZONTAL_ALIGNMENT_LEFT, -1, size).x)
		var h := line_h * lines.size()
		var top := at.y - h
		draw_rect(Rect2(at.x - w * 0.5 - 6.0, top - 3.0, w + 12.0, h + 6.0), PLATE)
		var col: Color = l.modulate
		col.a = 1.0
		for i in lines.size():
			var s: String = lines[i]
			var sw := _font.get_string_size(s, HORIZONTAL_ALIGNMENT_LEFT, -1, size).x
			var pos := Vector2(at.x - sw * 0.5, top + line_h * (i + 1) - 4.0)
			draw_string_outline(_font, pos, s, HORIZONTAL_ALIGNMENT_LEFT, -1, size, 4, Color(0, 0, 0, 0.9))
			draw_string(_font, pos, s, HORIZONTAL_ALIGNMENT_LEFT, -1, size, col if i == 0 else col.darkened(0.15))
		drawn += 1
