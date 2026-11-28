# Rimeblood in 3D: engine, art pipeline and scope

**Research brief for the owner's decision.** Researcher, 2026-11-28. All prices and versions were checked on **2026-11-28** unless a source date is given. Nothing has been bought, installed, downloaded or signed up for.

Inputs: `OWNER_BRIEF.md`, `pitches/PITCHES.md` (Pitch 2 Rimeblood, plus the Leechwright from Pitch 1), `research/ARPG_SYSTEMS_BRIEF.md` §6–7. Numbers in [brackets] point to the source list at the end. **Judgement** marks my own opinion. **Unverified** marks a claim I could not confirm.

---

## Summary (one screen)

- **Honest ceiling.** "Graphics like D4" is not reachable for one developer. Blizzard credited 902 people in art alone [1]. What *is* reachable is a **stylised, strongly lit 3D look**: dark scenes, fog, snow and firelight, with low-detail models seen from far away. Rimeblood's world suits that well.
- **Engine: Godot 4.7.2 (3D, Forward+ renderer).** Main reason: the owner's agents already work in Godot. Scenes and scripts are text, tests run headless, and it costs nothing. **Main reason against:** Godot's 3D ceiling and crowd animation speed are below Unreal's. Dense packs of 100+ animated monsters will need extra tricks (see §7).
- **Art route:** placeholders from **free CC0 kits** first. Then **one paid, style-matched kit** (for example Synty, about $200 for one pack or $360 a year for all of them). Animations from **Mixamo** and the CC0 **Quaternius** library. AI 3D tools (about $20 a month) only for props and monster drafts that get cleaned up in Blender. Expected art spend for the first playable: **about $0–600** (estimate).
- **Prototype before any spend:** a grey-box combat and loot slice, plus a **150-enemy stress test** on the owner's RTX 2070.
- **Owner decisions:** engine, art style, spending limit, whether to install Blender, and whether AI-made art may ship (Steam requires a disclosure [2]).

---

## 1. What "3D like PoE, D4, Last Epoch" means technically

### The parts

| Part | What it is | Why it costs |
|---|---|---|
| Camera | Fixed, high angle (about 45–60°), follows the hero | Cheap. Art only needs to look good from above (**judgement**) |
| Movement | Click to move or stick, on a **navmesh** (a map of walkable ground) | Engines provide this. Godot has NavigationAgent3D [3] |
| Characters | **Skinned meshes**: a 3D model bent by a skeleton of bones, driven by animations | Every monster type needs a model, a rig and 6–15 animations |
| Crowds | 50–150 enemies on screen | Skeleton updates cost CPU time. The main technical risk (§7) |
| Skills | Mostly visual effects: particles, glowing meshes, lights, decals | Effects are cheap to make with code and shaders, but costly in GPU time |
| Gear on the body | Weapons, helms and armour that change the hero's look | Multiplies art per item (§5) |

### Who made the reference games

| Game | Team (best available figure) | Engine |
|---|---|---|
| Diablo IV | 9,166 people in the credits. That counts all of Blizzard and overstates it. The breakdown lists 902 in art, 394 in programming and 193 in design [1] | Blizzard in-house engine (**Unverified**, no primary source read) |
| Path of Exile 1 and 2 | Grinding Gear Games: about 250 staff in 2025 [4]. Fewer than 25 at the 2013 open beta [5] | In-house engine (**Unverified**) |
| Last Epoch | Eleventh Hour Games. Kickstarter raised over $250,000 in 2018. Full release February 2024, so about six years. Krafton bought the studio in 2025 for $96 million [6][7]. Headcount not found | Unity [6] |
| Torchlight (2009) | About 14 people at founding, 22–27 during the 11-month build [8] | Ogre (open-source renderer) plus their own code [8] |
| Grim Dawn | "A couple" of full-time staff in 2009, 6 in-house plus outsourcing later, 14 after release [9] | Licensed Titan Quest engine [9] |

### Small teams that shipped something similar

| Game | Team | Engine | How they kept art in scope |
|---|---|---|---|
| Reality Break (2025, Diablo-inspired ARPG) | One person, more than 5 years [10] | **Unverified** | "Buys the vast majority of assets online and then remixes them heavily" [10] |
| Soulstone Survivors (3D, stylised) | Started as a side project, about 12 people by 2025 [11] | Unity [11] | Stylised low detail, effects-heavy combat (**judgement**, from screenshots) |
| Halls of Torment | About 5 people [12] | Godot [12] | A deliberate 90s retro look [12] |
| Hell Clock (2025, PoE-like) | Rogue Snail, size not found [13] | Unity [13] | **Unverified** |
| Road to Vostok (not an ARPG) | One person. Moved from Unity to Godot in about 615 hours [14] | Godot 4 [14] | Proves one person can ship good-looking 3D in Godot. Early Access 2026 [15] |

I found **no released, solo-made 3D ARPG with D4-level graphics.** The small games that worked share three habits: a stylised or retro look, bought kits that were remixed, and many years of work.

