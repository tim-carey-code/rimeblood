> Copied 2026-11-28 from the owner-approved art notes (then kept in OpenClaw's `arpg-next/art/`); the sheet 13 update merged 2026-12-01. The concept sheets it discusses (01-13, and sheet 08's 2026-12-02 redraw) are **reference only and are not in this repo**: they are in `~/.local/share/rimeblood-agents/concepts/` (AI art is allowed in the game since 2026-11-30, owner; the concepts themselves stay out of the repo as reference).

# Rimeblood art direction — approved concept sheets

Owner-supplied Gemini concept art, 2026-11-28. These are the visual target.

| File | Subject | Verdict |
|---|---|---|
| `01-leechwright.jpg` | Leechwright front + back | **Locked** — use as the character target |
| `02-monsters.jpg` | Leeched, Sledge-Hound, Skarrow | **Locked as elite tier** — trash needs simpler variants |
| `03-world-village.jpg` | Frozen valley village at night | **Locked** — this is the M2 look-test target |
| `04-dungeon-ice-cave.jpg` | Ice cave under the village | **Locked** — the M2 dungeon target |
| `05-trash-enemies.jpg` | Rag-wrapped frost corpse-thing | **Locked** — this is the trash Leeched |
| `06-item-icons.jpg` | Five equipment icons in frames | Superseded by 07 |
| `07-item-icons-clean.jpg` | Five icons, isolated, no frames | **Locked** — the icon style |
| `08-rimeblood-heart.jpg` | The frozen sun's heart in the glacier | **Superseded** by `08-rimeblood-wound.png` (owner, 2026-12-02): the old premise; kept for comparison |
| `08-rimeblood-wound.png` | The wound in the glacier, the Red Sun growing in it, held in the Widow's clamp | **Sheet 08 now** (owner's pick, 2026-12-02; ChatGPT) — Varrow Glacier's clamp and the last room |
| `08-rimeblood-wound-alt-gemini.png` | The same brief from Gemini: a chained red mass in an ice pillar | **Alternate**, not the target (it reads as a heart again); kept for comparison |
| `09-rimeblood-horizon.jpg` | The glacier and its red wound from outside | **Locked** — the backdrop and skyline |
| `10-hearthkeeper.jpg` | The Hearthkeeper, front and back | **Locked** — the second class |
| `11-leechwright-mask.jpg` | Leechwright mask, six variants (front + 3/4) | **Superseded** by 13 (owner, 2026-12-01): the cracked-porcelain variant A is no longer the target; kept for comparison |
| `12-leechwright-masked.png` | Earlier masked Leechwright, mask inside hood, waist up | **Superseded** as the character appearance reference by 13; retained for comparison |
| `13-leechwright-frozen-storm.png` | Leechwright in the Frozen Storm, promotional key art | **Locked** — owner's preferred Leechwright appearance and key art direction |

## What the new story changes (owner, 2026-12-02)

The story is now `docs/story/STORY_SPINE.md` and `docs/story/STORY_BIBLE.md`. The owner: any concept art that no longer
fits the story can be redone. Sheet 08 is redone; nothing else is regenerated yet. This is the list.

- **08, redone 2026-12-02** (`08-rimeblood-wound.png`; the prompt is in the project files, `prompts/concept-08-redraw.md`). The brief was: the heart-coal was cut out nine years ago, so the red mass is not the sun's heart: it is **the wound,
  with the Red Sun growing where the heart was**, held in the Widow of Varrow's clamp of ice and chain (the bible's Varrow Glacier row), lit
  red, not gold (gold is kept for the last frame). Keep the scale, the one small figure and the vein network; the veins
  are the Red Sun's, under the whole Skarn.
- **02 and 05, names only.** The figures still fit; they are now called the Leeched (people the sun has drained and
  relit with a spark).
- **09** (the red wound on the skyline) already fits. **01, 03, 04, 07, 10, 13** carry no premise and are unchanged.

## Leechwright update — Frozen Storm

