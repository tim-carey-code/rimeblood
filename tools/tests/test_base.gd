extends Node
## Shared helpers for the test scenes in tools/tests/. A test extends this file, overrides run() (a
## coroutine) and calls check() for each rule. Output lines start with PASS or FAIL; the exit code is the
## number of failures (0 = pass). Tests strip joypad events first: a controller plugged into this PC would
## otherwise steer the test player. A watchdog fails the test if run() never returns.

const WATCHDOG_S := 150.0

var fails := 0
var passes := 0

func check(ok: bool, what: String) -> void:
	print(("PASS " if ok else "FAIL ") + what)
	if ok:
		passes += 1
	else:
		fails += 1

func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	for action in InputMap.get_actions():
		for e in InputMap.action_get_events(action):
			if e is InputEventJoypadButton or e is InputEventJoypadMotion:
				InputMap.action_erase_event(action, e)
	get_window().size = Vector2i(1920, 1080)   # headless windows are 64x64; tests see the game's 16:9 view
	get_tree().create_timer(WATCHDOG_S, true, false, true).timeout.connect(_on_watchdog)
	await run()
	print("%d checks passed, %d failed" % [passes, fails])
	get_tree().quit(mini(fails, 100))

func _on_watchdog() -> void:
	check(false, "test finished within %d s (watchdog)" % WATCHDOG_S)
	get_tree().quit(100)

## Override in each test.
func run() -> void:
	pass

func frames(n: int) -> void:
	for i in n:
		await get_tree().physics_frame

## The arena without its play-mode spawner, with the navigation map synced.
func make_arena() -> Arena:
	var arena: Arena = load("res://scenes/main/arena.tscn").instantiate()
	arena.auto_spawn = false
	add_child(arena)
	await arena.navigation_ready()
	return arena
