# Rimeblood M1a — animation gates (quadruped + casting clip)

Date: 2026-11-28 · Godot 4.7.2.stable.arch_linux · Blender 5.3.0 (headless, `--disable-autoexec --factory-startup`)
Everything ran headless with `--audio-driver Dummy`: no window, no audio. The repo and its worktrees were not touched.
Scratch project: an agent scratch folder (today `~/.cache/rimeblood-agents/scratch/`), deleted after the run. Scripts and filtered output are kept in `~/.local/share/rimeblood-agents/evidence/m1a/anim_gates_scripts/`.

---

## Update, 2026-11-28 17:10: Q1 is now **YES** (the owner downloaded the pack)

The owner fetched Quaternius' **Ultimate Animated Animals (July 2021)** from the author's Google Drive
(the agent's own download hit Drive's "quota exceeded" on every file, three tries over 20 minutes). A copy
of his zip (40,126,807 bytes, sha256 `42f0a7ce9414ac50…9e610d8e`) is extracted in
`~/.local/share/rimeblood-agents/downloads/quaternius_ultimate_animated_animals/extracted/`; nothing from it
is in the repo. `License.txt` in the archive reads, in full after the Patreon line: "License: CC0 1.0
Universal (CC0 1.0) Public Domain Dedication https://creativecommons.org/publicdomain/zero/1.0/".

The pack holds 12 animals (Alpaca, Bull, Cow, Deer, Donkey, Fox, Horse, Horse_White, **Husky**, ShibaInu, Stag,
**Wolf**) in Blend, FBX, glTF (buffers embedded) and OBJ. The four canines share one clip set:

| Clip | Wolf length | Sledge-Hound use |
|---|---|---|
| `Gallop` | 0.57 s | run, circle-and-rush |
| `Walk` | 1.07 s | walk |
| `Attack` | 1.33 s (Husky 1.20) | bite |
| `Idle_HitReact1`, `Idle_HitReact2` | 0.67 s | hit |
| `Death` | 1.07 s | death |
| `Gallop_Jump`, `Jump_ToIdle` | 0.93 s, 1.33 s | pounce / leap |
| `Idle`, `Idle_2`, `Idle_2_HeadLow`, `Eating` | 3.3-4 s, 2.5 s | idle, howl stand-in, corpse-eat |

Rig: `AnimalArmature/Skeleton3D`, Wolf 51 bones (Body, Back, Torso1-3, Neck1-3, Head, 4-bone ears, front and
back leg chains, an 8-bone tail, IK and pole targets), about 4,000 vertices; Husky 49, Fox 51, ShibaInu 46
(shorter tails).

What ran (Godot 4.7.2, headless, throwaway project; script `anim_gates_scripts/uaa_gate.gd`, output
`uaa_gate_output.txt`): all four import with no errors and every clip moves the skeleton (Wolf, bones moved
between 0% and 50% of the clip: Gallop 36 of 51, Walk 28, Attack 21, Idle_HitReact1 28, Death 33).
**Retargeting within the pack:** with the track paths pointed at the target's skeleton and bones matched by
name, the Wolf's Attack, Gallop and Death resolve 56 of 56 bone tracks on the Fox, 54 of 56 on the Husky and
51 of 56 on the ShibaInu (the misses are tail bones those rigs lack: Tail7-8, Tail4-8), and they move the
target's bones (Husky: Attack 21, Gallop 34, Death 32); the Husky's clips on the Wolf resolve 54 of 54. One
frame rendered on the virtual display (software Vulkan) shows the Wolf mid-gallop, mid-bite, in a hit
recoil and dead on its side: the poses read correctly.

