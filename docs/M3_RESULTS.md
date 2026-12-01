# M3 results: the art route trial

Date: 2026-11-29. Branch `m3/art-route`, from `main` at `f81b555` (M2). Godot 4.7.2-stable, Blender 5.3 (Flatpak,
background mode only). Built and checked by an agent on the owner's PC, **headless, in Blender's background mode,
or on a virtual display with software Vulkan**: no gamepad in hand, no GPU numbers, no sound through speakers. Those
are the owner's checks ([PLAYTEST.md](PLAYTEST.md)). Scope: GAME_PLAN.md "M3: art route trial" on the free route
(**$0, CC0 only, no Mixamo**).

**The question M3 answers:** can a solo developer get real characters, gear and boss animation into this game
through a repeatable, scripted pipeline, at $0? **Yes, on the evidence below**: one command (`tools/art/build.sh`,
about 11 s) rebuilds the hero, his gear, the Sledge-Hound and the item icons from CC0 sources; a script test proves the
rebuild matches what is committed; the game never needs Blender. The look of the results is the owner's call.

## What was built

### 1. The headless Blender pipeline (`tools/art/`, details in [tools/art/README.md](../tools/art/README.md))

`tools/art/build.sh` runs `blender -b --factory-startup --python tools/art/build.py` and writes `assets/art/`:

- **Import** any of FBX, glTF/GLB or .blend (`artlib.import_any`). The sources stay outside the repo, in
  `~/.local/share/rimeblood-agents/downloads/`.
- **Retarget** clips from a library onto a target skeleton **by a bone map kept as data**
  (`tools/art/bonemaps/ual_to_ubc.json`, `wolf_to_hound.json`; which clip feeds which game name is data too:
  `hero.json`, `hound.json`). The retarget is rest-pose aware (each bone takes the source bone's rotation change
  from its rest, in world space; the hips also take the source's translation scaled by hip height). It was needed:
  the Universal Animation Library's rest pose differs from the Universal Base Character's by up to 13° (the thumbs;
  11° at the upper spine).
- **Sockets**: bones added under the hand and head bones: `socket_hand_r` (weapons), `socket_hand_l` (off-hands),
  `socket_head` (helms); the hound's `socket_chain` (the harness ring) and `socket_jaw`. **M2's "the placeholder rig has
  no hand bones" is fixed**: the hero's rig has hands and fingers and the weapon sits in the fist.
- **Tint slots**: the hero's body mesh is split into material slots by region (dominant bone weights): `coat`,
  `gloves`, `boots`, plus `belt` on the belt mesh. The game tints those by tier and quality.
- **Icons**: rendered by Cycles on the CPU from the pipeline's own models, isolated objects on a transparent
  background, lit from the upper left with sheet 07's 2 px soft shadow, at the inventory's size (48 px a cell):
  `assets/art/icons/<base id>.png` for the 8 M3 bases.
- **Manifest**: `assets/art/manifest.json` lists every output's bones, meshes and material slots, clips and lengths,
  and icon sizes.

### 2. The hero: the masked Leechwright on a real CC0 rig

**Choice:** Quaternius **Universal Base Characters** (`Superhero_Male_FullBody`, 65 bones with hands and fingers) with
clips from the **Universal Animation Library**, both CC0, both downloaded by the agent from the author's free itch.io
pages ($0, no account). The obvious free route, as the brief said, and it held: the two share one bone naming, so the
bone map is one to one, and the retarget handles their different rest poses. KayKit's Mage (already on disk, the same
41-bone rig as the Hollowed) was the fallback; it has hand slots but a chibi build that cannot carry the class's
tall, lean, hooded silhouette.

Dressed by script (`tools/art/build_hero.py`), per ART_DIRECTION "Leechwright, masked":
- **a pointed dark hood** with **a near-black inner hood material** (`hood_inner`; the game makes it unlit, so the mask
  pops under any light);
- **the mask, variant A**: a smooth bone-white oval, a nose ridge and closed lips, dark eye holes with a red depth
  (never glowing), **one dominant crack from the crown through the viewer's-right eye and down the cheek**, a short
  second branch; **one rigid mesh weighted wholly to the head bone**;
- **a ragged mantle** (one rigid sheet with a jagged hem, on the upper spine), **long split coat tails**, a belt with
  three pouches, and **the bone saw** across the back (sheet 12: the saw changes the outline);
