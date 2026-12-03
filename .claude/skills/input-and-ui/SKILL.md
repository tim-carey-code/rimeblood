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
- The HUD shows bindings through `Bindings.label()` (`systems/bindings.gd`), so a rebind screen only has to edit the
  InputMap.
- Mouse and keyboard (M+KB pass, owner 2026-12-03): a hint bar entry with a mouse label (`"LMB"`, `"RMB"`, `"Wheel"`)
  shows only that click on keyboard and mouse (the key still works); entries with no mouse label show the key. Never
  put words like "Click X" in a keycap. Esc is both Back and Close, so the bar shows it once (`GameMenu.has_back()`).
  Short key names live in `Bindings.KEY_NAMES` (Esc, [, ], PgUp). Stoke / drink is F.
- The open menu hides the HUD, the corner map and all floating world text (`GameWorld.set_menu_open`; world Label3Ds go
  on `GameWorld.SIGN_LAYER`, which the camera drops while the menu is open). New floating text must use that layer.
- The game cursor (`scripts/ui/game_cursor.gd`) is drawn in code: ARROW (walk), POINTING_HAND (use: `hover_target`),
  CROSS (attack), DRAG (item in hand). Colour: `Tuning.cursor_color` + `GameCursor.apply()`. Sheet:
  `tools/capture/capture_cursor.tscn`.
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
