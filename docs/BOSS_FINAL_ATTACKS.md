# GLOBAL BOSS FINAL ATTACK STANDARD

Every major boss must have normal attacks, harder variants, and one true final attack. This contract applies to current and future major bosses; Dummy is a practice enemy and is not marked `major_boss`.

## Current sequences

| Boss | Trigger | Sequence | Climax | Target difficulty |
| --- | --- | --- | --- | --- |
| Leynard | 25% HP or `trusted` | 12s singles + 12s pairs + 12s loaded combinations + 9s climax = **45s** | All three: Plate Drop, Rolling Servings, Table Rush | Easy-medium |
| Wilson | 25% HP or `calm` | 12s singles + 12s pairs + 15s harder combinations + 10s climax = **49s** | All four: Scanline, Calibration Grid, Loose Components, Diagnostic Sweep | Medium |
| Rjay | 30% HP or `final_test` | 12s singles + 12s pairs + 15s surge pairs + 15s climax = **54s** | Free Rings (3s), Rail packets (3s), Phase Break + Echo (4s), Orbit (5s) | Hard |

Normal HP, damage, sprites, music, persistent outcomes and existing normal attack tuning remain as currently authored. Final parameters are explicit bounded variations, not the normal turn growth/size multipliers. Faster cadence, overlapping mechanisms, and 3-second switching (Rjay retains 4-5s echo combinations to preserve delayed returns) provide intensity. Climax clips have sustained waves through their duration. No final countdown is displayed. Internal synchronized elapsed time remains necessary for deterministic hazards.

## Small resource contract

`BattleEnemyDefinition.major_boss` opts a boss into validation at battle begin. Define:

- Its own `attacks` and `aggressive_attacks`, an aggressive threshold above the final threshold, and final threshold 0.20-0.30.
- A `final_attack` using `boss_final_sequence` and a matching `final_sequence: BossFinalSequence` resource.
- `final_test_state`, `after_final_state`, `require_final_before_spare = true`, and a signature `final_attack_text`.
- ACT Spare conditions requiring the emotional stage and `final_survived`. Use existing ACT/combination resources.

`BossFinalSequence` contains authored `clips`, random `stages`, and ending `climax` IDs. Each clip defines a stable ID, attacks from the boss pool, a common Soul mode/axis, a safe-route note, and optional cue. Each attack defines parameters, offset, and explicitly compatible modes. Stage clips last 2-6s. Each climax clip defines its own seconds. Total duration is the sum of the authored stage and climax lengths; there is no padded idle timer. Minimum is 40s, ordinary target 45-60s, later bosses may author longer sequences up to the current 120s resource range.

Only authored combinations can be selected. Validation checks pool membership, mode compatibility, unique IDs/options, nonempty overlap limited to five children, warning >=0.8s, count 1-16, positive interval/speed, up to two target streams per clip (one Diagnostic Sweep stream), climax coverage of every normal mechanism, and minimum duration. Safety notes declare design intent; static validation cannot prove that a fight is fair. Invalid major-boss definitions are rejected at begin rather than silently falling back to a skippable final.

## Determinism and switching

The host calls `build` once using the existing battle/turn seed (`battle_id * 10007 + turn * 7919`). A local seeded `RandomNumberGenerator` selects only IDs in each authored stage pool, avoids the two recent IDs when possible, and always excludes an immediate repeat. Climax IDs are an authored controlled ending. Child seeds derive from the same seed and stable segment index. Clients never select clips; they receive the complete resulting segment/mode/target schedule through existing reliable battle state.

Timeline configures each child once, caps its lifetime at the clip boundary, and analytically reconstructs bounded hazards at synchronized elapsed time on host and renderer. Compatible same-mode clips retain up to 0.4s of outgoing hazards while incoming patterns begin telegraphing; children never survive into incompatible modes. Target marker locks update existing cached child target arrays without reconstructing the whole sequence. No projectile nodes, particles, projectile position RPCs, per-frame RNG, or new network protocol are introduced.

## Peaceful and lethal resolution

