# The hero's mask: sheet 13's beaked mask (2026-12-02)

The owner chose sheet 13's long beaked, round-eyed mechanical mask on 2026-12-01 (`docs/planning/ART_DIRECTION.md`).
This rebuilds the in-game mask to it, in the existing Blender route (`tools/art/build_hero.py`, numbers in
`tools/art/hero.json` "mask"): no Meshy, no AI images, no credits.

What it is: a domed plate with rivets along the brow; two big round lenses (dark glass with red depth, never glowing)
in brass rims; a long beak curving down, banded in brass; a filter can on each cheek; and the story bible's
breathing-coal (`docs/story/STORY_BIBLE.md`, "The mask") glowing through a slit vent on each upper side of the beak,
rising and falling with a slow breath (`systems/look/mask_coal.gdshader`). Material slots: `mask`, `mask_eye`,
`mask_trim`, `mask_coal`; the game dresses them in `Player.hero_override()`. Tuning: `hero_mask_glow` (the metal's
faint self-light, now tinted by its own colour), `hero_coal_glow`, `hero_coal_breath`.

![Close-up before and after](closeup.jpg)

![The game camera at night, before and after](game.jpg)

![The coal, half a breath apart](breath.jpg)

The game frames come from `tools/capture/capture_m3.tscn` (`shots=square,gear,face`) on a virtual display with
software rendering (for looking, not for numbers). The close-ups are Cycles renders of the exported
`assets/art/hero/leechwright.glb` (scratch script, not shipped). Sheet 13's hood, fur mantle, armour and lancet are not
rebuilt yet.
