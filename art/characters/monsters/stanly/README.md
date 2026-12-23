# Stanly art

The existing user-provided `stanly.png` is 140 x 140 with four 70 x 70 frames in a 2 x 2 layout. Its PNG bytes are preserved. `stanly_sprite_frames.tres` references the four quadrants without copying or rewriting the image; looping `idle` plays at 5 FPS. World, battle, friendly presentation and lightweight illusions share this resource.

Put additional PNGs in this folder. Open the SpriteFrames resource in Godot, select idle, and add textures or use Add frames from a sprite sheet. Determine grid dimensions from each supplied sheet. Add other named animations if desired; idle alone works. Edit timing/frame order directly in the resource. Do not modify source PNGs merely to change presentation scale.
