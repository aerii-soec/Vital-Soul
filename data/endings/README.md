# Ending montage data

`epilogues.json` is a compact list of host-selected beats. Edit dialogue under
`data/dialogue/endings/`. The existing CutsceneDirector still controls dialogue,
fades, waits and synchronization; these files introduce no gameplay rooms.

Fields: `id` (unique), `ending`, `location` (existing room PackedScene), `caption`,
`seconds`, optional `dialogue`, `actor`, `boss_alive`, `boss_dead`, `route`,
`condition` (existing StoryManager condition dictionary), `dim`, `signatures`,
`title`. An `actor` must have a matching `boss_alive` guard. `protagonist: vital`
and `walk: true` are allowed only for ONE SOUL's reconstructed Vital.

The host evaluates conditions once from its campaign, then sends the selected shot
through CutsceneDirector's reliable events/snapshot. Clients display that shot;
they do not consult their own campaign history to select epilogues.

Room sources never enter the scene tree. Only native drawing nodes and a short
allowlist of audited environment scripts are copied into an isolated 640x360
World2D/SubViewport. Gameplay scripts, actors, collisions, cameras and spawners
are excluded. Boss cutouts use their existing editable SpriteFrames, with current
art-script fallbacks where available. Do not add actor sprites as unconditional
room decorations. Most shots cache one render; the short Vital walk renders only
while moving. No new textures, shaders or audio files are generated.

The saved `ending_beat` is the next shot. Reordering data can change a mid-epilogue
resume point; keep IDs/order stable after release. A shot interrupted before its
checkpoint may replay, but final consent and the committed ending never rerun.
