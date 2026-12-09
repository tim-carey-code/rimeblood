# The art pipeline (M3)

Headless Blender 5.3 scripts that turn CC0 source models into the game-ready files in `assets/art/`. **The game and
its tests never need Blender:** every output is committed, and Blender only regenerates them.

```
tools/art/build.sh                 # regenerate everything in assets/art/ (about 11 s), then:
godot --headless --audio-driver Dummy --path . --import
tools/art/test_pipeline.sh         # the pipeline script test: rebuild into scratch, compare with what is committed
```

| Step | Script | Data | Output |
|---|---|---|---|
| Import, dress, tint slots, sockets, retarget | `build_hero.py` | `hero.json`, `bonemaps/ual_to_ubc.json` | `assets/art/hero/leechwright.glb`, `landmarks.json` |
| The owner's Meshy hero (while `hero.json` "body" is "meshy", 2026-12-02): rename to UBC bones, re-rest A-pose to T-pose, decimate, tint slots, sockets, retarget | `build_hero_meshy.py` (called by `build_hero.py`) | `hero.json` "meshy", `RIMEBLOOD_DOWNLOADS/meshy/hero_rigged.glb`, the UBC body (its rest pose only) | `assets/art/hero/leechwright.glb`, `gait.json`, `landmarks.json` |
| Gear models (in socket space) | `build_gear.py` | `gear.json` | `assets/art/gear/<base id>.glb` |
| The Sledge-Hound | `build_hound.py` | `hound.json`, `bonemaps/wolf_to_hound.json` | `assets/art/hound/sledge_hound.glb` |
| Item icons | `render_icons.py` | `gear.json` (`icons`) | `assets/art/icons/<base id>.png` |
| Skarrow Hollowbelly (M4c) | `build_skarrow.py` | `skarrow.json`, `bonemaps/mixamo_to_ubc.json` | `assets/art/skarrow/skarrow.glb` |
| The ward banner prop (M4a) | `build_banner.py` | (none; the cloth texture is the AI canvas in `assets/art/ai/`, laid on by the game) | `assets/art/props/ward_banner.glb` |
| The owner's AI props, Meshy (M4e) and TRELLIS (prop plan batch 1, stone and rock): import, drop TRELLIS's loose fragments, scale, pivot, decimate, K1 palette slots, graded texture (the rocks and cliff block share one atlas, the standing stones another) | `build_ai_props.py` | `ai_props.json` | `assets/art/props/ai/<id>.glb` (textured; Godot extracts `<id>_albedo.png`), `manifest.json` |
| C0's Meshy creatures: drop strays, decimate with the skin, one base-colour slot, clips renamed, trimmed, kept in place | `build_creature.py` | `creatures.json` | `assets/art/creatures/<id>.glb` (Godot extracts `<id>_albedo.png`), `manifest.json` |
| All of it, plus the manifest | `build.py` (`build.sh`) | | `assets/art/manifest.json` |
| Evidence renders (not shipped) | `render_views.py`, `render_hound.py`, `render_creature.py` (a creature's clips) | | wherever you point them |

Shared code is in `artlib.py` (import any of FBX / glTF / .blend, the retarget, sockets, mesh helpers, export, and the
manifest reader). `compare_manifest.py` is the test's comparison (plain Python, no Blender).

## Sources

The scripts read the CC0 packs from `RIMEBLOOD_DOWNLOADS` (default `~/.local/share/rimeblood-agents/downloads`),
never from the repo. Rows with checksums are in [assets/CREDITS.md](../../assets/CREDITS.md).

| Folder under downloads | Pack | Page |
|---|---|---|
| `quaternius_ubc/extracted/` | Quaternius Universal Base Characters (Standard) | https://quaternius.itch.io/universal-base-characters |
| `quaternius_ual/extracted/` | Quaternius Universal Animation Library (Standard) | https://quaternius.itch.io/universal-animation-library |
| `quaternius_ultimate_animated_animals/extracted/` | Quaternius Ultimate Animated Animals | https://quaternius.com (Google Drive link) |
| `meshy/` | The owner's Meshy originals (image-to-3D, paid plan; never modified, checked by sha256) | copied from the owner's own files (`assets/AI_ASSETS.md`) |
| `trellis/batch1/<id>/` | TRELLIS image-to-3D outputs (`trellis_local.glb`, MIT licence, run locally on the owner's PC with `~/.local/share/rimeblood-agents/trellis/trellis.sh`; checked by sha256) beside the owner's ChatGPT image (`source.png`) and the run's `stats.json` | made on the owner's PC 2026-12-03 (`assets/AI_ASSETS.md`) |

## Conventions the game relies on

- **Sockets are bones** added under the hand and head bones (`socket_hand_r`, `socket_hand_l`, `socket_head`; the
  hound's `socket_chain`, `socket_jaw`). Godot sees them as bones of the Skeleton3D, so a `BoneAttachment3D` follows them.
  In Godot a hand socket's +Y points along a held blade (out of the fist on the thumb side), +Z is the back of the
  hand, +X the edge side; the head socket sits at the crown, +Y up, +Z the face. Gear is authored in that frame
  (grip at the origin) and attaches with no offset. In Blender coordinates (before the glTF Y-up turn) that is: blade
  +Z, back of the hand -Y, edge +X.
- **Material slots are names.** The hero's `coat`, `gloves`, `boots` and `belt` are tinted by the game
  (`data/items/tints.json`, `systems/items/hero_tints.gd`); `hood_inner` is made near-black and unlit by the game;
  `mask` gets a faint self-light that follows its texture (`Tuning.hero_mask_glow`), `mask_coal` the breathing glow. Rename one and the game stops finding it (the tests catch it).
- **Clips are named for the game** (`idle`, `run`, `walk`, `cast`, `channel`, `attack`, `hit`, `death`, `interact`;
  the hound's `idle`, `run`, `walk`, `bite`, `hit`, `death`, `pounce`). Which library clip feeds which name is data
  (`hero.json`, `hound.json`); which source bone drives which target bone is data (`bonemaps/*.json`).
- **The retarget is rest-pose aware**: each target bone takes the source bone's rotation change from its rest pose,
  in world space, so rigs with different rest poses and bone rolls retarget correctly (UAL's and UBC's rests differ
  by up to 13°: 11° at the upper spine, 13° at the thumbs). The hip bone also takes the source's translation, scaled by the ratio of hip heights.
- To retarget onto another rig, write a bone map (`{"root_bone": ..., "map": {source: target}}`) and point a config at it.

## M4b: the owner's Mixamo clips

`hero.json` `mixamo_clips` lists eight clips the owner downloaded from Mixamo with his Adobe ID (FBX Binary, without
skin, Y Bot) into `~/Downloads/mixamo/hero` (`mixamo_dir`; `RIMEBLOOD_MIXAMO` overrides it). They are read in place and
**never committed**, raw or retargeted (2026-12-09, for a public repository: see "Mixamo clips stay local" below). Each FBX is imported,
its action retargeted through `bonemaps/mixamo_to_ubc.json` (Mixamo and UBC both rest in a T-pose facing -Y, so the
rest-aware retarget carries it bone for bone) and kept "in place" (no horizontal hip travel). Game names: `burst`
(Standing 2H Magic Area Attack 01), `ground` (Standing Melee Attack Downward), `raise` (Standing 1H Cast Spell 01),
`buff` (Standing 2H Cast Spell 01), `dodge` (Sprinting Forward Roll), `drink` (Drinking), `hit_heavy` (Standing React
Large From Front), `idle_hurt` (Injured Idle). Unused for now: Dying Backwards, Picking Up, Running Slide, Stabbing,
Standing 1H Magic Attack 01, Standing Melee Attack Horizontal. Review frames:
`blender -b --factory-startup --python "$PWD/tools/art/render_hero_clips.py" -- <out_dir>`.
Mixamo's terms allow using its animations in games; the raw files stay out of the repo (plan question #1).

### Mixamo clips stay local (2026-12-09)
Mixamo's terms bar redistributing its animation files, so no committed model carries a Mixamo clip
(`assets/art/mixamo.json` lists them, with each clip's length and CC0 stand-in). After exporting the hero or Skarrow
the pipeline (`artlib.split_mixamo`, using the plain-Python `glb_strip.py`) writes the whole model to the git-ignored
`assets/local/mixamo/` and commits it without them; with the FBX files missing it builds without them and leaves the
local model alone. In the game `MixamoClips` (`systems/mixamo_clips.gd`) adds the local clips, or CC0 stand-ins
stretched to the same lengths. A builder without the pipeline's private sources runs `tools/setup_mixamo.sh` (it lists
the 19 downloads, then `build_mixamo_local.py` retargets them onto the committed models in Blender); the owner's
private archive can take the whole models from history with `tools/setup_mixamo.sh --from-git <rev>`. Never commit
`assets/local/`. `test_mixamo` checks it.

## M4c: Skarrow

`skarrow.json` builds Skarrow Hollowbelly from the same UBC body as the hero, reshaped by script into a starved giant
(limbs pulled towards their bones, a swollen belly, ice on the spine and shoulders, small cold eyes, rags), at human size:
the game scales him 2.5x (`data/enemies/skarrow.tres`). The belly is skinned to its own deform bone, `belly`, which the
game scales for the Belly Roar's tell (§7: "Belly swell: a scaled bone"); the export samples every bone, so the game drops
the belly's keys from his clips when it loads him. Sockets: `socket_hand_r`, `socket_hand_l` (the hurled ice, the
grab's pin), `socket_mouth` (the feast). Clips are the owner's eleven Mixamo files in `~/Downloads/mixamo/skarrow`
(`RIMEBLOOD_MIXAMO_SKARROW` overrides it), read in place and never committed: `idle` (Zombie Idle), `walk` (Mutant
Walking), `run` (Mutant Run: the frenzy run), `swipe` (Mutant Swiping), `slam` (Mutant Jump Attack), `throw` (Throw),
`roar` (Mutant Roaring), `feast` (Zombie Biting, looped), `hit` (Zombie Reaction Hit: the whole clip is the stagger,
its first part the light hit), `death` (Zombie Dying), `grab` (Grab And Slam, the owner's substitute for Mutant
Grabbing). Review frames: `blender -b --factory-startup --python "$PWD/tools/art/render_skarrow.py" -- <out_dir>`.

## C0: Meshy creatures

`creatures.json` lists creatures the owner made in Meshy on his plan: image-to-3D, Meshy's auto-rig (a Mixamo-named
humanoid skeleton) and clips from Meshy's animation library, exported as one rigged .glb. The original is copied
unchanged to `RIMEBLOOD_DOWNLOADS/meshy/` (checked by sha256) and never committed. `build_creature.py` keeps Meshy's rig
and clips as they are (no retarget): it drops objects that are not the creature (Meshy's export carries a stray
Icosphere), merges the seam-split vertices, decimates the body to its triangle budget (the collapse keeps the skin
weights), replaces the PBR material with one slot carrying the base colour (normal and metal-rough maps dropped: the
night look draws the base colour), renames the clips for the game, trims a clip to a frame window (`trim`, at 30 fps:
one swipe out of Meshy's 4 s claw flurry), keeps root-motion clips in place (`in_place`: the hips' horizontal travel
removed, the bob kept), drops unused clips, and records each cycle's ground speed in the manifest (for
`EnemyDef.walk_anim_speed`). Godot renames `mixamorig:Hips` to `mixamorig_Hips`. Review frames:
`blender -b --factory-startup --python "$PWD/tools/art/render_creature.py" -- assets/art/creatures/<id>.glb <out_dir>`.
`build_creature.py` takes `tris=N` to build at another budget into a scratch folder (C0's bench did 3k, 6k, 12k, 22k).
