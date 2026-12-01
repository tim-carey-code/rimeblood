# AI-made assets

For the Steam AI disclosure. **AI art is allowed for any game asset (owner, 2026-11-30)**, widening the 2026-11-29
decision (plan question #28: textures, inventory icons and one test prop). Still not allowed without the owner's
approval: any paid or sign-up AI tool. Steam requires disclosing AI content players see, so every file is logged below.

Every AI-made file in the repo gets a row here (path, tool and model, prompt, date, edited afterwards or not) **and**
a row in [CREDITS.md](CREDITS.md) marked "AI-generated". Files go in assets/art/ai/ (the UI texture slots in assets/ui/).

| File | Tool and model | Prompt | Date | Edited afterwards |
|---|---|---|---|---|
| `assets/art/ai/mask_face.png` (512 x 512) | Google Gemini (Hydrogen max, as reported by the owner) | Prompt 1 below (the mask's face texture) | 2026-11-29 | Yes: the owner's 2048 x 2048 JPEG (named `_mask.png`) converted to PNG and resized to 512 x 512 (Lanczos). Laid on the mask by its pipeline UVMap; **switch `Tuning.hero_mask_ai`, off by default** (M3's plain porcelain read better at the game camera: see docs/M4A_RESULTS.md) |
| `assets/art/ai/cloth_wool.png` (256 x 256) | Google Gemini (Hydrogen max, as reported by the owner) | Prompt 2 below, **second generation**: the owner re-made the cloth image with a revised prompt (the revision's wording was not passed to the agent) | 2026-11-29 | Yes: from the owner's 2048 x 2048 JPEG (`_cloth.png`, replaced 10:15): a 512 x 512 crop of the wool half well away from the seam (x 1420, y 1120), a high-pass (minus a 24 px blur) to drop the light and shade that showed the repeat, made to tile by offset-and-blend (rolled half a tile, blended under a radial mask), resized to 256, greyscale, levelled to a mean of 0.86 with a small spread. Checked over a 3 x 3 repeat. Used as a low-contrast detail on the mantle (`Tuning.hero_cloth_ai`, on) |
| *(not in the repo)* cloth, leather swatch | Google Gemini (Hydrogen max, as reported by the owner) | Prompt 2, second generation (as above) | 2026-11-29 | **Made, not used:** a 512 x 512 crop of the leather half, treated the same way; its creases repeat visibly over a 3 x 3 tile, so it is left out (it would have gone on the coat and hood) |
| *(not in the repo)* cloth, first generation | Google Gemini (Hydrogen max, as reported by the owner) | Prompt 2 | 2026-11-29 | **Superseded, not used:** a checkerboard of separate leather and wool panels, not seamless cloth; replaced by the owner before it was processed |
| `assets/art/ai/icons/gutting_lancet.png`, `skinning_knife.png`, `hatchet.png`, `wool_hood.png` (48 x 96, 48 x 96, 48 x 144, 96 x 96) | Google Gemini (Hydrogen max, as reported by the owner) | Prompt 3 below (icons: weapons and helm) | 2026-11-29 | Yes: from the owner's 2752 x 1536 JPEG (`_icons_weapons.png`): the white background keyed to alpha (a flood fill from the edges at 9% fuzz), each object cut out as its connected region, the edge eroded 7 px and softened (no white fringe), the three blades turned 31 degrees to stand upright, each fitted to its inventory cell size with a 3 px margin. Mapped in the prompt's order. Switch `Tuning.ai_icons` (Options), **on by default** |
| `assets/art/ai/icons/quilted_coat.png`, `mittens.png`, `fur_boots.png`, `rope_belt.png` (96 x 144, 96 x 96, 96 x 96, 96 x 48) | Google Gemini (Hydrogen max, as reported by the owner) | Prompt 4 below (icons: armour) | 2026-11-29 | Yes: from `_icons_armour.png`, the same steps (no turn); the belt's enclosed white centre keyed too |
| `assets/art/ai/ward_banner.png` (512 x 977) | Google Gemini (Hydrogen max, as reported by the owner) | Prompt 5 below (the test prop: a ward banner) | 2026-11-29 | Yes: from the owner's 1536 x 2752 JPEG (`_banner.png`): the white background keyed to alpha from the edges, the white holes in the torn hem and the side margins keyed too, the edge eroded 2 px and softened, trimmed, resized to 512 wide. The cloth of the one AI test prop: `assets/art/props/ward_banner.glb` (a pole and cross-bar modelled by `tools/art/build_banner.py`, no AI), two of them in Saltwick Hold |
| `assets/ui/panel_hide.png` (256 x 256, 9-slice margin 28, tiled) | Google Gemini (as reported by the owner) | UI prompt (summary): a square worn dark hide panel with a stitched leather border and sinew lashings at each side's midpoint, flat front view (assets/ui/README.md slot table; docs/planning/UI_STYLE_SHEET.md, frames and panels) | 2026-11-30 | Yes, by `tools/art/process_ui_textures.py` (deterministic): from the owner's 2048 x 2048 JPEG (`ui_panel.png`): the black outside the border cropped (12 px) and keyed at the wavy leather edge; each side's border band (116 src px deep, the stitches and the inner groove) taken out, its midpoint **lashing cloned over** with the same side's stitching from further along (the shift chosen so the stitches line up at both ends, feathered); each side's edge a periodic piece starting right after its corner (best-matching length ~820-870 src px, ends cross-faded) so the edges tile; corners from the original's corners; the centre an 800 px crop levelled (minus a 60 px blur) at 80% contrast and offset-and-blended to tile; all scaled to 0.24 (border -> 28 px), leather graded cool and darker (stitches keep their sinew colour), 92% opaque |
| `assets/ui/bar_hide.png` (256 x 84, margin 20, tiled) | Google Gemini (as reported by the owner) | UI prompt (summary): a long dark hide strip with a stitched edge band top and bottom | 2026-11-30 | Yes: from the 3584 x 1184 JPEG (`ui_bar.png`): the top and bottom bands (132 src px each: leather, stitches, groove) kept, the middle replaced by a levelled 290 px slice made to tile vertically (offset-and-blend), the whole strip cut to a horizontally periodic piece (1420 src px, ends cross-faded), scaled to 216 x 84 and wrapped so the 20 px side margins continue the centre (the bar has no side edges); graded cool, 92% opaque |
| `assets/ui/slot_frame.png` (64 x 64, margin 12, stretched), `panel_inset.png` (128 x 128, margin **14**, tiled), `chip.png`, `chip_primary.png` (96 x 48, margin 14, stretched) | Google Gemini (as reported by the owner) | UI prompt (summary): four leather UI pieces on a green screen, labelled A) item slot frame, B) inset box, C) button, D) primary button with a glowing hearth-orange stitched rim | 2026-11-30 | Yes: from the 2400 x 1792 JPEG (`ui_pieces.png`): green keyed to alpha with despill (alpha from green's excess over red and blue; green clamped to the larger of the two, again after every resample), each piece cut as one of the four largest connected shapes (the "A) B) C) D)" labels drop out). A: the whole frame scaled to 64 (rim ~7 px), graded cool and neutral. B: rebuilt like the panel (border 66 src px -> 14 px; periodic edges, levelled offset-and-blended centre), graded darker and cooler than the panels (a sunken box). C, D: 9-slice resampled (the round ends' 115 src px corners -> 14 px, the middles squeezed), leather graded cool; D keeps its saturated orange stitching and glow (its label stays bone-white in code) |
| `assets/ui/corner_bone.png`, `corner_bone_vein.png` (72 x 72, corner pieces) | Google Gemini (as reported by the owner) | UI prompt (summary): two carved bone and antler top-left L corners lashed with sinew on a green screen, the right one with thin glowing red veins | 2026-11-30 | Yes: from the 1376 x 768 PNG (`ui_corners.png`): green keyed with despill as above, each corner cut as a connected shape, both cut to one shared 558 x 601 box (so they swap in place), scaled to 67 x 72 and placed top-left in the 72 x 72 slot (drawn at 44 px) |
| `assets/ui/frost_edge.png` (**1920 x 1080**, margin **240**, centre not drawn) | Google Gemini (as reported by the owner) | UI prompt (summary): rime frost crystals creeping in from the edges of a 16:9 frame, cold blue-teal on black, the middle empty | 2026-11-30 | Yes: from the 2752 x 1536 JPEG (`ui_frost.png`): scaled to 1920 x 1080 (the slot is now full screen, so nothing stretches at the 1920 x 1080 canvas), luminance to alpha (at most 62%), recoloured from deep teal to pale rime by luminance, the lower half's alpha scaled by 0.93 (the bottom was heavier than the top), faded out over the margin's inner two thirds and fully transparent from 95% of the 240 px margin inward |

