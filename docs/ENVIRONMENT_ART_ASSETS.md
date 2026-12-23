# Environment art assets - current resolution and scale profiles

Current presentation uses **v3 props/residents** with the unchanged **v2 terrain and original v2 source sheets**. The earlier follow-up notes below describe the prior exports; this section supersedes their prop sizes and scene-layout claims. No custom character artwork or gameplay scripts were changed.

## Pixel Resolution Standard

- Verified logical viewport: **640x360**, Compatibility renderer; `viewport` stretch, `expand` aspect and `integer` scale mode. Window preview remains 1280x720. Camera zoom and world/TileMap parent scales remain 1x; camera smoothing is disabled.
- Ground tiles: **16x16 source pixels displayed at 16x16 logical pixels**. Existing 256x176 terrain atlas, 128 atlas addresses and source ID 0 remain unchanged. No global TileSet/world scale adjustment.
- Runtime prop and resident PNGs are exported to their intended logical size and rendered at **1x**. Main sheets (1254x1254) are authoring sources only, excluded from import by `.gdignore`.
- Nearest filter remains the project default and is explicit on environment sprites/TileMap layers. All 35 new PNG imports use lossless compression and **no mipmaps**. No linear filtering was found in the affected pipeline.
- Added `rendering/2d/snap/snap_2d_transforms_to_pixel=true`: final CanvasItem transforms align to pixels without modifying simulation/network coordinates. Vertex snapping remains disabled.
- Offline nearest resampling reads the original trimmed source once. Do not repeatedly downscale already prepared PNGs. V3 reuses the established binary alpha/palette preparation, without smoothing or new artwork.
- Old runtime scales included 0.8889 for trees, 0.9286x0.7778 for benches, 0.9583x1.25 for buildings, 0.5x0.6667 for wall piers and 0.3 for distant houses. These discarded or unevenly repeated prepared pixels and distorted proportions. V3 uses native-size dedicated variants instead. The underlying detailed source can still have painterly color clusters; filtering alone cannot create pixel clusters absent from that source.
- Future art: deliver final logical-pixel PNGs, nearest/lossless/no mipmaps; prefer 1x, or intentional uniform integer enlargement for large characters. For other sizes, prepare an offline export rather than adding fractional scene transforms. Scene centers/foot offsets use integer pixels (even canvas dimensions).

## World Scale Standard

Measurements use the first **idle_down** frame's alpha bounds, not its transparent canvas:

| Reference | Canvas | Visible body | Presentation |
| --- | --- | --- | --- |
| Will | 64x64 | 23x42 | unchanged 1x |
| Heart | 64x64 | 23x40 | unchanged 1x |
| Mind | 64x64 | 23x42 | unchanged 1x |
| Spark | 64x64 | 23x41 | unchanged 1x |
| Leynard | 64x64 | 28x43 source, **56x86 displayed** | unchanged 2x |
| Apron resident | 56x64 | target 54px height | native 1x |
| Worker resident | 56x64 | target 58px height | native 1x |
| Courier resident | 56x64 | target 62px height | native 1x |

The playable characters are **children**, not adult scale references. Keep their existing 39-43px visible animation heights and 64x64 frame canvases unchanged. Ordinary adults should have **52-63px visible height**, approximately 1.25-1.5 times the 42px child baseline. Apron/worker/courier now use 54/58/62px visible heights on 56x64 canvases at native 1x, preserving source aspect and bottom-aligned feet. Smaller creatures or other children may remain around player height. Leynard stays 56x86 visible pixels at his existing 2x scale, noticeably larger than adults. New instances of chapter_resident.tscn inherit the 58px worker without extra scale setup.

**Replacement workflow:** instance `scenes/world/chapter1/chapter_resident.tscn`; enable Editable Children and select **Visual**. Replace its exported **Sprite Frames** resource, not the nested AnimatedSprite2D property. Animation, Align Feet and Sprite Offset remain available. Default Visual Scale is **(1,1)** with the correctly sized worker resource. For intentional variation, edit that existing Visual node's native Scale; no competing NPC system was introduced. Prefer correctly sized exports; reserve integer scale overrides for intentionally large custom creatures. New custom artwork should carry its feet at the bottom of its canvas. Existing helper alignment remains `2 - canvas_height/2`.

