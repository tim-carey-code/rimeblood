extends Node
## Renders the notice dot (`UiSkin.draw_notice_dot`, the pulsing ember on tabs with unspent points) in the menu, so its
## look can be judged and tweaked: the hero `tools/play.sh ui` starts with 3 stat and 2 skill points unspent, the
## Character and Skills tabs at the pulse's peak, a strip of frames across one pulse (for a GIF), and the top bar once
## per look in VARIANTS (try a look here before changing `UiSkin.notice`). Silent; the owner's save is never touched.
## Run at 1920 x 1080 under Xvfb with software Vulkan, frames outside the repo:
##   env -u WAYLAND_DISPLAY VK_ICD_FILENAMES=/usr/share/vulkan/icd.d/lvp_icd.json \
##     xvfb-run -a -s "-screen 0 1920x1080x24" godot --display-driver x11 --audio-driver Dummy --resolution 1920x1080 \
##     --path . res://tools/capture/capture_notice_dot.tscn -- out=$HOME/.cache/rimeblood-agents/scratch/notice-dot
## `frames=0` skips the pulse strip; `variants=0` skips the variants.

## name -> the keys of UiSkin.notice it changes.
const VARIANTS := {
	"a_ember": {},
	"b_gold": {"core": Color("#fff1b8"), "glow": Color("#f2c14e")},
	"c_small": {"radius": 3.5, "glow_radius": 11.0},
	"d_bright": {"radius": 5.5, "glow_radius": 24.0},
}
const FRAMES := 24

var out_dir := ""
var world: Overworld

func _ready() -> void:
	Player.only_pad_device = 7
	var frames := true
	var variants := true
	for a in OS.get_cmdline_user_args():
		if a.begins_with("out="):
			out_dir = a.trim_prefix("out=")
		elif a == "frames=0":
			frames = false
		elif a == "variants=0":
			variants = false
	if out_dir == "" or out_dir.begins_with("res://") or out_dir.begins_with("/tmp"):
		push_error("capture_notice_dot: give out=<absolute dir outside the repo and /tmp>")
		get_tree().quit(1)
		return
	DirAccess.make_dir_recursive_absolute(out_dir)
	get_window().size = Vector2i(1920, 1080)
	Tuning.hit_stop = false
	Tuning.whiteout = false
	world = load("res://scenes/main/world.tscn").instantiate()
	world.ui_check = true
	world.save_path = "user://capture_notice_unused.json"
	add_child(world)
	for i in 900:
		if world.ready_done:
			break
		await get_tree().process_frame
	await _wait(30)
	var hero := world.player
	hero.god = true
	hero.device = Player.Device.PAD
	hero.state.stat_points = 3
	hero.state.skill_points = 2
	var menu := world.menu
	var base: Dictionary = UiSkin.notice.duplicate()
	var period := float(base.period)
	UiSkin.notice.period = 0.0                       # stills at the pulse's peak
	menu.open_inventory()
	await _wait(10)
	for t: Array in [[GameMenu.TAB_CHARACTER, "character"], [GameMenu.TAB_SKILLS, "skills"]]:
		menu.tabs.current_tab = t[0]
		await _wait(10)
		await _shot(t[1])
	menu.tabs.current_tab = GameMenu.TAB_INVENTORY
	await _wait(10)
	await _shot("top_bar", Rect2i(0, 0, 900, 84))
	if variants:
		for v: String in VARIANTS:
			UiSkin.notice = base.duplicate()
			UiSkin.notice.period = 0.0
			UiSkin.notice.merge(VARIANTS[v], true)
			await _wait(3)
			await _shot("variant_" + v, Rect2i(0, 0, 900, 84))
	if frames:
		# One pulse, FRAMES frames: the time is faked by moving the period's phase, so the strip is even whatever the
		# software renderer's frame rate.
		UiSkin.notice = base.duplicate()
		for f in FRAMES:
			UiSkin.notice.period = period
			UiSkin.notice_time = float(f) / FRAMES * period
			await _wait(2)
			await _shot("pulse_%02d" % f, Rect2i(0, 0, 900, 84))
		UiSkin.notice_time = -1.0
	UiSkin.notice = base
	menu.close()
	get_tree().quit(0)

func _wait(n: int) -> void:
	for i in n:
		await get_tree().process_frame

func _shot(name: String, crop := Rect2i()) -> void:
	await RenderingServer.frame_post_draw
	var img := get_viewport().get_texture().get_image()
	if crop.size != Vector2i.ZERO:
		img = img.get_region(crop)
	var path := out_dir.path_join(name + ".png")
	img.save_png(path)
	print("capture_notice_dot: ", path)
