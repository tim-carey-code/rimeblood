class_name InventoryView
extends Control
## The inventory screen (GAME_PLAN.md §3 and §6, M1b): the paper doll, the 10 x 4 backpack and a side panel
## (the Hearth-Pot, the stash, or Brannoc's stock). Gamepad first: a cursor moves cell by cell (d-pad or left
## stick, with repeat), jumping between the doll, the backpack and the side panel at their edges; A picks up,
## places, equips, sockets, buys or sells; X is the quick move (equip, unequip, stash, sell, buy); Y stokes the
## Hearth-Pot or drinks a potion; B puts a held item back (then closes); LT / RT switch the side panel. With a
## held item, X drops it on the ground; holding X drops the held or focused item at the hero's feet (M4a owner
## playtest; G twice on the keyboard). R3 sorts the backpack or the stash tab (owner 2026-12-03, Diablo IV's). The mouse
## does the same: hover moves the cursor, left click = A, right
## click = X, a click outside the panel with a held item drops it. Everything is drawn here in one Control; the
## logic is public so tests can drive it through the real input actions.

signal message(text: String)

## S2 of the UI overhaul (UI_OVERHAUL_SPEC §5.1): the zones on the 1920 x 1080 frame, in this view's own coordinates
## (the view sits in the menu body at (32, 100)): A the side panel, B the paper doll and the backpack below it, C the
## detail card, D the status strip. Backpack and doll cells are 64 px (D7); a side grid 10 cells wide (stash, shop) is
## 56 px so it fits column A. Each zone remembers its last cell (focus memory, spec §2.1) for the session.
const C := 64.0
const SIDE_RECT := Rect2(0, 0, 600, 720)
const DOLL_RECT := Rect2(624, 0, 640, 440)
const PACK_RECT := Rect2(624, 452, 640, 300)
const CARD_RECT := Rect2(1288, 0, 568, 720)
const STATUS_RECT := Rect2(624, 762, 1232, 108)
const DOLL_ORIGIN := Vector2(624, 36)
## The doll in the classic D2 / PoE arrangement (UI_STYLE_SHEET "Paper doll slots"): helm over the head, amulet at the
## neck, body over the chest, weapons left and right, rings either side of the belt, gloves bottom left, boots bottom
## right. slot -> [position in cells from the doll origin, size in cells]
const DOLL := {
	"helm": [Vector2(4, 0), Vector2i(2, 2)], "amulet": [Vector2(6.3, 0.5), Vector2i(1, 1)],
	"main_hand": [Vector2(0.6, 0), Vector2i(2, 4)], "body": [Vector2(4, 2.1), Vector2i(2, 3)], "off_hand": [Vector2(7.4, 0), Vector2i(2, 4)],
	"ring_l": [Vector2(2.85, 5.2), Vector2i(1, 1)], "belt": [Vector2(4, 5.2), Vector2i(2, 1)], "ring_r": [Vector2(6.15, 5.2), Vector2i(1, 1)],
	"gloves": [Vector2(0.6, 4.2), Vector2i(2, 2)], "boots": [Vector2(7.4, 4.2), Vector2i(2, 2)],
}
## The faint outline icon an empty doll slot shows (the item type).
const DOLL_HINT := {"helm": "wool_hood", "amulet": "amulet", "main_hand": "gutting_lancet", "body": "quilted_coat", "off_hand": "clay_vessel",
	"ring_l": "ring", "ring_r": "ring", "belt": "rope_belt", "gloves": "mittens", "boots": "fur_boots"}
const PACK_ORIGIN := Vector2(624, 488)
const SIDE_ORIGIN := Vector2(20, 64)
const TIP_ORIGIN := Vector2(1312, 40)
const STOKE_SIZE := Vector2(192, 52)
const REPEAT_DELAY := 0.32
const REPEAT_EVERY := 0.1
const DIRS := {"inv_up": Vector2i(0, -1), "inv_down": Vector2i(0, 1), "inv_left": Vector2i(-1, 0), "inv_right": Vector2i(1, 0)}

var world: GameWorld
var side := "pot"
var sides: Array[String] = ["pot"]
var cursor := {"area": "pack", "key": Vector2i.ZERO}
var held: Item
var held_from := {}
var drop_armed: Item                ## G pressed once on this item: a second G drops it
var _drop_armed_t := 0.0
var last_message := ""
var active := false                 ## the menu shows this tab
var rng := RandomNumberGenerator.new()
var _nodes: Array = []
var _repeat_action := ""
var _repeat_t := 0.0
var _mouse_mode := false
var _mouse_pos := Vector2.ZERO
var _drag := {}                         ## a mouse drag in progress: {from: node, at: press point}
var _msg_t := 0.0
## Focus memory: zone ("doll", "pack", or a side panel id) -> the cursor last there. Session only, never saved.
var _memory := {}
var _last_cursor := {"area": "pack", "key": Vector2i.ZERO}   ## where the cursor was when the menu closed
var _figure: DollFigure                 ## the Leechwright behind the doll's slots (null headless: a silhouette is drawn)
var _figure_tex: Texture2D              ## assets/ui/doll_figure.png when present
var _figure_tried := false
var _vendor_last := "shop"             ## in a shop: the vendor panel RT goes back to (his stock or the buyback)
var card: ItemCard                      ## zone C (S3)
var status_rects: Array[Rect2] = []     ## the status strip's cells as drawn (S10 tests: no overlap)
var doll_drawn := {}                    ## slot -> how it was last drawn: {label, icon: "full" / "outline"} (tests)
## S4: the compare toggle (L3 / Shift / the card's chip). A mode, not a layer: B never turns it off; it stays on across
## tabs, panels and menu openings for the session (D2: remember), unless Options says "always start off".
var compare := false
var recipes_open := false             ## owner 2026-12-01: the pot's found-recipe list is folded until opened
var _ring_choice := ""                  ## "ring_l" / "ring_r" chosen with RS; forgotten when the menu closes
const SCROLL_SPEED := 700.0             ## px a second while RS is held over the card
const MAT_COLS := 8                 ## the material tab: one slot per material, 8 a row (M4a)
var _mat_grid := InventoryGrid.new(MAT_COLS, 3)   ## empty: the cursor walks it; the counts live in the shared stash
## Owner 2026-12-03: Diablo IV's sort, on R3 (O, or the Sort chip). R3 used to drop; on a pad the drop is now a hold of
## X for DROP_HOLD seconds (a tap of X is still the quick move, done on release). -1 while X is not held.
const SORT_SIDES := ["stash", "shared_1", "shared_2", "shared_3"]
const DROP_HOLD := 0.6
var _quick_t := -1.0
var _armed := false                 ## A / X / Y act only after being released once since opening (the A that
                                    ## opened the smith or the stash must not also pick something up)

func _ready() -> void:
	rng.randomize()
	focus_mode = Control.FOCUS_ALL
	mouse_filter = Control.MOUSE_FILTER_STOP
	custom_minimum_size = Vector2(1856, 880)
	card = ItemCard.new()
	card.name = "ItemCard"
	card.view = self
	card.position = CARD_RECT.position + Vector2(6, 8)
	card.size = CARD_RECT.size - Vector2(12, 16)
	add_child(card)
	_build_nodes()

func state() -> CharacterState:
	return world.player.state

func strip() -> Strip:
	return world as Strip

## The shared stash (M4a's world has one; the M1 strip does not).
func shared() -> SharedStash:
	return world.get("shared") as SharedStash if world else null

## The material key under a cell of the material tab, or "".
func material_key(cell: Vector2i) -> String:
	var keys := SharedStash.material_keys()
	var i := cell.y * MAT_COLS + cell.x
	return keys[i] if i >= 0 and i < keys.size() else ""

## A side panel's shown name.
func panel_name(sd: String) -> String:
	if sd == "shop" and strip():
		return GameData.text(strip().shop_title)
	if sd == "buyback":
		return GameData.text("panel_buyback")
	if sd == "stash" and shared():
		return GameData.text("panel_personal")      # §5.6: Personal beside the material and shared tabs
	return GameData.text("panel_" + sd)

# --- Layout -------------------------------------------------------------------------------------

func grid(area: String) -> InventoryGrid:
	if area == "pack":
		return state().backpack
	if area == "side":
		match side:
			"pot": return state().pot
			"stash": return state().stash
			"shop": return strip().shop_vendor().stock if strip() else null
			"buyback": return strip().buyback.grid if strip() else null
			"materials": return _mat_grid
			"shared_1", "shared_2", "shared_3":
				var sh := shared()
				return sh.tabs[int(side.right(1)) - 1] if sh else null
	return null

func _origin(area: String) -> Vector2:
	return PACK_ORIGIN if area == "pack" else SIDE_ORIGIN

## The cell size of an area: 64 px, or 56 for a side grid too wide for column A at 64 (the stash, the shop).
func cs(area: String) -> float:
	if area == "side":
		var g := grid("side")
		if g and g.width * C > SIDE_RECT.size.x - 2 * SIDE_ORIGIN.x:
			return 56.0
	return C

func _build_nodes() -> void:
	_nodes = []
	for s: String in DOLL:
		_nodes.append({"area": "doll", "key": s, "rect": doll_rect(s)})
	if world == null:
		return
	for area: String in ["pack", "side"]:
		var g := grid(area)
		if g == null:
			continue
		for y in g.height:
			for x in g.width:
				_nodes.append({"area": area, "key": Vector2i(x, y), "rect": cell_rect(area, Vector2i(x, y))})
	if side == "pot":
		_nodes.append({"area": "stoke", "key": "stoke", "rect": stoke_rect()})
		if recipes_open:
			for e: Dictionary in book_layout():
				if e.kind == "group":
					_nodes.append({"area": "group", "key": e.group, "rect": e.rect})

static func doll_rect(slot: String) -> Rect2:
	var d: Array = DOLL[slot]
	return Rect2(DOLL_ORIGIN + (d[0] as Vector2) * C, Vector2(d[1]) * C)

func stoke_rect() -> Rect2:
	return Rect2(SIDE_ORIGIN + Vector2(0, CharacterState.POT.y * C + 20), STOKE_SIZE)

