extends "res://tools/tests/test_base.gd"
## N enemies spawn on the navmesh, chase the player round the obstacles, reach it, and the area burst removes
## every one (freed, with their navigation agents). Run:
##   godot --headless --audio-driver Dummy --fixed-fps 60 --path . res://tools/tests/test_enemies.tscn

const N := 24

func run() -> void:
	Tuning.enemy_health = 70.0
	var arena := await make_arena()
	var crowd := arena.crowd
	var p := arena.player
	var map := arena.get_world_3d().navigation_map
	crowd.respawn = false
	crowd.spawn_ring = Vector2(10.0, 18.0)
	crowd.set_preset("a")
	crowd.spawn(N)
	check(crowd.enemies.size() == N, "%d enemies spawn" % crowd.enemies.size())
	var on_mesh := 0
	var grounded := 0
	for e in crowd.enemies:
		var q := NavigationServer3D.map_get_closest_point(map, e.global_position)
		if Vector2(q.x - e.global_position.x, q.z - e.global_position.z).length() < 0.3:
			on_mesh += 1
		if absf(e.global_position.y) < 0.05:
			grounded += 1
	check(on_mesh == N, "every enemy spawns on the navmesh (%d of %d)" % [on_mesh, N])
	check(grounded == N, "every enemy stands on the floor, not on the navmesh's raised surface (%d of %d)" % [grounded, N])
	var refs: Array[Enemy] = crowd.enemies.duplicate()

	# They chase until every one is inside the burst radius and the front ones attack.
	var reached := false
	var attacking := 0
	var close := 0
	for i in 1200:
		await frames(1)
		close = 0
		attacking = 0
		for e in crowd.enemies:
			if e.global_position.distance_to(p.global_position) < Tuning.skill_radius - 0.5:
				close += 1
			if e.state == Enemy.State.ATTACK:
				attacking += 1
		if close == N and attacking >= 4:
			reached = true
			break
	check(reached, "all %d enemies reach the player (%d inside the burst radius, %d attacking)" % [N, close, attacking])
	var paths := 0
	for e in crowd.enemies:
		if e.anim_advances > 100:
			paths += 1
	check(paths == N, "every enemy animated while it chased (%d of %d)" % [paths, N])

	# The burst removes them.
	var bursts0 := arena.skill.bursts_played
	for i in 600:
		p.skill_requested = true
		await frames(1)
		if crowd.enemies.is_empty():
			break
	check(crowd.enemies.is_empty(), "the area burst removes every enemy (%d left)" % crowd.enemies.size())
	check(crowd.kills == N, "kills counted (%d)" % crowd.kills)
	check(arena.skill.bursts_played > bursts0, "the burst played its particles (%d bursts)" % (arena.skill.bursts_played - bursts0))
	await frames(2)
	var alive := 0
	for e in refs:
		if is_instance_valid(e):
			alive += 1
	check(alive == 0, "killed enemies are freed (%d still exist)" % alive)
