extends Node
## Shared helpers for the test scenes in tools/tests/. A test extends this file, overrides run() (a
## coroutine) and calls check() for each rule. Output lines start with PASS or FAIL; the exit code is the
## number of failures (0 = pass). Tests strip joypad events first, and the hero ignores every pad but the tests'
## private one (TEST_PAD): a controller plugged into this PC would otherwise steer or re-mode the test player. A watchdog fails the test if run() never returns.

const WATCHDOG_S := 150.0

var fails := 0
var passes := 0
var watchdog_s := WATCHDOG_S   ## a long test may raise this in _init()

func check(ok: bool, what: String) -> void:
	print(("PASS " if ok else "FAIL ") + what)
	if ok:
		passes += 1
	else:
		fails += 1

const TEST_PAD := 7             ## the private joypad device id tests send real pad events on

func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	for action in InputMap.get_actions():
		for e in InputMap.action_get_events(action):
			if e is InputEventJoypadButton or e is InputEventJoypadMotion:
				InputMap.action_erase_event(action, e)
	# The bindings above are gone, but the hero still sees raw pad events (to know which device you use): a controller
	# switched on mid-run (it happened: an Xbox pad at 11:36 on 2026-11-29) turned him to pad mode and failed
	# test_movement's cursor-facing check. Only the tests' private pad counts.
	Player.only_pad_device = TEST_PAD
	get_window().size = Vector2i(1920, 1080)   # headless windows are 64x64; tests see the game's 16:9 view
	get_tree().create_timer(watchdog_s, true, false, true).timeout.connect(_on_watchdog)
	await run()
	print("%d checks passed, %d failed" % [passes, fails])
	get_tree().quit(mini(fails, 100))

func _on_watchdog() -> void:
	check(false, "test finished within %d s (watchdog)" % watchdog_s)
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

## The M1a strip with its packs, never touching the owner's save: saving goes to `save_path` (a user://test_*
## file the test deletes) or is off. Hit-stop is off unless a test turns it on (it slows game time). Drops are
## off unless `loot` (the M1a mechanic tests count potions and gold exactly; the M1b tests turn it on).
func make_strip(save_path := "", spawn := true, loot := false) -> Strip:
	Tuning.hit_stop = false
	var strip: Strip = load("res://scenes/main/strip.tscn").instantiate()
	strip.auto_spawn = false
	strip.with_loot = loot
	strip.load_on_start = save_path != ""
	strip.save_enabled = save_path != ""
	strip.save_path = save_path if save_path != "" else "user://test_unused.json"
	add_child(strip)
	await strip.navigation_ready()
	if spawn:
		strip.reset_area()
	await frames(2)
	return strip
