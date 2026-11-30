class_name CursorView
extends Control
## A menu page drawn in code with its own cursor, like the inventory (UI_OVERHAUL_SPEC §2.1): the d-pad or left stick moves
## it node to node (with the inventory's repeat), A (inv_select) acts, X (inv_quick) is the second action, LT / RT
## (inv_prev_panel / inv_next_panel) jump between the page's big zones, each zone remembering its last node for the
## session. The mouse: hover moves the cursor, left click = A, right click = X, the wheel scrolls. Subclasses fill
## `nodes` in build_nodes() and override the actions. Only acts while `active` (the menu shows this page).

const REPEAT_DELAY := 0.32
const REPEAT_EVERY := 0.1
const DIRS := {"inv_up": Vector2i(0, -1), "inv_down": Vector2i(0, 1), "inv_left": Vector2i(-1, 0), "inv_right": Vector2i(1, 0)}

var world: GameWorld
var menu: GameMenu
var active := false
var nodes: Array = []                     ## [{zone, key, rect}]
var cursor := {}                          ## {zone, key}
var zones: Array[String] = []             ## LT / RT order
var _memory := {}
var _repeat_action := ""
var _repeat_t := 0.0
var _armed := false

func _ready() -> void:
	focus_mode = Control.FOCUS_ALL
	mouse_filter = Control.MOUSE_FILTER_STOP
	clip_contents = true

func state() -> CharacterState:
	return world.player.state

func pad() -> bool:
	return world == null or world.player.device == Player.Device.PAD

## Called when the page is shown.
func open() -> void:
	_armed = false
	build_nodes()
	if cursor.is_empty() or node(cursor).is_empty():
		var first: Dictionary = nodes[0] if not nodes.is_empty() else {}
		cursor = {"zone": first.get("zone", ""), "key": first.get("key", null)}
	queue_redraw()

func build_nodes() -> void:
	pass

func node(c: Dictionary) -> Dictionary:
	for n: Dictionary in nodes:
		if n.zone == c.get("zone") and n.key == c.get("key"):
			return n
	return {}

func set_cursor(zone: String, key: Variant) -> void:
	cursor = {"zone": zone, "key": key}
	_memory[zone] = cursor.duplicate()
	cursor_moved()
	queue_redraw()

func cursor_moved() -> void:
	pass

## LT / RT: the previous / next zone, at its remembered node (else its first).
func jump_zone(step: int) -> void:
	if zones.size() < 2:
		return
	var i := zones.find(str(cursor.get("zone", "")))
	var z := zones[wrapi(i + step, 0, zones.size())]
	var c: Dictionary = _memory.get(z, {})
	if c.is_empty() or node(c).is_empty():
		for n: Dictionary in nodes:
			if n.zone == z:
				c = {"zone": z, "key": n.key}
				break
	if not c.is_empty():
		if world:
			world.ui_sound("ui_tab")
		set_cursor(c.zone, c.key)

## One cursor step: the nearest node that way (by distance along the direction, with sideways steps costing double).
func move(dir: Vector2i) -> void:
	var cur := node(cursor)
	if cur.is_empty():
		return
	var from: Vector2 = (cur.rect as Rect2).get_center()
	var d := Vector2(dir)
	var best := {}
	var best_score := INF
	for n: Dictionary in nodes:
		if n == cur:
			continue
		var to: Vector2 = (n.rect as Rect2).get_center() - from
		var along := to.dot(d)
		if along <= 4.0:
			continue
		var score := along + 2.0 * absf(to.cross(d))
		if score < best_score:
			best_score = score
			best = n
	if not best.is_empty():
		set_cursor(best.zone, best.key)

func node_at(p: Vector2) -> Dictionary:
	for n: Dictionary in nodes:
		if (n.rect as Rect2).has_point(p):
			return n
	return {}

# --- Actions (override) ----------------------------------------------------------------------------------

func select() -> void:
	pass

func quick() -> void:
	pass

func scroll_by(_dy: float) -> void:
	pass

## True while the page holds a mode that B should end first (B then does only that).
func back() -> bool:
	return false

## The hint bar's contextual entries.
func hints() -> Array:
	return []

## Each frame while active (after the cursor and buttons): hold-repeat and the like.
func tick(_delta: float) -> void:
	pass

# --- Input --------------------------------------------------------------------------------------------

func _process(delta: float) -> void:
	if not active or not is_visible_in_tree():
		_repeat_action = ""
		return
	for a: String in DIRS:
		if Input.is_action_just_pressed(a):
			move(DIRS[a])
			_repeat_action = a
			_repeat_t = REPEAT_DELAY
	if _repeat_action != "":
		if Input.is_action_pressed(_repeat_action):
			_repeat_t -= delta
			if _repeat_t <= 0.0:
				_repeat_t = REPEAT_EVERY
				move(DIRS[_repeat_action])
		else:
			_repeat_action = ""
	var sc := Input.get_action_strength("menu_scroll_down") - Input.get_action_strength("menu_scroll_up")
	if absf(sc) > 0.2:
		scroll_by(sc * 700.0 * delta)
	if not _armed:
		_armed = not (Input.is_action_pressed("inv_select") or Input.is_action_pressed("inv_quick"))
	else:
		if Input.is_action_just_pressed("inv_select"):
			select()
		if Input.is_action_just_pressed("inv_quick"):
			quick()
	if Input.is_action_just_pressed("inv_prev_panel"):
		jump_zone(-1)
	if Input.is_action_just_pressed("inv_next_panel"):
		jump_zone(1)
	tick(delta)
	queue_redraw()

func _gui_input(event: InputEvent) -> void:
	if event is InputEventMouseMotion:
		var n := node_at(event.position)
		if not n.is_empty() and (n.zone != cursor.get("zone") or n.key != cursor.get("key")):
			set_cursor(n.zone, n.key)
		accept_event()
	elif event is InputEventMouseButton and event.pressed:
		if event.button_index == MOUSE_BUTTON_WHEEL_UP or event.button_index == MOUSE_BUTTON_WHEEL_DOWN:
			scroll_by(60.0 if event.button_index == MOUSE_BUTTON_WHEEL_DOWN else -60.0)
			accept_event()
			return
		if click(event.position, event.button_index):
			accept_event()
			return
		var n := node_at(event.position)
		if not n.is_empty():
			set_cursor(n.zone, n.key)
			if event.button_index == MOUSE_BUTTON_LEFT:
				select()
			elif event.button_index == MOUSE_BUTTON_RIGHT:
				quick()
		accept_event()
	elif event.is_action("ui_left") or event.is_action("ui_right") or event.is_action("ui_up") or event.is_action("ui_down") or event.is_action("ui_accept"):
		accept_event()

## A click that is not on a node (a header, a chip). Return true if it was used.
func click(_p: Vector2, _button: int) -> bool:
	return false
