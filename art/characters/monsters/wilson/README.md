# Wilson sprites

Wilson currently reuses the existing adult worker texture as a temporary visual. No new PNG was generated.

Replace `wilson_sprite_frames.tres` with your Wilson frames, keeping `idle_down` or updating the scene/EnemyDefinition animation exports. Both `scenes/world/chapter1/wilson.tscn` and `data/enemies/wilson.tres` point here. Keep the adult feet pivot and native scale; adjust art only, not interaction/collision roots. Battle music is optional: put your track in `audio/music/battle/` and assign Wilson's EnemyDefinition Presentation > Battle Music.
