extends "res://tools/tests/test_base.gd"
## The arena loads with a baked navmesh; the player moves by stick (camera-relative), faces with the right
## stick and the mouse, and walks to a clicked point around the wall at z = -18 on the navmesh. Run:
##   godot --headless --audio-driver Dummy --fixed-fps 60 --path . res://tools/tests/test_movement.tscn

func run() -> void:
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
