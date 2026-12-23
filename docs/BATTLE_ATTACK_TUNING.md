# Global attack tuning

The existing host BattleController now passes every current enemy family through BattleEnemyDefinition.attack_parameters_for_turn: Dummy, Leynard, Wilson, Rjay, Emman, Janella, Jhanell, James and Stanly. This includes normal/aggressive resources, every BossFinalSequence component and the older composite attacks. No enemy resource, player stat, sprite, campaign manager or network ownership was replaced.

## Precedence

Saved attack Parameters are the source values. BattleAttackCadence supplies missing defaults; it does not overwrite authored interval/count/speed/radius/width/height/thickness/warning_time/hold_time or target schedules. The host applies the enemy's master tuning exactly once before constructing generated wave/target schedules. Cadence defaults preserve these resolved authored values. The same cached geometry reaches authoritative hit checks and client rendering.

Attack Size Multiplier scales circle radii, rectangular danger thickness/dimensions and ring thickness across all families. Ring orbital/expansion centers and track radii remain structural; size increases the dangerous band rather than moving the Soul tracks. Full-arena axes stay arena-sized. Specialized illusion/theatre geometry uses its own equivalent cached scaling; maze size shrinks the opening rather than enlarging the arena. No per-tick accumulation or per-frame resource reload was added.

Attack Speed Growth Per Turn uses min(cap, 1 + growth * (turn - 1)). Explicit projectile speeds multiply by that factor; default speeds do too. Intervals, sweep_time and applicable echo/command delays divide by it. Orbiting hazard angular motion uses the factor. Structural phase/room timers, player movement, warnings and authored target/wave-time lists stay unchanged. Growth is 1 on turn one, and the cap limits subsequent acceleration.

Final components use this same tuning. Hidden additional final speed/cadence multiplication and forced Phase Break intervals were removed. Final count/interval/packet_hold and authored wave_times are respected; generated relay packets use interval/count only when no explicit wave schedule exists. Final refuges, columns and lanes are generated only when not authored. The legal global Soul mode and host-locked target positions are still session-owned.

## Which resource/field to edit

- Normal attacks, aggressive_attacks and final_sequence clips are independent resources. Normal edits do not rewrite low-HP or final definitions.
- Duration ends a normal attack even if Count scheduled more waves. Final duration is the sum of BossFinalSequence stages and climax seconds; its wrapper Duration is not the final schedule length.
- speed is travel/expansion speed where the pattern moves/expands. scanline primarily uses sweep_time. Stationary bursts use hold_time/target_hold and cadence rather than pretending to be moving projectiles.
- interval/count control repeated waves. Explicit wave_times or target_times define scheduled events instead; edit those arrays to change such a schedule.
- radius/width/height/thickness apply to their corresponding shapes; unrelated dictionary keys do not invent behavior.
- False Memory speed controls solid/ring expansion; Memory Maze speed controls route travel. Optional gap_width changes its opening.
- Stanly Attention still changes complexity. Set attention_cadence=false to prevent its tier-based interval adjustment. Theatre layers/copies accept authored overrides within the pooled budgets.

The existing record budgets remain: generic wave counts up to 32, James/Stanly up to 16, James copies 2-7 (honest one), Stanly projections up to three. Duration and pattern-specific budgets can limit visible counts.

Save the Inspector resource, stop the game and start a fresh run. Running battles cache parameters; editing the .tres does not patch an active timeline. In multiplayer the host's loaded resource values are authoritative. An exported APK must be rebuilt to include resource/source edits.

## Source changes and verification

Modified scripts: enemy_definition.gd, battle_controller.gd, attack_cadence.gd, battle_attack_patterns.gd, boss_final_sequence.gd, battle_illusions.gd and theatre_patterns.gd, all under scripts/battle/. Updated BATTLE_ILLUSIONS.md and BATTLE_AUDIENCE_ATTENTION.md; this document is new. Enemy .tres files and user art were not edited.

Static parser/resource and all boss-final schema checks are used only. No gameplay simulation, automated gameplay test, multiplayer suite, export or benchmark is run. Manual review is still needed for balance, overlap/readability and tuning effects at different turns and player counts.

Final static result: 27 battle scripts parsed, 9 enemy resources loaded, both battle/world scenes loaded, and all 8 major-boss final schemas validated with zero failures. Existing headless-editor certificate/settings-write and shutdown warnings remain. No gameplay tests were run.


## Chapter4-5 profiles

Set campaign_chapter=4 or5 on a new boss to select the shared hard defaults, or assign difficulty_profile explicitly. Profiles fill missing Parameters first; explicit attack values then win, and the existing master growth/size tuning runs once. Pursuit/support intervals use the same turn-speed factor. See BOSS_DIFFICULTY.md for the profile resources and Lance retune.


## Yael (Step 24B)

Edit normal/hard Parameters in `data/enemies/yael.tres`, final clip Parameters in `data/battle/finals/yael.tres`. Explicit values win over the Chapter 4 profile. Master turn growth runs once, then Awakening applies deliberate tier speed/interval/layer multipliers. Fields include `gravity_mode`, capped `gravity_strength`, `rotation`, `time_slow`, `aim_interval`, `start_delay`, `warning_time` and `ending`. Six pattern IDs are documented in [YAEL_BATTLE_SYSTEMS.md](YAEL_BATTLE_SYSTEMS.md). No player debug HP/damage changes accompany the encounter.
