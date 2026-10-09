# Step 16 — Art Pipeline Report

Later update: playable characters now load individual resources from will/heart/mind/spark and are assigned to multiplayer slots. Monsters also have connected overworld resources and battle definition art hooks. Use `docs/PLAYABLE_CHARACTERS.md` and `docs/MONSTER_SPRITES.md` for the current replacement workflows; the report below describes the original Step 16 implementation.

## 1. Files created

- `docs/ART_SPEC.md`
- `docs/ART_ASSET_MANIFEST.md`
- `docs/STEP_16_ART_PIPELINE.md`
- `scripts/art/player_art_sprite.gd`
- `scripts/art/player_art_sprite.gd.uid`
- `scripts/art/world_art_visual.gd`
- `scripts/art/world_art_visual.gd.uid`
- `scenes/art/world_art_visual.tscn`
- `art/characters/playable/placeholder_sprite_frames.tres`

Also created one empty `.gitkeep` in each of the 30 leaf art folders listed below. No final images or fabricated production animation sets were generated. The new SpriteFrames resource contains the exact existing placeholder atlas regions, names, frame durations and speeds.

## 2. Files modified

- `project.godot`
- `scenes/player/player.tscn`
- `scenes/npc/guide.tscn`
- `scenes/npc/dummy_encounter.tscn`
- `scenes/npc/leynard.tscn`
- `scenes/npc/arrival_dummy.tscn`
- `scenes/world/objects/arrival_inspectable.tscn`
- `scenes/world/objects/echo_shard.tscn`
- `scenes/world/objects/resonance_pedestal.tscn`
- `scenes/world/objects/arrival_gate.tscn`
- `scenes/battle/battle_layout.tscn`
- `scenes/battle/soul.tscn`
- `scripts/dialogue/dialogue_npc.gd`
- `scripts/battle/battle_encounter.gd`
- `scripts/arrival/arrival_npc.gd`
- `scripts/arrival/arrival_dummy.gd`
- `scripts/arrival/echo_shard.gd`
- `scripts/arrival/resonance_pedestal.gd`
- `scripts/arrival/arrival_gate.gd`
- `scripts/battle/enemy_presentation.gd`
- `scripts/battle/soul_presentation.gd`

Existing actor/prop behavior scripts changed only to move their drawing/redraw hooks into Visual children. Pedestal count setters now also request a Visual redraw. Battle presentation scripts only gained optional-art rendering; battle rules, hazards and hit checks were not edited.

Project settings changed only by adding texture importer defaults: mipmaps/generate=false, process/fix_alpha_border=true, process/premult_alpha=false. Nearest filtering, 640×360 viewport, landscape, stretch, Compatibility renderer and UI-specific filtering overrides were already configured and were preserved.

Godot editor import refreshed generated `.godot/` caches. Those tracked caches were not reverted over existing user changes.

## 3. Folders created

Leaf namespaces (each contains .gitkeep):

- `art/characters/playable/will/`
- `art/characters/playable/heart/`
- `art/characters/playable/mind/`
- `art/characters/playable/spark/`
- `art/characters/npcs/`
- `art/characters/monsters/leynard/`
- `art/battle/enemies/`
- `art/battle/souls/`
- `art/world/tiles/ruins/`
- `art/world/tiles/grassland/`
- `art/world/tiles/forest/`
- `art/world/tiles/swamp/`
- `art/world/tiles/snow/`
- `art/world/tiles/desert/`
- `art/world/tiles/lava/`
- `art/world/props/ruins/`
- `art/world/props/nature/`
- `art/world/props/interior/`
- `art/world/props/magical/`
- `art/world/buildings/`
- `art/world/effects/`
- `art/ui/dialogue/`
- `art/ui/battle/`
- `art/ui/choices/`
- `art/ui/mobile/`
- `art/ui/icons/`
- `art/effects/world/`
- `art/effects/battle/`
- `art/effects/soul/`
- `art/effects/weather/`

Their parent art directories were created too: 39 directories below art in total. Added `scripts/art/` and `scenes/art/` for the reusable visual components. No story/gameplay IDs were renamed. The current saved selected_character ID is will; the other protagonist folders do not imply newly implemented character selection.

