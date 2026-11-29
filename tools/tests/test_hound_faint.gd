extends "res://tools/tests/test_base_m4a.gd"
## M4b faint test (GAME_PLAN.md §10 "Faint tests"): the hero dies during every one of the Sledge-Hound's moves (the
## blow kills him where it lands; for the snap and the howl, which deal no blow, he dies while it runs). Each time:
## the boss resets (full life, harnessed, phase 1, home, no decal left, the howl's hounds gone: no stuck summon), the
## respawn works (he wakes at his last waypoint, alive, full), and the save is valid. Run:
##   godot --headless --audio-driver Dummy --fixed-fps 60 --path . res://tools/tests/test_hound_faint.tscn
## timeout: 400

const FIGHT := preload("res://tools/tests/test_hound_fight.gd")
const SAVE := "user://test_m4b_faint.json"
const MOVES := ["bite_pair", "chain_lash", "sledge_drag", "harness_snap", "pounce", "howl", "circle_rush"]

func _init() -> void:
	watchdog_s = 380.0

func run() -> void:
	CharacterState.delete_save(SAVE)
	SharedStash.delete_save(SharedStash.path_for(SAVE))
	var w := await make_world(SAVE)
	var hero := w.player
	FIGHT.reference_hero(hero.state)
	hero.state.find_waypoint("blackpine")
	for id: String in MOVES:
		await _faint(w, id)
	w.queue_free()
	await frames(2)
	CharacterState.delete_save(SAVE)
	SharedStash.delete_save(SharedStash.path_for(SAVE))

func _faint(w: Overworld, id: String) -> void:
	var hero := w.player
	hero.refill()
	await FIGHT.to_mill(self, w)
	var brain := w.boss_brain
	var boss := w.boss
	check(brain != null and brain.is_clean(), "%s: the hound waits fresh in its yard" % id)
	brain.wake()
	if id in ["pounce", "howl", "circle_rush"]:
		boss.health = boss.max_health * 0.45
		brain._snap()
		if id == "howl":
			boss.health = boss.max_health * 0.38
	# Stand where the move will land (the boss faces the hero when it begins).
	var f := Vector3(0, 0, 1)
	var dist := {"bite_pair": 2.6, "chain_lash": 4.5, "sledge_drag": 7.0, "harness_snap": 6.0, "pounce": 8.0, "howl": 8.0, "circle_rush": 10.0}
	var map := w.get_world_3d().navigation_map
	var spot := NavigationServer3D.map_get_closest_point(map, boss.global_position + f * (boss.radius() + float(dist[id])))
	w.put_hero(w.crowd.ground(spot))
	hero.path = PackedVector3Array()
	hero.lock_target = null
	await frames(2)
	if brain.move != "":
		brain._end()
	brain._begin(id)
	hero.life = 1.0
	var died_in := ""
	var t := 0.0
	var no_blow := id == "harness_snap" or id == "howl"
	var summoned_seen := 0
	while t < 8.0 and hero.alive:
		if brain.move == id:
			summoned_seen = maxi(summoned_seen, brain.summoned.size())
		if no_blow and brain.move == id and brain.move_t > float(brain.data.moves[id].get("tell", 0.0)) + 0.15:
			hero.die()
		await frames(1)
		t += 1.0 / 60.0
		if not hero.alive:
			died_in = brain.move if brain.move != "" else (brain.history[-1] if not brain.history.is_empty() else "")
	var last: Dictionary = brain.log[-1] if not brain.log.is_empty() else {}
	var killed_by_move: bool = no_blow or (not last.is_empty() and last.move == id and (last.hits as Array).any(func(h: Dictionary) -> bool: return bool(h.landed)))
	check(not hero.alive and killed_by_move and (died_in == id or died_in == ""), "%s: the hero dies during it (%s)" % [id, "its blow landed" if not no_blow else "while it ran"])
	if id == "howl":
		check(summoned_seen == 4, "howl: its 4 hounds came before he fell (%d)" % summoned_seen)
	await frames(10)
	var adds_left := brain.summoned.filter(func(e) -> bool: return is_instance_valid(e) and (e as Enemy).alive and not (e as Enemy).is_queued_for_deletion())
	check(brain.is_clean() and adds_left.is_empty() and brain.decal_count() == 0, "%s: the boss resets at once (full life, harnessed, home, no decal, no hound left: %d)" % [id, adds_left.size()])
	check(brain.resets >= 1 and not boss.drive and boss.state == Enemy.State.IDLE, "%s: nothing is stuck (no charge, no leap, idle)" % id)
	# The respawn (§4.1): at the last waypoint, with his gear.
	t = 0.0
	while t < 12.0 and not (hero.alive and not w._busy):
		await frames(1)
		t += 1.0 / 60.0
	check(hero.alive and near(hero.life, hero.max_life(), 0.5) and w.current.zone_id == hero.state.location and hero.state.location == "blackpine",
		"%s: he wakes at his last waypoint (%s), full life, in %.1f s" % [id, w.current.zone_id, t])
	var back := CharacterState.new()
	var err := back.load_from(SAVE)
	check(err == "" and back.level == 8 and back.location == "blackpine" and not back.quests.has("sledge_hound_slain") and back.rank("open_vein") == 3,
		"%s: the save is valid (%s): level 8, wakes in Blackpine Wood, the hound not slain" % [id, err if err != "" else "loads"])
