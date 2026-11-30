class_name SledgeHound
extends RefCounted
## The Sledge-Hound's fight (GAME_PLAN.md §7; numbers in data/bosses/sledge_hound.json). Its body is a crowd Enemy
## (variant "boss": 35 x T(7) = 1,658 life, XP x25, the mini-boss treasure class), so every skill, minion and the lock
## treat it like any hostile; the Crowd ticks it with the rest (no _process of its own: Enemy.ai_tick calls tick()).
## Phase 1 (harnessed, 100-50%): Bite pair (0.6 s tell, 16% twice 0.4 s apart), Chain Lash (the chain glows 0.9 s, a
## 120° sweep, 24%), Sledge Drag (a 1.0 s line decal, a charge for 24% and a knockback, spilling 3 usable corpses).
## At 50% the harness snaps: the sledge stays where it stops, as cover, and the hound runs 25% faster (tells unchanged).
## Phase 2: Bite pair, Pounce (a 1.0 s ring under you, 30%), Howl of the Pack at 40% and 20% (1.2 s, 4 hounds that
## count for no potion refill), Circle and rush (circles, then a 0.9 s dust trail and a rush for 24%).
## §7's telegraph rules: every tell has a wind-up, a ground decal and a sound (heavy physical: deep red with a dark
## edge; "dodge now": yellow-white); speed buffs never shorten a tell; no idle gap over 2.5 s; no move three times in a
## row; every move can be walked out of or dodged (each hit tests where the hero is when it lands). It resets (full
## life, harness on, its pack gone) when the hero dies (§4.1: "a boss resets"). Leaving the yard no longer resets it
## (owner 2026-11-30, BossLeash: it leashes only far off and idle, walks home and keeps its health).
## Animation (§7's fallbacks, M3's clips): idle, run, bite, hit, death, pounce from the library; the lash is the bite
## clip plus the code-swung chain (ChainLash); the drag is the run clip with the sledge on a code spring behind it; the
## snap is a prop detach and particles; the howl is the idle clip with the head raised by code (a rear-up).

const DATA := "res://data/bosses/sledge_hound.json"
const DEEP_RED := Color(0.55, 0.03, 0.04, 0.62)
const DARK_EDGE := Color(0.04, 0.0, 0.0, 0.75)
const DODGE_NOW := Color(1.0, 0.95, 0.7, 0.85)
const HOWL_BLUE := Color(0.62, 0.85, 1.0, 0.6)

signal move_started(id: String)
signal move_hit(id: String, share: float, landed: bool)
signal phase_changed(phase: int)
signal reset_done

var data: Dictionary
var body: Enemy
var world: Node                       ## the Overworld (or a test world): crowd, feedback, feel
var crowd: Crowd
var home := Vector3.ZERO              ## the yard's middle: where it waits and walks back to
var phase := 1
var harnessed := true
var awake := false
var leash := BossLeash.new()          ## owner 2026-11-30: when he gives up (keeps his health; walks home)
var move := ""                        ## the move under way ("" = choosing)
var move_t := 0.0
var idle_t := 0.0                     ## time since the last move ended (§7: never over 2.5 s while fighting)
var history: Array[String] = []       ## moves in order this fight
var uses := {}                        ## move id -> times used (this fight)
var log: Array[Dictionary] = []       ## {move, start, tell, hits: [{share, at, landed}]}: what the fight tests read
var max_idle := 0.0
var resets := 0
var howls_done: Array[float] = []
var summoned: Array = []                ## the howls' hounds (freed ones stay until a reset)
var sledge: Node3D                    ## the sledge prop (on its spring, then loose as cover)
var sledge_body: StaticBody3D         ## its collider once the harness snaps
var chain: ChainLash
var rng := RandomNumberGenerator.new()
var _decals: Array[MeshInstance3D] = []
var _hit_done := []                   ## per move: which of its hits are resolved
var _dir := Vector3.FORWARD           ## a charge's or a leap's fixed direction
var _from := Vector3.ZERO
var _to := Vector3.ZERO
var _charge_hit := false
var _circle_sign := 1.0
var _sledge_vel := Vector3.ZERO
var _spilled := 0
var _base_speed := 5.2
var _rear := 0.0                      ## the howl's code-driven rear-up (model pitch), 0-1

