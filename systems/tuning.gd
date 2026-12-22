extends Node
## Placeholder numbers. One place to tune; tests and the bench may override them at start.
## Game rules that the plan defines as formulas (life, Warmth, XP, damage) live in systems/rules.gd; skill
## numbers in data/skills/leechwright.json; enemy families in data/enemies/*.tres.

# --- Camera: fixed high angle, follows the player (plan §3: 55° pitch, 45° diagonal, about 16 m, FOV 45). ---
var camera_pitch_deg := 55.0       ## degrees below the horizon
var camera_yaw_deg := 45.0         ## fixed world yaw of the view (0 = looking north)
var camera_distance := 16.0        ## metres from the player along the view ray
var camera_fov := 45.0
var camera_follow_speed := 10.0    ## higher = tighter follow; 0 = locked to the player
var camera_zoom_min := 11.0        ## mouse wheel zoom range (m); the plan's 16 m is the default
var camera_zoom_max := 22.0
var camera_zoom_step := 1.5
# The close view (the zoom_toggle action: V, or L3 on the pad): a smooth push in on the hero, Diablo IV style. The
# framing numbers sit here so a change to the hero's size only needs these (the normal view aims at his feet).
var camera_close_distance := 6.5   ## metres from the aim point along the view ray in the close view
var camera_close_pitch_deg := 40.0 ## a lower angle up close, so the hero is seen more from the side
var camera_close_fov := 45.0
var camera_aim_height := 0.0       ## the normal view aims this high above the hero's feet (m)
var camera_close_aim_height := 1.0 ## the close view aims at the hero's chest, so he stays centred (m)
var camera_zoom_time := 0.35       ## seconds for the push in or out (eased; real time, hit-stop doesn't slow it)
var occluder_fade := true          ## level blocks between the camera and the hero turn see-through

# --- Player movement ---
var player_speed := 6.5            ## m/s
var player_turn_speed := 14.0      ## rad/s
var npc_model_scale := 2.1         ## the stand-in townsfolk (Kenney mini, 0.78 m) at 1.63 m, a head under the hero (ART_DIRECTION "Scale")
var stick_deadzone := 0.2
var click_arrive_distance := 0.35  ## m: click-move stops this close to the clicked point
# Holding the left button (Player._tick_hold). Distances are the cursor's offset from the camera's focus on the
# ground, so the camera's follow lag never makes a near cursor look reached.
var hold_deadzone := 0.6           ## m: a held cursor this near the hero stops the walk (he only turns)
var hold_resume := 0.9             ## m: a stopped held walk starts again past this (no flicker on the dead zone's rim)
var hold_lookahead := 3.0          ## m: a held cursor nearer than this still walks the hero this far ahead
var hold_repath := 0.05            ## s between held-walk path asks (0: every tick)
var click_tap_time := 0.35         ## s: a press released sooner is a click (walk to the point); longer is a hold (stop on release)
var crowd_wade_slow := 0.7         ## speed factor while pushing through 3+ enemies (the crowd never fully blocks)

# --- Player combat feel (placeholders; the plan gives rates, not root times) ---
var cast_root_time := 0.22         ## s the hero stands still after starting a cast
var attack_root_time := 0.3        ## s for the basic attack
var input_buffer := 0.2            ## s a skill press is remembered while the hero is busy
var basic_attack_range := 2.4      ## m (the stub Gutting Lancet is a melee weapon)
var basic_attack_arc_deg := 100.0
var soft_aim_angle_deg := 30.0     ## plan §3 rule 4
var soft_aim_range := 15.0
var projectile_speed := 26.0       ## m/s, Leech Bolt
var shard_speed := 30.0            ## m/s, Clot Shards
var shard_range := 14.0            ## m (the plan gives no range for Clot Shards; placeholder)
var red_mist_slow_time := 2.0      ## s (the plan gives the 20% slow, not its length; placeholder)
var raise_radius := 10.0           ## m: Raise Thrall finds corpses this close to the aim point or the hero
var damage_numbers := true
var hit_stop := true
var auto_equip := true            ## picked-up gear goes straight into an empty slot it fits (owner 2026-12-03; Options)

