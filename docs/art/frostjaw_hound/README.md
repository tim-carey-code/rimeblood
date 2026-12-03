# The Frostjaw Hound: a real wolf body (APPROVED brief, 2026-12-03)

**Approved by Tim, 2026-12-03: "Approve as drafted"** (the look, the prompt, the TRELLIS route on the Quaternius
Wolf skeleton, the budget and the clip list). The source image itself is still Tim's to make and approve before
TRELLIS runs.

**2026-12-02, the Art Director (with the Technical Artist on the route).** For Tim's sign-off of the source image
before anything is generated (PIPELINE §2 and §3; STATUS T10). Nothing here spends Meshy credits or runs a model.

**Why:** the Frostjaw Hounds still wear the Kenney zombie stand-in (`data/enemies/frostjaw_hound.tres`: a humanoid at
scale 1.7, sped up to 7 m/s). Tim wants a real wolf body. If B3 in the [Act 2 boss brief](../../planning/briefs/ACT2_BOSSES.md)
is a yes, they are also the Long Drover's drove-dogs.

---

## For Tim (one minute)

- **Route: local TRELLIS, no Meshy credits.** The hounds are a trash family, and the asset split puts trash on
  TRELLIS. Meshy's auto-rig does not rig four legs anyway (PIPELINE §3), so Meshy would cost about 35 credits and give
  nothing TRELLIS doesn't.
- **Rig: the Quaternius Wolf's skeleton, not a new Rigify rig.** That CC0 wolf is already on your disk and already
  drives the Sledge-Hound's clips through `build_hound.py`. Putting the new mesh on its skeleton brings idle, walk, run,
  bite, lunge, hit and death for free. Rigify is kept for the one or two clips the library lacks (the flank sidestep,
  a howl) and as the fallback if the mesh won't fit that skeleton.
- **Budget:** 6,000 triangles and a 1024 px base colour, like every trash family (C0).
- **What you do:** make the source image in ChatGPT with the prompt in §2, approve it, then TRELLIS runs on your PC (about 70 s, Firefox closed). After that you see the model
  and each clip by eye.

---

## 1. The look

A starved wolf of the Skarn, not a monster dog: the Sledge-Hound is the big, harnessed, spiked one, and the
Frostjaw must not read as a small copy of it.

- **Silhouette first (it is 40 px tall at the game camera):** long legs, a narrow waist with the ribs just showing, a
  low-carried head, and a thick **frost-stiff ruff** on the neck and shoulders that bristles up. A long straight tail.
- **Fur:** dark blue-grey, matted into clumps, with pale frost on the back, the hackles and the ruff. Ice crusted
  around the muzzle and the jaw (the "Frostjaw"); the lower jaw a little pale with it.