**What this means for us.** Aim for "dark, moody and readable", not "AAA detail". Build from kits from the start. Plan in years. Keep one class and one region until the game is fun.

---

## 2. Engine choice for an agent-driven workflow

### Comparison

| | **Godot 4.7.2** | **Unreal Engine 5.8** | **Unity 6** |
|---|---|---|---|
| Current version | 4.7.2-stable (2026-08-18) [16]. 4.8 is at beta 4 (2026-11-18) [17] | 5.8 (June 2026). Said to be the last 5.x; UE6 previews "late 2027ish" [18] | Unity 6 [19] |
| 3D lighting | Forward+ renderer. Volumetric fog and fog volumes (Forward+ only) [20]. New AreaLight3D in 4.7 [21] | Lumen global lighting, MegaLights (production-ready in 5.8), new "Lumen Lite" for lower-end hardware [18] | URP/HDRP (not researched in depth) |
| On an RTX 2070 8 GB | Fine for a stylised scene (**estimate**, no benchmark found) | Lumen at 1080p on a 2070 is **unmeasured** in any source I found [22]. Epic warns that the Linux Vulkan backend "is not friendly to low amounts of VRAM" [23] | **Unverified** |
| Linux editor | Native, already installed | Linux downloads exist [18][23]. Users report a "janky" editor and trouble installing Fab content on Linux [24] | Supported distributions not checked (**Unverified**) |
| Licence | MIT, free, no royalty | 5% royalty on lifetime gross above $1 million per product. Epic Games Store sales are royalty-free [25] | Personal is free below $200,000 revenue and funding. Pro costs $2,310 per seat per year [19][26] |
| Agent fit | Scenes (`.tscn`) and GDScript are plain text. Tests run headless with GUT or gdUnit4 [27]. Proven in the owner's own Lantern Keeper setup | C++ is text, but Blueprints and most assets are binary `.uasset` files. One forum user says Claude Code "can not modify or create Unreal binary files" [28]. An **experimental** MCP plugin for AI tools arrived in 5.8 [18] | C# and YAML scenes are text (**Unverified** for agent use here) |
| Disk and builds | About 1 GB. Fast startup | About 60 GB unpacked for UE 5.0 (2022 figure) [29]. A source build needed about 100 GB more [24]. C++ rebuilds are slow (**judgement**) | Medium (**Unverified**) |
| Animation | Retargeting via BoneMap and SkeletonProfileHumanoid [30]. AnimationTree blend trees, root motion | The best tools here: Control Rig, IK retargeting, new 5.8 animation tools [18] | Mecanim (mature) |
| Navigation and crowds | NavigationServer3D, agents with avoidance [3] | Recast navmesh, Mass crowds, AnimToTexture plugin for vertex-animated crowds [31] | NavMesh, DOTS (**Unverified**) |
| Learning cost for the owner | Lowest. Same editor, language and test harness as now | High. New editor, C++ and Blueprint split, new build system | Medium-high. New editor and C# |

Others (Bevy, O3DE, Stride, Flax) were not researched in depth. **Judgement:** none beats Godot on agent fit or Unreal on graphics.

### Fact vs. judgement

- **Facts (cited):** licences, versions, the Linux VRAM warning, binary Blueprints, the MCP plugin being experimental, Godot volumetric fog being Forward+ only.
- **Judgement:** Unreal has the higher visual ceiling. But on this machine (8 GB VRAM, about 95 GB free disk, Arch) with agents doing most of the work, its costs land on the slowest part of the loop: build, edit binary assets, test.

### Recommendation

**Godot 4.7.2, Forward+ renderer.** Stay on 4.7.2 until 4.8 is stable and the add-ons you use support it.

**Main reason against:** a lower 3D ceiling, and crowd animation is weaker than Unreal's. Forum and GitHub reports show skeleton updates costing a lot of CPU (§7). If the 150-enemy test (milestone M0) fails badly and the vertex-animation workaround also fails, reopen this decision.

**What this means for us.** Keep Godot. Make the first task a measured 3D stress test, not a feature. If Unreal is ever reconsidered, the deciding facts are disk space, VRAM, and how much of the game agents can edit as text.

---

## 3. Where characters, monsters and animations come from

### Routes compared

