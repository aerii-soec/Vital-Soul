# Dialogue portraits

Each file is one transparent pixel-art strip for a single speaker. The squares are
56 × 56 pixels. Keep a fixed head and shoulder position across the row. Leave
the UI frame out of the PNG. Leynard's pointed ears, boar snout, amber eyes and
ivory tusks, for example, should remain identifiable in every pose.

| Column, from the left | 1 | 2 | 3 | 4 | 5 | 6 (optional) |
| --- | --- | --- | --- | --- | --- | --- |
| Pose | neutral | happy | worried | angry | sad | character-specific |

## Changing one line

Open `data/portraits/expressions.json` and find the graph's `id`, then the
line's `id` from `data/dialogue/`. For example, the `before` node in
`first_beat_town_leynard` uses `leynard.worried`. Its following line uses
`leynard.happy`. To use the sixth column on that second line, set its value
to `leynard.wry`. Text, page breaks and translated wording do not select poses.

A reviewed line with no single visible speaker uses `""`. This includes
narration, the collective Party voice, signs, unsigned memories and anonymous
voices. Guide and Guard are test characters with no authored face. Leave them
unillustrated until they have original art. Keep James and his copies alike
to avoid giving away the illusion.

## Adding a speaker

1. Inspect the original front-facing idle frame. Draw the five poses and any
   story-specific sixth pose in a new lowercase `<actor_id>.png` here.
   Import it losslessly without mipmaps. Leave world and battle sprites alone.
2. Add a matching key to `data/portraits/characters.json`. Set `name` for the
   review sheet, `speakers` to the exact aliases used in the source graphs,
   `frames` to the original SpriteFrames resource and, if used, `extra` to the
   sixth pose name. Aliases are for auditing, never for routing conversations.
3. Assign `actor_id.pose` to every relevant node in `expressions.json`,
   including failure, absence and return branches. Review any new text-only
   nodes as well. Distinct residents may share one world SpriteFrames asset.
   Give each one a separately illustrated strip.
4. Import in Godot and run the checks below. The review command needs a
   rendering driver. It saves comparison PNGs under `user://portrait_review/`.

```text
godot --headless --editor --import
godot --headless --fixed-fps 60 -s res://tests/midnight_dialogue_test.gd
godot --rendering-method gl_compatibility -s res://tests/portrait_review.gd
```

The active session supplies the graph and node IDs. The local display looks up
the pose once per presentation and keeps at most four strips. An unavailable
expression uses column one of the same speaker. A missing or unregistered strip
leaves the normal text layout intact. The UI never changes story decisions,
save data or multiplayer messages.
