# Renz - supplied Minotaur art

The existing `renz.png` is 140x140, with four 70x70 frames arranged 2x2. Its bytes are preserved. `renz_sprite_frames.tres` references those quadrants as looping idle at 5 FPS. World, battle/friendly, training entrance and the one battle actor share the resource.

Put additional PNGs in this folder. Open the SpriteFrames resource in Godot and edit idle frame order/timing, or add frames from a supplied sheet using its actual dimensions. Additional charge/impact animations are optional; the presentation works with idle alone. Do not resize or overwrite your PNG to change visual scale.