The owner chose sheet 13 as the Leechwright's appearance target, including its long beaked, round-eyed mechanical mask, hood, dark fur mantle, layered weathered armor and blood-magic lancet. Sheet 11's earlier mask is superseded as the appearance target. Preserve earlier references for comparison. This is a visual target, not a claim that the current in-game model matches. At gameplay scale test the mask silhouette; fur, straps and cloth should be simplified for modelling and performance. The painted concept is not a promise of in-game fidelity.

**In game (2026-12-02):** the hero wears sheet 13's mask as the owner's Meshy model (image-to-3D from his ChatGPT source image of the mask alone, made from sheet 13; a first procedural Blender attempt was rejected by the owner the same day). `tools/art/build_hero.py` cuts it to 6,000 triangles, tilts the beak up 15 degrees, scales it to 0.175 m wide and sets it in the hood's opening on the head bone, with its own texture. The story bible's breathing-coal is two small glowing slits on the upper sides of the beak, rising and falling with a slow breath (`systems/look/mask_coal.gdshader`). The lenses are dark in the texture and never glow. At the game camera (40 px) the read is a grey mask with a beak pointing down-screen and a warm speck: the beak shows the hero's facing even from above. A faint self-light that follows the texture (`Tuning.hero_mask_glow`) keeps it readable inside the hood; it is darker than the porcelain was. The coal's glow and breath are `Tuning.hero_coal_glow` and `hero_coal_breath`. Sheet 13's hood, fur mantle, armour and lancet are not rebuilt yet.

## The palette rule

Every frame in the game should hold to three tones and nothing else:

1. **Cold blue-teal** for shadow, snow, rock, fog. This is ~80% of the frame.
2. **Warm orange** for firelight only. Small area, high value — windows, the Hearth-Pot, torches.
3. **One red accent** — blood, the Rimeblood's glow on the horizon. Never more than a small fraction of the frame.

That discipline is why sheet 3 reads so well and it is the single most achievable "D4 looks" trick for one developer: the lighting does the work, not the texture budget.

## What is locked from each sheet

### Leechwright
- Long hooded coat, shoulder mantle, high collar. Back view reads as a silhouette at small size — good for a fixed high camera where the player sees the back most of the time.
- Lancet-blade in the left hand, blood coil in the right. The coil is the VFX target for Leech Bolt / Open Vein.
- Pouches and belt kit sell "field surgeon" without a single word of text. Keep 2–3 pouches, not all of them.
- **DECIDED 2026-11-28 (owner): the Leechwright is masked.** No facial animation, no face rig. *Updated 2026-12-01 (owner): the mask is sheet 13's long beaked, round-eyed mechanical mask, **not** cracked porcelain; the porcelain mask below is the superseded 2026-11-28 design (the in-game model wears the beaked mask since 2026-12-02).* This is the cheap and correct answer for a solo build: the mask carries identity, and every enemy can reuse the same no-face rule.
- *Superseded (porcelain design, 2026-11-28)* — mask design brief for modelling: pale cracked porcelain, three vertical cracks from the brow, no mouth detail, eye holes black or faintly red. It reads at low resolution because it is one high-contrast shape against a dark hood. **Superseded in detail by `11-leechwright-mask.jpg` variant A — see below.**

### Monsters
- **Sledge-Hound** is the strongest read of the three. It is also a quadruped, which is the animation risk flagged in M0/M1a. Concept is approved; the rig question stands.
- **Leeched** is drawn at elite quality. Trash Leeched must be a stripped version: rag wrappings, the frost cavity, no staff, no fine cloth.
- **Skarrow** is the best image but the most expensive object: chains, hooks, crows, crossbar. Reserve the full version for the M2 hero piece and prototype a reduced Skarrow (crossbar, tattered coat, one crow) until then.

## Round 2 — received and locked

### Ice cave (`04-dungeon-ice-cave.jpg`)
The best environment sheet so far, and it solves a level-design problem: it has **verticality**. The moonlight shaft, the timber scaffolding at three heights, ladders, and the small fire on a ledge with figures around it. That is a playable room, not just a picture.

