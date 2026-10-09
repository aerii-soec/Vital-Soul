# Playable character artwork

Multiplayer slots automatically use these characters:

| Slot | Character | Animation resource |
| --- | --- | --- |
| 1 (host) | Will | `res://art/characters/playable/will/will_sprite_frames.tres` |
| 2 | Heart | `res://art/characters/playable/heart/heart_sprite_frames.tres` |
| 3 | Mind | `res://art/characters/playable/mind/mind_sprite_frames.tres` |
| 4 | Spark | `res://art/characters/playable/spark/spark_sprite_frames.tres` |

Put transparent PNGs or spritesheets in the corresponding folder. Each `.tres` currently uses placeholder frames, so the characters will look alike until you replace those frames with your artwork. PNG filenames can be anything: the SpriteFrames resource defines their animation mapping; raw images alone cannot specify which cells belong to which animation.

In Godot, edit each character's SpriteFrames resource and replace its frames, keeping these eight names:

```text
idle_up       walk_up
idle_down     walk_down
idle_left     walk_left
idle_right    walk_right
```

Use consistent frame dimensions/pivots, preferably 32×48 as specified in ART_SPEC.md. Idle may be one frame; walking should loop. Keep PNG transparency and nearest filtering. Foot alignment updates from frame height; collision/interaction geometry stays unchanged. Incomplete animation sets fall back to the shared placeholder.

The small PlayableCharacters catalog maps IDs to these resources. The host assigns character IDs by roster slot and includes them in player spawn data. Every client, including late joiners, loads the same ID; remote characters never read the receiving client's profile. Room transitions/save restoration retain existing player instances and their character assignments. All peers must use a build containing the same artwork.

Offline Player instances use SaveManager's existing selected_character preference, default Will. An explicit Player `character_id` can override it for development. This change does not add a selection menu or change gameplay stats, battle Soul identification, campaign identity, multiplayer authority or save versions. Vacated multiplayer slots reuse that slot's character.

Created: `scripts/art/playable_characters.gd` (and Godot UID), the four SpriteFrames resources above and this document.

Modified: `scripts/data/lobby_player.gd`, `scripts/network/network_world.gd`, `scripts/player/player.gd`, `scripts/ui/lobby_player_row.gd`, `scenes/ui/lobby_player_row.tscn`, `docs/ART_SPEC.md`, `docs/ART_ASSET_MANIFEST.md`, and `docs/STEP_16_ART_PIPELINE.md`. Slot-wide sprite tint was removed so production PNG colors render unchanged.

Validation uses editor import and script/scene/resource loading only. No automated tests or gameplay sessions were run; four-instance character appearance and transitions remain manual checks.