func _init(e: Enemy, w: Node, at: Vector3) -> void:
	data = JSON.parse_string(FileAccess.get_file_as_string(DATA))
	body = e
	world = w
	crowd = e.crowd as Crowd
	home = at
	rng.seed = 7007
	_base_speed = float(data.speed)
	body.move_speed = _base_speed
	body.brain = self
	chain = ChainLash.new()
	chain.name = "ChainLash"
	body.add_child(chain)
	chain.setup(body.model, body.anim_player)
	_make_sledge()

func level() -> int:
	return body.level

func ref_life() -> float:
	return Rules.ref_life(maxi(1, body.level))

func hero() -> Player:
	return crowd.player as Player

func life_share() -> float:
	return body.health / maxf(1.0, body.max_health)

# --- The tick (Enemy.ai_tick -> here) -------------------------------------------------------------------

var clock := 0.0                      ## game time this brain has ticked (the log's clock: tests run faster than the wall)

func tick(dt: float, map: RID) -> int:
	clock += dt
	var h := hero()
	_tick_sledge(dt)
	_tick_rear(dt)
	if not body.alive:
		return 0
	if h == null or not h.alive:
		if awake or body.health < body.max_health:
			reset()                      # the hero died: a boss resets (GAME_PLAN §4.1)
		_rest()
		return 0
	# Owner 2026-11-30 (BossLeash): no leash while the fight is on; a leash keeps his health and he walks home.
	leash.note(clock, body, h)
	if awake and leash.due(clock, body, h):
		_leash_home()
	if leash.leashed:
		var near := _flat(h.global_position - body.global_position).length() < float(data.wake_radius)
		if near or leash.last_exchange > clock - 0.5:
			leash.end()
			wake()
		else:
			if leash.walk_home(body, home, dt, map):
				_rest()
			if leash.regen_due():
				reset()
			return 0
	if not awake:
		if _flat(h.global_position - body.global_position).length() < float(data.wake_radius) or body.health < body.max_health:
			wake()
		else:
			_rest()
			return 0
	if harnessed and life_share() <= float(data.snap_at) and move == "":
		_begin("harness_snap")
	if move == "":
		idle_t += dt
		max_idle = maxf(max_idle, idle_t)
		var pick := choose()
		if pick != "":
			_begin(pick)
		else:
			return _approach(dt, map)
	return _run_move(dt, map)

## A leash (BossLeash): the move in hand ends and he walks home, keeping his health, phase and what the fight left.
func _leash_home() -> void:
	awake = false
	move = ""
	move_t = 0.0
	_clear_decals()
	if chain:
		chain.t = -1.0
		chain.phase = "idle"
	if body.drive:
		_charging(false)
	body.aggro = false
	body.foe = null
	body.drive = false
	leash.begin()

func wake() -> void:
	awake = true
	leash.last_exchange = clock          # the fight starts now (BossLeash's 8 s count from here)
	body.aggro = true
	body.returning = false
	idle_t = 0.0

func _rest() -> void:
	body.drive = false
	body.desired_velocity = Vector3.ZERO
	body.safe_velocity = Vector3.ZERO
	if body.state != Enemy.State.IDLE:
		body._set_state(Enemy.State.IDLE)
		body._set_anim(body.def.idle_anim)

## The next move: the eligible ones for this phase and range, never a third in a row; the least used first (so a fight
## shows every move), ties broken by the seeded generator. A howl threshold crossed goes first.
func choose() -> String:
	var h := hero()
	var dist := _flat(h.global_position - body.global_position).length() - body.radius()
	if phase == 2:
		for at: float in data.howl_at:
			if life_share() <= at and not howls_done.has(at):
				howls_done.append(at)
				return "howl"
	var best: Array[String] = []
	var best_n := 1 << 30
	for id: String in data.moves:
		if id == "harness_snap" or id == "howl":
			continue
		var m: Dictionary = data.moves[id]
		if not (m.phase as Array).has(float(phase)) and not (m.phase as Array).has(phase):
			continue
		var r: Array = m.range
		if dist < float(r[0]) or dist > float(r[1]):
			continue
		if history.size() >= 2 and history[-1] == id and history[-2] == id:
			continue
		var n := int(uses.get(id, 0))
		if n < best_n:
			best_n = n
			best = [id]
		elif n == best_n:
			best.append(id)
	if best.is_empty():
		return ""
	return best[rng.randi() % best.size()]

