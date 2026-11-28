extends "res://tools/tests/test_base.gd"
## The arena's navmesh has no islands: every polygon is on the floor, outside every obstacle and reachable
## from the player's start. Spawn points are never inside an obstacle and always reachable. A click on an
## obstacle walks to the nearest reachable point on the player's side of it. Run:
##   godot --headless --audio-driver Dummy --fixed-fps 60 --path . res://tools/tests/test_navmesh.tscn

const BLOCK04 := Vector3(-28.0, 0.0, -24.0)   # 8 x 8 m, 3 m tall (tools/build_arena.gd)

var _space: PhysicsDirectSpaceState3D

## True if a point 0.9 m above `p` is inside any world collider (walls, blocks, pillars, the brazier).
func _inside_obstacle(p: Vector3) -> bool:
	var q := PhysicsPointQueryParameters3D.new()
	q.position = Vector3(p.x, 0.9, p.z)
	q.collision_mask = 1
	return not _space.intersect_point(q, 1).is_empty()

func _reachable(map: RID, from: Vector3, to: Vector3) -> bool:
	var path := NavigationServer3D.map_get_path(map, from, to, true)
	return path.size() > 0 and path[path.size() - 1].distance_to(to) < 0.5

func run() -> void:
	var arena := await make_arena()
	await frames(2)
	_space = arena.get_world_3d().direct_space_state
	var map := arena.get_world_3d().navigation_map
	var nm := arena.nav_region.navigation_mesh
	var verts := nm.get_vertices()
	var start := NavigationServer3D.map_get_closest_point(map, Vector3.ZERO)

	var raised := 0
	var inside := 0
	var unreachable := 0
	for i in nm.get_polygon_count():
		var c := Vector3.ZERO
		var poly := nm.get_polygon(i)
		for v in poly:
			c += verts[v]
		c /= poly.size()
		if c.y > 0.6:
			raised += 1
		if _inside_obstacle(c):
			inside += 1
		if not _reachable(map, start, c):
			unreachable += 1
	var n := nm.get_polygon_count()
	check(raised == 0, "no navmesh polygon on an obstacle top (%d of %d raised)" % [raised, n])
	check(inside == 0, "no navmesh polygon inside an obstacle (%d of %d)" % [inside, n])
	check(unreachable == 0, "every navmesh polygon is reachable from the player start (%d of %d not)" % [unreachable, n])
	var centre_q := NavigationServer3D.map_get_closest_point(map, BLOCK04)
	check(Vector2(centre_q.x - BLOCK04.x, centre_q.z - BLOCK04.z).length() > 4.0,
			"the closest navmesh point to a block's centre is outside the block (%s)" % centre_q)

	# 1,000 spawn points, from five player positions: never inside an obstacle, always reachable.
	var crowd := arena.crowd
	var bad_inside := 0
	var bad_reach := 0
	var spots := [Vector3.ZERO, Vector3(-28, 0, -14), Vector3(30, 0, 30), Vector3(-40, 0, 40), Vector3(10, 0, -40)]
	for spot: Vector3 in spots:
		arena.player.global_position = NavigationServer3D.map_get_closest_point(map, spot)
		var home := NavigationServer3D.map_get_closest_point(map, arena.player.global_position)
		for i in 200:
			var p := crowd.pick_spawn_point()
			if _inside_obstacle(p):
				bad_inside += 1
			if not _reachable(map, home, NavigationServer3D.map_get_closest_point(map, p)):
				bad_reach += 1
	check(bad_inside == 0, "1,000 spawn points: none inside an obstacle (%d)" % bad_inside)
	check(bad_reach == 0, "1,000 spawn points: all reachable from the player (%d not)" % bad_reach)

	# A click on Block04's top, with the player south of it, walks to the block's south edge.
	var p := arena.player
	p.global_position = Vector3(-28, 0, -13)
	p.reset_physics_interpolation()
	await frames(3)
	arena.rig.snap()
	await get_tree().process_frame
	var top := BLOCK04 + Vector3(0, 3.0, 0)
	var screen := arena.rig.camera.unproject_position(top)
	var goal := p.screen_to_nav_point(screen)
	check(goal != Vector3.INF and goal.z > -20.0 and goal.z < -18.5 and absf(goal.x + 28.0) < 1.0,
			"a click on an obstacle's top resolves to its edge on the player's side (%s)" % goal)
	check(p.move_to_screen_point(screen), "the click starts a walk")
	var far_side := false
	for i in 300:
		await frames(1)
		if p.global_position.z < -20.0:
			far_side = true
		if p.path.is_empty():
			break
	check(not far_side and p.global_position.distance_to(goal) < 0.6,
			"the player walks there without going round the obstacle (%.2f m from the goal)" % p.global_position.distance_to(goal))
	# A click on the block's west face (seen from the player at its west side) stops on the west side.
	p.global_position = Vector3(-38, 0, -24)
	p.reset_physics_interpolation()
	await frames(3)
	arena.rig.snap()
	await get_tree().process_frame
	goal = p.walkable_point_toward_player(Vector3(-32.0, 1.5, -24.0))
	check(goal.x < -32.0 and goal.x > -33.5, "a click on an obstacle's side resolves to that side (%s)" % goal)
