extends "res://tools/tests/test_base.gd"
## Shared by the M2 tests (look test): the square, built like the game builds it, never touching the owner's save
## (no load, no save). The M1 tests keep using test_base.gd unchanged.

## A real input event for an action (as a button makes), held for some frames.
func press(action: String, frames_held := 1) -> void:
	var down := InputEventAction.new()
	down.action = action
	down.pressed = true
	Input.parse_input_event(down)
	await frames(frames_held)
	var up := InputEventAction.new()
	up.action = action
	up.pressed = false
	Input.parse_input_event(up)
	await frames(1)

## The square without its own spawner (the test spawns), save off, hit-stop off, the Whiteout off.
func make_square(spawn := true) -> Square:
	Tuning.hit_stop = false
	Tuning.whiteout = false
	Tuning.combat_feel = true
	var sq: Square = load("res://scenes/main/square.tscn").instantiate()
	sq.auto_spawn = false
	sq.save_enabled = false
	sq.load_on_start = false
	add_child(sq)
	await sq.navigation_ready()
	if spawn:
		sq.reset_area()
	await frames(2)
	return sq

## Puts the hero on the navmesh nearest `at`, facing `face`.
func place_hero(world: GameWorld, at: Vector3, face := Vector3.FORWARD) -> void:
	var map := world.get_world_3d().navigation_map
	world.player.global_position = world.crowd.ground(NavigationServer3D.map_get_closest_point(map, at))
	world.player.reset_physics_interpolation()
	world.player.face_toward(face)
	world.rig.snap()

func near(a: float, b: float, eps := 0.001) -> bool:
	return absf(a - b) <= eps

func near_color(a: Color, b: Color, eps := 0.01) -> bool:
	return absf(a.r - b.r) <= eps and absf(a.g - b.g) <= eps and absf(a.b - b.b) <= eps
