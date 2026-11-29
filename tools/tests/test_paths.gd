extends "res://tools/tests/test_base_m2.gd"
## M4b: each skill path works (GAME_PLAN.md §5 "The first-playable 10", "Path damage at level 10" and the bench rule).
## The three level 10 builds with §4.2's reference gear (+20% Blood, +15% physical) against a level 10 champion
## (3 x T(10) = 200 life) standing still on the M1 strip: Drain (Open Vein 5, Heartburst 3, Red Mist 1, Leech Bolt +1),
## Wall (Clot Shards 6, Spine Wall 2, Clot Shell 1, Red Mist 1) and Choir (Raise Thrall 6, Raise Wailer 2, Red Thaw 1,
## Red Mist 1; minions alone). The game's numbers against §5's table, then each path's real kill time against the bench
## rule: every path within 1.5 x Drain's 4.0 s (plan: Drain 4.0, Wall 4.4, Choir 5.4 s). Run:
##   godot --headless --audio-driver Dummy --fixed-fps 60 --path . res://tools/tests/test_paths.tscn

const HOL := preload("res://data/enemies/hollowed.tres")
const BUILDS := {
	"drain": {"open_vein": 5, "heartburst": 3, "red_mist": 1, "leech_bolt": 1},
	"wall": {"clot_shards": 6, "spine_wall": 2, "clot_shell": 1, "red_mist": 1},
	"choir": {"raise_thrall": 6, "raise_wailer": 2, "red_thaw": 1, "red_mist": 1},
}

func _init() -> void:
	watchdog_s = 240.0

func gear(st: CharacterState, blood: float, physical: float) -> void:
	st.equipment.clear()
	st.gear_changed()
	st._mods_cache = {"blood_damage": blood, "physical_damage": physical}   # the bench's reference gear bracket (§4.2)
	st._mods_dirty = false

func build(st: CharacterState, path: String) -> void:
	st.add_xp(maxi(0, Rules.xp_for_level(10) - st.xp))
	st.ranks = (BUILDS[path] as Dictionary).duplicate()
	var placed := 0
	for k: String in st.ranks:
		placed += int(st.ranks[k])
	check(placed == 10 and st.level == 10, "%s: 10 placed points at level 10 (§5's build)" % path)

func champion(strip: Strip, at: Vector3) -> Enemy:
	var map := strip.get_world_3d().navigation_map
	var e := strip.crowd.spawn_enemy(HOL, strip.crowd.ground(NavigationServer3D.map_get_closest_point(map, at)), {"level": 10, "variant": "champion", "aggro": false})
	e.move_speed = 0.0
	e.lunge_cd = 1e9
	e.attack_cd = 1e9
	return e

