class_name EliteAffixes
extends RefCounted
## C1 (C1_BRIEF §4.5, GAME_PLAN §7): the champion and unique affixes that act over time, ticked once a frame by the
## world (no per-node `_process`: the Crowd's rule). The four built in M4a are rules at their point of use (Swift in
## Enemy._speed_mult, Iceskin and Heatless in Enemy.taken, Shattering in GameWorld._shatter); these two run here:
## - **Kin-Called** (`kin_called`): while it fights, every `Tuning.kin_called_every` s (the plan's 10 s) it calls
##   `Tuning.kin_called_count` (the plan's 3) Leeched round it, never more than `Tuning.kin_called_cap` of its own
##   alive at once, and at most `Tuning.kin_called_max_calls` calls in all (no endless XP). They are summoned: no loot and no potion refill (as a boss's calls), XP as any kill.
## - **Rime-Trail** (`rime_trail`): while it moves it leaves cold patches (one every `Tuning.rime_trail_every` s, each
##   `Tuning.rime_trail_radius` m for `Tuning.rime_trail_life` s); the hero in one is slowed by `Tuning.rime_trail_slow`.
## Both stop in a town (a hostile there walks home: Enemy._hostile_tick) and when the body dies.

const KIN_FAMILY := "hollowed"
const SCAN_S := 0.25                   ## s between looks for newly spawned affixed bodies

var world: GameWorld
var watched: Array[Enemy] = []         ## living hostiles with an affix that runs here
var trail: Array = []                  ## [at: Vector3, life left: float]
var kin_calls := 0                     ## tests
var trail_slows := 0                   ## tests
var _kin_t := {}                       ## Enemy -> s to its next call
var _kin := {}                         ## Enemy -> Array[Enemy] it called
var _calls := {}                       ## Enemy -> calls it has made
var _trail_t := {}                     ## Enemy -> s to its next patch
var _scan_t := 0.0

func tick(delta: float) -> void:
	_scan_t -= delta
	if _scan_t <= 0.0:
		_scan_t = SCAN_S
		_scan()
	for i in range(watched.size() - 1, -1, -1):
		var e := watched[i]
		if not is_instance_valid(e) or not e.alive:
			watched.remove_at(i)
			_kin_t.erase(e)
			_kin.erase(e)
			_calls.erase(e)
			_trail_t.erase(e)
			continue
		if not e.aggro or e.returning or world.crowd.hero_in_town():
			continue
		if e.affixes.has("kin_called"):
			_kin_tick(e, delta)
		if e.affixes.has("rime_trail"):
			_trail_tick(e, delta)
	_tick_trail(delta)

func _scan() -> void:
	for e in world.crowd.enemies:
		if e.affixes.is_empty() or watched.has(e):
			continue
		if e.affixes.has("kin_called") or e.affixes.has("rime_trail"):
			watched.append(e)
			_kin_t[e] = Tuning.kin_called_every
			_trail_t[e] = 0.0

func _kin_tick(e: Enemy, delta: float) -> void:
	_kin_t[e] = float(_kin_t[e]) - delta
	if float(_kin_t[e]) > 0.0:
		return
	_kin_t[e] = Tuning.kin_called_every
	if int(_calls.get(e, 0)) >= Tuning.kin_called_max_calls:
		return
	var mine: Array = (_kin.get(e, []) as Array).filter(func(k: Variant) -> bool: return is_instance_valid(k) and (k as Enemy).alive)
	var n := mini(Tuning.kin_called_count, Tuning.kin_called_cap - mine.size())
	if n <= 0:
		_kin[e] = mine
		return
	var map := world.get_world_3d().navigation_map
	for k in n:
		var a := TAU * (k + 0.5) / n + e.facing.angle_to(Vector3.FORWARD)
		var p := world.crowd.ground(NavigationServer3D.map_get_closest_point(map, e.global_position + Vector3(cos(a), 0, sin(a)) * 2.5))
		var kin := world.crowd.spawn_enemy(GameData.enemy_def(KIN_FAMILY), p, {"level": e.level, "variant": "normal", "aggro": true,
				"pack": e.pack, "summoned": true})
		for m: StringName in [&"zone", &"whiteout", &"event"]:
			if e.has_meta(m):
				kin.set_meta(m, e.get_meta(m))
		mine.append(kin)
	_kin[e] = mine
	_calls[e] = int(_calls.get(e, 0)) + 1
	kin_calls += 1
	if world.feedback:
		world.feedback.ring(e.global_position, 2.5, 0.6, Color(0.55, 0.8, 1.0))

func _trail_tick(e: Enemy, delta: float) -> void:
	_trail_t[e] = float(_trail_t[e]) - delta
	if float(_trail_t[e]) > 0.0 or e.safe_velocity.length() < 0.5:
		return
	_trail_t[e] = Tuning.rime_trail_every
	trail.append([e.global_position, Tuning.rime_trail_life])
	if world.feedback:
		world.feedback.ring(e.global_position, Tuning.rime_trail_radius, Tuning.rime_trail_life, Color(0.7, 0.88, 1.0))

func _tick_trail(delta: float) -> void:
	if trail.is_empty():
		return
	var hero := world.player
	var r2 := Tuning.rime_trail_radius * Tuning.rime_trail_radius
	var hit := false
	for i in range(trail.size() - 1, -1, -1):
		trail[i][1] = float(trail[i][1]) - delta
		if float(trail[i][1]) <= 0.0:
			trail.remove_at(i)
			continue
		if hero and hero.alive and not hit:
			var d: Vector3 = hero.global_position - (trail[i][0] as Vector3)
			d.y = 0.0
			hit = d.length_squared() <= r2
	if hit and hero.apply_slow(Tuning.rime_trail_slow, 0.3):
		trail_slows += 1

func clear() -> void:
	watched.clear()
	trail.clear()
	_kin_t.clear()
	_kin.clear()
	_calls.clear()
	_trail_t.clear()
