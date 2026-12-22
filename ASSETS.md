# Art, audio and story

The source code is under the PolyForm Noncommercial License 1.0.0 ([LICENSE](LICENSE)). The game's art, audio and
story are not: they are copyright 2026 Tim Carey, all rights reserved.

## What is all rights reserved
- **Art:** the models, textures, images, icons, UI art and cursors in `assets/art/`, `assets/ui/` and anything else in
  `assets/` made for this game, by hand, by script or with AI tools. The scripts that make them (`tools/art/`) are code
  and are under the licence; what they make is not.
- **Audio:** the sounds and voice lines made for this game.
- **Story:** the world, its characters and names, its lore and every line of shown text: `docs/story/`, `strings/`,
  `data/quests/` and the item, place and skill names.

## What you may do with them
- Read them, build the game from this repository, and play it.
- Share a build you made with friends, free of charge and for no commercial purpose, as long as the art, audio and
  story stay inside the game.
- You may not take the art, audio or story out of the game, use them in another project, or redistribute them on their
  own, and nothing here lets you sell the game or anything made from it.

## Third-party files
Some files in `assets/` are not Tim Carey's: free assets from other authors, each under its own licence (CC0 1.0 so
far), with its licence file beside it. [assets/CREDITS.md](assets/CREDITS.md) lists every one, and those terms apply to
those files instead of this note. AI-made files are listed in [assets/AI_ASSETS.md](assets/AI_ASSETS.md).

## Mixamo animations are not included
Nineteen of the hero's and Skarrow's animations come from Adobe Mixamo, whose terms let a game use them but not
redistribute the files, so this repository carries none of them. Without them the game plays stand-ins of the same
length and every rule and timing is the same. To use the real ones, download them yourself from
[mixamo.com](https://www.mixamo.com) with your own free Adobe ID, under Mixamo's terms, and build them in:

```
tools/setup_mixamo.sh --list   # what to download and where to save it
tools/setup_mixamo.sh          # build them into assets/local/mixamo/ (git-ignored; needs Blender)
```

Never commit `assets/local/` or share the downloaded Mixamo files.