## 4. Sprite standards

- Tiles: 32×32; environments generally use multiples of 32.
- Players and humanoid NPCs: 32×48 per frame.
- Small monsters: approximately 32×32–32×48; medium: 48×48–64×64; large: 64×96 or larger.
- Souls: recommended 16×16 visual, with the existing gameplay radius of 5 unchanged.
- Existing player placeholder remains 16×24, not falsely labeled production art.
- Transparent RGBA, equal frame sizes, consistent foot pivots, no clipping and independent collision.
- Existing player footprint 10×8, interaction circle radius 12, NPC areas, collision layers and authoritative root transforms remain unchanged.

See ART_SPEC.md for the exact feet/pivot convention, texture imports, mobile readability and battle-art space limits.

## 5. Animation names

Required player animations:

`idle_down`, `idle_up`, `idle_left`, `idle_right`, `walk_down`, `walk_up`, `walk_left`, `walk_right`.

Optional future player animations:

`run_down/up/left/right`, `interact_down/up/left/right`, `hurt`, `special`, `victory`.

NPCs preferably use directional idle; directional walk remains optional. A static NPC can use a single idle. Dedicated left/right art is required for asymmetric designs. Missing optional animations are not required by the adapters.

## 6. Scene restructuring

Player keeps its existing CharacterBody2D root and AnimatedSprite2D path because networking/smoothing use that path. Its existing animations were moved to an external shared resource. The sprite gained a presentation-only adapter with a Character Frames resource slot, validation/fallback and height-based visual foot alignment. No controller or network script changed.

Guide (and inherited Guard), Leynard, Arrival inspectables, both overworld Dummy scenes, Echo, pedestal and gate gained:

`Visual → AnimatedSprite2D`.

Visual owns optional SpriteFrames and the existing placeholder geometry. It reads existing story flags for presentation only; it never writes story, transforms of gameplay roots, collision or revision. Mural obscured/revealed and resolved Dummy/gate/pedestal states preserve their existing fallback drawings. Pedestal progress text stays available with real art.

EnemyPresentation and Soul gained an optional centered Visual child. Enemy's original shape stays visible when no usable art is supplied. Soul's original numbered placeholder and number overlay remain; tint/interpolation remain presentation only. Enemy models, attacks, ACT resources and collision calculations are untouched.

World/Room/Objects/Players Y sorting remains unchanged. Visual roots stay at actors' feet/base; sprite offsets draw artwork upward. No new rendering/room architecture was introduced.

The visual adapters run in editor mode to preview assigned resources. Editor previews use default/uncompleted story appearance and do not access/write runtime StoryManager state. Existing non-art gameplay scripts remain unchanged in editor behavior.

## 7. Manual editor configuration

None is required for the current placeholders.

When actual assets arrive:

1. Create external SpriteFrames resources alongside the textures using ART_SPEC.md dimensions/names.
2. Player: assign AnimatedSprite2D → Character Frames.
3. NPC/prop: assign Visual → Sprite Frames; optionally Obscured Frames or Completed Frames for the corresponding existing state.
4. Battle enemy/Soul: assign their Visual → Sprite Frames. These visuals are centered, with align_feet disabled.
5. Adjust presentation offsets/labels only if necessary. Keep actor root positions, physics shapes and input/authority untouched.
6. Review the current 48px-tall EnemyPresentation region before inserting large battle art. Larger art needs a deliberate later UI layout adjustment; this step does not shrink it fractionally.
7. Review readability, clipping, alpha, native scale, safe areas and Y sorting manually with the actual artwork.

Null/empty optional art keeps fallbacks. Missing referenced files still require normal Godot import repair; avoid assigning nonexistent resource paths.

## Verification boundary

Godot 4.7.2 headless editor import/parser inspection completed with no reported parser/resource errors. Existing texture import sidecars were inspected: mipmaps disabled, alpha-border fixing enabled and premultiplied alpha disabled. Scene/resource paths and the extracted animation resource were structurally reviewed.

No automated tests, game sessions, multiplayer runs or new image generation were performed. Runtime appearance, phone readability and real-art replacement require manual verification. Step 17 was not started.