| Asset | V3 native pixels | Scale guidance |
| --- | --- | --- |
| House / workshop | 112x112 | several player widths; entrance storey gets 76px, roof/upper section 36px |
| Open / closed ruin arch | 80x96 | interior opening has headroom for normal players; same registration in both states |
| Street lamps, all states | 20x68 | 1.62 normal player heights; off/weak/active/warm share crop |
| Stall | 68x64 | canopy taller than player; counter width accommodates a merchant |
| Sign | 32x36 | waist/chest marker including its stone base |
| Notice board | 36x48 | slightly taller than player |
| Bench | 64x30 | two-character seat width, seat below full player height |
| Crate group | 72x32 | waist-height stacks |
| Ruin column | 40x88 | substantial ancient structure |
| Broken column / small stone stack | 64x24 / 36x20 | low debris |
| Tree / fence | 48x64 / 90x24 | canopy versus low boundary |
| Pedestal / basin / tablet | 48x40 / 56x30 / 36x44 | retain sacred object hierarchy |
| Timber brace / coupling / conduit | 14x64 / 32x32 / 48x20 | equipment scaled individually |
| Mural / covered mural | 128x56 | intentional broad wall feature, unchanged |
| Wall pier / distant house | 16x48 / 28x18 | dedicated decor exports, not fractional miniatures |

For future **door openings**, target 72-88px visible clearance for ordinary adults, while ensuring the unchanged child player fits. Canvas height alone does not prove clearance. Current building exports reallocate vertical resolution to the entrance storey, preserving both detailed facade and roof; ruin arches are 96px tall. These existing painted doors remain decorative, not new entrances or promises that Leynard enters a house. Check their apparent clearance in the editor before using this art for a functional entrance. A Leynard entrance needs at least his 86px body height plus headroom.

The stall deliberately stays 68px wide to preserve its occupied footprint and merchant location: approximately three of the current narrow 23px character bodies, with 64px canopy height. Future narrower stalls may use the 28-46px body-width guide when their actual design permits it; this one includes awning/posts.

## Composition, sorting and collision

The three exterior main-road layers expand by one 16px tile to each vertical side, adding **32px of visual road width** at straight horizontal sections. Existing approximately 40px routes now generally read as 64-80px tiled surfaces: enough for Leynard and players traveling in rows. Diagonal segments vary on the tile grid. This is presentation only: no room IDs, coordinates, spawn markers, transitions, critical triggers, interaction positions or navigation boundaries changed. The six native art scenes now contain 4187 valid cells total, versus 3985 previously.

Tall object sprites remain foot-anchored under the existing Y-sorted Objects branch, at z=0. The Pulse lamp's off and glow sprites share the new -34px center offset and 20x68 canvas; its flash script is unchanged. Story-gated open/closed/completed SpriteFrames links are preserved. Boundary piers remain fixed background decoration, outside walkable floor.

Reviewed footprints: house/workshop base blockers are 100x10 rather than 88/92x10; deliveries 64x10; bench 56x10; coupling 28x10. Stall retains its 68x10 base; lamps retain narrow 6x10 bases. Trees retain trunk/base footprints, not canopy collisions. Enlarged upper artwork does not block the player. No playable, Leynard, interaction-reach or room-boundary collider was resized. Manually check tight passages and front/behind ordering after opening the scenes.

## Reproducible exports and changed files

`tools/art/prepare_environment_v3.gd` extends the existing v2 authoring utility to reuse source slicing/palette preparation. Export dimensions are in `tools/art/environment_scale_manifest.json`. Run only as an editor authoring command: `godot --headless --editor --path . --script tools/art/prepare_environment_v3.gd`. It writes versioned sibling assets and never overwrites v2 or custom art.

Created: 32 PNGs and 33 SpriteFrames under `art/environment/props/v3/`, three PNGs and three SpriteFrames under `art/characters/monsters/generic_residents/v3/`, their 35 texture import descriptors, the v3 preparation script/UID, and the export manifest. The manifest lists every individual prop basename and size.

