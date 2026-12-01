extends "res://tools/tests/test_base_m4a.gd"
## M4c faint test (GAME_PLAN.md §10 "Faint tests": "the bot dies during every boss move: the boss resets, no stuck grab,
## feast or summon, the respawn works, the save is valid"): the hero dies during each of Skarrow's ten moves (the blow kills
## him where it lands; during the Hollow Call and the Feast, which deal no blow, he dies while it runs; the Grab kills him
## in the fist), and once more while held. Each time: Skarrow resets at once (full life, phase 1, home, no decal, no
## cracked ice, the Hollowed gone, the hero out of his hand, the belly down, his old meals back), the hero wakes at the
## Gnawing Hall's waypoint by its door (owner 2026-12-01; the third floor's before), alive and full, and the save loads
## with Skarrow not slain. Run:
##   godot --headless --audio-driver Dummy --fixed-fps 60 --path . res://tools/tests/test_skarrow_faint.tscn
## timeout: 400

const FIGHT := preload("res://tools/tests/test_skarrow_fight.gd")
const SAVE := "user://test_m4c_faint.json"
const MOVES := ["swipe", "two_fist_slam", "ice_hurl", "belly_roar", "hollow_call", "feast", "split_hurl", "triple_slam", "ceiling_fall", "grab", "held"]
const PHASE := {"hollow_call": 2, "feast": 2, "split_hurl": 2, "triple_slam": 3, "ceiling_fall": 3, "grab": 3, "held": 3}
const DIST := {"swipe": 2.0, "two_fist_slam": 4.0, "ice_hurl": 8.0, "belly_roar": 3.0, "hollow_call": 8.0, "feast": 8.0,
	"split_hurl": 8.0, "triple_slam": 3.0, "ceiling_fall": 8.0, "grab": 2.0, "held": 2.0}

func _init() -> void:
	watchdog_s = 380.0

func run() -> void:
	CharacterState.delete_save(SAVE)
	SharedStash.delete_save(SharedStash.path_for(SAVE))
	var w := await make_world(SAVE)
	FIGHT.reference_hero(w.player.state)
	for id: String in MOVES:
		await _faint(w, id)
	w.queue_free()
	await frames(2)
	CharacterState.delete_save(SAVE)
	SharedStash.delete_save(SharedStash.path_for(SAVE))

func _faint(w: Overworld, id: String) -> void:
	var hero := w.player
	hero.refill()
	await FIGHT.to_hall(self, w)
	var brain := w.skarrow_brain
	var boss := w.boss
	check(brain != null and brain.is_clean() and w.crowd.corpses.count() == 4, "%s: Skarrow waits fresh in his hall with his 4 old meals" % id)
	brain.wake()
	var ph := int(PHASE.get(id, 1))
	if ph >= 2:
		boss.health = boss.max_health * (0.6 if ph == 2 else 0.25)
		brain._update_phase()
		brain.call_t = 99.0
	var map := w.get_world_3d().navigation_map
	var f := Vector3(0, 0, 1)
	var spot := NavigationServer3D.map_get_closest_point(map, boss.global_position + f * (boss.radius() + float(DIST[id])))
	w.put_hero(w.crowd.ground(spot))
	hero.path = PackedVector3Array()
	hero.lock_target = null
	await frames(2)
	if brain.move != "":
		brain._end()
	var mv := "grab" if id == "held" else id
	brain._begin(mv)
	hero.life = 1.0 if id != "held" else hero.max_life()
	var t := 0.0
	var no_blow := id == "hollow_call" or id == "feast" or id == "held"
	var summons := 0
	var was_held := false
	var feasting := false
	while t < 8.0 and hero.alive:
		if brain.move == mv:
			summons = maxi(summons, brain.summoned.size())
			if brain._stage == "channel":
				feasting = true
		if hero.held:
			was_held = true
		var kill := false
		match id:
			"hollow_call":
				kill = brain.move == mv and brain.move_t > float(brain.data.moves[mv].tell) + 0.15
			"feast":
				kill = feasting and brain._stage_t > 1.0
			"held":
				kill = hero.held and brain.move_t > float(brain.data.moves.grab.tell) + 0.5
		if kill:
			hero.die()
		await frames(1)
		t += 1.0 / 60.0
	var last: Dictionary = brain.log[-1] if not brain.log.is_empty() else {}
	var by_blow: bool = not last.is_empty() and last.move == mv and (last.hits as Array).any(func(h: Dictionary) -> bool: return bool(h.landed))
	check(not hero.alive and (no_blow or by_blow), "%s: the hero dies during it (%s)" % [id, "its blow landed" if not no_blow else "while it ran"])
	if id == "hollow_call":
		check(summons == 6, "hollow_call: its 6 Hollowed came before he fell (%d)" % summons)
	if id == "feast":
		check(feasting, "feast: he was channelling over a corpse when the hero fell")
	if id == "grab" or id == "held":
		check(was_held, "%s: the hero was in his fist" % id)
	await frames(10)
	var adds := brain.summoned.filter(func(e) -> bool: return is_instance_valid(e) and (e as Enemy).alive and not (e as Enemy).is_queued_for_deletion())
	check(brain.is_clean() and adds.is_empty() and brain.decal_count() == 0 and brain.ice.is_empty() and not hero.held,
		"%s: he resets at once (full life, phase 1, home, no decal or ice, no Hollowed, the hero out of his hand: %d left)" % [id, adds.size()])
	check(brain.resets >= 1 and not boss.drive and boss.state == Enemy.State.IDLE and brain._stage == "" and w.crowd.corpses.count() == 4,
		"%s: nothing is stuck (no feast, no grab, idle; his 4 meals back)" % id)
	t = 0.0
	while t < 12.0 and not (hero.alive and not w._busy):
		await frames(1)
		t += 1.0 / 60.0
	var door_d := Overworld._xz(hero.global_position).distance_to(Overworld._xz(w.current.start_point())) if w.current else INF
	check(hero.alive and near(hero.life, hero.max_life(), 0.5) and w.current.zone_id == "gnawing_hall" and hero.state.location == "gnawing_hall" and door_d < 2.0 and hero._model.visible,
		"%s: he wakes at the Gnawing Hall's door (%s, %.1f m from it), full life, seen, in %.1f s" % [id, w.current.zone_id, door_d, t])
	var back := CharacterState.new()
	var err := back.load_from(SAVE)
	check(err == "" and back.level == 10 and back.location == "gnawing_hall" and back.waypoints.has("gnawing_hall") and not back.quests.has("skarrow_slain"),
		"%s: the save is valid (%s): level 10, wakes at the hall's door, Skarrow not slain" % [id, err if err != "" else "loads"])
