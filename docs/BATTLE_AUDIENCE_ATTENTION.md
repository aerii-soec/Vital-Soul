# Audience Attention and magical spotlights

`AudienceAttention` is a battle-local RefCounted model owned by the existing host BattleController. It is not a new autoload or campaign scripting engine. The only persistent values added to StoryManager are exploration, puzzle, introduction, outcome and revelation flags. SaveManager and NetworkManager are unchanged.

## Shared state and input

One enemy-state Attention value is clamped to 0-100. Low is below 34, medium below 67, high otherwise. The meter starts at 35; Standing Ovation records `starting_attention` in the host-built packet. Uncontested stage time adds 2 points per second. Occupying an outlined S spotlight reverses this to -3 points per second for the entire party, without multiplying by the number of occupants. Hit damage never adds Attention.

The same Action input works on keyboard, gamepad and the existing touch PhaseAction button. Within 24 logical pixels of an available spotlight, the host checks battle ID, turn, DODGE phase, loaded/living participant, its authoritative position and a three-second per-player cooldown. An accepted steal removes 18 points. The occupied radius is 20 pixels. Large parties receive one additional opportunity, not a multiplied hazard pool. All players share one meter; one participant can contest it while the others dodge. Outside a spotlight, Action reuses personal Focus, revealing short grouped gaze guides at the existing 50% movement speed. A 0.25-second input cooldown prevents repeated toggles. The S marker, warnings and meter work muted.

A steal also locks a radius-18 retake circle at that Soul's current position. The circle has a one-second warning and 0.55-second damaging hold, affects anyone entering it, and never follows after locking. This is the risk for drawing the house's attention. At most eight live retakes are retained; expired records are pruned on interaction. Marks, tiers and parameters travel in existing reliable battle snapshots only on interactions and clip boundaries. Meter/owner/charm updates ride the current SoulState MultiplayerSynchronizer frame; no per-frame RPC was added.

## Deterministic geometry and complexity

The existing Timeline delegates five theatre patterns to `BattleTheatrePatterns`. A seeded RNG is sampled only during configuration. Cached records are reused; deterministic elapsed-time geometry drives host hit detection and client drawing. Patterns cap at 16 waves and 144 records; three lightweight visual projections share Stanly's SpriteFrames. Audiences are three grouped draw batches, not NPC simulations.

- FEATHER FAN: shifted, curved spreads with a moving two-column gap. Medium adds an intersecting feather stream; high or low HP adds further pressure.
- SPOTLIGHT SWEEP: clearly edged, warned bands enter from seeded left, right, top or bottom edges. Each wave changes direction without immediately repeating the preceding edge; its layers share that direction, but each band gets an independently randomized spawn position along that edge instead of fixed rows/columns. Positions are generated once from the shared seed, with visible entry warnings. Attention adds additional sweeps; low HP increases sweep pressure. This applies to normal, hard and final components through their shared pattern implementation.
- CHARM PARADE: up to three attractive performers draw convergence bursts; all danger is honestly marked. Their purpose is distraction, not James's true/fake identity test.
- CENTER STAGE: a large central S opportunity with feather pressure and targeted retakes; one occupant is enough.
- EYES ON ME: changing gaze rectangles plus hypnotic feathers, with faster gaze changes and more layers at higher Attention/low HP.

Normal/hard pools each contain exactly five definitions. Existing host-seeded selection avoids the immediately previous pattern. Attention changes cadence, layers, projection count and spotlight rotation; damage stays the existing one hit. Every harmful stage zone and retake has an explicit warning. Off-arena projectile/sweep entry warnings are clamped to the visible edge, then the actual projectiles travel into the arena.

Successful hits by spiral-marked hypnotic feathers create 0.8-second Charmed Drift toward the stage. Pull is capped at 18 pixels/second or 20% of configured Soul speed, with a two-second reapplication immunity. Input axes are not inverted, player input remains active, and phase changes clear drift. The same host movement path applies it; clients render a spiral marker from the Soul frame.

## STANDING OVATION

Uses existing BossFinalSequence, burst-damage protection, HP threshold, final-test state and explicit ACT > Spare flow. Duration is 69 seconds in all Attention tiers, without healing or skipping the final. The existing UI's explicit Spare is used instead of adding a fifth permanent command.

| Beat | Duration | Authored emphasis |
| --- | ---: | --- |
| Opening applause | 12s | Fan/sweep combinations |
| Charm the house | 12s | Parade/eyes and sweep/parade combinations |
| Center stage | 12s | Central spotlight with feathers or sweeps |
| Random ovation mix | 15s | Three seeded five-second legal clips |
| Standing Ovation climax | 15s | All five controlled layers; final steal opportunities |
| Curtain call | 3s | Earlier hazards expire; audience and lights fade |

At low Attention, early clips use a single main component; medium unlocks the second; high unlocks a controlled third. The climax always includes all five, with bounded cadence/layers rather than five full normal attacks. Each upcoming component freezes the current Attention tier when its offset begins. Only newly started child timelines are reconfigured; an already committed hazard is never deleted when Attention drops. Starting Attention sets the opening, and later steals change the next mini-pattern. Turn-based final speed scaling remains the existing bounded implementation.

Dropping below 34 during the climax triggers audience sections turning away over 0.65-second increments. High Attention retains the complete performance, then the last three seconds naturally fade the crowd and drain the meter. Both paths remain survivable by design intent; fairness is not established by static inspection.

Stanly's supplied 140x140 PNG is used as four 70x70 idle frames, shared by world/battle/friendly/projections. The final opening frames that unchanged sprite with one spotlight and standing audience silhouettes. No sprite or audio generation was performed. The existing AudioManager supplies generic battle/start/hit/command/warning events and its default battle track; no DJ-specific assets or mechanics were reused.

## Manual review still needed

Check fan openings, all Attention tiers, overlapping climax routes, spotlight contest/retake touch comfort, Focus release, drift control, actor/gaze readability, late-join timing, disconnects, 1-4 participant ownership and performance on Android. Parser/resource checks do not replace these gameplay checks. No gameplay session, automated gameplay test, multiplayer suite, build, export or benchmark was run.

Enemy Attack Tuning now also scales theatre hazard geometry and speed growth for normal and final components. Authored speed drives each projectile/sweep; Attention still adds its documented cadence/layer modifiers. Resource edits are read when starting a fresh game, not injected into an already cached running attack.

Theatre Parameters also accept radius, width, height, layers and copies (up to three pooled projections). Explicit warning_time is honoured; attention_cadence=false disables the Attention tier subtraction from authored interval for exact cadence tuning. See BATTLE_ATTACK_TUNING.md for the shared global pipeline.
