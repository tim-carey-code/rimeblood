class_name DebugFlags
## Test flags for exploring the game (owner, 2026-12-03): `tools/play.sh road -- god nomobs unlock`. They combine, and
## while any is (or was) on, nothing is written to a save: `god` and `nomobs` still load the slot's hero, read-only, and
## `unlock` starts a fresh one. A game action rebound to F11 / F12 keeps the key. Debug builds only:
## a release export ignores every flag and the F11 / F12 toggles (`OS.is_debug_build()`).
##   god     no life lost to hits, no Warmth spent, no death
##   nomobs  no packs, bosses, events or Whiteout elites spawn (bosses and events stay as they are, for later)
##   unlock  a new level 30 hero with Rare gear and spare skill points; every waypoint found, every quest and
##           boss flag done, so every gate, door and stair is open
## In play (debug builds): F11 flips god, F12 flips nomobs (turning it on also clears the hostiles about).

static var god := false
static var nomobs := false
static var unlock := false
static var _parsed := false

const UNLOCK_LEVEL := 30

## Whether this build may use test flags at all.
static func allowed() -> bool:
	return OS.is_debug_build()

## Reads the flags from the command line once (after `--`). Tests may set the vars directly after calling this.
static func parse(args: PackedStringArray = OS.get_cmdline_user_args()) -> void:
	_parsed = true
	if not allowed():
		god = false
		nomobs = false
		unlock = false
		return
	god = "god" in args
	nomobs = "nomobs" in args
	unlock = "unlock" in args

static func ensure_parsed() -> void:
	if not _parsed:
		parse()

## Any test flag is on: the run must not save.
static func any() -> bool:
	ensure_parsed()
	return allowed() and (god or nomobs or unlock)

static func god_on() -> bool:
	ensure_parsed()
	return allowed() and god

static func nomobs_on() -> bool:
	ensure_parsed()
	return allowed() and nomobs

static func unlock_on() -> bool:
	ensure_parsed()
	return allowed() and unlock

## Tests: back to all off (and parsed, so the command line is not read again).
static func reset() -> void:
	_parsed = true
	god = false
	nomobs = false
	unlock = false
