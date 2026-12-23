# Illusion actors, Focus, and interactive dodge

James uses the existing BattleAttackPatterns.Timeline, BattleController, BattleModel, BossFinalSequence, and Soul transport. `BattleIllusions` adds only a bounded specialized pattern family. It samples a seeded RNG when configured, caches records/poses, and updates geometry from shared elapsed time. No global RNG, copy AI, copy physics, or per-copy networking is used.

## Truth and presentation

Every warning record has an immutable `illusion_fake` classification. Real warning records become damaging only after their warning time. False warnings and fake projectiles remain non-damaging; the existing overlap helper already rejects `damaging=false`. Empowered Copycat/Maze projections receive stable markers under Focus before they can damage. False Memory can show only decoy bodies while real preserved hazards are channeled by an unseen James; the hazard markers still distinguish their truth. In mixtures, visible projection truth includes empowerment by overlapping components. Focus is informational, never a hit filter.

IllusionView lazily allocates a maximum of seven JamesVisual instances only on an illusion attack. They share the user's one SpriteFrames resource and are updated by the arena's existing redraw loop. No copy is a CharacterBody or network participant. Hidden copies pause their sprites through the existing art pipeline. A separate briefly active header afterimage effect reuses the current texture for the final opening. World shadows are not attached to battle visuals.

## Action priority and authority

The keyboard/gamepad `action` input and existing mobile PhaseAction button call `submit_battle_action()`. Existing phase-toggle behavior remains the fallback for non-illusion bosses. Illusion requests use the controller's reliable authenticated RPC, validating server ownership, loaded peer, living member, battle ID, turn, DODGE phase, illusion pattern, and a 0.25 s cooldown. Clients cannot submit truth, damage, a target position, or a peer identity.

The host checks anchors active at its own elapsed time. The nearest unbroken anchor within 28 logical pixels is disrupted first; otherwise the request toggles that participant's `focused` boolean. BattleModel applies 0.5 movement speed only to the focused member. Focus is included in member wire state, and phase/death cleanup resets it. Held input/release and menu gates remain on the existing adapters.

Broken anchor IDs are shared attack parameters. The host updates cached timelines and republishes state once per interaction. Renderers update the same cached child timelines; two players cannot break the same anchor twice. Breaking one removes false geometry/copies and weakens Copycat. No extra small mobile interaction buttons are required. Anchor availability expires before the honest ending.

## Budgets and authoring

Normal patterns have six copies, hard variants seven, final mixtures six per component but share one visible seven-copy pool. Configure caps records at 16 waves x 7 copies; active records are filtered by warning/lifetime and reused. Final clips are validated by the existing BossFinalSequence validator. The host supplies a common `route_seed` and absolute `route_offset` to overlapping maze components; two full-height walls leave a 56px gap that travels at 32px/s. False Memory changes its harmless column each wave; projectile waves use multiple real carriers, alternate top/bottom origins and bend laterally, removing the old fixed lane. Breaking an anchor retains Copycat's designated primary carrier rather than filtering by copy parity. Normal/hard waves spawn every 0.85s with 0.8s warnings, 16 waves and 190-276px/s travel/expansion parameters. Final waves use 0.65s cadence (before existing turn scaling), 0.5s in the honest tail and up to 350px/s travel; the honest tail has no carry from prior clips and uses only a single non-decoy caster.

Add patterns through PATTERNS, the cached evaluator, enemy resources, and legal final clips. Keep `warning_time >= 0.8`, positive cadence/speed, readable real geometry gaps, and a shared moving route for simultaneous maze patterns. Do not add an unconditional client-side truth decision, a hidden hit rule, or a second final-attack engine.

Static validation cannot demonstrate fairness, touch comfort, rendered truth readability, network timing, or frame rate. Those require the manual checks listed in CHAPTER_3_MASKS.md.

## Inspector tuning

Saved attack Parameters remain the authoring source for copies, count, interval, warning_time and speed. Count is capped at 16 and copies at 2-7 (honest final has one); duration limits how many scheduled waves can actually appear. False Memory speed controls ring and solid-zone expansion; Memory Maze speed controls route travel (190 means 32 logical pixels/s). Optional radius, width, height, thickness, hold_time, ring_start_radius and gap_width tune the relevant geometry. Enemy Attack Size Multiplier scales illusion collision/render geometry, reducing the maze opening proportionally; speed growth and its cap are applied by the host. Normal, aggressive and final clip resources remain independent. Final duration comes from the BossFinalSequence stages/climax, not its attack wrapper.

Save Inspector edits and stop/restart the running game to reload resources; cached active timelines are not live editor previews. Edit the host project in multiplayer: the host publishes the actual parameters.

The global tuning pass now covers every boss family, not just illusions/theatre. See BATTLE_ATTACK_TUNING.md for parameter precedence and field meanings.
