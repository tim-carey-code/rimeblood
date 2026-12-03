extends "res://tools/tests/test_base.gd"
## The arena loads with a baked navmesh; the player moves by stick (camera-relative) or by clicking and
## holding the left mouse button (Diablo IV's layout: no WASD), faces with the right stick and the mouse,
## and walks to a clicked point around the wall at z = -18 on the navmesh. Run:
##   godot --headless --audio-driver Dummy --fixed-fps 60 --path . res://tools/tests/test_movement.tscn

func run() -> void:
	# The input map as saved in project.godot by tools/setup_input.gd (the test strips joypad events from the
	# live InputMap): R3 is target lock and nothing else; B cancels in menus.
	var r3 := 0
	var r3_lock := false
	var wasd := 0
	var b_cancels := false
	for prop in ProjectSettings.get_property_list():
		var pname: String = prop.name
		if not pname.begins_with("input/"):
			continue
		var action := pname.trim_prefix("input/")
		for e: InputEvent in ProjectSettings.get_setting(pname).events:
			# In play R3 is the lock alone; the inventory's drop (inv_drop, menus own the buttons while open) shares it.
			if e is InputEventJoypadButton and e.button_index == JOY_BUTTON_RIGHT_STICK and not action.begins_with("inv_"):
				r3 += 1
				r3_lock = action == "lock"
			if action == "ui_cancel" and e is InputEventJoypadButton and e.button_index == JOY_BUTTON_B:
				b_cancels = true
			if e is InputEventKey and [KEY_W, KEY_A, KEY_S, KEY_D].has(e.physical_keycode):
				wasd += 1
	check(r3 == 1 and r3_lock, "R3 is bound once in play, to target lock (the inventory's drop shares it)")
	check(b_cancels, "gamepad B is a ui_cancel button")
	check(wasd == 0, "no action uses W, A, S or D (click-to-move replaced WASD)")
	var expect := {"skill_1": [JOY_BUTTON_X, MOUSE_BUTTON_RIGHT], "skill_2": [JOY_BUTTON_Y, KEY_1], "skill_3": [JOY_BUTTON_RIGHT_SHOULDER, KEY_2],
		"skill_4": [JOY_AXIS_TRIGGER_LEFT, KEY_3], "skill_5": [JOY_AXIS_TRIGGER_RIGHT, KEY_4], "dodge": [JOY_BUTTON_B, KEY_SPACE],
		"drink": [JOY_BUTTON_LEFT_SHOULDER, KEY_Q], "lock": [JOY_BUTTON_RIGHT_STICK, MOUSE_BUTTON_MIDDLE], "basic_attack": [JOY_BUTTON_A],
		"stand_still": [KEY_SHIFT], "move_click": [MOUSE_BUTTON_LEFT], "zoom_toggle": [JOY_BUTTON_LEFT_STICK, KEY_V]}
	var layout_ok := true
	for action: String in expect:
		var codes: Array = []
		for e: InputEvent in ProjectSettings.get_setting("input/" + action).events:
			if e is InputEventJoypadButton: codes.append(e.button_index)
			elif e is InputEventJoypadMotion: codes.append(e.axis)
			elif e is InputEventMouseButton: codes.append(e.button_index)
			elif e is InputEventKey: codes.append(e.physical_keycode)
		if codes != expect[action]:
			layout_ok = false
			print("  layout: %s is %s, expected %s" % [action, str(codes), str(expect[action])])
	check(layout_ok, "the input map is the owner's Diablo IV layout (gamepad and keyboard/mouse)")
	var arena := await make_arena()
	var p := arena.player
	var rig := arena.rig
	var nm := arena.nav_region.navigation_mesh
	check(nm.get_polygon_count() > 50, "the arena's navmesh is baked (%d polygons)" % nm.get_polygon_count())
	check(arena.is_navigation_ready(), "the navigation map has the arena region")

	# Left stick right: the player moves screen-right on the ground.
	var start := p.global_position
	Input.action_press("move_right", 1.0)
	await frames(60)
	Input.action_release("move_right")
	var moved := p.global_position - start
	check(moved.dot(rig.ground_right()) > 4.0, "stick right moves the player screen-right (%.2f m in 1 s)" % moved.dot(rig.ground_right()))
	check(absf(moved.dot(rig.ground_forward())) < 0.5, "stick right does not drift screen-up (%.2f m)" % moved.dot(rig.ground_forward()))
	check(p.facing.dot(rig.ground_right()) > 0.9, "without aim input the player faces where it walks")

	# Real key events: holding D no longer moves the hero (no WASD).
	start = p.global_position
	var key := InputEventKey.new()
	key.physical_keycode = KEY_D
	key.pressed = true
	Input.parse_input_event(key)
	await frames(30)
	var key_up := key.duplicate()
	key_up.pressed = false
	Input.parse_input_event(key_up)
	await frames(1)
	check(p.global_position.distance_to(start) < 0.05, "holding the D key does not move the hero (%.2f m)" % p.global_position.distance_to(start))

	# Left stick up: the player moves screen-up.
	start = p.global_position
	Input.action_press("move_up", 1.0)
	await frames(30)
	Input.action_release("move_up")
	moved = p.global_position - start
	check(moved.dot(rig.ground_forward()) > 2.0, "stick up moves the player screen-up (%.2f m in 0.5 s)" % moved.dot(rig.ground_forward()))

	# Right stick left: facing turns screen-left without moving.
	start = p.global_position
	Input.action_press("aim_left", 1.0)
	await frames(30)
	Input.action_release("aim_left")
	check(p.facing.dot(-rig.ground_right()) > 0.95, "right stick left faces screen-left")
	check(p.global_position.distance_to(start) < 0.05, "the right stick does not move the player")

	# Click behind the wall at z = -18: the player walks round it on the navmesh.
	p.global_position = Vector3(0, 0, -8)
	p.reset_physics_interpolation()
	await frames(3)
	rig.snap()
	await get_tree().process_frame
	var target := Vector3(0, 0, -24)
	var screen := rig.camera.unproject_position(target)
	var hit := p.screen_to_nav_point(screen)
	var flat_off := Vector2(hit.x - target.x, hit.z - target.z).length()
	check(flat_off < 0.3, "a click's ray lands on the clicked ground point (off by %.2f m)" % flat_off)
	var press := InputEventMouseButton.new()
	press.button_index = MOUSE_BUTTON_LEFT
	press.pressed = true
	press.position = screen
	Input.parse_input_event(press)
	await frames(2)
	var release := press.duplicate()
	release.pressed = false
	Input.parse_input_event(release)
	check(p.path.size() > 2, "the click-move path bends round the wall (%d points)" % p.path.size())
	var travelled := 0.0
	var last := p.global_position
	var crossed_wall := false
	var arrived := false
	for i in 600:
		await frames(1)
		travelled += last.distance_to(p.global_position)
		last = p.global_position
		if absf(last.x) < 7.5 and absf(last.z + 18.0) < 0.5:
			crossed_wall = true
		if last.distance_to(target) < 0.6:
			arrived = true
			break
	check(arrived, "the player reaches the clicked point (%.2f m away)" % last.distance_to(target))
	check(not crossed_wall, "the player never walks through the wall")
	check(travelled > 17.0, "the walk is longer than the straight line (%.1f m vs 16 m)" % travelled)

	# The stick always wins over a click-move.
	p.move_to(Vector3(0, 0, -8))
	check(p.path.size() > 0, "a new click-move starts")
	Input.action_press("move_left", 1.0)
	await frames(2)
	Input.action_release("move_left")
	check(p.path.is_empty(), "moving the stick cancels the click-move")

	# Mouse aim: moving the cursor over a point to the player's screen-right turns the player that way.
	await frames(5)
	var aim_at := p.global_position + rig.ground_right() * 5.0
	var motion := InputEventMouseMotion.new()
	motion.position = rig.camera.unproject_position(aim_at)
	Input.parse_input_event(motion)
	await frames(30)
	check(p.facing.dot(rig.ground_right()) > 0.9, "the mouse cursor sets facing (dot %.2f)" % p.facing.dot(rig.ground_right()))

	# M0 review: the mouse kept facing only 1.5 s. Now the last device used owns facing, with no timer: after
	# 3 s with no input, the hero still faces the cursor.
	await frames(180)
	var cursor := p.cursor_point()
	var to_cursor := cursor - p.global_position
	to_cursor.y = 0.0
	check(p.device == Player.Device.KBM and p.facing.dot(to_cursor.normalized()) > 0.9,
			"after 3 s of walking the hero still faces the cursor (dot %.2f)" % p.facing.dot(to_cursor.normalized()))
	# A gamepad touch hands facing back to the sticks: with no aim, the hero faces where it walks.
	var pad := InputEventJoypadButton.new()
	pad.device = TEST_PAD                 # the tests' private pad (the hero ignores every other one in tests)
	pad.button_index = JOY_BUTTON_LEFT_SHOULDER
	pad.pressed = true
	Input.parse_input_event(pad)
	var pad_up := pad.duplicate()
	pad_up.pressed = false
	Input.parse_input_event(pad_up)
	await frames(2)
	check(p.device == Player.Device.PAD, "a gamepad button makes the gamepad the active device")
	Input.action_press("move_left", 1.0)
	await frames(30)
	Input.action_release("move_left")
	check(p.facing.dot(-rig.ground_right()) > 0.9, "on the gamepad, the hero faces where it walks (dot %.2f)" % p.facing.dot(-rig.ground_right()))

	# Diablo IV movement: holding the left mouse button keeps walking towards the cursor, and follows it.
	p.global_position = Vector3(0, 0, 4)
	p.reset_physics_interpolation()
	await frames(2)
	rig.snap()
	await get_tree().process_frame
	var goal_a := p.global_position + rig.ground_right() * 6.0
	var hold := InputEventMouseButton.new()
	hold.button_index = MOUSE_BUTTON_LEFT
	hold.pressed = true
	hold.position = rig.camera.unproject_position(goal_a)
	Input.parse_input_event(hold)
	await frames(30)
	var mid := p.global_position
	check((mid - Vector3(0, 0, 4)).dot(rig.ground_right()) > 1.5, "holding the left button walks towards the cursor (%.2f m)" % (mid - Vector3(0, 0, 4)).dot(rig.ground_right()))
	# The cursor moves (screen-up) while the button stays down: the hero turns and follows it.
	var goal_b := mid + rig.ground_forward() * 6.0
	var drag := InputEventMouseMotion.new()
	drag.position = rig.camera.unproject_position(goal_b)
	drag.button_mask = MOUSE_BUTTON_MASK_LEFT
	Input.parse_input_event(drag)
	await frames(45)
	check((p.global_position - mid).dot(rig.ground_forward()) > 1.5, "while held, the hero follows the cursor (%.2f m screen-up)" % (p.global_position - mid).dot(rig.ground_forward()))
	var up := hold.duplicate()
	up.pressed = false
	up.position = drag.position
	Input.parse_input_event(up)
	await frames(60)
	var stopped := p.global_position
	await frames(30)
	check(stopped.distance_to(p.global_position) < 0.05, "releasing the button: the hero stops once it arrives")

	await _close_view(arena)

