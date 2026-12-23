# Rjay sprite replacement

The initial Rjay presentation references the existing adult courier texture through `rjay_sprite_frames.tres`. Both the world NPC and EnemyDefinition use this independent resource. Replace its frames with your Rjay art, keeping `idle_down` or updating the exported animation names. Keep physics/interaction roots at native scale; adjust only the visual. No PNG or audio was generated.

For BGM, place your track in `audio/music/battle/` and assign `data/enemies/rjay.tres` > Presentation > Battle Music. Unassigned audio remains safe through the existing AudioManager.
