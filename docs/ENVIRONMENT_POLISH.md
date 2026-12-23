# Environment / TileSet polish

Follow-up: current room references now use the versioned raster assets documented in ENVIRONMENT_ART_ASSETS.md. The original kit below is retained unchanged.

This pass changes presentation in the six existing Arrival/First Beat rooms. Room IDs, camera, room dimensions, story, interactions, players, NPC roles, transitions, puzzle layout and collision geometry remain unchanged. No new content area or gameplay system was added.

## Visual changes

| Room | Treatment |
| --- | --- |
| ArrivalWake | Cold slate floor variants/cracks, textured masonry border and wall piers, awakening diamond inlay, carved tablet, basin, pedestal and Echo shard. Quiet central negative space remains. |
| ArrivalHall | Teal-slate ritual floor, pedestal diamond/feed inlay, repaired masonry fragments, supply crates and sealed/open passage art using existing story-driven world-art hooks. Pedestal completed_frames remains assigned so completion keeps the new artwork. |
| ArrivalSanctum | Dusty violet-gray floor, deliberate inlay/wall framing and a three-figure mural with a covered variant before the Dummy outcome. Existing Dummy art is unchanged. |
| PulsewakeExterior | Muted grass/earth, tile-edged bent road and terrace, leafy bank, layered trees, broken columns/brace, maintained waystone, notice, travel mat, conduit and distant roof. |
| HearthbeatRoad | Traveled dirt tiles, bank/water variants, roadside trees, bench/fence, coupling, marker, distant settlement and dented lamp. The existing lamp's Glow child and event script are preserved; only its drawing/window alignment changed. |
| HearthbeatGate | Maintained paving, warm timber/stone facades, shutters/roof courses, useful-size door fronts, stall counter, parcels, lamps, notice board and road signage. Building faces extend upward visually; their original foot anchors/widths/colliders do not move. |

Original flat terrain polygons are retained hidden as authoring masks. Original solid-prop Body polygons are retained hidden beside their replacement Sprite2D, while Blocker/Shape nodes remain exactly where they were. No invisible new TileSet collisions were introduced. Nonblocking inspections remain nonblocking, matching existing gameplay.

## Shared tiles

art/environment/tilesets/veyra_environment.tres uses the 256x176 veyra_terrain.png atlas and 16x16 tiles. There are 128 authored tiles. Source ID is 0. Six saved, script-free visual scenes under scenes/art/environments/ contain ordinary editable TileMapLayer nodes.

| Atlas row | Purpose | Columns |
| --- | --- | --- |
| 0 | Waking slate | 0-7 floor variants |
| 1 | Resonance slate | 0-7 floor variants |
| 2 | Sanctum violet slate | 0-7 floor variants |
| 3 | Exterior grass/earth | 0-7 ground variants |
| 4 | Roadside ground | 0-7 ground variants |
| 5 | Settlement ground | 0-7 ground variants |
| 6 | Dirt road | 0-15 edge masks |
| 7 | Stone terrace | 0-15 edge masks |
| 8 | Water channel | 0-15 edge masks |
| 9 | Bank | 0-15 edge masks |
| 10 | Town paving | 0-15 edge masks |

For edge rows, column bits mean a missing north/east/south/west neighbor: 1/2/4/8. The layers are baked from current polygon silhouettes, not rebuilt or polled during gameplay. This is a small explicit tile palette rather than an automatic terrain/navigation framework. Ground depth is -19 and terrain detail -14; existing actors retain their Y-sort. Border textures follow the original Line2D points and 16-unit width.

All art layers disable collision and navigation. The TileSet has no physics/navigation/occlusion data. Existing room/prop collision nodes remain the sole collision source.

## Props / resident art

A restrained set of 25 small pixel-art PNG props and corresponding optional SpriteFrames resources is organized under art/environment/props/. They cover existing columns, brace, trees, bench/fence, coupling, building fronts, stall, crates, lamps, signs/notices, traveler mat, pedestal/tablet/basin, mural/covered mural, open/sealed gates, shard and conduit. They use stone/wood/leaf neutrals, sparse pale Pulse accents and soft lamp gold. No shader lighting, weather or per-frame decoration code was added.

