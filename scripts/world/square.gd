class_name Square
extends Strip
## M2, the look test (GAME_PLAN.md "M2: look test, one beautiful room"): Saltwick's fire square at night and 50 m of
## road along a cliff, built by tools/build_square.gd from scripts/world/square_layout.gd and dressed at run time
## (scripts/world/square_dressing.gd). The night look (systems/look/night_look.gd) is on here and nowhere else.
## It plays like the strip: 20 Leeched in four packs on the road, drops, rest at the fire to fill the road again.
## Open Vein is lent to the hero for this scene at any level (on skill slot 4: RT / 4) and never saved.
## The owner's hero is loaded read-only: nothing here writes the save (start with -- keep_save to let it).
##   tools/play.sh square
## M3: `tools/play.sh gear` (the argument `gear`) starts a fresh, never-saved hero with the M3 gear (GearKit).

var dressing: SquareDressing
var _read_only := false               ## the owner's save is read, never written (unless -- keep_save)
var gear_kit := false                 ## M3: a fresh hero with the M3 gear (the argument `gear`); never saved
var kit := "gear"                     ## which GearKit: "gear" (M3) or "glows" (the tint and trim check, `glows`)

func _init() -> void:
	night_look = true

func _ready() -> void:
	var keep := false
	for a in OS.get_cmdline_user_args():
		if a == "keep_save":
			keep = true
		elif a == "gear" or a == "glows":
			gear_kit = true
			kit = a
	if not keep or gear_kit:
		_read_only = true
	if gear_kit:
		load_on_start = false
	super._ready()

## The scene's things: houses, pines, the cliff lip, the fire, the backdrop (before the look reads them).
func _before_look() -> void:
	dressing = SquareDressing.new()
	dressing.name = "Dressing"
	add_child(dressing)
	dressing.build(self)

func on_state_loaded() -> void:
	if gear_kit:
		GearKit.apply(player.state, kit)
	super.on_state_loaded()
	lend_open_vein()

## Open Vein at any level, on slot 4 (RT / 4), for this scene only (not saved: CharacterState.granted).
func lend_open_vein() -> void:
	var st := player.state
	if st.rank("open_vein") <= 0:
		st.granted["open_vein"] = 1
	st.assign_slot(5, "open_vein")

## The potions by the fire (M1a) glow less at night: the fire is the warm thing in the square.
func _add_pickup(pos: Vector3, kind: String) -> void:
	super._add_pickup(pos, kind)
	var mi: MeshInstance3D = _pickups[_pickups.size() - 1].node
	var m := mi.material_override as StandardMaterial3D
	m.albedo_color = m.albedo_color.darkened(0.35)
	m.emission_energy_multiplier = 0.12

func respawn_point() -> Vector3:
	return SquareDressing.L.HERO_START

func nav_probe_point() -> Vector3:
	return SquareDressing.L.HERO_START

func save_game() -> void:
	if not _read_only:
		super.save_game()