# --- Dodge (plan §5, decided 2026-11-28; test values) ---
var dodge_distance := 4.0
var dodge_time := 0.35
var dodge_invuln := 0.2
var dodge_charges := 2
var dodge_recharge := 2.5

# --- Target lock (plan §3) ---
var lock_range := 20.0
var lock_cone_deg := 60.0
var lock_break_range := 25.0
var lock_jump_on_kill := true
var lock_jump_range := 8.0
var lock_flick_threshold := 0.85   ## right-stick deflection that counts as a flick

# --- Hit feedback (plan §9) ---
var hit_stop_ms := 50.0
var hit_stop_max_per_s := 4
var hit_stop_life_share := 0.25    ## only hits of 25%+ of the target's life, or elite kills
var blood_decal_life := 30.0

# --- Potions and the belt (plan §4.1) ---
var potion_time := 2.0             ## s a draught takes to work
var small_blood := 60.0             ## 2026-12-04 Skarrow pass (PENDING Tim; plan §4.1: 40): the belt at Skarrow held 160 life, the plan's budget 400
var small_warmth := 30.0
var fireside_plain := 0.35         ## share of max Life and max Warmth a Plain Fireside Draught restores at once
var fireside_full := 1.0           ## the same for a Full Fireside Draught
var refill_every_kills := 25

# --- Death (plan §4.1: no XP loss in Chapter I; the chapter of the zone you die in) ---
var death_gold_loss := 0.10
var death_xp_loss_by_chapter := [0.0, 0.04, 0.08]
var respawn_delay := 2.0
var start_gold := 0                ## M1b: gold drops now (M1a gave a new hero 200, having no drops); saves keep theirs

# --- Brannoc pulls coals (owner 2026-12-03: a small fee to take Cinders and gems back out of a socket; placeholders) ---
var unsocket_fee_base := 20        ## gold, whatever the item
var unsocket_fee_per_ilvl := 4     ## more gold per item level (the 2-socket lancet, ilvl 1: 24 gold; ilvl 30: 140)

# --- The Leech Bolt feel pass (2026-11-28). Visual and sound only: no rule reads these. F9 / Options. ---
var combat_feel := true            ## the whole pass: sounds, trail, light, hand start, flash, recoil, flinch, splash, wisp
var bolt_speed_feel := 33.0        ## m/s Leech Bolt flies at with the feel on (off: projectile_speed, M1a's 26)
var bolt_stretch := 2.2            ## the bolt's length / width
var bolt_trail_length := 2.4       ## m
var bolt_light_energy := 1.6       ## the small red light on each bolt (range 3.5 m)
var recoil_distance := 0.12        ## m the hero's model kicks back on a cast (the body does not move)
var recoil_time := 0.12
var flinch_distance := 0.18        ## m an enemy's model kicks along the bolt (the body does not move)
var flinch_time := 0.16
var kill_slide := 0.6              ## m a body slides along the killing bolt while it falls
var wisp_time := 0.3               ## s the red wisp takes from the enemy to the hero
## Footsteps (M3) come from the hero's run and walk clips: one per foot plant (assets/art/hero/gait.json).

