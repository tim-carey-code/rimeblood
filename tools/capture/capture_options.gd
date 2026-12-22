extends Node
## Renders the Options tab's pages (owner 2026-12-03) to PNG on a virtual display, never the owner's desktop: Video,
## Audio, Interface, Gameplay, Controls, a rebind listening, staged window values, the Apply / Discard box, the keep-or-go-back box, play with the HUD at 130%, and the frame-rate counter (on the page, in play at 100% and 130%), in
## Saltwick with the `tools/play.sh ui` hero (never saved). Settings stay in memory (a scene under res://tools/).
## Run at the window size you want (1920x1080, or the ultrawide 3440x1440), frames outside the repo:
##   xvfb-run -a -s "-screen 0 3440x1440x24" godot --display-driver x11 --audio-driver Dummy --resolution 3440x1440 \
##     --path . res://tools/capture/capture_options.tscn -- out=$HOME/.cache/rimeblood-agents/scratch/options window=3440x1440
## `prefix=` prefixes the file names.

var out_dir := ""
var prefix := ""
var world: Overworld

func _ready() -> void:
	Player.only_pad_device = 7
	var win := Vector2i(1920, 1080)
	for a in OS.get_cmdline_user_args():
		if a.begins_with("out="):
			out_dir = a.trim_prefix("out=")
		elif a.begins_with("prefix="):
			prefix = a.trim_prefix("prefix=")
		elif a.begins_with("window="):
			var wh := a.trim_prefix("window=").split("x")
			win = Vector2i(int(wh[0]), int(wh[1]))
	if out_dir == "" or out_dir.begins_with("res://") or out_dir.begins_with("/tmp"):
		push_error("capture_options: give out=<absolute dir outside the repo and /tmp>")
		get_tree().quit(1)
		return
	DirAccess.make_dir_recursive_absolute(out_dir)
	get_window().size = win
	Tuning.hit_stop = false
	Tuning.whiteout = false
	world = load("res://scenes/main/world.tscn").instantiate()
	world.ui_check = true
	world.save_path = "user://capture_ui_unused.json"
	add_child(world)
	for i in 900:
		if world.ready_done:
			break
		await get_tree().process_frame
	await _wait(30)
	world.player.god = true
	world.player.device = Player.Device.PAD
	var menu := world.menu
	var ov := menu.options
	menu.open(GameMenu.TAB_OPTIONS)
	for p: String in OptionsView.PAGES:
		ov.set_page(p)
		await _wait(8)
		await _shot("options_" + p)
	ov.set_page("audio")
	ov.set_cursor("rows", "audio/music")
	await _wait(4)
	await _shot("options_audio_music")
	ov.set_page("controls")
	ov.set_cursor("rows", "bind:dodge|kbm")
	ov.start_listen("dodge", false)
	await _wait(6)
	await _shot("options_controls_listening")
	ov.listening = {}
	ov.set_page("video")
	ov.set_cursor("rows", "video/window_mode")
	ov.set_value(ov.row("video/window_mode"), "borderless")
	ov.set_value(ov.row("video/resolution"), "1280x720")
	await _wait(6)
	await _shot("options_video_staged")
	ov.set_page("audio")                 # leaving with values not applied: Apply, Discard or Keep editing
	await _wait(6)
	await _shot("options_video_leave")
	ov.finish_leave("stay")
	ov.apply_staged()
	await _wait(6)
	await _shot("options_video_keep")
	ov.finish_keep(false)
	ov.set_cursor("foot", "quit")
	await _wait(4)
	await _shot("options_video_quit")
	world.player.device = Player.Device.KBM
	ov.set_page("interface")
	ov.set_cursor("rows", "interface/hud_scale")
	await _wait(6)
	await _shot("options_interface_mouse")
	menu.close()
	Settings.set_value("interface", "hud_scale", 1.3)
	await _wait(10)
	await _shot("play_hud130")
	Settings.set_value("interface", "hud_scale", 1.0)
	await _wait(10)
	await _shot("play_hud100")
	# Video > Show frame rate: on the page, over the menu, and in play at HUD size 100% and 130%.
	world.player.device = Player.Device.PAD
	menu.open(GameMenu.TAB_OPTIONS)
	ov.set_page("video")
	ov.set_cursor("rows", "video/show_fps")
	Settings.set_value("video", "show_fps", true)
	await _wait(90)
	await _shot("options_video_show_fps")
	menu.close()
	await _wait(60)
	await _shot("play_fps_hud100")
	Settings.set_value("interface", "hud_scale", 1.3)
	await _wait(60)
	await _shot("play_fps_hud130")
	Settings.set_value("interface", "hud_scale", 1.0)
	Settings.set_value("video", "show_fps", false)
	get_tree().quit(0)

func _wait(n: int) -> void:
	for i in n:
		await get_tree().process_frame

func _shot(name: String) -> void:
	await RenderingServer.frame_post_draw
	var img := get_viewport().get_texture().get_image()
	var path := out_dir.path_join(prefix + name + ".png")
	img.save_png(path)
	print("capture_options: ", path)
