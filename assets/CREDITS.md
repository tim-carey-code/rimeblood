# Third-party assets

M0 rule: **CC0 only**, downloaded with a plain HTTP fetch from the author's official page (no sign-up, no
purchase). Every third-party file in `assets/` needs a row here in the same commit, and its licence file
stays next to it. Placeholders only: none of these is the game's final art.

| Asset (files in the repo) | Author | Source (fetched 2026-11-28) | Licence | Used for |
|---|---|---|---|---|
| KayKit Character Pack: Skeletons 1.0, `Skeleton_Minion.glb` (41 bones, about 4.9k vertices, 95 animations) and its texture `Skeleton_Minion_skeleton_texture.png` (the glb's embedded `skeleton_texture.png`, extracted and renamed by Godot's importer; the same image as upstream `Characters/gltf/skeleton_texture.png`) in [assets/characters/kaykit_skeletons/](characters/kaykit_skeletons/) with [LICENSE.txt](characters/kaykit_skeletons/LICENSE.txt) | Kay Lousberg (KayKit), www.kaylousberg.com | https://github.com/KayKit-Game-Assets/KayKit-Character-Pack-Skeletons-1.0 (the author's official GitHub; file `addons/kaykit_character_pack_skeletons/Characters/gltf/Skeleton_Minion.glb` on branch `main`) | CC0 1.0 | The stress-test enemy (skinned tier) and the source of its baked vertex animation `assets/vat/skeleton_minion_vat.res` |
| Kenney Mini Characters 2.0, `character-female-a.glb`, `character-zombie.glb`, `Textures/colormap.png` (7 bones each) in [assets/characters/kenney_mini/](characters/kenney_mini/) with [License.txt](characters/kenney_mini/License.txt) | Kenney (www.kenney.nl) | https://kenney.nl/assets/mini-characters ("Continue without donating" download, `kenney_mini-characters.zip`, sha256 `add348e9…41bb7`) | CC0 1.0 | Player stand-in; a light-rig enemy (`data/enemies/zombie_light.tres`) for comparing bone counts in the bench |

Generated from the above (not third-party files themselves): `assets/vat/*.res`, written by
`tools/bake_vat.gd` from the models listed here. They are committed on purpose (see `AGENTS.md`, "Baked files").

Downloaded archives are kept outside the repo, in `~/.local/share/openclaw/rimeblood/downloads/`.

Made in this repo (not third-party): `assets/sounds/drop_*.wav`, the placeholder drop sounds, synthesised in
code by `tools/gen_sounds.py` (deterministic; no recordings or samples). Item icons are drawn in code
(`scripts/ui/item_icons.gd`); there are no icon files.