func _act(action: String) -> void:
	var ev := InputEventAction.new()
	ev.action = action
	ev.pressed = true
	Input.parse_input_event(ev)
	await frames(2)
	var up := ev.duplicate()
	up.pressed = false
	Input.parse_input_event(up)
	await frames(2)

## How far the hero's chest is from the middle of the screen, as a share of the screen's height.
func _off_centre(arena: Arena, height: float) -> float:
	var cam := arena.rig.camera
	var size := cam.get_viewport().get_visible_rect().size
	var at := cam.unproject_position(arena.player.get_global_transform_interpolated().origin + Vector3(0, height, 0))
	return (at - size * 0.5).length() / size.y

## The close view (V / L3, Diablo IV style): eases in, stays on the hero, out again; the wheel; menus own the button.
func _close_view(arena: Arena) -> void:
	var rig := arena.rig
	var p := arena.player
	var cam := rig.camera
	var right_before := rig.ground_right()
	var far_d := cam.position.length()
	await _act("zoom_toggle")
	var mid := cam.position.length()
	check(rig.close and not rig.zoom_settled() and mid < far_d - 0.1 and mid > Tuning.camera_close_distance + 0.5,
		"the close view eases in, not a cut (%.1f m after a frame, from %.1f m)" % [mid, far_d])
	await get_tree().create_timer(Tuning.camera_zoom_time + 0.1).timeout
	var aim := rig.global_position + Vector3(0, Tuning.camera_close_aim_height, 0)
	check(rig.zoom_settled() and absf(cam.global_position.distance_to(aim) - Tuning.camera_close_distance) < 0.05,
		"in about %.2f s the camera is %.1f m from the hero's chest (Tuning.camera_close_distance)" % [Tuning.camera_zoom_time, cam.global_position.distance_to(aim)])
	check(is_equal_approx(rad_to_deg(-cam.rotation.x), Tuning.camera_close_pitch_deg), "the close view looks down at Tuning.camera_close_pitch_deg (%.1f deg)" % rad_to_deg(-cam.rotation.x))
	check(_off_centre(arena, Tuning.camera_close_aim_height) < 0.03, "the hero stays centred in the close view (%.3f of the screen off)" % _off_centre(arena, Tuning.camera_close_aim_height))
	check(rig.ground_right().is_equal_approx(right_before), "the ground directions (stick and click) are the same in the close view")
	# Walking keeps him centred.
	Input.action_press("move_right", 1.0)
	await frames(45)
	Input.action_release("move_right")
	await frames(30)
	check(_off_centre(arena, Tuning.camera_close_aim_height) < 0.05, "after a walk the hero is still centred (%.3f off)" % _off_centre(arena, Tuning.camera_close_aim_height))
	# A menu has the buttons: the press does nothing.
	p.input_locked = true
	await _act("zoom_toggle")
	p.input_locked = false
	check(rig.close, "while a menu has the buttons the zoom button does nothing")
	# Wheel in while close does nothing; wheel out eases back to the normal view at its old distance.
	var normal := Tuning.camera_distance
	await _act("zoom_in")
	check(rig.close and is_equal_approx(Tuning.camera_distance, normal), "wheel in while close leaves the view as it is (close %s, %.1f m, was %.1f m)" % [rig.close, Tuning.camera_distance, normal])
	await _act("zoom_out")
	await get_tree().create_timer(Tuning.camera_zoom_time + 0.1).timeout
	check(not rig.close and rig.zoom_settled() and is_equal_approx(Tuning.camera_distance, normal) and absf(cam.position.length() - normal) < 0.05,
		"wheel out while close eases back to the normal view (%.1f m)" % cam.position.length())
	# The wheel alone reaches the close view: notches in to the nearest wheel zoom, then one more.
	var notches := 0
	while Tuning.camera_distance > Tuning.camera_zoom_min + 0.01 and notches < 20:
		await _act("zoom_in")
		notches += 1
	check(not rig.close, "wheeling in to the nearest wheel zoom (%.1f m) is still the normal view" % Tuning.camera_distance)
	await _act("zoom_in")
	await get_tree().create_timer(Tuning.camera_zoom_time + 0.1).timeout
	var aim2 := rig.global_position + Vector3(0, Tuning.camera_close_aim_height, 0)
	check(rig.close and absf(cam.global_position.distance_to(aim2) - Tuning.camera_close_distance) < 0.05,
		"one more notch in eases into the close view, as close as V / L3 (%.1f m)" % cam.global_position.distance_to(aim2))
	await _act("zoom_out")
	await get_tree().create_timer(Tuning.camera_zoom_time + 0.1).timeout
	check(not rig.close and absf(cam.position.length() - Tuning.camera_zoom_min) < 0.05, "a notch out returns to the nearest wheel zoom (%.1f m)" % cam.position.length())
	Tuning.camera_distance = normal
	rig.apply_tuning()
	# The toggle again: in and back out, to the normal framing exactly.
	await _act("zoom_toggle")
	await get_tree().create_timer(Tuning.camera_zoom_time + 0.1).timeout
	await _act("zoom_toggle")
	await get_tree().create_timer(Tuning.camera_zoom_time + 0.1).timeout
	check(not rig.close and absf(cam.position.length() - normal) < 0.01 and is_equal_approx(rad_to_deg(-cam.rotation.x), Tuning.camera_pitch_deg),
		"the button again returns to the normal view (%.1f m, %.0f deg)" % [cam.position.length(), rad_to_deg(-cam.rotation.x)])