Modified: `project.godot`; this document; `tools/art/bake_environment_tiles.gd`; `scenes/world/arrival_wake.tscn`, `arrival_hall.tscn`, `arrival_sanctum.tscn`; `scenes/world/chapter1/pulsewake_exterior.tscn`, `hearthbeat_road.tscn`, `hearthbeat_gate.tscn`, `chapter_resident.tscn`; and the corresponding six `scenes/art/environments/*_tiles.tscn` files. Godot also refreshed local import/editor caches; these are not authored game changes.

Static inspection only: GDScript reload/parser checks, scene/resource loading, SpriteFrames texture checks, native art TileMap cell inspection, positive collision shape dimensions, texture imports and literal resource paths. Preservation hashes confirm existing gameplay/autoload/data and playable/Leynard artwork were unchanged. No gameplay sessions, automated tests, multiplayer suites, builds or exports were run.

Manual review: view West Gate, Road, Exterior and Arrival at 640x360 and integer enlargement; compare all four character bodies with residents, Leynard, lamps, doors, benches and stalls. Inspect widened roads and upper building density; check nearby interaction indicators, each lamp's flash alignment, open/sealed arches and object front/behind sorting. Functional passage, touch-device presentation and multiplayer behavior require your later manual check; static checks do not verify those.

---

## Previous v2 art pass (historical)

# Environment art assets - follow-up raster pass

Date: 2026-10-12. Development art, not final major-character designs.

## Art source and preservation

Three original image sheets were generated with the built-in image_gen tool using the imagegen skill: ruins/settlement props, utility props/minor residents, and terrain materials. The exact final prompt set is saved in art/environment/sources/v2/generation_prompts.json. No external asset pack was downloaded. Source sheets are copied into this workspace, not referenced from the Codex image output directory.

All existing images and art resources remain byte-for-byte intact. Leynard, Will, Heart, Mind, Spark, Dummy and any other existing custom art are preserved. Current scene references to the previous project-created development art now point to sibling v2 resources. The old kit remains available; the legacy Python art builder cannot overwrite these new versioned files.

Full-size generation sources sit under art/environment/sources/ with .gdignore so Godot does not import them as gameplay textures. Actual props, residents and terrain are small prepared PNGs. The raster preparation uses hard nearest-neighbor sampling, compact RGB ramps and binary transparency for crisp logical pixels. It does not alter the user's artwork.

## Directories and shared TileSet

- art/environment/props/v2/: prepared transparent prop PNGs and assignable SpriteFrames.
- art/environment/tilesets/v2/: terrain atlas, twelve 64x64 material samples, wall/boundary textures and shared TileSet.
- art/characters/monsters/generic_residents/v2/: three 32x48 resident textures and idle SpriteFrames.
- art/environment/sources/v2/: original source sheets and exact generation prompts, excluded from Godot import.
- scenes/art/environments/: the six existing script-free TileMap presentation scenes, now using the v2 TileSet.

The current tile size is **16x16**, not 32x32. veyra_environment.tres under tilesets/v2 keeps source ID 0 and all 128 existing atlas addresses. Atlas dimensions remain 256x176. No tile-map cell layout or room geometry was changed. One shared resource is retained rather than adding competing biome systems.

| Row | Material | Columns |
| --- | --- | --- |
| 0 | Cold ancient slate / waking floor | 0-7 |
| 1 | Teal ritual stone / resonance floor | 0-7 |
| 2 | Dusty violet sanctum stone | 0-7 |
| 3 | Muted moss/grass and earth | 0-7 |
| 4 | Worn roadside ground | 0-7 |
| 5 | Compact settlement earth | 0-7 |
| 6 | Beige traveled dirt / embedded stones | 0-15 edge masks |
| 7 | Gray terrace stone | 0-15 edge masks |
| 8 | Dark drainage water | 0-15 edge masks |
| 9 | Darker vegetation bank | 0-15 edge masks |
| 10 | Warm settlement paving | 0-15 edge masks |

