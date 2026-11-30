# Rimeblood UI style sheet

Status: **LOCKED by owner 2026-11-30.** Target image: `concepts/ui_LOCKED_combined.jpg`. Hex, px and font picks are still build-time proposals (see Open items).
Layout authority: `UI_OVERHAUL_SPEC.md` (unchanged). This sheet governs only the look.
Palette authority: `docs/planning/ART_DIRECTION.md` (three-tone rule; rarity colour is the only saturated UI hue).

## Source concepts (`concepts/`)

| File | Direction | What we keep |
|---|---|---|
| `ui_B_bone_hide.jpg` | Bone and hide | **Frames, panel material, frost vignette** |
| `ui_A_forge_iron.jpg` | Forge-iron | **Character figure in the paper doll**; dashed ember outline on the selected slot |
| `ui_C_hearth_lit.jpg` | Hearth-lit | **Warm glow behind the doll** (no literal fire) |

Rejected: A's flat panels, C's campfire object in the doll, B's floating-item doll (duplicate boots, stacked rings).
Image text in all three is garbled model output; ignore it. Real text is set in Godot.

## Locked decisions

1. **Frames:** stitched dark leather/hide borders; corners capped with carved bone and small antler pieces; sinew lashings at joins. Built as 9-slice textures so they stretch to any panel size. Bone corners are corner-only pieces, never stretched.
2. **Panels:** worn dark hide with subtle grain, low contrast so text stays readable. Cool-leaning dark, not brown-black.
3. **Screen vignette:** rime frost creeping in from the outer screen edge in cold blue-teal; bone-and-antler outer frame. Frost stays in the outer margin and never overlaps text or slots.
4. **Paper doll:** the Leechwright stands in the centre of the Equipped panel (masked, hooded, per `12-leechwright-masked.png`), with gear slots arranged around the figure. One slot per item type; no duplicates.
5. **Hearth glow:** a soft warm radial glow behind the doll figure only. No flames, no fire object, and no glow spill onto the backpack.
6. **Selection/focus:** hearth-orange rim (`#e8913f`, per spec §3) with a dashed or ember-flecked outline (from A). Primary action (Stoke, confirm) uses `#c8662a`. Orange stays a frame/glow treatment; it is never used for text, so it can't be confused with orange rarity names.
7. **Red accent:** the red vein motif (ART_DIRECTION: "UI ornament") may appear as thin veins in bone corners or the Hearth-Pot panel. One small accent per screen at most.
8. **Rarity:** item names and slot frames use the Diablo II convention (white, blue, yellow, gold, orange). Rarity is the only saturated colour in the UI.
9. **Sockets:** small bone rings; filled sockets hold a glowing coal.
10. **Type:** a hand-cut, slightly rough serif for headers and tab names; a clean, highly readable body font for stats and numbers. Candidate fonts to be chosen in the build (must be free for commercial use).

## Paper doll slots (owner, 2026-11-30): classic D2 / PoE arrangement

The locked image's doll slots are wrong. Slots are framed item boxes sized by item shape and placed where the item is worn, in the classic Diablo II / Path of Exile arrangement (keep the shipped `DOLL` ids and grid shapes in `scripts/ui/inventory_view.gd`, which already follow it):

| Slot | Shape (cells) | Position |
|---|---|---|
| Helm | 2×2 | top centre, over the head |
| Amulet | 1×1 | right of the helm, at the neck |
| Body armour | 2×3 | centre, over the chest |
| Main hand | 2×4 | left of the body (tall weapon box) |
| Off hand | 2×4 | right of the body |
| Ring (left) | 1×1 | left of the belt |
| Belt | 2×1 | under the body, at the waist |
| Ring (right) | 1×1 | right of the belt |
| Gloves | 2×2 | bottom left |
| Boots | 2×2 | bottom right |

The masked Leechwright stands **behind** the slots, dimmed, so each slot lines up with its body part. The figure is backdrop, never a slot and never covering one. Empty slots show a faint outline icon of the item type (helm, ring...). Every slot uses the same bone-cornered frame, and its border carries the equipped item's rarity colour.

## Locked target: what to copy and what to correct

`concepts/ui_LOCKED_combined.jpg` is the look target. Copy: hide panels, bone/antler corners, frost outer margin, red veins in the top-left bone corner, the masked figure with warm glow behind it, dashed ember outline on the selected item.

Correct in the build (the image breaks the spec or this sheet here):
- **Doll slots:** wrong in the image (figure covers the helm, one ring, odd boxes). Use the D2/PoE slot table above.
- **Orange text:** "Stoke", "COMPARE ON" and the "INSET" header are orange text. Use bone-white text on an orange-rimmed button/chip instead; orange text is reserved for orange-rarity item names.
- **Centre panels** are flatter than the side panels; use the same hide texture everywhere.
- Garbled words: ignore; all text comes from the game.

## Open items

- Exact frame thickness vs. usable space (B's bone frames are heavy; may need slimming at 1080p).
- Font picks and licences.
- Whether the frost vignette is static art or a light shader.
- Final hex values for hide, bone and frost.

## Next step

Build as one Godot Theme plus 9-slice frame textures on top of the overhaul layout.

## Combined concept prompt

Attach: `mockups/02_inventory_compare.png` (layout), `concepts/ui_B_bone_hide.jpg` (frames), `concepts/ui_A_forge_iron.jpg` (doll), `concepts/ui_C_hearth_lit.jpg` (glow).

> Polished, final-quality video game UI screenshot for "Rimeblood", a dark fantasy action RPG (quality bar: Path of Exile 2, Diablo IV, Grim Dawn). Keep EXACTLY the layout of the first attached wireframe: top tab bar (Inventory, Character, Skills, Options, with LB/RB glyphs), a left Hearth-Pot crafting panel with a Stoke button, the Equipped panel in the centre with the backpack grid below it, a right-hand COMPARE panel (Equipped card beside Selected card above a stat table with ▲ ▼ = markers), a bottom stat strip (Life, Warmth, Defence, Fire, Cold, Blood, Rot) and a gamepad button-hint bar along the bottom.
>
> Combine the other three attached concepts:
> - FRAMES AND MATERIALS from the second image: stitched dark leather and hide frames, carved bone and antler corner caps, sinew lashings, worn dark hide panels, rime frost creeping in from the outer screen edge in cold blue-teal.
> - EQUIPPED PANEL from the third image: a hooded figure wearing a smooth bone-white porcelain mask stands in the centre, with each gear slot (helm, amulet, chest, main hand, off hand, gloves, belt, two rings, boots) arranged around the figure. One of each, no duplicates.
> - LIGHTING from the fourth image: a soft warm firelight glow behind the figure only, as if from an unseen hearth. No flames or fire object, and the glow does not spill onto the backpack.
>
> Selected slot: hearth-orange rim with a dashed, ember-flecked outline. Cold blue-teal about 80% of the frame, warm orange only for the selection, the Stoke button and the glow behind the figure, one small blood-red accent (thin red veins in one bone corner). Item names in rarity colours (white, blue, yellow, gold, orange); no other saturated colour. Hand-cut rough serif headers, clean readable body font. Small bone-ring sockets, filled ones holding a glowing coal. 16:9 widescreen, legible text, no watermark.