- coat, gloves and boots as regions of the body, pushed out a little so they read as clothing.

**Readability fix found by the capture:** at the game camera the hood's brim hid the face. The mask was made a little
larger, set forward in a wider opening, and given a faint cold self-light on the porcelain only
(`Tuning.hero_mask_glow`, 0.45; the eye holes do not glow). In the square at night it now reads as one bright oval
in a dark hood (`m3_1b_square_night_bare_crop.png`).

**Clips (9):** `idle`, `run` (the game's moving clip), `walk`, `cast` (Leech Bolt, Clot Shards, Raise Thrall), `channel`
(Open Vein), `attack` (the basic attack), `hit` (a blow landing while standing), `death`, `interact`. It replaces the
Kenney mini hero **everywhere**: the M1 strip, the M2 square, the M0 arena and bench. The hero-only light layer from M2
covers the new model and every gear model (tested). 26,970 triangles, 15,062 vertices, no textures (flat material
colours), 2.6 MB.

### 3. Gear on the character

Through the existing inventory (and the paper doll), with the pipeline's icons:

| Item (base) | Where | Model |
|---|---|---|
| **Gutting Lancet** (the Leechwright's ritual lancet-blade, sheet 01) | right-hand socket | slender blade curving to a hooked point, a notch, bone grip bound in dark cloth |
| **Skinning Knife** | right-hand socket | short belly-curved blade, iron bolster, wooden grip |
| **Hatchet** | right-hand socket | wooden haft held at its foot, iron head with the edge forward |
| **Wool Hood** (helm) | head socket | a thicker hood of warm brown wool with a rolled collar |
| **Quilted Coat, Mittens, Fur Boots, Rope Belt** | tints | `coat`, `gloves`, `boots`, `belt` slots |

- **The helm decision (my call, as the brief allowed):** the Wool Hood **replaces the hero's own hood** while worn
  (his hood hides, the helm takes its place), keeping the same face opening and a near-black inside, so **the mask
  still reads** (`m3_2b_square_night_gear_crop.png`). It does not cover the mask. Taking it off brings his own hood back.
- **Tints** (`data/items/tints.json`, `systems/items/hero_tints.gd`, pure and tested): one colour row per tier
  (Homespun, Raider, Rimeforged) and per quality a value/saturation change, a dye (Magic indigo, Rare oxblood) and,
  for sets and uniques, a glow trim (§9). Only the item's own slot changes; nothing worn is the model's own colour.
  **The 3 armour tints the owner can try: a Plain, a Magic and a Rare Quilted Coat**, plus Rare Mittens, Fur Boots and
  Rope Belt (`m3/renders/sheet_all=plain.png`, `=magic`, `=rare`).
- **Tiers in play:** the first playable's data has only Homespun bases (13 of them; adding Raider bases would change
  the drop table and M1b's checks), so in the game the owner sees quality tints; the Raider and Rimeforged rows are in
  the table and tested, ready for M5's bases.
- Bases without a pipeline model (Driftwood Staff, Clay Vessel, Hide Shield) keep M1b's grey-box shapes, now on the
  hand sockets.
- **`tools/play.sh gear`**: the square with a fresh, never-saved level 5 hero in a plain Quilted Coat with the Gutting
  Lancet, the rest of the M3 gear in his backpack (`systems/items/gear_kit.gd`).

### 4. The Sledge-Hound: one boss clip set per §7's budget

From Quaternius' **Ultimate Animated Animals** (the owner's download, already on disk; the Wolf, which passed M1a's
quadruped gate). `tools/art/build_hound.py` keeps the Wolf at its own size, which is boss scale: 2.7 m tall at the ear
tips, about 2.2x a real wolf at the shoulder and 1.5x the hero's height. Recoloured cold (dark blue-grey fur, pale frost,
cyan eyes), with ice spikes along the spine, bone plates on the shoulders, and a harness whose iron ring carries
the chain socket. Its clips go through the same retarget step (a one-to-one map, `wolf_to_hound.json`).