Notes for the M2 room:
- Copy the structure, not the detail: one big shaft of cold light, two scaffold tiers, one warm fire, one dark exit. Four light sources total.
- The village rooftops visible above the hole connect the dungeon to the world without any extra geometry. Keep that.
- The ice is a flat colour with strong rim light. Model it as low-poly facets; do not chase translucency.

### Trash enemies (`05-trash-enemies.jpg`)
Approved. The four poses are the animation reference itself: idle hunch, walk, reach, leap. Hand the whole sheet to whoever rigs the trash mob.
- It reads as a wraith-mummy rather than the frost-cavity elite, and that is better: the elite Leeched keeps its unique chest cavity, trash stays cheap.
- No armour, no weapons, one texture. Buildable at 150 on screen.

### Item icons, first pass (`06-item-icons.jpg`)
Superseded by `07-item-icons-clean.jpg`. Kept for reference. What was wrong, so future icon prompts avoid it:

1. **No frames.** The stone frames and shared background are baked in; the game draws its own frame per rarity. Icons must be a single object on transparent or flat black.
2. **One item per image, centred**, croppable to a square and scaleable to 64, 128 and 256 px.
3. **The crystal is lavender** — the one colour outside the three-tone palette. It reads as generic fantasy gem. Socketables should be blood-red or bone-white.
4. Icons are the one place colour carries meaning: **rarity colour is the only saturated hue allowed in the UI.** White, blue, yellow, gold, orange — Diablo II's convention, and it must not be broken.

Re-prompt for a usable set:
```
Game inventory icons for a dark fantasy ARPG, isolated objects on flat black background, no frames, no borders: a cracked lancet blade, a bone-set staff, a rust-red vessel, a thick leather belt, a hide glove. Each item shown alone, centred, lit from upper left, painterly realistic, one object per image, no text, no labels.
```

### Item icons, second pass (`07-item-icons-clean.jpg`) — **LOCKED**
Correct on all three fixes: isolated objects, flat black, no frames, and the vessel is rust-red instead of lavender. This is the icon style for the game.

What to keep in every future icon run:
- **Crop, then cut out.** The sheet is one image; each item becomes its own PNG with the black removed and a 2 px soft shadow. Same light, upper left, so a full inventory grid looks coherent.
- **Warm browns, bone, rust and iron only.** Gear is warm; the world is cold blue. That contrast is what makes loot read at a glance. Rarity colour comes from the UI frame, never the art.
- **Lancet and belt are the strongest at small size.** The staff keeps its skull cluster near the top and thins out below — at 64 px only the top survives, so crop staffs tight on the head, not the full length. Rule: the identifying detail must sit in the top third of any tall item.
- The glove is stitched hide rather than plate, which suits a Leechwright. Keep leather ahead of metal for this class.

### The wound (`08-rimeblood-wound.png`) — sheet 08 since 2026-12-02
The owner's pick of two redraws for the story. A long ragged gash in a hill of ice, a raw red mass swelling out of it,
black iron chains wrapped round the hill and spiked into the cavern walls, thin red veins running out through the ice
and down through the ledge, one small hooded figure with a staff at the bottom. Checked against the brief:

- **It reads as a wound with something growing in it**, not a heart or an orb. That is the whole point of the redo.
- **The clamp is there and looks handmade**: heaped ice, chains with icicles, spikes in the walls. The 3D room needs the
  chains as real geometry (a few long catenaries, instanced links); the ice hill is one mesh.
- **Red only, no gold.** The red is a small part of a cold blue frame, so the palette rule holds.
- **Scale, the figure and the veins are kept.** The veins run under the ledge the figure stands on, which is the
  "under the whole Skarn" read.
- Differences from the old sheet to keep in mind: the mass is **inside the ice hill, lit from within**, no longer hung
  in clear ice, so the "emissive mass behind translucent ice" trick below still works; the gash is **wide, not tall**,
  which suits the fixed high camera better than the old upright heart.

The notes below were written for the old sheet (`08-rimeblood-heart.jpg`, superseded) and still hold where they talk
about the room, the vein motif and the build.