**Answer: YES.** A CC0 quadruped with run, bite, hit and death clips exists, imports into Godot 4.7.2, and its
clips move between the pack's four canines. A scaled-up Wolf or Husky can stand in for the Sledge-Hound
(M4). Still not done or not proven: the Sledge-Hound's own moves (chain lash, sledge drag, harness snap,
howl) have no clips (the plan's code-driven fallbacks or Blender keys); moving these clips onto a rig from
another pack (e.g. Animal Pack Vol.2's 24-bone wolf) was not tested; feel at 2-3x scale was not judged; no
hound was built.

---

## Q1 (first pass, superseded by the update above) — Is there a free CC0 quadruped with run, bite/attack and death clips that is retargetable? → **NO, not verified with the files on disk**

None of the downloaded quadruped packs has an attack/bite clip or a death clip. The pack that claims to have them was never downloaded.

| Pack | Author | Licence (where confirmed) | Clips (verified in Godot) | Bones | Run | Bite/attack | Death |
|---|---|---|---|---|---|---|---|
| Animal Pack Vol.2 ("Animated Animales Low Poly"): Wolf, Dog, Cat, Eagle, Piranha | Quaternius | CC0. OpenGameArt page says "License(s): CC0" (saved as `downloads/quaternius_animal_pack_vol2_oga/LICENSE_SOURCE_opengameart_page.html`). The zip has no licence file. | `Idle`, `Walking` only | 24 from .blend (20 deform + IKBackLeft/Right, IKFrontLeft/Right). The FBX gives 34 (it adds end bones). | walk only | ✗ | ✗ |
| Cube Pets 2.0 (24 animals, incl. dog, fox, polar) | Kenney | CC0 (`kenney_cube-pets/extracted/License.txt`; kenney.nl page saved earlier) | `static, idle, walk, run, eat, dance, gesture-positive, gesture-negative` | **No skeleton** (joints=0). Animated by moving nodes. | ✓ | ✗ (`eat` moves 1 node) | ✗ |
| Ultimate Animated Animal Pack (July 2021, 12 animals) | Quaternius | CC0 on the quaternius.com pack page (saved `quadruped-gate/uaa.html`: "License CC0"). Page re-fetched today; it still says "free to use in personal and commercial projects". | **Not verified.** The page claims "more than 12 unique animations (Attack, Death, Kicks, Gallops, Walk, Jump…)" | unknown | ? | ? | ? |

**Blocker:** `downloads/quaternius_ultimate_animated_animals/License.txt` is not a licence. It is a saved Google Drive "Quota exceeded" HTML page. The pack archive (Blends/FBX/glTF) is not on disk. This is the only candidate that may pass the gate. Its clip names, bone count and which species it contains (whether a wolf or husky is in it) are all **unverified**. I did not download it, as instructed. **Next step:** download the UAA glTF folder (on disk, not /tmp) and rerun `inspect.gd` on it.

### What I ran (Q1)
1. Converted the .blends to GLB with Blender (`quadruped_to_glb.py`):
   ```
   object 'WolfArmature' type=ARMATURE bones=24
   action 'Idle' frames=0-40 seconds=1.667   action 'Walking' frames=0-40 seconds=1.667
   object 'DogArmature' type=ARMATURE bones=24   (same 2 actions; Cat the same)
   Wolf.fbx: object 'WolfArmature' type=ARMATURE bones=34; actions Idle, Walking
   ```
2. Ran `godot --headless --audio-driver Dummy --path proj --import`, then `-s res://inspect.gd`. All GLBs imported and played:
   ```
   === Wolf  skeleton=WolfArmature/Skeleton3D  bones=24
     clips (2): Idle, Walking
     play Walking: len=1.667s  t0->t50%: 19 nodes/bones moved (sum 9.836)
   === Dog  skeleton=DogArmature/Skeleton3D  bones=24   clips (2): Idle, Walking
   === animal-dog (Kenney)  skeleton=NONE  bones=0
     clips (8): dance, eat, gesture-negative, gesture-positive, idle, run, static, walk
     play run: len=0.250s  t0->t50%: 6 nodes/bones moved
   ```
   Wolf, Dog and Cat have **identical bone names** (`Bone, Bone.001 … Bone.019, IKBackLeft, IKBackRight, IKFrontLeft, IKFrontRight`) and the same hierarchy.
3. Retargeting tests (`rt_test.gd`):
   - **Copying a clip as-is fails:** Wolf `Walking` on the Dog resolves 0/32 tracks. The paths point at `WolfArmature/Skeleton3D:Bone…` and the Dog's node is `DogArmature`.
   - **Rewriting the track paths at runtime works** (unmodified imports):
     ```
     orig:Wolf:Walking -> orig:Dog  tracks resolved 32/32  bones moved t0->t50% 20/24 (sum 9.837)
     orig:Wolf:Walking -> orig:Cat  tracks resolved 32/32  bones moved t0->t50% 19/24
     orig:Dog:Idle    -> orig:Wolf  tracks resolved 32/32  bones moved t0->t50% 17/24
     ```
   - **Godot's import-time retarget works with a custom profile.** I built a 24-bone `SkeletonProfile` from the Wolf skeleton, plus a `BoneMap` per animal. Import used `retarget/bone_map` and `bone_renamer/unique_node/make_unique` → `%GeneralSkeleton`:
     ```
     rt:Wolf:Walking -> rt:Dog  tracks resolved 24/24  bones moved 15/24 (sum 5.739)
     rt:Wolf:Walking -> rt:Cat  tracks resolved 24/24  bones moved 15/24 (sum 5.739)
     rt:Dog:Idle -> rt:Wolf     tracks resolved 24/26  (the 2 unresolved are DogArmature node tracks)
     ```

### What "retarget" honestly means for a quadruped
- Godot ships only `SkeletonProfileHumanoid`. There is no built-in quadruped profile.
- **Sharing clips between animals in the same pack: proven** (Quaternius Vol.2 Wolf↔Dog↔Cat). Two ways work: rewrite the track paths, or import with a custom SkeletonProfile + BoneMap. One animation set can drive several animals of the same pack. A scaled-up wolf mesh for the Sledge-Hound would use the same clips.
- **Moving clips onto a different rig: not proven.** It needs a hand-made BoneMap from that rig's bones to a shared custom profile, and only works if the limb chains are roughly equivalent. Otherwise retarget in Blender (not tested here). The Kenney pets have no skeleton, so they can't take part at all. How good a cross-rig quadruped retarget looks is unverified (no render, headless only).

---

## Q2 — Is there a free humanoid casting clip that works on the game's rigs? → **YES**

- **Pack:** KayKit Character Pack: Adventurers 1.0 (`Mage.glb`). The same casting clips also ship in KayKit Character Pack: Skeletons 1.0 (`Skeleton_Minion.glb`), which the game already uses.
- **Author:** Kay Lousberg (kaylousberg.com).
- **Licence:** CC0 1.0. Confirmed in `kaykit-adventurers-1.0/LICENSE.txt` and `kaykit_skeletons/LICENSE.txt` ("License: (Creative Commons Zero, CC0)"). The itch.io page, fetched today, says "Free for personal and commercial use, no attribution required. (CC0 Licensed)". It also says "please don't resell unmodified copies or claim them as your own"; that is a request, not a licence term.
- **Rig:** `Rig/Skeleton3D`, **41 bones**, the **same bone names and order in Mage and Skeleton_Minion**: `root, hips, spine, chest, upperarm.l, lowerarm.l, wrist.l, hand.l, handslot.l, …, head, upperleg.l … toes.r`, plus IK/control bones.
- **Casting clips** (Mage has 76 clips, Minion has 95):

| Leechwright need | KayKit clip | Length | Measured motion (cast_shape.gd, skeleton space; head height ≈1.23) | In Mage | In Minion |
|---|---|---|---|---|---|
| cast forward | `Spellcast_Shoot` | 0.93 s | right hand reaches forward to z=0.55 | ✓ | ✓ |
| channel (loop) | `Spellcasting` | 0.67 s | both hands held at chest (0.82–0.97); short and loopable | ✓ | ✓ |
| channel / long cast | `Spellcast_Long` | 2.53 s | hands forward to z=0.50, sustained | ✓ | ✓ |
| raise | `Spellcast_Raise` | 2.10 s | right hand rises above the head (y up to 1.44) | ✓ | ✓ |
| ground cast | `Spellcast_Summon` | 4.30 s | hips drop (0.36→0.24, a crouch); hands go from low (0.52) to high (1.39) | ✗ | ✓ (Skeletons pack only) |
| self-buff | *no dedicated clip.* Nearest: `Cheer` (both hands to 1.40), `Use_Item`, or `Spellcast_Raise` | | | ✓ | ✓ |

  glTF carries no loop flag. Clips import with `loop_mode=0`, so set `Spellcasting` to loop in import settings or code.

### What I ran (Q2)
1. `inspect.gd` playback on the original imports:
   ```
   === Mage  skeleton=Rig/Skeleton3D  bones=41   clips (76)
     play Spellcast_Shoot: len=0.933s  t0->t50%: 21 nodes/bones moved (sum 7.339)
     play Spellcasting:    len=0.667s  t0->t50%: 17 moved      play Spellcast_Long: 24 moved
     play Spellcast_Raise: len=2.100s  t0->t50%: 21 moved      play Death_A: 28 moved
   === Skeleton_Minion  skeleton=Rig/Skeleton3D  bones=41   clips (95)
     play Spellcast_Summon: len=4.300s  t0->t50%: 24 moved
   ```
2. **Same-rig sharing** (Mage clips added to the Minion's AnimationPlayer, no changes):
   ```
   Mage:Spellcast_Shoot on Skeleton_Minion rig -> tracks resolvable 57/57 ; 21 bones moved
   Mage:Spellcast_Raise on Skeleton_Minion rig -> tracks resolvable 57/57 ; 21 bones moved
   Mage:Spellcasting   on Skeleton_Minion rig -> tracks resolvable 57/57 ; 17 bones moved
   ```
3. **Retarget through SkeletonProfileHumanoid.** I made a BoneMap for KayKit (19 bones mapped: Root, Hips, Spine, Chest, Head, arms with LeftHand=wrist.l, legs, toes). I made another for a different rig, the Kenney Mini Characters `character-knight.glb` (CC0, from the already-downloaded `kenney_mini-characters.zip`; only 7 bones: root, torso, head, arm-left/right, leg-left/right). Both were imported with `retarget/bone_map` + `make_unique`:
   ```
   rt:Mage skeleton node 'GeneralSkeleton' unique=true bones=41: Root, Hips, Spine, Chest, LeftUpperArm, LeftLowerArm, LeftHand, ...
   rt:Mage:Spellcast_Shoot  -> rt:Skeleton_Minion   tracks resolved 53/53  bones moved 21/41
   rt:Mage:Spellcast_Raise  -> rt:Skeleton_Minion   tracks resolved 53/53  bones moved 21/41
   rt:Mage:Spellcast_Raise  -> rt:character-knight  tracks resolved 8/53   bones moved 7/7
   ```
   The knight only takes the bones it has (8 of 53 tracks). The clip still drives a rig with completely different bone names.
4. I did **not** test the Quaternius Universal Animation Library: it isn't on disk. Its itch page (fetched today) says "CC0 License", 120+ animations on a universal humanoid rig "ready for retargeting", Godot exports included. Which casting clips it has is unverified. KayKit also has a free "KayKit Character Animations" pack (mentioned on the Adventurers page). Not downloaded or verified.

### Unverified (Q2)
- How the clips look. Everything was headless: track resolution and bone movement were checked numerically, not rendered. That includes whether retargeting onto the knight looks acceptable.
- "Ground cast" (Spellcast_Summon) and "self-buff" (Cheer etc.) are matched by measured motion only, not by viewing them.
- The BoneMaps were written by hand. The editor's auto-mapper wasn't used. KayKit has no Neck, UpperChest or Shoulder bones, so those profile slots are empty.

---

## Bottom line
- **Q1: NO, not verified (first pass; now YES, see the update at the top).** There is no on-disk CC0 quadruped with run, bite and death clips. The likely pass is the Quaternius Ultimate Animated Animal Pack (CC0, claims Attack/Death/Gallop), but it was never downloaded (Google Drive quota error). Clip sharing between animals of the same pack is proven in Godot 4.7.2 with Quaternius Vol.2. Retargeting onto a different quadruped rig is not proven.
- **Q2: YES.** KayKit (CC0, Kay Lousberg) has `Spellcast_Shoot`, `Spellcasting`, `Spellcast_Long` and `Spellcast_Raise`, plus `Spellcast_Summon` in the Skeletons pack. They are on the **same 41-bone rig as the Skeleton_Minion** (57/57 tracks resolve with no retargeting). They also retarget through `SkeletonProfileHumanoid` (53/53 onto the Minion, 8/53 onto a 7-bone Kenney rig). There is no dedicated self-buff clip.