## Owner playtest 2026-11-30 (second report): at a window that is not 1920 wide the frame is scaled (0.86 at his ~1650 px),
## so cell edges fell between screen pixels: a 1 px line half on a pixel was smeared to almost nothing while its
## neighbour stayed bright, and the grid read as uneven against the item frames. Cells, items and lines are snapped to
## whole screen pixels, from one transform, so they always coincide.
func screen_transform() -> Transform2D:
	return get_viewport().get_final_transform() * get_global_transform_with_canvas()

## `p` (this view's coordinates) moved to the nearest whole screen pixel.
func snap_px(p: Vector2) -> Vector2:
	if not is_inside_tree():
		return p
	var t := screen_transform()
	var sp := t * p
	return t.affine_inverse() * Vector2(roundf(sp.x), roundf(sp.y))

## One screen pixel in this view's units.
func px() -> float:
	return 1.0 / screen_transform().get_scale().x if is_inside_tree() else 1.0

func _span(area: String, from: Vector2i, size: Vector2i) -> Rect2:
	var c := cs(area)
	var a := snap_px(_origin(area) + Vector2(from) * c)
	var b := snap_px(_origin(area) + Vector2(from + size) * c)
	return Rect2(a, b - a)

func cell_rect(area: String, cell: Vector2i) -> Rect2:
	return _span(area, cell, Vector2i.ONE)

func item_rect(area: String, it: Item) -> Rect2:
	return _span(area, grid(area).pos_of(it), it.size())

## In a shop (§5.5), the cursor LT or RT would jump to: the backpack's remembered cell while on the stock, the stock's
## while on the backpack (the first cell if none yet). {} elsewhere. Drawn as a dim outline.
func other_cursor() -> Dictionary:
	if not sides.has("shop") or not in_vendor():
		return {}
	if cursor.area == "pack":
		return _memory.get(side, {"area": "side", "key": Vector2i.ZERO})
	if cursor.area == "side":
		return _memory.get("pack", {"area": "pack", "key": Vector2i.ZERO})
	return {}

## The box a cursor spot covers (the whole item under it, if any).
func rect_of(c: Dictionary) -> Rect2:
	match c.area:
		"doll": return doll_rect(c.key)
		"stoke": return stoke_rect()
		"group": return group_rect(c.key)
	var g := grid(c.area)
	var it := g.item_at(c.key) if g else null
	return item_rect(c.area, it) if it else cell_rect(c.area, c.key)

func cursor_rect() -> Rect2:
	match cursor.area:
		"doll": return doll_rect(cursor.key)
		"stoke": return stoke_rect()
		"group": return group_rect(cursor.key)
	var g := grid(cursor.area)
	var it := g.item_at(cursor.key) if g else null
	return item_rect(cursor.area, it) if it else cell_rect(cursor.area, cursor.key)

## The item under the cursor (equipped, in a grid, or none).
func cursor_item() -> Item:
	match cursor.area:
		"doll": return state().equipment.get(cursor.key, null)
		"stoke", "group": return null
	if cursor.area == "side" and side == "materials":
		var k := material_key(cursor.key)
		var sh := shared()
		if k == "" or sh == null or sh.count(k) == 0:
			return null
		var it := SharedStash.item_for(k)
		if it:
			it.count = sh.count(k)
		return it
	var g := grid(cursor.area)
	return g.item_at(cursor.key) if g else null

# --- Opening, closing, side panels --------------------------------------------------------------

## Opens with `panel` beside the backpack: "pot" (always there), "stash" or "shop".
func open(panel := "pot") -> void:
	sides = ["pot"]
	if panel == "stash" and shared():
		sides = ["stash", "materials", "shared_1", "shared_2", "shared_3", "pot"]
	elif panel == "stash":
		sides.append(panel)
	elif panel == "shop":
		sides.append_array(["shop", "buyback"])   # owner 2026-11-30: the vendor's Buyback tab beside his stock
		_vendor_last = "shop"
	side = panel if sides.has(panel) else "pot"
	if Tuning.compare_start_off:
		compare = false
	_armed = false
	drop_armed = null
	_build_nodes()
	# Focus memory: back where the cursor was when the menu closed (a side panel's own last cell if it was on one).
	var last := _last_cursor
	if last.area == "side" or last.area == "stoke" or last.area == "group":
		last = _memory.get(side, {"area": "side", "key": Vector2i.ZERO})
	_restore(last)
	if side == "pot" and world:
		world.quest_event("open_panel", ["pot"])     # M4f: The Quay Pot's "open the pot"
	queue_redraw()

## Puts a held item back and leaves the shop. Called when the menu closes.
func close() -> void:
	cancel()
	_last_cursor = cursor.duplicate()
	_ring_choice = ""
	if _figure:
		_figure.set_live(false)
	if active and (side == "stash" or side == "materials" or side.begins_with("shared_")):
		sound("ui_chest_close")
	if strip():
		strip().close_shop()

func cycle_side(step: int) -> void:
	if step != 0 and sides.size() > 1:
		sound("ui_tab")
	var i := sides.find(side)
	side = sides[wrapi(i + step, 0, sides.size())]
	if in_vendor():
		_vendor_last = side
	_build_nodes()
	if cursor.area == "side" or cursor.area == "stoke" or cursor.area == "group":
		_restore(_memory.get(side, {"area": "side", "key": Vector2i.ZERO}))
	if side == "pot" and world:
		world.quest_event("open_panel", ["pot"])
	queue_redraw()

func panel_trigger(step: int) -> void:
	if not sides.has("shop"):
		cycle_side(step)
		return
	_mouse_mode = false
	drop_armed = null
	_remember()
	# LT: the backpack. RT: the vendor's panel last used (stock or buyback); RT again on it: the other one.
	var to := _vendor_last
	if step > 0 and cursor.area == "side" and in_vendor():
		to = "buyback" if side == "shop" else "shop"
	if side != to:
		cycle_side(sides.find(to) - sides.find(side))
	_vendor_last = to
	if step < 0:
		_restore(_memory.get("pack", {"area": "pack", "key": Vector2i.ZERO}))
	else:
		_restore(_memory.get(to, {"area": "side", "key": Vector2i.ZERO}))


func set_cursor(area: String, key: Variant) -> void:
	cursor = {"area": area, "key": key}
	_remember()
	queue_redraw()

## The zone a cursor is in for focus memory: "doll", "pack" or the side panel's id (the Stoke button is the pot's).
func zone_of(c: Dictionary) -> String:
	match c.area:
		"doll", "pack": return c.area
	return side

func _remember() -> void:
	_memory[zone_of(cursor)] = cursor.duplicate()

## The cursor remembered for `zone` ({} if none).
func remembered(zone: String) -> Dictionary:
	return _memory.get(zone, {})

## Puts the cursor at `c` if it is still a valid spot (a cell inside its grid, a doll slot, the Stoke button), else at
## the zone's first cell.
func _restore(c: Dictionary) -> void:
	var ok := false
	match c.get("area", ""):
		"doll": ok = DOLL.has(c.key)
		"stoke": ok = side == "pot"
		"group": ok = side == "pot" and recipes_open and recipe_groups().has(str(c.key))
		"pack", "side":
			var g := grid(c.area)
			var k: Variant = c.key
			ok = g != null and k is Vector2i and k.x >= 0 and k.y >= 0 and k.x < g.width and k.y < g.height
	if ok:
		cursor = {"area": c.area, "key": c.key}
	elif c.get("area", "") in ["side", "stoke", "group"]:
		cursor = {"area": "side", "key": Vector2i.ZERO}
	else:
		cursor = {"area": "pack", "key": Vector2i.ZERO}
	_remember()
	queue_redraw()

# --- Input --------------------------------------------------------------------------------------

func _process(delta: float) -> void:
	if not active or not is_visible_in_tree():
		_repeat_action = ""
		_quick_t = -1.0
		return
	if _msg_t > 0.0:
		_msg_t -= delta
	# The game cursor shows the item in hand (GameCursor's DRAG look) over the screen and the shade around it.
	var shape := Control.CURSOR_DRAG if held else Control.CURSOR_ARROW
	if mouse_default_cursor_shape != shape:
		mouse_default_cursor_shape = shape
	if drop_armed:
		_drop_armed_t -= delta
		if _drop_armed_t <= 0.0:
			drop_armed = null
	for a: String in DIRS:
		if Input.is_action_just_pressed(a):
			_mouse_mode = false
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
	if Input.is_action_just_pressed("menu_compare"):
		toggle_compare()
	if compare and Input.is_action_just_pressed("menu_ring_left"):
		choose_ring(-1)
	if compare and Input.is_action_just_pressed("menu_ring_right"):
		choose_ring(1)
	var sc := Input.get_action_strength("menu_scroll_down") - Input.get_action_strength("menu_scroll_up")
	if absf(sc) > 0.2:
		card.scroll_by(sc * SCROLL_SPEED * delta)
	if not _armed:
		_armed = not (Input.is_action_pressed("inv_select") or Input.is_action_pressed("inv_quick") or Input.is_action_pressed("inv_use") or Input.is_action_pressed("inv_drop"))
		queue_redraw()
		return
	if Input.is_action_just_pressed("inv_select"):
		_mouse_mode = false
		select()
	_quick_input(delta)
	if Input.is_action_just_pressed("inv_use"):
		use_action()
	if Input.is_action_just_pressed("inv_drop"):
		_mouse_mode = false
		drop_action()
	if side == "pot" and Input.is_action_just_pressed("inv_recipes"):
		toggle_recipes()
	if Input.is_action_just_pressed("inv_sort"):
		sort_grid()
	if Input.is_action_just_pressed("inv_prev_panel"):
		panel_trigger(-1)
	if Input.is_action_just_pressed("inv_next_panel"):
		panel_trigger(1)
	queue_redraw()