| Route | Licence (commercial use) | Cost | Quality ceiling | Style consistency | Legal risk |
|---|---|---|---|---|---|
| **Kenney** | CC0, no attribution needed [32] | Free | Low (simple, toy-like) | High within Kenney | None |
| **KayKit** (Kay Lousberg) | CC0. Asks that you don't resell unmodified copies [33] | Free. "Extra" tier $7.95 [33] | Low-medium, chunky stylised | High within KayKit | None |
| **Quaternius** | CC0 [34][35] | Free. Source files about $14.99 on itch [35] | Medium, clean stylised | High within Quaternius | None |
| **Synty** (POLYGON) | One-time licence: worldwide, not limited by engine [36]. The Pass licence covers development "while your subscription plan is active" [36] | Synty Pass $30 a month billed yearly, or $40 a month (3-month minimum) [37]. POLYGON Dark Fantasy $199.99 on the Unity store [38] | Medium, low-poly stylised | High. One studio, one look | Low. Official support is Unity and Unreal only, so Godot imports may need fixing [36]. Generative-AI use needs a custom licence [37] |
| **Fab** (Epic) | Standard Licence allows use in any engine [39][40]. Personal tier if under $100,000 revenue in the last 12 months [39] | Publisher sets the price. Typical packs $20–$300 (**estimate**) | Up to high realism | Low if you mix sellers | Low. Read each listing |
| **Unity Asset Store** | Usable in other engines if you follow the store EULA [41] | Varies | Up to high | Low if you mix | Low. Read each listing |
| **Mixamo** (Adobe) | Royalty-free in commercial games. No redistribution of raw files. No machine-learning training [42] | Free, needs an Adobe ID | Good mocap for humanoids | High (one rig) | Low. Auto-rigging only works on two-legged humanoids [42] |
| **Quaternius Universal Animation Library 1 and 2** | CC0 [35] | Free | Good, 120+ clips on a humanoid rig, including melee combos in UAL 2 [35] | High | None |
| **AI 3D generation** | Meshy: paid plans give full commercial use, free plan is CC BY 4.0 [43]. Tripo: commercial use only on paid plans [44]. Rodin: commercial terms for its Creator tier unclear [45] | About $20–30 a month (table in §9) | Medium for static props. Low-medium for animated characters | Low. Each output drifts | Medium (see below) |
| **Blender** (edit or make) | Free, GPL tool. Your output is yours | Free plus time | As high as the skill | You control it | None |

### AI 3D generation in detail

- **Quality.** Generators make one-piece meshes. Their topology is "hit or miss" for characters that bend [46]. A November 2026 guide says hero assets and animated characters "usually need retopology, UV and texture review, rigging… LODs and target-engine testing" [46]. Research rigs from generators can still have "missing joints, spurious branches" [46].
- **Rigging.** Meshy's web app lists rigging and preset animation at 0 credits. Extra clips need a paid plan [43]. Tripo also offers auto-rigging [44]. Both work best on humanoids (**judgement**, in line with Mixamo's limits). Four-legged or many-limbed monsters will need manual rigging.
- **Running locally on 8 GB.** TRELLIS.2 (MIT licence) needs at least 24 GB, so no [47]. Hunyuan3D-2mini shape-only generation reportedly fits in about 5–8 GB with low-VRAM mode [48]. Texturing needs much more (**Unverified** figures of 21–29 GB). Hunyuan's licence **does not apply in the EU, UK or South Korea** [49]. So: shapes only, locally, untextured. This needs a Python and model download that I have not tested.
- **Legal position (US, not legal advice).** The US Copyright Office says purely AI-generated material is not protected by copyright. Prompts alone do not make you the author. Human edits, selection and arrangement can be protected [50]. In practice, others could copy a raw AI model and you could not stop them, but heavy Blender edits help. Steam requires disclosure of pre-generated AI content that players see. Tools used behind the scenes are exempt [2].

### Blender and what an agent can do headless

Blender is not installed. The current manual is for Blender 5.3 [51]. Blender runs without a window (`-b`, `--background`) and runs Python scripts from the command line [51]. **Judgement**, based on the API: an agent can script batch import and export (glTF/FBX), bone renaming to Godot's humanoid profile, decimation and LODs, tint variants, weapon and helm sockets, vertex-animation baking with an add-on such as OpenVAT [52], and item icon renders. An agent **cannot** reliably sculpt, retopologise by eye, or judge whether a model looks good. That needs a human eye on renders.

### Which mix gives "pretty good graphics" for least risk

1. **Grey-box:** Kenney, KayKit or Quaternius models with Quaternius and Mixamo animations. $0.
2. **First playable:** **one** stylised family for everything (Synty, or Quaternius plus KayKit). Do not mix styles. The lighting, fog and effects do the heavy lifting (§4).
3. **AI 3D only for static props and one-off monster drafts.** Run each through a Blender script, check it by eye, and log it for the Steam disclosure.
4. **Commission later**, only for the hero classes, once the game has proved itself (**judgement**; prices not researched).

**What this means for us.** CC0 kits cover the grey-box, and Mixamo plus Quaternius cover most humanoid animation. Pay for one style family after the look test. Treat AI 3D as a draft tool.

---

## 4. Art direction that hides a small budget

**Why Rimeblood helps.** A black sky hides the horizon, so there is no distant scenery to build. Bright snow makes red blood and orange fire stand out. Firelight means small pools of light, so models outside them need little detail. The Whiteout blizzard is mostly fog and particles, which are cheap (**judgement**).

**Why it can hurt.** Snow everywhere looks the same (the pitch already flags this). Night plus fog hurts readability: enemies must show against the dark with rim light, emissive eyes or outlines. Volumetric fog costs GPU time and only works in the Forward+ renderer [20].

### Stylised vs. realistic