- **Eyes:** open and clearly visible, pale. In game they glow cold cyan (every enemy's rule); the glow is added by the
  build script, so the source image only needs the eyes clear.
- **No** harness, chain, spikes, bone plates, armour, red, wounds, or blood. Red is the Rimeblood's colour and the
  palette keeps it rare.
- **Size in game:** about 0.95 m at the shoulder, 1.35 m to the ear tips, 1.9 m nose to the root of the tail (about
  1.2x a real wolf, the same uplift as the hero's 2.25 m). The Sledge-Hound is 2.7 m to the ear tips, so a pack beside
  it reads as its dogs.
- **Palette rule** (ART_DIRECTION): cold blue-teal body, no warm colour on it; the firelight and the hero's coal do
  the warm work.

## 2. The source image (ChatGPT)

What image-to-3D needs, learned from the hero's mask and the Leeched: **one animal, whole, side three-quarter view,
standing still, legs apart, plain background, even light.** TRELLIS fuses limbs that touch or overlap, and it bakes any
shadow or fog into the texture.

**Prompt (paste as written):**

> A single starved grey wolf for a dark-fantasy video game, standing still in a neutral pose, full body, seen from a
> three-quarter front-left view at eye height. All four legs straight, apart and clearly visible, none crossing or
> hidden behind another. Mouth closed, head level, ears up, long straight tail held out behind, not curled.
> Long legs, narrow waist with the ribs faintly visible, a thick frost-stiffened ruff of fur on the neck and
> shoulders. Dark blue-grey matted fur with pale frost on the back and the ruff, ice crusted around the muzzle and the
> jaw. Pale open eyes. Painted, stylised realism, hand-painted texture detail, like a high-quality action RPG creature
> model sheet. Plain flat light-grey background, soft even studio light from the front, no cast shadow, no ground, no
> snow, no fog, no particles, no motion blur, no text, no frame, no harness, no armour, no blood. The whole wolf in
> frame with a margin on every side.

**A second image (recommended, same chat, right after):** "The same wolf, the same pose, seen exactly from the side
(left side), on the same plain background." TRELLIS has a multi-image mode, but the local
`trellis.sh` takes one image, so the three-quarter view is the one that runs; the side view lets the Technical Artist check
the proportions against the Quaternius skeleton before anything runs.

**If it comes back wrong:** legs crossing or one hidden: ask for "legs spread wider, all four visible". Snow, fog or a
ground: repeat "plain flat light-grey background, no ground". A cartoon look: "less stylised, painted realism". A
monster (too many spikes or too big a jaw): "an ordinary wolf, starved, not a monster".

The approved image goes to `~/.local/share/rimeblood-agents/ai-originals/` unchanged (with the prompt beside it), and a
row in `assets/AI_ASSETS.md` and `assets/CREDITS.md` ("AI-generated") goes with the first committed file made from it.

## 3. The route

| | Local TRELLIS (recommended) | Meshy |
|---|---|---|
| Fits the asset split | **Yes:** trash families and props go to TRELLIS | No: Meshy is for heroes, NPCs, bosses and landmarks |
| Cost | No credits; about 70 s on Tim's PC through Remote Control (16 GB cap, Firefox closed) | About 35 credits to generate |
| Rig | None from either: both give a static textured mesh | Meshy's auto-rig is for humanoids; four legs go the M3 hound's way anyway |
| Quality risk | A rougher texture and topology; the build cuts it to budget and the camera is far | Cleaner, but the gain is lost at 40 px |

**Then, in `tools/art/` (Technical Artist, about 3-5 agent hours):**
1. A row in `creatures.json` style for the hound (`tools/art/build_creature.py` or a `build_hound.py` variant): the
   source and its sha256, **6,000 triangles**, a **1024 px** base colour, the bone map.
2. **Fit to the Quaternius Wolf's skeleton** (CC0, the owner's download, already used for the Sledge-Hound): scale and
   pose-match the TRELLIS mesh to the wolf's rest pose, bind it with automatic weights, and clean the weights at the
   jaw, the tail and the ruff. The clips then come through the same rest-aware retarget as the Sledge-Hound's
   (`tools/art/bonemaps/wolf_to_hound.json`).
3. **Eyes:** the night look's eye mask, the route now on `main` for creatures with painted eyes: an `"eyes"` entry in
   `tools/art/creatures.json` and `tools/bake_eye_mask.gd`, which writes `assets/art/creatures/<id>_eyes.png`. This is
   why the source image needs the eyes open and clear.
4. **Rigify only where needed:** Blender's Rigify wolf metarig for the clips the library lacks (below), keyed by hand
   and retargeted onto the same skeleton; or as the whole rig if the mesh's proportions will not sit on the
   Quaternius skeleton.
5. Review frames (`render_creature.py` / `render_hound.py`), the far tier's descriptor (`tools/bake_vat.gd`; Godot's
   vertex count stays well under 16,384), captures at the game camera at night beside the hero and the Sledge-Hound.

## 4. The clips

| Game name | Use | Source | Note |
|---|---|---|---|
| `idle` | Standing, waiting in the pack | Quaternius `Idle` | |
| `walk` | Pack drift before it sees the hero | Quaternius `Walk` | |
| `run` | Its 7 m/s chase | Quaternius `Gallop` | Stride matched to the ground speed (as the Leeched's feet are) |
| `bite` | The 3.5% bite every 1.0 s | Quaternius `Attack` | Impact time set against today's 0.3 s tell |
| `lunge` | A short leap onto the hero from 3-5 m, from behind | Quaternius `Gallop_Jump`, trimmed | The behaviour is new: a Game Director spec and a Systems number first |
| `flank` | Circling to the hero's back before it bites | The `run` clip on a curved path (the AI), first; a hand-keyed sidestep trot (Rigify) only if it looks wrong | Flanking is mostly movement, not a clip |
| `hit` | A flinch | Quaternius `Idle_HitReact1` | The combat feel's code flinch also covers it |
| `death` | A fall | Quaternius `Death` | Cut to the fall (1.6 s) for the corpse pose; no corpse after a cold kill (it shatters) |
| `howl` (optional) | The pack arriving (the Drover's whistle, a unique's call) | Rigify, hand-keyed | Not in the library; skip it if B3 is a no |

Tim sees every clip by eye before it ships (PIPELINE §3).

## 5. Done when

The hound's `EnemyDef` points at the new model and clips (tell still matching the bite), `test_creature` passes on the
far-tier descriptor, the family test and `test_perf` hold with a pack of 6, and Tim has seen the captures and the clips.
Hours and credits (none) go in PIPELINE §8.
