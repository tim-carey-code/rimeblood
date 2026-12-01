# M2 results: the look test, "one beautiful room"

Date: 2026-11-28. Branch `m2/look-test` (from `main` at 70d3234). Godot 4.7.2-stable, Forward+, Jolt, typed
GDScript. Built and checked by an agent on the owner's PC, **headless or on a virtual display with software
Vulkan only**: no gamepad in hand, no GPU numbers, no sound through speakers, no play feel. Those are the owner's
checks ([PLAYTEST.md](PLAYTEST.md)). Scope: GAME_PLAN.md §9 and "M2: look test", nothing cut.

## What M2 is

A new scene, **Saltwick's fire square at night plus 52 m of road along a cliff** (`scenes/main/square.tscn`,
started with `tools/play.sh square`). It plays like the M1 strip (the same hero, skills, drops, potions, rest at the
fire to refill the road), with the night look on. The M1 strip (the main scene) keeps M1's look unchanged.

- **The scene** (`scripts/world/square_layout.gd`, one table for both the builder and the dressing): the square
  (18 x 18 m) round the fire, five houses with lit windows and snowed roofs, benches, a cart, log stacks, pine
  groves and rocks, the cliff lip with a broken fence along the road's left, and the overlook at its end. Beyond
  the lip, far below and out of reach: the valley, its drifting mist, the glacier wall and **the red wound**
  (ART_DIRECTION sheet 09) spilling red into the mist. `tools/build_square.gd` makes the colliders and bakes the
  navmesh (committed, like the arena); `scripts/world/square_dressing.gd` builds what you see at run time.
  Models are Kenney placeholders (below); M3 is the art route.
- **The night look** (`systems/look/night_look.gd`, one node, every value in `Tuning`): night `#0b0f17`, a cold
  moon with 4-split shadows, a cold ambient; **volumetric fog** lit by the moon and glowing round the fire;
  **falling snow** in two particle layers; **the snow shader** on the ground (`snow_ground.gdshader`: the
  palette's `#c9d4e3`, drifts, glints, a trodden grey path along the road and round the fire, and **blue in the
  shadows** through a custom light function); props pushed cold and dark with snow settled on every upward face
  (`prop.gdshader`); **firelight** (`#ff8a2a`, flickering, shadowed, the only warm light; flames, embers and
  smoke that bloom); **post**: ACES tonemap, **bloom** (only emissive things pass the threshold), contrast and
  saturation, **a colour grade** as a 17³ lookup table (shadows and mid-tones pushed cold, warm and red hues
  kept), **a vignette**, SSAO.
- **Blood on snow** (`systems/combat/feedback.gd`, night only): splashes land bright and faintly glowing
  (`blood_fresh_time` 4 s), **steam** for 2.5 s, darken to the palette's `#8e0f14` and are **gone at 30 s**.
- **Leech Bolt, restyled for the night** (`systems/combat/combat_feel.gd`; still behind F9): a brighter bolt and
  trail that bloom and cut through the fog, a bigger glowing wisp with a tail and a small red light, a red flash
  at the hero when it lands. Its rules are unchanged (6-10 x gear, 2 casts a second, 22 m).
- **Open Vein, built** (GAME_PLAN §5; `scripts/player/leechwright_skills.gd`, `data/skills/leechwright.json`): hold
  to drain one enemy within 12 m, 24 Blood damage a second (+16% a rank, +5% per placed Leech Bolt point, and
  Leech Bolt gets +6% per placed Open Vein point), heals 10% of the damage, 4 Warmth a second, ticks every 0.25 s.
  Gate 6, needs Leech Bolt, as planned; **in the square it is lent at any level on slot 4 (RT / 4) and never
  saved** (`CharacterState.granted`). Its look (`systems/combat/vein_beam.gd`, `beam.gdshader`): a ribbon of blood
  from the target to the hero's hand with clots running back along it, red light at both ends, blood on the snow
  under the target. A code-made sound pulse (`open_vein` slot).