Edge bits remain missing north/east/south/west = 1/2/4/8. Raster materials and irregular verge pixels replace the original flat center/border colors. Material sample 11 supplies cracked wall masonry. Native TileMapLayer collision/navigation remain disabled; the art TileSet adds neither physics nor navigation polygons.

## Current area improvements

**Arrival:** worn, irregular stone materials with different cold/ritual/sanctum palettes. Columns, cracked tablets, a broad Pulse pedestal, water basin, Echo shard, open/sealed stone arches and framed prophecy mural use recognizable raster silhouettes. The mural still contains three anonymous figures and the diamond motif already described by the prologue, with a covered variant before the existing Dummy flag. No new revelation or story content is introduced.

**Pulsewake Exterior:** moss-reclaimed columns/fragments, rooted foliage, maintained arrow sign, paper-covered notice, camp mat/kettle and repaired conduit. Existing object positions and route shape remain unchanged.

**Hearthbeat Road:** textured earth/verge/water, low fence, weathered bench, dented coupling and a distinctive crystal-window lamp. Ground remains readable rather than becoming dense new blocking vegetation. A reusable bush/rubble asset is available without adding new gameplay objects.

**Hearthbeat West Gate:** recognizable repaired stone-and-timber facades, roof courses, foundations, doors/windows, discreet Pulse fittings, soup stall, notice board, delivery crates and warm lamps. Raster art occupies the previous sprite bounds and foot points; scene IDs, actor positions and collision bases are unchanged.

## Props and Pulse variants

The 29 transparent prop PNGs in props/v2 are:

basin, bench, broken_column, bush, conduit, coupling, crates, fence, gate, gate_closed, house, lamp, lamp_active, lamp_warm, lamp_weak, mat, mural, mural_covered, notice, pedestal, rubble, ruin_column, shard, sign, stall, tablet, timber_brace, tree, workshop.

Each prop also has an optional *_frames.tres using idle_down so it can be assigned through the existing WorldArt hook. Static Sprite2D props keep their original dimensions/placement. The source-image shapes are prepared to fit those existing bounds, avoiding new invisible collider widths.

Pulse design uses old stone/brass housings and narrow pale aqua crystal windows. Lamp files lamp.png, lamp_weak.png and lamp_active.png share one crop/canvas registration. pulse_lamp_frames.tres additionally exposes off/weak/active plus idle_down. lamp_warm.png is a muted town-light variant.

The current roadside lamp remains event-driven by the existing ChapterDirector and pulse_lamp_visual.gd. Its existing Glow node is now a Sprite2D with active-state art, fading over the off-state image through the same alpha/timing sequence. Lower opacity provides the weak phase; separate weak/active resources are also available for later art refinements. No extra world flags, timers, RPCs or shaders were added.

Off art and Glow use the same root/foot and z=0 within the lamp subtree, with Glow drawn last. This keeps the whole prop in the existing Objects Y-sort instead of drawing the base below every player regardless of depth.

## Generic NPC appearances and replacement

Gameplay identity stays in the existing NPC/DialogueNPC configuration. Visual identity stays in its existing **Visual** child and exported **Sprite Frames** property; there is no new NPC script or parallel visual system.

The three replaceable minor-resident appearances are:

- apron_frames.tres: broad reptile-like cook in work apron (Nessa).
- worker_frames.tres: narrow moth-like worker with antennae/work cap (Orrin).
- courier_frames.tres: long-eared courier with satchel (Tavi).

These are reusable minor-monster placeholders, not designs for major characters. They use 32x48 transparent canvases, feet aligned at the bottom and idle_down only. Static NPCs do not need unused walk/directional sets.

### Replace one NPC in the Inspector

1. Open scenes/world/chapter1/hearthbeat_gate.tscn.
2. Right-click the Nessa/Orrin/Tavi instance and enable **Editable Children** if needed.
3. Select that NPC's **Visual** child, not its nested AnimatedSprite2D.
4. Assign your SpriteFrames resource to **Sprite Frames**. Prefer an idle_down animation with at least one texture frame; optional Animation/Align Feet/Sprite Offset fields are already available on this presentation node.
5. Keep the root NPC's interaction ID, position and dialogue configuration unchanged, then save the room scene.