Reuse BattleModel's pending/triggered/active/completed fields. Low HP, including a lethal burst to zero, queues the one-time final before normal lethal evaluation. The boss is not healed. If the party survives at zero enemy HP, the existing lethal resolution proceeds after the final. Party defeat or an empty party can end the fight early; losing does not count as surviving the final.

Trust/calm/final-test progression queues the same final. Existing ACT and combination resolution flags are blocked until it is completed. Only surviving with the emotional condition grants `after_final_state` and spareability; the next command still needs explicit Spare. An earlier HP-triggered final counts toward later peaceful progress and does not replay. There is no automatic mercy. Existing killed/outcome commits, world presence suppression, saved death state and late-join restoration remain unchanged.

`final_sequence.defend_hits = 1` gives one protected hit during the entire final rather than unlimited protection. It replaces remaining defense charges only when the final starts; ordinary enemy DEFEND rules remain unchanged. Damage and existing hit grace are preserved; no final healing or permanent invulnerability is added.

## Designed combinations and mobile readability

Leynard combinations now move the reserved falling-column corridor between adjacent positions. When it passes through the center, servings/tables threaten the middle lane instead; the combination retains a reachable escape but no permanent center refuge. Third-stage loaded clips introduce all three; the ending sustains all three for 9s. Plates have landing marks and circular outlines, trays narrow lane warnings, tables broader rectangular warnings.

Wilson overlaps align scan gaps with a refuge that moves between adjacent cells in the middle row; center becomes a marked danger cell whenever the refuge moves left/right. Components spawn away from the current refuge. Diagnostics lock one living Soul's position 1.2s before a 12px pulse. The currently aligned refuge retains lateral room to leave the pulse, and locks are spaced 1.65s apart. Scan beams, cell borders, crossed components and circular diagnostic markers remain visually distinct. No party-size hazard multiplier is used.

Rjay legal combinations are Free Rings/Echo, Rail packets/Echo, Phase barriers/a simplified solid-signature Echo, and Orbit hazards/Echo. The Phase pairing deliberately uses a common solid signature for the first barrier/cross and spaces the later opposite barrier beyond the echo return. It does not stack incompatible signatures across the arena. Surge clips shorten ring/packet/orbit cadence. The all-mechanics ending uses a controlled four-mode sequence instead of forcing five mechanics into incompatible movement restrictions.

Mode shifts occur 0.3s into clips, with existing 0.8s advance preview, 0.5s transition grace, and hazard warnings before damage. Earlier hazards expire before incompatible mode shifts; compatible clips have a short 0.4s carryover. Existing large Action toggle, numbered Souls, joystick reserve and footer layout are retained. Gaps and controls are not reduced to precision pixels. Readability, reachable safe routes and balance still require manual phone/gamepad review.

## Multiplayer and cleanup

Existing host-only rules validate movement, damage, Phase presses and outcomes. Position/elapsed transport is unchanged. Marker targets rotate through currently living members at each due lock; disconnected/downed Souls are excluded. Counts do not scale x4. Remaining players continue the schedule without waiting for disconnected peers. Whole-party loss cancels/defeats through existing evaluation.

At every non-dodge boundary the controller empties attack state, clears Timeline children/records/hazards and resets every member to Free. Arena clear empties its Timeline and attack packet. Teardown also clears controller intents, targets, child timelines, hazards, mode configuration and member restrictions. Markers, grids, rings and anchors are drawn from current state, so cleared state leaves no independent hazard nodes or timers. Existing scene teardown/disconnect handling continues to own the battle node lifecycle.

Named patterns now reuse 64 scratch hazard dictionaries per child, allocated during configure; no hazard dictionaries are created per tick. Attack counts are statically bounded and inactive/future segments are skipped. Array storage and existing drawing/transport work remain; zero whole-frame allocation or Android performance is not claimed without profiling.

## Future bosses

Create only the new boss's normal/harder patterns and its own final resource, mark it `major_boss`, author compatible single/pair/harder/climax clips and safe routes, select duration/difficulty, and define ACT emotional/survival gates. Use `data/battle/finals/*.tres` as concrete examples. Add a new Timeline primitive only if the boss's identity needs it; do not copy controller, ACT, story, save or networking systems. Future later-game difficulty should come from mechanics and cadence rather than huge HP/damage or extreme speed. No future boss or Chapter 2 content was added in this pass.

