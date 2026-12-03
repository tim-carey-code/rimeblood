class_name Ambience
extends Node
## M2, the square's ambient sound (only two slots, code-made stand-ins until the owner records his own): the fire's
## crackle from the fire itself (positional, louder as you come near) and a wind bed everywhere, a little stronger
## in the Whiteout. Both are SoundBank slots (amb_fire, amb_wind; docs/SOUNDS.md), so a file named for the slot
## replaces them. Under the Dummy driver (tests, captures) nothing plays; the slots are only recorded.

var fire_player: AudioStreamPlayer3D
var wind_player: AudioStreamPlayer
var started: Array[String] = []        ## slots this ambience would play (tests read it under the Dummy driver)
var sounds := true

func setup(fire: Node3D) -> void:
	sounds = AudioServer.get_driver_name() != "Dummy"
	wind_player = AudioStreamPlayer.new()
	wind_player.name = "Wind"
	wind_player.bus = "Ambience"           # Options: the Ambience volume (systems/settings.gd)
	add_child(wind_player)
	if fire:
		fire_player = AudioStreamPlayer3D.new()
		fire_player.name = "FireCrackle"
		fire_player.bus = "Ambience"
		fire_player.unit_size = 4.0
		fire_player.max_distance = 30.0
		fire.add_child(fire_player)
	_start(wind_player, "amb_wind")
	if fire_player:
		_start(fire_player, "amb_fire")

func _start(p: Node, slot: String) -> void:
	started.append(slot)
	if not sounds:
		return
	var s := SoundBank.loop_stream(slot)
	if s == null:
		return
	p.set("stream", s)
	p.set("volume_db", SoundBank.volume_db(slot))
	p.call("play")

func set_whiteout(on: bool) -> void:
	if wind_player:
		wind_player.volume_db = SoundBank.volume_db("amb_wind") + (5.0 if on else 0.0)

func _exit_tree() -> void:
	for p in [wind_player, fire_player]:
		if p:
			p.call("stop")
			p.set("stream", null)