| Clip | How it is made |
|---|---|
| idle, run, walk, bite, hit, death, pounce | library clips (the Wolf's `Idle`, `Gallop`, `Walk`, `Attack`, `Idle_HitReact1`, `Death`, `Gallop_Jump`), retargeted |
| **chain lash** | **code-driven, the §7 fallback: the bite clip plus a code-swung chain** (`scripts/enemies/chain_lash.gd`): a 0.9 s tell (the chain is drawn back and glows), a 120° sweep at 6.5 m reach while the bite clip whips the head, a recovery (the chain drops and drags back). Its arc test (`in_arc`) is ready for M4's hit check |

**The viewer** (`tools/play.sh hound`, `scenes/viewer/hound_viewer.tscn`): the hound under a night key light and a
warm fire light, the hero beside it for scale, the camera slowly circling. **One key per clip (1-8)**; the d-pad or
the arrow keys step through them; A or Enter replays; clips that end replay after a short pause. The label names each
clip, its length and how it was made. No AI, no fight (M4).

### 5. Performance

- The hero and the hound are real meshes (above). `tools/bench/run_m2_bench.sh --headless` with the new hero: both
  legs walked to the end (route points 9/9 and 10/10), 7 kills, 0 script errors (headless numbers mean nothing).
- **The owner's run is the test** (the square with the new hero, the full night look):
  `cd ~/Projects/rimeblood && git fetch && git checkout --detach origin/m3/art-route && tools/bench/run_m2_bench.sh`
- Expected cost: the hero went from Kenney's 7-bone mini character to 68 bones and about 27k triangles (one character
  on screen; the crowd is unchanged). The hound is 53 bones and 2.6k triangles.

### 6. Fix after the owner's playtest: footsteps follow the feet

The owner found the footstep sounds did not match the hero's steps. The cause: the sound played every 1.6 m walked
and the footprints every 0.62 m, each on its own distance counter, neither tied to the new run clip (and the clip
itself ran slower than the ground moved, so the feet slid).

**Approach: foot plants baked by the pipeline, watched at run time.** `tools/art/build_hero.py` samples the
retargeted `run` and `walk` clips and finds each foot's plant (the lower of the ankle and the ball of the foot dropping
into the lowest 15% of its travel, interpolated between frames). It also measures each clip's natural ground speed
from the library's root-motion twin (`UAL1_Standard_RM.glb`), scaled by hip height. Both go to
`assets/art/hero/gait.json` and into the manifest, so `tools/art/build.sh` regenerates them and the pipeline test
compares them (now 53 checks; plants within a frame). In the game, `Player` watches the playing clip's position each
physics frame: when it passes a plant, it plays `footstep` and emits `foot_planted` (the foot, its bone position on the
ground, the facing); the night look's `Footprints.plant()` puts the print under that foot in the same frame. The run
clip plays at `player_speed / ground_speed` (6.5 / 5.55 = 1.17x), so the feet keep pace with the ground: about 2.5
steps a second at a run.
*Why this way:* glTF cannot carry Godot method tracks, so baking call tracks in Blender was not possible; a pure
run-time detector on `foot_l`/`foot_r` heights works too (the test uses one as an independent check) but is
sensitive to blends between clips. Times computed once from the clip are exact, cheap and reproducible, and blends
cannot double a step.
Kept: footprint life (18 s, 6 s in the Whiteout), none in Red Mist or when dead, the pool of 64, the footstep slot's
volume and pitch variation (`SoundBank`). No steps standing, casting in place or dodging (the dodge is a code roll with
no clip, so it plants no foot). `Tuning.footstep_every` and `Tuning.footprint_every` are gone.

## What was cut or stubbed

