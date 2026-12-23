# Nim art

Keep PNGs in this folder. The supplied `Nim_Moonveil_Empress_70x70 (1).png` is 350x70: five horizontal 70x70 idle cells. The original file is unchanged.

Open `nim_sprite_frames.tres` in Godot's SpriteFrames editor to replace, reorder or add idle frames and adjust FPS. `idle` loops at 5 FPS. For future sheets, select their actual frame dimensions; do not assume 70x70. The world visual and both battle/friendly slots in `data/enemies/nim.tres` use this same editable resource and explicit `idle` name.

Step 25E: `data/enemies/nim.tres` now extends the existing BattleEnemyDefinition schema via `nim_definition.gd`. It is the Neutral-only combat definition, with both battle/friendly frame slots and explicit idle names. HP, scaling, attacks, ACTs and final sequence are editable there. The original five supplied idle frames are unchanged. There are no Pacifist or Genocide combat variants.