- **20 Hollowed** in four packs on the road (levels 1-2, as on the strip); drops on; the game's crowd preset (b).
- **The §9 readability rules**, all on:
  - a small warm light and a cold rim light on the hero, on their own render layer, so they light only him;
  - the Hollowed: **cyan eyes `#5fe1ff`** that bloom (the model's own eye texture cell, so they follow every
    animation) and a **cold rim** on the silhouette (`enemy_night.gdshader`); while one winds up a blow (the
    tell) its body glows cyan; the dying lose their eyes;
  - **outlines within 12 m in the Whiteout** (dark; cyan during a tell), none beyond 12 m or outside the Whiteout;
  - **labels and beams draw above the fog**: item labels are drawn on the screen (`scripts/ui/label_overlay.gd`, on
    a dark plate, above the fog, the grade and the bloom, so rarity colours stay exact; clicks still line up);
    drop beams, Open Vein's ribbon and Leech Bolt's bolt are drawn without fog;
  - **fog and snow thin within 6 m of the hero** (a negative-density fog volume and the snow shader follow him);
  - blood decals gone after 30 s.
- **The Whiteout toggle** (F10, or Options for the pad): fog density / 0.6 (**sight -40%**), paler and brighter
  fog, heavier, bigger, faster, wind-blown snow, a dimmer moon, the glacier and the wound fading behind the storm,
  the wind 5 dB louder, enemy outlines within 12 m, footprints filled in faster. **Visuals and readability only**;
  the Whiteout's rules (§8: monster level, density, drops, the 20-minute timer) are M4.
- **Footprints** (first in the cut order; built): the hero leaves boot prints, left and right, a blue shadow in the
  snow, fading over 18 s (6 s in the Whiteout); 64 pooled decals (`systems/look/footprints.gd`).
- **Ambience**: two looping code-made stand-ins, the fire (positional) and the wind ([SOUNDS.md](SOUNDS.md)).
- **The owner's save is read, never written** in the square (start with `-- keep_save` to allow it).

## Kits used

| Kit | Author | Licence | Files | Where |
|---|---|---|---|---|
| Fantasy Town Kit 2.0 | Kenney | CC0 1.0 | 16 models + colour map | `assets/props/kenney_town/` (licence beside them) |
| Nature Kit 2.1 | Kenney | CC0 1.0 | 22 models | `assets/props/kenney_nature/` (licence beside them) |

Both were fetched by the agent from kenney.nl (the official pages; archives kept in
`~/.local/share/rimeblood-agents/downloads/`, sha256 in [assets/CREDITS.md](../assets/CREDITS.md)); every file in
the repo is byte-identical to the archive's. The first fetch of each page returned 403 Forbidden; a second fetch
worked. No download stayed blocked. No paid kit, no AI asset. The Hollowed (KayKit Skeleton Minion) and the hero
(Kenney Mini Characters) are M0/M1's models.

## Verification (all by agent, headless or on a virtual display)

`tools/run_tests.sh`, run twice on the final commit: **the import check and 18 test scenes, 748 checks, 0
failures, 0 script errors, no engine ERROR lines**, the two runs line for line the same (about 4 minutes each).
New in M2 (four scenes, 150 checks):