- **Cut by decision:** the paid pack (plan question #27; $0 budget).
- **Cut, blocked:** **the AI prop** (first in the cut order) and **AI textures and AI icons**. The owner allowed them
  during the run (2026-11-29, 08:51), but **the session's image tool failed**: five requests to OpenAI through the
  Codex login all returned HTTP 400 ("Tool choice 'image_generation' not found in 'tools' parameter"), and no other
  image provider is configured. No AI-made file was made or committed; `assets/AI_ASSETS.md` is empty and ready.
  The pipeline's own icons are what ships. The images wanted are listed in "For the owner: the AI images" below.
- **Stubbed:** the chain lash is visual (no hit test; M4). The hound has no sledge prop, so "drag" and "harness snap"
  (the other two hand-keyed or code-driven clips) are not built; §7 allows one of the three for M3.
- Brannoc still uses Kenney's mini character (he is an NPC, not the hero); the bench's light-rig enemy too.

## Verification (all by agent)

- `tools/run_tests.sh`, twice on the final code (after the footstep fix): **the import check and 19 test scenes,
  849 checks, 0 failures, 0 script errors, no engine ERROR lines**, the two runs line for line the same. **Every M1 and M2 test passes with the
  same check counts as on `main`** (748 checks): `test_bench` 25, `test_combat` 70, `test_crowd_modes` 24,
  `test_enemies` 12, `test_feel` 65, `test_inventory` 57, `test_items` 125, `test_look` 70, `test_loot_loop` 53,
  `test_loot_stats` 14, `test_m2_bench` 15, `test_movement` 27, `test_navmesh` 10, `test_open_vein` 38,
  `test_playthrough` 37, `test_rules` 60, `test_smoke` 18, `test_square` 27, plus the import check.
- **Changed checks in the footstep fix** (they tested the distance counters the owner's defect replaced; counts
  unchanged): `test_feel` "walking 6.5 m plays a footstep every 1.6 m" is now "... plays a footstep at each foot plant
  of the run clip" (2-4 steps, and exactly one per plant); `test_look` "walking leaves N boot prints (one every
  0.62 m)" is now "... one per foot plant". Two test-script fixes: `test_playthrough`'s bot now stops when Red Mist kills
  its target (it wrote a freed enemy to `lock_target`: one SCRIPT ERROR in one of four full runs), and `test_square`'s
  dodge-and-attack check now prints its counts (it failed once in about 20 runs, never again in 16 isolated runs and
  four full runs; reported, not changed).
- **Changed checks** (they tested the old placeholder hero itself): `test_loot_loop` check 3, "the main hand is a
  BoneAttachment3D on the rig's right arm bone 'arm-right' (the Kenney rig has no hand bone)", now reads "... on the
  rig's right-hand socket 'socket_hand_r' (M3: a real hand)" (the same code: `HeroGear.MAIN_BONE` changed), and its
  swing plays the `attack` clip instead of Kenney's `attack-melee-right`. Same count. No other check changed.
- **New: `tools/tests/test_art.tscn` (101 checks; 14 for footsteps):** the run and walk clips' plants found in Godot
  from the foot bones agree with the pipeline's (one per foot a cycle, within two frames); over a straight 2.5 s run
  and 4 s walk the footstep sounds equal the clip's foot contacts ±1 (7 for 6.2, 9 for 8.3); each print goes down
  within a frame of its sound, under the foot that planted (within 6 cm, that foot at the ground), left and right in
  turn; no steps standing, casting in place or in the dodge roll; no print in Red Mist or when dead. Also: Godot imports exactly what the manifest says (bones in order,
  meshes and material slots, clips and lengths) for the hero and the hound; the three sockets exist on the right
  bones and sit in the palm and at the crown; a blade on the right socket points forward from the fist; the hero has
  every clip the game plays and idle, run, cast, attack, hit and death each move the skeleton; the mask is one mesh,
  pale, its eyes not glowing; the hood has its inner material, unlit in game; the strip, square and arena all use the
  new hero; **each of the 3 weapons equipped by right click in the inventory goes on the right-hand socket, alone,
  follows the socket bone, swings with the attack, and comes off cleanly on the paper doll**; the helm goes on the head
  socket, hides his own hood and keeps the mask, and comes off cleanly; **the Magic and Rare coats and the Rare
  Mittens, Boots and Belt each change only their own slot's surfaces**; the three coat tints differ; the tier rows
  differ; trims only on sets and uniques; taking the coat off restores the model's own colour; the 8 icons exist at
  their inventory sizes; every hero and gear mesh is on M2's hero light layer; the hound's 7 clips each move its
  skeleton; it is boss-sized; the viewer selects each of 8 clips by its key and the hound moves; the d-pad steps; the
  chain lash runs tell, sweep and recovery, sweeps 120°, glows in the tell, whips the bite clip, reaches over 5 m, and
  its arc is in front.
- **The pipeline script test** (`tools/art/test_pipeline.sh`; needs Blender and the sources, so it is not in
  `run_tests.sh`): rebuilds everything into a scratch folder and compares: **53 checks pass** (each .glb's bones and
  sockets in order, meshes and material slots, clip names and lengths; no extra or missing outputs; the icons at the
  same sizes; the committed files match the committed manifest).
- **1,200 frames headless, clean** (exit 0, no errors or warnings): the strip
  (`godot --headless --audio-driver Dummy --fixed-fps 60 --path . res://scenes/main/strip.tscn --quit-after 1200 -- save=off`),
  the square (the same with `square.tscn`), the square with the gear kit (`-- gear`), and the hound viewer.
  `test_smoke` and `test_square` still drive 900 frames each through the real input actions with the new hero.

## Evidence (`~/.local/share/rimeblood-agents/evidence/m3/`)

| File | What it shows |
|---|---|
| `renders/sheet_bare.png` (and the four `hero_bare_*.png`) | The hero bare: front, left, back, right (Blender, Cycles) |
| `renders/sheet_gutting_lancet.png`, `sheet_skinning_knife.png`, `sheet_hatchet+wool_hood.png` | Each weapon in the right hand; the Wool Hood |
| `renders/sheet_all=plain.png`, `sheet_all=magic.png`, `sheet_all=rare.png` | The three armour tints (coat, gloves, boots, belt) |
| `icons/` | The 8 pipeline icons at inventory size, and `icons_sheet.png` (3x, on dark) |
| `m3_1_square_night_bare.png`, `m3_1b_..._crop.png` | **The game camera in the square at night**: the mask reads as one bright oval in a dark hood |
| `m3_2_square_night_gear.png`, `m3_2b_..._crop.png`, `m3_2c_..._crop.png` | The same in gear: Rare coat, mittens, boots, belt, the hatchet, the Wool Hood; then without the helm |
| `m3_3_inventory_icons.png` | The inventory with the pipeline's icons on the paper doll and in the backpack |
| `m3_4_hound_1_idle.png` ... `m3_4_hound_8_chain_lash.png` | One frame of each hound clip in the viewer |
| `m3_hound_clips.mp4` | 35 s, 1600 x 900, 30 fps, no sound: the viewer's tour of all 8 clips (5.7 MB) |

Re-make them: `tools/capture/capture_m3.tscn` (command in its header), `tools/art/render_views.py` and
`render_hound.py` (headers), and the clip: `--fixed-fps 30 --write-movie <out>.avi ... res://scenes/viewer/hound_viewer.tscn -- tour`
on the virtual display, then `ffmpeg -i <out>.avi -c:v libx264 -crf 22 -pix_fmt yuv420p <out>.mp4`.

## Sources

| Pack | Author | Licence | How it was fetched |
|---|---|---|---|
| Universal Base Characters (Standard) | Quaternius | CC0 1.0 | agent, quaternius.itch.io ($0, no account), 2026-11-29 |
| Universal Animation Library (Standard) | Quaternius | CC0 1.0 | agent, quaternius.itch.io ($0, no account), 2026-11-29 |
| Ultimate Animated Animals | Quaternius | CC0 1.0 | the owner, 2026-11-28 (already on disk) |

Checksums in [assets/CREDITS.md](../assets/CREDITS.md); licences beside the files. **No download was blocked.** No
purchase, no sign-up, no Mixamo, no AI-made file.

## What a paid kit or Mixamo would add (plan questions #27 and #1)

The free route covered everything M3 asked; what it lacks is **variety and finish**. UAL Standard has 43 clips
with one generic attack and one cast, so a second weapon style, a two-handed swing, a dodge roll matched to the hero or
a distinct Red Mist dash are not there; Mixamo's thousands of clips (free, but the owner's Adobe ID) would fill that
gap for the hero and for Skarrow's 12 humanoid clips at 2.5x. A paid stylised kit (#27) would mostly buy **textured,
style-matched modular outfits** (real coat and armour pieces rather than tints over a body suit) and nicer weapons;
for the hound, no paid source would change much, because its missing clips (lash, drag, snap, howl, circle) are
bespoke in any pack. Neither is needed to keep building.