func _approach(dt: float, map: RID) -> int:
	body.drive = false
	return body._walk_to(hero().global_position, 2.0, dt, map, false)

func _begin(id: String) -> void:
	move = id
	move_t = 0.0
	idle_t = 0.0
	_hit_done = []
	_charge_hit = false
	var m: Dictionary = data.moves[id]
	history.append(id)
	uses[id] = int(uses.get(id, 0)) + 1
	log.append({"move": id, "start": _now(), "tell": float(m.tell), "hits": [], "phase": phase})
	body.drive = false
	body.desired_velocity = Vector3.ZERO
	body._set_state(Enemy.State.WINDUP)
	var h := hero()
	var to := _flat(h.global_position - body.global_position)
	if to.length() > 0.01:
		body.facing = to.normalized()
	if float(m.tell) > 0.0:
		_sfx("boss_tell")
	move_started.emit(id)
	match id:
		"bite_pair":
			body._set_anim(&"idle")
			body.set_glow(1)
			_cone(body.global_position, body.facing, body.radius() + float(m.reach), float(m.arc_deg), float(m.tell))
		"chain_lash":
			chain.play()
			_cone(body.global_position, body.facing, ChainLash.REACH + 1.0, ChainLash.ARC_DEG, float(m.tell))
		"sledge_drag":
			_from = body.global_position
			_dir = body.facing
			_to = _clip_line(_from, _dir, float(m.length))
			_spilled = 0
			body._set_anim(&"idle")
			_line(_from, _to, float(m.width), float(m.tell), DEEP_RED)
		"pounce":
			_from = body.global_position
			_to = _ground(h.global_position)
			_ring(_to, float(m.radius), float(m.tell), DODGE_NOW)
			body._set_anim(&"idle")
		"howl":
			_ring(body.global_position, 6.0, float(m.tell), HOWL_BLUE)
			body._set_anim(&"idle")
			if world.get("hud") and world.hud:
				world.hud.show_message(GameData.text("msg_howl"), 2.0)
		"circle_rush":
			_circle_sign = 1.0 if rng.randf() < 0.5 else -1.0
			body._set_state(Enemy.State.CHASE)
			body._set_anim(body.def.walk_anim)
		"harness_snap":
			body._set_anim(&"hit")
			body.set_glow(0)

