extends "res://tools/tests/test_base.gd"
## A scripted playthrough of the M1a strip with the real skills: a new level 1 hero clears the road with the
## basic attack, Leech Bolt, Clot Shards, Raise Thrall and Red Mist, dodging and locking with R3, placing
## every point by hand; rests at the fire to fill the road again; reaches level 4; kills the champions and
## the unique; dies and comes back at the fire with the penalty; and its save round-trips through a fresh
## load of the strip. (The bot cannot die while farming: it teleports to each target, which a player
## cannot. The death check turns that off.) Uses only user://test_* saves. Run:
##   godot --headless --audio-driver Dummy --fixed-fps 60 --path . res://tools/tests/test_playthrough.tscn

const SAVE := "user://test_playthrough_save.json"
## One point a level, in this order (level 2, 3, 4, ...), like a player trying each skill.
const PLAN := ["clot_shards", "raise_thrall", "red_mist", "leech_bolt", "clot_shards", "raise_thrall"]

var strip: Strip
var hero: Player
var crowd: Crowd
var kills_by := {}             ## variant -> kills
var kills_total := 0
var kills_at_level := {}       ## level -> kills when reached
var bolt_hits_l1: Array[int] = []
var _bolt_hits := {}            ## Enemy -> Leech Bolt hits (level 1 trash only)
var _other_hits := {}           ## Enemy -> true if anything else hurt it
var _placed := 0
var game_time := 0.0

func _init() -> void:
	watchdog_s = 1500.0

func _on_damaged(e: Enemy, amount: float, source: Node) -> void:
	if e.team != Enemy.Team.HOSTILE or e.level != 1 or e.variant != "normal":
		return
	if source == hero and amount >= 6.0 - 0.001 and amount <= 10.0 + 0.001 and hero.state.rank("leech_bolt") == 1:
		_bolt_hits[e] = int(_bolt_hits.get(e, 0)) + 1
	else:
		_other_hits[e] = true

func _on_died(e: Enemy, _killer: Node) -> void:
	if e.team != Enemy.Team.HOSTILE:
		return
	if _bolt_hits.has(e) and not _other_hits.has(e):
		bolt_hits_l1.append(int(_bolt_hits[e]))
	kills_by[e.variant] = int(kills_by.get(e.variant, 0)) + 1
	kills_total += 1

func _on_level(level: int) -> void:
	kills_at_level[level] = kills_total
	place_points()

func place_points() -> void:
	var st := hero.state
	while st.skill_points > 0 and _placed < PLAN.size():
		if not st.place_skill(PLAN[_placed]):
			break
		_placed += 1
	while st.stat_points > 0:
		st.place_stat("vitality" if st.stat_points % 2 == 0 else "spirit")

func tick(n: int) -> void:
	await frames(n)
	game_time += n / 60.0

## Stand a few metres from the target on the navmesh, on the side towards the fire.
func approach(e: Enemy, dist := 6.0) -> void:
	var map := strip.get_world_3d().navigation_map
	var dir := strip.fire.global_position - e.global_position
	dir.y = 0.0
	var p := e.global_position + dir.normalized() * dist
	p = crowd.ground(NavigationServer3D.map_get_closest_point(map, p))
	hero.global_position = p
	hero.reset_physics_interpolation()
	hero.face_toward(e.global_position - p)
	strip.rig.snap()

func nearest_hostile() -> Enemy:
	var best: Enemy = null
	var best_d := INF
	for e in crowd.enemies:
		var d := e.global_position.distance_squared_to(hero.global_position)
		if d < best_d:
			best_d = d
			best = e
	return best