func _gui_input(event: InputEvent) -> void:
	if event is InputEventMouseMotion:
		_mouse_mode = true
		_mouse_pos = event.position
		var n := node_at(event.position)
		if not n.is_empty():
			cursor = {"area": n.area, "key": n.key}
			_remember()
		accept_event()
	elif event is InputEventMouseButton and event.pressed and (event.button_index == MOUSE_BUTTON_WHEEL_UP or event.button_index == MOUSE_BUTTON_WHEEL_DOWN):
		if CARD_RECT.has_point(event.position):
			card.scroll_by(60.0 if event.button_index == MOUSE_BUTTON_WHEEL_DOWN else -60.0)
		accept_event()
	elif event is InputEventMouseButton and not event.pressed and event.button_index == MOUSE_BUTTON_LEFT:
		_drag_release(event.position)
		accept_event()
	elif event is InputEventMouseButton and event.pressed:
		_mouse_mode = true
		_mouse_pos = event.position
		_drag = {}
		if event.button_index == MOUSE_BUTTON_LEFT and card_click(event.position):
			accept_event()
			return
		if event.button_index == MOUSE_BUTTON_LEFT:
			for area: String in sort_chips():
				if sort_chip_rect(area).has_point(event.position):
					sort_grid(area)
					accept_event()
					return
		if event.button_index == MOUSE_BUTTON_LEFT and side == "pot" and recipes_header_rect().has_point(event.position):
			toggle_recipes()
			accept_event()
			return
		if event.button_index == MOUSE_BUTTON_LEFT and side == "pot" and recipes_open:
			for g in recipe_groups():
				if group_rect(g).has_point(event.position):
					toggle_group(g)
					accept_event()
					return
		var n := node_at(event.position)
		if n.is_empty():
			var tab := side_tab_at(event.position)
			if event.button_index == MOUSE_BUTTON_LEFT and tab != "":
				cycle_side(sides.find(tab) - sides.find(side))
			elif event.button_index == MOUSE_BUTTON_LEFT and held and not in_panels(event.position):
				drop_held()          # a click in the gaps between panels (or on the shade) drops; a click on a panel does not
			accept_event()
			return
		cursor = {"area": n.area, "key": n.key}
		_remember()
		if event.button_index == MOUSE_BUTTON_LEFT:
			var had := held
			select()
			if had == null and held != null:
				_drag = {"from": n, "at": event.position}
		elif event.button_index == MOUSE_BUTTON_RIGHT:
			if held:
				cancel()             # M+KB pass: a right click with an item in hand puts it back (X on a pad still drops)
			else:
				quick()
		accept_event()
	elif event.is_action("ui_left") or event.is_action("ui_right") or event.is_action("ui_up") or event.is_action("ui_down") or event.is_action("ui_accept"):
		accept_event()   # keep focus here: the cursor, not Godot's focus, moves

## M+KB pass (owner 2026-12-03): drag and drop. A press on an item picks it up (as a click does); letting go over
## another slot or cell places it there. Letting go where it was picked up keeps it in hand (click, move, click still works).
func _drag_release(p: Vector2) -> void:
	if _drag.is_empty() or held == null:
		_drag = {}
		return
	var from: Dictionary = _drag.from
	var moved := p.distance_to(_drag.at) > 10.0
	_drag = {}
	if not moved:
		return
	var n := node_at(p)
	if n.is_empty() or (n.area == from.area and n.key == from.key):
		return
	cursor = {"area": n.area, "key": n.key}
	_remember()
	select()

## True if a point (view coordinates) lies on one of the screen's panels (side, doll, backpack, card, status strip).
func in_panels(p: Vector2) -> bool:
	for r: Rect2 in [SIDE_RECT, DOLL_RECT, PACK_RECT, CARD_RECT, STATUS_RECT]:
		if r.has_point(p):
			return true
	return false
## X: a tap is the quick move (on release), a hold of DROP_HOLD drops the held or focused item at the hero's feet (no
## question: the hold is the confirmation). With nothing to drop a hold is just a slow tap.
func _quick_input(delta: float) -> void:
	if Input.is_action_just_pressed("inv_quick"):
		_mouse_mode = false
		_quick_t = 0.0
	if _quick_t < 0.0:
		return
	if Input.is_action_pressed("inv_quick"):
		_quick_t += delta
		if _quick_t >= DROP_HOLD and hold_drop_target():
			_quick_t = -1.0
			drop_now(hold_drop_target())
	else:
		_quick_t = -1.0
		quick()

## The grids a sort can tidy: the backpack and the stash tabs (personal and shared). Not the Hearth-Pot (its 3 x 4 is a
## recipe's ingredients), the shop or buyback (the vendor's), or the material tab (fixed slots).
func sortable(area: String) -> bool:
	return area == "pack" or (area == "side" and SORT_SIDES.has(side) and grid("side") != null)

## The grid Back / O sorts: the stash tab when the cursor is on it, else the backpack (Diablo IV's).
func sort_area() -> String:
	return "side" if cursor.area == "side" and sortable("side") else "pack"

## Sorts a grid (default: sort_area()): part stacks merge, then everything packs tight from the top left, grouped by kind
## and type, best rarity first, larger items first (InventoryGrid.arrange). Equipped gear never moves. Refused while an
## item is held, so nothing can be lost between grids.
func sort_grid(area := "") -> bool:
	if area == "":
		area = sort_area()
	if not sortable(area):
		return false
	if held:
		say("msg_sort_held")
		return false
	var g := grid(area)
	if not g.arrange():
		say("msg_sort_failed")
		return false
	drop_armed = null
	sound("ui_place")
	state().changed.emit()
	if area == "side" and side.begins_with("shared_") and shared():
		shared().changed.emit()
	queue_redraw()
	return true

## The Sort chip for the mouse: in the backpack's header, and under a stash tab's grid.
func sort_chip_rect(area: String) -> Rect2:
	var w := maxf(110.0, UiSkin.text_width(GameData.text("inv_sort"), 17) + 28.0)
	if area == "pack":
		var info_x := PACK_RECT.end.x - 20.0 - UiSkin.text_width(_pack_info(), 17)
		return Rect2(Vector2(info_x - 16.0 - w - (_glyph_room() if _pad() else 0.0), PACK_RECT.position.y + 6.0), Vector2(w + (_glyph_room() if _pad() else 0.0), 30.0))
	var g := grid("side")
	if g == null:
		return Rect2()
	var bottom := cell_rect("side", Vector2i(0, g.height - 1)).end.y
	return Rect2(Vector2(SIDE_RECT.end.x - 20.0 - w - (_glyph_room() if _pad() else 0.0), bottom + 14.0), Vector2(w + (_glyph_room() if _pad() else 0.0), 34.0))

func _pad() -> bool:
	return world != null and world.player.device == Player.Device.PAD

func _glyph_room() -> float:
	return UiSkin.glyph_width(Bindings.label("inv_sort", true), 24.0) + 8.0

func _pack_info() -> String:
	var st := state()
	var free := st.backpack.width * st.backpack.height
	for e: Dictionary in st.backpack.entries():
		free -= (e.item as Item).size().x * (e.item as Item).size().y
	return GameData.text("inv_pack_info") % [st.gold, free]

## The Sort chips shown now: the backpack's always, a stash tab's while one is open.
func sort_chips() -> Array[String]:
	var out: Array[String] = ["pack"]
	if sortable("side"):
		out.append("side")
	return out

func _draw_sort_chip(area: String) -> void:
	var r := sort_chip_rect(area)
	var lit := sort_area() == area
	UiSkin.draw_chip(self, r, "", lit, 17)
	var x := r.position.x + 12.0
	if _pad():
		if lit:
			x += UiSkin.draw_glyph(self, Vector2(x - 4.0, r.position.y + (r.size.y - 24.0) * 0.5), Bindings.label("inv_sort", true), 24.0) + 4.0
		else:
			x += _glyph_room()
	_text(Vector2(x + 4.0, r.get_center().y + 6.0), GameData.text("inv_sort"), UiSkin.HEAD if lit else UiSkin.DIM, 17)

## A click outside the panel (on the menu's shade).
func outside_click() -> void:
	if held:
		drop_held()

## The side panel's name under a point (the tab strip above it), or "".
func side_tab_at(p: Vector2) -> String:
	for sd: String in sides:
		if side_tab_rect(sd).has_point(p):
			return sd
	return ""

const TAB_FS := 15

## The vendor's panels (in a shop): his stock or the buyback list.
func in_vendor() -> bool:
	return side == "shop" or side == "buyback"

## The side tabs in the order column A shows them. In a shop (§5.5) the stock comes first under its RT glyph and the
## Hearth-Pot after it under Y (Y opens it; LT / RT come back to the shop pair).
func tab_order() -> Array[String]:
	if not sides.has("shop"):
		return sides
	var out: Array[String] = ["shop", "buyback"]
	for sd in sides:
		if not out.has(sd):
			out.append(sd)
	return out

## The glyph inside a side tab ("" for none): in a shop RT on the stock and Y on the pot. Its room is kept on keyboard
## and mouse too (where it is not drawn), so the tabs do not move under the mouse when the device changes.
func tab_glyph(sd: String) -> String:
	if not sides.has("shop"):
		return ""
	if sd == "shop":
		return Bindings.label("inv_next_panel", true)
	if sd == "pot":
		return Bindings.label("inv_use", true)
	return ""

## The side tabs' font size: 15, smaller (down to 12) until all of them fit between the LT and RT glyphs (the stash's six).
func tab_fs() -> int:
	var room := SIDE_RECT.size.x - 40.0 - (2.0 * (UiSkin.glyph_width("LT", 28.0) + 12.0) if sides.size() > 1 and not sides.has("shop") else 0.0)
	for fs in range(TAB_FS, 11, -1):
		var total := 0.0
		for sd in tab_order():
			var g := tab_glyph(sd)
			total += UiSkin.text_width(panel_name(sd), fs) + 12.0 + (UiSkin.glyph_width(g, 24.0) + 6.0 if g != "" else 0.0) + 2.0
		if total <= room:
			return fs
	return 12

## A side panel's tab in column A's header (between the LT and RT glyphs; in a shop each tab carries its own glyph).
func side_tab_rect(sd: String) -> Rect2:
	var shop := sides.has("shop")
	var fs := tab_fs()
	var x := SIDE_RECT.position.x + 20.0 + (UiSkin.glyph_width("LT", 28.0) + 12.0 if sides.size() > 1 and not shop else 0.0)
	for other: String in tab_order():
		var g := tab_glyph(other)
		var w := UiSkin.text_width(panel_name(other), fs) + 12.0 + (UiSkin.glyph_width(g, 24.0) + 6.0 if g != "" else 0.0)
		if other == sd:
			return Rect2(Vector2(x, SIDE_RECT.position.y + 14), Vector2(w, 34))
		x += (12.0 if shop else 2.0) + w
	return Rect2()

