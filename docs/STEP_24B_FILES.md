# Step 24B file inventory

This lists source changes for the Yael milestone only; earlier uncommitted work is preserved. Godot also creates `.gd.uid` sidecars for newly discovered scripts. No project settings, autoload registrations, player debug stats, custom boss artwork, save format or network session manager are changed.

## Created

- `scripts/battle/yael_battle.gd`
- `scripts/battle/yael_patterns.gd`
- `scripts/chapter4/dormancy_region.gd`
- `scripts/chapter4/pulse_delay_control.gd`
- `scripts/chapter4/yael_arc.gd`
- `scripts/chapter4/yael_interactable.gd`
- `scripts/art/dormancy_environment.gd`
- `scripts/art/yael_visual.gd`
- `data/enemies/yael.tres`
- `data/battle/finals/yael.tres`
- `art/characters/monsters/yael/yael_sprite_frames.tres`
- `art/characters/monsters/yael/README.md`
- `scenes/art/yael_visual.tscn`
- `scenes/world/chapter4/yael.tscn`
- `scenes/world/chapter4/pulse_delay_control.tscn`
- `scenes/world/chapter4/stillfall_basin.tscn`
- `scenes/world/chapter4/deferred_causeway.tscn`
- `scenes/world/chapter4/gravity_garden.tscn`
- `scenes/world/chapter4/rest_station.tscn`
- `scenes/world/chapter4/quiet_gravity.tscn`
- `scenes/world/chapter4/yael_hollow.tscn`
- `scenes/world/chapter4/dormant_node.tscn`
- `scenes/world/chapter4/yhuan_approach.tscn`
- `data/dialogue/chapter4/yael/after_alive.json`
- `data/dialogue/chapter4/yael/after_dead.json`
- `data/dialogue/chapter4/yael/analysis.json`
- `data/dialogue/chapter4/yael/analysis_alive.json`
- `data/dialogue/chapter4/yael/approach.json`
- `data/dialogue/chapter4/yael/boundary.json`
- `data/dialogue/chapter4/yael/causeway.json`
- `data/dialogue/chapter4/yael/confrontation.json`
- `data/dialogue/chapter4/yael/followup.json`
- `data/dialogue/chapter4/yael/garden.json`
- `data/dialogue/chapter4/yael/introduction.json`
- `data/dialogue/chapter4/yael/opening.json`
- `data/dialogue/chapter4/yael/quiet.json`
- `data/dialogue/chapter4/yael/rest.json`
- `data/dialogue/chapter4/yael/retry.json`
- `data/dialogue/chapter4/yael/yhuan_hook.json`
- `docs/YAEL_BATTLE_SYSTEMS.md`
- `docs/STEP_24B_FILES.md`

## Modified

- `autoload/story_manager.gd`
- `autoload/audio_manager.gd`
- `scenes/world/arrival_world.tscn`
- `scenes/world/chapter4/yael_approach.tscn`
- `scripts/battle/arena_morph.gd`
- `scripts/battle/battle_model.gd`
- `scripts/battle/battle_controller.gd`
- `scripts/battle/battle_attack_patterns.gd`
- `scripts/battle/battle_arena.gd`
- `scripts/battle/battle_ui.gd`
- `scripts/battle/battle_view.gd`
- `scripts/battle/boss_final_sequence.gd`
- `scripts/battle/enemy_presentation.gd`
- `docs/CHAPTER_4_FRACTURES.md`
- `docs/DYNAMIC_ARENA_MORPHING.md`
- `docs/BATTLE_ATTACK_TUNING.md`
- `docs/BOSS_DIFFICULTY.md`

See CHAPTER_4_FRACTURES.md and YAEL_BATTLE_SYSTEMS.md for behavior and static/manual verification limits.