## Validation and pending manual checks

Only parser/resource/definition/combination validation and static source inspection were performed. No battle model simulation, gameplay session, automated test, multiplayer suite, build/export or benchmark was run. Godot resource methods are available to the editor through `@tool` on this data-only resource.

Manual checks still needed: each boss with 1-4 players; both final triggers; simultaneous ACT/FIGHT and lethal threshold crossing; explicit Spare after survival; final loss/retry; no visible final timer; joystick/gamepad reachability and shape clarity; seeded repeat behavior; Phase and rail/orbit transitions; target lock timing under latency; a target/host/client disconnect; menu/scene cleanup; peaceful/death save-load and late join. Measure Android frame time only when separately authorized.

Static inspection result: Godot 4.7.2 loaded/reloaded **103 scripts and 98 scene/resource files**, with **zero project parser/resource/combination failures**. Leynard has 8 legal clips / 45s, Wilson 9 / 49s, Rjay 17 / 54s; each has three seeded stages plus its climax. Source review confirms host-only build, seeded RNG, absence of per-frame selection, one-time trigger/lethal gate, explicit Spare conditions and controller/arena cleanup. The restricted editor still reports certificate/settings-write/shutdown warnings and an existing arrival_world scene UID fallback; these are separate from project validation results.

### Final-only speed tuning follow-up

Projectile speeds increased 35%; spawn intervals generally shortened 28%, with up to 30% more waves (16-wave cap). Wilson sweeps run 25% faster, diagnostic locks are 1.65s apart, Rjay rail packets start every 0.95s. Grid/orbit intervals retain enough space for their existing warning/hold windows, and paired Phase/Echo keeps compatible signature timing. Leynard/Wilson random stages now switch every 3s; Rjay singles switch every 3s, while paired stages retain 4-5s for the delayed echo. Stage counts increased to preserve total durations of 45/49/54s. Warnings, escape corridors, normal attacks, damage and health are unchanged. Static validation only; updated balance remains a manual gameplay check.

### Moving refuges, overlapping waves and turn intensity

Current final generation selects MEDIUM on turns 1-3, FAST on 4-7, EXTREME on 8+. Projectile/ring speed scales 1.0 / 1.25 / 1.5, capped at 350px/s; eligible wave intervals scale 1.0 / 0.88 / 0.76. Grid/orbit intervals respect warning/hold minima. Final Phase Break starts at 260px/s (325 fast, 350 extreme). Rjay normal/harder Phase Break now starts at 210/240px/s and uses the same turn tiers and seeded variations. Existing final durations are unchanged.

Refuges move only between neighboring columns to preserve a practical escape distance. Leynard threatens center with plates when the refuge is off-center, and with servings/tables when the refuge is centered. Wilson aligns scans, grid safe cells and component columns around the moving refuge; center is explicitly marked unsafe on off-center clips. This replaces the fixed-center authoring described in earlier resource safe-route notes.

Phase Break precomputes seeded left/right/top/bottom entries and solid/hollow signatures, excluding runs longer than two identical signatures. Each wave includes a second same-signature wall staggered 0.22s from another axis; overlapping same-signature walls can be avoided with the same Phase choice. Opposite-signature groups are spaced beyond maximum travel lifetime with a 0.45s margin. Phase/Echo pairs retain their authored initial solid signature and compatible echo timing. All walls retain existing >=1s warnings. No per-frame RNG is used.

Compatible same-mode/axis segments carry hazards 0.4s into incoming warnings; incompatible mode/axis changes retain strict cleanup. Soul mode reset/grace occurs on actual mode/axis changes rather than every clip, removing the repeated grace-period exploit. Static inspection cannot prove mobile balance or reachable paths under all overlaps; manual play remains required, and no gameplay tests were run.

### Rail overlapping packet follow-up