| | Stylised (chunky shapes, painted or gradient textures) | Realistic (scanned textures, PBR detail) |
|---|---|---|
| Asset cost | Low. Free and cheap kits exist (§3) | High. Every surface needs real detail |
| Consistency | Easy within one kit | Hard. Mixed scans clash |
| Hides AI or kit flaws | Yes, mostly | No. Flaws show |
| Ages well | Yes (**judgement**) | Dates fast |
| Fits "pretty good graphics" | Yes, if the lighting is strong | Yes, but out of budget |

**Recommendation: stylised models, moody lighting.** Spend effort on lighting, fog, snow shaders, fire and blood effects, and post-processing (colour grading, bloom, vignette). These are mostly code and shader work, which agents can do. They are also where Rimeblood's identity lives.

**Camera distance.** At a high ARPG zoom, a hero is maybe 100–200 pixels tall at 1080p (**estimate**). Faces, fingers and texture detail are invisible. What reads is the silhouette, colour and motion. So: low-poly characters with strong shapes, bright weapon effects, and clear hit reactions beat high-detail models.

**What this means for us.** Build one "beautiful room" early: snow, a fire, fog, a few monsters and blood on snow. If that room looks good with free models, the art route works. If not, more expensive models will not fix it.

---

## 5. Gear on the character

D2-style equipment is central, so the hero must show what he wears. The options:

| Option | What changes on screen | Work per item | Work across 3 classes (estimate) | Risk |
|---|---|---|---|---|
| **A. Icon only** | Nothing on the body | 1 icon | Lowest | Loses the D2 feel the owner loves |
| **B. Attachments** (weapon, shield or off-hand, helm, shoulders) | Rigid meshes on bone sockets | 1 mesh each, shared by all classes | About 40–60 meshes for 30 bases (**estimate**) | Low. No skinning per item |
| **C. Material and tint swaps** | Chest, legs and gloves change colour or texture by tier and rarity | 1 material each | About 10–20 materials | Low. Looks samey up close |
| **D. Full modular body parts** (torso, legs, arms, boots as swappable skinned pieces) | Real armour sets | 4–6 skinned pieces per look, per body type | Several hundred pieces for 3 classes (**estimate**) | High. Clipping and weight fixes. Every set multiplies |

Option D is proven in kits: Quaternius' fantasy outfits make 12 outfits from 62 CC0 parts on one shared rig [34], and Synty includes a modular character tool [37]. So D is possible later, if you stay with one kit's rig.

**Recommendation.**
- **First playable: B + C.** Weapons, off-hands and helms as attachments. Chest armour as a tint or material swap by tier. Uniques and sets get a glow or particle trim. In 3D, weapons work with any animation, so this is cheaper than the 2D version, where each weapon meant redrawing sprites.
- **Later: D for set items and uniques only**, built from one kit's modular parts, on one shared body rig per class.

**What this means for us.** Store in each item base which **visual slot** it uses and its **mesh or material id**, from day one. Then upgrading from B + C to D later is an art task, not a code change.

---

## 6. World building in 3D

| Approach | How | Fit for Rimeblood |
|---|---|---|
| **Modular kit levels** | Snap-together walls, floors and rocks on a grid. Godot's GridMap or placed scenes | Towns, strongholds, Thaw Barrows, the Ice Mine |
| **Terrain** | Heightmap terrain with painted textures | Drift Road, Blackpine Wood, the Weeping Falls |
| **Hand-built overworld** | Kit and terrain placed by hand, with a fixed level per area (systems brief §6, structure A) | The campaign region |
| **Generated dungeons** | Prefab rooms joined by a generator, with a navmesh baked after | Ice Core caves (endgame), cellars |

Godot 4.7 adds CSG auto-smoothing and vertex snapping, useful for grey-boxing [21]. Pathfinding runs through NavigationServer3D [3].

### Tools for Godot (checked on GitHub 2026-11-28)

| Tool | What | Licence | Latest release | Godot version stated |
|---|---|---|---|---|
| **Terrain3D** (TokisanGames) | Heightmap terrain, painting, instanced foliage | MIT | v1.1.0-stable, 2026-10-30 | "Supports Godot 4.5–4.8+" [53] |
| **SimpleDungeons** (majikayogames) | Generated 3D dungeons from your own prefab rooms | CC0 | No tagged releases. Last push 2025-04-02 | "Godot 4" only. **No minor version stated** [54] |
| **Gaea** | Graph-based procedural generation (2D/3D renderers) | MIT | v2.0.0-beta6, 2026-03-24 | Updated to 4.6 per changelog. **4.7 not stated** [55] |
| **MDunGen** | Dungeon generator | MIT | No release found. Last push 2026-06-22 | **Not checked** [56] |
| **Godot VAT plugin** (antzGames) | Vertex-animation crowds on MultiMesh | MIT | Not checked | **Not checked** [52] |

**No tool above states 4.7.2 specifically.** Terrain3D's range covers 4.7.

**What this means for us.** Hand-build the first region from one modular kit plus Terrain3D. Write the dungeon generator ourselves (it is small, and the Ice Core caves are the endgame). Use SimpleDungeons as a reference, not a dependency. Snow regions need distinct landmarks and palettes per zone: pine, coast, bog, glacier.