This is the image the game is named for, and it is the best of the eight. A red heart suspended in blue ice, vein network branching through the glacier, one tiny figure with a staff at the bottom for scale. It is silent, enormous, and it is clearly the thing the whole world is waiting under. (That described the old sheet: the red mass is now the wound, above.)

Where it sits in the game:
- **The final chamber**, not a skybox. Boss arena for the end of Tier I or the end of the campaign — a room built around one enormous object you walk toward.
- The red vein network is the single most reusable motif in the whole set. It can carry the Frozen item treatment (ice with red threads inside), the boss telegraphs, the Hearth-Pot's glow, the loading screens and the UI ornament. One motif, everywhere, no extra art.

Two constraints for the 3D room:
- The heart is **backlit by its own glow**, so it needs no detail — an emissive red mass behind translucent ice reads correctly at any polygon count.
- The veins are the expensive part if modelled as tubes. Do them as **textured planes and light shafts**, not geometry.

Still missing: the **horizon version** of the Rimeblood (the glacier from outside, red wound on the skyline), which is what the village sheet shows and what the backdrop needs. Different image, different use.

### The horizon (`09-rimeblood-horizon.jpg`) — **LOCKED**
The backdrop version. Where 08 is the room you finish in, this is the thing you see from every hilltop for the whole game.

Why it works technically — this is the cheapest hero shot in the project:
- **Black sky band across the top third**, glacier in the middle, misty valley floor at the bottom. That is already the frame layout a fixed high camera wants: headroom above the player, readable ground below.
- The wound is an **emissive shape plus a red fog spill** on the valley. Painted backdrop on a distant mesh, fog colour, one emissive plane. No geometry, no navmesh, no gameplay cost. This can ship in M2.
- **It is a landmark.** The glacier's silhouette is distinctive enough to navigate by, which is what Diablo II's acts do — you always know where you are going.

The ruined longhouses in the fog are the story: the villages that died. Keep them in any version of this shot.

### Colour script, from the nine sheets
Cold blue-grey world, black sky, warm orange firelight, one red light. The red **moves**: it is a distant glow from the valley, a spill on the fog as you close in, a heart in the ice at the end. That progression is the whole game's lighting plan in one sentence, and it is achievable with one directional light, one fire light, and one emissive object per zone.

### The Hearthkeeper (`10-hearthkeeper.jpg`) — **LOCKED**
Approved, and it does the one job a class roster needs: a silhouette that cannot be confused with the Leechwright.

- **Wide and round against lean and tall.** Fur mantle, layered skirts, hunched heavy stance. At 40 px the two are instantly different, which is the whole point.
- **She is the orange light source.** Warm light from her own caged brazier, cold blue rim from behind. That is the palette rule made into a character, and it has a gameplay consequence worth keeping: the Hearthkeeper carries light into a nine-year night, so she is visible where the Leechwright is not. That contrast can drive her whole skill identity — light, warmth, warding — without any new art. **(Owner should confirm this is the direction he wants.)**
- **No face rig is needed.** She is a sculpted static face, not an animated one, because nobody in this game speaks. *(Withdrawn by the owner, 2026-12-02: people speak. A static face still serves, since talk is text panels with no lip-sync; see `OWNER_BRIEF.md`.)* The Leechwright's mask and her weathered face are the same technical cost: zero.
- **Fur is the one expensive thing.** Model it as 3–4 sculpted clumps, not strands and not alpha cards. Alpha cards cost fill rate and fall apart in motion; clumps read as fur at gameplay distance.
- **The caged brazier staff** is an unusually good readable object — a lantern on a stick. It doubles as her weapon type and as a light.

### Class visual language, locked
| | Leechwright | Hearthkeeper |
|---|---|---|
| Colour | deep red, cold | orange, warm |
| Shape | lean, tall, hooded | wide, round, furred |
| Light | none, she draws blood | carries it |
| Animation | precise, surgical | heavy, deliberate |