# --- M2, the look test: Saltwick's fire square at night (GAME_PLAN.md §9, ART_DIRECTION.md). Visual and sound
# only: no rule reads these. The square (scenes/main/square.tscn) turns the night look on; the strip and the
# arena keep M1's look. Palette from §9: night #0b0f17, snow #c9d4e3, fire #ff8a2a, blood #8e0f14, eyes #5fe1ff. ---
var look_fog_density := 0.022      ## volumetric fog at night (the Whiteout divides it by whiteout_sight)
var look_fog_albedo := Color(0.58, 0.66, 0.82)
var look_fog_emission := Color(0.006, 0.010, 0.020)
var look_moon_energy := 0.3
var look_moon_color := Color(0.70, 0.79, 1.0)
var look_moon_fog := 0.35          ## how much the moon lights the fog
var look_ambient := Color(0.22, 0.31, 0.50)
var look_ambient_energy := 0.22
## Thread "Match night lighting to snowfall" (owner 2026-12-03: "it cant be a bright moonlight sky when its snowing").
## "overcast": it is snowing, so there is no moon. A low cloud deck lights everything softly from overhead (a dim top
## light with soft shadows that fall under things), the snow is the brightest surface and props read as darker shapes on
## it; a faint cold light radius round the hero. "clear": PR 41's moonlit night (look_moon_*), kept for a clear night
## with no snow falling (look_snow_ratio is 0 then). Visual only.
var look_sky := "overcast"
var overcast_light_energy := 0.3    ## the cloud deck's top light (straight down, so upward faces and the snow take most)
var overcast_light_color := Color(0.80, 0.85, 0.95)
var overcast_light_pitch := -84.0   ## degrees: nearly overhead, so shadows sit under things
var overcast_shadow_opacity := 0.55 ## soft contact shadows, never black
var overcast_shadow_blur := 4.0
var overcast_ambient := Color(0.34, 0.40, 0.54)  ## the light scattered between the snow and the cloud: less blue than the moon's sky
var overcast_ambient_energy := 0.36
var overcast_fog_albedo := Color(0.66, 0.70, 0.80)
var overcast_fog_inject := 0.45     ## how much the ambient lights the fog (the clear night: 0.25)
var overcast_backdrop := 0.7        ## the glacier and the wound, dimmed by the falling snow
var overcast_whiteout_light := 0.2  ## the top light in the Whiteout (the storm thickens the cloud)
var hero_radius_energy := 0.45      ## a faint cold light round the hero that lights the world (D2's light radius); 0 = off
var hero_radius_range := 9.0
var hero_radius_color := Color(0.78, 0.86, 1.0)
var look_fire_energy := 3.0        ## the fire: the only warm light (§9); it flickers round this
var look_fire_range := 14.0
var look_fire_fog := 0.8           ## the fire's glow in the fog
## Night-lighting pass (owner playtest 2026-12-03: "the brazier ... still pretty dark"): every fire, brazier and lantern
## throws a warm pool with a soft edge onto the snow, the people and the props round it. attenuation < 1 widens the
## bright middle of an omni light's falloff (Godot's curve, 1 = the default); size softens its shadows (metres).
var look_fire_attenuation := 0.75
var look_fire_size := 0.35
var look_hearth_energy := 4.5      ## the Mill's great fire (above its iron cage, so the ring and bars don't shade the snow)
var look_hearth_range := 16.0
var look_hearth_y := 2.9
var look_brazier_energy := 2.0     ## each brazier once the great fire is lit (no shadow)
var look_brazier_range := 7.0
var look_lantern_energy := 1.5     ## a junction lantern (town; outside the walls x1.3)
var look_lantern_range := 7.5
var look_clear_radius := 6.0       ## m: fog and falling snow thin within this of the hero (§9)
var look_clear_share := 0.8        ## share of the fog and snow taken away at the hero
var whiteout_clear_share := 0.55   ## in the Whiteout the clearing is thinner: the storm reaches the hero
var look_snow_ratio := 0.4         ## share of the snow particles falling at night (the Whiteout: 1.0)
var look_exposure := 0.95
var look_glow := 0.6              ## bloom intensity (emissive things above the threshold bloom)
var look_glow_threshold := 1.2
var look_contrast := 1.1
var look_saturation := 0.92
var look_grade := 1.0              ## the colour grade's strength (cool shadows and mids; warm and red kept)
var look_vignette := 0.45          ## darkening at the corners (0 = none)
var hero_warm_energy := 0.6        ## §9: a warm light on the hero (small, so it never reads as a second fire)
var hero_warm_range := 3.0
var hero_rim_energy := 2.2         ## §9: a cold rim light behind the hero (screen-up of it)
var hero_rim_range := 4.5
var hero_rim_color := Color(0.62, 0.8, 1.0)
## M3: the mask gives off a faint cold light of its own so it stays readable inside the dark hood under any light, at the
## game camera's height. Sheet 13's beaked mask: the light is tinted by the metal's own colour (Player.mask_material).
## The lenses never glow.
var hero_mask_glow := 2.5
## The breathing-coal in the beak (STORY_BIBLE "The mask"): its glow at the top of a breath, and seconds per breath.
var hero_coal_glow := 2.5
var hero_coal_breath := 3.6
## M4a owner playtest: a faint cold rim on the pines' needles (emission at grazing angles), so they read as trees at
## night, not dark blobs. 0 turns it off.
var pine_rim := 0.35
## Thread "Meshy props visible at night" (owner playtest 2026-12-03: the chest and the pot read as black shapes). The
## Meshy props wear the kit's night shader (systems/look/prop.gdshader: the wrapped moonlight, blue shadow fill, snow on
## top faces) over their own graded texture. Their textures are much darker than the kit's flat colours, so each slot's
## texture is lifted by its gain (dark iron most); the rim is the pines' faint cold edge. 1.0 / 0 = the texture as made.
var ai_prop_gain := {"kit_iron": 4.0, "kit_wood": 2.8, "kit_wood_dark": 3.0, "kit_stone": 1.8, "kit_bone": 1.15,
	"kit_snow": 1.0}