The owner's originals (five JPEGs named .png, in `~/Downloads/rimeblood-ai/`, copied out and never modified) stay out of the
repo. sha256: `_mask.png` `111735d7e708824a8f2d9adca0d7f59b522adfeccbb576dea6459ee79a3e2112`, `_cloth.png` (second
generation) `2f870e0d78d8e92f27cd7fe55953c299be7e1cb8ce571491f38b94a6d1dce24e`, `_icons_weapons.png`
`1387d86ebe7ce91416b7ccf4e00a28edac79e6aa644e38ca1488f86029e1f0ba`, `_icons_armour.png`
`ec0e4045cd68cc88dffc8b25c273b956d7547d52696b777867292870b6003b57`, `_banner.png`
`6878964c240f7bba91b3f0be50fdfd960b69b61b0d3c2460f5624682a6012c07`. Side-by-side of the two icon sets:
`~/.local/share/rimeblood-agents/evidence/m4a/ai_icons_side_by_side.png`.

The UI pass's originals (the owner's Gemini images, 2026-11-30, in `~/.local/share/rimeblood-agents/ui-overhaul/texture-originals/`,
never modified, not in the repo; four are JPEG data named .png). sha256: `ui_panel.png`
`ca86d81407215e601488c781bae98926ab6ac4da17d397a282017ac9556eac60`, `ui_pieces.png`
`6d8a85b9c36fd8afd59b9155a4ae1b518bd24d16dd2747ebb35bf3b56f366b00`, `ui_corners.png`
`c440ea925d5537d58583db1d98244861340cd9b5da7b8369d02fcdc68af96c57`, `ui_frost.png`
`5d11f8bc22483f78b978d7387b5cf7090b4f98c0942e705c34c8cdd602f9f557`, `ui_bar.png`
`ba1a9818b0c9ffc91b17c3e50adf496a7f79acedba00520cb98f6e9dc30f12ef`. Re-make the slots with
`python3 -I tools/art/process_ui_textures.py` (same inputs, same PNGs). `hearth_glow` and `doll_figure` stay code-drawn / live.