## Kill one enemy with the hero's skills. Returns true if it died.
func fight(e: Enemy) -> bool:
	approach(e)
	await tick(1)
	# Now and then open with Red Mist: from 10 m, through the target along the facing.
	if hero.state.rank("red_mist") > 0 and kills_total % 3 == 0 and hero.warmth > 10.0:
		approach(e, 10.0)
		await tick(1)
		hero.skills.cast("red_mist")
		await tick(20)
		if not is_instance_valid(e) or not e.alive:
			return true             # Red Mist killed it (and it may be freed already)
	hero.lock_target = null
	if hero.toggle_lock() != e:
		hero.lock_target = e
	var level1_trash := hero.state.level == 1 and e.level == 1 and e.variant == "normal" and kills_total >= 2
	for step in 400:
		if not is_instance_valid(e) or not e.alive:
			break
		if hero.global_position.distance_to(e.global_position) > 12.0:
			approach(e)
		hero.lock_target = e
		var r := hero.skills
		if level1_trash:
			r.cast("leech_bolt")
		elif hero.state.rank("raise_thrall") > 0 and crowd.allies.size() < Rules.thrall_count(hero.state.rank("raise_thrall"), GameData.skill("raise_thrall").count_by_rank) \
				and crowd.corpses.nearest(hero.global_position, Tuning.raise_radius) >= 0 and hero.warmth > 14.0:
			r.cast("raise_thrall")
		elif hero.state.rank("clot_shards") == 0 or step % 3 != 0 or hero.warmth < 4.0:
			if step % 5 == 4 and hero.state.level <= 2:
				if hero.global_position.distance_to(e.global_position) > Tuning.basic_attack_range:
					approach(e, 1.6)
				r.cast("basic_attack")
			else:
				r.cast("leech_bolt")
		else:
			r.cast("clot_shards")
		if step % 25 == 24:
			hero.dodge()
		await tick(8)
	return not is_instance_valid(e) or not e.alive

func clear_road() -> void:
	var guard := 0
	while not crowd.enemies.is_empty() and guard < 120:
		guard += 1
		var e := nearest_hostile()
		await fight(e)
	await tick(60)

func rest() -> void:
	hero.global_position = strip.respawn_point()
	hero.reset_physics_interpolation()
	await tick(2)
	check(strip.can_interact(hero), "the hero can rest at the fire")
	hero.interact()
	await tick(2)