func node_at(p: Vector2) -> Dictionary:
	for n: Dictionary in _nodes:
		if (n.rect as Rect2).has_point(p):
			return n
	return {}

## One step of the cursor: cell by cell inside a grid (past the whole item under it), then to the nearest
## spot on the doll, the backpack or the side panel that way.
func move(dir: Vector2i) -> void:
	drop_armed = null
	var area: String = cursor.area
	if area == "pack" or area == "side":
		var g := grid(area)
		var cell: Vector2i = cursor.key
		var next := cell + dir
		var it := g.item_at(cell)
		if it:
			var p := g.pos_of(it)
			var s := it.size()
			if dir.x > 0: next.x = p.x + s.x
			if dir.x < 0: next.x = p.x - 1
			if dir.y > 0: next.y = p.y + s.y
			if dir.y < 0: next.y = p.y - 1
		if next.x >= 0 and next.y >= 0 and next.x < g.width and next.y < g.height:
			cursor.key = next
			_remember()
			queue_redraw()
			return
	var from := cursor_rect().get_center()
	if area == "pack" or area == "side":
		from = cell_rect(area, cursor.key).get_center()
	var d := Vector2(dir)
	var best := {}
	var best_score := INF
	for n: Dictionary in _nodes:
		if n.area == area and (area == "pack" or area == "side"):
			continue
		if n.area == area and n.key == cursor.key:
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
		cursor = {"area": best.area, "key": best.key}
		_remember()
		queue_redraw()

# --- Actions ------------------------------------------------------------------------------------

const REFUSALS := ["msg_no_room", "msg_not_material", "msg_no_gold", "msg_need_level", "msg_wrong_slot", "msg_no_socket", "msg_stoke_nothing",
	"msg_thaw_need_tinder", "msg_thaw_one_block"]

func sound(slot: String) -> void:
	if world:
		world.ui_sound(slot)

func say(id_or_text: String, args: Array = []) -> void:
	if REFUSALS.has(id_or_text):
		sound("ui_error")
	var t := GameData.text(id_or_text) if GameData.has_text(id_or_text) else id_or_text
	if args.size() > 0:
		t = t % args
	last_message = t
	_msg_t = 2.5
	message.emit(t)

## A: pick up, place, swap, equip, socket, buy, sell, stoke.
func select() -> void:
	if compare and held == null and cursor.area == "pack":
		var it := cursor_item()
		if it and it.is_equipment():
			_equip_from_pack(it, compare_slot(it))
			queue_redraw()
			return
	match cursor.area:
		"stoke": stoke()
		"group": toggle_group(str(cursor.key))
		"doll": _select_doll(cursor.key)
		_: _select_grid(cursor.area, cursor.key)
	queue_redraw()

func _select_grid(area: String, cell: Vector2i) -> void:
	var g := grid(area)
	if g == null:
		return
	if area == "side" and side == "materials":
		_select_material(cell)
		return
	if area == "side" and in_vendor():
		if held:
			sell_held()
		elif side == "buyback":
			buy_back(g.item_at(cell))
		else:
			buy(g.item_at(cell))
		return
	if held == null:
		var it := g.item_at(cell)
		if it:
			held_from = {"area": area, "side": side, "pos": g.pos_of(it)}
			g.remove(it)
			held = it
			sound("ui_pickup")
		return
	var target := g.item_at(cell)
	if held.is_socketable() and target and target.is_equipment() and target.empty_sockets() > 0:
		_insert(target)
		return
	var s := held.size()
	var anchor := Vector2i(clampi(cell.x, 0, g.width - s.x), clampi(cell.y, 0, g.height - s.y))
	var res := g.place_or_swap(held, anchor)
	if not res[0]:
		say("msg_no_room")
		return
	held = res[1]
	held_from = {}
	sound("ui_place")
	state().changed.emit()

func _select_doll(slot: String) -> void:
	var st := state()
	var eq: Item = st.equipment.get(slot, null)
	if held == null:
		if eq:
			st.unequip(slot)
			held = eq
			held_from = {"area": "doll", "key": slot}
			sound("ui_equip")
			_after_gear()
		return
	if held.is_socketable() and eq and eq.empty_sockets() > 0:
		_insert(eq)
		st.gear_changed()
		return
	var why := st.can_equip(held, slot)
	if why != "":
		_say_equip(why, held)
		return
	held = st.equip(held, slot)
	held_from = {}
	sound("ui_equip")
	_after_gear()

func _say_equip(why: String, it: Item) -> void:
	match why:
		"level": say("msg_need_level", [it.req_level()])
		"no_room": say("msg_no_room")
		_: say("msg_wrong_slot")

func _after_gear() -> void:
	if strip():
		strip().place_belt_spill()
	state().gear_changed()

func _insert(host: Item) -> void:
	var r := Forging.insert(host, held, rng)
	if r.begins_with("!"):
		say("msg_no_socket")
		return
	held = null
	held_from = {}
	sound("ui_socket")
	if r != "":
		if not state().forgings_known.has(r):
			state().forgings_known.append(r)
		say("msg_forged", [GameData.text("forging_" + r)])
	state().gear_changed()
	if r != "" and world:
		world.quest_event("forge", [r])
		_build_nodes()
	elif world and world.forge_blocked_quest() != "":
		say("msg_wrong_order")              # owner 2026-12-03: point the hero to Brannoc, who pulls coals for a fee
		world.refresh_tracker()

## A on the material tab: put the held material in its slot, or take one out (Tinder: a stack of up to 20).
func _select_material(cell: Vector2i) -> void:
	var sh := shared()
	if sh == null:
		return
	if held:
		if SharedStash.key_for(held) == "":
			say("msg_not_material")
		elif sh.deposit(held):
			held = null
			held_from = {}
			sound("ui_place")
			state().changed.emit()
		else:
			say("msg_no_room")
		return
	var k := material_key(cell)
	var it := sh.withdraw(k) if k != "" else null
	if it:
		state().new_item(it)
		held = it
		held_from = {}
		sound("ui_pickup")

## X: the quick move. With an item held, X drops it on the ground.
func quick() -> void:
	if held:
		drop_held()
		return
	var st := state()
	match cursor.area:
		"group":
			toggle_group(str(cursor.key))      # Decided Q7: X folds a recipe group
		"doll":
			var eq: Item = st.equipment.get(cursor.key, null)
			if eq and st.backpack.find_space(eq).x >= 0:
				st.unequip(cursor.key)
				st.backpack.add(eq)
				sound("ui_equip")
				_after_gear()
			elif eq:
				say("msg_no_room")
		"side":
			if side == "materials":
				var sh := shared()
				var k := material_key(cursor.key)
				var got := sh.withdraw(k) if sh and k != "" else null
				if got:
					st.new_item(got)
					if not st.backpack.add(got):
						sh.deposit(got)
						say("msg_no_room")
					else:
						sound("ui_place")
					st.changed.emit()
				return
			var g := grid("side")
			var it := g.item_at(cursor.key) if g else null
			if it == null:
				return
			if side == "shop":
				buy(it)
			elif side == "buyback":
				buy_back(it)
			elif side == "materials":
				pass
			else:
				g.remove(it)
				if not st.backpack.add(it):
					g.add(it)
					say("msg_no_room")
				st.changed.emit()
		"pack":
			var it := st.backpack.item_at(cursor.key)
			if it == null:
				return
			if in_vendor():
				st.backpack.remove(it)
				var price := strip().shop_vendor().sell(it, st)
				strip().buyback.add(it, price)
				say("msg_sold", [price])
				sound("ui_gold")
				_build_nodes()
			elif side == "stash":
				_move(it, st.backpack, st.stash)
			elif side == "materials":
				if SharedStash.key_for(it) == "":
					say("msg_not_material")
				elif shared().deposit(it):
					st.backpack.remove(it)
					sound("ui_place")
					st.changed.emit()
				else:
					say("msg_no_room")
			elif side.begins_with("shared_"):
				_move(it, st.backpack, grid("side"))
			elif it.is_equipment():
				_equip_from_pack(it, compare_slot(it) if compare else st.best_slot(it))
			elif (it.is_socketable() or it.kind == "frozen" or it.kind == "tinder") and side == "pot":
				_move(it, st.backpack, st.pot)
			elif it.kind == "potion":
				_drink(it, st.backpack)
	queue_redraw()

## Wears a backpack item in `slot`; the item that was there goes to the backpack (or the hand when it is full).
func _equip_from_pack(it: Item, slot: String) -> void:
	var st := state()
	var why := st.can_equip(it, slot)
	if why != "":
		_say_equip(why, it)
		return
	st.backpack.remove(it)
	var old := st.equip(it, slot)
	if old and not st.backpack.add(old):
		held = old
		held_from = {}
	sound("ui_equip")
	_after_gear()

func _move(it: Item, from: InventoryGrid, to: InventoryGrid) -> void:
	from.remove(it)
	if not to.add(it):
		from.add(it)
		say("msg_no_room")
	else:
		sound("ui_place")
	state().changed.emit()

func _drink(it: Item, from: InventoryGrid) -> void:
	if world.player.drink_kind(CharacterState.potion_kind(it.id)):
		from.remove(it)
		state().changed.emit()

## Y: drink the potion under the cursor, else stoke the Hearth-Pot when it is open.
func use_action() -> void:
	var it := cursor_item()
	if it and it.kind == "potion" and (cursor.area == "pack" or (cursor.area == "side" and not in_vendor())):
		_drink(it, grid(cursor.area))
	elif in_vendor():
		_remember()
		cycle_side(sides.find("pot") - sides.find(side))
	elif side == "pot":
		stoke()
	queue_redraw()

func stoke() -> void:
	if side != "pot":
		return
	var why := HearthPot.thaw_problem(state().pot.items())
	var r := HearthPot.stoke(state().pot, state().new_uid, world.loot_rng if world else null)
	if r == "":
		say("msg_thaw_" + why if why != "" else "msg_stoke_nothing")
	else:
		state().learn_recipe(r)          # owner 2026-12-01: a recipe stoked is a recipe found
		var outs: Array[String] = []
		for it: Item in state().pot.items():
			outs.append(it.display_name())
		say("msg_stoked", [", ".join(outs)])
		sound("ui_stoke")
		state().changed.emit()
		_build_nodes()
		if world:
			world.quest_event("stoke", [r])

