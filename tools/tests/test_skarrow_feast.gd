extends "res://tools/tests/test_base_m4a.gd"
## M4c: Skarrow's corpse rule (GAME_PLAN.md §7: "Skarrow feasts on a corpse (2.5 s channel) to heal 4%. Deny him by using
## the corpse up (Raise Thrall, Red Thaw, Gorge); by letting it burn (corpses within 2 m of a fire bowl burn after 3 s,
## and burning ends a feast); or by dealing 1.5% of his life (101) during the channel"; the M4c owner check: "deny his
## feast three ways"). In the Gnawing Hall with the level 10 reference hero: an undenied feast heals 4% and eats the
## corpse; then each denial, during the channel: Raise Thrall and Red Thaw use the corpse up; a corpse by a fire bowl
## catches fire after 3 s and the feast on it ends (and a burning corpse is never chosen); Open Vein held on him deals the
## 101 in time (the Drain path's 124 in 2.5 s) and he staggers, while 90 is not enough. Gorge is not built (§5: a later
## skill), so the corpse-users are Raise Thrall and Red Thaw. Run:
##   godot --headless --audio-driver Dummy --fixed-fps 60 --path . res://tools/tests/test_skarrow_feast.tscn
## timeout: 300

const FIGHT := preload("res://tools/tests/test_skarrow_fight.gd")

var w: Overworld
var brain: Skarrow
var boss: Enemy
var hero: Player

func _init() -> void:
	watchdog_s = 280.0

func run() -> void:
	w = await make_world()
	hero = w.player
	FIGHT.reference_hero(hero.state)
	hero.state.slots = ["basic_attack", "leech_bolt", "open_vein", "raise_thrall", "red_thaw", "heartburst"]
	hero.god = true
	await FIGHT.to_hall(self, w)
	brain = w.skarrow_brain
	boss = w.boss
	check(near(float(brain.data.feast.channel), 2.5) and near(float(brain.data.feast.heal), 0.04) and near(float(brain.data.feast.deny_share) * boss.max_health, 100.6, 0.5)
		and near(float(brain.data.bowl.radius), 2.0) and near(float(brain.data.bowl.burn_after), 3.0),
		"§7's numbers: a 2.5 s channel heals 4%; 1.5% of his life (101) denies it; a fire bowl burns a corpse within 2 m after 3 s")
	# --- No denial: he heals 4% and the corpse is eaten ---
	var c := await _setup(_open_spot(9.0))
	var hp0 := boss.health
	var r := await _feast_until_done()
	check(r == "healed" and near(boss.health - hp0, 0.04 * boss.max_health, 1.0) and w.crowd.corpses.index_of(c) < 0,
		"undenied: the feast heals 4%% (%.0f) and eats the corpse (%s)" % [boss.health - hp0, r])
	check(boss.anim_player.has_animation(&"feast") and brain.feasts[-1].stage == "channel", "he channels the crouch-eat loop (the feast clip)")
	# --- Way 1: use the corpse up (Raise Thrall; Red Thaw) ---
	for skill: String in ["raise_thrall", "red_thaw"]:
		c = await _setup(_open_spot(8.0))
		hp0 = boss.health
		await _until_channel()
		check(brain._stage == "channel", "%s: he is channelling over the corpse" % skill)
		var at: Vector3 = w.crowd.corpses.records[w.crowd.corpses.index_of(c)].pos
		w.put_hero(w.crowd.ground(NavigationServer3D.map_get_closest_point(w.get_world_3d().navigation_map, at + Vector3(0, 0, 4.0))))
		hero.lock_target = null
		hero.face_toward(Vector3(0, 0, -1))
		hero.warmth = hero.max_warmth()
		var ok := hero.skills.cast(skill)
		r = await _feast_until_done()
		check(ok and r == "used" and boss.health <= hp0 + 0.5 and w.crowd.corpses.index_of(c) < 0,
			"way 1, %s: the corpse is used up under him: denied (%s), no heal%s" % [skill, r, " (and the burst hit him for %.0f)" % (hp0 - boss.health) if skill == "red_thaw" else ""])
	check(w.crowd.allies.size() >= 1, "the raised corpse fights for the hero (a Thrall)")
	# The rest measures his health alone: the Thrall goes (since the owner playtest of 2026-12-01 minions join any fight
	# the hero started, so it would hit him through the later ways' feasts).
	for i in 300:                     # (one may still be rising)
		for a: Enemy in w.crowd.allies.duplicate():
			w.crowd.damage_enemy(a, 1.0e6)
		if w.crowd.allies.is_empty() and w.crowd.rising.is_empty():
			break
		await frames(1)
	await frames(10)
	# --- Way 2: let it burn by a fire bowl ---
	var bowl: Vector3 = brain.bowls[0]
	var toward := (brain.home - bowl)
	toward.y = 0.0
	c = await _setup(bowl + toward.normalized() * 2.4)
	var rec: Dictionary = w.crowd.corpses.records[w.crowd.corpses.index_of(c)]
	check(brain.by_a_bowl(rec.pos), "a corpse lies within 2 m of a fire bowl (%.1f m from its middle)" % Vector2(rec.pos.x - bowl.x, rec.pos.z - bowl.z).length())
	hp0 = boss.health
	var t0 := brain.clock
	r = await _feast_until_done()
	var burned_at := brain.clock - t0
	check(r == "burned" and near(boss.health, hp0, 0.5) and brain.feasts[-1].stage == "channel", "way 2: it catches fire while he eats: the feast ends (%s, %s stage, %.1f s after it lay there; health %.1f -> %.1f, allies %d)" % [r, brain.feasts[-1].stage, burned_at, hp0, boss.health, w.crowd.allies.size()])
	check(brain.burned >= 1 and brain.is_burning(c) or w.crowd.corpses.index_of(c) < 0, "the corpse burns and burns away")
	for i in 240:
		await frames(1)
	check(w.crowd.corpses.index_of(c) < 0, "burnt away within 3 s more")
	# A burning corpse is never chosen; another lies further off.
	c = await _setup(bowl + toward.normalized() * 2.4)
	var far := _add_corpse(_open_spot(14.0))
	for i in 200:
		await frames(1)
	check(brain.is_burning(c), "a corpse left by a bowl for 3 s catches fire on its own")
	brain._begin("feast")
	check(brain._corpse_id == far, "he will not eat a burning corpse: he goes for the other one")
	brain._end()
	# --- Way 3: deal 1.5% of his life during the channel ---
	c = await _setup(_open_spot(8.0))
	hp0 = boss.health
	await _until_channel()
	var st0 := brain.staggers
	w.crowd.damage_enemy(boss, 90.0, hero, "blood")
	var mid := boss.health
	for i in 10:
		await frames(1)
	check(brain._stage == "channel", "90 (under 1.5%) does not stop him")
	r = await _feast_until_done()
	check(r == "healed" and boss.health > mid, "...and the feast heals (%s)" % r)
	c = await _setup(_open_spot(8.0))
	hp0 = boss.health
	await _until_channel()
	var ch0 := brain.clock
	w.put_hero(w.crowd.ground(NavigationServer3D.map_get_closest_point(w.get_world_3d().navigation_map, boss.global_position + Vector3(0, 0, 7.0))))
	hero.lock_target = boss
	hero.warmth = hero.max_warmth()
	hero.skills.hold_channel = true
	hero.skills.cast("open_vein")
	r = await _feast_until_done()
	hero.skills.hold_channel = false
	hero.skills.end_channel("test")
	var dealt := hp0 - boss.health
	check(r == "damage" and brain.feasts[-1].stage == "channel" and dealt >= 100.0, "way 3: Open Vein held on him deals %.0f before the 2.5 s are up: denied (%s, %.1f s into it)" % [dealt, r, brain.clock - ch0])
	check(brain.staggers == st0 + 1 and String(boss.anim_player.current_animation) == "hit", "he staggers (the whole hit clip)")
	check(w.crowd.corpses.index_of(c) >= 0, "the corpse is still there (he can come back for it: deny him again)")
	var fall := boss.anim_player.get_animation(&"death").length
	w.crowd.damage_enemy(boss, boss.health + 1.0, hero)
	await frames(120)
	check(is_instance_valid(boss) and boss in w.crowd.dying, "Skarrow is still falling after the regular corpse cutoff")
	await frames(ceili(fall * 60.0) + 3 - 120)
	check(w.crowd.corpses.records.any(func(r: Dictionary) -> bool: return r.def.id == &"skarrow"), "Skarrow leaves a corpse after the full fall")
	w.queue_free()
	await frames(2)

