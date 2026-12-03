# Recorded voices

One file per line of dialogue, named by the line's id: `<line id>.ogg` (for example `brannoc_qp_1.ogg`). The ids and
their words are in `strings/talk_en.json`; who says which conversation is `data/quests/talk.json`. The talk panel
(`scripts/ui/talk_panel.gd`) plays a line's file when it exists and is silent when it does not, so lines ship before
voices. A class line, `<id>@<class>`, has its own file.

Short Ogg Vorbis, mono, normalised like the sound bank (`docs/SOUNDS.md`). Who voices whom is Tim's call (the story
bible §11). Nothing is recorded yet.
