---
name: art-and-audio
description: Rimeblood's art and sound - the headless Blender pipeline (tools/art/), the hero's sockets, gear models and tints, item icons, the owner's AI images and their switches, the sound bank's slots and the generated drop sounds. Load before touching assets/, tools/art/ or any sound.
---

# Art and audio

The licensing rules (CC0, CREDITS rows, the AI log) are in `AGENTS.md`; this is the detail.

## The Blender pipeline (M3)
- Blender 5.3 is installed as a Flatpak (`blender` runs headless). The pipeline, `tools/art/build.sh`, is its only user;
  the game and the tests never need it. The Flatpak needs absolute script paths
  (`blender -b --python "$PWD/tools/art/..."`).
- Its outputs in `assets/art/` (hero, gear, hound, props, icons, `assets/art/manifest.json`) are committed.
  ```
  tools/art/build.sh            # rebuild assets/art/ with headless Blender (about 11 s)
  tools/art/test_pipeline.sh    # the pipeline script test (needs Blender and the sources)
  ```
  `tools/art/test_pipeline.sh` proves a rebuild matches (bones, sockets, material slots, clips and lengths, icon sizes);
  the .glb bytes may differ between Blender runs, the manifest may not.
- Source packs come from `RIMEBLOOD_DOWNLOADS` (default `~/.local/share/rimeblood-agents/downloads/`, the only copy).
  `tools/art/README.md` has the rest.
- `tools/art/process_ui_textures.py` reads the owner's UI originals from
  `~/.local/share/rimeblood-agents/ui-overhaul/texture-originals` by default (`src=` to change it).

## The hero and gear
- The hero is the owner's whole Meshy model (2026-12-02): hooded, in sheet 13's beaked, round-eyed mechanical mask
  (**not** cracked porcelain; `docs/planning/ART_DIRECTION.md`), made with Meshy image-to-3D from four ChatGPT views and
  Meshy's auto-rig at 2.25 m, the original `RIMEBLOOD_DOWNLOADS/meshy/hero_rigged.glb` (sha256 in `hero.json` "meshy").
  `build_hero.py` hands it to `build_hero_meshy.py` while `hero.json` "body" is "meshy" ("ubc" builds the old dressed
  Quaternius body with the separate Meshy mask, `hero.json` "mask"). The Meshy build renames the Mixamo bones to the
  UBC names the game and the bone maps use, re-rests Meshy's A-pose into the library's T-pose (so the UAL and Mixamo
  clips retarget as before), decimates to 15,000 triangles (the mask at most 4,000), shares one 2048 px base colour across
  the tint slots (coat, gloves, boots, belt: by each face's main bone and height), the untinted `hood` and the mask
  (the face plate in the hood's opening and the beak, `hero.json` "mask_face"), split off as the `Mask` object, and lays two glowing coal slits on the beak (`mask_coal`). The game dresses those slots in
  `Player.hero_override()` (the paper doll too): a faint self-light that follows the texture (`hero_mask_glow`) and the
  coal's slow breath (`systems/look/mask_coal.gdshader`, `hero_coal_glow`, `hero_coal_breath`). Armour never tints his
  textured body (owner, 2026-12-02: quality shows on the item, not on him; per-base Meshy armour pieces are the idea
  for later); a worn helm is not drawn over the model's own hood
  (`HeroGear.wears_helm_model`).
- The hero is `assets/art/hero/leechwright.glb`, made by `tools/art/build_hero.py`. Never edit a .glb by hand: change
  the script or its JSON and re-run `tools/art/build.sh`, then `tools/art/test_pipeline.sh`.
- Gear hangs on socket bones (`socket_hand_r`, `socket_hand_l`, `socket_head`) through `HeroGear`
  (`scripts/player/hero_gear.gd`). A gear model is `assets/art/gear/<base id>.glb`, authored in the socket's frame
  (`tools/art/README.md`).
- Body, gloves, boots and belt tint the model's material slots of those names (`data/items/tints.json`,
  `systems/items/hero_tints.gd`).
- The Sledge-Hound's clip viewer is `scenes/viewer/hound_viewer.tscn` (`scripts/viewer/`).

## Icons
- Pipeline icons are `assets/art/icons/<base id>.png`.
- Where no AI or pipeline icon exists, item icons fall back to drawing in code (`scripts/ui/item_icons.gd`; warm
  palette, rarity only in the frame).

## The owner's AI images (M4a)
- The owner's Gemini images are in `assets/art/ai/` (icons, the wool detail, the ward banner's cloth), each behind a
  `Tuning` switch (`ai_icons`, `hero_cloth_ai`). The porcelain face texture (`mask_face.png`) is unused since the
  beaked mask; its switch is gone.