func _run_move(dt: float, map: RID) -> int:
	move_t += dt
	var m: Dictionary = data.moves[move]
	var tell := float(m.tell)
	var h := hero()
	match move:
		"bite_pair":
			if move_t < tell - 0.3:
				_face(h.global_position, dt, 6.0)          # it tracks you, then commits for the last 0.3 s
			var shares: Array = m.damage
			for i in shares.size():
				var at := tell + float(m.gap) * i
				if move_t >= at and not _hit_done.has(i):
					_hit_done.append(i)
					if i == 0:
						body._set_anim(&"bite", 1.6, 0.05)
						body.set_glow(0)
					_sfx("hound_bite")
					var in_reach := _in_cone(h.global_position, body.radius() + float(m.reach) + 0.4, float(m.arc_deg))
					_strike(float(shares[i]), in_reach)
			if move_t >= tell + float(m.gap) * (shares.size() - 1) + float(m.recover):
				_end()
		"chain_lash":
			if move_t < tell - 0.3:
				_face(h.global_position, dt, 4.0)
			if move_t >= tell + ChainLash.SWEEP * 0.5 and _hit_done.is_empty():
				_hit_done.append(0)
				_sfx("hound_lash")
				_strike(float(m.damage[0]), chain.in_arc(h.global_position))
			if move_t >= ChainLash.length():
				_end()
		"sledge_drag":
			if move_t >= tell and not _hit_done.has("end"):
				if not _hit_done.has("go"):
					_hit_done.append("go")
					_sfx("hound_drag")
					body._set_state(Enemy.State.CHASE)
					body._set_anim(body.def.walk_anim, 1.6)
					_charging(true)
				var before := body.global_position
				var left := maxf(0.0, _flat(_to - before).dot(_dir))
				var spd := float(m.speed)
				body.desired_velocity = _dir * spd
				if not _charge_hit and _near_segment(h.global_position, before, before + _dir * minf(spd * dt * 1.5, left + 0.5), float(m.width) * 0.5 + 0.4):
					_charge_hit = true
					var landed := _strike(float(m.damage[0]), true)
					if landed:
						var side := _flat(h.global_position - before)
						var push := (_dir + side.normalized() * 0.8).normalized() if side.length() > 0.1 else _dir
						h.knock_back(push, float(m.knockback))
				var travelled := _flat(body.global_position - _from).length()
				var total := _flat(_to - _from).length()
				while _spilled < int(m.corpses) and travelled >= total * (_spilled + 1) / (int(m.corpses) + 1.0):
					_spill_corpse()
				if _charge_finished(left, spd, dt, move_t - tell):
					_hit_done.append("end")
					if not _charge_hit:
						_strike(float(m.damage[0]), false)       # the charge passed you by: logged as a miss
					while _spilled < int(m.corpses):
						_spill_corpse()
					_charging(false)
					body.desired_velocity = Vector3.ZERO
					body._set_state(Enemy.State.WINDUP)
					body._set_anim(&"idle")
			if _hit_done.has("end") and move_t >= tell + 0.3 and _recover_after("end", float(m.recover), dt):
				_end()
		"pounce":
			var leap := 0.45
			if move_t >= tell and not _hit_done.has("jump"):
				_hit_done.append("jump")
				body._set_anim(&"pounce", 1.0, 0.05)
				body.drive = false
			if move_t >= tell and move_t < tell + leap:
				var k := clampf((move_t - tell) / leap, 0.0, 1.0)
				var p := _from.lerp(_to, k)
				body.global_position = Vector3(p.x, _from.y, p.z)
				body.facing = _flat(_to - _from).normalized() if _flat(_to - _from).length() > 0.1 else body.facing
			if move_t >= tell + leap and not _hit_done.has(0):
				_hit_done.append(0)
				body.global_position = Vector3(_to.x, _from.y, _to.z)
				_sfx("hound_pounce")
				_burst(_to)
				_strike(float(m.damage[0]), _flat(h.global_position - _to).length() <= float(m.radius))
			if move_t >= tell + leap + float(m.recover):
				_end()
		"howl":
			_rear = clampf(move_t / maxf(tell, 0.01), 0.0, 1.0)
			if move_t >= tell and _hit_done.is_empty():
				_hit_done.append(0)
				_sfx("hound_howl")
				_summon(int(data.howl_count))
				(log[-1].hits as Array).append({"share": 0.0, "at": _now(), "landed": false})
			if move_t >= tell + float(m.recover):
				_end()
		"circle_rush":
			var circle := float(m.circle_time)
			if move_t < circle:
				# Run round the hero at about 9 m (a tangent plus a pull to the radius).
				var to_h := _flat(h.global_position - body.global_position)
				var d := to_h.length()
				var tangent := Vector3(-to_h.z, 0, to_h.x).normalized() * _circle_sign
				var radial := to_h.normalized() * clampf((d - float(m.circle_radius)) * 0.5, -1.0, 1.0)
				body.drive = true
				body._set_state(Enemy.State.CHASE)
				body.desired_velocity = (tangent + radial).normalized() * body.move_speed * 1.3
			elif not _hit_done.has("tell"):
				_hit_done.append("tell")
				body.drive = false
				body.desired_velocity = Vector3.ZERO
				body._set_state(Enemy.State.WINDUP)
				body._set_anim(&"idle")
				_face(h.global_position, 1.0, 100.0)
				_from = body.global_position
				_dir = body.facing
				_to = _clip_line(_from, _dir, float(m.length))
				_sfx("boss_tell")
				_line(_from, _to, float(m.width), tell, Color(0.62, 0.6, 0.55, 0.55))   # the dust trail
				(log[-1] as Dictionary).tell = tell
				(log[-1] as Dictionary).tell_start = _now()
			elif move_t >= circle + tell and not _hit_done.has("end"):
				if not _hit_done.has("go"):
					_hit_done.append("go")
					body._set_state(Enemy.State.CHASE)
					body._set_anim(body.def.walk_anim, 1.8)
					_charging(true)
				var before := body.global_position
				var left := maxf(0.0, _flat(_to - before).dot(_dir))
				var spd := float(m.speed)
				body.desired_velocity = _dir * spd
				if not _charge_hit and _near_segment(h.global_position, before, before + _dir * minf(spd * dt * 1.5, left + 0.5), float(m.width) * 0.5 + 0.4):
					_charge_hit = true
					_strike(float(m.damage[0]), true)
				if _charge_finished(left, spd, dt, move_t - circle - tell):
					_hit_done.append("end")
					if not _charge_hit:
						_strike(float(m.damage[0]), false)
					_charging(false)
					body.desired_velocity = Vector3.ZERO
					body._set_state(Enemy.State.WINDUP)
					body._set_anim(&"idle")
			if _hit_done.has("end") and _recover_after("end", float(m.recover), dt):
				_end()
		"harness_snap":
			if move_t >= 0.3 and not _hit_done.has(0):
				_hit_done.append(0)
				_snap()
			if move_t >= float(m.time):
				_end()
	body._push_velocity()
	return 0

