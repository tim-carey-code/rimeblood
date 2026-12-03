extends "res://tools/tests/test_base_m4a.gd"
## Holding the left mouse button to walk (Diablo IV's layout), in the real world with real mouse events, the cursor
## held still on the screen as a player holds it (the camera follows the hero, so the ground under it moves on).
## The owner's playtest, 2026-12-03: holding close in front of the hero stuttered, and holding over Saltwick's gate
## (out to Drift Road and back) bounced him off an invisible wall. See Player._tick_hold and Player.move_to.
## Checks:
## - a cursor held 1 to 5 m ahead walks the hero at full speed with no stops (the camera's follow lag once made a near
##   cursor look reached);
## - a cursor held in the dead zone round the hero does not move him;
## - letting go of a hold stops him; a quick click walks to the clicked point and stops there;
## - a held walk crosses every open zone edge both ways (Saltwick's gate, Drift Road's bridge, the Frostgate pass) and
##   never steps back.
## Run:
##   godot --headless --audio-driver Dummy --fixed-fps 60 --path . res://tools/tests/test_click_move.tscn

const EDGES := [["saltwick", "saltwick_gate"], ["drift_road", "drift_bridge"], ["blackpine", "frostgate_pass"]]

func _init() -> void:
	watchdog_s = 400.0

func _mouse(screen: Vector2, pressed: bool) -> void:
	var m := InputEventMouseMotion.new()
	m.position = screen
	Input.parse_input_event(m)
	var b := InputEventMouseButton.new()
	b.button_index = MOUSE_BUTTON_LEFT
	b.pressed = pressed
	b.position = screen
	Input.parse_input_event(b)

## Puts the hero at `at` (on the navmesh), the camera on him, no hostiles about.
func _place(w: Overworld, at: Vector3) -> void:
	w.crowd.clear_hostiles()
	w.put_hero(NavigationServer3D.map_get_closest_point(w.get_world_3d().navigation_map, at))
	await frames(2)
	w.rig.snap()
	await get_tree().process_frame

func _flat(v: Vector3) -> Vector2:
	return Vector2(v.x, v.z)