## The prompts (requested in M3; made by the owner in M4a)

On 2026-11-29 the M3 run asked OpenClaw's `image_generate` (OpenAI `gpt-image-2`, falling back to `gpt-image-1.5`,
through the Codex login) for the five images below. **Every attempt failed** with HTTP 400 ("Tool choice
'image_generation' not found in 'tools' parameter"); no other image provider was configured. Nothing was made, so
nothing is in the repo. The prompts, for whoever makes them:

1. **The mask's face texture**, 1024 x 1024, PNG: "Texture map, flat orthographic front view filling the whole square:
   a pale bone-white cracked porcelain face mask, smooth, neutral calm closed face with a sculpted nose and subtle
   closed lips, two almond eye holes painted near-black with a faint deep red depth (no glow). One dominant thin dark
   crack runs from the top of the brow down through the mask's left eye as seen by the viewer's right side,
   continuing down the cheek like a tear line, with one short branch near the top. Subtle porcelain sheen, fine grime
   in the crack. Even, soft front lighting with no cast shadows, no background (the mask fills the frame edge to
   edge), no frame, no text. Painterly dark-fantasy game texture."
2. **Coat and hood cloth**, 1024 x 1024, PNG: "Seamless tileable texture, flat top-down, even lighting, no shadows:
   worn dark waxed leather and heavy wool coat cloth, near-black with very subtle cold blue-grey highlights, fine
   stitching seams, small scuffs and frost-dried stains. Low contrast so it can be tinted in a game engine. No text,
   no frame, no objects."
3. **Icons: weapons and helm**, 1536 x 1024, transparent PNG: "Four separate game inventory item icons in one row,
   evenly spaced with wide empty gaps between them, each an isolated object on a fully transparent background, no
   frames, no text, painterly dark-fantasy style, warm browns, bone, rust and iron only, lit from the upper left with
   a small soft drop shadow. Left to right: (1) a slender curved surgeon's lancet-blade with a hooked tip and a small
   notch near the hilt, bone grip bound in dark cloth, standing diagonally pointing to the upper right; (2) a short
   broad skinning knife with a curved belly, iron bolster and wooden grip, diagonal pointing upper right; (3) a
   hatchet with a wooden haft and a bearded iron head, diagonal; (4) a thick hood of warm brown wool with a rolled
   collar, seen from the front, its face opening dark inside."
4. **Icons: armour**, 1536 x 1024, transparent PNG: the same opening sentence, then "Left to right: (1) a long quilted
   coat of undyed wool laid flat, front view, with a leather belt; (2) a single stitched hide mitten with a wool cuff;
   (3) a single tall fur-topped leather boot, side view; (4) a plain rope-and-leather belt with an iron buckle, coiled
   in an oval, seen at an angle."
5. **The test prop, a ward banner for the square**, 1024 x 1536, transparent PNG: "A single tall ragged cloth banner
   texture, flat front view, filling the frame top to bottom on a fully transparent background: weathered heavy
   bone-coloured canvas, frayed and torn hem at the bottom, frost and soot stains, painted with one large dark
   blood-red sigil of a vertical crack through an eye shape inside a circle (a village ward against the cold), the
   paint faded and cracked. Even soft lighting, no shadows, no pole, no text, painterly dark-fantasy game texture."
   (The prop itself would be a pipeline mesh: a pole and cross-bar with the banner as an alpha-cut plane.)