func buy(it: Item) -> void:
	if it == null or strip() == null:
		return
	var why := strip().shop_vendor().buy(it, state())
	match why:
		"":
			say("msg_bought", [it.display_name()])
			sound("ui_gold")
			if world:
				world.quest_event("buy", QuestBook.item_tags(it))
		"no_gold": say("msg_no_gold")
		"no_room": say("msg_no_room")
	_build_nodes()

## A on a buyback item: back into the backpack for the gold you got for it (the same refusals as buying).
func buy_back(it: Item) -> void:
	if it == null or strip() == null:
		return
	var why := strip().buyback.buy_back(it, state())
	match why:
		"":
			say("msg_bought_back", [it.display_name()])
			sound("ui_gold")
		"no_gold": say("msg_no_gold")
		"no_room": say("msg_no_room")
	_build_nodes()

func sell_held() -> void:
	if held == null or strip() == null:
		return
	var price := strip().shop_vendor().sell(held, state())
	strip().buyback.add(held, price)
	held = null
	held_from = {}
	say("msg_sold", [price])
	sound("ui_gold")

## G: drop the held item, or the one under the cursor (backpack, paper doll, stash tabs; not the shop's stock or the
## material tab), at the hero's feet. The first press asks ("G again: drop ..."), the second within DROP_CONFIRM_S on
## the same item drops it; moving the cursor or anything else cancels. Returns true if it dropped. (On a pad: hold X,
## _quick_input.)
const DROP_CONFIRM_S := 3.0

func drop_action() -> bool:
	var it := held if held else droppable_at_cursor()
	if it == null:
		drop_armed = null
		return false
	if drop_armed != it:
		drop_armed = it
		_drop_armed_t = DROP_CONFIRM_S
		say("msg_drop_confirm", [Bindings.label("inv_drop", false), it.display_name()])
		return false
	return drop_now(it)

## Drops `it` (held, or the item under the cursor) at the hero's feet at once.
func drop_now(it: Item) -> bool:
	drop_armed = null
	if it == null:
		return false
	if it != held:
		if cursor.area == "doll":
			state().unequip(cursor.key)
		elif not grid(cursor.area).remove(it):
			return false
		held = it
		held_from = {}
	say("msg_dropped", [it.display_name()])
	drop_held()
	return true

## What a hold of X drops: the held item, or the one under the cursor, but never worn gear on the paper doll (owner
## 2026-12-03, PR 42 review: a hold drops with no question, so gear you wear must be taken off first). Null for none.
func hold_drop_target() -> Item:
	if held:
		return held
	if cursor.area == "doll":
		return null
	return droppable_at_cursor()

func droppable_at_cursor() -> Item:
	if cursor.area == "stoke" or cursor.area == "group" or (cursor.area == "side" and (in_vendor() or side == "materials")):
		return null
	return cursor_item()

func drop_held() -> void:
	if held == null:
		return
	sound("ui_place")
	if strip():
		strip().drop_from_hand(held)
	held = null
	held_from = {}
	state().changed.emit()

## B: put the held item back where it came from (else anywhere in the backpack, else on the ground).
## Returns true if something was held (so B does not also close the menu).
func cancel() -> bool:
	if held == null:
		return false
	var st := state()
	var ok := false
	if held_from.get("area", "") == "doll" and st.can_equip(held, held_from.key) == "":
		var old := st.equip(held, held_from.key)
		ok = old == null
		held = old
		_after_gear()
	elif held_from.get("area", "") != "" and held_from.get("area", "") != "doll":
		var prev := side
		side = str(held_from.get("side", side))
		var g := grid(held_from.area)
		ok = g != null and g.place(held, held_from.pos)
		side = prev
	if not ok and held and not st.backpack.add(held):
		drop_held()
	elif held:
		sound("ui_place")
	held = null
	held_from = {}
	st.changed.emit()
	queue_redraw()
	return true

# --- Drawing ------------------------------------------------------------------------------------

func _font() -> Font:
	return UiSkin.font()

func _text(p: Vector2, t: String, col := UiSkin.TEXT, size := 18, width := -1.0) -> void:
	draw_string(_font(), p, t, HORIZONTAL_ALIGNMENT_LEFT, width, size, col)

## An item in its box: the slot frame, the icon, the rarity border.
## An item in its box (S3): the slot frame, the icon, the rarity border in its pattern with the corner letter, the socket
## pips. While a Cinder or gem is held, hosts with an empty socket get a hollow ring in the
## corner and everything else dims (§7, socketing feedback).
func _frame(r: Rect2, it: Item, see_through := false) -> void:
	UiSkin.draw_slot(self, r, see_through)
	if it == null:
		return
	ItemIcons.draw(self, it, r.grow(-7))
	ItemMarks.draw_frame(self, r, it)
	ItemMarks.draw_pips(self, r, it)
	# A Cinder's ladder rung is on the card only (owner 2026-11-30: in the corner it read as a count).
	if held and held.is_socketable():
		if it.is_equipment() and it.empty_sockets() > 0:
			var c := r.position + Vector2(12, 12)
			draw_circle(c, 8.0, Color(0.02, 0.03, 0.035, 0.9))
			draw_arc(c, 6.0, 0.0, TAU, 24, ItemMarks.BONE, 2.0, true)
		else:
			draw_rect(r.grow(-2), Color(0.02, 0.03, 0.035, 0.6))

func _draw() -> void:
	if world == null:
		return
	var st := state()
	# The five zones, each a hide panel with bone corners (the one red vein: column A's top-left corner).
	UiSkin.draw_panel(self, SIDE_RECT, true, true)
	UiSkin.draw_panel(self, DOLL_RECT)
	UiSkin.draw_panel(self, PACK_RECT)
	UiSkin.draw_panel(self, CARD_RECT)
	UiSkin.draw_panel(self, STATUS_RECT)
	_draw_doll(st)
	var hx := 20.0
	if sides.has("shop") and world.player.device == Player.Device.PAD:
		hx += UiSkin.draw_glyph(self, PACK_RECT.position + Vector2(20, 7), Bindings.label("inv_prev_panel", true), 28.0) + 10.0
	UiSkin.draw_header(self, PACK_RECT.position + Vector2(hx, 28), GameData.text("panel_backpack"), 22)
	var info := _pack_info()
	_text(Vector2(PACK_RECT.end.x - 20 - UiSkin.text_width(info, 17), PACK_RECT.position.y + 27), info, UiSkin.DIM, 17)
	_draw_grid("pack")
	_draw_side()
	for area: String in sort_chips():
		_draw_sort_chip(area)
	_draw_status(st)
	# The cursor and the held item.
	var other := other_cursor()
	if not other.is_empty():
		UiSkin.draw_focus(self, rect_of(other), true)
	var cr := cursor_rect()
	UiSkin.draw_focus(self, cr)
	if _quick_t > 0.12 and hold_drop_target():
		# Holding X to drop: a bar fills under the item (it drops when full).
		var f := clampf(_quick_t / DROP_HOLD, 0.0, 1.0)
		draw_rect(Rect2(cr.position + Vector2(4, cr.size.y - 7), Vector2((cr.size.x - 8) * f, 4)), UiSkin.FOCUS)
	if held:
		var c := cs(cursor.area) if cursor.area == "side" else C
		var hr := Rect2(cr.position + Vector2(12, 12), Vector2(held.size()) * c)
		if _mouse_mode:
			hr.position = _mouse_pos - Vector2(c, c) * 0.5
		draw_rect(hr, Color(0.04, 0.05, 0.06, 0.85))
		ItemIcons.draw(self, held, hr.grow(-7))
		ItemMarks.draw_frame(self, hr, held)
		ItemMarks.draw_pips(self, hr, held)
	card.queue_redraw()

## Zone B: the paper doll. The figure stands dimmed behind the slots with the hearth glow behind it (style sheet).
func _draw_doll(st: CharacterState) -> void:
	UiSkin.draw_header(self, DOLL_RECT.position + Vector2(20, 28), GameData.text("inv_equipped"), 22)
	var cls := GameData.text("inv_doll_class") % [GameData.text("class_leechwright"), st.level]
	_text(Vector2(DOLL_RECT.end.x - 20 - UiSkin.text_width(cls, 16), DOLL_RECT.position.y + 26), cls, UiSkin.DIM, 16)
	var centre := Vector2(DOLL_ORIGIN.x + 5.0 * C, DOLL_ORIGIN.y + 3.0 * C)
	var gs := 420.0
	draw_texture_rect(UiSkin.texture("hearth_glow"), Rect2(centre - Vector2(gs, gs) * 0.5, Vector2(gs, gs)), false)
	_draw_figure()
	var cmp := compare_view()
	for s: String in DOLL:
		var r := doll_rect(s)
		var it: Item = st.equipment.get(s, null)
		# Owner playtest 2026-11-30: empty and filled slots must never look alike. Empty: a dark recessed box, its name
		# and a faint outline of the item type. Filled: an opaque box, the icon at full brightness, a clear rarity
		# border, no name.
		if it == null:
			UiSkin.draw_slot(self, r)
			draw_rect(r.grow(-3), Color(0.015, 0.02, 0.025, 0.82))
			ItemMarks.draw_slot_glyph(self, r.grow(-12), DOLL_HINT[s])
			_text(r.position + Vector2(6, 17), GameData.text("slot_" + s), Color(UiSkin.DIM, 0.9), 13, r.size.x - 8)
			doll_drawn[s] = {"label": true, "icon": "outline"}
		else:
			_frame(r, it)
			doll_drawn[s] = {"label": false, "icon": "full", "border": it.colour()}
		if not cmp.is_empty() and (s == cmp.slot or (cmp.removed as Array).slice(1).has(it) and it != null):
			UiSkin.draw_focus(self, r, true)

