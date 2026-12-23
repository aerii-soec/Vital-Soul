# Yael battle extensions

The existing host Controller, BattleModel, Timeline, BossFinalSequence, BattleArenaMorph and SoulState transport remain authoritative. Yael adds encounter rules and a Timeline component, not a second battle, arena or networking system.

## API and data boundaries

- `BattleYael.after_actions(model)`: clamp Awakening, consume Quiet suppression, derive peaceful availability and queue a Calamity final. Runs after the existing data-driven ACT resolver, before the existing final/outcome evaluation.
- `BattleYael.pool(enemy, model)`: filter the six normal/hard resource entries by Awakening. The existing host-seeded selector avoids immediate repetition.
- `BattleYael.component(pattern, parameters, awakening)`: apply deliberate tier scaling after explicit resource parameters and shared master growth. No authored resource is mutated.
- `BattleYael.prepare(...)`: create the shared arena schedule and mark Yael packets. Pressure and Fracture Anchors are not used.
- `BattleYaelPatterns.prepare(...)`: create bounded, increasing target timestamps and unset target slots. Existing round-robin living-Soul host target locks fill them; final components use existing flatten/remap/slicing.
- `BattleYaelPatterns.configure/evaluate/update`: seeded analytic hazard records, a 96-entry star scratch pool and reusable portal dictionaries. At most 80 normal authored records and 96 active records per component. Frozen previous geometry has a separate bounded 96-record snapshot. No projectile nodes or transform RPCs.
- `BattleYael.environment(packet, elapsed, position, geometry)`: resolve the current clip's shared gravity/time state. Every overlapping component in a clip declares the same field. Clients use this for cues; host uses it for movement.
- `BattleYael.audio_cue(...)`: opening/compression presentation markers and the compression warning sound. Following the continuous-BGM fix, these cues do not mute music; battle view explicitly clears any legacy mute on state refresh or cue changes.

## Arena rotation

`BattleArenaMorph` steps accept `rotation` in degrees. Yael's authored targets are 0/90/180/270. Vertices rotate around the interpolated center via the shortest angular path and fit inside the established mobile envelope. This avoids interpolating a 180-degree box into zero area. Host movement, hazard generation, clipping and Soul presentation use the same sampled polygon. The HUD, menu, portrait and joystick never rotate.

Each morph still has its warning. Rotation entry grants 0.3 seconds of grace once; nearest-interior projection retains the existing 0.18 seconds when the boundary displaces a Soul. No boundary damage or permanent movement mode is introduced. Geometry and temporary time/flow settings reset on every non-dodge phase, defeat, death, Mercy and cancellation.

## Gravity and time

Supported field modes: NONE, DOWN, UP, LEFT, RIGHT, CENTER_PULL, CUSTOM_POINT. Point pull is analytic, with a broad outer resistance lane; no physics black-hole nodes. Field strength is capped at 24 logical pixels/second and the model additionally caps drift to 40% of effective joystick speed, including Focus and Snooze. A warning interval precedes field activation and high-Awakening changes. Opposite/center-offset fields alternate only on the shared clock, never local random timers.

SNOOZE BUTTON displays the clock warning before reducing Soul input speed to 70%; high-tier final fields alternate normal/slow windows. It changes `BattleModel.soul_time_scale`, not Engine.time_scale, RPC timing, UI speed, dialogue or projectile clocks. The host recomputes the same field per Soul, so distance-dependent pull affects all players consistently.

## Portals and dream fragments

Portal entry/exit coordinates are designed normalized positions. Every wave/pair receives the unique ID `wave * 2 + pair + 1`, displayed at both ends with a dashed connection. One or two pairs are available by tier. Stars approach an entry, hide briefly in transit, then emerge along the paired exit vector. Mappings never shuffle mid-flight, are identical on all clients and do not rely solely on color.

Pillow-square dream bubbles are always harmless. Cross/star dream bubbles visibly drift before bursting into real four-star fragments. No James illusion-truth state is reused. Meteor circles telegraph before becoming gapped expanding shockwaves; the final isolated shockwave displays its safe-direction ray before expansion.

