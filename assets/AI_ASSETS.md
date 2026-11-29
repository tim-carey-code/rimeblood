# AI-made assets

For the Steam AI disclosure. **Allowed since 2026-11-29 (owner, plan question #28, for M3) for three things only:**
textures (including the mask's face texture and material textures), inventory icons, and one test prop. Not allowed:
AI-made characters, rigs or animation; any AI 3D tool that needs a sign-up or payment.

Every AI-made file in the repo gets a row here (path, tool and model, prompt, date, edited afterwards or not) **and**
a row in [CREDITS.md](CREDITS.md) marked "AI-generated". Files go in assets/art/ai/.

| File | Tool and model | Prompt | Date | Edited afterwards |
|---|---|---|---|---|
| *(none yet)* | | | | |

## Requested in M3, not made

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
