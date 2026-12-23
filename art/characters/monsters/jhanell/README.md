# Jhanell sprites and animation

Put Jhanell's PNG sprites or sprite sheet in this folder. `jhanell_sprite_frames.tres` is already connected to her world, battle, and friendly battle presentations.

To add your idle animation in Godot:

1. Open `scenes/world/chapter2/jhanell.tscn` and select **Visual**.
2. Click **Sprite Frames** in the Inspector to open the SpriteFrames editor.
3. Select the existing **idle** animation.
4. Drag in individual PNG frames, or use **Add frames from a Sprite Sheet**, set the sheet's rows/columns, and select your frames in playback order.
5. Set the speed (currently 5 FPS), keep looping enabled, and save the resource to `jhanell_sprite_frames.tres` in this folder.

You can also open the `.tres` directly from Godot's FileSystem dock. The idle animation is intentionally empty until you add your art; the existing procedural placeholder remains visible meanwhile. Adding frames to this one resource updates both world and battle appearances. Keep frames at consistent dimensions and foot alignment; no sprite-sheet size is assumed.

Additional animations can be added to the same resource later. The current presentations play **idle**. Mother of Monsters is Jhanell's role; her species/design remains yours to decide.