## Puts Skarrow awake in phase 2 at home with one corpse at `at` (nothing else to eat) and the hero safely off; returns
## the corpse's id.
func _setup(at: Vector3) -> int:
	if brain.move != "":
		brain._end()
	brain.reset()
	w.crowd.corpses.clear()
	boss.health = boss.max_health * 0.6
	brain.wake()
	brain._update_phase()
	brain.call_t = 999.0
	var id := _add_corpse(at)
	w.put_hero(w.crowd.ground(NavigationServer3D.map_get_closest_point(w.get_world_3d().navigation_map, brain.home + Vector3(0, 0, 15.0))))
	hero.refill()
	await frames(2)
	brain._begin("feast")
	return id

func _add_corpse(at: Vector3) -> int:
	var map := w.get_world_3d().navigation_map
	w.crowd.corpses.add(GameData.enemy_def("hollowed"), "normal", 11, w.crowd.ground(NavigationServer3D.map_get_closest_point(map, at)), 0.0, 1.0)
	return int(w.crowd.corpses.records[-1].id)

## A spot on the hall's floor `d` m from his home, away from the bowls.
func _open_spot(d: float) -> Vector3:
	return brain.home + Vector3(-d, 0, 0)

func _until_channel() -> void:
	for i in 600:
		if brain.move == "feast" and brain._stage == "channel":
			return
		await frames(1)

func _feast_until_done() -> String:
	var n := brain.feasts.size()
	for i in 900:
		if brain.feasts.size() > n:
			return str(brain.feasts[-1].result)
		await frames(1)
	return "none"