func run() -> void:
	var w := await make_world()
	var p := w.player
	var rig := w.rig
	p.god = true
	for id in ["saltwick", "drift_road", "blackpine"]:
		p.state.find_waypoint(id)
	await w.travel_to("saltwick")
	await frames(10)
	var lane := Vector3(23, 0, -14)            # Saltwick's gate lane, open ground towards the gate (-z)
	var ahead := Vector3(0, 0, -1)
	var speed := Tuning.player_speed

	# 1. Held close in front: full speed, no stops.
	for dist: float in [1.0, 1.5, 2.5, 5.0]:
		await _place(w, lane)
		var screen := rig.camera.unproject_position(p.global_position + ahead * dist)
		var start := p.global_position
		_mouse(screen, true)
		var stops := 0
		var moving := 0
		var was := false
		for i in 60:
			await frames(1)
			var mv := _flat(p.velocity).length() > 0.5
			moving += 1 if mv else 0
			stops += 1 if was and not mv else 0
			was = mv
		var went := _flat(p.global_position - start).length()
		_mouse(screen, false)
		await frames(2)
		check(stops == 0 and moving >= 58 and went > 0.9 * speed, "holding %.1f m in front walks on with no stops (%d stops, moving %d/60 frames, %.2f m in 1 s)" % [dist, stops, moving, went])
		# Letting go of a hold stops him at once.
		var at_release := p.global_position
		await frames(30)
		check(_flat(p.global_position - at_release).length() < 0.3, "letting go of a %.1f m hold stops him (%.2f m after)" % [dist, _flat(p.global_position - at_release).length()])

	# 2. Held on (or right by) the hero: he stays put and turns to it.
	for off: Vector3 in [Vector3(0.3, 0, 0), Vector3(-0.4, 0, 0.2)]:
		await _place(w, lane)
		var start := p.global_position
		var screen := rig.camera.unproject_position(p.global_position + off)
		_mouse(screen, true)
		await frames(45)
		var went := _flat(p.global_position - start).length()
		_mouse(screen, false)
		await frames(2)
		check(went < 0.05, "a cursor held %.1f m from the hero (in the dead zone) does not move him (%.2f m)" % [off.length(), went])
	# Held just past the dead zone (between it and the restart radius) from a standstill: still no stutter start.
	await _place(w, lane)
	var near_start := p.global_position
	var near_screen := rig.camera.unproject_position(p.global_position + ahead * 0.75)
	_mouse(near_screen, true)
	var near_moves := 0
	for i in 45:
		await frames(1)
		near_moves += 1 if _flat(p.velocity).length() > 0.5 else 0
	_mouse(near_screen, false)
	await frames(2)
	check(near_moves <= 12, "a cursor held between the dead zone and the restart radius never starts a walk-stop loop (moving %d/45 frames, %.2f m)" % [near_moves, _flat(p.global_position - near_start).length()])

	# 3. A quick click walks to the clicked point and stops there.
	await _place(w, lane)
	var goal := p.global_position + ahead * 6.0
	var tap := rig.camera.unproject_position(goal)
	_mouse(tap, true)
	await frames(4)
	_mouse(tap, false)
	await frames(90)
	var miss := _flat(p.global_position - goal).length()
	check(miss < 0.6 and p.path.is_empty(), "a quick click walks to the clicked point and stops (%.2f m off)" % miss)

	# A deliberate click (held 0.25 s, under Tuning.click_tap_time) still walks all the way to the point.
	await _place(w, lane)
	goal = p.global_position + ahead * 7.0
	tap = rig.camera.unproject_position(goal)
	_mouse(tap, true)
	await frames(15)
	_mouse(tap, false)
	await frames(90)
	miss = _flat(p.global_position - goal).length()
	check(miss < 0.6, "a 0.25 s click still walks to the clicked point (%.2f m off)" % miss)

	# A slow press on a townsperson (held past a click) still walks there and talks (review: it once stopped short).
	var who: Node3D = w.npcs.get("brannoc")
	if who:
		var spot := who.global_position + (lane - who.global_position).normalized() * 9.0
		await _place(w, spot)
		var far := _flat(p.global_position - who.global_position).length()
		var press := rig.camera.unproject_position(who.global_position + Vector3.UP * 1.0)
		_mouse(press, true)                    # held down the whole way, past a click
		var talked := false
		for i in 240:
			await frames(1)
			if w.talk.is_open:
				talked = true
				break
		var dist := _flat(p.global_position - who.global_position).length()
		check(far > 5.0 and talked, "a press held on Brannoc from %.1f m walks to him and opens the talk (%.1f m from him, talk open: %s)" % [far, dist, talked])
		var at_open := p.global_position
		await frames(20)
		check(p.path.is_empty() and _flat(p.global_position - at_open).length() < 0.1, "the button still held under the open talk panel walks nowhere (%.2f m)" % _flat(p.global_position - at_open).length())
		_mouse(press, false)
		await frames(2)
		w.talk.close()
		for i in 60:
			if not p.input_locked:
				break
			await frames(1)
		check(not w.talk.is_open and not p.input_locked, "the talk panel closes")
	else:
		check(false, "Brannoc stands in Saltwick")

	# 4. A held walk crosses every open edge both ways and never steps back.
	for pair: Array in EDGES:
		var zid: String = pair[0]
		var eid: String = pair[1]
		if w.current.zone_id != zid:
			await w.travel_to(zid)
			await frames(10)
		var e: Dictionary = w.current.layout.edge(eid)
		var at := Vector3((e.at as Vector2).x, 0.0, (e.at as Vector2).y)
		var out := Vector3((e.out as Vector2).x, 0.0, (e.out as Vector2).y)
		var to := str(e.to)
		for leg in 2:
			var from_zone := zid if leg == 0 else to
			var dir := out if leg == 0 else -out
			await _place(w, at - dir * 7.0)
			for i in 600:
				if w.is_zone_ready(to if leg == 0 else zid) and w.current.edge_open(eid):
					break
				await frames(1)
			var screen := rig.camera.unproject_position(p.global_position + dir * 6.0)
			_mouse(screen, true)
			var back := 0
			var last := _flat(p.global_position).dot(_flat(dir))
			for i in 150:
				await frames(1)
				var now := _flat(p.global_position).dot(_flat(dir))
				back += 1 if now < last - 0.01 else 0
				last = now
			_mouse(screen, false)
			await frames(5)
			var past := _flat(p.global_position - at).dot(_flat(dir))
			var want := to if leg == 0 else zid
			check(back == 0 and past > 5.0 and w.current.zone_id == want,
					"a held walk crosses %s from %s into %s with no step back (%d back-steps, %.1f m past the line, now in %s)" % [eid, from_zone, want, back, past, w.current.zone_id])