---

## 7. Performance budget

### What is known (cited)

- **Skeleton cost in Godot is CPU-heavy.** One forum user got about 50 animated characters on screen, or 200+ after switching off distant AnimationPlayers themselves (Godot 4.2–4.3, hardware not stated) [57].
- A GitHub issue measured over 30 ms of CPU frame time with skeletons, against 3 ms for the same scene without them (4.3 beta 1) [58].
- Another issue reports that hidden skeletons still cost CPU while moving [59].
- 1,024 copies with AnimationPlayer and AnimationTree raised process time from 16 ms to 25–30 ms [60].
- These reports predate 4.7 (**Unverified** whether 4.7 improved this).
- **Vertex animation textures (VAT)** bake animations into a texture, so one draw call can animate thousands of instances. Godot's docs include an "animating thousands of fish" tutorial with MultiMesh [61]. Community VAT plugins exist [52]. Limits: no blending between very different animations, and texture size grows with vertex count [52].
- Unreal has an official AnimToTexture plugin for the same trick, used for City Sample's crowds [31].

### What an RTX 2070 can hold (estimate, not measured)

| Item | Budget at 1080p, 60 fps (**estimate**) |
|---|---|
| Fully skinned enemies (AnimationPlayer, 30–50 bones, under 5k triangles) | 40–80 near the player |
| VAT or "impostor" enemies (MultiMesh) | Hundreds further out |
| Lights casting shadows | A handful. Fire elsewhere uses unshadowed lights or emissive glow |
| Volumetric fog | One global setting. Turn it down at 1440p |
| GPU particles | Thousands of particles in total, kept short-lived |

**The trick most likely to work (judgement):** a **two-tier crowd**. Monsters near the player or in combat use real skeletons. Monsters far away, or in big trash packs, use VAT on MultiMesh. Swap them as they cross a distance. Add animation LOD: far skeletons update every 2nd or 4th frame [57]. Keep trash monsters on AnimationPlayer without AnimationTree. Give them few bones and shared animation libraries.

### The M0 stress test (pass/fail on the owner's machine)

- 150 enemies chasing the player on a navmesh, with 100 skinned and 50 VAT.
- One fire light, volumetric fog and snow particles.
- **Pass:** 60 fps at 1080p, frame time under 16.6 ms, measured with Godot's profiler.
- **Stretch:** 1440p at 60 fps with lower fog quality.

**What this means for us.** This is the biggest technical risk, and it can be tested in about a week with free models. Do it first. Design packs so the crowd can be "big but simple". D2 and PoE packs are many copies of the same monster, which suits instancing.

---

## 8. Scope and plan shape

### The 3D first playable (re-sized from the systems brief §7)

| | 2D plan (systems brief) | **3D plan** | Why |
|---|---|---|---|
| Class | 1 class, 12–15 skills | **1 class (Emberkeeper), 8–10 skills**, movement skill and dodge | Each skill needs animation and effect work |
| Region | Town, 3 zones, 2 dungeons, 1 stronghold | **Small town, 2 outdoor zones, 1 generated dungeon (Thaw Barrows), Frostgate Mill stronghold** | Kit levels take more work than tiles |
| Bosses | Mini-boss and act boss | **Same**: Sledge-Hound and Skarrow Hollowbelly | The owner's playtests: bosses must fight |
| Monsters | 6–8 families | **4–5 families**, with tint, scale and effect variants for champions and uniques | Each family needs a rig and animations |
| Items | 30 bases, 60 affixes, 8 uniques, sets, 10 runes, 4 runewords | **Unchanged**: 10 Cinders, 4 Forgings, Frozen drops | Data is cheap in any engine |
| Visible gear | Weapon only | **Weapon, off-hand and helm attachments, plus armour tint** | Cheaper in 3D than 2D |
| Rotation | Terror rotation | **The Whiteout on one zone** | Fog and particles: cheap and on theme |
| Input | Gamepad first, R3 lock | **Same** | |

**Why the Emberkeeper first (judgement).** Casting is simpler to animate than melee combos. Her fire tests the look, her area skills test dense packs, and the Leechwright can reuse her animations.

### Milestones (in order, no dates)

| # | Milestone | Proves | Art spend |
|---|---|---|---|
| M0 | **Engine spike:** camera, click and stick movement on a navmesh, the 150-enemy stress test, headless tests running in the existing harness | Godot 3D holds on this machine. Agents can work in it | $0 |
| M1 | **Grey-box combat and loot slice:** 3 skills, 2 monster types, R3 lock, drops, grid inventory, potions, one attachment slot | The game is fun before art | $0 (CC0) |
| M2 | **Look test, "one beautiful room":** snow, fire, fog, blood, post-processing; owner judges screenshots | Lighting carries the style | $0 |
| M3 | **Art route trial:** one paid pack (if approved) and one AI-generated prop run through the Blender script into Godot | The pipeline works end to end | Owner's choice |
| M4 | **First playable content** (table above) | A full loop | Within the approved budget |
| M5 | **Endgame:** Ice Core caves generator, world tier 2 | Endless replay | Small |