## A glancing wall can keep the body sliding without ever reaching the endpoint.
## Always enter recovery, even if neither the endpoint nor the stall check fires.
func _charge_finished(left: float, speed: float, dt: float, elapsed: float) -> bool:
	return left < 0.8 or elapsed >= 2.0 or _stuck(speed, dt)

## A charge that has not moved for 0.2 s (a wall, the sledge, a Spine Wall) ends where it is.
var _stuck_t := 0.0
var _last_pos := Vector3.INF
func _stuck(spd: float, dt: float) -> bool:
	var p := body.global_position
	if _last_pos != Vector3.INF and _flat(p - _last_pos).dot(_dir) < spd * dt * 0.2:
		_stuck_t += dt
	else:
		_stuck_t = 0.0
	_last_pos = p
	return _stuck_t >= 0.2

## A charge passes through the hero (it hits him once and shoves him) instead of stopping on his body.
func _charging(on: bool) -> void:
	body.drive = on
	if on:
		body.collision_mask = Enemy.LAYER_WORLD | Enemy.LAYER_WALL
		_stuck_t = 0.0
		_last_pos = Vector3.INF
	else:
		body._apply_layers()

var _recover_t := {}
func _recover_after(key: String, time: float, dt: float) -> bool:
	_recover_t[key] = float(_recover_t.get(key, 0.0)) + dt
	if float(_recover_t[key]) >= time:
		_recover_t.erase(key)
		return true
	return false

func _end() -> void:
	move = ""
	move_t = 0.0
	idle_t = 0.0
	if body.drive:
		_charging(false)
	body.set_glow(0)
	body.desired_velocity = Vector3.ZERO
	body._set_state(Enemy.State.CHASE)
	body._set_anim(body.def.walk_anim)
	_rear = 0.0
	_clear_decals()

## A blow of `share` x R(L) that lands if `in_reach` (and the hero is not dodging). Logged for the fight tests.
func _strike(share: float, in_reach: bool) -> bool:
	var h := hero()
	var landed := false
	var lost := -1.0
	if in_reach and h.alive:
		lost = h.take_blow(body, share * ref_life(), true)
		landed = lost >= 0.0
	if not log.is_empty():
		(log[-1].hits as Array).append({"share": share, "at": _now(), "landed": landed, "in_reach": in_reach, "lost": lost})
	move_hit.emit(move, share, landed)
	return landed

# --- Phase change: the harness snaps ----------------------------------------------------------------------

func _snap() -> void:
	harnessed = false
	phase = 2
	body.move_speed = _base_speed * float(data.loose_speed_mult)       # tells are unchanged (§7 rule 4)
	_sfx("hound_snap")
	_burst(body.global_position)
	if sledge:
		_burst(sledge.global_position)
		sledge_body = StaticBody3D.new()
		sledge_body.name = "SledgeCover"
		sledge_body.collision_layer = 1
		sledge_body.collision_mask = 0
		var shape := CollisionShape3D.new()
		var box := BoxShape3D.new()
		box.size = Vector3(2.4, 1.4, 4.2)
		shape.shape = box
		shape.position.y = 0.7
		sledge_body.add_child(shape)
		var obstacle := NavigationObstacle3D.new()
		obstacle.vertices = PackedVector3Array([Vector3(-1.3, 0, -2.2), Vector3(1.3, 0, -2.2), Vector3(1.3, 0, 2.2), Vector3(-1.3, 0, 2.2)])
		obstacle.height = 1.4
		obstacle.avoidance_enabled = true
		sledge_body.add_child(obstacle)
		sledge.add_child(sledge_body)
		var rope := sledge.get_node_or_null("Traces") as Node3D
		if rope:
			rope.visible = false
	if world.get("hud") and world.hud:
		world.hud.show_message(GameData.text("msg_harness"), 2.0)
	phase_changed.emit(2)