- The ward banner prop is `assets/art/props/ward_banner.glb` (`tools/art/build_banner.py`).
- The owner's Meshy props (M4e, image-to-3D on his paid plan) are cleaned by `tools/art/build_ai_props.py` (data:
  `tools/art/ai_props.json`; sources in `RIMEBLOOD_DOWNLOADS/meshy/`, checked by sha256) into `assets/art/props/ai/`:
  K1 palette-slot glbs, textured by default (the graded base colour embedded; Godot extracts `<id>_albedo.png`), and
  their own `manifest.json`. The world sets them down through `scripts/world/ai_props.gd` (a layout's `ai_props`; the
  builder makes each one's collider from its manifest row, the dressing draws its glb): see the `world-and-bosses` skill.
- The owner's TRELLIS props (prop plan batch 1, 2026-12-03: three standing stones, five rocks, the cliff block, the
  event cairn): TRELLIS image-to-3D (MIT licence) run locally from his ChatGPT images
  (`~/.local/share/rimeblood-agents/trellis/trellis.sh IMAGE OUT_DIR`, about 80 s, 16 GB RAM cap), cleaned by the same
  `build_ai_props.py` (`"tool": "trellis"`, sources in `RIMEBLOOD_DOWNLOADS/trellis/batch1/<id>/`, `"drop_loose"` drops
  stray fragments). Rocks and the cliff block share one 1024 x 512 atlas (`ai_props.json` "atlases"), the standing
  stones another, so a merged cell of them draws one surface per slot. The dressing names them `ai/<id>` wherever a
  Kenney model went (`SquareDressing.kit`, `AI_KIT` maps each to the Kenney model it replaces, the fallback if its glb is
  missing); each is sized to that Kenney model at scale 1. The waypoint ring is `AIProps.WARD_RING` (stones a and c; the
  builder takes the ring's colliders from the manifest); b, a broad carved boulder, stands in Saltwick's market. The
  large rocks merged on the shoulders and the road are squashed to 0.7 high (`SquareDressing.AI_SQUASH`); the standing
  stones' light is cut by `Tuning.ai_atlas_gain` (they stand by the ward flame). TRELLIS textures come out darker than
  the images: `snow_lift` and `dark_floor` in `ai_props.json` lift the snow caps and a near-black back; `trim_apron`
  cuts a snow skirt fused round a foot (rock_tall_b).
- Meshy creatures (C0, `docs/C0_RESULTS.md`): the owner's rigged and animated Meshy .glb, cleaned by
  `tools/art/build_creature.py` (data: `tools/art/creatures.json`) into `assets/art/creatures/` with Meshy's own rig
  and clips; review frames with `tools/art/render_creature.py`. Budget: a trash monster 6,000 triangles and a 1024 px
  base colour. The first one, `hollow_meshy`, is a test monster (`data/enemies/hollowed_meshy.tres`, only in the game
  behind `swap=hollowed:hollowed_meshy`, `tools/play.sh creature`; since 2026-12-02 the Leeched's default body).
  A creature whose eyes are painted into its texture gets the night look's glowing eyes from a baked mask:
  `tools/bake_eye_mask.gd` (Godot, no Blender) reads `"eyes"` in `creatures.json` (two disc centres on the rest-pose
  face, a radius) and writes `assets/art/creatures/<id>_eyes.png`; the family's `EnemyDef.eye_mask` hands it to
  `enemy_night.gdshader`. Re-run it (then `--import`) when the model or its `"eyes"` change; `test_look` checks it.
- Every AI-made file needs its `assets/AI_ASSETS.md` row and a CREDITS row marked "AI-generated" (see `AGENTS.md`).

## Sound
- Every sound is a slot in `systems/sound_bank.gd` (`SLOTS`: files, volume, pitch), listed for the owner in
  `docs/SOUNDS.md`; keep the two in step.
- A file named `<slot>.ogg`/`.wav` in `assets/sounds/` overrides a slot.
- Recorded files need a `assets/CREDITS.md` row each and the pack's licence beside them (`test_feel` checks).
- Combat slots stay at least 3 dB under the Rare drop's peak.
- Drop sounds are generated by `tools/gen_sounds.py` (`python3 tools/gen_sounds.py`). It is deterministic: re-run it
  after changing it.
