# Renz: Momentum and Brace

Step 23C extends the current battle architecture. No replacement attack, save, choice, story or networking manager is introduced. Chapter route/outcome documentation and the exact file inventory are in `CHAPTER_3_MASKS.md`.

## Authority and data flow

`BattleMomentum` is a host-owned RefCounted model held by BattleController. It owns the reinforced obstacle health, processed charge IDs, stagger clock and final-redirection result. The enemy's existing emotional-state dictionary holds `momentum`, `staggered_once` and the ACT route state. `BattleParticipant.bracing` is per Soul, identified by the current participant peer ID; it is never a party-wide toggle.

At encounter initialization the host resets obstacles. Each new dodge phase clears charge processing and stagger. `prepare()` attaches `momentum_theme`, `momentum_tier`, `momentum_obstacles` and `momentum_stops` to the native attack packet. `commit()` freezes the current Momentum tier at each final component's start. The ordinary seeded attack packet/target-lock messages transport this data; no independent per-frame obstacle RPC exists.

`BattleMomentumPatterns` builds bounded cached records from seed and resolved resource parameters. `prepare_targets()` generates target times after the shared tuning hook, preserving explicitly authored `target_times`. The existing controller round-robins living Souls when those times arrive, locks host positions and publishes them reliably. Clients render the same seed/time/locked targets without determining collisions. Final components retain their own sliced target indices; stop times use the root timeline offset.

The host evaluates hazards, checks reinforced collisions, updates stopped records and reevaluates them before Soul hit detection. Completed uninterrupted rushes add 7 Momentum; reinforced impacts remove 22, stagger for 0.7 seconds and damage the obstacle. Each charge ID is processed once. Momentum clamps to 0-100, and hits on players do not raise it. Obstacles persist across turns within the battle, not across campaign saves. The final plate is eligible only during the final rush.

Tier thresholds are 34 and 67, with a charge speed bonus of 7% per tier. The tier freezes for a component, so later Momentum changes affect upcoming components rather than rewriting an active charge. Max tier is +14%. The final starts with at least 85 Momentum. Redirecting the strongest final rush breaks its reinforced target and drains Momentum; surviving its exit by dodging drains Momentum too.

Reliable battle views carry the native attack packet and integer Momentum/stagger summary. Existing Soul frames also carry the summary and braced peer IDs for immediate presentation. `MomentumView` owns one lazy art actor and draws the bounded five-obstacle/debris layout. It has no collision, AI, authority or touch interception. During dodge the header enemy art hides, so there is only one moving arena body. Attack body/hazard geometry remains independent of sprite dimensions.

## Brace

The current Action command/PhaseAction button toggles Brace during Momentum dodge phases. The authenticated RPC checks authority/session, battle ID, turn, loaded membership, living Soul, phase and the existing 0.25-second action cooldown. One client cannot toggle another Soul's state.

Brace multiplies normal movement by 0.55 and shockwave displacement by 0.20. Focus still multiplies speed by 0.50, so both together yield 0.275 of normal speed. Brace does not alter hurtbox, damage, hit grace or invulnerability. Phase changes and death clear it. World Action and the other bosses' resonance mechanics retain their existing routes. Mobile UI says BRACE / BRACE ON, and each braced Soul has a simple grounded square marker.

## Patterns and authoring

Edit `data/enemies/renz.tres` for the five normal/five hard attacks and ACT/state definitions. Edit `data/battle/finals/renz.tres` for LAST STAND stages, legal pools and component parameters. The authored final is 72 seconds: 12 + 12 + 12 + 15 + 15 + 6. Its protected HP threshold is 30%, matching the existing global validation range. Hard variants begin at 70% HP.

Common parameters: `count` (1-16), `interval` (minimum 0.65), `warning_time`, `speed`, `radius`, `thickness`, `height`, `horn_radius`, `hard`, `straight`, `controlled`, `support_only`, `final_rush`, optional `target_times`. Records are capped at 96 per component. Shared global size/speed/cadence tuning is applied once before target schedules are generated. Explicit resource parameters retain precedence over automatic cadence defaults. New modules apply `geometry_scale` once to their authored dimensions.

- `iron_rush`: warned circle/body on a locked line; `straight` uses a fixed lane. The strongest final is one aimed rush, radius 18, speed 380 and warning 1.8 before shared turn/tier scaling.
- `groundbreaker`: expanding rings with angular safe openings and bounded outward force. Hard variants add a delayed ring and cracks. Controlled combinations widen the opening and use a stable upper-center origin.
- `relentless_combo`: seeded rush-first or sweep-first order followed by slam and another rush. Previous hazards can remain active.
- `horn_lock`: opposing rotating horn sectors plus a locked rush.
- `breaking_line`: numbered fixed-lane rushes. With `support_only`, narrow warned lane strikes replace extra body charges.

`support_only` and `controlled` are authored composition tools. Supporting final components suppress additional moving bodies; they do not blindly spawn full normal attacks on top of each other. The all-five climax uses 0/0.4/0.8/1.2/1.6 offsets, thinner geometry and broad openings. These constraints are intended for readability; actual safe paths need manual verification.

## ACT and campaign state

The existing BattleActDefinition route uses Challenge, Respect, Question, Mention Champion, Call Him Strong, Call Him Enough and Spare. The champion puzzle binds the saved `renz_puzzle_3_complete` flag to battle evidence. Call Him Enough requests the current protected FINAL_TEST lifecycle. Survive LAST STAND before Spare; FIGHT remains lethal through the existing final gate. No healing is added.

StoryManager holds physical puzzle scalars/evidence, archive discoveries and `renz_boss_outcome`/`renz_boss_complete`. Current SaveManager already serializes these typed defaults. Momentum, Brace, charge stops and obstacle health are battle-session state and are deliberately not campaign flags. Existing EnemyWorldPresence preserves permanent death.

## Validation limits

Static parser, resource, dialogue/investigation schema, scene-link and final-sequence validation passed. No battle/attack timeline, gameplay scene, automated gameplay test, multiplayer session, benchmark or export was executed. Verify touch controls, 1-4-player fairness, actual overlap safe paths, collisions, baiting, difficulty, saves, reconnect/title behavior and rendered/performance quality manually before accepting balance.