var ai_prop_rim := 0.3
## Prop plan batch 1 (owner review 2026-12-03): a further gain on an atlas's props, over their slot's. The standing stones
## stand within 2 m of the waypoint's lit ward flame and washed out white beside it.
var ai_atlas_gain := {"standing": 0.6}
var npc_rim := 0.3                 ## the townsfolk's cold rim, as the props'

## M4a, the owner's AI images (assets/art/ai/, logged in assets/AI_ASSETS.md): each use has its own switch.
var text_size := 1.0                  ## UI overhaul S10: menu text at 1.0 / 1.25 / 1.5 of the 1080p sizes (Options; session only for now)
var rarity_letters := true            ## S10 (D6): the rarity letter in an item tile's corner (Options)
var glyph_set := "xbox"               ## S10: button glyphs "xbox" or "playstation" (Options; keyboard keys follow the last device)
var cursor_size := 1.0                ## the mouse cursor's size, times its 1080p size (Options > Interface; owner 2026-12-03)
var cursor_color := "ember"            ## M+KB pass (owner 2026-12-03): the game cursor's colour, GameCursor.ORDER (Options)
var compare_start_off := false        ## UI overhaul D2: the inventory's compare toggle is remembered; on = always start off (Options)
var ai_icons := true                  ## inventory icons: the AI set (true) or M3's pipeline renders (false); Options
var hero_cloth_ai := true             ## the AI wool as a low-contrast detail on the mantle
var hero_mask_glow_color := Color(0.86, 0.9, 1.0)
var eye_color := Color(0.373, 0.882, 1.0)   ## #5fe1ff: the Leeched's glowing eyes (§9)
var eye_glow := 9.0                ## eye emission (above the bloom threshold: they bloom)
var enemy_rim := 0.6               ## the cold rim on enemies (a fresnel edge in their material)
var enemy_rim_color := Color(0.42, 0.68, 1.0)
var tell_glow_night := 1.8         ## an enemy's body glow while it winds up a blow, at night
# The Whiteout toggle (F10, Options). Visuals and readability only; its rules (monster levels, drops) are M4.
var whiteout := false
var whiteout_sight := 0.6          ## plan §8: sight -40% (fog density / 0.6)
var whiteout_snow_ratio := 1.0
var whiteout_snow_speed := 2.4     ## the snow falls and drifts this much faster
var whiteout_flake_size := 1.6     ## and the flakes are this much bigger
var whiteout_backdrop := 0.2       ## how much of the glacier and the wound still shows through the Whiteout
var whiteout_fog_albedo := Color(0.9, 0.93, 1.0)
var whiteout_fog_emission := Color(0.34, 0.37, 0.44)
var whiteout_moon := 0.2           ## the moon's energy in the Whiteout
var whiteout_outline_range := 12.0 ## m: enemy outlines within this (§8, §9)
var outline_width := 0.035         ## m
var outline_color := Color(0.03, 0.05, 0.09)
var outline_tell_color := Color(0.373, 0.882, 1.0)
# Footprints in the snow (night look; systems/look/footprints.gd). Visual only.
## A print goes down under each foot as it plants, with its footstep sound (Player.foot_planted, M3).
var footprint_life := 18.0         ## s a print lasts at night (it fades over the last two thirds)
var whiteout_footprint_life := 6.0 ## s in the Whiteout: the storm fills them in
var footprint_strength := 0.55     ## how dark a fresh print is (decal albedo mix)
var footprint_pool := 64

