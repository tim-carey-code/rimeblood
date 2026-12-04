extends "res://tools/tests/test_base.gd"
## M1a combat on the strip, one mechanic at a time: the basic attack, Leech Bolt's hits to kill, Clot
## Shards (fan, pierce, one hit per target per cast), Raise Thrall (corpses, count, attacking the lock),
## Red Mist (through enemies, walls stop it, the stick not the lock), the dodge (invulnerable window,
## charges), R3 lock rules, enemy tells, enemies colliding with each other, the crowd not body-blocking the
## hero, potions over time, hit-stop, see-through occluders and far-tier shadows. Run:
##   godot --headless --audio-driver Dummy --fixed-fps 60 --path . res://tools/tests/test_combat.tscn

var strip: Strip
var hero: Player
var crowd: Crowd
var hol: EnemyDef = preload("res://data/enemies/hollowed.tres")
const SPOT := Vector3(0, 0, 40)

func _init() -> void:
	watchdog_s = 400.0

func spawn(offset: Vector3, level := 1, variant := "normal", aggro := false) -> Enemy:
	var map := strip.get_world_3d().navigation_map
	var p := crowd.ground(NavigationServer3D.map_get_closest_point(map, hero.global_position + offset))
	return crowd.spawn_enemy(hol, p, {"level": level, "variant": variant, "aggro": aggro})

func place_hero(p: Vector3, face := Vector3(0, 0, -1)) -> void:
	hero.global_position = p
	hero.reset_physics_interpolation()
	hero.face_toward(face)
	hero.velocity = Vector3.ZERO
	hero.lock_target = null
	hero.refill()
	strip.rig.snap()

func fresh() -> void:
	hero.device = Player.Device.PAD   # a test that clicked leaves the mouse owning facing otherwise
	crowd.clear()
	crowd.corpses.clear()
	strip.projectiles.clear()
	await frames(2)
	place_hero(SPOT)
	await frames(2)

## Casts until the skill goes off (waits out its rate), then waits `after` frames.
func cast(id: String, after := 2) -> bool:
	for i in 90:
		if hero.skills.cooldown_left(id) <= 0.0 and not hero.is_busy():
			var ok := hero.skills.cast(id)
			await frames(after)
			return ok
		await frames(1)
	return false

