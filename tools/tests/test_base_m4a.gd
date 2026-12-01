extends "res://tools/tests/test_base_m2.gd"
## Shared by the M4a tests (the world): the Overworld as the game builds it, a new hero, never touching the owner's
## save unless a test gives it a user://test_* path. Frame-time helpers for the edge test.

var frame_us: Array[int] = []         ## wall time of each frame while recording (microseconds)
var recording := false
var _last_us := 0

func _process(_delta: float) -> void:
	var now := Time.get_ticks_usec()
	if recording and _last_us > 0:
		frame_us.append(now - _last_us)
	_last_us = now

## The world with a new hero (or the hero saved at `save_path`), hit-stop off, the Whiteout off.
func make_world(save_path := "", load_save := false) -> Overworld:
	Tuning.hit_stop = false
	Tuning.whiteout = false
	Tuning.combat_feel = true
	var w: Overworld = load("res://scenes/main/world.tscn").instantiate()
	w.save_enabled = save_path != ""
	w.load_on_start = load_save
	w.save_path = save_path if save_path != "" else "user://test_unused.json"
	add_child(w)
	for i in 600:
		if w.ready_done:
			break
		await frames(1)
	await frames(2)
	return w

## Walks the hero to `to` along the navmesh (click-to-move), up to `limit_s` seconds of game time. True if he got
## within `stop` metres.
func walk_to(w: Overworld, to: Vector3, stop := 1.5, limit_s := 60.0) -> bool:
	var t := 0.0
	var repath := 0.0
	while t < limit_s:
		if Vector2(w.player.global_position.x - to.x, w.player.global_position.z - to.z).length() <= stop:
			return true
		repath -= 1.0 / 60.0
		if repath <= 0.0 or w.player.path.is_empty():
			repath = 1.0
			w.player.move_to(NavigationServer3D.map_get_closest_point(w.get_world_3d().navigation_map, to))
		await frames(1)
		t += 1.0 / 60.0
	return false

## Where a hero touching a waypoint stands: in the gap between two of its ring stones, 2.3 m from its carved stone
## (both solid since the owner's 2026-11-30 walk-through fix; the touch reach is Overworld.WAYPOINT_TOUCH, 3.2 m).
static func waypoint_spot(centre: Vector3) -> Vector3:
	return centre + Vector3(cos(TAU / 10.0), 0.0, sin(TAU / 10.0)) * 2.3

## A path on the navigation map from a to b that ends within 0.6 m of b's nearest navmesh point.
func reachable(w: Node3D, a: Vector3, b: Vector3) -> bool:
	var map := w.get_world_3d().navigation_map
	var qa := NavigationServer3D.map_get_closest_point(map, a)
	var qb := NavigationServer3D.map_get_closest_point(map, b)
	if Vector2(qb.x - b.x, qb.z - b.z).length() > 1.0:
		return false
	var path := NavigationServer3D.map_get_path(map, qa, qb, true)
	return path.size() > 0 and path[path.size() - 1].distance_to(qb) < 0.6