## Mixamo (owner's decision, 2026-11-29: plan question #1 is yes; work starts with M4, with his Adobe login)

Clips wanted, by Mixamo name (names as listed on mixamo.com; to be confirmed when downloading, "In Place" where offered):
- **The hero:** Standing Melee Attack Downward, Standing Melee Attack Horizontal, Stabbing (the lancet), Standing 1H
  Magic Attack 01 (Leech Bolt), Standing 2H Magic Area Attack 01 (Clot Shards), Standing 2H Cast Spell 01 (Raise
  Thrall), Standing 1H Cast Spell 01 (a held channel: Open Vein), Sprinting Forward Roll (the dodge), Running Slide or
  Fast Run (Red Mist's dash), Drinking (potions), Standing React Large From Front (a heavy hit), Dying Backwards, Injured
  Idle (low life), Pick Up (loot).
- **Skarrow** (humanoid at 2.5x, §7's 12): Zombie Idle, Mutant Walking, Mutant Swiping (swipe), Mutant Jump Attack or
  Zombie Punching x2 → a two-fist slam (Standing Melee Attack 360 as fallback), Throw (ice hurl), Mutant Roaring (roar),
  Zombie Biting / Kneeling (the feast loop), Zombie Reaction Hit (stagger), Zombie Hit (hit), Zombie Dying (death),
  Mutant Grabbing or Zombie Scratch Idle → grab, Mutant Run (frenzy run).
The pipeline needs one bone map (Mixamo's `mixamorig:*` names onto the UBC rig) in `tools/art/bonemaps/`.

## For M4

- **The rig:** the hero is a Quaternius UBC rig (65 bones + 3 sockets, UE-style names: `pelvis`, `spine_01-03`,
  `Head`, `hand_r`, ...). Any UAL clip (and UAL 2, Quaternius' free follow-up) retargets with the same bone map: add
  a row to `hero.json` and run `tools/art/build.sh`. Clip names are the game's (`Player.CLIPS`); skills call
  `play_action(&"attack" / &"cast" / &"channel")`.
- **Sockets:** `socket_hand_r`, `socket_hand_l`, `socket_head` (hero); `socket_chain`, `socket_jaw` (hound). Gear is
  authored in the socket's frame (tools/art/README.md) and attached with no offset by `HeroGear`; a base gets a model
  by adding `assets/art/gear/<base id>.glb` (a row in `gear.json`).
- **Tints:** `data/items/tints.json`; the slots are material names. Raider and Rimeforged rows wait for M5's bases.
  Set and unique trims glow (emission plus rim) over the whole slot; a real trim needs a trim mask (a texture).
- **The hound:** `assets/art/hound/sledge_hound.glb` faces +Z, 2.7 m tall, clips `idle run walk bite hit death pounce`;
  `ChainLash` gives the lash's look and its arc (`in_arc`); M4 adds the hit test, the 0.9 s tell rule, the drag (a
  sledge on a spring joint per §7), the harness snap (prop detach and particles), the howl and the circle. The hound
  has no night-shader eye cell (M2's `enemy_night.gdshader`); its eyes glow by material.
- `tools/bench/run_m2_bench.sh` measures the square with the new hero; re-run it after M4's bosses land.

## For the owner: the AI images (blocked, plan question #28 now allowed)

If the image tool is fixed (or you make them), these are the five the run asked for. Files go in assets/art/ai/,
each logged in `assets/AI_ASSETS.md` and `assets/CREDITS.md`.

| Purpose | Size | Prompt (short form; the full prompts are in `assets/AI_ASSETS.md`) |
|---|---|---|
| The mask's face texture (front-projected on the mask mesh) | 1024 x 1024 | Front view of a pale bone-white cracked porcelain mask filling the frame; calm closed face, nose, closed lips; near-black almond eye holes with a faint red depth, no glow; one thin dark crack from the brow through the viewer's-right eye down the cheek like a tear line, one short branch; even light, no background, no text |
| Coat and hood cloth (tileable, tinted in game) | 1024 x 1024 | Seamless tileable worn dark waxed leather and heavy wool, near-black with faint cold blue-grey highlights, stitching, scuffs, frost-dried stains; low contrast; no text |
| Icons, weapons and helm | 1536 x 1024, transparent | Four isolated inventory icons in a row, no frames, warm browns, bone, rust and iron, lit from the upper left, small soft shadow: a curved surgeon's lancet-blade (hooked tip, notch, cloth-bound bone grip); a skinning knife; a hatchet; a thick brown wool hood with a rolled collar |
| Icons, armour | 1536 x 1024, transparent | The same style: a long undyed quilted wool coat with a belt; a stitched hide mitten; a tall fur-topped leather boot; a rope-and-leather belt with an iron buckle |
| The test prop: a ward banner for the square | 1024 x 1536, transparent | A tall ragged banner of weathered bone-coloured canvas, frayed hem, frost and soot stains, one large faded blood-red sigil of a vertical crack through an eye inside a circle; even light, no pole, no text |
