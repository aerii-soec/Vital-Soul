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

## Art and animation

The additional cells in `clues.png` are 72 pixels square. `devices.png` and
`trials.png` use 64-pixel cells. Each row of `ribbons.png` spans 288 × 32.
`Art.strand` draws one length between two sockets in local space.
`sways.png` has four frames each of leaves, ripples, smoke and flames.
`weather.png` contains mist, airborne leaves, rain highlights and light shafts.
Only visible local surfaces animate. These accents run at 10 Hz or in response
to a story cue, with no network or save writes.

The art resolver checks the old prop path and image dimensions before using
the matching skin in `../props/midnight/`. Original assets, multi-frame
character animations and story murals remain editable. To replace just one
prop, assign a custom texture outside the two legacy prop folders.

## Collision and reach

`scripts/world/room_furnishings.gd` places short fixed bases on world layer 1.
Use the prop's lower edge as the socket. Give interactable furniture its own
body so the Interactor recognizes the surface it is trying to reach. Leave
loose paper, foliage, projected memories and overhead decoration passable.
Authored gates, the bridge and repair obstacles keep their stateful bodies.
For new scenery, check both layers and all four entry slots with
`godot --headless --audio-driver Dummy --fixed-fps 60 -s res://tests/world_scenery_test.gd`.