### What the owner must decide

1. **Engine:** Godot (recommended) or Unreal.
2. **Art style:** stylised (recommended) or realistic.
3. **Spending limit** for M3–M4, and which subscriptions, if any.
4. **Install Blender** (a free package on Arch) so agents can script the asset pipeline.
5. **AI-made art in the shipped game:** allowed with Steam disclosure, or placeholders only.
6. **Camera:** fixed angle (recommended, cheaper art) or rotatable.
7. **First class:** Emberkeeper (recommended) or another.

**What this means for us.** No money is needed until after M2. By then the owner has seen 150 enemies running and the look with free art, so spending decisions are cheap to get right.

---

## 9. Costs (for decision only; nothing to be bought)

Prices checked 2026-11-28 in USD before tax, unless noted. Vendors change prices often.

| Item | Price | Notes | Source |
|---|---|---|---|
| **Godot** | $0 | MIT, no royalty | [16] |
| **Unreal Engine** | $0 up front. 5% of lifetime gross above $1M per product | Epic Games Store revenue is royalty-free. Seats ($1,850) only for non-game companies over $1M | [25] |
| **Unity Personal / Pro** | Free below $200k / $2,310 per seat per year | Pro rose from $2,200 on 2026-01-12 | [19][26] |
| **Blender** | $0 | Not installed | [51] |
| **Kenney, KayKit, Quaternius** | $0 (KayKit Extra $7.95, Quaternius source about $14.99) | CC0 | [32][33][35] |
| **Mixamo** | $0 | Needs an Adobe ID | [42] |
| **Synty Pass** | $30 a month billed yearly ($360), or $40 a month for at least 3 months | Whole library, 5 seats. Pass licence tied to an active plan | [37] |
| **Synty single pack** (e.g. POLYGON Dark Fantasy) | $199.99 (Unity Asset Store listing) | One-time licence, any engine | [36][38] |
| **Fab packs** | Publisher-set, $0–$1,500 price grid | Personal tier if under $100k revenue | [39] |
| **Meshy** | Free (100 credits, CC BY) / Pro $20 / Premium $40 / Ultra $100 a month | Pro is about 1,000 credits a month | [43][62] |
| **Tripo** | Pro $20 a month billed yearly ($240 up front) / Max $90 a month | Free plan not for commercial use | [44][62] |
| **Rodin (Hyper3D)** | Creator $30 a month or $280 a year / Business $120 a month | Commercial terms for Creator are unclear | [45] |
| **Hunyuan3D** | Open weights free (territory limits) / cloud API about $15 per 1,000 credits | API price from a reseller's comparison | [49][62] |
| **Cascadeur** (animation tool) | Indie under $100k revenue. Price **Unverified** ($8–19 a month in conflicting sources) | Linux support is officially Ubuntu only, not Arch | [63] |
| **Steam Direct fee** | $100 per game (**not checked today**) | Needed only to publish | — |

**Likely envelope (estimate):** $0 through M2. About $200–600 for M3–M4: one Synty pack or a year of the Pass, plus 1–3 months of one AI 3D tool. Engine costs start only above $1 million lifetime gross (Unreal royalty) or $200,000 a year (Unity Pro seats). Godot has none.

**What this means for us.** The money question can wait until after the look test, and the likely first spend is small.

---

## Unverified or weak points

- D4 and PoE engines (believed in-house). Team sizes for Last Epoch, Hell Clock, PoE 2. Reality Break's engine.
- RTX 2070 frame rates for Godot 4.7 3D and for Unreal Lumen. **No benchmark found**; §7 numbers are estimates.
- Whether Godot 4.7 improved skeleton CPU cost over the 4.2–4.3 reports.
- Unity's supported Linux distributions and agent fit.
- Unreal's current Linux disk needs (the 60 GB figure is from 2022).
- Synty Pass: whether a shipped game may keep using assets after the subscription ends. The text says the licence covers development "while your subscription plan is active". Read the full licence before relying on the Pass for a release.
- Tripo's free plan: one source calls it "non-commercial under CC BY 4.0", which contradicts CC BY's normal terms. Rodin's Creator commercial licence.
- Hunyuan3D VRAM figures. Mixamo terms (from search summaries; Adobe page returned 403).
- Godot add-on versions marked "not stated" or "not checked" in §6. Steam's $100 fee.

---

## Sources

