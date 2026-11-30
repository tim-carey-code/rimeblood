# AI-made assets

For the Steam AI disclosure. **AI art is allowed for any game asset (owner, 2026-11-30)**, widening the 2026-11-29
decision (plan question #28: textures, inventory icons and one test prop). Still not allowed without the owner's
approval: any paid or sign-up AI tool. Steam requires disclosing AI content players see, so every file is logged below.

Every AI-made file in the repo gets a row here (path, tool and model, prompt, date, edited afterwards or not) **and**
a row in [CREDITS.md](CREDITS.md) marked "AI-generated". Files go in assets/art/ai/.

| File | Tool and model | Prompt | Date | Edited afterwards |
|---|---|---|---|---|
| `assets/art/ai/mask_face.png` (512 x 512) | Google Gemini (Hydrogen max, as reported by the owner) | Prompt 1 below (the mask's face texture) | 2026-11-29 | Yes: the owner's 2048 x 2048 JPEG (named `_mask.png`) converted to PNG and resized to 512 x 512 (Lanczos). Laid on the mask by its pipeline UVMap; **switch `Tuning.hero_mask_ai`, off by default** (M3's plain porcelain read better at the game camera: see docs/M4A_RESULTS.md) |
| `assets/art/ai/cloth_wool.png` (256 x 256) | Google Gemini (Hydrogen max, as reported by the owner) | Prompt 2 below, **second generation**: the owner re-made the cloth image with a revised prompt (the revision's wording was not passed to the agent) | 2026-11-29 | Yes: from the owner's 2048 x 2048 JPEG (`_cloth.png`, replaced 10:15): a 512 x 512 crop of the wool half well away from the seam (x 1420, y 1120), a high-pass (minus a 24 px blur) to drop the light and shade that showed the repeat, made to tile by offset-and-blend (rolled half a tile, blended under a radial mask), resized to 256, greyscale, levelled to a mean of 0.86 with a small spread. Checked over a 3 x 3 repeat. Used as a low-contrast detail on the mantle (`Tuning.hero_cloth_ai`, on) |
| *(not in the repo)* cloth, leather swatch | Google Gemini (Hydrogen max, as reported by the owner) | Prompt 2, second generation (as above) | 2026-11-29 | **Made, not used:** a 512 x 512 crop of the leather half, treated the same way; its creases repeat visibly over a 3 x 3 tile, so it is left out (it would have gone on the coat and hood) |
| *(not in the repo)* cloth, first generation | Google Gemini (Hydrogen max, as reported by the owner) | Prompt 2 | 2026-11-29 | **Superseded, not used:** a checkerboard of separate leather and wool panels, not seamless cloth; replaced by the owner before it was processed |
| `assets/art/ai/icons/gutting_lancet.png`, `skinning_knife.png`, `hatchet.png`, `wool_hood.png` (48 x 96, 48 x 96, 48 x 144, 96 x 96) | Google Gemini (Hydrogen max, as reported by the owner) | Prompt 3 below (icons: weapons and helm) | 2026-11-29 | Yes: from the owner's 2752 x 1536 JPEG (`_icons_weapons.png`): the white background keyed to alpha (a flood fill from the edges at 9% fuzz), each object cut out as its connected region, the edge eroded 7 px and softened (no white fringe), the three blades turned 31 degrees to stand upright, each fitted to its inventory cell size with a 3 px margin. Mapped in the prompt's order. Switch `Tuning.ai_icons` (Options), **on by default** |
| `assets/art/ai/icons/quilted_coat.png`, `mittens.png`, `fur_boots.png`, `rope_belt.png` (96 x 144, 96 x 96, 96 x 96, 96 x 48) | Google Gemini (Hydrogen max, as reported by the owner) | Prompt 4 below (icons: armour) | 2026-11-29 | Yes: from `_icons_armour.png`, the same steps (no turn); the belt's enclosed white centre keyed too |
| `assets/art/ai/ward_banner.png` (512 x 977) | Google Gemini (Hydrogen max, as reported by the owner) | Prompt 5 below (the test prop: a ward banner) | 2026-11-29 | Yes: from the owner's 1536 x 2752 JPEG (`_banner.png`): the white background keyed to alpha from the edges, the white holes in the torn hem and the side margins keyed too, the edge eroded 2 px and softened, trimmed, resized to 512 wide. The cloth of the one AI test prop: `assets/art/props/ward_banner.glb` (a pole and cross-bar modelled by `tools/art/build_banner.py`, no AI), two of them in Saltwick Hold |

The owner's originals (five JPEGs named .png, in `~/Downloads/rimeblood-ai/`, copied out and never modified) stay out of the
repo. sha256: `_mask.png` `111735d7e708824a8f2d9adca0d7f59b522adfeccbb576dea6459ee79a3e2112`, `_cloth.png` (second
generation) `2f870e0d78d8e92f27cd7fe55953c299be7e1cb8ce571491f38b94a6d1dce24e`, `_icons_weapons.png`
`1387d86ebe7ce91416b7ccf4e00a28edac79e6aa644e38ca1488f86029e1f0ba`, `_icons_armour.png`
`ec0e4045cd68cc88dffc8b25c273b956d7547d52696b777867292870b6003b57`, `_banner.png`
`6878964c240f7bba91b3f0be50fdfd960b69b61b0d3c2460f5624682a6012c07`. Side-by-side of the two icon sets:
`~/.local/share/openclaw/rimeblood/m4a/ai_icons_side_by_side.png`.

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
