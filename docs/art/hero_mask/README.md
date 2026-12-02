# The hero's mask: sheet 13's beaked mask (2026-12-02)

The owner chose sheet 13's long beaked, round-eyed mechanical mask on 2026-12-01 (`docs/planning/ART_DIRECTION.md`).
A first procedural Blender version was rejected by the owner; the mask is now the owner's Meshy model: he made a
source image of the mask alone with ChatGPT (sheet 13 attached as the reference), approved it, and ran Meshy
image-to-3D on his plan. `tools/art/build_hero.py` (numbers in `tools/art/hero.json` "mask") cuts it from 1.3 million
to 6,000 triangles, lifts the beak 15 degrees, scales it to 0.175 m wide and sets it in the hood's opening on the head
bone, with its base colour (512 px) on the `mask` slot. The story bible's breathing-coal (`docs/story/STORY_BIBLE.md`,
"The mask") is two small slits laid on the upper sides of the beak (`mask_coal`), their glow rising and falling with a
slow breath (`systems/look/mask_coal.gdshader`). The game dresses both in `Player.hero_override()`. Tuning:
`hero_mask_glow` (a faint self-light that follows the texture), `hero_coal_glow`, `hero_coal_breath`. Logged in
`assets/AI_ASSETS.md` and `assets/CREDITS.md`.

![Close-up before and after](closeup.jpg)

![The game camera at night, before and after](game.jpg)

![The coal, half a breath apart](breath.jpg)

The game frames come from `tools/capture/capture_m3.tscn` (`shots=square,gear,face`) on a virtual display with
software rendering (for looking, not for numbers). The close-ups are Cycles renders of the exported
`assets/art/hero/leechwright.glb` (scratch script, not shipped). Sheet 13's hood, fur mantle, armour and lancet are not
rebuilt yet.
