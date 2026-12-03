# Rimeblood: Inventory, Character and Skills layout overhaul

**Status: APPROVED by Tim 2026-11-30 (all recommendations, D1–D12). Look: `UI_STYLE_SHEET.md`.** Previously: DRAFT. Every layout, binding and number below is
**PROPOSED** unless it is marked *Shipped* (in the code at `main a54f946`) or *Plan* (quoted from
`docs/GAME_PLAN.md`). Mockups are in `mockups/`; the phone preview is `mockups/overview_contact_sheet.png`.

Files: `UI_OVERHAUL_SPEC.md` (this), `mockups/01_inventory`, `02_inventory_compare`, `03_character`, `04_skills`,
`05_shop`, `06_stash`, `07_hearth_pot` (each `.svg` + `.png`, 1920 × 1080), `mockups/overview_contact_sheet.png`,
and `tools/make_mockups.py` (regenerates the SVGs; `rsvg-convert` makes the PNGs).

Sources: `docs/GAME_PLAN.md` §3, §4.1, §5, §6, §8, §11 (M5), §14; `docs/planning/ART_DIRECTION.md` (AD);
`docs/INVENTORY_UX.md`; `POST_M5_ROADMAP.md` M16; `scripts/ui/inventory_view.gd`, `scripts/ui/game_menu.gd`,
`tools/setup_input.gd`, `systems/bindings.gd`, `strings/*.json`; the M4a screenshots `m4a_11_inventory_icons.png`
and `m4a_6_stash_material_tab.png`.

---

## 1. Goals and non-goals

### Goals (PROPOSED)
1. **One controller-first flow.** Inventory, Character and Skills share one frame: the same top bar, the same hint
   bar, the same cursor look, the same back behaviour and the same meaning for each button family.
2. **Readable first.** Body text is at least 18 px at 1080p (24 px at 1440p). Stats are grouped by what the player
   decides with them. Ornament is limited to iron borders and the hearth-orange cursor.
3. **Clear button hints, always from the live bindings.** Every hint is drawn from `Bindings.label()`, so a remap
   changes the hints with no other work (*Shipped*: `Bindings` already reads the InputMap).
4. **Keep the three usability fixes that just shipped** (`INVENTORY_UX.md`): gear comparison, socket pips that
   differ without colour, and LT backpack / RT vendor with a remembered cursor on each side.
5. **Make comparison a toggle** (owner request), and make the compare view good to read.
6. **Leave marked room for M5** (§11): Ice Cores, Tier II and its resistance penalty on the sheet, the Bore and
   its depth, the Rekindling Mark respec, and the Whiteout rotation.
7. **Accessibility basics:** remappable hints, a rarity cue that does not depend on colour, text size, and the same
   reach for pad and mouse.

### Non-goals
- **No new systems.** The plan lists no new item types, currencies or recipes; M5 placeholders cover only §11's scope.
- **No spending hints and no "upgrade" arrows on tiles.** *Plan* §3: the skill screen shows "an unspent-points badge
  and nothing else"; the character sheet has "no spending hints". The roadmap's M16 also says not to push skill
  choices. Comparison shows facts only when the player asks for them.
- **No change to the in-play controls**, the camera or the HUD bar. (§12 below lists where §3's table no longer
  matches the code; fixing that is the owner's call.)
- **No final art.** These are wireframes in the AD palette. The themed UI frame belongs to M7–M8 (roadmap).
- **No DPS prediction in the compare view.** *Shipped* `comparison_deltas()` is deliberately item-local; this spec
  keeps that (see D3).
- Options, the full map and the loot-filter editor are covered **only** where they share this frame (§10).

---

## 2. Screen map and navigation model

```
                 ┌──────────── Start (pad) / Esc / I / C / K (keyboard) ────────────┐
                 ▼                                                                   │
   LB ◀──  [ Inventory ]  ⇄  [ Character ]  ⇄  [ Skills ]  ⇄  [ Options ]  ──▶ RB      │ (wraps)
              │
              ├── Side panel (column A), chosen by context; LT / RT inside the Inventory tab:
              │     field:  Hearth-Pot                                     (Shipped: "pot" is always there)
              │     stash:  Personal ▸ Materials ▸ Shared I ▸ II ▸ III ▸ Hearth-Pot  (Shipped order)
              │     shop:   Brannoc's stock  (LT = backpack, RT = stock; Y = Hearth-Pot)  (Shipped)
              │     M5:     the Bore (opened at the rig in Saltwick; same column)  (PROPOSED)
              └── Overlays that reuse the frame: compare (L3), confirm dialogs, the slot chooser
   View (pad) / Tab: the full map; it never opens over the menu (Shipped, M4a fix 1).
```

### 2.1 Rules (PROPOSED unless marked)
| Rule | Behaviour |
|---|---|
| **Tabs** | LB / RB step through Inventory, Character, Skills and Options and wrap (*Shipped*). The top bar shows the LB and RB glyphs at its two ends and a badge on Character and Skills while points are unspent. |
| **Triggers = jump between zones** | In each tab, LT and RT move between that tab's large zones. Inventory: cycle the side panel (*Shipped*); in a shop, LT goes to the backpack and RT to the stock (*Shipped*). Skills: LT / RT go to the previous / next tree (PROPOSED). Character: LT / RT go between the Attributes and Offence columns (PROPOSED). One meaning everywhere: **triggers move you between big areas; the d-pad moves inside one.** |
| **Cursor** | D-pad or left stick, with repeat (*Shipped*: 0.32 s delay, then every 0.1 s). It moves cell by cell inside a grid and jumps to the nearest node at an edge (*Shipped* `move()`). |
| **Focus memory** | Every zone remembers its last cell: doll, backpack, each side panel id (`pot`, `stash`, `materials`, `shared_1..3`, `shop`, `bore`), each skill tree, the character columns. Restored on tab switch and when the menu reopens in the same session. The shop's pair (*Shipped* `_shop_pack` / `_shop_stock`) becomes one case of this rule. Not saved to disk. |
| **Back (B / Esc)** | One step at a time, innermost first: 1) put the held item back (*Shipped*); 2) close a dialog, the chooser or the slot-assign prompt (*Shipped* for the chooser); 3) cancel an armed R3 drop; 4) close the menu (*Shipped*). **B never turns compare off**: compare is a mode, not a layer. |
| **Close** | Start closes from any depth, after putting the held item back (*Shipped*: `close()` calls `cancel()`). I / C / K close their own tab if it is showing (*Shipped*, "Diablo IV's toggle"). |
| **Pause** | **Every tab pauses the game, the Inventory included** (owner 2026-11-30, single-player; this replaces the shipped rule that the Inventory kept the game running). Shops and the stash open in the same frame, so they pause too. |
| **Mouse** | Hover moves the cursor, left click = A, right click = X (*Shipped*). Tabs, side-panel tabs, the compare chip, the Stoke button and every + button are clickable. The mouse wheel scrolls the detail card. |

