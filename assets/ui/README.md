# UI texture slots

The menu's look (`docs/planning/UI_STYLE_SHEET.md`) is one Godot Theme built by `scripts/ui/ui_skin.gd` from the
texture slots below. Each slot is drawn in code as a placeholder until a file replaces it: save a PNG named
`<slot>.png` in this folder (same size, same 9-slice margin) and the game uses it with no code change. AI-made files
need a row in `assets/AI_ASSETS.md` and a CREDITS row (see `AGENTS.md`).

Templates at the right sizes (the current placeholders):
`godot --headless --audio-driver Dummy --path . -s res://tools/export_ui_slots.gd -- out=$HOME/.local/share/rimeblood-agents/ui-overhaul/slot-templates`

| Slot (file) | Size (px) | 9-slice margin (px, all four sides) | Centre | What it is |
|---|---|---|---|---|
| `panel_hide.png` | 256 × 256 | 28 | tiled | Every panel: worn dark hide (cool-leaning, low contrast), a stitched leather border in the margin. 92% opaque |
| `panel_inset.png` | 128 × 128 | 14 | tiled | Sunken boxes inside panels (the active tab, grids' backing) |
| `bar_hide.png` | 256 × 84 | 20 | tiled | The top bar and the hint bar |
| `slot_frame.png` | 64 × 64 | 12 | stretched | One item box (doll slots, grid cells): dark inset, thin rim, small bone ticks at the corners. Keep it neutral: the rarity border is drawn on top in code |
| `chip.png` | 96 × 48 | 14 | stretched | Buttons, chips (Live, level and gold, Compare) |
| `chip_primary.png` | 96 × 48 | 14 | stretched | The primary action (Stoke, confirm): a hearth-orange rim; its label stays bone-white |
| `corner_bone.png` | 72 × 72 | — (corner piece, never stretched) | — | The carved bone / antler corner, drawn as the **top-left** piece at 44 px; the game mirrors it for the other three corners |
| `corner_bone_vein.png` | 72 × 72 | — | — | The same corner with thin red veins: the one red accent a screen may have (top-left of one panel) |
| `frost_edge.png` | 1920 × 1080 | 240 | transparent (not drawn) | Rime frost creeping in from the screen's outer edge, cold blue-teal, drawn full screen **under** the panels (full-screen size, so nothing stretches at the 1920 × 1080 canvas) |
| `hearth_glow.png` | 256 × 256 | — | — | The soft warm glow behind the paper-doll figure (radial, no flames) |
| `ember_rune.png` | 64 × 96 | — | — | M4f: the ember rune over a person with a quest talk waiting, the map's quest marker and the Journal's tracked mark (not "!" or "?"; the Art Director designs it). Transparent, drawn on a billboard and on the map |
| `doll_figure.png` | any, about 640 × 900, transparent background | — | — | Optional: replaces the live render of the Leechwright behind the paper-doll slots (head at the top, centred) |

**Filled (2026-11-30):** every slot but `hearth_glow` and `doll_figure` is the owner's Gemini art, made by
`python3 -I tools/art/process_ui_textures.py` from the originals outside the repo (steps and sha256 in `assets/AI_ASSETS.md`).
Delete a PNG to get its code placeholder back.

Fonts: `font_header.ttf` (or `.otf`) replaces the system serif used for headers and tab names; it must be free for
commercial use, with its licence beside it and a CREDITS row.

## Cursors (M+KB pass, 2026-12-03)
`cursor_pointer.png`, `cursor_use.png`, `cursor_attack.png`, `cursor_hold.png`: square, neutral grey body, near-black
outline, transparent background. When present they replace the code-drawn looks in `scripts/ui/game_cursor.gd`, which
scales them (32 to 64 px) and tints the greys with the cursor colour option. Hotspot: the top-left tip, the centre for
attack. Brief and ChatGPT prompts: the project files' `prompts/cursor-designs.md`.
