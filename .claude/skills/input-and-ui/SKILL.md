---
name: input-and-ui
description: Rimeblood's input and menus - the Diablo IV pad and mouse layout, the input map tool, binding labels, and the UI overhaul's frame and screens (inventory, paper doll, item card, compare, character sheet, skill trees, map, waypoints) and their theme. Load before touching input actions or any screen.
---

# Input and UI

The core rules (both pad and mouse, `tools/setup_input.gd`, menus own the buttons) are in `AGENTS.md`; this is the
detail.

## Input
- The layout is Diablo IV's (owner, 2026-11-28): click-to-move, no WASD. R3 / middle mouse is target lock; B dodges in
  play and cancels in menus; Start pauses.
- Rewrite the input map after editing `tools/setup_input.gd`:
  ```
  godot --headless --audio-driver Dummy --path . -s res://tools/setup_input.gd
  ```
- Sort (owner 2026-12-03, Diablo IV's): `inv_sort`, R3 or O, or the Sort chip; it sorts the backpack, or the stash tab
  the cursor is on (`InventoryGrid.arrange`). The drop at the hero's feet left R3: on a pad it is a hold of X
  (`InventoryView.DROP_HOLD`; a tap of X is the quick move, on release; never worn gear: `hold_drop_target`), G twice on the keyboard.
- The HUD shows bindings through `Bindings.label()` (`systems/bindings.gd`), so a rebind screen only has to edit the
  InputMap.
- To test pad input, send real joypad events on the tests' private device (the `test-and-bench` skill, "Test rules").

## UI
- The spec is `docs/planning/UI_OVERHAUL_SPEC.md` (style: `docs/planning/UI_STYLE_SHEET.md`); its checks are
  `tools/tests/test_ui_frame.tscn` and `tools/tests/test_ui_check.tscn`.
- `scripts/ui/`: `GameHud`, `GameMenu`, `InventoryView`, `ItemIcons`, and the overhaul's parts:
  - `UiSkin`: one Theme, with texture slots in `assets/ui/` (see `assets/ui/README.md`).
  - `MenuTopBar`, `HintBar`, `CursorView` (a cursor-driven page).
  - `DollFigure` (the Leechwright rendered behind the paper doll), `ItemCard` (the detail card), `ItemMarks` (rarity
    patterns and letters, socket pips), `CompareTable` (the compare view's rows and totals).
  - `CharacterView` (S8) and `SkillsView` (S9; its layout `data/skills/leechwright_tree.json`).
  - `scripts/ui/world_map.gd` (corner and full map) and `scripts/ui/waypoint_menu.gd` (M4a).