For a single PNG, create a SpriteFrames resource, add one idle_down frame and assign the PNG there. No GDScript edit is required. Changing only the nested AnimatedSprite2D's frames is insufficient because the Visual controller refreshes those from its own exported resource.

To change the default for future residents, open chapter_resident.tscn and set its Visual / Sprite Frames. Current named instances have explicit room overrides and can be changed individually as above.

Leynard continues to use art/characters/leynard.png through his original SpriteFrames and unchanged scene hookup/scale. Player and Dummy art remains untouched. NPC render resources do not affect campaign IDs or multiplayer slot assignment.

## Future tiles and art maintenance

Open a saved *_tiles.tscn scene to paint with the shared TileSet. To add tiles, extend a working copy of the atlas and add matching atlas cells in the TileSet editor, preserving addresses currently used by existing scenes. Ground/detail z-depths and collision ownership should remain as currently configured.

The optional native authoring tool tools/art/prepare_environment_v2.gd regenerates only the versioned v2 kit from the saved sheets. It is not referenced by Main/autoloads and is not a test runner. Preserve manual edits before invoking it. Existing tools/art/bake_environment_tiles.gd now chooses v2 when available, so optional terrain rebaking does not revert the active art.

There is no runtime image slicing, art generator, terrain rebuild or new animation polling. Source sheets are ignored by Godot; prepared textures stay small. Android performance has not been benchmarked or device-tested.

## Pixel import / validation / manual work

The 47 newly imported prepared PNGs all have mipmaps/generate=false and lossless texture imports. The project remains nearest-filtered; new tile layers/static sprites explicitly use nearest. Transparent sprites have hard alpha edges and no premultiplied-alpha conversion. Source sheets have no Godot texture imports because of .gdignore.

Godot 4.7.2 static editor/resource inspection: **95 scripts, 136 scene/resource files, 3,985 valid native tile references, zero failures**. Resource existence scan: 467 literal references, no missing files. Composed scene-script inspection: 51 literal $ node references, none missing. Lamp Glow's new Sprite2D supports the same show/hide/modulate API used by its unchanged animation script.

Static property comparison found no changes to existing gameplay positions/scales, collisions, room/interactable IDs, destinations, entry markers, dialogue bindings or replication configuration. Hash comparison found no changes to existing gameplay scripts, story/dialogue/save data, UI files or existing art. Native art-only scenes were inspected; gameplay rooms were not instantiated for play.

Environment certificate-store/editor-settings permission messages and editor shutdown resource warnings remain separate from successful parser/resource inspection. No automated tests, gameplay sessions, multiplayer suite, Android build, export or benchmark was run. Raster asset previews were inspected, but runtime visual quality/Y-sort/physical-device comfort is not certified.

**Required manual setup: none.** Assets are connected and imports completed. Recommended manual review when authorized: all six rooms with actual character sprites, lamp layering while walking above/below it, mural/pedestal transitions, sprite density/contrast on phone screens, buildings relative to Leynard, and changing an NPC through the Inspector.

## Exact files created

