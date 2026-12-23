# World scenery

Each floor PNG is a full 640 × 360 room in native game pixels. The camera, player,
doors, props, tile coordinates and collision nodes still belong to the room scene.
To assign a floor, edit `surface()` in `scripts/world/room_scenery.gd`. Paths are
relative to `art/environment` with the extension omitted. Unknown rooms keep their
existing scenery. Four locations use the corresponding battle painting directly.

Only the current room loads its floor. The renderer uses nearest sampling, follows
the original water tiles, and adds contact shadows and local pools of light. Static
canvas commands are retained between changes. The local effect bank caps ambient
cues at five. When adding a room, keep the walkable band and all exits clear.
Preview it in a running scene with the game camera.

`props.png`, `details.png` and `relics.png` are 4 × 4 sheets with 96-pixel cells.
`proscenium.png` has two columns and two rows of 288 × 144 cells. The four frames
show Stanly’s closed and open curtains, Yhuan’s stage and the fractured bridge pit.
The first pixel around a cell is transparent. `scripts/art/room_art.gd` maps the
indices, restores the intended aspect ratio at each socket and keeps base points
fixed. The two gradient resources supply contact shadows, light and edge falloff.

The new paintings and object sheets were created for Vital Soul using OpenAI
image generation, then sliced into game resources with Godot. Existing character
and prop source art stays in its original folders.