---

## 3. The shared frame (all screens)

Reference canvas: **1920 × 1080**. At 2560 × 1440 the whole frame scales uniformly by 4/3, so the layout is the
same and only sharper. (PROPOSED: today's `GameMenu` panel is a fixed 1680 × 900 at the centre.)

| Zone | Box (x, y, w, h) | Contents |
|---|---|---|
| **Top bar** | 0, 0, 1920, 84 | `LB` glyph · tabs (Inventory / Character / Skills / Options) · `RB` glyph. Right: level, gold, **world tier chip** (M5), **Whiteout chip** (M5). Unspent-point badges on Character and Skills. |
| **Body** | 32, 100, 1856, 880 | Each screen's zones (below). |
| **Hint bar** | 0, 1000, 1920, 80 | Left: the actions for what's under the cursor (contextual, at most 6). Right: the global ones (`L3` Compare when it applies, `B` Back, `Start` Close). Messages ("No room", "Sold for 41 gold") appear in a strip above the hint bar for 2.5 s (*Shipped* timing). |

**Palette (AD's three-tone rule, applied to UI chrome; hex values Inferred):**
- **Cold blue-teal** for panels and borders: background `#0b1116`, panel `#111a20`, inset `#0d151a`, iron border
  `#33434d`, dim text `#8796a0`, cold accent `#7fb4d0` (Frozen, Ice Cores, the Whiteout).
- **Hearth orange** only for focus and the primary action: cursor `#e8913f`, Stoke button and confirm `#c8662a`.
- **One red** (`#b3262e`) for penalties (the Tier II resistance penalty). Unspent points show as the **notice dot**, a
  small ember that pulses softly (owner, 2026-12-02: the red number badge read like a social-media notification); its
  look is `UiSkin.notice`.
- **Text:** bone `#e8e0cf` (body), `#f3ead8` (headings).
- **Rarity colours are the only other saturated hues** (AD): Worn `#5d5d5d`, Plain and Fine `#e8e8e8`, Socketed
  `#9a9a9a`, Magic `#7088ff`, Rare `#f0d34a`, Set `#4fc35a`, Unique `#c9a24b`, Forging `#e8a39a`. Each also has a
  shape cue (§9).

**Button glyphs:** round face-button glyphs (A, B, X, Y), pill shoulder glyphs (LB, RB, LT, RT), round stick glyphs
(L3, R3, LS, RS), keycaps on keyboard. A PlayStation set swaps the labels (✕ ○ □ △, L1 R1 L2 R2) per §3's brackets;
the roadmap's M16 lists both sets.

---

## 4. Full button map per screen

**Live bindings today** (`tools/setup_input.gd`): in play, A basic slot, X / Y / RB / LT / RT slots 1–5 (six slots,
owner decision 2026-11-28, M1b results), B dodge, LB drink, R3 lock, Start menu, View map. In menus: A select,
X quick, Y use, B back, R3 drop (twice), LB / RB tabs, LT / RT side panel, d-pad and left stick move.
**Free in menus today: L3, the right stick's axes, View** (M4a results confirm the rest are taken; View is the map,
which never opens over a screen).

### 4.1 Inventory (default side panel: Hearth-Pot)
| Pad | Keyboard / mouse | Action | Status |
|---|---|---|---|
| D-pad / LS | Arrows / hover | Move cursor | Shipped |
| A | Enter / LMB | Pick up, place, swap, equip, socket | Shipped |
| X | Backspace / RMB | Quick move: equip, unequip, to pot; drink; with an item held, drop it | Shipped |
| Y | Delete | Drink the potion under the cursor, else Stoke | Shipped |
| B | Esc | Back (§2.1) | Shipped |
| R3 ×2 | G ×2 | Drop at your feet (asks first) | Shipped |
| **L3** | **Shift** (tap) or click the Compare chip | **Compare on / off** | **PROPOSED (new)** |
| **RS ← / →** | **Click the ring tab** | **In compare, with a ring: choose Left / Right ring** | **PROPOSED (new)** |
| **RS ↑ / ↓** | **Wheel** | **Scroll the detail card** (needed at 150% text) | **PROPOSED (new)** |
| LT / RT | Click a panel tab | Previous / next side panel | Shipped |
| LB / RB | Click a tab | Tabs | Shipped |
| Start | Esc / I | Close | Shipped |

### 4.2 Inventory in a shop (Brannoc; the mill trader)
As 4.1, except: **LT = jump to the backpack, RT = jump to the stock, each restoring its last cell** (*Shipped*);
A on stock = buy, A with an item held over stock = sell, X on backpack = quick sell, X on stock = quick buy
(*Shipped*); **Y = open the Hearth-Pot side panel** (*Shipped*: "Y pot / drink / stoke"), and LT / RT then return to
the shop pair. R3 never drops shop stock (*Shipped*). L3 compares stock with equipped gear (PROPOSED; the shipped
comparison already covers stock).

### 4.3 Stash (personal, Materials, Shared I–III, Hearth-Pot)
As 4.1. LT / RT cycle the six panels in the *Shipped* order (`INVENTORY_UX.md`: "don't silently repurpose the existing
panel-cycle behavior in the stash"). X moves between the backpack and the open tab (*Shipped*). On Materials, A puts in
or takes out one (Tinder: up to 20) and X takes one to the backpack (*Shipped*).

### 4.4 Hearth-Pot
As 4.1. **Y = Stoke** from anywhere on this panel (*Shipped*), and the Stoke button is also a cursor node (*Shipped*).
**PROPOSED:** the recipe list is read-only (not a cursor stop), so the cursor never leaves the grid by accident.

### 4.5 Character
| Pad | Keyboard / mouse | Action | Status |
|---|---|---|---|
| D-pad / LS | Arrows / hover | Move between attribute rows and the Respec button | Shipped (focus buttons); layout PROPOSED |
| A | Enter / LMB on + | +1 to the focused attribute. **Holding A repeats** after 0.4 s | +1 Shipped; repeat PROPOSED |
| X | — / hover | Open the "why" line for the focused stat (for example, "Defence 30 stops 7% of a level-10 blow"), shown in the stat's own row | PROPOSED |
| LT / RT | — | Jump between the Attributes column and the Offence column (skill damage rows scroll with the d-pad) | PROPOSED |
| RS ↑ / ↓ | Wheel | Scroll Offence when it is long (30 skills later) | PROPOSED |
| B / Start / LB / RB | Esc / C | Back, close, tabs | Shipped |

**Points are placed at once** (*Shipped*) and there's no undo; respec is the undo (*Plan* §4.1). Hold-to-repeat
makes a stray hold costlier, so the repeat starts only after 0.4 s and stops at each 5-point step until A is pressed
again (PROPOSED). D9 asks whether to add a pending-points confirm instead.

### 4.6 Skills
| Pad | Keyboard / mouse | Action | Status |
|---|---|---|---|
| D-pad / LS | Arrows / hover | Move between skill nodes, inside and across trees; up from the top row goes to the slot bar | PROPOSED |
| A | LMB | Place one point (refused at the rank cap or before the gate) | Shipped |
| X | RMB | **Put this skill on a slot:** the prompt says "Press the button for its slot: A X Y RB LT RT", then B cancels. The list chooser stays for mouse and as a fallback | PROPOSED (D8) |
| A on the slot bar | LMB on a slot | Open the chooser list for that slot | Shipped |
| LT / RT | Click a tree header | Previous / next tree, restoring that tree's last node | PROPOSED |
| RS ↑ / ↓ | Wheel | Scroll the detail panel | PROPOSED |
| B / Start / LB / RB | Esc / K | Back, close, tabs | Shipped |

Slot changes stay refused in combat (*Shipped*, `msg_in_combat`).

### 4.7 Conflict check
| Proposed binding | §3 (plan) use | Live code use | In menus | Verdict |
|---|---|---|---|---|
| **L3 compare** | Not used | Not bound anywhere | Free | **No conflict.** Risk: a press while pushing the left stick to move the cursor. Mitigation: the d-pad stays the main cursor control; L3 reacts on press, not on stick deflection; acceptance check C3 tests it. |
| RS ← / → ring choice, ↑ / ↓ scroll | Right stick aims in play | Aims in play | Free | **No conflict**; menus own the buttons while open (*Shipped*: `input_locked`). |
| X in Skills = assign slot | X is skill 1 in play | Same | X = quick move in Inventory | **No conflict**; same family ("the second action on this thing"). |
| LT / RT in Skills and Character = jump zone | LT is dodge in §3; skill 4 in code | Skill 4 / 5 in play | Side panel in Inventory | **No conflict**; same meaning as in Inventory. |
| Shift (keyboard) compare | — | `stand_still` in play | Free in menus | **No conflict.** |

**Found while checking: §3's table no longer matches the code.** §3 says LT = dodge, X / Y / B / RB / RT = skills 1–5,
"Hold LB + …" = skills 6–10 and the d-pad = belt slots 1–4. The code has B = dodge, LB = drink, six slots with LT / RT
as slots 4 / 5 (owner decision 2026-11-28), and no d-pad belt binding. This spec follows the **code**; see D11.

---

## 5. Screen layouts (zones)

All boxes are at 1920 × 1080. Mockups: `mockups/01`–`07`.

### 5.1 Inventory — `01_inventory.svg`
| Zone | Box | Contents |
|---|---|---|
| **A · Side panel** | 32, 100, 600, 720 | Panel tabs with LT / RT glyphs at the ends; the panel itself (Hearth-Pot by default) |
| **B · Paper doll** | 656, 100, 640, 460 | The 10 slots in today's arrangement (*Shipped* `DOLL`), at 64 px cells instead of 48. Empty slots show the slot name and a faint silhouette |
| **B · Backpack** | 656, 584, 640, 256 + header | 10 × 4 at **64 px** (today 48 px). Header: "Backpack", gold, free cells |
| **C · Detail card** | 1320, 100, 568, 720 | The focused (or held) item: name, quality word, base, sockets, stats, requirements, price in a shop. Footer: "L3 Compare" chip when the item is equippable |
| **D · Status strip** | 656–1888, 860, 1232, 110 | Life, Warmth, Defence, resistances, the current loot filter (*Shipped*, today in column C's lower part) |

### 5.2 Inventory, compare on — `02_inventory_compare.svg`
Column C becomes the **compare view** (§6). A and B don't move; the compared doll slot gets a hearth-orange
outline so the eye can find it.

### 5.3 Character — `03_character.svg`
| Zone | Box | Contents |
|---|---|---|
| **Header** | 32, 100, 1856, 90 | Class, level, XP bar with numbers, **world tier chip**, unspent stat points |
| **1 · Survival** (left) | 32, 210, 600, 620 | Life, Warmth (with its regen), Defence with "stops N% of a level-L blow" (*Shipped* text), block; **the four resistances as bars with the 75% cap tick**, each showing "gear % − tier penalty = shown %" (M5) |
| **2 · Offence** (centre) | 656, 210, 640, 620 | One row per learned skill, **slotted skills first** in slot order with their button glyph, then the rest: damage per hit or per second, cost, the gear multiplier (*Shipped* `_refresh()` lines). Then cast speed, run speed, life on hit, magic find |
| **3 · Attributes** (right) | 1320, 210, 568, 460 | Strength, Agility, Vitality, Spirit; base + gear bonus (*Shipped* "(+N)"), the + button and the one-line effect from §4.1 ("+3 Life per point") |
| **4 · Respec** (right, low) | 1320, 690, 568, 140 | M5 placeholder: free respecs left (Tova until 15; one per world tier), Rekindling Marks held, the Respec button (§8) |

### 5.4 Skills — `04_skills.svg`
| Zone | Box | Contents |
|---|---|---|
| **Slot bar** | 32, 100, 1856, 96 | The six slots with their pad glyph and key (*Shipped* `_slot_label`): Basic (A / LMB), Core (X / RMB), Slot 1–4 (Y, RB, LT, RT / 1–4) |
| **Trees** | 32, 212, 1300, 760 | Three columns, Vein · Clot · Thrall Choir, 420 wide. **Six tier rows at gates 1, 6, 12, 18, 24, 30** (*Plan* §5), up to two nodes per row, prerequisite arrows between rows |
| **Detail** | 1356, 212, 532, 760 | Name, rank "3 / 20", what it does, current and next rank values, cost, synergies with their current bonus, prerequisites and gate |
| **Header chips** | top bar | Unspent skill points (notice dot), Respec chip (M5) |

### 5.5 Shop — `05_shop.svg`
Column A shows the stock (10 × 8, *Shipped* `STOCK_SIZE`) at 56 px = 560 × 448. Above it: "RT Brannoc the smith";
above the backpack: "LT Backpack" (the shipped `inv_shop_triggers` hint, moved next to its zone). Both cursors are
drawn: the active one in hearth orange, the remembered one as a dim outline, so the player can see where RT or LT will
land. The detail card shows Buy price or Sells-for price (*Shipped*) and the player's gold.

**Buyback (owner 2026-11-30).** Every vendor's panel has a **Buyback** tab beside his stock (tabs: "RT Stock ·
Buyback · Y Hearth-Pot"). It lists the last 12 items sold to any vendor, newest first, each for the gold you got for it;
A (or X, or a click) buys one back, the very item. **Focus model: the buyback is the vendor's second panel on RT.** LT
always goes to the backpack; RT goes to the vendor panel last used (stock or buyback), and RT again on a vendor panel
switches to the other one, each with its remembered cell. Chosen over a d-pad switch on the tab header because the
triggers already mean "move between big areas" (§2.1), the header is not a cursor stop anywhere else, and the shop pair
stays LT = mine, RT = his. The dim outline shows the cell RT would land on. Session only: a quit and reload clears it.

### 5.6 Stash — `06_stash.svg`
Column A: six panel tabs (Personal, Materials, Shared I, II, III, Hearth-Pot) with LT / RT at the ends; the 10 × 10
tab at 56 px = 560 × 560. Materials: 8 × 3 slots (*Shipped*), each with its icon, its count and a name under it on
focus; empty slots are dimmed (*Shipped*). The mockup shows the personal tab, with a Materials preview in the detail
column.

### 5.7 Hearth-Pot — `07_hearth_pot.svg`
Column A: the 3 × 4 pot grid (*Shipped* `POT`) at 64 px, the **Stoke** button (Y), and the recipe list: the 5
recipes, then each known Forging with its Cinder order (*Shipped*). **PROPOSED:** the recipe the current contents
match is lit, and a "Stoke gives:" line names the result for **deterministic** recipes only (Kindle Up, Brighten,
Pierce adds 1 socket). Thaw and Recast say "a random roll". M5's Rekindling Mark appears as a sixth recipe row
(*Plan* §4.1: 3 Heart-Ash; M5).

---

## 6. The compare toggle (owner request)

### 6.1 Behaviour (PROPOSED)
- **L3 turns compare on or off** (keyboard: tap Shift; mouse: click the "Compare" chip). The state **persists**
  across tabs, panels and menu openings in a session, and is saved as an option "Compare: remember / always start
  off" (D2).
- **What is compared:** the held item if there is one, else the item under the cursor, **when it is equippable**
  and not on the doll. With the cursor on a doll slot and an item held, the held item is compared with that slot.
- **When compare is on and the focused item isn't equippable** (a Cinder, a potion, Tinder, a Frozen block), column C
  shows the normal detail card and no compare chip at all (owner playtest 2026-12-03: "nothing to compare" on a
  draught read as noise; the chip still says it for an item on the doll).
- **When it is off**, column C shows the plain detail card and the chip "L3 Compare". **No arrows or badges on
  tiles** (non-goal).
- **Rings:** the comparison target is **one** ring. Default: the empty ring slot if there is one, else the left.
  RS ← / → (or a click on its tab) switches; the choice is remembered until the menu closes. A and X then equip
  into **that** ring (today `best_slot()` picks). *Shipped* `_draw_comparison()` shows both rings at once, which
  doubles the width; one-at-a-time keeps the table readable.
- **Two hands** (a staff): the Equipped side lists the main hand **and** the off-hand it would remove; the lost
  off-hand lines appear as losses (D4). *Shipped* code says it doesn't model a two-hand swap.
- **Empty slot:** the Equipped side says "Empty slot" (*Shipped* `tip_empty_slot`) and every line is a gain.

### 6.2 Layout (column C, 568 × 720)
1. **Header pair, side by side (2 × 270 px):** left **Equipped · Main hand** (or the ring tabs "◀ Left ring | Right
   ring ▶ RS"), right **Selected**. Each has the icon, the name in its rarity colour with the shape badge, the
   quality word, and its socket pips.
2. **One aligned table** under both: `Stat | Equipped | Selected | Change`. Rows are the union of both items' lines,
   in a fixed order: damage or Defence first, then implicit, then affixes, then Forging bonus, then each socket's
   bonus. The Change column shows **▲ +6%** (better), **▼ −4** (worse), **=** (same), **new** or **lost**. **The
   arrow and the word carry the meaning; colour only helps** (muted teal for gains, rust for losses: AD forbids new
   saturated hues).
3. **Totals strip** (3 numbers the game already computes as plain sums): Life, Warmth, Defence, and the gear
   multiplier for the class's main damage type ("Blood gear ×1.12 → ×1.20"). PROPOSED, decision D3; it reuses
   the *Shipped* `leech_bolt_sheet()` gear figure, so it is not a new damage model.
4. **Requirement line:** "Requires level 4 — you are 9" (or a red "Requires level 12" with a ✕ so it isn't colour
   only).
5. **Footer hints:** `A Equip to Main hand` · `X Quick equip` · `L3 Compare off` · (rings) `RS Other ring`.

### 6.3 Example (mockup 02, values from §6)
Selected: **Banked Fire** Forging on a Gutting Lancet, 2 sockets, Tallow → Soot. Equipped: **Steaming Gutting
Lancet** (Magic, one socket holding Smoor). Change column: Damage 2–5 =; Blood damage (implicit) +5% =; Steaming
+7% ▼ lost; Forging +9% damage ▲ new; +3 Warmth per kill ▲; +10% cast speed ▲; socket 1 changes from Smoor to Tallow
(+2 Warmth per kill ▲, "hits slow 15% for 2 s" ▼ lost); socket 2 Soot +6% damage ▲ new.
Totals: Blood gear ×1.12 → ×1.20 (1 + 5% + 7% → 1 + 5% + 9% + 6%; *Plan* §4.2's reference Banked Fire averages ×1.20).
The individual rolls are **Inferred** examples within §6's ranges. Mockup 02 also has an inset for a **ring**:
the "Left ring | Right ring" tabs on RS, with Gleaner's Ring equipped against Saltwife's Bargain (*Plan* §6 unique:
+20–30% magic find, +10% gold, −10% all resistances), so the ▼ loss line shows.

---

## 7. Sockets and Cinders

| Element | Tile (inventory cell) | Detail card |
|---|---|---|
| **Empty socket** | **Hollow ring** ○ (2 px outline, no fill) | A hollow ring + "Empty" |
| **Cinder in socket** | **Solid disc** ● with a small notch at the top (a flame tick) | Disc + its number in the Forging order (①, ②) + "Tallow — +2 Warmth per kill" (the slot's line from §6) |
| **Gem in socket** | **Solid diamond** ◆ | Diamond + "Cut Garnet — +20 life" |
| **Forging formed** | Pips joined by a thin line | A Forging banner: "Banked Fire · Tallow → Soot" and the bonus lines |
| **Wrong order** (no Forging) | Pips not joined | A note: "Cinders only — no Forging (wrong order)" (*Plan* §6 rule 5) |
- Empty vs filled differ by **fill and outline shape**, so the cue survives greyscale (the shipped fix used filled vs
  outlined squares; this keeps the rule and makes it larger: 10 px pips at 64 px cells instead of 5 px).
- Pips sit along the bottom edge of the tile, left to right in socket order; on 1 × 1 items they wrap to two rows.
- **Socketing feedback:** while holding a Cinder or gem, tiles with an empty socket get a hollow-ring marker in
  their corner and those without are dimmed; A on a valid host inserts it (*Shipped*). A one-line preview names the
  Forging that will form when the order is right ("This completes Banked Fire"), because the recipe is known once
  made (*Shipped* `forgings_known`). Unknown Forgings aren't revealed (discovery stays).
- **Cinders as items:** a 1 × 1 tile with the coal icon. Its **ladder rung** (1–10 now, 1–30 later) is shown **on the
  card only** ("Cinder · rung 6"; owner 2026-11-30: in the tile's corner it read as a stack count). The card shows the three slot bonuses (*Shipped* `tip_weapon` /
  `tip_armour` / `tip_offhand`).

---

## 8. Stat sheet information hierarchy (Character)

1. **Can I survive?** Life, Warmth, Defence with its reduction %, the four resistances. Biggest type (28 px numbers).
2. **What do I deal?** Per-skill damage for slotted skills (24 px), then the rest (18 px).
3. **What can I spend?** The four attributes, with + buttons only while points are unspent.
4. **Rarely needed:** magic find, cast speed, run speed, life on hit, light radius (18 px, dim labels).

**Resistances (M5, *Plan* §4.1 and §11 owner check "the resistance penalty shows on the sheet"):** each bar shows
the shown value, a tick at the 75% cap (85% if "+maximum"), and a second line
`gear 47% − Coal Road 30% = 17%` with the penalty in the red accent and a ▼ glyph. Tier I shows no penalty line.
Negative totals are allowed and shown (for example **−8%**, with the minus sign, not only a colour).

**Respec block (M5):** "Free respecs: Tova (until level 15) · the Coal Road: 1 left · Rekindling Marks: 2". The Respec
button opens a confirm dialog that names what will be used ("Use the free Coal Road respec?" or "Burn 1 Rekindling
Mark?") and refunds stat and skill points; the free Leech Bolt rank stays (*Plan* §4.1). Confirm = **hold A 1 s**
(a ring fills), so a stray press can't respec. The same block appears on the Skills screen's header as a chip that
opens the same dialog.

---

## 9. Skill tree layout (3 trees, 10 skills now, 30 later)

- **Grid:** each tree is a column with six rows, one per gate (1, 6, 12, 18, 24, 30, *Plan* §5), two node positions
  per row. All 30 skills of the class fit: Vein and Clot have 10 each, Thrall Choir 10. Nodes are 180 × 72.
- **The 10 first-playable skills** (*Plan* §5) sit in rows 1 and 6; rows 12–30 hold the other 20 as **locked "later"
  nodes**: the name, the gate, a lock glyph and "Not built yet (dev build)..." in detail (*Shipped* `desc_later`).
  When skills arrive they turn into normal nodes with no layout change.
- **Node:** skill name, rank "3 / 20", a small diamond per prerequisite met; the slot glyph if it is slotted. States
  by shape as well as tone: **placed** (solid border), **available** (dashed border), **locked by gate** (lock
  glyph + gate number), **later** (dim + lock). Passives get a round-cornered node; actives square.
- **Arrows:** from each prerequisite to its skill (*Plan* §5 Needs column). Cross-tier arrows bend; arrows into a
  focused node brighten.
- **Detail column:** current rank and next rank values side by side, the cost, synergies as "+6% per point in Open
  Vein (you have 5: +30%)" (*Plan* §5 Syn column), the free rank note on Leech Bolt.
- **Badge:** unspent points as the notice dot on the Skills tab and above the trees, **nothing else** (*Plan* §3).
- **Other classes:** the same 3 × 6 × 2 grid; tree names come from data (`tab_*` strings, *Shipped*).

---

## 10. Other screens in the same frame (only as far as they share it)

| Screen | What it shares | Notes |
|---|---|---|
| **Stash** | Inventory frame, column A tabs, LT / RT | §5.6. Gold-bought tabs later (*Plan* §6) add tabs to the strip; scroll the strip if it overflows |
| **Vendors** | Inventory frame, LT / RT pair | §5.5. Brannoc, the mill trader. Tova (potions, respec) uses the same stock grid; her respec opens the §8 dialog. Old Hessa's gambling uses the stock grid with "?" tiles (*Plan* §6 gambling) — layout only, no new rules |
| **Hearth-Pot** | Inventory frame, column A | §5.7 |
| **The Bore (M5)** | Inventory frame, column A | A 1 × 2 Core slot, the Core's depth and modifiers (*Plan* §8), the cave's monster level, a **Light the Bore** button (Y, like Stoke). Placeholder until M5 |
| **Map** | Top bar style and hint bar only | View / Tab opens it (*Shipped*); it never stacks on the menu. **Whiteout (M5):** the map shows the current zone and the time to the next move (*Plan* §8); the menu top bar repeats it as a chip |
| **Loot filter editor** | Tab and hint bar | It lives in Options (presets today, *Shipped* `cycle_filter`; the editor is M4's first cut). Rows of rules; A edits, X adds, Y toggles. Layout only |
| **Options** | Tab ring | Gains the accessibility settings (§12) and the compare setting (D2) |

---

## 11. M5 placeholders (only §11's scope)

| M5 item (*Plan* §11) | Where it lives in this layout | Mockup |
|---|---|---|
| **Ice Cores** | A 1 × 2 item (*Plan* §3 table). Tile: the core icon, **depth number** in the corner (D1–D12), one small square per modifier (0–4). Card: depth, the cave's monster level (*Plan* §8: 68 + depth; M5 temporary base 10), each modifier with its effect, "+6% quantity, +5% magic find each". Cold-blue frame accent | 01 backpack, 06 |
| **Tier II difficulty** | Top-bar chip "Tier II · the Coal Road" on every tab; the resistance penalty lines on the sheet (§8) | 03 (and the top bar on all) |
| **The Bore and its depth** | Column A panel at the Saltwick rig (§10) | Sketched in spec; chip in 07 |
| **Rekindling Mark respec** | Character Respec block (§8), Skills header chip; the Mark as a Hearth-Pot recipe row and as a stash material | 03, 04, 07 |
| **Whiteout rotation** | Top-bar chip "Whiteout: Blackpine Wood · 12:40" (time left of the 20 minutes of play, *Plan* §8) and on the map | All top bars |

**Conflict found:** *Plan* §3 puts Ice Cores in the material tab (stacks to 999), and the *Shipped* material tab has one
`ice_core` key, but *Plan* §8 gives each Core its own depth and modifiers, so two Cores are rarely the same item.
See D10.

---

## 12. Accessibility

| Item | Proposal | Roadmap |
|---|---|---|
| **Remappable hints** | All hints from `Bindings.label()` (*Shipped*); the hint bar and every in-panel glyph read it, never hard-coded strings. Today `inv_help_pad` and `inv_shop_triggers` are hard-coded text: replace them with built-from-bindings strings | M6 remap, M16 |
| **Glyph sets** | Xbox (default), PlayStation, keyboard; auto-switch on last device (*Shipped*: `player.device` picks pad or keyboard help) | M16 |
| **Rarity second cue** | Always: the **frame pattern** (below). Option "Rarity letters" (default **on**, D6): a corner letter. The card always prints the quality word | M16 "never cut" |
| **Text size** | 100% / 125% / 150% of the 1080p sizes (body 18 / 22 / 27 px). Cards scroll with RS at large sizes; grids keep their cell size | M16 |
| **Pad / mouse parity** | Every action above has a mouse path (§4); every mouse-only thing (tab click, Stoke click, chip click) has a pad path | M16 |
| **Not colour only** | Socket pips (§7), deltas (▲ ▼ = new lost), requirements (✕), penalties (▼ and a minus sign), skill node states (§9) | — |
| **High contrast** | Panel backgrounds are 92% opaque over the world (today the shade is 30% on the Inventory tab), so text never sits on snow | M1B risk 2 |

**Rarity frame patterns and letters (PROPOSED):**
| Quality | Colour | Frame pattern | Letter |
|---|---|---|---|
| Worn | dark grey | dotted thin | W |
| Plain | white | thin single | — |
| Fine | white | thin single + one corner tick | + |
| Socketed | grey | thin single (the pips show it) | — |
| Magic | blue | single, 2 px | M |
| Rare | yellow | **double** line | R |
| Set | green | single with notched corners | S |
| Unique | gold | thick with four corner studs | U |
| Forging | pale red | single with ember ticks along the edges | F |
| Smithed | orange | thick single | C |
| Frozen (a state) | cold blue | dashed | ❄ |

---

## 13. Build plan (small, testable slices)

Each slice keeps the existing tests green (`tools/run_tests.sh`; the inventory tests drive the real input actions)
and ends with a pad check the owner can do. No slice changes gameplay.

| # | Slice | Done when (owner checks on the pad) |
|---|---|---|
| S1 | **Frame shell:** top bar, hint bar from `Bindings`, full-screen 1920 × 1080 reference scaled to the window, 92% panels | 1) Start opens; LB / RB cycle 4 tabs and wrap. 2) Remap one menu button in a test build: the hint bar follows. 3) At 2560 × 1440 the layout is the same, only sharper |
| S2 | **Inventory zones** at 64 px cells; focus memory per zone | 1) Move to the backpack's bottom-right, switch to Character and back: the cursor is where you left it. 2) Every shipped action (A, X, Y, B, R3 ×2, LT / RT) still works as today |
| S3 | **Detail card, socket pips, rarity patterns and letters** | 1) A Socketed Gutting Lancet with Balefire in one socket shows ● and ○, readable in a greyscale screenshot. 2) A Rare and a Magic ring are told apart with colour-blind mode on (letters) |
| S4 | **Compare toggle** (L3 / Shift / chip), table, ring choice, two-hand losses | C1) L3 on a lancet in the backpack shows the table; L3 again hides it. C2) Close and reopen the menu: it remembers. C3) Push the left stick around for 10 s in the backpack: compare never flips by itself. C4) On a ring, RS → switches to the right ring; A equips into it. C5) A staff shows the vessel's Warmth as lost |
| S5 | **Shop in the frame** | 1) At Brannoc, LT goes to the backpack, RT to the stock, each to its last cell, and the dim outline shows where the other one is. 2) X quick-sells, A buys, prices show. 3) Y opens the pot and LT / RT come back to the shop pair |
| S6 | **Stash in the frame** | 1) LT / RT cycle Personal → Materials → Shared I–III → Hearth-Pot in that order. 2) X moves an item to the open tab; Materials counts update |
| S7 | **Hearth-Pot panel** with the lit recipe and the "Stoke gives" line | 1) Put 3 Smoor in: Kindle Up lights and says "Stoke gives: Balefire". 2) Y stokes. 3) A Frozen block with Tinder says "a random roll" |
| S8 | **Character sheet hierarchy** | 1) Life, Warmth, Defence and the four resistances are readable from the sofa (owner's own judgement). 2) Hold A on Vitality: points go in steadily and stop at 0. 3) LT / RT jump columns |
| S9 | **Skills trees** (3 columns, 6 rows, locked later nodes, slot assign by button) | 1) LT / RT jump trees and come back to the same node. 2) X on Heartburst, then press RB: it is on slot RB and the HUD bar agrees. 3) In combat it is refused with the message |
| S10 | **Accessibility options:** text size, rarity letters, glyph set | 1) 150% text: the compare table scrolls with RS and nothing overlaps. 2) Switch to PlayStation glyphs: every hint changes |
| S11 | **M5 hooks** (built as M5 lands): tier chip, resistance penalty lines, Respec block and dialog, Ice Core tiles and card, Bore panel, Whiteout chip | M5 owner check: "Tier II is visibly harder and the resistance penalty shows on the sheet" (*Plan* §11); respec with a Mark needs a 1 s hold |