func run() -> void:
	var strip := await make_strip("", false)
	var hero := strip.player
	var st := hero.state
	var sk := hero.skills
	hero.god = true
	check(near(HOL.life_at(10, "champion"), 3.0 * Rules.trash_life(10), 0.01) and near(HOL.life_at(10, "champion"), 199.7, 0.5), "a level 10 champion has 3 x T(10) = %.1f life" % HOL.life_at(10, "champion"))
	var times := {}
	# --- Drain ---
	build(st, "drain")
	gear(st, 20.0, 15.0)
	check(near(sk.open_vein_dps(), 24.0 * 1.64 * 1.05 * 1.20, 0.05), "drain: Open Vein %.1f a second (§5: 24 x 1.64 x 1.05 x 1.20 = 49.6)" % sk.open_vein_dps())
	var lb: Array = sk.leech_bolt_sheet()
	check(near((float(lb[0]) + float(lb[1])) * 0.5, 8.0 * 1.18 * 1.30 * 1.20, 0.05), "drain: Leech Bolt %.1f a hit at rank 2 (§5: 14.7)" % ((float(lb[0]) + float(lb[1])) * 0.5))
	check(near(sk.heartburst_hit(15.0), 15.0 * 1.30 * 1.06 * 1.20, 0.05), "drain: Heartburst %.1f an enemy at rank 3 (§5: 24.8)" % sk.heartburst_hit(15.0))
	times.drain = await _kill(strip, "drain")
	# --- Wall ---
	build(st, "wall")
	gear(st, 20.0, 15.0)
	var cs := GameData.skill("clot_shards")
	var shard := Rules.spell_hit(10.0, float(cs.per_rank), st.rank("clot_shards"), st.synergy("clot_shards"), st.spell_gear("physical"))
	check(near(shard, 10.0 * 1.80 * 1.10 * 1.15, 0.05), "wall: a Clot Shard %.1f at rank 6 with 2 placed Spine Wall points (+5%% a point; §5: 10 x 1.80 x 1.10 x 1.15 = 22.8)" % shard)
	check(near(sk.spine_wall_hit(17.0), 17.0 * 1.14 * 1.30 * 1.15, 0.05), "wall: Spine Wall %.1f a tick at rank 2 (§5: 17 x 1.14 x 1.30 x 1.15 = 29.0, 58 a second)" % sk.spine_wall_hit(17.0))
	times.wall = await _kill(strip, "wall")
	# --- Choir ---
	build(st, "choir")
	gear(st, 20.0, 15.0)
	check(sk.minion_limit("raise_thrall") == 3 and sk.minion_limit("raise_wailer") == 1, "choir: rank 6 Raise Thrall allows 3 Thralls, rank 2 Raise Wailer 1 Wailer (§5)")
	times.choir = await _kill(strip, "choir")
	var drain := float(times.drain)
	for p: String in ["wall", "choir"]:
		check(float(times[p]) > 0.0 and float(times[p]) <= 1.5 * 4.0 + 0.6, "%s kills the champion within 1.5 x Drain's 4.0 s (bench rule): %.1f s" % [p, float(times[p])])
	check(drain > 0.0 and drain <= 4.0 * 1.25, "drain kills it in about §7's 4.0 s: %.1f s" % drain)

## The path's kill: Drain holds Open Vein; Wall throws Clot Shards (2 a second) with a Spine Wall at the target's feet
## (it touches the wall); Choir raises 3 Thralls and a Wailer from corpses, then lets them work (minions alone).
func _kill(strip: Strip, path: String) -> float:
	var hero := strip.player
	var sk := hero.skills
	strip.crowd.clear()
	strip.crowd.corpses.clear()
	sk.clear_walls()
	place_hero(strip, Vector3(0, 0, 30), Vector3(0, 0, -1))
	await frames(3)
	hero.refill()
	hero.warmth = 999.0
	var dist := 6.0 if path != "wall" else 3.0
	var e := champion(strip, hero.global_position + Vector3(0, 0, -dist))
	await frames(2)
	if path == "choir":
		for i in 4:
			strip.crowd.corpses.add(HOL, "normal", 10, hero.global_position + Vector3(-1.5 + i, 0, -2), 0.0, 1.0)
		for i in 3:
			sk._ready_at.clear()
			sk.cast("raise_thrall")
			await frames(2)
		sk._ready_at.clear()
		sk.cast("raise_wailer")
		await frames(int(60 * 1.4))   # they rise
		hero.lock_target = e
	var t := 0.0
	hero.lock_target = e
	if path == "wall":
		sk.cast("spine_wall")
	while e.alive and t < 15.0:
		hero.warmth = 999.0
		match path:
			"drain":
				if sk.channel == "":
					sk.hold_channel = true
					sk.cast("open_vein")
			"wall":
				sk.cast("clot_shards")
		await frames(1)
		t += 1.0 / 60.0
	sk.hold_channel = false
	sk.end_channel()
	hero.lock_target = null
	check(not e.alive, "%s: the champion dies (%.1f s)" % [path, t])
	return t if not e.alive else -1.0