func run() -> void:
	CharacterState.delete_save(SAVE)
	strip = await make_strip(SAVE)
	hero = strip.player
	crowd = strip.crowd
	crowd.enemy_died.connect(_on_died)
	crowd.enemy_damaged.connect(_on_damaged)
	hero.leveled.connect(_on_level)
	check(hero.state.level == 1 and hero.state.xp == 0 and hero.state.gold == Tuning.start_gold, "a new level 1 hero starts at the fire")
	check(hero.global_position.distance_to(strip.fire.global_position) < 4.0, "the hero starts by the fire")
	var trash := 0
	var champs := 0
	var uniques: Array[Enemy] = []
	for e in crowd.enemies:
		match e.variant:
			"normal", "minion": trash += 1
			"champion": champs += 1
			"unique": uniques.append(e)
	check(crowd.enemies.size() >= 40, "the road holds 40+ enemies (%d: %d trash, %d champions, %d unique)" % [crowd.enemies.size(), trash, champs, uniques.size()])
	check(champs == 3 and uniques.size() == 1, "one champion pack of 3 and one unique")
	check(uniques.size() == 1 and uniques[0].display_name == GameData.text("unique_oskel") and uniques[0].affixes.has("swift") and uniques[0].affixes.has("shattering"),
			"the unique has its name and two affixes (Swift, Shattering)")
	var hounds := 0
	var hound_speed := 0.0
	var hollowed_speed := 0.0
	for e in crowd.enemies:
		if e.def.id == &"frostjaw_hound":
			hounds += 1
			hound_speed = e.move_speed
		elif e.variant == "normal":
			hollowed_speed = e.move_speed
	check(hounds == 5, "a hound pack of 5 (%d)" % hounds)
	check(hound_speed >= 2.0 * hollowed_speed, "hounds run twice as fast as the Hollowed (%.1f vs %.1f m/s)" % [hound_speed, hollowed_speed])
	check(strip.pickups_left() == 4, "potions wait by the fire (%d)" % strip.pickups_left())
	var idle := 0
	for e in crowd.enemies:
		if not e.aggro:
			idle += 1
	check(idle == crowd.enemies.size(), "packs wait until the hero comes near")

	# Walk over the potions by the fire: the belt starts full, so they stay until a slot is free.
	hero.state.take_potion(0)
	for i in 4:
		var p: Vector3 = strip._pickups[i].pos if i < strip._pickups.size() else hero.global_position
		hero.global_position = p
		hero.reset_physics_interpolation()
		await tick(3)
	check(hero.state.belt[0] == "blood" and strip.pickups_left() == 3, "walking over a potion puts it in an empty belt slot (%d left)" % strip.pickups_left())

	hero.god = true
	var clears := 0
	var xp_per_clear: Array[int] = []
	while hero.state.level < 4 and clears < 5:
		var xp0 := hero.state.xp
		while hero.drink_next() >= 0:   # the drink button (Q / LB) empties the belt, so the refill has room
			pass
		await clear_road()
		clears += 1
		xp_per_clear.append(hero.state.xp - xp0)
		if hero.state.level < 4:
			await rest()
			check(crowd.enemies.size() == 45 and crowd.corpses.count() == 0, "resting fills the road again (%d enemies, %d corpses)" % [crowd.enemies.size(), crowd.corpses.count()])
	print("playthrough: %d clears, XP per clear %s, kills %d, game time %.0f s, kills at levels %s, Leech Bolt hits per level 1 kill %s" % [
		clears, str(xp_per_clear), kills_total, game_time, str(kills_at_level), str(bolt_hits_l1)])
	check(hero.state.level >= 4, "level 4 is reached (level %d, %d XP, %d clears)" % [hero.state.level, hero.state.xp, clears])
	check(kills_at_level.has(2) and int(kills_at_level[2]) <= 9, "level 2 comes after about 6-8 kills (%s)" % str(kills_at_level.get(2)))
	check(clears <= 3, "level 4 takes about 1-2 clears with a rest between (%d)" % clears)
	var avg := 0.0
	for h in bolt_hits_l1:
		avg += h
	avg /= maxf(1.0, bolt_hits_l1.size())
	check(bolt_hits_l1.size() >= 3 and avg >= 2.9 and avg <= 4.1, "at level 1, Leech Bolt kills trash in about 3-4 hits (avg %.1f over %d)" % [avg, bolt_hits_l1.size()])
	check(int(kills_by.get("champion", 0)) >= 3, "the champions die (%d)" % int(kills_by.get("champion", 0)))
	check(int(kills_by.get("unique", 0)) >= 1, "the unique dies (%d)" % int(kills_by.get("unique", 0)))
	var used := hero.skills.used
	for id in ["basic_attack", "leech_bolt", "clot_shards", "raise_thrall", "red_mist"]:
		check(int(used.get(id, 0)) > 0, "%s was used in the playthrough (%d casts)" % [id, int(used.get(id, 0))])
	check(hero.dodges > 0, "the hero dodged (%d)" % hero.dodges)
	check(hero.state.rank("clot_shards") >= 1 and hero.state.rank("raise_thrall") >= 1 and hero.state.rank("red_mist") >= 1, "skill points were placed by hand")
	check(strip.refills >= 2, "every 25 kills a Small potion refills the belt (%d refills in %d kills)" % [strip.refills, kills_total])

	# --- Death ---
	await rest()
	hero.god = false
	hero.state.gold = 200          # drops are off in this test (a new M1b hero starts with none): carry some to lose
	var gold0 := hero.state.gold
	var xp0 := hero.state.xp
	var level0 := hero.state.level
	var died := [false]
	hero.died.connect(func() -> void: died[0] = true)
	var killer := nearest_hostile()
	approach(killer, 1.0)
	hero.life = 1.0
	for i in 900:
		await tick(1)
		if died[0]:
			break
	check(died[0], "the hero can die")
	check(hero.state.gold == gold0 - int(floor(gold0 * 0.1)), "death costs 10%% of carried gold (%d -> %d)" % [gold0, hero.state.gold])
	check(hero.state.xp == xp0 and hero.state.level == level0, "no XP lost in Tier I")
	var hunting := 0
	for e in crowd.enemies:
		if e.aggro:
			hunting += 1
	check(hunting == 0, "the enemies forget the dead hero (%d still hunting)" % hunting)
	await tick(int(Tuning.respawn_delay * 60.0) + 10)
	check(hero.alive and hero.global_position.distance_to(strip.respawn_point()) < 0.5, "the hero comes back at the fire")
	check(hero.life == hero.max_life() and hero.warmth == hero.max_warmth(), "full life and Warmth after respawning")
	check(hero.state.rank("clot_shards") >= 1 and hero.state.belt.size() == 4, "the hero keeps everything else")

	# --- Save and load ---
	strip.save_game()
	var saved := hero.state.to_dict()
	var reloaded := CharacterState.new()
	check(reloaded.load_from(SAVE) == "" and reloaded.to_dict() == saved, "the save on disk matches the hero")
	strip.queue_free()
	await frames(3)
	strip = await make_strip(SAVE)
	check(strip.player.state.to_dict() == saved, "a fresh load of the strip brings the hero back: level %d, ranks %s, belt %s, gold %d" % [
		strip.player.state.level, str(strip.player.state.ranks), str(strip.player.state.belt), strip.player.state.gold])
	strip.queue_free()
	await frames(2)
	CharacterState.delete_save(SAVE)
	check(not FileAccess.file_exists(SAVE), "test save cleaned up")