**Cut order (PROPOSED):** PlayStation glyphs → the Hearth-Pot "Stoke gives" line → the Character "why" lines →
press-to-assign skills (keep the list) → text size 150%. **Never cut:** the compare toggle, the socket pip shapes,
the shop's LT / RT memory, the rarity second cue, the hint bar from bindings.

---

## 14. Open decisions for Tim

| # | Decision | Options | Recommendation |
|---|---|---|---|
| **D1** | **Compare button** | (a) **L3** click; (b) View (free in menus, but it is the map in play); (c) hold Y (Y already drinks and stokes) | **L3.** It is free in menus and in play, a stick click fits an on/off mode, and the d-pad stays the cursor so accidental presses are rare. Keyboard Shift, mouse chip |
| **D2** | Compare state | Remember across openings / always start off / hold-to-peek instead of a toggle | **Remember**, with an Options switch for "always start off". Offer "hold" as an Options mode for players who prefer it |
| **D3** | What the compare view shows | Item lines only (as shipped) / plus Life, Warmth, Defence and the gear multiplier / full DPS prediction | **Item lines plus the four totals.** They are plain sums the sheet already computes; DPS needs skill and synergy modelling and invites choice-pushing |
| **D4** | Two-handed staff compare | Show the off-hand it removes as losses / ignore | **Show it.** Otherwise a staff always looks like a free upgrade |
| **D5** | Options in the LB / RB ring | Keep as the 4th tab / move behind a Start sub-menu | **Keep it** as the last tab; it's one press from Skills and holds the accessibility settings |
| **D6** | Rarity letters default | On / off | **On** (the roadmap's M16 makes the second cue "never cut"; letters are the cheapest proof) |
| **D7** | Backpack cell size | 64 px (this spec) / 56 / today's 48 | **64 px.** It fits the 1920 frame with all three columns and makes pips and letters legible on a TV-distance 1080p screen |
| **D8** | Assigning a skill to a slot | Press-the-button prompt / the list (shipped) / both | **Both:** X then press the slot's own button; the list stays for mouse and as a fallback |
| **D9** | Stat and skill points | Placed at once (shipped) / pending until confirmed | **Placed at once**, as shipped. Respec is the undo (*Plan* §4.1); a confirm step adds a press to every level-up |
| **D10** | Ice Cores in storage | Material tab (*Plan* §3; shipped key) / grid tabs only / material tab for identical Cores only | **Grid tabs only** for M5. Each Core carries a depth and up to 4 modifiers (*Plan* §8), so stacking loses information. Remove the `ice_core` material slot when M5 adds real Cores. This changes §3's table, so it's your call |
| **D11** | §3's controls table vs the code | Update §3 to the live bindings / change the code back to §3 | **Update §3** to the shipped bindings (B dodge, LB drink, six slots, LT / RT slots 4–5). The six-slot layout was your 2026-11-28 decision; the table wasn't updated |
| **D12** | Hearth-Pot "Stoke gives" preview | Deterministic recipes only / none | **Deterministic only.** It saves wasted Cinders and reveals nothing random |

---

## 15. What is inferred rather than taken from the plan or code
- All hex colour values (AD gives the three tones in words, not codes).
- The 1920 × 1080 reference frame, 64 / 56 px cells, column widths, text sizes and the 4/3 scale to 1440p.
- The example item rolls (Steaming +7%, Banked Fire Forging +9%, the Ice Core's depth 3 with Biting Wind and Big
  Packs, gold, level, stash contents).
- "the Coal Road" as Tier II's shown name (§8's tier list: the Clamp, the Coal Road, the Red Sun, the chapter names, owner 2026-12-02).
- The Whiteout chip's time format and the Bore panel's contents (from §8's rules; no UI is specified there).
- The Rekindling Mark appearing as a Hearth-Pot recipe row and as a stash material (§4.1 says it's made in the
  Hearth-Pot from 3 Heart-Ash; where it is stored isn't specified).
- That Tova's respec, Old Hessa's gambling and the mill trader reuse the shop layout.
- The 1 s hold to confirm a respec, and hold-A repeat on attributes.
- The mockups' character numbers (level 11, Vitality 43, Spirit 45, Life 212, Warmth 131, Defence 64, skill ranks and
  damage lines). They follow §4.1 and §5 formulas by hand at a ×1.12 gear bracket, but the game didn't compute them.
- Which skills sit on which slot in the mockups (the slot layout itself is shipped; the assignments are examples).
- The PNGs are rendered with `rsvg-convert` (librsvg) and the contact sheet with ImageMagick `magick montage`.

## 16. Owner answers after S1–S4 (2026-11-30)
- **A in compare mode:** keep it as specced (A equips while compare is on).
- **HUD action bar showing under the menu:** leave it; the owner finds it doesn't get in the way.
- **Smithed (orange) letter: C** ("crafted"; owner pick). Smithed items arrive after M5.
- **Saving the Options compare switch to disk:** later, together with a settings file.

## 17. Owner answers after S5–S7 (2026-11-30)
- **No "Live" chip:** every tab pauses (§2.1), so the top bar has no Live chip (§3 lists only level and gold, the tier
  and Whiteout chips).
- **X on shop stock** reads **"Quick buy"** in the hint bar (A is "Buy").
- **A Cinder's ladder rung** shows on the card only, never in the tile's corner (it read as a count).
- **Every menu tab pauses**, the Inventory included; single-player is confirmed in the plan's non-goals.
- **The town portal** (Diablo IV's, free, hold 2 s) is an owner decision; see GAME_PLAN §3.
