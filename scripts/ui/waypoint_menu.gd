class_name WaypointMenu
extends CanvasLayer
## The waypoint travel menu (M4a): every waypoint of the first playable in road order, the found ones lit and
## selectable. Gamepad: d-pad or left stick up and down, A travels, B closes. Mouse: hover picks, a click travels, a
## click outside closes. Keyboard: arrows and Enter, Escape closes. Opening it takes the buttons from play
## (Player.input_locked); the A that opened it must be let go before A can travel.

const ORDER := ["saltwick", "drift_road", "blackpine", "frostgate_mill", "barrows_1", "barrows_3", "falls_road", "ice_mine_2"]   ## M4b: the mill (once its fire is relit); M4c: the Barrows' first and third floors; C1: the Falls Road's Cutters' Yard and the Ice Mine's second floor
const ROW := Vector2(520, 64)
const ORIGIN := Vector2(700, 330)

var world: Overworld
var is_open := false
var cursor := 0
var _armed := false
var _root: Control
var _mouse_row := -1

func _ready() -> void:
	layer = 12
	_root = Control.new()
	_root.set_anchors_preset(Control.PRESET_FULL_RECT)
	_root.mouse_filter = Control.MOUSE_FILTER_STOP
	_root.visible = false
	_root.draw.connect(_draw_menu)
	_root.gui_input.connect(_on_gui_input)
	add_child(_root)

func entries() -> Array[String]:
	var out: Array[String] = []
	for id: String in ORDER:
		out.append(id)
	return out

func found(id: String) -> bool:
	return world.player.state.waypoints.has(id)

func open() -> void:
	is_open = true
	_armed = false
	cursor = maxi(0, ORDER.find(world.current.zone_id))
	world.player.input_locked = true
	_root.visible = true
	_root.queue_redraw()

func close() -> void:
	if not is_open:
		return
	is_open = false
	_root.visible = false
	world.player.input_locked = false

## Travels to the row under the cursor (if its waypoint is found and it is not where you stand).
func choose() -> bool:
	var id: String = ORDER[cursor]
	if not found(id):
		world.ui_sound("ui_error")
		return false
	close()
	if world.current and world.current.zone_id == id and not world.in_cellar():
		return true
	world.travel_to(id)
	return true

func move(step: int) -> void:
	cursor = wrapi(cursor + step, 0, ORDER.size())
	world.ui_sound("ui_tab")
	_root.queue_redraw()

func _process(_delta: float) -> void:
	if not is_open:
		return
	if Input.is_action_just_pressed("inv_up"):
		move(-1)
	elif Input.is_action_just_pressed("inv_down"):
		move(1)
	if not _armed:
		_armed = not (Input.is_action_pressed("inv_select") or Input.is_action_pressed("basic_attack") or Input.is_action_pressed("interact"))
		return
	if Input.is_action_just_pressed("inv_select"):
		choose()
	elif Input.is_action_just_pressed("ui_cancel"):
		close()

func row_rect(i: int) -> Rect2:
	return Rect2(ORIGIN + Vector2(0, 60 + i * (ROW.y + 10)), ROW)

func _on_gui_input(event: InputEvent) -> void:
	if event is InputEventMouseMotion:
		for i in ORDER.size():
			if row_rect(i).has_point(event.position) and cursor != i:
				cursor = i
				_root.queue_redraw()
	elif event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT:
		for i in ORDER.size():
			if row_rect(i).has_point(event.position):
				cursor = i
				choose()
				return
		close()

## A click at a screen point (tests; the same as the mouse).
func click(p: Vector2) -> void:
	var e := InputEventMouseButton.new()
	e.button_index = MOUSE_BUTTON_LEFT
	e.pressed = true
	e.position = p
	_on_gui_input(e)

func _draw_menu() -> void:
	var font := ThemeDB.fallback_font
	var panel := Rect2(ORIGIN - Vector2(30, 20), Vector2(ROW.x + 60, 80 + ORDER.size() * (ROW.y + 10) + 60))
	_root.draw_rect(Rect2(Vector2.ZERO, _root.size), Color(0, 0, 0, 0.45))
	_root.draw_rect(panel, Color(0.06, 0.06, 0.08, 0.95))
	_root.draw_rect(panel, Color(0.8, 0.5, 0.25), false, 2.0)
	_root.draw_string(font, ORIGIN + Vector2(0, 30), GameData.text("waypoint_title"), HORIZONTAL_ALIGNMENT_LEFT, -1, 26, Color(1, 0.88, 0.6))
	for i in ORDER.size():
		var id: String = ORDER[i]
		var r := row_rect(i)
		var lit := found(id)
		_root.draw_rect(r, Color(0.14, 0.1, 0.08) if lit else Color(0.08, 0.08, 0.09))
		if i == cursor:
			_root.draw_rect(r.grow(2), Color(1.0, 0.92, 0.6), false, 3.0)
		_root.draw_circle(r.position + Vector2(30, ROW.y * 0.5), 10.0, Color(1.0, 0.55, 0.16) if lit else Color(0.25, 0.25, 0.28))
		var name := GameData.text(str(GameData.zone(id).name))
		var levels: Array = GameData.zone(id).get("levels", [0, 0])
		var sub := GameData.text("waypoint_town") if int(levels[1]) == 0 else GameData.text("waypoint_levels") % [int(levels[0]), int(levels[1])]
		if not lit:
			sub = GameData.text("waypoint_unknown")
		elif world.current and world.current.zone_id == id:
			sub += "  " + GameData.text("waypoint_here")
		_root.draw_string(font, r.position + Vector2(56, 28), name, HORIZONTAL_ALIGNMENT_LEFT, -1, 22, Color(0.95, 0.9, 0.82) if lit else Color(0.45, 0.45, 0.48))
		_root.draw_string(font, r.position + Vector2(56, 52), sub, HORIZONTAL_ALIGNMENT_LEFT, -1, 15, Color(0.7, 0.68, 0.64))
	var help := GameData.text("waypoint_help_pad") if world.player.device == Player.Device.PAD else GameData.text("waypoint_help_kbm")
	_root.draw_string(font, Vector2(ORIGIN.x, panel.end.y - 18), help, HORIZONTAL_ALIGNMENT_LEFT, -1, 15, Color(0.6, 0.6, 0.62))