| Test | What it proves |
|---|---|
| `tools/tests/test_square.tscn` (27 checks) | The square as `tools/play.sh square` starts it: 20 Hollowed spawn by themselves, every one and the end of the road reachable on the navmesh, the road at least 50 m, nothing walkable near the backdrop or below the cliff, the hero stops at the cliff edge, the dressing (5 houses, lit windows, pines, the fire, the backdrop), Open Vein lent and not saved, **no save written**, then **900 frames through the real input actions** (walk the road, Leech Bolt, Open Vein held on its slot, the basic attack, a dodge, F9 and F10 twice each) |
| `tools/tests/test_look.tscn` (70 checks) | Every §9 rule above: the eye colour and that only the eyes glow, the rim, the tell material, the hero's two lights (warm and cold, only on him, placed right), the 6 m clearing in fog and snow that follows him, screen labels above fog, grade and bloom with exact rarity colour, beams without fog, the Whiteout (sight -40%, everything it changes and back exactly, outlines at 7 m on and 15 m off, walking in and out of 12 m, the Options switch and F10), the night Leech Bolt and F9 turning all of it off and on, fresh blood bright, glowing and steaming, `#8e0f14` later, gone at 30 s, the grade keeping fire and blood, `#0b0f17`, the fire the only warm light, the ambience looping, **footprints** (one every 0.62 m, along the line walked, toe forward, pooled, 18 s and 6 s, gone) |
| `tools/tests/test_open_vein.tscn` (38 checks) | Open Vein on the M1 strip: §5's numbers in the data, gate 6 and its need, 24 a second at rank 1, +16% a rank, both synergies (placed points only; free and lent ranks give none), the gear bracket, 4 ticks a second, the 10% heal, 4 Warmth a second, rooted while channelling, the 12 m reach, the lock picks the target, the next enemy when the target dies, a dodge breaks it, it stops when Warmth runs out, slot 4's button holds it, no hit-stop from ticks, its sound slot, F9 off leaves it working |
| `tools/tests/test_m2_bench.tscn` (15 checks) | The M2 bench's logic headless: the pass rule's arithmetic, both legs walked and fought with the full look on, the summary written, never to the owner's file |

**Every M1 test passes with the same check counts as on `main` (70d3234):** `test_bench` 25, `test_combat` 70,
`test_crowd_modes` 24, `test_enemies` 12, `test_feel` 65, `test_inventory` 57, `test_items` 125, `test_loot_loop` 53,
`test_loot_stats` 14, `test_movement` 27, `test_navmesh` 10, `test_playthrough` 37, `test_rules` 60, `test_smoke` 18
(597 checks plus the import check; `main` itself, run the same day: 15 steps, 598 checks, 0 failures).

**900+ frames headless:** `godot --headless --audio-driver Dummy --fixed-fps 60 --path . res://scenes/main/square.tscn --quit-after 1200 -- save=off`
ran the square for 1,200 frames, exit 0, no errors or warnings; the same for the main scene (the M1 strip).
`test_square` and `test_smoke` each drive 900 frames through the real input actions.

**Screenshots and clip** (software Vulkan on a virtual display, 1920 x 1080; looks only, the frame rate there means
nothing), in `~/.local/share/rimeblood-agents/evidence/m2/`:

| File | What it shows |
|---|---|
| `m2_1_square.png` | The square from the game camera: the fire (the only warm light), its glow in the fog, benches, a cart, the houses' lit windows, snow falling, blue shadows, the hero's footprints behind him |
| `m2_2_fight_blood_on_snow.png` | A pack at the cliff fence: cyan eyes, Open Vein's beam, blood on the snow, damage numbers |
| `m2_3_rare_label_and_beam.png` | Drops in the fog: the Rare's yellow label and beam, Magic blue, a plain white, gold; steaming blood |
| `m2_4_road_and_horizon.png` | The road along the cliff, the valley mist, the wound's red spill over the edge |
| `m2_5_whiteout.png` | The Whiteout: pale fog, heavy snow, outlines on the near pack, two Hollowed glowing cyan in their tell |
| `m2_clip.mp4` | 2 minutes 2 s, 1600 x 900, 30 fps, no sound (the dummy audio driver): 6 s at the fire, then the bench's scripted hero walks the road at night fighting with Leech Bolt and Open Vein, turns round at the overlook, and after a minute the Whiteout comes on, the road refills, and he fights back through it (40 kills). The hero's moves are scripted, so it looks like a bot playing, not a person |

Re-make them: `tools/capture/capture_m2.tscn` (command in its header); the clip:
`... --fixed-fps 30 --write-movie <out>.avi --path . res://tools/bench/m2_bench.tscn -- clip=1 leg=57` on the same
virtual display (about 9 minutes), then `ffmpeg -i <out>.avi -c:v libx264 -crf 20 -pix_fmt yuv420p <out>.mp4`.

