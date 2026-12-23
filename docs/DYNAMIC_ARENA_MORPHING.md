# Dynamic arena morphing

Step 24A adds designed convex battle geometry without changing the previous bosses' rectangular movement. The host still owns gameplay, damage and attack selection. No new autoload, physics arena scene or network backend is introduced.

## API and geometry

`BattleArenaMorph` is a pure reusable model. `set_shape(preset)`, `set_size(Vector2)`, `set_aspect_ratio(ratio)`, `set_center(Vector2)`, `morph_to(preset, at, seconds)`, `block_regions(state, normalized_rectangles)` and `reset_arena()` produce compact authored states. A host assembles `arena_steps` in an attack packet. `sample(schedule, elapsed)` provides the current polygon, bounds, warning and movement status; `local_point(uv, geometry, radius)` and `clamp_point(point, geometry, radius)` are shared by attacks, authoritative movement and rendering. Future bosses can reuse these APIs without manipulating collision nodes.

Presets: STANDARD (288x112), WIDE (336x96), TALL (192x152), NARROW_HORIZONTAL (320x80), NARROW_VERTICAL (168x152), SMALL (208x80), LARGE (336x152), DIAMOND (288x136), SHIFT_LEFT and SHIFT_RIGHT (256x112 centered 16 pixels left/right). Sizes clamp to at least 168x80 and at most 336x152. The display fits a fixed 352x160 logical envelope, preserving actual differences in size instead of zooming each shape back to the same screen rectangle. World/UI target resolution remains 640x360.

All presets have eight corresponding vertices, including collinear edge midpoints. Interpolation between them stays convex. The diamond has a true angled boundary, not a rectangular collision approximation. The standard center is (144,56); designed shifts stay within the display envelope. `set_center` is intentionally bounded to the same safe range. Arbitrary procedural geometry is not supported.

`block_regions` accepts up to four designed, non-overlapping normalized rectangular exclusions. They must fit inside the preset and leave usable passages. Blocks activate only when their morph completes, have visible solid rendering, and enter the same safe clamp. Cracked Guard demonstrates a small central reinforcement exclusion. Molten ground is a separate temporary damaging hazard, not an invisible movement wall.

## Timing, warnings and safety

Normal morphs last 0.4-1.0 seconds, dramatic morphs can last up to 1.5. Each state includes a 0.65-second warning; the boundary changes color and displays small fracture marks before/during motion. Hosts author ordered, non-overlapping transitions, with the first damaging Lance action starting after the opening morph settles.

The authoritative controller samples the geometry before target locking and movement. `clamp_point` clips an inward-offset convex polygon by its edge half-planes, then returns the closest valid interior point. Soul radius is included, so sprite centers cannot sit on/outside a wall. Inset polygons are cached by radius within a geometry sample and reused by all Souls/hazards. No collision resources are rebuilt.

A moving wall repositions an affected Soul safely and grants 0.18 seconds of personal safety grace. The Chapter4 hard profile keeps committed hazards live during morphing; only Souls actually displaced by the boundary receive the safety grace. The legacy/default option can still suppress hazards during morphing when explicitly authored. Moving walls never deal crush damage. See BOSS_DIFFICULTY.md for the current pressure retune. The strongest final rush has a one-time host reposition event after the corridor settles: living Souls are spaced at the far side, with 0.35-second reposition grace, before target locking and the longer thrust warning.

Each normal Lance attack authors a return to STANDARD before its end. BREAKING POINT returns to STANDARD during its final 1.1 seconds, after the last rush. Every non-dodge phase clears model geometry and the native attack packet; `clear_attack` clears rendering/timelines/arena actor. New battles reset model geometry. Defeat, Mercy, boss death and empty-party cancellation use the same phase reset. Scene teardown/disconnect destroys the session-local model; no shape or timer is saved. One player's death does not change the shared geometry underneath surviving teammates.

## Host authority and coordinates

Lance's authored states (preset, size, center, timing and optional blocks) travel in the current reliable attack snapshot. Clients sample those host-selected states against the existing synchronized attack clock; they do not choose geometry or seed independent dimensions. A late join receives the current packet, parameters, target locks and Soul frame through the existing readiness flow. No boundary vertex RPCs are sent every frame.

`BattleFracturePatterns` stores normalized spawn positions. It queries current bounds and clamps centers through the current polygon. Targeted attacks consume the existing host-locked target positions. Their direct movement speed uses the resolved authored speed. Host hit detection and drawing use the same records and geometry; rendering clips shapes against the exact convex boundary. No hardcoded original width/height determines Lance hazard lanes. Earlier attacks retain their existing coordinate pipeline.

The shared global tuning helper is applied once before normal/final target schedules are prepared. It still honors user-edited speed, cadence, size and warning parameters. Author normal/hard attacks in data/enemies/lance.tres and final combinations/presets in data/battle/finals/lance.tres.

## Pressure and Anchors

`BattleFracturePressure` provides reusable battle-only tier/advance/stabilize operations on the existing enemy-state dictionary: LOW below34, MEDIUM below67, HIGH below90, CRITICAL at90+. Normal progression adds6 per attack, or2 after Stay Calm. Pressure clamps0-100; BREAKING POINT starts at least90. It affects morph duration, approved combinations and an additional mid-attack shape change. Damage is not multiplied by Pressure.

Two normalized A anchors are available per dodge phase. The authenticated Action RPC checks session, battle ID/turn/phase, loaded membership, living Soul, proximity within24, cooldown and whether that anchor is consumed. Each accepted use removes18 Pressure, removes the left molten branch, and can replace ONE upcoming compression with STANDARD. It changes only a future state, never rewrites a running morph or removes committed hazards. The strongest final corridor is protected from cancellation. Each anchor is consumed once per phase; cooldown is3 seconds. This is cosmetic/state metadata in existing battle snapshots, not a new input action or per-frame RPC.

## Validation limits

Only static validation was authorized. Parser/resource checks, preset vertex/winding/envelope inspection, scene/replication/entry reference checks, final resource validation and story/dialogue schemas are checked. No attack timeline, movement/collision simulation, gameplay scene, multiplayer suite, export, build or benchmark was run. Manually verify nearest-interior behavior at every morph corner, temporary blocks, interpolation, safe windows, four-Soul spacing, final teleport warning, actual mobile sizes, touch Action, all overlap routes, pause/disconnect/late join/reset and performance before accepting balance.


The original Step24A numeric baseline is superseded by [BOSS_DIFFICULTY.md](BOSS_DIFFICULTY.md): Lance has denser repeated waves, host-locked pursuit markers, moving molten/spiral coverage and live hazards during safe arena morphs.


## Step 24B rotation extension

Yael reuses this geometry pipeline with authored `rotation` degrees, fit to the same mobile envelope. Rotation is interpolated as an angle and aligned vertex offsets, not a linear collapse of opposite vertices. The model and drawing sample the same schedule. The shared portrait/HUD/touch controls stay upright. Yael uses a separate Awakening/field helper, not Lance's Pressure/anchor rules. See [YAEL_BATTLE_SYSTEMS.md](YAEL_BATTLE_SYSTEMS.md).