## The figure behind the slots: assets/ui/doll_figure.png if present, else the live render of the hero's model, else
## (headless, or a hero without a model) a plain hooded silhouette.
func _draw_figure() -> void:
	_ensure_figure()
	var dim := Color(0.62, 0.62, 0.66, 0.9)
	if _figure_tex:
		var k := (DOLL_RECT.size.y - 10.0) / _figure_tex.get_height()
		var sz := Vector2(_figure_tex.get_width(), _figure_tex.get_height()) * k
		draw_texture_rect(_figure_tex, Rect2(Vector2(DOLL_ORIGIN.x + 5.0 * C - sz.x * 0.5, DOLL_RECT.position.y + 6.0), sz), false, dim)
		return
	if _figure and _figure.ready_ok:
		_figure.set_live(active and is_visible_in_tree())
		draw_texture_rect(_figure.get_texture(), DOLL_RECT.grow(-6), false, dim)
		return
	# The silhouette: a hood and mask over a mantle and a long coat, centred on the body column.
	var cx := DOLL_ORIGIN.x + 5.0 * C
	var y0 := DOLL_ORIGIN.y
	var dark := Color(0.13, 0.16, 0.18, 0.9)
	draw_colored_polygon(PackedVector2Array([Vector2(cx - 44, y0 + 30), Vector2(cx, y0 + 4), Vector2(cx + 44, y0 + 30), Vector2(cx + 50, y0 + 120),
		Vector2(cx - 50, y0 + 120)]), dark)
	draw_colored_polygon(PackedVector2Array([Vector2(cx - 120, y0 + 140), Vector2(cx - 50, y0 + 112), Vector2(cx + 50, y0 + 112),
		Vector2(cx + 120, y0 + 140), Vector2(cx + 100, y0 + 400), Vector2(cx - 100, y0 + 400)]), dark)
	draw_circle(Vector2(cx, y0 + 66), 22.0, Color(0.78, 0.76, 0.7, 0.55))

func _ensure_figure() -> void:
	if _figure_tried:
		return
	_figure_tried = true
	if ResourceLoader.exists(DollFigure.OVERRIDE):
		_figure_tex = load(DollFigure.OVERRIDE)
		return
	if DisplayServer.get_name() == "headless" or world == null or world.player.model_scene == null:
		return
	_figure = DollFigure.new()
	_figure.name = "DollFigure"
	add_child(_figure)
	if not _figure.build(world.player.model_scene, Vector2i(DOLL_RECT.size - Vector2(12, 12))):
		_figure.queue_free()
		_figure = null

## Zone A: the side panel (Hearth-Pot, stash tabs, the shop), its tabs between the LT and RT glyphs.
func _draw_side() -> void:
	var pad := world.player.device == Player.Device.PAD
	if sides.size() > 1 and pad and not sides.has("shop"):
		UiSkin.draw_glyph(self, SIDE_RECT.position + Vector2(18, 17), Bindings.label("inv_prev_panel", true), 28.0)
		var rt := Bindings.label("inv_next_panel", true)
		UiSkin.draw_glyph(self, Vector2(SIDE_RECT.end.x - 18 - UiSkin.glyph_width(rt, 28.0), SIDE_RECT.position.y + 17), rt, 28.0)
	for sd in tab_order():
		var r := side_tab_rect(sd)
		if sd == side:
			draw_style_box(UiSkin.box("panel_inset"), r)
			draw_line(Vector2(r.position.x + 6, r.end.y - 2), Vector2(r.end.x - 6, r.end.y - 2), UiSkin.FOCUS, 2.0)
		var tx := r.position.x + 6
		var g := tab_glyph(sd)
		if g != "":
			if pad:
				UiSkin.draw_glyph(self, Vector2(tx, r.position.y + 5), g, 24.0)
			tx += UiSkin.glyph_width(g, 24.0) + 6.0
		_text(Vector2(tx, r.position.y + 23), panel_name(sd), UiSkin.HEAD if sd == side else UiSkin.DIM, tab_fs())
	_draw_grid("side")
	if side == "pot":
		var sr := stoke_rect()
		UiSkin.draw_chip(self, sr, GameData.text("pot_stoke"), true, 22)
		if pad:
			UiSkin.draw_glyph(self, sr.position + Vector2(10, (sr.size.y - 30) * 0.5), Bindings.label("inv_use", true), 30.0)
		_draw_pot_panel()

## S7 (§5.7), owner 2026-12-01: the recipe book beside the pot grid. Its header names how many recipes are found and
## folds the whole book open and shut (View / Back, R or a click). M4f (QUESTS_PLAN §6, Decided Q7): open, it lists two
## groups from data/items/recipes.json, the Hearth-Pot's recipes and the Forgings, each under a header that folds with X or
## A on it, or a click (folds are saved with the hero, CharacterState.ui_folds); the recipe the contents match is lit; then
## how many are still to find. Under it the "Stoke gives" line: the result for a known deterministic recipe (Kindle Up,
## Brighten), "a random roll" for Thaw, and "Stoke to find out" for a mix that makes a recipe not found yet.
func _draw_pot_panel() -> void:
	var rx := SIDE_ORIGIN.x + CharacterState.POT.x * C + 28
	var ry := SIDE_ORIGIN.y + 18
	var w := SIDE_RECT.end.x - 20 - rx
	var rows := recipe_rows()
	var pad := world != null and world.player.device == Player.Device.PAD
	var head := GameData.text("pot_recipes_count") % rows.size()
	UiSkin.draw_header(self, Vector2(rx, ry), ("▾ " if recipes_open else "▸ ") + head, 20)
	# On keyboard and mouse the hint bar already names R (M+KB pass, owner 2026-12-03): the panel only says the header clicks.
	var hint := GameData.text("pot_recipes_hide" if recipes_open else "pot_recipes_show") % Bindings.label("inv_recipes", pad) if pad \
		else GameData.text("pot_recipes_hide_click" if recipes_open else "pot_recipes_show_click")
	draw_string(_font(), Vector2(rx, ry + 30), hint, HORIZONTAL_ALIGNMENT_LEFT, w, UiSkin.fs(14), UiSkin.DIM)
	var pv := pot_preview()
	var end_y := ry + 42
	if recipes_open:
		for e: Dictionary in book_layout():
			var r: Rect2 = e.rect
			end_y = r.end.y + 6
			match str(e.kind):
				"group":
					var folded := group_folded(str(e.group))
					var on: bool = cursor.area == "group" and str(cursor.key) == str(e.group)
					draw_style_box(UiSkin.box("panel_inset"), r)
					if on:
						draw_rect(r, UiSkin.FOCUS, false, 2.0)
					var gt := ("▸ " if folded else "▾ ") + GameData.text("recipe_group_" + str(e.group)) % int(e.count)
					draw_string(_font(), r.position + Vector2(10, 24), gt, HORIZONTAL_ALIGNMENT_LEFT, r.size.x - 20, UiSkin.fs(16), UiSkin.HEAD)
				"row":
					var row: Array = e.row
					var lit: bool = row[0] != "" and row[0] == pv.recipe
					if lit:
						draw_style_box(UiSkin.box("panel_inset"), r)
						draw_rect(Rect2(r.position, Vector2(4, r.size.y)), UiSkin.FOCUS)
						draw_rect(r, Color(UiSkin.FOCUS, 0.7), false, 1.5)
					var col := UiSkin.HEAD if lit else (UiSkin.DIM if row[2] else UiSkin.TEXT)
					(e.para as TextParagraph).draw(get_canvas_item(), r.position + Vector2(10, 5), col)
	var y := maxf(stoke_rect().end.y, end_y) + 14.0
	var line := TextParagraph.new()
	line.width = SIDE_RECT.size.x - 64
	line.add_string(pv.text, _font(), UiSkin.fs(18))
	var lb := Rect2(SIDE_ORIGIN.x, y, SIDE_RECT.size.x - 40, line.get_size().y + 20)
	draw_style_box(UiSkin.box("panel_inset"), lb)
	line.draw(get_canvas_item(), lb.position + Vector2(12, 10), UiSkin.HEAD if pv.recipe != "" else UiSkin.DIM)

## The open book laid out: [{kind: "group", group, count, rect} or {kind: "row", group, row, para, rect}], top to bottom.
## A folded group keeps its header; "none yet" and "N more to find" are rows of no group.
func book_layout() -> Array:
	var rx := SIDE_ORIGIN.x + CharacterState.POT.x * C + 28
	var w := SIDE_RECT.end.x - 20 - rx
	var ry := SIDE_ORIGIN.y + 18 + 42
	var out: Array = []
	var all := recipe_rows()
	var extra: Array = []
	if all.is_empty():
		extra.append(["", GameData.text("pot_recipes_none"), true, ""])
	var left := recipes_to_find()
	if left > 0:
		extra.append(["", GameData.text("pot_recipes_more") % left, true, ""])
	for g in recipe_groups():
		var rows := recipe_rows(g)
		var hr := Rect2(rx - 6, ry, w + 6, 34)
		out.append({"kind": "group", "group": g, "count": rows.size(), "rect": hr})
		ry += 40
		if group_folded(g):
			continue
		for row: Array in rows:
			ry = _book_row(out, row, g, rx, ry, w)
	for row: Array in extra:
		ry = _book_row(out, row, "", rx, ry, w)
	return out

func _book_row(out: Array, row: Array, g: String, rx: float, ry: float, w: float) -> float:
	var para := TextParagraph.new()
	para.width = w - 14
	para.add_string(row[1], _font(), UiSkin.fs(15))
	var h := para.get_size().y
	out.append({"kind": "row", "group": g, "row": row, "para": para, "rect": Rect2(rx - 6, ry, w + 6, h + 10)})
	return ry + h + 14

## A recipe group's header as laid out (an empty rect when the book is folded).
func group_rect(g: String) -> Rect2:
	if not recipes_open:
		return Rect2()
	for e: Dictionary in book_layout():
		if e.kind == "group" and e.group == g:
			return e.rect
	return Rect2()

## The recipe book's header (a click folds the list open or shut).
func recipes_header_rect() -> Rect2:
	var rx := SIDE_ORIGIN.x + CharacterState.POT.x * C + 28
	return Rect2(rx - 6, SIDE_ORIGIN.y + 4, SIDE_RECT.end.x - 14 - rx, 50)

func toggle_recipes() -> void:
	recipes_open = not recipes_open
	sound("ui_select")
	_build_nodes()
	if cursor.area == "group" and not recipes_open:
		cursor = {"area": "stoke", "key": "stoke"}
		_remember()
	queue_redraw()

## M4f: data/items/recipes.json (each Hearth-Pot recipe's name key, group and order; the groups' order).
static var _recipe_db := {}

