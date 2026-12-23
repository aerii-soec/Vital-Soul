# Chapter 4-5 hard boss standard

Chapter 4 and Chapter 5 bosses should maintain sustained, overlapping pressure with warned escape routes. Difficulty comes from reading and moving through patterns, not just higher enemy health or contact damage. This is the design standard for upcoming boss work; Yael now implements this standard in Step 24B; Yhuan and Chapter 5 encounters remain future work.

## Shared authoring profiles

`BattleEnemyDefinition.campaign_chapter` selects `data/battle/difficulty/chapter4_hard.tres` or `chapter5_hard.tres` automatically for chapters 4/5. An explicit `difficulty_profile` resource can override that selection. Chapter 1-3 definitions retain their previous behavior.

`BattleDifficultyProfile.resolve` copies profile defaults, then merges authored attack Parameters on top. Master size/growth tuning is applied once afterward, followed by the existing cadence/schedule preparation. Editing an attack's explicit speed, count, interval or warning still takes effect; profiles never overwrite those values. Final components pass through the same helper.

| Missing parameter default | Chapter 4 | Chapter 5 |
| --- | ---: | ---: |
| speed |350|420|
| interval |1.05s|0.85s|
| count |9|12|
| normal warning |0.75s|0.70s|
| pursuit interval |1.55s|1.25s|
| pursuit warning |0.80s|0.70s|
| pursuit radius |13|14|
| supporting waves |4|5|
| support interval |1.80s|1.50s|

The profile also supplies start delay, lance thickness/length, spiral coverage, bounded molten branches and live-during-morph behavior. Specialized patterns must explicitly implement applicable fields; a profile is not a substitute for designing the new boss's mechanics. Future bosses need their own moving coverage, compatible overlaps, phase scaling and appropriate master growth/cap. Do not assume one numeric baseline proves an encounter is hard.

## Lance retune

Lance now explicitly uses the Chapter 4 profile. Normal attacks have9 waves at1.05-second intervals, speed350 and0.78-second warnings. Hard variants have10 waves at0.82-second intervals, speed420 and0.68-second warnings. Previously both pools had only3 waves, separated by3.2/2.8 seconds, with speeds260/310. Turn growth is now0.045 capped1.55, preserving authored parameters and the shared global tuning pipeline.

His approved supporting combinations now repeat4 waves rather than adding only one. Shatter centers shift; hard waves come from opposite positions. Spiral centers move across the arena and their reach/arc coverage is larger. Molten branches move across five lanes, including the center, instead of remaining near the side walls. Charges enter from either end; winged lunges also vary axis, with an entry arrow alongside the lane warning.

Every Lance ability receives an additional warned position-lock stream. `BattleFracturePatterns.prepare` merges primary and pursuit events into one ordered target-time list, retaining separate local index maps. The current host controller distributes locks among living participants. Once locked, a circle stays at that position rather than following the Soul. Standing at the center or in a corner therefore attracts the same readable pressure as any other position. Explicit authored target schedules are preserved; invalid/clipped indices are ignored safely. Default schedules are bounded to40 target events and96 hazard records per component.

Target schedules use the resolved interval and actual normal/final component duration. Final local indices still pass through the existing global flatten/remap and per-child slicing. No new per-frame RPC, random sampling during evaluation or peer authority rule is introduced.

Committed hazards continue during a hard-profile arena morph. The controller still safely projects Souls into the changing interior and grants0.18-second grace to those actually displaced. The final corridor's one-time safe placement still grants0.35 seconds. Moving boundaries never deal damage. Anchors still lower Pressure, cancel one future compression and remove one molten branch; they do not erase all active hazards or make the whole party invulnerable.

BREAKING POINT remains78 seconds and keeps its same five stage groups plus controlled climax/final rush. Regular clips now contain two main waves plus aimed pressure rather than one main wave. Main final speeds are370, with0.8-second warnings. The strongest final thrust has base speed440, its existing1.25 charge multiplier and a1.8-second warning; pursuit markers stop for this isolated ending. Climax coverage/branch lifetimes are explicitly bounded to avoid blindly running seven full attacks at once. Phase pools, ACT/Mercy requirements, protected final, boss HP and outcomes are unchanged.

## Debug stats and validation scope

At inspection, the player's manual debug values were MAX_HEALTH=20000 in battle_participant.gd and FIGHT damage=100 in battle_model.gd. They are preserved. These values make ordinary survival and boss HP progression unrepresentative; use intentional normal values for balance judgment.

Static parser/resource/final-schema and source-reference checks are performed. Existing manual sprite animation choices are preserved during validation. No gameplay or attack-timeline simulation, automated gameplay test, multiplayer session, build/export or benchmark is run. Actual overlap safety, difficulty, touch control comfort and late-join timing require manual verification with normal stats.

Changed: enemy_definition.gd; fracture_patterns.gd; battle_controller.gd; boss_final_sequence.gd; battle_arena.gd; lance.tres and its final resource; difficulty_profile.gd and two new shared profile resources; AGENTS.md and the related battle/Chapter 4 documentation. Player debug stats and artwork are not modified.


## Lance fast final follow-ups

BREAKING POINT now opens with a 0.10-second setup, a preserved 0.8-second lane warning, base speed 520 and three thrust waves at authored 0.85-second intervals. Either seeded opening corridor uses this fast opening. Other regular final components use a 0.25-second setup; the isolated strongest final thrust retains its authored setup/warning.

Final arena morphs take 0.22 seconds. Each primary wave queues a shape change 0.12 seconds after its warning ends, alternating the clip's base shape with a compatible follow-up shape. Changes retain a 0.45-second boundary warning and at least 0.65 seconds between starts; the per-component schedule is capped at four morphs. The strongest corridor still settles/repositions before its long warning, and the final reset is fast. The shared factory's fast mode is opt-in; normal Lance morphs, Yael and other bosses keep their existing minimum durations. Existing displaced-Soul grace and host authority remain unchanged. Final duration remains 78 seconds. Parameters `morph_seconds`, `morph_followup_delay`, `morph_warning` and optional `followup_preset` are editable per final component.

Changed for this follow-up: `scripts/battle/arena_morph.gd`, `scripts/battle/lance_battle.gd`, `data/battle/finals/lance.tres`, and this document. Static parser/resource checks only; no attack-timeline simulation or gameplay tests.