func _summon(n: int) -> void:
	var def: EnemyDef = GameData.enemy_def(str(data.howl_family))
	var map := body.get_world_3d().navigation_map
	for i in n:
		var a := TAU * i / n + rng.randf_range(-0.3, 0.3)
		var p := body.global_position + Vector3(cos(a), 0, sin(a)) * 5.0
		p = crowd.ground(NavigationServer3D.map_get_closest_point(map, p))
		var e := crowd.spawn_enemy(def, p, {"level": body.level, "summoned": true, "aggro": true, "pack": -1})
		if body.has_meta("zone"):
			e.set_meta("zone", body.get_meta("zone"))
		e.set_meta("boss_summon", true)
		summoned.append(e)

func _spill_corpse() -> void:
	_spilled += 1
	if sledge == null:
		return
	var p := sledge.global_position + Vector3(rng.randf_range(-1.2, 1.2), 0, rng.randf_range(-1.2, 1.2))
	var map := body.get_world_3d().navigation_map
	p = crowd.ground(NavigationServer3D.map_get_closest_point(map, p))
	crowd.corpses.add(GameData.enemy_def("hollowed"), "normal", body.level, p, rng.randf() * TAU, 1.0)
	spilled_total += 1

var spilled_total := 0

# --- Reset (the hero died or left the yard) ------------------------------------------------------------------

func reset() -> void:
	leash.end()
	resets += 1
	awake = false
	move = ""
	move_t = 0.0
	idle_t = 0.0
	phase = 1
	harnessed = true
	_recover_t.clear()
	howls_done.clear()
	history.clear()
	uses.clear()
	_rear = 0.0
	_clear_decals()
	if chain:
		chain.t = -1.0
		chain.phase = "idle"
	for e in summoned:
		if is_instance_valid(e):
			crowd.enemies.erase(e)
			crowd.dying.erase(e)
			e.queue_free()
	summoned.clear()
	body.health = body.max_health
	body.shield = 0.0
	body.move_speed = _base_speed
	if body.drive:
		_charging(false)
	body.aggro = false
	body.returning = false
	body.foe = null
	body.global_position = home
	body.reset_physics_interpolation()
	body.desired_velocity = Vector3.ZERO
	body.safe_velocity = Vector3.ZERO
	body.set_glow(0)
	body._set_state(Enemy.State.IDLE)
	body._set_anim(body.def.idle_anim)
	if sledge_body:
		sledge_body.queue_free()
		sledge_body = null
	if sledge:
		sledge.global_position = home - body.facing * 5.5
		var rope := sledge.get_node_or_null("Traces") as Node3D
		if rope:
			rope.visible = true
	if world.get("hud") and world.hud and resets > 0:
		world.hud.show_message(GameData.text("msg_boss_reset"), 2.0)
	reset_done.emit()

## True when nothing of the fight is left hanging (the faint tests): no move, no decal, no pack, full life, harnessed.
func is_clean() -> bool:
	var adds := summoned.filter(func(e) -> bool: return is_instance_valid(e) and (e as Enemy).alive)
	return move == "" and not awake and harnessed and phase == 1 and adds.is_empty() and _decals.is_empty() \
		and body.health == body.max_health and not body.drive and _flat(body.global_position - home).length() < 0.5

func cleanup() -> void:
	_clear_decals()
	for e in summoned:
		if is_instance_valid(e):
			crowd.enemies.erase(e)
			e.queue_free()
	summoned.clear()
	if sledge and is_instance_valid(sledge):
		sledge.queue_free()

# --- The sledge (a code prop on a spring; §7's drag fallback) -------------------------------------------------