static func recipe_db() -> Dictionary:
	if _recipe_db.is_empty():
		var d: Variant = JSON.parse_string(FileAccess.get_file_as_string("res://data/items/recipes.json"))
		_recipe_db = d if d is Dictionary else {"groups": [], "recipes": {}}
	return _recipe_db

static func recipe_groups() -> Array[String]:
	var out: Array[String] = []
	for g: Variant in recipe_db().get("groups", []):
		out.append(str(g))
	return out

func group_folded(g: String) -> bool:
	return state().ui_folds.has(g)

## Folds or opens one recipe group (X or A on its header, or a click). Saved with the hero.
func toggle_group(g: String) -> void:
	if not recipe_groups().has(g):
		return
	if state().ui_folds.has(g):
		state().ui_folds.erase(g)
	else:
		state().ui_folds.append(g)
	sound("ui_select")
	_build_nodes()
	queue_redraw()

## The found recipes and Forgings: [recipe id ("" for a Forging row), text, dim?, group], the Hearth-Pot's in the data's
## order, then the Forgings in the order found. `group` "" lists every group. Pierce and Recast (later) are not listed
## (owner 2026-12-01: only what has been found).
func recipe_rows(group := "") -> Array:
	return recipe_rows_for(state(), group)

## recipe_rows for any hero (the Journal's Recipes page shares it).
static func recipe_rows_for(st: CharacterState, group := "") -> Array:
	var rows: Array = []
	var recs: Dictionary = recipe_db().get("recipes", {})
	if group == "" or group == "hearth_pot":
		var ids: Array = recs.keys()
		ids.sort_custom(func(a: String, b: String) -> bool: return int(recs[a].get("order", 0)) < int(recs[b].get("order", 0)))
		for r: String in ids:
			if st.recipes_known.has(r) and str(recs[r].get("group", "hearth_pot")) == "hearth_pot":
				rows.append([r, GameData.text(str(recs[r].get("name", "recipe_" + r))), false, "hearth_pot"])
	if group == "" or group == "forgings":
		for f: String in st.forgings_known:
			var fd: Dictionary = GameData.items().forgings[f]
			var order: Array[String] = []
			for c: String in fd.order:
				order.append(GameData.text("cinder_" + c))
			rows.append(["", GameData.text("recipe_forging") % [GameData.text("forging_" + f), " → ".join(order)], false, "forgings"])
	return rows

## Recipes and Forgings in the game not found yet (story recipes, quest_only, are never counted).
func recipes_to_find() -> int:
	return recipes_to_find_for(state())

static func recipes_to_find_for(st: CharacterState) -> int:
	var known := st.forgings_known.size()
	var total := 0
	var recs: Dictionary = recipe_db().get("recipes", {})
	for r: String in recs:
		if recs[r].get("quest_only", false):
			continue
		total += 1
		if st.recipes_known.has(r):
			known += 1
	return total + (GameData.items().forgings as Dictionary).size() - known

## What Stoke would do with the pot as it is: {"recipe": the matched recipe id or "", "text": the line to show}. Pure:
## HearthPot.match_recipe only names a result for the deterministic recipes; Thaw's is rolled on Stoke, so it says
## "a random roll" and reveals nothing (D12). M4f (QUESTS_PLAN §6 rule 3): a mix that makes a recipe the hero has not
## found says "Stoke to find out" and lights nothing.
func pot_preview() -> Dictionary:
	var contents := state().pot.items()
	if contents.is_empty():
		return {"recipe": "", "text": GameData.text("pot_gives_empty")}
	var m := HearthPot.match_recipe(contents)
	if m.is_empty():
		var why := HearthPot.thaw_problem(contents)
		return {"recipe": "", "text": GameData.text("msg_thaw_" + why) if why != "" else GameData.text("pot_gives_none")}
	if not state().recipes_known.has(str(m.recipe)):
		return {"recipe": "", "text": GameData.text("pot_gives_unknown")}
	if str(m.recipe) == "thaw":
		return {"recipe": "thaw", "text": GameData.text("pot_gives") % GameData.text("pot_gives_random")}
	return {"recipe": str(m.recipe), "text": GameData.text("pot_gives") % (m.out as Item).display_name()}

func _draw_grid(area: String) -> void:
	var g := grid(area)
	if g == null:
		return
	if area == "side" and side == "materials":
		_draw_materials()
		return
	var c := cs(area)
	# Owner playtest 2026-11-30: the backing and the lines come from the same origin and pitch as the items (cell_rect),
	# never from a texture's own border (the textured inset's stitched band sat inside the grid and read as lines the
	# items straddled). A flat, exact backing; a rim on the grid's edge.
	var lines := grid_lines(area)
	var whole := Rect2(Vector2(lines.x[0], lines.y[0]), Vector2(lines.x[-1] - lines.x[0], lines.y[-1] - lines.y[0]))
	draw_rect(whole, Color(0.02, 0.028, 0.033, 0.96))
	# Each line exactly one screen pixel wide, starting on a whole pixel (the cells' edges): every line equally crisp.
	var one := px()
	for x: float in lines.x:
		draw_rect(Rect2(x, whole.position.y, one, whole.size.y), Color(UiSkin.IRON, 0.7))
	for y: float in lines.y:
		draw_rect(Rect2(whole.position.x, y, whole.size.x, one), Color(UiSkin.IRON, 0.7))
	draw_rect(whole.grow(1), Color(UiSkin.IRON, 0.9), false, 2.0)
	for e: Dictionary in g.entries():
		var it: Item = e.item
		_frame(item_rect(area, it), it)

## The x and y positions of a grid's cell lines: exactly the edges of its cell_rect()s (so items sit between them).
func grid_lines(area: String) -> Dictionary:
	var g := grid(area)
	var xs: Array[float] = []
	var ys: Array[float] = []
	if g == null:
		return {"x": xs, "y": ys}
	for x in g.width:
		xs.append(cell_rect(area, Vector2i(x, 0)).position.x)
	xs.append(cell_rect(area, Vector2i(g.width - 1, 0)).end.x)
	for y in g.height:
		ys.append(cell_rect(area, Vector2i(0, y)).position.y)
	ys.append(cell_rect(area, Vector2i(0, g.height - 1)).end.y)
	return {"x": xs, "y": ys}

## The material tab: each material's slot with its icon and count (empty slots dim).
func _draw_materials() -> void:
	var sh := shared()
	var keys := SharedStash.material_keys()
	for i in keys.size():
		var cell := Vector2i(i % MAT_COLS, i / MAT_COLS)
		var r := cell_rect("side", cell)
		var n := sh.count(keys[i]) if sh else 0
		UiSkin.draw_slot(self, r)
		var it := SharedStash.item_for(keys[i])
		if it:
			ItemIcons.draw(self, it, r.grow(-10))
		else:
			draw_rect(Rect2(r.position + Vector2(20, 12), Vector2(24, 40)), Color(0.55, 0.75, 0.95, 0.8))
		if n == 0:
			draw_rect(r.grow(-2), Color(0.03, 0.04, 0.05, 0.72))
		if n > 0:
			_text(r.position + Vector2(5, C - 6), str(n), UiSkin.HEAD, 15)
	# The focused slot's name under the grid (§5.6), then the tab's help.
	if cursor.area == "side":
		var fk := material_key(cursor.key)
		var fit := SharedStash.item_for(fk) if fk != "" else null
		if fit:
			var n := sh.count(fk) if sh else 0
			UiSkin.draw_header(self, SIDE_ORIGIN + Vector2(0, 3 * C + 34), "%s  ·  %d" % [fit.display_name().replace(" (%d)" % fit.count, ""), n], 20)
	var help := TextParagraph.new()
	help.width = SIDE_RECT.size.x - 40
	help.add_string(GameData.text("materials_help"), _font(), UiSkin.fs(15))
	help.draw(get_canvas_item(), SIDE_ORIGIN + Vector2(0, 3 * C + 50), UiSkin.DIM)

## Zone D: Life, Warmth, Defence, the four resistances and the loot filter.
func _draw_status(st: CharacterState) -> void:
	var cells: Array = [
		[GameData.text("stat_life"), str(int(st.max_life()))],
		[GameData.text("resource_warmth"), str(int(st.max_warmth()))],
		[GameData.text("stat_defence"), GameData.text("inv_defence_stops") % [int(st.defence()), int(round(100.0 * Rules.defence_reduction(st.defence(), st.level)))]],
	]
	for r: String in ["fire", "cold", "blood", "rot"]:
		cells.append([GameData.text("res_" + r), "%d%%" % int(st.mod(r + "_resist") + st.mod("all_resist"))])
	cells.append([GameData.text("opt_filter"), GameData.text("filter_" + st.filter)])
	# Each cell as wide as its text; at a bigger text size the strip shrinks its type until the cells fit (S10: no overlap).
	var room := STATUS_RECT.size.x - 56.0
	var k := 1.0
	var widths: Array[float] = []
	for i in 10:
		widths.clear()
		var total := 0.0
		for c: Array in cells:
			var w := maxf(UiSkin.text_width(c[0], int(UiSkin.fs(16) * k)), UiSkin.header_font().get_string_size(c[1], HORIZONTAL_ALIGNMENT_LEFT, -1, int(UiSkin.fs(28) * k)).x) + 34.0 * k
			widths.append(w)
			total += w
		if total <= room:
			var spare := (room - total) / cells.size()
			for j in widths.size():
				widths[j] += spare
			break
		k *= 0.92
	status_rects.clear()
	var x := STATUS_RECT.position.x + 28
	for i in cells.size():
		_text(Vector2(x, STATUS_RECT.position.y + 38), cells[i][0], UiSkin.DIM, int(UiSkin.fs(16) * k))
		UiSkin.draw_header(self, Vector2(x, STATUS_RECT.position.y + 78), cells[i][1], int(UiSkin.fs(28) * k), UiSkin.HEAD)
		status_rects.append(Rect2(Vector2(x, STATUS_RECT.position.y + 14), Vector2(widths[i] - 34.0 * k, 72)))
		x += widths[i]

## Zone C's item: the held one, else the one under the cursor (on the material tab, also an empty slot's material, so
## the card can say none is stored).
func card_item() -> Item:
	if held:
		return held
	var it := cursor_item()
	if it == null and cursor.area == "side" and side == "materials":
		var k := material_key(cursor.key)
		it = SharedStash.item_for(k) if k != "" else null
		if it:
			it.count = 0
	return it