# The snow pass (systems/look/snow_flake.gdshader, snow_drift.gdshader, snow_ground.gdshader). Visual only.
var look_snow_gust := 0.9          ## m/s the gusts push the falling snow along the wind at night
var whiteout_snow_gust := 2.6
var look_drift_streaks := 0.14     ## blowing snow over the ground (the drift sheets' streaks)
var whiteout_drift_streaks := 0.32
var look_drift_mist := 0.08        ## the low mist over the ground
var whiteout_drift_mist := 0.16
var look_drift_speed := 2.2        ## m/s the blowing snow races along the ground
var whiteout_drift_speed := 6.0
# Blood on snow (night look): fresh hits brighter and steaming, then the palette's #8e0f14, gone after blood_decal_life.
var blood_fresh_time := 4.0        ## s a splash stays bright before it darkens to the palette's blood
var blood_fresh_glow := 0.6        ## a fresh splash's faint glow (it reads at night)
var blood_steam_time := 2.5        ## s fresh blood steams
# Leech Bolt at night (the feel pass restyled for the square; off with F9 like the rest of the pass).
var bolt_glow_night := 7.0         ## the bolt's emission (blooms)
var bolt_light_night := 2.0        ## its red light (range 4.5 m)
var bolt_trail_night := 3.2        ## m
var wisp_scale_night := 1.7        ## the returning wisp, against the strip's 0.17 m ember
var wisp_glow_night := 6.0
var wisp_light_night := 2.4        ## a small red light on each wisp (pooled)
var wisp_arc_night := 1.6          ## m the wisp's arc rises, so it clears the pack
var wisp_tail_night := 0.9         ## m: the short glowing tail behind each wisp
var wisp_arrive_flash := 2.2       ## the red flash at the hero when a wisp lands
# Open Vein's beam (the skill's numbers are data/skills/leechwright.json).
var beam_width := 0.5              ## m
var beam_glow := 3.2
var beam_flow := 2.6               ## how fast the blood runs back along the beam
var beam_light := 1.1              ## red light at the target end
var beam_pulse_every := 0.45       ## s between the beam's sound pulses

# --- Loot (plan §6; the tables are data/items/items.json) ---
var frozen_drops := true           ## M4d: §6's Frozen drops (rates in items.json "frozen", Loot.frozen_rate); false: none

# --- The M0 test skill (bench only): an area burst around the player. ---
var skill_radius := 6.0
var skill_damage := 40.0
var skill_cooldown := 0.6

# --- Enemies (defaults when a family leaves a number at 0) ---
var enemy_speed := 3.2
var enemy_health := 70.0           ## M0 bench enemies: two bursts
var enemy_attack_range := 1.6
var enemy_radius := 0.45           ## avoidance and collision radius
var enemy_repath_interval := 0.35  ## s between path queries at full rate
var enemy_avoidance := true
var enemy_collide := true          ## enemies collide with each other (M0 carry-over), not only avoid
var aggro_radius := 13.0
var pack_call_radius := 10.0       ## a pack wakes together
var thrall_cap := 16               ## hard cap (plan §5); Raise Thrall's count by rank is lower
var thrall_debug_full := false     ## F4: Raise Thrall fills the hard cap (the minion spike)
var thrall_follow := 6.0
var thrall_leash := 20.0
var thrall_teleport := 30.0
var thrall_engage := 15.0
var thrall_catchup := 1.15         ## following the hero (no foe), a minion walks at least this times the hero's speed (owner
                                   ## playtest 2026-12-01: Thralls at 6.0 m/s and Wailers at 5.0 fell behind a 6.5 m/s hero)
var corpse_cap := 40               ## plan §7: oldest fades first

# --- Crowd LOD (trick b). Every N frames, by distance band and visibility. ---
var lod_near := 14.0               ## m: inside this, update every frame
var lod_mid := 26.0                ## m: inside this, every 2nd frame; beyond, every 4th
var lod_offscreen_every := 8       ## off-screen enemies: every 8th frame
var lod_ai_scale := true           ## AI (repath, avoidance) slows down with the animation rate