- art/environment/props/v2/basin.png
- art/environment/props/v2/basin.png.import
- art/environment/props/v2/basin_frames.tres
- art/environment/props/v2/bench.png
- art/environment/props/v2/bench.png.import
- art/environment/props/v2/bench_frames.tres
- art/environment/props/v2/broken_column.png
- art/environment/props/v2/broken_column.png.import
- art/environment/props/v2/broken_column_frames.tres
- art/environment/props/v2/bush.png
- art/environment/props/v2/bush.png.import
- art/environment/props/v2/bush_frames.tres
- art/environment/props/v2/conduit.png
- art/environment/props/v2/conduit.png.import
- art/environment/props/v2/conduit_frames.tres
- art/environment/props/v2/coupling.png
- art/environment/props/v2/coupling.png.import
- art/environment/props/v2/coupling_frames.tres
- art/environment/props/v2/crates.png
- art/environment/props/v2/crates.png.import
- art/environment/props/v2/crates_frames.tres
- art/environment/props/v2/fence.png
- art/environment/props/v2/fence.png.import
- art/environment/props/v2/fence_frames.tres
- art/environment/props/v2/gate.png
- art/environment/props/v2/gate.png.import
- art/environment/props/v2/gate_closed.png
- art/environment/props/v2/gate_closed.png.import
- art/environment/props/v2/gate_closed_frames.tres
- art/environment/props/v2/gate_frames.tres
- art/environment/props/v2/house.png
- art/environment/props/v2/house.png.import
- art/environment/props/v2/house_frames.tres
- art/environment/props/v2/lamp.png
- art/environment/props/v2/lamp.png.import
- art/environment/props/v2/lamp_active.png
- art/environment/props/v2/lamp_active.png.import
- art/environment/props/v2/lamp_active_frames.tres
- art/environment/props/v2/lamp_frames.tres
- art/environment/props/v2/lamp_warm.png
- art/environment/props/v2/lamp_warm.png.import
- art/environment/props/v2/lamp_warm_frames.tres
- art/environment/props/v2/lamp_weak.png
- art/environment/props/v2/lamp_weak.png.import
- art/environment/props/v2/lamp_weak_frames.tres
- art/environment/props/v2/mat.png
- art/environment/props/v2/mat.png.import
- art/environment/props/v2/mat_frames.tres
- art/environment/props/v2/mural.png
- art/environment/props/v2/mural.png.import
- art/environment/props/v2/mural_covered.png
- art/environment/props/v2/mural_covered.png.import
- art/environment/props/v2/mural_covered_frames.tres
- art/environment/props/v2/mural_frames.tres
- art/environment/props/v2/notice.png
- art/environment/props/v2/notice.png.import
- art/environment/props/v2/notice_frames.tres
- art/environment/props/v2/pedestal.png
- art/environment/props/v2/pedestal.png.import
- art/environment/props/v2/pedestal_frames.tres
- art/environment/props/v2/pulse_lamp_frames.tres
- art/environment/props/v2/rubble.png
- art/environment/props/v2/rubble.png.import
- art/environment/props/v2/rubble_frames.tres
- art/environment/props/v2/ruin_column.png
- art/environment/props/v2/ruin_column.png.import
- art/environment/props/v2/ruin_column_frames.tres
- art/environment/props/v2/shard.png
- art/environment/props/v2/shard.png.import
- art/environment/props/v2/shard_frames.tres
- art/environment/props/v2/sign.png
- art/environment/props/v2/sign.png.import
- art/environment/props/v2/sign_frames.tres
- art/environment/props/v2/stall.png
- art/environment/props/v2/stall.png.import
- art/environment/props/v2/stall_frames.tres
- art/environment/props/v2/tablet.png
- art/environment/props/v2/tablet.png.import
- art/environment/props/v2/tablet_frames.tres
- art/environment/props/v2/timber_brace.png
- art/environment/props/v2/timber_brace.png.import
- art/environment/props/v2/timber_brace_frames.tres
- art/environment/props/v2/tree.png
- art/environment/props/v2/tree.png.import
- art/environment/props/v2/tree_frames.tres
- art/environment/props/v2/workshop.png
- art/environment/props/v2/workshop.png.import
- art/environment/props/v2/workshop_frames.tres
- art/environment/tilesets/v2/boundary_hedge.png
- art/environment/tilesets/v2/boundary_hedge.png.import
- art/environment/tilesets/v2/material_00.png
- art/environment/tilesets/v2/material_00.png.import
- art/environment/tilesets/v2/material_01.png
- art/environment/tilesets/v2/material_01.png.import
- art/environment/tilesets/v2/material_02.png
- art/environment/tilesets/v2/material_02.png.import
- art/environment/tilesets/v2/material_03.png
- art/environment/tilesets/v2/material_03.png.import
- art/environment/tilesets/v2/material_04.png
- art/environment/tilesets/v2/material_04.png.import
- art/environment/tilesets/v2/material_05.png
- art/environment/tilesets/v2/material_05.png.import
- art/environment/tilesets/v2/material_06.png
- art/environment/tilesets/v2/material_06.png.import
- art/environment/tilesets/v2/material_07.png
- art/environment/tilesets/v2/material_07.png.import
- art/environment/tilesets/v2/material_08.png
- art/environment/tilesets/v2/material_08.png.import
- art/environment/tilesets/v2/material_09.png
- art/environment/tilesets/v2/material_09.png.import
- art/environment/tilesets/v2/material_10.png
- art/environment/tilesets/v2/material_10.png.import
- art/environment/tilesets/v2/material_11.png
- art/environment/tilesets/v2/material_11.png.import
- art/environment/tilesets/v2/ruin_wall.png
- art/environment/tilesets/v2/ruin_wall.png.import
- art/environment/tilesets/v2/veyra_environment.tres
- art/environment/tilesets/v2/veyra_terrain.png
- art/environment/tilesets/v2/veyra_terrain.png.import
- art/environment/sources/v2/generation_prompts.json
- art/environment/sources/v2/ruins_and_settlement.png
- art/environment/sources/v2/terrain_materials.png
- art/environment/sources/v2/utility_and_residents.png
- art/characters/monsters/generic_residents/v2/apron.png
- art/characters/monsters/generic_residents/v2/apron.png.import
- art/characters/monsters/generic_residents/v2/apron_frames.tres
- art/characters/monsters/generic_residents/v2/courier.png
- art/characters/monsters/generic_residents/v2/courier.png.import
- art/characters/monsters/generic_residents/v2/courier_frames.tres
- art/characters/monsters/generic_residents/v2/worker.png
- art/characters/monsters/generic_residents/v2/worker.png.import
- art/characters/monsters/generic_residents/v2/worker_frames.tres
- art/environment/sources/.gdignore
- tools/art/prepare_environment_v2.gd
- tools/art/prepare_environment_v2.gd.uid
- docs/ENVIRONMENT_ART_ASSETS.md

