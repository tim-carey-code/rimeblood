# Inventory, Character and Skills UI follow-up

Keep this work separate from the M5 gameplay milestone. The layout overhaul covers Inventory,
Character and Skills as one gamepad-first flow, with readable stats, consistent navigation and clear button hints.

## First playability improvements

- Compare the highlighted equippable item in the stash, backpack or vendor stock with the currently
  equipped item in its slot. Show the actual stat differences; let the player select either equipped
  ring as the comparison target. Support pad and mouse.
- Draw one visible pip per socket on item tiles and in detail cards. Empty and filled pips must
  be distinguishable without colour, and filled pips identify their insert in the detail card.
- In a vendor screen, provide a one-press focus jump between the backpack and vendor stock, restoring
  the last cursor position on each side. Prefer LT for backpack and RT for vendor, with on-screen
  hints. Preserve access to Hearth-Pot/other tabs; don't silently repurpose the existing panel-cycle
  behavior in the stash. Keep quick buy/sell behavior unchanged.

Verify these on a real controller before treating the UX pass as done.