### Leechwright mask (`11-leechwright-mask.jpg`) — ~~LOCKED, variant A~~ **SUPERSEDED by sheet 13 (2026-12-01)**
*The notes below describe the superseded porcelain design; the in-game model wears sheet 13's beaked mechanical mask since 2026-12-02.*
Six variants in a 2 x 3 grid, each shown front and three-quarter. Labelled for reference: **A** top-left (clean, two deep brow cracks), **B** top-right (same plus fine crazing), **C** middle-left (engraved filigree brow), **D** middle-right (shattered into plates), **E** bottom-left (one crack, smaller, stained), **F** bottom-right (heavy crackle, dark grime).

Build-constraint checks:
- **Readability at gameplay size.** At 40 px the mask is about 5 px tall inside the hood. Only two things survive: a pale oval and two dark eye holes. Cracks, filigree and staining do not read at gameplay size — they are for portraits, the character screen and close cameras. So the choice is decided by the oval and the contrast, not the detail.
- **Silhouette.** A, B, C and E keep a clean oval edge; that is what reads inside a hood. D's broken edge fights the hood outline and turns into noise at small size. F's grime drops the contrast, which is the whole reason the mask works.
- **Palette.** Bone-white with dark-red eye cavities — inside the rule (bone/neutral plus the one red accent). F drifts grey-brown; everything else is in.
- **Modelling cost.** The mask is one rigid mesh parented to the head bone, no rig, no blendshapes. A is the cheapest: smooth surface, the two main cracks as one real geometry split plus normal map. B adds a crazing texture (free). C's filigree needs a sculpt bake (cheap but adds a step). **D is expensive** — a dozen separate plates with gaps and thickness — and is rejected for the class.

What is locked from A:
- Smooth bone-white porcelain oval, neutral closed face, sculpted nose and closed lips. **This replaces "no mouth detail"** — subtle closed lips read as uncanny and calm, which suits a surgeon, and cost nothing on a static mesh.
- **Two** deep vertical cracks from the crown, not three. The right-hand crack runs **through the eye and down the cheek like a tear line.** Keep that exact feature; it is the mask's signature.
- Eye holes dark with a faint red depth, never glowing. Glow would compete with the Rimeblood's red as the one light accent.
- Optional, untested: a faint red thread inside the main crack, borrowed from the vein motif in `08`. Try it in the look test, drop it if it muddies the 40 px read.

Reusable motif: **the crack through the eye.** It can mark the Leechwright's UI portrait, her skill icons (Open Vein, Leech Bolt), the death screen and the class-select card with no new art.

The other variants, for later use only:
- **B** crazing is a free texture swap — candidate for a worn or high-level cosmetic.
- **C** filigree is the natural unique-item / prestige variant.
- **D** shattered is a good **death or near-death VFX reference** (the mask breaks apart on a kill cam), not a wearable.
- **E** and **F** are superseded by A.

~~Still unverified: no image yet shows the mask inside the hood.~~ Settled by `12-leechwright-masked.png`.

### Leechwright, masked (`12-leechwright-masked.png`) — ~~LOCKED~~ **SUPERSEDED by sheet 13 (2026-12-01)**
The combined read of `01` and `11`. It answers the open question: **the mask inside the hood is the strongest read in the whole set.** The pale oval is the brightest thing in the frame, framed by the darkest thing in the frame.

Build-constraint checks:
- **Readability at gameplay size.** Pass. At 40 px the figure is a dark hood with one bright dot of mask — that dot is the class identifier. It shows only when she faces the camera (moving down-screen); moving away, the hood and ragged mantle carry the read, so `01`'s back view still applies.
- **Silhouette.** Pointed hood plus the wide ragged mantle make a cone-on-a-cape shape that cannot be confused with the Hearthkeeper's round, furred mass.
- **Palette.** Pass. Cold blue rim light, near-black leather, bone-white mask, red only in the eye depth, the bandage stain and the vials. Exactly the three-tone rule.
- **Modelling cost.**
  - **Hood interior must be dark by material**, not by lighting luck: give the inner hood a near-black unlit-looking material so the mask pops under any light. This is the one thing that makes or breaks the read in 3D.
  - **Ragged mantle:** model as one rigid mesh with a jagged edge, or jagged alpha on the hem only. No cloth simulation.
  - **Surgical kit is too much for geometry.** Scissors x2, bone saw, forceps, scalpels, three vials, bandage roll, crossed bandoliers, pouches. None of the small tools survive at 40 px. First build: model the **bone saw** and the **vial rack** as solid shapes (the two that change the outline), and bake everything else — scissors, forceps, straps, buckles — into the texture and normal map. Still 2–3 pouches.