# --- Two-tier crowd (trick c). Beyond this, enemies are drawn by the vertex-animation MultiMesh. ---
var vat_distance := 12.0
var vat_hysteresis := 1.5          ## m: swap back to a skeleton this much closer, so edges do not flicker
var vat_fps := 30.0                ## baked frames per second

# --- Perf (perf/world-frames, docs/PERF_RESULTS.md). Each keeps the look; off = as M4a shipped. ---
var enemy_shadow_cull := true      ## enemies whose shadow cannot reach the screen cast none (the moon's far splits drew them all)
var moon_shadow_fit := true        ## the moon's shadow reaches only as far as the camera sees (the first three splits unchanged)
var enemy_one_surface := true      ## part 2: a body drawn with one override material is one surface (one draw a pass, not 2)
## PROPOSED, owner's decision (perf part 2): 0 = off, as M4c (a woken hostile chases the hero anywhere). Above 0: a woken
## pack monster this many metres from where it stood gives up, walks home and waits there again (a hit wakes it again).
## It changes what the player meets (trains of followers end), so it is off; the bench can try it: tune=hostile_leash_m:40.
var hostile_leash_m := 0.0

# --- C1: the elite affixes that act over time (systems/combat/elite_affixes.gd; GAME_PLAN §7). ---
var kin_called_every := 10.0       ## s between a Kin-Called elite's calls (the plan's)
var kin_called_count := 3          ## Leeched per call (the plan's)
var kin_called_cap := 6            ## placeholder: most of its own callers alive at once
var kin_called_max_calls := 4      ## placeholder: calls per elite in all (12 Leeched), so a hero can't farm it for XP
var rime_trail_every := 0.4        ## placeholder: s between a Rime-Trail elite's patches while it moves
var rime_trail_life := 4.0         ## placeholder: s a patch lasts
var rime_trail_radius := 1.3       ## placeholder: m
var rime_trail_slow := 0.3         ## placeholder: share of the hero's speed lost in a patch

# --- C1: the Act 1 uniques' and sets' numbers the plan leaves out (placeholders; GAME_PLAN §6 gives the rest). ---
var millstone_slow := 0.3          ## The Millstone: a blocked attacker slowed 30% (the plan's)
var millstone_slow_s := 2.0        ## for 2 s (the plan's)
var mist_trail_s := 2.0            ## Weeping Hood: Red Mist's trail lasts 2 s (the plan's)
var mist_trail_slow := 0.3         ## and slows 30% (the plan's)
var hero_light_m := 8.0            ## placeholder: m the hero's light reaches for gear that reads it (the Saltwick Watch)
var fire_regen_m := 6.0            ## placeholder: m from a fire that counts as "near fire" (Grandmother's Mitten)

# --- C1: barks (systems/crowd/barks.gd; C1_BRIEF §4.7). ---
var bark_radius := 16.0            ## m: a speaker this near the hero
var bark_show_s := 2.0             ## s a bark stays over the speaker's head
var bark_family_cd := 12.0         ## s between barks per family
var bark_chance := 0.25            ## placeholder: chance per half-second look that someone near speaks (once the cooldown allows)

# --- World events (owner-approved plan 2026-12-03, docs/planning/WORLD_EVENTS_PLAN.md; scripts/world/zone_events.gd). ---
var event_use_reach := 2.6         ## placeholder: m from a sealed target or a downed ally to use it
var event_start_reach := 3.4       ## placeholder: m from the start stone to use it
var event_channel_step := 0.45     ## placeholder: m the hero may drift before a channel stops
var event_channel_drain := 0.2     ## placeholder: share of a full thaw lost each second while nobody works it
var event_raise_time := 2.0        ## placeholder: s to help a downed event ally up
var event_raise_share := 0.5       ## placeholder: share of its life a helped-up ally gets back
var event_leave_s := 10.0          ## placeholder: s before an event ally walking off is gone (if it has not arrived)
var event_ally_sight := 10.0       ## placeholder: m an event ally looks for a foe round itself
var event_pick_px := 56.0          ## placeholder: px at 1080p from a thing to use's middle that a click still picks it
var event_enter_default_r := 8.0   ## placeholder: m an enter event with no circle of its own reaches (hunt)
