# Act 2 bosses: move lists (APPROVED, 2026-12-03)

**Approved by Tim, 2026-12-03: "Approve as drafted"** (the move lists, the rules, the arenas, and B1-B3 as
recommended). Numbers stay PROPOSED until the Systems Designer's bench and Tim's sign-off of boss numbers.

**2026-12-02, the Game Director (with the Art Director on the clip routes).** Written for Tim's sign-off before any clip is
made (content roadmap D6, PIPELINE §2). **Text only: no number here is locked.** Damage is written as a share of R(L)
on GAME_PLAN §7's ladder so the moves can be read against Act 1's two bosses; the Systems & Balance Designer sets the
real numbers on the bench, and boss numbers go back to Tim. Names, rules and who they are come from the
[story bible](../../story/STORY_BIBLE.md) (§7.6 and Act 2) and the [content roadmap](../CONTENT_ROADMAP.md) §4. Shown
names and any lines they speak are the Narrative Lead's drafts, and Tim writes the final words.

Inputs: GAME_PLAN §7 (the damage ladder, the telegraph rules, the Sledge-Hound and Skarrow tables), PIPELINE §4 (a
boss), `docs/studio/STATUS.md` (the Game Director's item 2).

---

## For Tim (one minute)

- **Old Peatcrown** (mini-boss, about level 16, the bottom of the barrow under the bog). **His rule: his armour regrows
  while he stands in red water.** Pull him out of the pools, or break the vein-stone that feeds a pool. Two phases,
  8 moves; at half life he calls up his old housecarls (Barrow-Kin) and starts flooding the floor.
- **The Long Drover** (act boss, about level 21, the drove causeway north of the stilt town). **His rule: he walks a
  roped village north. Each rope still tied shields him; cut the ropes and the freed run south to the town, while his
  Leeched knotters try to tie them again.** Three phases, 9 moves. He is the Sledge-Hound's master, so he whistles up
  Frostjaw Hounds as his drove-dogs.
- **Three calls for you** (§3), each with a recommendation: whether the people still roped when he reaches the north gate
  are lost (recommended: yes, the story has weight), where Peatcrown sits (recommended: the last floor of the bog
  barrow), and whether the Drover's dogs are the Frostjaw Hounds (recommended: yes, it ties the wolf body into Act 2).
- **Approved as drafted** (Tim, 2026-12-03).

---

## 1. Old Peatcrown (mini-boss)

**Who (Bible):** a barrow-lord the vein has kept whole for centuries. The first proof that the Rimeblood keeps what it
closes over, and why Frozen drops come out whole. **What his death means:** the cold has a direction.

**The look (Art Director, for the source image later):** a broad, stooped lord in bog-black bronze and peat-stained
mail, a crown of cut turf and roots grown through an old gold circlet, his skin dark and leathery like a bog body but
**whole**, not rotted, with a faint red sheen in the cracks where the vein runs in him. A long notched barrow-blade. He
is about 2.8 m (a boss, above the Sledge-Hound's 2.7 m, well under Skarrow's 4.5 m). Bog-black and cold teal; the
red is only in the pools and the cracks (the palette rule).

**Level and life (PROPOSED test values):** level 16, so 35 × T(16) = about **4,600 life**. Time to kill on every path:
**60-90 s** (between the Sledge-Hound's 45-75 s and Skarrow's 2.5-4 min).

### The rule: red water
- The arena has **four red pools** (3-4 m across), where the vein surfaces through the bog. A pool glows red and
  steams; the hero can walk through it (no damage, a 20% slow, so standing in one is a choice).
- Peatcrown has a second bar over his life, his **peat-armour** (PROPOSED 25% of his life). While it holds, he takes
  half damage. Out of the water it never regrows.
- **While he stands in red water it regrows fast** (PROPOSED: all of it back in about 6 s), and the plates are seen
  closing over him: turf and bog-iron creeping back across the bronze.
- **Three ways to deny him**, so every path has an answer (the Skarrow pattern; the bench checks each):
  1. **Pull him out:** he follows the hero; fight him on the dry floor between the pools.
  2. **Break the vein-stone:** each pool has a red crystal at its edge (PROPOSED 6% of his life to break). A broken
     stone turns its pool dark for the rest of the phase.
  3. **Stand on it:** a Thrall or the hero standing in a pool when he wades in makes him fight there instead of
     kneeling, so the regrow is halved.
- **Wade** (below) is how he goes back to the water on purpose. It is the move the fight is about.

### Moves

| Phase | Move | What it does | Tell | Damage (share of R(L), PROPOSED) |
|---|---|---|---|---|
| 1 (100-50%) | **Barrow-Blade Sweep** | A wide 140° cut in front, 4 m | 0.6 s, blade drawn back | **16%** (normal) |
| 1 | **Crown-Bash** | Steps in and brings the blade down overhead in a 6 m line | 0.9 s, line decal (deep red) | 26% (heavy) |
| 1 | **Peat Hurl** | Tears up a clod of burning-cold peat and throws it at the hero's spot; it leaves a slowing mire patch for 6 s | Marker, 1.0 s | 16% |
| 1 | **Bog Grasp** | Stabs the blade into the ground; a ring of grey hands rises around the hero and closes | Ring decal under the hero, 1.0 s | 12% and a 1 s root (no freeze); walk out before it closes |
| 1 and 2 | **Wade** (the rule) | Walks to the nearest lit pool and kneels in it to regrow his armour. He fights back from the pool; damage he takes there does not stop it | He turns and walks; a red trail on the water | — |
| At 50% | **The Lord Rises**: his armour regrows in full once (his only free regrow), and the pools spill: each lit pool grows by a metre | — | Roar, 1.5 s | — |
| 2 (below 50%) | **Call the Housecarls** | Three Barrow-Kin climb out of the lit pools (his own sworn men, kept whole as he is). Once at 40% and once at 20% (no potion refill) | Roar, 1.5 s | — |
| 2 | **Red Tide** | Slams the blade into a pool; a wave of red water rolls out in a 90° cone, 8 m, and leaves a short-lived lit puddle where it ends (he can wade in it for 4 s) | 1.0 s, the pool heaves; cone decal | 24% and a knockback |
| 2 | **Lord's Due** | Leaps onto the hero's spot from up to 10 m; three rings of water run out from where he lands, each with a gap to step through | Ring under the hero, 1.2 s; then each ring 0.9 s apart | **35%** the landing (the biggest); 10% per ring (the move's total under the 50% cap) |

Moves: 8 plus the phase change. Rule checks (GAME_PLAN §7 "Telegraph rules"): every hit of 15%+ has a tell of 0.6 s or
more, every hit of 25%+ has 0.9 s or more, no two 25%+ hits within 1.0 s (Crown-Bash and Lord's Due share a cooldown),
nothing over 50%, no move three times in a row, every move can be walked out of or dodged.

**The arena (World & Level Designer to draw):** **the Peat Hall**, the last floor of the generated barrow under the
bog: a round flooded hall about 30 m across with a dry raised floor in the middle (his barrow-bed, an open stone
coffin) and the four pools at the corners, far enough apart (12 m or more) that pulling him out of one does not walk
him into another. Two fallen pillars for cover from Peat Hurl. A way back up (the floor's stair), and the Act 2
waypoint on the floor above.

### Clips (Art Director; a Meshy boss)

12 clips: idle, walk, sweep, overhead chop, throw (Peat Hurl), kneel loop (Wade), ground stab (Bog Grasp), slam (Red
Tide), roar (rise and call), leap and land (Lord's Due), hit, death. A humanoid, so Meshy's rig and library (C0's route)
cover idle, walk, the attacks, the roar, hit and death; the kneel loop and the ground stab may need Mixamo (waits on
"Mixamo approved") or a short hand-key. **Code-driven fallbacks:** the armour closing over him is a shader (a mask that
grows), the hands of Bog Grasp and the water rings are effects, not clips.

---

## 2. The Long Drover (act boss)

**Who (Bible):** the Sledge-Hound's master, walking a roped village north. **What his death means:** the cold has a
direction. He is the answer to Act 1's question, "where are the dead going?": he is taking the living too.

**The look (Art Director, for the source image later):** very tall and thin, about 3.4 m, a drover's long coat stiff
with ice, a wide hat or hood, a long iron goad with a hook at the end (a crook for hooking stock), coils of frozen rope
over one shoulder and a short whip at the belt. A Leeched himself, but an old and cared-for one: the drover's tally
sticks hang from his belt (the Act 1 tally boards' trade). Faceless under the hat, cold eyes (the enemy rule). Behind
him, the roped village: four lines of people tied at the wrist, the ropes running to his yoke.

**Level and life (PROPOSED test values):** level 21, so 90 × T(21) = about **20,800 life**. Time to kill on every
path: **3-4.5 min**, with the ropes part of the fight (Skarrow is 2.5-4 min).

### The rule: the drove
- He starts at the stilt town's north edge and **walks north along the drove causeway** (about 150 m, 14 m wide, deep
  bog either side) at a slow walk (PROPOSED 1.2 m/s). The fight moves with him. He stops to fight when the hero is
  near, and walks on between moves.
- **Four ropes** run from his yoke to four lines of villagers (three people each) walking behind him. Each rope ends
  in a **knot** at the yoke, glowing frost-blue when taut.
- **Each rope still tied shields him** (PROPOSED: 15% less damage taken per rope, so 60% at the start). The glow on
  each taut rope runs to him, so the player can see where his shield comes from.
- **Cut a rope:** hit its knot (PROPOSED 3% of his life; area skills that touch it count). Its three people run south
  to the stilt town's fire.
- **His knotters:** Leeched rope-men (a Mirewold crew, content roadmap §4) come out of the bog in pairs. A knotter
  that reaches a fleeing villager ties them back into the drove (a 2 s channel, broken by any hit). Freed villagers
  who reach the town's edge are safe for good.
- **The north gate:** if he reaches the gate at the causeway's end, the villagers still roped are taken through it
  and lost (one of the calls in §3), he drops the yoke and the fight goes to phase 3 in the gate yard. The fight never
  fails; only the count of people saved changes, and the stilt town's lines and a small reward follow that count.
- **Leash:** as `BossLeash` for distance and time, but his home is wherever he has walked to, not his start.

### Moves

| Phase | Move | What it does | Tell | Damage (share of R(L), PROPOSED) |
|---|---|---|---|---|
| 1, the drove (100-60%) | **Goad Thrust** | A long jab with the iron goad, a 5 m line | 0.6 s, goad drawn back | **18%** (normal) |
| 1 | **Drover's Lash** | The whip cracks across a 100° arc, 7 m | 0.9 s, the whip coils and glows cold | 28% (heavy) |
| 1 | **Rope Snare** | Throws a noose at the hero's spot; if it lands, the hero is pulled 4 m toward him and held 1 s | Marker, 1.0 s (yellow-white "dodge now") | 12% and the pull; dodging through it breaks the noose |
| 1 and 2 | **Whistle the Dogs** | Three Frostjaw Hounds run in from the bog, every 30 s while two or more ropes are tied (no potion refill) | Two fingers to his mouth, a whistle, 1.2 s | — |
| 1 and 2 | **Knotters** (the rule) | Two Leeched rope-men climb out of the bog each time a rope is cut, and go for the freed | They rise with ropes in hand | — |
| At 60% | **Hurry the Drove**: he walks faster (PROPOSED 1.8 m/s; tells unchanged) and the villagers stumble behind him | — | A shout, 1.0 s | — |
| 2 (60-30%) | **Haul the Line** | Hauls every tied rope at once: the taut ropes sweep a wide arc behind and beside him (a rope with no people on it does not sweep) | 1.0 s, the ropes go taut and frost over; arc decal | 30% (heavy), less with fewer ropes |
| 2 | **Crook Hook** | Lunges with the hooked end of the goad, hooks the hero and flings them behind him, 6 m | 1.0 s, the hook glows (yellow-white) | **45%** (the biggest) and the throw |
| 3 (below 30%, or at the gate) | **Drops the Yoke**: the remaining ropes fall slack (any still tied are lost if he is at the gate; otherwise they are free to run). +20% move speed, tells unchanged | — | 1.5 s | — |
| 3 | **Stampede** | Runs a straight line through the hero's spot and the next 20 m, with the dogs at his heels | Line decal, 1.0 s, dust and stamping | 30% and knockback |
| 3 | **Tally Strike** | Three goad blows stepping forward, one per notch cut in his tally stick | 0.6 s each, 1.0 s apart | 16% each (48% in all, under the 50% cap) |

Moves: 9 plus the two phase changes. Rule checks: as Peatcrown's. Haul the Line and Crook Hook share a cooldown (no
two 25%+ hits within 1.0 s). The fight is built so the ropes are worth cutting early (his shield) but cost time (his
walk), and the knotters keep the player choosing between the boss and the people.

**The arena (World & Level Designer to draw):** **the drove causeway**: a raised road of logs and stone, 14 m wide and
about 150 m long, from the stilt town's north landing to the north gate (a palisade gap with a Leeched sledge-yard
beyond it, where the Sledge-Hound's sledges were loaded). Bog either side (a drop, not walkable, the M4e `drops`),
side platforms on stilts every 30 m (room to dodge and cover from the dogs), two lanterns that mark how far he has
come. The gate yard is the phase 3 room, about 25 m across. A waypoint at the town end.

### Clips (Art Director; a Meshy boss)

11 clips: idle, the drove walk, run (Stampede), goad thrust, whip lash, throw (Rope Snare), whistle, haul (Haul the
Line), hook-and-fling (Crook Hook), hit, death. A humanoid, so Meshy's rig and library cover most. **Code-driven
fallbacks** (the Sledge-Hound's chain lash pattern): the whip, the ropes and the noose are code-drawn ropes on the hand
socket and the yoke, not clips; Haul the Line is the haul clip plus code-swung ropes; Crook Hook pins the hero to the
goad's hook socket as Skarrow's grab pins him to a hand bone. The villagers are townsfolk stand-ins with a walk and a
run, tied by the same code-drawn ropes.

---

## 3. Calls for Tim (decided 2026-12-03: all as recommended)

| # | Call | Recommendation | Why |
|---|---|---|---|
| B1 | **Decided yes.** **The Drover at the gate:** are the people still roped when he reaches the north gate lost (the fight goes on, the stilt town's lines and a small reward follow the count saved)? | **Yes** | It gives the walk weight and the rule a cost, and it fits "the cold has a direction". The fight itself never fails |
| B2 | **Decided yes.** **Where Peatcrown sits:** the last floor of the generated barrow under the bog (the Peat Hall)? | **Yes** | The act already has that barrow (roadmap §4); a barrow-lord at its bottom needs no new zone |
| B3 | **Decided yes.** **The Drover's dogs are the Frostjaw Hounds?** | **Yes** | He is the Sledge-Hound's master, so drove-dogs fit him, and it gives the real wolf body ([its brief](../../art/frostjaw_hound/README.md)) a place in Act 2. Until the body is in, the grey box uses today's stand-in |

Not asked yet (they come with the numbers, from the Systems Designer): each boss's life, each move's damage and
cooldown, the shield per rope, the pool regrow rate, and the signature drops (treasure classes).

## 4. After sign-off

1. The World & Level Designer draws the Peat Hall and the causeway (M4e-style SVGs) for Tim's sign-off of the shape.
2. The Systems Designer benches the numbers on every path (time to kill, a working denial for each of Peatcrown's
   pools, the rope cuts on each path) and brings the boss numbers to Tim.
3. In C2's grey box, the Gameplay Engineer builds each fight on `BossLeash` with placeholder bodies, real tells,
   decals and sound slots, and a fight test and a faint test for each (PIPELINE §4).
4. Art follows one act behind (A2): the Art Director's source images go to Tim before anything goes into Meshy.
