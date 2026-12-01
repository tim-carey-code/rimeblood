extends "res://tools/tests/test_base_m4a.gd"
## Probe (owner bug 2026-11-30): pushes the hero into each Saltwick house with the left stick (a real joypad axis on the
## tests' private pad) and clicks to move into its middle; prints how far inside its walls he got.
## timeout: 200

const DEVICE := 7

func run() -> void:
	for prop in ProjectSettings.get_property_list():
		var pname: String = prop.name
		if pname.begins_with("input/") and InputMap.has_action(pname.trim_prefix("input/")):
			for e: InputEvent in ProjectSettings.get_setting(pname).events:
				if e is InputEventJoypadMotion or e is InputEventJoypadButton:
					var c := e.duplicate() as InputEvent
					c.device = DEVICE
					InputMap.action_add_event(pname.trim_prefix("input/"), c)
	var w := await make_world()
	var hero := w.player
	hero.god = true
	hero.device = Player.Device.PAD
	var consts: Dictionary = (w.current.layout.get_script() as Script).get_script_constant_map()
	var map := w.get_world_3d().navigation_map
	for h: Array in consts.HOUSES:
		var r := Rect2(float(h[1]), float(h[2]), float(h[3]) * ZoneLayout.CELL, float(h[4]) * ZoneLayout.CELL)
		var c := r.get_center()
		# Start 4 m outside the +x or -x wall, push towards the middle.
		for side: float in [-1.0, 1.0]:
			var start := Vector3(c.x + side * (r.size.x * 0.5 + 3.0), 0, c.y)
			var q := NavigationServer3D.map_get_closest_point(map, start)
			w.put_hero(q)
			await frames(3)
			var dir := Vector2(c.x - q.x, c.y - q.z).normalized()
			var mx := InputEventJoypadMotion.new()
			mx.axis = JOY_AXIS_LEFT_X
			mx.axis_value = dir.x
			mx.device = DEVICE
			var my := InputEventJoypadMotion.new()
			my.axis = JOY_AXIS_LEFT_Y
			my.axis_value = dir.y
			my.device = DEVICE
			Input.parse_input_event(mx)
			Input.parse_input_event(my)
			await frames(150)
			mx.axis_value = 0.0
			my.axis_value = 0.0
			Input.parse_input_event(mx)
			Input.parse_input_event(my)
			await frames(3)
			var p := Vector2(hero.global_position.x, hero.global_position.z)
			var depth := minf(minf(p.x - r.position.x, r.end.x - p.x), minf(p.y - r.position.y, r.end.y - p.y))
			print("PROBE stick %s side %d: hero at %s, %.2f m inside the walls (negative = outside)" % [h[0], side, p, depth])
		w.put_hero(NavigationServer3D.map_get_closest_point(map, Vector3(c.x + r.size.x, 0, c.y)))
		await frames(3)
		hero.move_to(Vector3(c.x, 0, c.y))
		await frames(200)
		var p2 := Vector2(hero.global_position.x, hero.global_position.z)
		var d2 := minf(minf(p2.x - r.position.x, r.end.x - p2.x), minf(p2.y - r.position.y, r.end.y - p2.y))
		print("PROBE click %s: %.2f m inside" % [h[0], d2])
	check(true, "probe ran")