The three generic resident variants share residents.png: apron, worker and courier. Each has a 32x48 frame with a simple horned monster silhouette, muzzle and work clothes. Nessa/Orrin/Tavi keep their original roles, positions and interaction data; their existing world_art_visual now receives these separately assignable SpriteFrames. chapter_resident.tscn defaults to the worker variant.

Leynard's boar sprite, SpriteFrames, scene files, resource paths, role, positions and current 2x scale are untouched. Player and Dummy custom sprites are also untouched. Art does not replace the host's character IDs or any synchronized gameplay identity.

## Editing and optional regeneration

No manual setup is required. Open the six existing room scenes normally; dependencies are already assigned. PNG import and nearest filtering are configured through the existing project plus explicit nearest filtering on new sprites/layers.

To hand-paint terrain, open the relevant saved *_tiles.tscn scene and edit its TileMapLayers using the shared TileSet. To replace props, swap their Texture2D/SpriteFrames while keeping existing foot anchors and gameplay collider data.

The following authoring commands are optional, not startup dependencies and not tests:

- python tools/art/build_environment_assets.py: writes only this new development art kit and resources; it does not read or overwrite player/Leynard/custom art.
- godot --headless --editor --path . --script tools/art/bake_environment_tiles.gd: saves the six native visual scenes from retained terrain masks. It inspects PackedScene data and creates only native art nodes; it does not instantiate gameplay rooms.

Regeneration overwrites this kit's generated assets/painted layers, so preserve later hand edits before using it. Neither tool is referenced by Main or an autoload. No runtime art generator was introduced.

## Validation and limits

Godot 4.7.2 editor resource/parser inspection passed: 94 scripts, 102 scene/resource files, zero failures. The atlas reports 16x16 tile size and 128 tiles. Native art-only scene inspection found 576/576/576/753/753/751 cells respectively across the six rooms, all referencing valid atlas tiles, with collision/navigation disabled.

A static before/after comparison found no changes to existing room positions, collision shapes/sizes/layers/masks, interaction IDs, room IDs, destinations, entry spacing/facing, dialogue bindings or replication configuration. SHA-256 comparison confirmed that gameplay scripts/data, base Room, and Leynard image/frames/scenes were unchanged. Literal resource checks found no missing files.

The usual environment certificate-store/global editor-settings permission errors and editor shutdown RID/ObjectDB warnings were recorded separately from parser/resource results. No gameplay session, automated test, Android build, export or benchmark was run.

Manual editor/device review is still needed for overall composition with actual player/Leynard sprites, building scale, occlusion at prop feet, exit readability, mobile safe areas/control coverage and art appearance during the lamp/pedestal/mural state changes. Collision behavior was not exercised in gameplay; only its unchanged structure was inspected.

## Files modified

- scenes/world/arrival_wake.tscn
- scenes/world/arrival_hall.tscn
- scenes/world/arrival_sanctum.tscn
- scenes/world/chapter1/pulsewake_exterior.tscn
- scenes/world/chapter1/hearthbeat_road.tscn
- scenes/world/chapter1/hearthbeat_gate.tscn
- scenes/world/chapter1/chapter_resident.tscn
- docs/CHAPTER_1_FIRST_BEAT.md (visual-pipeline description only)

## Files created

Generated PNG import sidecars and the authoring script UID are included:

