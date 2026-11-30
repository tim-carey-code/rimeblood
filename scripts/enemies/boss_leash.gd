class_name BossLeash
extends RefCounted
## When a boss gives up on the hero (owner decision 2026-11-30; shared by every boss brain: SledgeHound, Skarrow).
## - While the fight is on there is no leash: kiting him far does not reset him.
## - He leashes only when the hero is beyond FAR_M of him AND neither has hit the other for IDLE_S. He then WALKS home
##   (a teleport only if he cannot get there in WALK_LIMIT_S) and KEEPS his health and phase: no heal on a leash.
## - He wakes again when the hero comes within his wake radius (or hits him).
## - He heals in full only after the hero has stayed away REGEN_S, or by the plan's rules: the hero's death resets a boss
##   (§4.1), and so does a reload (§10's area reset). Leaving the zone or a town portal keeps his health for REGEN_S
##   (Overworld.boss_memory).
## The town portal's "boss room" is a separate radius (data/bosses/*.json "room").

const FAR_M := 60.0
const IDLE_S := 8.0
const WALK_LIMIT_S := 20.0
const REGEN_S := 300.0

var leashed := false             ## walking (or standing) home after a leash, health kept
var last_exchange := -1.0e9      ## the brain's clock at the last hit either way (or the wake)
var walk_t := 0.0
var since_leash := 0.0
var leashes := 0                 ## leashes so far (tests)
var _health_seen := -1.0
var _hits_seen := -1

## Notes a hit either way since the last tick (the boss lost life, or the hero took a blow).
func note(clock: float, body: Enemy, hero: Player) -> void:
	if (_health_seen >= 0.0 and body.health < _health_seen - 0.001) or (_hits_seen >= 0 and hero.hits_taken != _hits_seen):
		last_exchange = clock
	_health_seen = body.health
	_hits_seen = hero.hits_taken

## Time to give up: the hero far off and nothing exchanged for IDLE_S.
func due(clock: float, body: Enemy, hero: Player) -> bool:
	var d := Vector2(hero.global_position.x - body.global_position.x, hero.global_position.z - body.global_position.z).length()
	return d > FAR_M and clock - last_exchange >= IDLE_S

func begin() -> void:
	leashed = true
	walk_t = 0.0
	since_leash = 0.0
	leashes += 1

func end() -> void:
	leashed = false

## Walks `body` home while leashed: true once there. A teleport if the walk takes too long (unreachable).
func walk_home(body: Enemy, home: Vector3, dt: float, map: RID) -> bool:
	walk_t += dt
	since_leash += dt
	var flat := Vector2(home.x - body.global_position.x, home.z - body.global_position.z)
	if flat.length() <= 1.0:
		body.desired_velocity = Vector3.ZERO
		body.safe_velocity = Vector3.ZERO
		return true
	if walk_t > WALK_LIMIT_S:
		body.global_position = home
		body.reset_physics_interpolation()
		return true
	body._walk_to(home, 0.8, dt, map, false)
	return false

## Long enough away for a full heal.
func regen_due() -> bool:
	return leashed and since_leash >= REGEN_S