- **Mask.** Variant A with one dominant crack through the right-hand eye (viewer's right) and down the cheek; the second crack is reduced to a short branch. Accept this: one crack is cleaner than two at any size. Closed lips, dark eye holes with red depth, no glow — all as locked.

What this sheet does not show: hands, the lancet-blade and the blood coil, legs, back. `01` remains the reference for all of those.

**The Leechwright is now fully specified for a first model.** No more Leechwright art needed until there is geometry to compare against.

## Round 3 — still open

- **Rimeblood itself.** Nothing has been drawn of the red horizon phenomenon or whatever the player is fighting toward. It is the game's title and its mystery; it needs one image.
- **Skarrow's reduced prototype version** (crossbar, tattered coat, one crow), since the full sheet is M2-only.
- **UI frame and belt layout**, if you want the HUD art-led rather than built in Godot shapes.
- ~~Rimeblood itself~~ done in `08` and `09`. Remaining genuinely open: reduced Skarrow, HUD (optional).

## Practical notes for the build

- Concept art is reference, not assets. Nothing here goes into the game directly.
- 3D models will be stylised, not photoreal. The sheets set **shape, palette and mood**; the meshes will be simpler.
- The AI-art copyright question (plan question 28) is still open. Concept art used only as internal reference does not ship, so it is low risk either way.

## Scale (2026-12-02)

The owner's playtest note: the hero looked far too small, and even the townsfolk looked huge beside him. Measured (bind
pose, top of the model above the soles, at the scale the game uses; `tools/world/measure_heights.gd` prints the table):
the hero was 1.95 m to the hood's peak (1.81 m body), the townsfolk 1.86 m, the Leeched 1.73 m. On height they were
nearly even; the townsfolk read huge because the Kenney stand-ins are chibi (a third of their height is head) and twice
the hero's bulk. One metre is one unit, and this is the scale every model is built to:

| Who | Height (top of model) | Now |
|---|---|---|
| **The hero (Leechwright)** | **2.25 m to the hood's peak (about 2.1 m to the crown of the head)** | the owner's Meshy model, built at 2.25 m, at scale 1.0 (`scenes/player/player.tscn`, `model_scale`; 2026-12-02) |
| Townsfolk (Brannoc, Tova, Hessa, Edda, the frozen villagers) | 1.6-1.7 m: a head under the hero | Kenney mini stand-ins at 2.1 (`Tuning.npc_model_scale`) |
| Common Leeched (minion, Thrall) | 1.7-1.8 m | KayKit skeleton at 0.8 |
| Bigger trash (Barrow-kin, Rime-callers, Wailers) | 2.0-2.3 m: the hero's height | 0.85-0.95 |
| Small vermin (Rimelice) | about 1 m | 0.45 |
| Bosses | 2.5 m and up (Sledge-Hound 2.7 m, Skarrow 4.5 m) | |
| Doors | a storey is 2.6 m (house kit), a cellar hatch 2.2 m | |

- **The Meshy hero** (in the game since 2026-12-02) is built to **2.25 m to the top of the hood, about 2.1 m to the crown, at scale 1**;
  `model_scale` is back to 1.0 and the Kenney-era 1.15 is retired. Check it with `measure_heights.gd` before import.
- The hero's collision capsule is 1.95 m tall and keeps its 0.4 m radius (the navmesh agent is 0.5 m by 2.0 m, so no
  navmesh changes). The gait's ground speed is measured at scale 1 and multiplied by `model_scale`, so the feet keep pace.
- The masked head, the mask and the gear ride the model's bones, so they scale with it; the paper doll renders the model
  on its own and is unchanged.
- Before/after pictures at the game camera: `tools/capture/capture_scale.tscn` (the hero beside Brannoc and Tova and among the common monsters, at the default and nearest zoom; it prints each body's height on screen in px).