func _make_sledge() -> void:
	sledge = Node3D.new()
	sledge.name = "Sledge"
	sledge.top_level = true
	var iron := StandardMaterial3D.new()
	iron.albedo_color = Color(0.16, 0.16, 0.18)
	iron.metallic = 0.7
	iron.roughness = 0.45
	var wood := StandardMaterial3D.new()
	wood.albedo_color = Color(0.22, 0.17, 0.13)
	wood.roughness = 0.9
	var flesh := StandardMaterial3D.new()
	flesh.albedo_color = Color(0.42, 0.45, 0.52)
	flesh.roughness = 0.8
	for s: float in [-1.0, 1.0]:
		_box(sledge, "Runner", Vector3(1.0 * s, 0.12, 0), Vector3(0.14, 0.18, 4.4), iron)
	_box(sledge, "Bed", Vector3(0, 0.5, 0), Vector3(2.2, 0.16, 3.8), wood)
	for s: float in [-1.0, 1.0]:
		_box(sledge, "Rail", Vector3(1.05 * s, 0.85, 0), Vector3(0.1, 0.6, 3.8), iron)
	var r := RandomNumberGenerator.new()
	r.seed = 77
	for i in 7:
		var lump := _box(sledge, "Dead%d" % i, Vector3(r.randf_range(-0.7, 0.7), 0.8 + 0.2 * (i % 2), r.randf_range(-1.5, 1.5)), Vector3(0.6, 0.35, 1.5), flesh)
		lump.rotation.y = r.randf_range(-0.6, 0.6)
	var traces := _box(sledge, "Traces", Vector3(0, 0.9, 3.0), Vector3(0.12, 0.12, 2.6), iron)
	traces.name = "Traces"
	body.get_parent().add_child(sledge)
	sledge.global_position = body.global_position - body.facing * 5.5

func _box(parent: Node3D, n: String, pos: Vector3, size: Vector3, mat: Material) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	mi.name = n
	var bm := BoxMesh.new()
	bm.size = size
	mi.mesh = bm
	mi.material_override = mat
	mi.position = pos
	parent.add_child(mi)
	return mi

## Harnessed, the sledge trails 5.5 m behind on a damped spring (it swings out on the drag and the circle); loose, it
## stays where it stopped.
func _tick_sledge(dt: float) -> void:
	if sledge == null or not is_instance_valid(sledge) or not harnessed:
		return
	var want := body.global_position - body.facing * 5.5
	var d := want - sledge.global_position
	d.y = 0.0
	_sledge_vel += d * 18.0 * dt
	_sledge_vel *= exp(-6.0 * dt)
	if d.length() > 9.0:
		sledge.global_position = want - d.normalized() * 9.0
	sledge.global_position += _sledge_vel * dt
	sledge.global_position.y = body.global_position.y
	var look := body.global_position - sledge.global_position
	look.y = 0.0
	if look.length() > 0.2:
		sledge.rotation.y = atan2(look.x, look.z)

func _tick_rear(dt: float) -> void:
	if body.model == null:
		return
	var target := -0.45 * _rear
	body.model.rotation.x = lerpf(body.model.rotation.x, target, clampf(8.0 * dt, 0.0, 1.0))

# --- Decals (§7 rule 2) ------------------------------------------------------------------------------------

static var _mats := {}
static func _decal_mat(c: Color) -> StandardMaterial3D:
	var key := c.to_html()
	if not _mats.has(key):
		var m := StandardMaterial3D.new()
		m.albedo_color = c
		m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		m.cull_mode = BaseMaterial3D.CULL_DISABLED
		m.no_depth_test = false
		_mats[key] = m
	return _mats[key]

func _decal(mesh: Mesh, at: Vector3, yaw: float, c: Color, lift := 0.06) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	mi.mesh = mesh
	mi.material_override = _decal_mat(c)
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	body.get_parent().add_child(mi)
	mi.global_position = Vector3(at.x, body.global_position.y + lift, at.z)
	mi.rotation.y = yaw
	_decals.append(mi)
	return mi