## Existing files modified

- scenes/world/arrival_wake.tscn
- scenes/world/arrival_hall.tscn
- scenes/world/arrival_sanctum.tscn
- scenes/world/chapter1/pulsewake_exterior.tscn
- scenes/world/chapter1/hearthbeat_road.tscn
- scenes/world/chapter1/hearthbeat_gate.tscn
- scenes/world/chapter1/chapter_resident.tscn
- scenes/art/environments/arrival_wake_tiles.tscn
- scenes/art/environments/arrival_hall_tiles.tscn
- scenes/art/environments/arrival_sanctum_tiles.tscn
- scenes/art/environments/pulsewake_exterior_tiles.tscn
- scenes/art/environments/hearthbeat_road_tiles.tscn
- scenes/art/environments/hearthbeat_gate_tiles.tscn
- tools/art/bake_environment_tiles.gd
- docs/ENVIRONMENT_POLISH.md (follow-up pointer only)

Godot also refreshes generated editor/import caches. Existing worktree changes were preserved. No Step 21B content was started.

## Child/adult scale follow-up

Corrected the earlier assumption that the playable characters represent adults. Only the three v3 resident PNGs, their export utility, and this document changed in this follow-up. Existing SpriteFrames links, NPC positions, foot sorting, interaction ranges, player sprites and Leynard remain unchanged. Run the utility with `-- --residents-only` to regenerate these adults without touching prop exports. Static parser/resource and actual alpha-bound inspection only; no gameplay sessions or automated tests.

## Adult resident idle animation

`chapter_resident.tscn` includes an autoplaying `IdleAnimation` AnimationPlayer inherited by Nessa, Orrin and Tavi and future generic residents. Its 3.2-second looping `idle_breathing` animation moves only `Visual/AnimatedSprite2D.position` between (0,0) and (0,-1), with discrete integer-pixel keys. This is a subtle idle bob using the existing artwork, not newly drawn poses. It preserves adult dimensions, frame resources and base foot alignment; the visible feet rise by at most one pixel while the NPC root, sorting anchor, interactions and collisions stay stationary. No fractional scaling, shader, per-frame GDScript or network state is added. Clear the AnimationPlayer's Autoplay and reset its track if replacing it with a full hand-animated idle SpriteFrames resource.
