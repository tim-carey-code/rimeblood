class_name MenuTopBar
extends Control
## The menu's top bar (UI_OVERHAUL_SPEC §3): the LB glyph, the four tabs, the RB glyph; a red badge on a tab while it
## has unspent points; on the right the "Live" chip (the Inventory tab does not pause the game) and level and gold. The
## glyphs come from the bindings; on keyboard and mouse each tab shows its own key (I, C, K) instead. Tabs are clickable.

signal tab_clicked(index: int)

const H := 84.0
const TAB_KEYS := ["inventory", "character", "skills_menu", ""]

var names: Array[String] = []
var current := 0
var badges := {}                 ## tab index -> unspent points (shown while > 0)
var live := false
var info := ""
var live_text := ""
var pad := true
var _tab_rects: Array[Rect2] = []

func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_STOP

func set_state(n: Array[String], cur: int, b: Dictionary, is_live: bool, inf: String, use_pad: bool) -> void:
	if n == names and cur == current and b == badges and is_live == live and inf == info and use_pad == pad:
		return
	names = n
	current = cur
	badges = b
	live = is_live
	info = inf
	pad = use_pad
	queue_redraw()

func tab_rect(i: int) -> Rect2:
	_layout()
	return _tab_rects[i] if i >= 0 and i < _tab_rects.size() else Rect2()

func _layout() -> void:
	_tab_rects = []
	var x := 32.0 + UiSkin.glyph_width(Bindings.label("menu_prev_tab", true), 34.0) + 24.0
	for i in names.size():
		var w := UiSkin.header_font().get_string_size(names[i], HORIZONTAL_ALIGNMENT_LEFT, -1, 26).x + 56.0
		_tab_rects.append(Rect2(x, 12, w, H - 24))
		x += w + 10.0

func _draw() -> void:
	draw_style_box(UiSkin.box("bar_hide"), Rect2(Vector2.ZERO, size))
	_layout()
	var gy := (H - 34.0) * 0.5
	if pad:
		UiSkin.draw_glyph(self, Vector2(32, gy), Bindings.label("menu_prev_tab", true), 34.0)
	for i in names.size():
		var r := _tab_rects[i]
		var on := i == current
		if on:
			draw_style_box(UiSkin.box("panel_inset"), r)
			draw_line(Vector2(r.position.x + 10, r.end.y - 3), Vector2(r.end.x - 10, r.end.y - 3), UiSkin.FOCUS, 3.0)
		var hf := UiSkin.header_font()
		var tw := hf.get_string_size(names[i], HORIZONTAL_ALIGNMENT_LEFT, -1, 26).x
		draw_string(hf, Vector2(r.position.x + (r.size.x - tw) * 0.5, r.get_center().y + 9), names[i], HORIZONTAL_ALIGNMENT_LEFT, -1, 26,
			UiSkin.HEAD if on else UiSkin.DIM)
		if not pad and i < TAB_KEYS.size() and TAB_KEYS[i] != "":
			UiSkin.draw_glyph(self, Vector2(r.position.x + 2, r.position.y - 2), Bindings.label(TAB_KEYS[i], false), 20.0)
		var n := int(badges.get(i, 0))
		if n > 0:
			var c := Vector2(r.end.x - 8, r.position.y + 6)
			draw_circle(c, 12.0, UiSkin.RED)
			var t := str(n)
			draw_string(UiSkin.font(), c + Vector2(-UiSkin.text_width(t, 15) * 0.5, 5.5), t, HORIZONTAL_ALIGNMENT_LEFT, -1, 15, UiSkin.HEAD)
	if pad and not _tab_rects.is_empty():
		UiSkin.draw_glyph(self, Vector2(_tab_rects[-1].end.x + 24, gy), Bindings.label("menu_next_tab", true), 34.0)
	# right: Live chip, level and gold
	var x := size.x - 40.0
	if info != "":
		var w := UiSkin.text_width(info, 20) + 40.0
		x -= w
		UiSkin.draw_chip(self, Rect2(x, 20, w, 44), info, false, 20)
	if live:
		var t := live_text
		var w := UiSkin.text_width(t, 18) + 52.0
		x -= w + 16.0
		var r := Rect2(x, 20, w, 44)
		draw_style_box(UiSkin.box("chip"), r)
		draw_circle(Vector2(r.position.x + 20, r.get_center().y), 5.0, UiSkin.COLD)
		UiSkin.draw_text(self, Vector2(r.position.x + 34, r.get_center().y + 6.5), t, UiSkin.TEXT, 18)

func _gui_input(event: InputEvent) -> void:
	if event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT:
		_layout()
		for i in _tab_rects.size():
			if _tab_rects[i].has_point(event.position):
				tab_clicked.emit(i)
				accept_event()
				return