func run() -> void:
	strip = await make_strip("", false)
	hero = strip.player
	crowd = strip.crowd
	await fresh()
	check(hero.state.level == 1 and hero.state.rank("leech_bolt") == 1, "a new hero: level 1 with the free Leech Bolt rank")

	# --- Basic attack ---
	var e := spawn(Vector3(0, 0, -1.8))
	hero.warmth = 10.0
	var hits := 0
	for i in 40:
		if not e.alive:
			break
		var before := e.health
		await cast("basic_attack", 1)
		if e.health < before:
			hits += 1
	check(not e.alive, "the basic attack kills a level 1 Leeched (%d hits)" % hits)
	check(hero.warmth > 10.0 + hits * 0.5, "the basic attack returns Warmth on hit (%.1f)" % hero.warmth)
	check(hits >= 5 and hits <= 12, "the basic attack (Gutting Lancet 2-5) is weaker than Leech Bolt (%d hits to kill 24 life)" % hits)

	# --- Keyboard and mouse: a click on an enemy walks to it and attacks; holding the button keeps
	# attacking; the stick cancels the walk. ---
	await fresh()
	e = spawn(Vector3(0, 0, -6), 5)
	await frames(2)
	strip.rig.snap()
	await get_tree().process_frame
	var click := InputEventMouseButton.new()
	click.button_index = MOUSE_BUTTON_LEFT
	click.pressed = true
	click.position = strip.rig.camera.unproject_position(e.global_position + Vector3(0, 0.5, 0))
	Input.parse_input_event(click)
	var swings0 := int(hero.skills.used.get("basic_attack", 0))
	await frames(120)
	check(hero.global_position.distance_to(e.global_position) < Tuning.basic_attack_range + 0.8, "a click on an enemy walks the hero into reach (%.1f m)" % hero.global_position.distance_to(e.global_position))
	check(int(hero.skills.used.get("basic_attack", 0)) - swings0 >= 2, "holding the button keeps attacking (%d swings)" % (int(hero.skills.used.get("basic_attack", 0)) - swings0))
	var unclick := click.duplicate()
	unclick.pressed = false
	Input.parse_input_event(unclick)
	await fresh()
	e = spawn(Vector3(0, 0, -9), 5)
	hero.skills.request("basic_attack", e)
	await frames(10)
	hero.scripted_stick = Vector2(-1, 0)
	await frames(10)
	hero.scripted_stick = Vector2.ZERO
	var stood := hero.global_position
	await frames(40)
	check(hero.global_position.distance_to(stood) < 0.1, "the stick cancels walking to a clicked enemy (moved %.2f m after)" % hero.global_position.distance_to(stood))

	# --- Leech Bolt: trash dies in 3-4 hits (plan §7: 24 / 8) ---
	var spread := {}
	var total := 0
	for trial in 24:
		await fresh()
		e = spawn(Vector3(0, 0, -7))
		hero.lock_target = e
		var n := 0
		for i in 12:
			if not e.alive:
				break
			var before := e.health
			await cast("leech_bolt", 20)
			if e.health < before:
				n += 1
		spread[n] = int(spread.get(n, 0)) + 1
		total += n
	check(spread.keys().all(func(k: int) -> bool: return k == 3 or k == 4), "Leech Bolt kills level 1 trash in 3-4 hits every time (%s)" % str(spread))
	check(total / 24.0 >= 3.0 and total / 24.0 <= 3.7, "about 3 hits on average (%.2f)" % (total / 24.0))
	await fresh()
	e = spawn(Vector3(0, 0, -7), 3)
	hero.warmth = 20.0
	hero.lock_target = e
	await cast("leech_bolt", 20)
	check(hero.warmth >= 21.9, "Leech Bolt is free and returns 2 Warmth on hit (%.1f)" % hero.warmth)

	# --- Clot Shards ---
	hero.state.ranks["clot_shards"] = 1
	await fresh()
	var line: Array[Enemy] = []
	for k in 3:
		line.append(spawn(Vector3(0, 0, -3.0 - 2.5 * k), 5))
	hero.warmth = 30.0
	hero.lock_target = line[0]
	var fired := strip.projectiles.fired
	await cast("clot_shards", 40)
	check(strip.projectiles.fired - fired == 3, "Clot Shards fires 3 shards (%d)" % (strip.projectiles.fired - fired))
	var pierced := 0
	for l in line:
		if l.health < l.max_health:
			pierced += 1
	check(pierced == 3, "the shards pierce: all 3 enemies in a line are hit (%d)" % pierced)
	var once := true
	for l in line:
		if l.max_health - l.health > 12.01:
			once = false
	check(once, "each target is hit at most once per cast (no enemy took more than one 8-12 hit)")
	check(absf(hero.warmth - (30.0 - 2.0)) < 1.0, "Clot Shards costs 2 Warmth (%.1f left of 30)" % hero.warmth)
	await fresh()
	var mid_e := spawn(Vector3(0, 0, -8), 5)
	var left := spawn(Vector3(-1.9, 0, -8), 5)
	var right := spawn(Vector3(1.9, 0, -8), 5)
	hero.lock_target = mid_e
	await cast("clot_shards", 40)
	check(mid_e.health < mid_e.max_health and left.health < left.max_health and right.health < right.max_health, "the 30° fan reaches enemies to both sides of the aim")

	# --- Raise Thrall ---
	hero.state.ranks["raise_thrall"] = 1
	await fresh()
	var victims: Array[Enemy] = []
	for k in 3:
		victims.append(spawn(Vector3(-2.0 + 2.0 * k, 0, -4)))
	check(not hero.skills.cast("raise_thrall") and hero.skills.last_fail == "corpse", "Raise Thrall needs a corpse")
	for v in victims:
		crowd.damage_enemy(v, 1000.0, hero)
	for i in 240:                     # the death clip, then the corpse (the Meshy Leeched fall for 2 s)
		await frames(1)
		if crowd.dying.is_empty() and i >= 10:
			break
	check(crowd.corpses.count() == 3, "the dead leave static corpses (%d)" % crowd.corpses.count())
	hero.warmth = 40.0
	await cast("raise_thrall", 1)
	check(crowd.allies.size() == 1 and crowd.corpses.count() == 2, "a Thrall rises from a corpse and uses it up")
	check(absf(hero.warmth - 28.0) < 1.5, "Raise Thrall costs 12 Warmth (%.1f of 40)" % hero.warmth)
	await cast("raise_thrall", 1)
	await cast("raise_thrall", 1)
	check(crowd.allies.size() == 2 and hero.skills.last_fail == "max", "rank 1 allows 2 Thralls (%d)" % crowd.allies.size())
	var t0: Enemy = crowd.allies[0]
	check(absf(t0.max_health - 0.4 * Rules.ref_life(hero.state.level)) < 0.1, "a Thrall's life is 40%% of R(L) at the hero's level (%.1f)" % t0.max_health)
	await frames(100)
	check(crowd.rising.is_empty(), "the rise clip ends")
	var mark := spawn(Vector3(6, 0, -9), 5)
	var other := spawn(Vector3(-6, 0, -3), 5)
	other.aggro = false
	mark.aggro = false
	hero.lock_target = mark
	for i in 360:
		await frames(1)
		if mark.health < mark.max_health:
			break
	check(mark.health < mark.max_health and other.health == other.max_health, "Thralls attack the locked target (%.0f of %.0f), not another enemy" % [mark.health, mark.max_health])
	hero.lock_target = null
	Tuning.thrall_debug_full = true
	await fresh()
	for k in 18:
		crowd.corpses.add(hol, "normal", 1, crowd.ground(hero.global_position + Vector3(randf_range(-5, 5), 0, randf_range(-6, -2))), 0.0, 1.0)
	hero.warmth = 50.0
	await cast("raise_thrall", 1)
	check(crowd.allies.size() == 16, "the minion spike (F4) raises up to the hard cap of 16 (%d)" % crowd.allies.size())
	Tuning.thrall_debug_full = false

	# --- Red Mist ---
	hero.state.ranks["red_mist"] = 1
	await fresh()
	var row: Array[Enemy] = []
	for k in 3:
		row.append(spawn(Vector3(0, 0, -2.5 - 2.0 * k), 5))
	hero.warmth = 30.0
	var start := hero.global_position
	hero.scripted_stick = Vector2.ZERO
	hero.face_toward(Vector3(0, 0, -1))
	await cast("red_mist", 0)
	check(hero.mode == Player.Mode.MISTING, "Red Mist turns the hero to mist")
	await frames(20)
	var went := hero.global_position - start
	check(absf(went.length() - 9.0) < 0.6 and went.normalized().dot(Vector3(0, 0, -1)) > 0.95, "Red Mist travels 9 m along the facing (%.2f m)" % went.length())
	var passed := 0
	var slowed := 0
	for r in row:
		if r.health < r.max_health:
			passed += 1
		if r.slow_t > 0.0 and absf(r.slow - 0.2) < 0.01:
			slowed += 1
	check(passed == 3 and slowed == 3, "it passes through the enemies on its way, hitting and slowing them (%d hit, %d slowed)" % [passed, slowed])
	check(absf(hero.warmth - (30.0 - 8.0)) < 1.0, "Red Mist costs 8 Warmth (%.1f of 30)" % hero.warmth)
	# Walls stop it: towards the east wall (x = +20) from 4 m away.
	await fresh()
	place_hero(Vector3(15.5, 0, 40), Vector3(1, 0, 0))
	await frames(2)
	await cast("red_mist", 25)
	check(hero.global_position.x < 19.6 and hero.global_position.x > 17.0, "a wall stops Red Mist (x = %.2f, wall at 19.5)" % hero.global_position.x)
	# It follows the stick, never the lock.
	await fresh()
	var locked := spawn(Vector3(-8, 0, 0), 5)
	hero.lock_target = locked
	hero.scripted_stick = Vector2(1, 0)   # screen right
	await frames(1)
	start = hero.global_position
	await cast("red_mist", 25)
	hero.scripted_stick = Vector2.ZERO
	went = hero.global_position - start
	check(went.normalized().dot(strip.rig.ground_right()) > 0.9, "with a lock, Red Mist still goes where the stick points (dot %.2f)" % went.normalized().dot(strip.rig.ground_right()))

	# --- Dodge ---
	await fresh()
	hero.scripted_stick = Vector2(-1, 0)
	await frames(1)
	start = hero.global_position
	locked = spawn(Vector3(8, 0, 0), 5)
	hero.lock_target = locked
	check(hero.dodge(), "the hero dodges")
	hero.scripted_stick = Vector2.ZERO
	await frames(25)
	went = hero.global_position - start
	check(absf(went.length() - 4.0) < 0.5, "the roll covers 4 m (%.2f)" % went.length())
	check(went.normalized().dot(-strip.rig.ground_right()) > 0.9, "it follows the stick, not the lock (dot %.2f)" % went.normalized().dot(-strip.rig.ground_right()))
	check(hero.dodge(), "a second roll uses the second charge")
	await frames(25)
	check(hero.dodge_charges == 0 and not hero.dodge(), "two charges: a third roll before any comes back fails")
	await frames(25)
	var c0 := hero.dodge_charges
	await frames(int(Tuning.dodge_recharge * 60.0) + 5)
	check(hero.dodge_charges > c0, "a charge comes back after 2.5 s (%d -> %d)" % [c0, hero.dodge_charges])
	# The invulnerable window: the first 0.2 s of the roll.
	await fresh()
	var biter := spawn(Vector3(0, 0, -1.4), 3)
	hero.dodge_charges = 2
	var life0 := hero.life
	hero.dodge()
	await frames(3)
	crowd.enemy_strike(biter, hero)
	check(hero.life == life0 and hero.hits_dodged > 0, "a blow landing in the first 0.2 s of the roll does nothing")
	await frames(12)
	crowd.enemy_strike(biter, hero)
	check(hero.life < life0, "a blow after the window hurts (%.1f -> %.1f)" % [life0, hero.life])

	# --- Enemy tells ---
	await fresh()
	var att := spawn(Vector3(0, 0, -1.3), 2, "normal", true)
	var life1 := hero.life
	var wound_at := -1
	var wind_at := -1
	for i in 120:
		await frames(1)
		if wind_at < 0 and att.state == Enemy.State.WINDUP:
			wind_at = i
		if hero.life < life1:
			wound_at = i
			break
	check(wind_at >= 0 and wound_at > wind_at, "an enemy winds up before its blow lands")
	check(wound_at - wind_at >= int(hol.tell * 60.0) - 2, "the tell lasts %.1f s (%d frames)" % [hol.tell, wound_at - wind_at])
	check(att.mesh.material_override == crowd.materials_for(hol, "normal")[0], "after the blow the cold glow ends")
	await fresh()
	att = spawn(Vector3(0, 0, -1.3), 2, "normal", true)
	life1 = hero.life
	for i in 120:
		await frames(1)
		if att.state == Enemy.State.WINDUP:
			break
	check(att.mesh.material_override == crowd.materials_for(hol, "normal")[1], "the wind-up shows the cold glow")
	place_hero(hero.global_position + Vector3(0, 0, 4))
	await frames(40)
	check(hero.life == life1, "stepping out of reach during the tell avoids the blow")

	# --- Lock (plan §3) ---
	await fresh()
	var trash := spawn(Vector3(0, 0, -5))
	var boss := spawn(Vector3(1, 0, -7), 3, "unique")
	hero.face_toward(Vector3(0, 0, -1))
	check(hero.toggle_lock() == boss, "R3 picks the unique over nearer trash (within 1.5x its distance)")
	hero.toggle_lock()
	check(hero.lock_target == null, "R3 again releases the lock")
	boss.global_position = hero.global_position + Vector3(1, 0, -12)
	check(hero.toggle_lock() == trash, "a unique beyond 1.5x the nearest's distance loses to the trash")
	var side := spawn(Vector3(-6, 0, -2))
	hero.lock_target = trash
	check(hero.flick_lock(side.global_position - hero.global_position) == side, "a flick switches the lock to the enemy that way")
	hero.lock_target = trash
	hero.lock_target = trash
	crowd.damage_enemy(trash, 1000.0, hero)
	await frames(2)
	check(hero.lock_target != null and hero.lock_target != trash, "on a kill the lock jumps to the next enemy within 8 m")
	hero.lock_target = boss
	boss.global_position = hero.global_position + Vector3(0, 0, -26)
	await frames(2)
	check(hero.lock_target == null, "the lock breaks past 25 m")

	# --- Enemies collide with each other; the crowd does not trap the hero ---
	await fresh()
	var pack: Array[Enemy] = []
	for k in 14:
		pack.append(spawn(Vector3(randf_range(-1.5, 1.5), 0, -9 + randf_range(-1.5, 1.5)), 1, "normal", true))
	hero.god = true
	await frames(480)                 # the Leeched shamble at 1.6 m/s: about 8 s to close 9 m and pack round him
	var min_d := INF
	for a in pack:
		for b in pack:
			if a != b:
				min_d = minf(min_d, Vector2(a.global_position.x - b.global_position.x, a.global_position.z - b.global_position.z).length())
	check(min_d > 0.6, "packed enemies keep apart (closest pair %.2f m; bodies are 0.9 m wide)" % min_d)
	var surrounded := 0
	for a in pack:
		if a.global_position.distance_to(hero.global_position) < 2.6:
			surrounded += 1
	check(surrounded >= 6, "the pack surrounds the hero (%d within 2.6 m)" % surrounded)
	start = hero.global_position
	hero.scripted_stick = Vector2(0, 1)
	await frames(90)
	hero.scripted_stick = Vector2.ZERO
	check(hero.global_position.distance_to(start) > 3.0, "the hero pushes out through the crowd (%.1f m in 1.5 s)" % hero.global_position.distance_to(start))
	hero.god = false

	# --- Potions heal over time ---
	await fresh()
	hero.state.belt = ["blood", "blood", "warmth", "warmth"] as Array[String]
	hero.life = 10.0
	hero.warmth = 5.0
	var sb := Tuning.small_blood            # 60 since the 2026-12-04 Skarrow pass (was 40)
	hero.drink_next()
	await frames(30)
	var mid := hero.life
	await frames(100)
	check(mid > 10.0 + sb * 0.1 and mid < 10.0 + sb * 0.6, "a Blood Draught heals over 2 s, not at once (%.1f after 0.5 s)" % mid)
	check(absf(hero.life - (10.0 + sb)) < 1.0, "a Small Blood Draught heals %.0f (%.1f)" % [sb, hero.life - 10.0])
	hero.drink_next()
	await frames(130)
	check(hero.state.belt[1] == "", "the drink button takes the next draught, left to right (slot 2 after slot 1)")
	hero.drink_next()
	await frames(130)
	check(hero.warmth > 5.0 + 30.0, "a Small Warmth Draught restores 30 over 2 s (%.1f)" % hero.warmth)
	check(hero.state.belt[0] == "" and hero.state.belt[2] == "", "drunk potions leave the belt")
	# What a draught's tooltip says is what drinking it does (Item.potion_effect reads the same Tuning numbers).
	hero.life = 1.0
	hero.warmth = 1.0
	var plain := Item.make("potion", "fireside_plain").potion_effect(int(hero.state.mod("potion_effect")))
	hero.drink_kind("fireside_plain")
	check(absf(hero.life - (1.0 + hero.max_life() * float(plain.share))) < 0.5 and absf(hero.warmth - (1.0 + hero.max_warmth() * float(plain.share))) < 0.5,
		"a Plain Fireside Draught restores the share its tooltip shows, at once (%.0f%%: life %.1f, warmth %.1f)" % [float(plain.share) * 100.0, hero.life, hero.warmth])
	var small := Item.make("potion", "blood_small").potion_effect(int(hero.state.mod("potion_effect")))
	check(absf(float(small.life) - Tuning.small_blood * (1.0 + hero.state.mod("potion_effect") / 100.0)) < 0.01, "the Blood Draught's tooltip heal matches what the test above measured")

	# Q / LB is the drink action: a real button press drinks the next draught.
	hero.state.belt = ["", "", "", "warmth"] as Array[String]
	var q := InputEventAction.new()
	q.action = "drink"
	q.pressed = true
	Input.parse_input_event(q)
	await frames(2)
	var q_up := InputEventAction.new()
	q_up.action = "drink"
	Input.parse_input_event(q_up)
	await frames(1)
	check(hero.state.belt[3] == "", "the drink action (Q / LB) drinks the next draught even in the last slot")
	check(hero.drink_next() == -1, "with the belt empty, drinking does nothing")

	# --- Keyboard and mouse (Diablo IV): the dodge and Red Mist go towards the cursor, never the lock ---
	await fresh()
	locked = spawn(Vector3(8, 0, 0), 5)
	hero.lock_target = locked
	hero.device = Player.Device.KBM
	hero.scripted_aim = hero.global_position + Vector3(-6, 0, -6)
	start = hero.global_position
	hero.dodge_charges = 2
	check(hero.dodge(), "the hero dodges on keyboard and mouse")
	await frames(25)
	went = hero.global_position - start
	check(went.normalized().dot(Vector3(-1, 0, -1).normalized()) > 0.95, "the roll goes towards the cursor, not the lock (dot %.2f)" % went.normalized().dot(Vector3(-1, 0, -1).normalized()))
	start = hero.global_position
	hero.scripted_aim = hero.global_position + Vector3(0, 0, 8)
	hero.warmth = 30.0
	await cast("red_mist", 25)
	went = hero.global_position - start
	check(went.normalized().dot(Vector3(0, 0, 1)) > 0.95 and went.length() > 6.0, "Red Mist goes towards the cursor (dot %.2f, %.1f m)" % [went.normalized().dot(Vector3(0, 0, 1)), went.length()])
	hero.scripted_aim = Vector3.INF
	# Shift + left mouse attacks in place: no step towards the enemy, swings while held.
	await fresh()
	e = spawn(Vector3(0, 0, -5), 5)
	await frames(2)
	strip.rig.snap()
	await get_tree().process_frame
	var shift := InputEventAction.new()
	shift.action = "stand_still"
	shift.pressed = true
	Input.parse_input_event(shift)
	var press_lmb := InputEventMouseButton.new()
	press_lmb.button_index = MOUSE_BUTTON_LEFT
	press_lmb.pressed = true
	press_lmb.position = strip.rig.camera.unproject_position(e.global_position + Vector3(0, 0.5, 0))
	Input.parse_input_event(press_lmb)
	var stand := hero.global_position
	var sw0 := int(hero.skills.used.get("basic_attack", 0))
	await frames(90)
	var rel_lmb := press_lmb.duplicate()
	rel_lmb.pressed = false
	Input.parse_input_event(rel_lmb)
	var shift_up := InputEventAction.new()
	shift_up.action = "stand_still"
	Input.parse_input_event(shift_up)
	await frames(2)
	check(hero.global_position.distance_to(stand) < 0.05, "Shift + left mouse attacks in place: the hero does not walk (%.2f m)" % hero.global_position.distance_to(stand))
	check(int(hero.skills.used.get("basic_attack", 0)) - sw0 >= 2, "and keeps swinging while held (%d swings)" % (int(hero.skills.used.get("basic_attack", 0)) - sw0))
	hero.device = Player.Device.PAD

	# --- Hit-stop (plan §9) ---
	Tuning.hit_stop = true
	await fresh()
	var stops := strip.feedback.hit_stops
	var victims2: Array[Enemy] = []
	for k in 8:
		victims2.append(spawn(Vector3(-3.0 + k, 0, -6)))
	for k in 8:
		hero.skills._deal(victims2[k], victims2[k].max_health * 0.5, 1000 + k)
		await frames(6)
	await frames(10)
	check(strip.feedback.hit_stops - stops == Tuning.hit_stop_max_per_s, "big hits stop time briefly, at most 4 a second (%d of 8)" % (strip.feedback.hit_stops - stops))
	Tuning.hit_stop = false
	await frames(10)
	check(Engine.time_scale == 1.0, "time runs normally after hit-stop")

	# --- The camera never hides the hero: blocks in the way turn see-through ---
	await fresh()
	place_hero(Vector3(13.0, 0, 45.0))
	await frames(12)
	var faded := strip.faded_occluders()
	check(faded.size() > 0 and faded[0].get_parent().name.begins_with("Rock"), "a rock between the camera and the hero turns see-through (%d faded)" % faded.size())
	place_hero(SPOT)
	await frames(12)
	check(strip.faded_occluders().is_empty(), "and turns solid again when the hero walks away")

	# --- Far tier: shadows stay with off-screen enemies ---
	await fresh()
	crowd.set_preset("c")
	var off := crowd.shadow_offset()
	await frames(2)
	var found := Vector3.INF
	for gz in range(-30, 31, 1):
		for gx in range(-20, 21, 1):
			var p := hero.global_position + Vector3(gx, 0, gz)
			if absf(p.x) > 18.0 or p.distance_to(hero.global_position) < 14.0:
				continue
			if not crowd.in_view(p) and crowd.in_view(p + off):
				found = p
				break
		if found != Vector3.INF:
			break
	check(found != Vector3.INF, "there is ground off screen whose shadows fall on screen")
	if found != Vector3.INF:
		var far := crowd.spawn_enemy(hol, crowd.ground(found), {"level": 1, "aggro": false})
		await frames(4)
		check(far.tier == 1 and crowd.vat_shadow_only >= 1 and crowd.multimesh(hol).visible_instance_count >= 1,
				"an off-screen far enemy is still drawn for its on-screen shadow (tier %d, %d shadow-only)" % [far.tier, crowd.vat_shadow_only])
	crowd.set_preset("b")