## Awakening and protected final

Awakening lives only in `BattleModel.enemy_state`; it is shared through existing battle snapshots. Four unique calming ACTs are tracked separately so repeating one does not satisfy peaceful progression. Three distinct steps plus <=30 Awakening unlock LET HIM SLEEP. The existing final-before-spare gate prevents skipping the 78-second sequence. FIGHT adds 24 per attacker plus a damage-fraction contribution capped at 16 per hit, Quiet suppresses one cycle to 20%, and prior kills add at most 20 at battle start. No passive/dodge-based increase exists. At 100 the protected final is queued even above the HP threshold.

`data/battle/finals/yael.tres` uses `void_theme` with the existing arena theme and final builder. Six phase groups total 63 seconds; three designed climax clips total 15. Only explicitly authored combinations are legal. Validation checks six-pattern membership, fields, supported rotations, capped gravity, final warnings/count budgets, coverage and duration. Higher Awakening supplies extra pairs/layers/meteor echoes and field changes; lower Awakening preserves wider shockwave gaps and fewer simultaneous layers.

On completion Awakening returns to zero and Yael becomes sleepy again. Existing final-triggered/completed state prevents repeated finals. Peaceful completion can occur later even if the party originally fought. Persistent outcome/completion use existing enemy death/StoryManager/save paths; temporary fields, portals, meter and final phase are not campaign state.

## Validation limits

Only static parser, resource/schema and scene/source-reference inspection is authorized for this milestone. No attack scheduling or movement was simulated, no scenes were played, and no multiplayer, build/export or performance suite was run. Manual play is still required to establish overlap fairness, visibility during rotations, reachable mobile gaps, gravity comfort, sleep puzzle clarity, save/load/late join/disconnect behavior and Android performance. Current manual player debug HP/damage edits remain unchanged.


## Harder Yael retune

Normal resources now use 20 waves, base speed 135 and 0.65s spacing; hard resources use 32 waves, base speed 175 and 0.65s spacing. Setup is 0.9s, master turn growth 0.045 capped at 1.55. Awakening adds 18% speed per tier and preserves the existing tier cadence factor. The normal pattern builder now allows 32 primary waves while retaining its 80-record and 96-active-hazard caps. At most two primary records per wave plus 16 target markers fit that budget. The larger wave budget keeps faster tiers active later in the dodge turn, instead of spending the same small count early.

Gravity Nap creates opposite inward spirals. Snooze adds offset moons at higher Awakening. Moons use wider orbits. Dream bubbles alternate top/bottom approaches and burst into six stars after a readable drift; pillow-marked bubbles remain harmless. Portals launch toward seeded angled exit paths with visible direction indicators, and matching numbered mappings remain fixed. Additional portal/dream layers now begin at DROWSY; explicitly authored layer counts retain precedence.

Position-lock pressure uses a larger 12-unit base radius, 0.85s warning and denser tier-scaled intervals (minimum 0.65s). Existing host round-robin targeting remains unchanged. Final clips use three primary waves, base speed 155 and 0.65s spacing, with faster setup outside Frozen Dream. Its 78s duration, frozen opening, isolated shockwave, peaceful eligibility, damage, HP, gravity-control limits and 70% time-slow floor are unchanged. Final arena transitions are 0.65s at low Awakening and 0.4s at high Awakening; extra gravity changes retain warning windows.

This retune changes yael_patterns.gd, yael_battle.gd, battle_arena.gd, data/enemies/yael.tres, data/battle/finals/yael.tres and related documentation. Custom sprites and manual player debug stats are preserved. Static checks only; difficulty, overlap fairness and Android performance still require manual play.


Continuous BGM follow-up: Yael's looping battle track now plays through Frozen Dream and black-hole compression. Visual freeze/compression and the existing pulse warning remain. No stream restart, loop setting, bus volume preference or mobile background-pause behavior is changed.