- art/environment/props/basin.png
- art/environment/props/basin.png.import
- art/environment/props/basin_frames.tres
- art/environment/props/bench.png
- art/environment/props/bench.png.import
- art/environment/props/bench_frames.tres
- art/environment/props/broken_column.png
- art/environment/props/broken_column.png.import
- art/environment/props/broken_column_frames.tres
- art/environment/props/conduit.png
- art/environment/props/conduit.png.import
- art/environment/props/conduit_frames.tres
- art/environment/props/coupling.png
- art/environment/props/coupling.png.import
- art/environment/props/coupling_frames.tres
- art/environment/props/crates.png
- art/environment/props/crates.png.import
- art/environment/props/crates_frames.tres
- art/environment/props/fence.png
- art/environment/props/fence.png.import
- art/environment/props/fence_frames.tres
- art/environment/props/gate.png
- art/environment/props/gate.png.import
- art/environment/props/gate_closed.png
- art/environment/props/gate_closed.png.import
- art/environment/props/gate_closed_frames.tres
- art/environment/props/gate_frames.tres
- art/environment/props/house.png
- art/environment/props/house.png.import
- art/environment/props/house_frames.tres
- art/environment/props/lamp.png
- art/environment/props/lamp.png.import
- art/environment/props/lamp_frames.tres
- art/environment/props/lamp_warm.png
- art/environment/props/lamp_warm.png.import
- art/environment/props/lamp_warm_frames.tres
- art/environment/props/mat.png
- art/environment/props/mat.png.import
- art/environment/props/mat_frames.tres
- art/environment/props/mural.png
- art/environment/props/mural.png.import
- art/environment/props/mural_covered.png
- art/environment/props/mural_covered.png.import
- art/environment/props/mural_covered_frames.tres
- art/environment/props/mural_frames.tres
- art/environment/props/notice.png
- art/environment/props/notice.png.import
- art/environment/props/notice_frames.tres
- art/environment/props/pedestal.png
- art/environment/props/pedestal.png.import
- art/environment/props/pedestal_frames.tres
- art/environment/props/ruin_column.png
- art/environment/props/ruin_column.png.import
- art/environment/props/ruin_column_frames.tres
- art/environment/props/shard.png
- art/environment/props/shard.png.import
- art/environment/props/shard_frames.tres
- art/environment/props/sign.png
- art/environment/props/sign.png.import
- art/environment/props/sign_frames.tres
- art/environment/props/stall.png
- art/environment/props/stall.png.import
- art/environment/props/stall_frames.tres
- art/environment/props/tablet.png
- art/environment/props/tablet.png.import
- art/environment/props/tablet_frames.tres
- art/environment/props/timber_brace.png
- art/environment/props/timber_brace.png.import
- art/environment/props/timber_brace_frames.tres
- art/environment/props/tree.png
- art/environment/props/tree.png.import
- art/environment/props/tree_frames.tres
- art/environment/props/workshop.png
- art/environment/props/workshop.png.import
- art/environment/props/workshop_frames.tres
- art/environment/tilesets/boundary_hedge.png
- art/environment/tilesets/boundary_hedge.png.import
- art/environment/tilesets/ruin_wall.png
- art/environment/tilesets/ruin_wall.png.import
- art/environment/tilesets/veyra_environment.tres
- art/environment/tilesets/veyra_terrain.png
- art/environment/tilesets/veyra_terrain.png.import
- art/environment/tilesets/wood_grain.png
- art/environment/tilesets/wood_grain.png.import
- art/characters/monsters/generic_residents/apron_frames.tres
- art/characters/monsters/generic_residents/courier_frames.tres
- art/characters/monsters/generic_residents/residents.png
- art/characters/monsters/generic_residents/residents.png.import
- art/characters/monsters/generic_residents/worker_frames.tres
- scenes/art/environments/arrival_hall_tiles.tscn
- scenes/art/environments/arrival_sanctum_tiles.tscn
- scenes/art/environments/arrival_wake_tiles.tscn
- scenes/art/environments/hearthbeat_gate_tiles.tscn
- scenes/art/environments/hearthbeat_road_tiles.tscn
- scenes/art/environments/pulsewake_exterior_tiles.tscn
- tools/art/bake_environment_tiles.gd
- tools/art/bake_environment_tiles.gd.uid
- tools/art/build_environment_assets.py
- docs/ENVIRONMENT_POLISH.md