1. Kotaku, D4 credits: https://kotaku.com/diablo-4-credits-staff-blizzard-large-assassin-s-creed-1850629620 ; role breakdown via eXputer: https://exputer.com/news/games/diablo-4-credits-community/
2. PC Gamer, Steam AI disclosure update (Jan 2026): https://www.pcgamer.com/software/ai/steam-updates-ai-disclosure-form-to-specify-that-its-focused-on-ai-generated-content-that-is-consumed-by-players-not-efficiency-tools-used-behind-the-scenes/
3. Godot 4.7 docs, Using NavigationAgents: https://docs.godotengine.org/en/4.7/tutorials/navigation/navigation_using_navigationagents.html
4. Wikipedia, Grinding Gear Games: https://en.wikipedia.org/wiki/Grinding_Gear_Games
5. PoE forum (GGG staff history): https://th.pathofexile.com/forum/view-thread/731
6. Wikipedia, Last Epoch: https://en.wikipedia.org/wiki/Last_Epoch
7. Game Developer, Krafton acquires EHG: https://www.gamedeveloper.com/press-release/krafton-acquires-eleventh-hour-games-creators-of-last-epoch ; $96M figure: https://www.aol.com/subnautica-2-publisher-krafton-acquires-155013539.html
8. Wikipedia, Torchlight: https://en.wikipedia.org/wiki/Torchlight ; The Escapist / Gamasutra figures via search
9. Crate Entertainment: https://en.wikipedia.org/wiki/Crate_Entertainment ; https://forums.crateentertainment.com/t/10-years-ago-today/151865
10. Reality Break: https://store.steampowered.com/app/1473060/ ; https://www.pcgamesn.com/reality-break/steam ; AMA quote via https://reddit.sudovanilla.org/1ime8p2
11. Soulstone Survivors: https://gamespress.com/Million-selling-Soulstone-Survivors-coming-to-Consoles-in-2025-Demo-Ou ; https://www.gamersheroes.com/features/soulstone-survivors-interview-game-smithings-allan-smith-talks-community-unity-engine-and-snow-covered-trees/
12. Halls of Torment: https://godotengine.org/showcase/halls-of-torment/ ; https://www.gamedeveloper.com/press-release/halls-of-torment-will-release-its-1-0-version-on-steam-this-september-24 ; https://80.lv/articles/halls-of-torment-a-survival-roguelite-with-90s-visual-style/
13. Hell Clock: https://steamdb.info/app/1782460/charts ; https://www.pcgamer.com/games/rpg/hell-clock-explores-brazils-blood-soaked-history-in-diablo-like-arpg-style
14. Road to Vostok port: https://80.lv/articles/this-upcoming-survival-shooter-game-switches-from-unity-to-godot
15. GamingOnLinux, Road to Vostok (Apr 2026): https://gamingonlinux.com/2026/04/road-to-vostok-is-an-incredibly-impressive-solo-developed-hardcore-survival-shooter
16. Godot GitHub releases (4.7.2-stable, 2026-08-18), checked via API: https://github.com/godotengine/godot/releases
17. Godot 4.8 beta 4: https://godotengine.org/article/dev-snapshot-godot-4-8-beta-4/
18. GameFromScratch, UE 5.8 released: https://gamefromscratch.com/unreal-engine-5-8-released/ ; Epic: https://www.unrealengine.com/news/unreal-engine-5-8-is-now-available
19. Unity pricing changes: https://unity.com/products/pricing-updates ; 80.lv: https://80.lv/articles/unity-announces-its-upcoming-2026-price-changes
20. Godot 4.7 docs, Volumetric fog: https://docs.godotengine.org/en/4.7/tutorials/3d/volumetric_fog.html
21. Godot 4.7 release page: https://godotengine.org/releases/4.7/
22. UE forum, Very low FPS (2070 anecdote): https://forums.unrealengine.com/t/very-low-fps/231691
23. Epic, Linux development quickstart: https://dev.epicgames.com/documentation/unreal-engine/linux-development-quickstart-for-unreal-engine
24. UE forums: https://forums.unrealengine.com/t/proper-linux-support/2733016 ; https://forums.unrealengine.com/t/compiling-ue-5-in-linux-causing-existential-memory-problems/510680
25. Unreal EULA: https://www.unrealengine.com/en-US/eula ; pricing update: https://www.unrealengine.com/blog/we-are-updating-unreal-engine-twinmotion-and-realitycapture-pricing-in-late-april ; Epic Store royalty-free: https://www.unrealengine.com/enterprise
26. Unity, Runtime Fee cancelled and $200k Personal cap: https://unity.com/blog/unity-is-canceling-the-runtime-fee
27. GUT command line: https://gut.readthedocs.io/en/latest/Command-Line.html
28. UE forum, binary assets and AI tools: https://forums.unrealengine.com/t/saving-unreal-binary-file-assets-as-json-files/2713940 ; https://forums.unrealengine.com/t/pain-of-unreal-engine-binary-assets/24394
29. Genbeta, UE5 Linux binaries (2022): https://www.genbeta.com/linux/puedes-descargar-ejecutables-unreal-engine-5-para-linux-paso-adelante-para-creadores-videojuegos-este
30. Godot 4.7 docs, Retargeting 3D skeletons: https://docs.godotengine.org/en/4.7/tutorials/assets_pipeline/retargeting_3d_skeletons.html
31. Epic, AnimToTexture API: https://dev.epicgames.com/documentation/unreal-engine/API/Plugins/AnimToTextureEditor ; community tutorial: https://forums.unrealengine.com/t/community-tutorial-animtotexture-plugin-how-to-use-it-to-make-vertex-animation-textures-for-crowds/746648
32. Kenney support (CC0): https://kenney.nl/support
33. KayKit Adventurers: https://kaylousberg.itch.io/kaykit-adventurers ; Skeletons: https://kaylousberg.itch.io/kaykit-skeletons
34. Quaternius Modular Character Outfits – Fantasy: https://quaternius.com/packs/modularcharacteroutfitsfantasy.html
35. Quaternius Universal Animation Library: https://quaternius.com/packs/universalanimationlibrary.html ; UAL 2: https://quaternius.com/packs/universalanimationlibrary2.html ; itch: https://quaternius.itch.io/universal-animation-library
36. Synty licences: https://syntystore.com/pages/one-time-purchase-licence ; https://syntystore.com/pages/standard-subscription-licence ; FAQ: https://syntystore.com/community/faq
37. Synty Pass page: https://syntystore.com/products/syntypass
38. POLYGON Dark Fantasy (Unity Asset Store): https://assetstore.unity.com/packages/3d/environments/fantasy/polygon-dark-fantasy-low-poly-3d-art-by-synty-264560
39. Fab docs, licences and pricing: https://dev.epicgames.com/documentation/en-us/fab/licenses-and-pricing-in-fab
40. Epic blog, Fab launch (any engine): https://www.unrealengine.com/blog/fab-epics-new-unified-content-marketplace-launches-today ; Fab AI info: https://www.fab.com/o/ai-info
41. Unity support, Asset Store assets in other engines: https://support.unity.com/hc/en-us/articles/34387186019988-Can-I-use-assets-from-the-Asset-Store-with-other-engines
42. Adobe Mixamo FAQ (403 when fetched; read via search summary): https://helpx.adobe.com/creative-cloud/faq/mixamo-faq.html ; Adobe community FAQ: https://community.adobe.com/t5/mixamo-discussions/mixamo-faq-licensing-royalties-ownership-eula-and-tos/td-p/13234775
43. Meshy docs, pricing and licensing: https://docs.meshy.ai/en/webapp/pricing
44. Tripo licence guide: https://www.tripo3d.ai/game-development/3d-assets-license-game-development ; pricing (403 when fetched): https://www.tripo3d.ai/pricing
45. Hyper3D, plan prices: https://hyper3d.ai/help/articles/how-much-do-hyper3d-plans-cost
46. 3D AI Studio, game-ready AI models (vendor): https://www.3daistudio.com/3d-generator-ai-comparison-alternatives-guide/can-ai-generate-game-ready-3d-models ; Rigel3D paper: https://arxiv.org/pdf/2605.13129 ; https://www.creatuneagency.com/en/blog/ai-concept-to-game-ready-3d-character/
47. TRELLIS.2 model card: https://huggingface.co/microsoft/TRELLIS.2-4B
48. Hunyuan3D-2mini: https://huggingface.co/tencent/Hunyuan3D-2mini ; GitHub: https://github.com/Tencent/Hunyuan3D-2 ; ComfyUI: https://docs.comfy.org/tutorials/3d/hunyuan3D-2
49. Hunyuan3D 2.1 README and licence: https://huggingface.co/tencent/Hunyuan3D-2.1/blob/main/README.md ; https://github.com/Tencent-Hunyuan/Hunyuan3D-2.1/blob/main/LICENSE
50. US Copyright Office, AI report Part 2: https://www.copyright.gov/newsnet/2025/1060.html
51. Blender 5.3 manual, command-line arguments: https://docs.blender.org/manual/en/latest/advanced/command_line/arguments.html
52. Godot VAT plugin: https://github.com/antzgames/godot_vertex_animation_textures_plugin ; OpenVAT for Godot: https://forum.godotengine.org/t/openvat-for-godot-animated-multimeshinstance3d-using-vertex-animation-textures/139440 ; OpenVAT (Blender): https://extensions.blender.org/add-ons/openvat/
53. Terrain3D releases: https://github.com/TokisanGames/Terrain3D/releases
54. SimpleDungeons: https://github.com/majikayogames/SimpleDungeons
55. Gaea: https://github.com/gaea-godot/gaea
56. MDunGen: https://github.com/MuNgLo/MDunGen
57. Godot forum, crowds of rigged characters (content read via search summary; page body did not load): https://forum.godotengine.org/t/performance-of-crowds-of-animated-rigged-characters-in-3d/130409
58. Godot issue #93568: https://github.com/godotengine/godot/issues/93568
59. Godot issue #108997: https://github.com/godotengine/godot/issues/108997
60. Godot issue #92693: https://github.com/godotengine/godot/issues/92693
61. Godot docs, animating thousands of fish: https://docs.godotengine.org/en/4.4/tutorials/performance/vertex_animation/animating_thousands_of_fish.html
62. 3D AI Studio price comparison, checked 2026-11-01 (a reseller, so biased): https://www.3daistudio.com/3d-generator-ai-comparison-alternatives-guide/ai-3d-generator-pricing-compared
63. Cascadeur plans: https://cascadeur.com/plans ; education FAQ (Linux): https://cascadeur.com/education
