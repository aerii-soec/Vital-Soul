# Chapter 4 environment art pass

The FRACTURES rooms now use a dedicated editable TileSet and ten baked terrain scenes instead of the dimmed Pulseworks floor. The palette combines cool chipped slate, repaired taupe road slabs, worn iron/timber and small mint Pulse details. New native sprites replace the geometric bridge anchors, routing console and repair stations, plus warning/analysis markers, braces, scaffolds, masonry and supply props. Cliff/chasm presentation surrounds the bridge and old scaffold path; service obstacles use conduits. Existing character/boss PNGs and SpriteFrames are preserved, including Lance's empty editable resource.

## Assets and preparation

- Runtime props: `art/environment/props/chapter4/` (16 PNGs).
- Shared TileSet: `art/environment/tilesets/chapter4/fracture_environment.tres`.
- Terrain texture: `art/environment/tilesets/chapter4/fracture_terrain.png`, 160x160, 64 tiles.
- Native material swatches: slate, repaired_road, scaffold_wood, service_stone (64x64 each).
- Ten baked scenes: `scenes/art/environments/chapter4/*_tiles.tscn`.
- Authoring sources, generation prompts and dimensions: `art/environment/sources/chapter4/`. Sources are excluded from Godot imports/exports by .gdignore.
- Reproducible offline export: `tools/art/prepare_chapter4_art.gd` (run using Godot --headless --path . --script tools/art/prepare_chapter4_art.gd).
- Art-only rendering tool: `tools/art/preview_chapter4_art.gd`; it creates plain art nodes and a static player frame without instantiating Room, Player, battle, interaction or AI scenes.
- Ten art-only rendered previews: `docs/previews/chapter4/`; this folder is also excluded from Godot import/export.

Source sheets were generated using the built-in image_gen tool. Exact final terrain and prop-layout prompts are recorded in generation_prompts.json. The initial prop sheet is retained as the edit reference; the padded square revision is used for exports. Godot's existing native image preparation approach handles cell extraction, binary alpha/color ramps and nearest-only export. No runtime image generation, asset extraction or resampling occurs.

| Prop | Native canvas |
| --- | --- |
| `analysis_terminal.png` | 40x48 |
| `bridge_anchor.png` | 48x36 |
| `bridge_deck.png` | 60x52 |
| `broken_buttress.png` | 72x64 |
| `buttress.png` | 72x96 |
| `conduit.png` | 64x36 |
| `flow_pump.png` | 64x56 |
| `foundation.png` | 56x56 |
| `inactive_terminal.png` | 40x48 |
| `iron_brace.png` | 80x64 |
| `relay.png` | 48x64 |
| `routing_console.png` | 48x48 |
| `scaffold.png` | 96x80 |
| `stone_blocks.png` | 72x48 |
| `supplies.png` | 64x40 |
| `warning_sign.png` | 32x40 |

Character scale remains the current 640x360 game standard: child bodies about42px tall, adult residents taller, large architecture about80-96px. Props render at1x, with integer foot offsets from their actual PNG canvas sizes. No player, NPC, Lance or camera scale was modified.

## Tiles, sorting and gameplay preservation

Ground tiles remain16x16. Each atlas cell has two extruded pixels on every side (margins2, separation4), avoiding sampling a neighboring tile. All prop alpha is binary with at least two transparent pixels around the canvas. Runtime imports are lossless, with mipmaps disabled; nearest filtering remains explicit. Native transforms and the existing pixel snapping preserve crisp edges.

The two static TileMap layers use one shared atlas. There is no per-frame tile mutation, particle pool, new light/shadow rendering or gameplay node added. The new atlas and16 props total321216 raw RGBA bytes; the used64x64 slate swatch adds16384 bytes (about330KiB combined, excluding engine/import overhead). Other material swatches are authoring exports and are not preloaded by gameplay. Only the active room loads its terrain.

Tall sprites stay foot-anchored in the existing Y-sorted Objects tree. Environment overlays remain behind gameplay. World status/progress captions moved to the lower center margin to avoid drawing across equipment and the player. Mobile button layouts are unchanged.

All body/collision shapes, interaction IDs/positions/reach, room registry/links, spawn markers, choices, puzzle timing and host authority remain unchanged. Visual obstacle footprints follow existing bodies; chasms are an appearance change to their previously solid blocked areas. Bridge decks/anchor highlights still react to the same synchronized state. Console/station sprites redraw only on state changes, not on a new frame loop.

## Validation

Inspected native exports and rendered all ten art-only frames with the Compatibility renderer at640x360. Reviewed road, bridge, service and stabilizer compositions against an unchanged static child-player frame. The bridge composition was revised after the first render to replace dense repeated rubble with readable chasms. Previews are art-only compositions, not proof of gameplay collision or UI testing.

Static asset inspection:16 padded/binary-alpha props,64 valid16px tiles, exact atlas edge extrusion, lossless/no-mipmap import settings and tool/parser checks passed. Existing serialized campaign checks still report67 rooms,21 Chapter4 exit links and42 Chapter4 interactables with no missing reference/replication/entry paths. Full project parser/resource checks are also performed.

No gameplay tests, multiplayer sessions, build/export or performance benchmark were run. Actual Android visibility, in-game occlusion with moving actors, critical bridge states and device frame time still need manual verification; no FPS claim is made.

## Files changed

Added:16 prop PNGs and their Godot imports; terrain atlas/four swatches/TileSet and imports; ten terrain scenes; generated authoring sources/manifests/prompts with .gdignore; two art preparation/preview tools; fracture_obstacle_visual.gd; this document and ten excluded art previews.

Modified:the ten room scenes under scenes/world/chapter4/, the reusable fracture_control.tscn and its script, scripts/art/fracture_environment.gd. Updated CHAPTER_4_FRACTURES.md to point to this art pass. No other chapter's TileSet or source art was replaced.