Normal, harder and final Rail now starts a new packet every 0.55 / 0.46 / 0.38s for medium / fast / extreme tiers. Each packet remains damaging for 0.95s, so two or three damaging packets coexist instead of isolated 0.5s pulses. Warnings remain 1s and overlap too. Seeded six-cell selection covers the entire track including endpoints, avoiding a permanent gap between marks. The two recent cells are excluded, and selection avoids surrounding the incoming cell or pinning an endpoint behind a recent neighboring cell. Old-axis pulses expire before the existing hard Rail axis shift. Counts are independent of party size and records remain pooled. Manual joystick/latency fairness checks are still needed; no gameplay tests were run.

### Shared continuous cadence follow-up

BattleAttackCadence prepares dense, bounded schedules on the host for current major-boss normal/harder attacks and final clips. Plates, servings, tables, components and rings replenish while earlier hazards travel. Scan intervals are shorter than sweep duration, grids hold 0.95s and recur every 0.80/0.68/0.65s, and Orbit uses the same hold/interval to overlap at most two damaging rings. Echo now starts a fresh cross every 1.40/1.19/1.01s while earlier crosses retain ghost/return phases; final returns accelerate to age 2.2s so short clips retain their return mechanic. Diagnostics lock fresh markers every 0.65/0.55/0.47s with 0.90s damaging holds. Existing Rail overlap and paired same-signature Phase walls remain; incompatible whole-arena phase signatures and mode changes retain their safety separation.

Warnings are retained. The helper refills each clip/normal turn up to 32 generated waves or 24 diagnostic markers, applies no per-frame RNG, and uses existing cached hazards, target-lock events and transport. Dummy is unaffected. Safe cells/gaps are shared across simultaneous grid/scan waves; Orbit retains one unblocked ring. Normal Leynard keeps speed tuning, but dense-wave dimensions are bounded (plates radius 8, servings 36x14, tables 96x22) to prevent debug size multipliers from filling the arena. Normal serving/table lanes are seeded continuously varied positions instead of three fixed rows; authored final lanes retain coordinated escape routes. Manual balance review remains necessary. Static validation does not certify reachable paths, phone performance or fairness under all combinations.

### Chapter 2 Emman integration

Emman uses the same final contract: 58s, four seeded pair/triple stages and a 10s all-five climax, with 30% HP or final ACT trigger. The overlap cap permits five authored children, and target timestamps are sorted/remapped for Spotlight + Tentacle streams. See [CHAPTER_2_CONNECTIONS.md](CHAPTER_2_CONNECTIONS.md) for the route, octopus presentation, puzzles, ACT/death contract, full file inventory and static results. Resonance Rings were separately softened: slower bounded expansion, lower cadence, wider openings, thinner rings and longer warnings. No Janella/Jhanell arc was implemented.

## Janella / Deep Current

Step 22B adds a 57s opt-in Flow sequence: 10s current+ripples, 10s drift, 10s undertow+ripples, 12s seeded 4s mixtures, 10s simplified all-five overlap, then a stopped field with one second of stillness and one final warned ripple. `flow_theme` prevents stacked current vectors and cuts previous clips exactly. Other bosses retain their original tier/carry behavior. See CHAPTER_2_CONNECTIONS.md and BATTLE_FLOW_FIELDS.md for authored routes, limits and manual checks.


## Jhanell / The First Bond (Step 22C)

62s: 12s link/burden, 12s separate paths/bloom, 12s gather-release/burden, 12s seeded 3s mixtures, 10s simplified all-five climax, 4s standalone farewell. link_theme defaults false for older bosses; it shares one connection schedule across children, retains compatible thread pressure and cuts incompatible clip hazards exactly. All five overlap with adjacent central lanes, wide flower gaps, bounded target circles and two target streams. Visual tightening does not shorten the physical tether. At 58s all threads/hazards stop; after 1.3s the renderer sends a harmless pulse through each living Soul simultaneously. Both HP and ACT use the unchanged once-only final gate, including debug burst damage. See BATTLE_SOUL_LINKS.md and CHAPTER_2_CONNECTIONS.md. Static validation does not certify difficulty or fairness in live play.
