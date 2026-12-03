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
- Holding the left button walks at the cursor (`Player._tick_hold`): the cursor's offset is taken from the camera's
  focus (never the hero: the camera trails him), a dead zone round the hero stops the walk, a near cursor still walks
  `Tuning.hold_lookahead` ahead, letting go stops him, and a quick click walks to the point. `Player.move_to` never
  sends a hero back along a zone edge's link he is already on. Numbers in `Tuning` (hold_*, click_tap_time); research
  and causes in `docs/planning/research/CLICK_MOVE_RESEARCH.md`; test `test_click_move`.
- Rewrite the input map after editing `tools/setup_input.gd`:
  ```
  godot --headless --audio-driver Dummy --path . -s res://tools/setup_input.gd
  ```
- Rebinding (Options > Controls): `Settings.REBINDABLE` lists the actions; a rebind replaces one side (keyboard and
  mouse, or pad) of an action on the InputMap, starting from project.godot's events, and swaps with any action that had
  the button. Saved in `user://settings.cfg` [controls] bindings as `key:`, `mouse:`, `joyb:`, `joya:` ids.
- Sort (owner 2026-12-03, Diablo IV's): `inv_sort`, R3 or O, or the Sort chip; it sorts the backpack, or the stash tab
  the cursor is on (`InventoryGrid.arrange`). The drop at the hero's feet left R3: on a pad it is a hold of X
  (`InventoryView.DROP_HOLD`; a tap of X is the quick move, on release; never worn gear: `hold_drop_target`), G twice on the keyboard.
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
  - `OptionsView` (the Options tab: pages Video / Audio / Interface / Gameplay / Controls built from `rows_for()`; LT / RT
    pages, left / right values, Y resets; window mode, size and screen are staged until Apply (X / Backspace or the chip), which asks once to keep a new mode or screen; leaving with staged values asks Apply, Discard or Keep editing). A new setting: a default in
    `Settings.DEFAULTS` (and its apply code), a row in `rows_for()`, strings `set_<page>_<key>` and `setd_...` in
    `strings/options_en.json`. Pictures: `tools/capture/capture_options.tscn` (any window size, e.g. 3440x1440).
  - `scripts/ui/world_map.gd` (corner and full map) and `scripts/ui/waypoint_menu.gd` (M4a).
  - `scripts/ui/talk_panel.gd` (M4f): people speak. A turns the page or chooses, d-pad picks, B closes; mouse click /
    hover. It locks the hero and gives the buttons back only once every button is let go (so its B never dodges); its
    voice slot plays `assets/voice/<line id>.ogg` when the file exists. `scripts/ui/quest_tracker.gd`: the tracked step
    under the corner map, fading after 10 s (the map button shows it again).
  - The Hearth-Pot's recipe book (M4f): two groups from `data/items/recipes.json`, each header a cursor stop that X, A or
    a click folds (saved in `CharacterState.ui_folds`); an unknown recipe's mix says "Stoke to find out".
  - `JournalView` (`scripts/ui/journal_view.gd`, M4f Q-5): the menu's Journal tab (`GameMenu.TAB_JOURNAL`, between
    Skills and Options; J, or Start then LB / RB). Pages Quests, Recipes, Lore (LT / RT or a click on a page's name); A
    on a running quest pins it (`QuestBook.track`, saved as `CharacterState.tracked`), A on "Done" unfolds the done
    quests. It shows only the steps reached, never the ones ahead.
  - The ember rune is `UiSkin`'s `ember_rune` slot (a code-drawn placeholder; a PNG named ember_rune in `assets/ui/` replaces it):
    over a person with a quest talk waiting, the map's quest marker, the Journal's tracked quest.