## A line on the ground from `a` to `b`, `width` wide: the drag's and the rush's (a dark edge under the colour).
func _line(a: Vector3, b: Vector3, width: float, _life: float, c: Color) -> void:
	var len := _flat(b - a).length()
	var mid := (a + b) * 0.5
	var yaw := atan2((b - a).x, (b - a).z)
	var edge := BoxMesh.new()
	edge.size = Vector3(width + 0.4, 0.01, len + 0.4)
	_decal(edge, mid, yaw, DARK_EDGE, 0.05)
	var fill := BoxMesh.new()
	fill.size = Vector3(width, 0.01, len)
	_decal(fill, mid, yaw, c, 0.07)

func _ring(at: Vector3, radius: float, _life: float, c: Color) -> void:
	var edge := CylinderMesh.new()
	edge.top_radius = radius + 0.25
	edge.bottom_radius = radius + 0.25
	edge.height = 0.01
	_decal(edge, at, 0.0, DARK_EDGE, 0.05)
	var fill := CylinderMesh.new()
	fill.top_radius = radius
	fill.bottom_radius = radius
	fill.height = 0.01
	_decal(fill, at, 0.0, c, 0.07)

## A fan in front (the bite's and the lash's): `arc` degrees, `reach` metres.
func _cone(at: Vector3, dir: Vector3, reach: float, arc: float, _life: float) -> void:
	for layer in 2:
		var r := reach + (0.3 if layer == 0 else 0.0)
		var st := SurfaceTool.new()
		st.begin(Mesh.PRIMITIVE_TRIANGLES)
		var n := 16
		var half := deg_to_rad(arc * 0.5) + (0.04 if layer == 0 else 0.0)
		for i in n:
			var a0 := -half + 2.0 * half * i / n
			var a1 := -half + 2.0 * half * (i + 1) / n
			st.add_vertex(Vector3.ZERO)
			st.add_vertex(Vector3(sin(a0), 0, cos(a0)) * r)
			st.add_vertex(Vector3(sin(a1), 0, cos(a1)) * r)
		_decal(st.commit(), at, atan2(dir.x, dir.z), DARK_EDGE if layer == 0 else DEEP_RED, 0.05 if layer == 0 else 0.07)

func _clear_decals() -> void:
	for d in _decals:
		if is_instance_valid(d):
			d.queue_free()
	_decals.clear()

func decal_count() -> int:
	return _decals.size()

# --- Helpers ------------------------------------------------------------------------------------------------

func _face(p: Vector3, dt: float, rate: float) -> void:
	var to := _flat(p - body.global_position)
	if to.length() < 0.05:
		return
	body.facing = body.facing.lerp(to.normalized(), clampf(rate * dt, 0.0, 1.0)).normalized()
	body.model.rotation.y = atan2(body.facing.x, body.facing.z)

func _in_cone(p: Vector3, reach: float, arc: float) -> bool:
	var d := _flat(p - body.global_position)
	if d.length() > reach:
		return false
	if d.length() < body.radius():
		return true
	return rad_to_deg(body.facing.angle_to(d.normalized())) <= arc * 0.5

func _near_segment(p: Vector3, a: Vector3, b: Vector3, r: float) -> bool:
	var q := Geometry3D.get_closest_point_to_segment(Vector3(p.x, 0, p.z), Vector3(a.x, 0, a.z), Vector3(b.x, 0, b.z))
	return Vector2(q.x - p.x, q.z - p.z).length() <= r

## Where a line from `a` along `dir` stops: `length` metres, or short of a wall (the yard's edge).
func _clip_line(a: Vector3, dir: Vector3, length: float) -> Vector3:
	var from := a + Vector3.UP
	var q := PhysicsRayQueryParameters3D.create(from, from + dir * length, 1)
	var hit := body.get_world_3d().direct_space_state.intersect_ray(q)
	if hit:
		length = maxf(1.0, from.distance_to(hit.position) - body.radius() - 0.3)
	return a + dir * length

func _ground(p: Vector3) -> Vector3:
	var map := body.get_world_3d().navigation_map
	return crowd.ground(NavigationServer3D.map_get_closest_point(map, p))

func _burst(at: Vector3) -> void:
	var fb = world.get("feedback")
	if fb:
		fb.burst(at)

func _sfx(id: String) -> void:
	var f = world.get("feel")
	if f:
		f.play(id)

func _now() -> float:
	return clock

static func _flat(v: Vector3) -> Vector3:
	v.y = 0.0
	return v