## Performance: the owner's run is the test

The pass rule (§10): **the 95th-percentile frame under 16.6 ms at 1080p and no frame over 33 ms**, here with the
full lighting. Only the owner's GPU can measure it:

```
cd ~/Projects/rimeblood && git fetch && git checkout --detach origin/m2/look-test && tools/bench/run_m2_bench.sh
```

One window, about 2 minutes, no sound, the save untouched. The square at night with everything on and its 20
Hollowed; a scripted hero walks the road fighting (Leech Bolt, Open Vein), then turns the Whiteout on and walks
back (the road refills for the Whiteout leg). It prints a table per leg (frames, average fps, p50 / p95 / p99 / worst frame, frames over 16.6 and 33 ms,
draw calls, GPU ms) and PASS or FAIL, and saves `user://bench_m2.txt`. The agent ran it only headless
(`--headless --quick` and full length): both legs walked to the end (route points 9 / 9 and 10 / 10), 9 kills,
22 blood decals, no script errors; its numbers are meaningless there (and the clip's software-rendered run, which
printed FAIL, means nothing either: lavapipe draws a frame in about a quarter of a second).

**Expected costs to watch** in the owner's numbers: volumetric fog (64 m, temporal reprojection), the fire's
shadowed omni light, 4-split moon shadows over 70 m, SSAO, about 3,400 snow particles at night (all 8,600 in the
Whiteout), and the first sight of each effect (shader compiles can make one frame over 33 ms). If it fails, the
first knobs are in `Tuning` (`look_snow_ratio`, SSAO, the moon's shadow distance), all visual.

## What was cut

Nothing from M2's scope. Footprints (first to cut) and the Whiteout toggle (second) are both built.

## Known limits

- **Placeholder models.** The houses, props and pines are Kenney kit pieces re-tinted by shader; the hero is
  Kenney's mini character and the Hollowed KayKit's skeleton. The look carries them; M3 is the art route.
- **The glacier** shows as a pale wall and the wound mostly as red light in the mist and over the cliff edge at the
  game camera's angle; the full sheet-09 view shows only zoomed out (the capture's `road_far` shot).
- **Sound**: the fire, the wind and Open Vein are code-made stand-ins; none was heard.
- **Software rendering only**: colours and bloom were judged on lavapipe, not the owner's GPU and monitor.
- **The Whiteout is the look only.** Its rules (monster level, sight as a rule, density, drops, the timer) are M4.
- Footprints are the hero's only (not the Hollowed's).
- ART_DIRECTION.md also mentions an ice-cave room and a full Skarrow as "M2" targets; GAME_PLAN's M2 scope (one
  room, the square) is what was built. They are not done.

## For M3 (the art route)

- **Everything visual of the night is in two places:** `systems/look/` (the night look, shaders, footprints,
  ambience) and `Tuning` (`look_*`, `whiteout_*`, `hero_*`, `eye_*`, `enemy_rim*`, `outline_*`, `blood_*`,
  `footprint_*`). The night look is on only where a world sets `night_look` (the square). M4 decides whether
  every zone gets it.
- **New models must fit three hooks:** (1) the hero's meshes go on `NightLook.HERO_LAYER` (`put_hero_on_layer()`
  runs on every gear change, so `HeroGear` attachments are covered; a new hero model needs nothing else);
  (2) a new enemy model needs its eye texture cell (`eye_cell` in `enemy_night.gdshader`) or its eyes will not
  glow; (3) props take `prop.gdshader` (snow on upward faces, cold tint) and the kit's colour map, so a
  style-matched kit should drop in by changing `square_dressing.gd`'s model table.
- Labels are drawn in 2D at night (`LabelOverlay`); the 3D labels stay for clicks on `GroundItems.SCREEN_LABEL_LAYER`.
- `tools/bench/run_m2_bench.sh` is the performance check to re-run after M3's models land (real meshes cost more
  than placeholders).
- No Blender step was used in M2; nothing in the game depends on it.
