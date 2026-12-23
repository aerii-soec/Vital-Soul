# Soul Links / Connection Threads

BattleSoulLinks is a battle-only RefCounted helper. BattleController owns its runtime; BattleModel retains movement, health, commands and outcomes. The helper never moves a Soul and never globally transfers normal projectile damage. Existing Rjay FREE/RAIL/PHASE/ORBIT and Janella Flow implementations remain intact. Jhanell uses FREE movement with a link overlay; optional resource fields default off for all previous enemies.

## Authority and transport

The host prepares link_steps once from the same battle-ID/turn seed as attack selection. A step describes at, active, formation, rotation, max_distance, tension_seconds, grace, paths, moving_paths, gather, command_seconds, release_warning and farewell. Final sequences opt into link_theme and supply one global schedule across their children. Existing reliable battle snapshots carry this schedule and locked targets; existing 20Hz MultiplayerSynchronizer frames add at most three link records: endpoint peer IDs, tension, burst/cooldown and proximity state. Line points are rendered locally from existing synchronized/interpolated Soul positions. No per-frame RPC, new manager, new button or projectile-position stream exists.

Normal maximum distances are 168-184 world units (arena 288x112), initial/changed formation grace is 1.4s and ordinary overstretch takes 2.2s to reach a Pulse burst. Returning within range decays tension. A burst requests one existing hit for each endpoint, obeying DEFEND and hit grace; duplicate requests for the same Soul in one tick are removed. Two-second link cooldown prevents repeated bursts. Ordinary hazards damage only the Souls actually overlapping them.

During Gather / Release only, the RELEASE cue also warns against staying within 36 units of a partner/echo. After the authored 1.25-1.4s reaction warning, proximity tension builds with a bounded remaining-phase window. KEEP SPACE, dashed critical segments and a warning glyph communicate the specific shared positioning rule. It is not global shared damage, a physics constraint or a teammate dragging mechanic. GATHER uses a broad central safe field, not a requirement to overlap.

## One to four living Souls

One living Soul links to an Echo Anchor: a locally drawn memory marker, not a second participant or physics body. Its path interpolates deterministic waypoints; Separate Paths uses a different nearby lane. Entering/leaving path mode blends anchor position over 1.4s. There is no RNG or frame-history accumulation in anchor motion, and no separate network position is needed.

Two Souls form a pair. Three form a chain. Four alternate two pairings and chain formations according to the authored schedule. Formation changes are previewed with LINK SHIFT 1.4s in advance. Compatible steps retain links and pressure so rapid mini-clips cannot reset tension indefinitely. Actual endpoint changes and living-roster changes reset tension and grant grace. Death/disconnect recomputes from current living participants, including a solo anchor when one remains. Dead/disconnected endpoints are never kept as invisible constraints.

Safe thread: thin stable line. Strained: thicker line plus midpoint marker. Critical: flashing dashed segments and ! glyph. These cues remain meaningful without color or sound. Anchor has an ECHO label and outline. Numbered, character-colored lane outlines identify Separate Paths; only the local player's lane-exclusion hazards are rendered as full pressure regions, while host collision validation selects the intended peer explicitly. Lane widths are 48 normally and 44 in the simplified climax, with adjacent lanes and slow +/-8 hard-variant movement. No lane teleports players.

## Targeted attack integration

Shared Burden extends the existing marker-locking path with partner_targets. A primary marker captures the selected living Soul's position and a secondary marker captures a linked partner/anchor position. The echo starts later and receives its own full warning. Pulses are ordinary AoE geometry, not direct copied damage. Gather / Release uses target_groups to capture all living Soul positions once per RELEASE. These arrays are sent only at the existing reliable marker-lock events. Composite child timelines update their local target slices without recreating geometry or resetting elapsed time. The final overlap keeps at most two authored target streams.

Separate Paths tags cached exclusion rectangles with for_peer. Existing host hit checks ignore these records for other members. Formation/position pressure and hazards remain separate components. Memory Bloom uses warned gapped flowers and delayed echoes with cached geometry and restrained petal motifs. All effects stay inside the arena; expanding outlines use the existing clipped arc renderer.

## Identity ACT support

BattleParticipant carries the selected character ID supplied by the host-owned world actor. Optional BattleActDefinition.affirms_identity and requires_named_party fields reuse normal ACT resolution. NAME YOURSELF expands {character} to the actual selected Will/Heart/Mind/Spark and records affirmation by stable player ID, in battle-only state. REACH OUT requires all currently living participants to have affirmed; dead/disconnected participants cannot block it. No battle-name flags persist into the campaign and other ACT resources default unchanged.

## Cleanup and budgets

Link runtime and rendering clear at every non-DODGE phase, battle exit, scene/world destruction, Mercy, death and room transition. Formation records reset on death/disconnect. The final farewell step disables all links and hazards, pauses, then renders a harmless pulse through each living Soul at the same time. Joystick input remains ordinary during this beat.

At most three runtime threads, four real Souls, one drawn anchor and five cached child timelines are active. No particles or thread physics bodies are created. Records are allocated on formation changes, target groups at marker locks, and compact snapshots through existing transport. Existing frame dictionaries continue their normal update behavior. No benchmark or gameplay session was authorized, so these are implementation budgets rather than measured performance claims.

Static validation loads scripts/resources, checks metadata/path/schema/target streams and validates authored final combinations. It does not tick the model, helper or Timeline. Manually check phone readability, pressure warnings, latency, 1/2/3/4-player formations, deaths/disconnects, lane fairness, both final gates and cleanup before shipping.