## Holding a Cinder over a host whose last empty socket it fills: the Forging that would form, if already known; else "".
func forging_preview() -> String:
	if held == null or held.kind != "cinder":
		return ""
	var host := cursor_item()
	if host == null or not host.is_equipment() or host.empty_sockets() != 1:
		return ""
	var probe := Item.from_dict(host.to_dict())
	probe.socketed.append(held)
	var f := Forging.match_forging(probe)
	return f if f != "" and state().forgings_known.has(f) else ""

## What the card shows under the item (nothing since S4: the compare view replaces the always-on comparison).
func draw_card_extra(ci: ItemCard, it: Item, y: float) -> float:
	if held == null and cursor.area == "side" and side == "materials" and shared():
		var n := shared().count(material_key(cursor.key))
		return ci._para(GameData.text("card_stored") % [n, SharedStash.MATERIAL_MAX], 18, UiSkin.TEXT if n > 0 else UiSkin.DIM, ItemCard.PAD, y + 4) + 8.0
	return y

# --- Compare (S4, UI_OVERHAUL_SPEC §6) --------------------------------------------------------------

func set_compare(on: bool) -> void:
	if on != compare:
		compare = on
		sound("ui_tab")
	queue_redraw()

func toggle_compare() -> void:
	set_compare(not compare)

## The item compare shows: the held one, else the one under the cursor, when it can be worn and is not on the doll
## (with an item held over a doll slot, the held item against that slot); null when there is nothing to compare.
func compare_subject() -> Item:
	var it := held if held else cursor_item()
	if it == null or not it.is_equipment():
		return null
	if held == null and cursor.area == "doll":
		return null
	return it

## The doll slot `it` is compared with (and A / X equip into while compare is on): the hovered doll slot when holding
## it over one it fits; for a ring the one chosen with RS, else the empty ring slot, else the left; else its slot.
func compare_slot(it: Item) -> String:
	if held == it and cursor.area == "doll" and state().slot_for(it).has(cursor.key):
		return cursor.key
	var s: String = it.base().slot
	if s == "ring":
		if _ring_choice != "":
			return _ring_choice
		var eq := state().equipment
		return "ring_r" if eq.has("ring_l") and not eq.has("ring_r") else "ring_l"
	return s

## What wearing `it` in `slot` takes off: [the slot's item or null] and, for a two-handed weapon, the off-hand (D4);
## for an off-hand under a two-handed weapon, that weapon.
func compare_removed(it: Item, slot: String) -> Array:
	var eq := state().equipment
	var out: Array = [eq.get(slot, null)]
	if it.base().get("two_handed", false) and eq.has("off_hand"):
		out.append(eq.off_hand)
	elif slot == "off_hand" and eq.has("main_hand") and (eq.main_hand as Item).base().get("two_handed", false):
		out.append(eq.main_hand)
	return out

## RS left / right (or a click on a ring tab): compare with the left or right ring.
func choose_ring(step: int) -> void:
	var it := compare_subject()
	if it == null or it.base().slot != "ring":
		return
	var want := "ring_l" if step < 0 else "ring_r"
	if want != _ring_choice:
		_ring_choice = want
		sound("ui_tab")
	queue_redraw()

## Everything the card's compare view draws, or {} when compare is off or there is nothing to compare.
func compare_view() -> Dictionary:
	if not compare:
		return {}
	var it := compare_subject()
	if it == null:
		return {}
	var slot := compare_slot(it)
	var removed := compare_removed(it, slot)
	return {"item": it, "slot": slot, "removed": removed, "rows": CompareTable.rows(it, removed), "totals": CompareTable.totals(state(), it, removed)}

## Where the compared item is, for the card's "Selected" header.
func subject_place() -> String:
	if held:
		return GameData.text("cmp_in_hand")
	if cursor.area == "pack":
		return GameData.text("panel_backpack")
	return panel_name(side)

## A left click on the card: the compare chip or a ring tab. Returns true if it hit one.
func card_click(p: Vector2) -> bool:
	var local := p - card.position
	if card.chip_rect.has_point(local):
		toggle_compare()
		return true
	for s: String in card.ring_tabs:
		if (card.ring_tabs[s] as Rect2).has_point(local):
			choose_ring(-1 if s == "ring_l" else 1)
			return true
	return false

# --- Hints (the menu's hint bar draws them from the live bindings) ------------------------------------

## The contextual actions for what is under the cursor (at most 6): [action(s), text(, mouse label)].
func hints() -> Array:
	var h: Array = []
	if world == null:
		return h
	var it := cursor_item()
	var t := func(id: String) -> String: return GameData.text(id)
	if held:
		if cursor.area == "side" and in_vendor():
			h.append(["inv_select", t.call("hint_sell"), "LMB"])
		elif held.is_socketable() and it and it.is_equipment() and it.empty_sockets() > 0:
			h.append(["inv_select", t.call("hint_socket"), "LMB"])
		elif cursor.area == "doll":
			h.append(["inv_select", t.call("hint_equip"), "LMB"])
		else:
			h.append(["inv_select", t.call("hint_place"), "LMB"])
		if _pad():
			h.append(["inv_quick", t.call("hint_drop")])
		else:
			h.append(["inv_quick", t.call("hint_put_back"), "RMB"])   # a right click puts it back, never throws it down
		h.append(_drop_hint())
	else:
		match cursor.area:
			"stoke":
				h.append(["inv_select", t.call("hint_stoke"), "LMB"])
			"group":
				h.append(["inv_quick", t.call("hint_group_open" if group_folded(str(cursor.key)) else "hint_group_fold"), "LMB"])
			"doll":
				if it:
					h.append(["inv_select", t.call("hint_take_off"), "LMB"])
					h.append(["inv_quick", t.call("hint_to_backpack"), "RMB"])
					if not _pad():
						h.append(_drop_hint())   # G twice still drops worn gear; a hold of X does not (owner 2026-12-03)
			"pack", "side":
				if it:
					if cursor.area == "side" and side == "buyback":
						h.append(["inv_select", t.call("hint_buy_back"), "LMB"])
					elif cursor.area == "side" and side == "shop":
						h.append(["inv_select", t.call("hint_buy"), "LMB"])
					else:
						h.append(["inv_select", t.call("hint_pick_up"), "LMB"])
					var q := _quick_hint(it)
					if q != "":
						h.append(["inv_quick", t.call(q), "RMB"])
					if it.kind == "potion" and not (cursor.area == "side" and in_vendor()):
						h.append(["inv_use", t.call("hint_drink")])
					if droppable_at_cursor():
						h.append(_drop_hint())
	if compare and not held and cursor.area == "pack" and it and it.is_equipment():
		h[0] = ["inv_select", GameData.text("hint_equip_to") % GameData.text("slot_" + compare_slot(it)), "LMB"]
		if h.size() > 1 and str(h[1][0]) == "inv_quick":
			h[1] = ["inv_quick", GameData.text("hint_quick_equip"), "RMB"]
	if compare and compare_subject() and compare_subject().base().slot == "ring":
		h.append([["menu_ring_left", "menu_ring_right"], GameData.text("hint_other_ring")])
	if not held and side == "pot" and not h.any(func(e: Array) -> bool: return str(e[0]) == "inv_use"):
		h.append(["inv_use", t.call("hint_stoke")])
	if side == "pot":
		h.append(["inv_recipes", t.call("hint_recipes_hide" if recipes_open else "hint_recipes")])
	elif in_vendor():
		h.append(["inv_use", t.call("panel_pot")])
	if sides.has("shop"):
		h.append([["inv_prev_panel", "inv_next_panel"], t.call("hint_shop_pair")])
	elif sides.size() > 1:
		h.append([["inv_prev_panel", "inv_next_panel"], t.call("hint_side_panel")])
	return h.slice(0, 6)

## The drop's hint: hold X on a pad, G on the keyboard.
func _drop_hint() -> Array:
	if _pad():
		return ["inv_quick", GameData.text("hint_drop_feet_hold")]
	return ["inv_drop", GameData.text("hint_drop_feet")]

## What X does to the item under the cursor ("" for nothing).
func _quick_hint(it: Item) -> String:
	if cursor.area == "side":
		if side == "shop":
			return "hint_quick_buy"
		if side == "buyback":
			return "hint_buy_back"
		return "hint_to_backpack"
	match side:
		"shop", "buyback": return "hint_sell"
		"stash", "shared_1", "shared_2", "shared_3": return "hint_stash"
		"materials": return "hint_stash" if SharedStash.key_for(it) != "" else ""
	if it.is_equipment():
		return "hint_equip"
	if side == "pot" and (it.is_socketable() or it.kind == "frozen" or it.kind == "tinder"):
		return "hint_to_pot"
	if it.kind == "potion":
		return "hint_drink"
	return ""

## The inventory's global hints: Scroll while the card is taller than its panel (the compare toggle joins them in S4).
func global_hints() -> Array:
	var g: Array = []
	if compare:
		g.append(["menu_compare", GameData.text("hint_compare_off")])
	elif compare_subject():
		g.append(["menu_compare", GameData.text("hint_compare")])
	if card and card.max_scroll() > 0.0:
		g.append([["menu_scroll_up", "menu_scroll_down"], GameData.text("hint_scroll"), "Wheel"])
	g.append(["inv_sort", GameData.text("hint_sort")])
	return g


## Item-local values only: this is not a prediction of skill DPS or a two-hand loadout swap.
static func comparison_deltas(candidate: Item, worn: Item) -> Dictionary:
	var stats := candidate.mods()
	var old := worn.mods() if worn else {}
	var dmg := candidate.weapon_damage() * (1.0 + candidate.enhanced_damage() * 0.01)
	var old_dmg := worn.weapon_damage() * (1.0 + worn.enhanced_damage() * 0.01) if worn else Vector2.ZERO
	for key: String in old:
		stats[key] = float(stats.get(key, 0)) - float(old[key])
	for key: String in stats.keys():
		if is_zero_approx(float(stats[key])):
			stats.erase(key)
	if not dmg.is_equal_approx(old_dmg):
		stats["weapon_min"] = snappedf(dmg.x - old_dmg.x, 0.01)
		stats["weapon_max"] = snappedf(dmg.y - old_dmg.y, 0.01)
	return stats
