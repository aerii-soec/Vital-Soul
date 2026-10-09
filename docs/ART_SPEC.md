# Vital Soul — Art Production Specification

Step 16 prepares asset replacement; it does not supply final art. Existing gameplay IDs, save format, authority, battle rules and story progression remain unchanged.

## Canvas and rendering

Design at the existing 640×360 logical resolution. Landscape phones may expose more logical space through the existing viewport/expand/integer stretch settings. Keep important readable information within safe-area UI containers. Compatibility rendering is retained.

Use PNG with RGBA transparency for production pixel art. Use nearest-neighbor filtering, unscaled native pixels where possible, and integer scaling when enlarging. Do not bake blur, tiny captions or interface text into images. SVG placeholders remain development assets, not production pixel-art specifications.

The project already sets `rendering/textures/canvas_textures/default_texture_filter = 0` (nearest). New texture imports default to mipmaps disabled, alpha-border fixing enabled and premultiplied alpha disabled. Existing import overrides remain intact. Keep lossless sprite imports; do not switch small sprites to lossy compression. Preserve transparent alpha. Alpha-border fixing repairs RGB around transparent edges without making those pixels opaque.

Filtering is controlled by CanvasItem/project settings in Godot 4, not an old Godot 3 texture-import Filter checkbox. An intentionally smooth UI asset may override its own CanvasItem texture_filter to Linear; do not change the global pixel-art default for it. Large, deliberately minified assets may explicitly override mipmap imports. Reimport assets individually when changing an existing import override.

## Dimensions

| Asset | Production frame/canvas guideline |
| --- | --- |
| World base tile | 32×32 |
| Environment pieces | Generally multiples of 32: 32×32, 32×64, 64×64, 64×96, 96×96 |
| Playable character | 32×48 per frame |
| Humanoid NPC | Prefer 32×48 per frame |
| Small monster | Approximately 32×32 to 32×48 |
| Medium monster | Approximately 48×48 to 64×64 |
| Large monster, including Leynard | 64×96 or larger as needed |
| Battle Soul | Prefer 16×16, compact and clearly identifiable |

Large environment objects may exceed these sizes. Monster sizes are visual guidelines, not physics dimensions. Each animation set must keep identical frame dimensions and a consistent pivot across every animation. Do not scale a CharacterBody2D, interaction area or collision root to enlarge art.

The current player placeholder intentionally stays 16×24. It was extracted unchanged into `art/characters/playable/placeholder_sprite_frames.tres`. No fabricated 32×48 production set was created.

## Playable characters

Prepare the following asset namespaces:

```text
art/characters/playable/will/
art/characters/playable/heart/
art/characters/playable/mind/
art/characters/playable/spark/
```

The playable-character wiring now assigns multiplayer slots 1–4 to Will, Heart, Mind and Spark respectively. Character IDs travel in the host-owned roster and spawn descriptor, including late joins. Offline players use the existing saved selected_character preference (default Will), or an explicit Player character_id override. There is no character-selection menu yet. Never rename peer/story IDs or interaction IDs to match image filenames.

Required SpriteFrames animation names:

```text
idle_down   idle_up   idle_left   idle_right
walk_down   walk_up   walk_left   walk_right
```

Idle can have one or more frames; walking should loop. Start around 8 FPS for walking and adjust to the actual animation. Four-way animation selection for eight-way movement is retained; do not add movement changes for art.

Optional future names, not required now:

```text
run_down       run_up       run_left       run_right
interact_down  interact_up  interact_left  interact_right
hurt  special  victory
```

Left/right may be mirrored only if the character design permits it. Asymmetric clothing, markings, accessories or anatomy require dedicated left/right frames. Do not rely on automatic mirroring; the current controller uses the separate named directional animations.

## Transparency, feet and pivots

- Use transparent backgrounds and equal frame dimensions throughout a set.
- Leave enough canvas space for limbs, accessories and movement so frames never clip.
- Keep feet and origin consistent; walking must not make the character slide through the ground.
- For a 32×48 character, use the foot baseline at local canvas coordinate `(16, 46)` with two pixels reserved below it. The runtime centered-sprite offset is `(0, -22)`.
- For a 64×96 monster, the equivalent baseline is `(32, 94)` and offset `(0, -46)`.
- The existing 16×24 player placeholder uses `(8, 22)` and offset `(0, -10)` unchanged.
- Art adapters derive this presentation offset from the frame height only. They never resize collision, change the actor root position, or move the interaction area.
- For objects with another base/pivot, adjust the Visual's sprite_offset, or disable align_feet and supply an explicit offset. Keep Visual.position at the actor's feet/base so Y sorting remains meaningful.

## Player replacement

The existing structure is intentionally retained:

```text
Player (CharacterBody2D, unchanged authority)
  AnimatedSprite2D (player_art_sprite.gd)
  CollisionShape2D
  InteractionArea/CollisionShape2D
  NameLabel, InteractionIndicator, input and network nodes
```

Networking and smoothing already reference `AnimatedSprite2D`, so a new intermediate Visual parent would add unnecessary risk. AnimatedSprite2D is itself the independent visual component.

Each playable folder now has its own `<character>_sprite_frames.tres`, initially containing the shared placeholder artwork and all eight animations. Put your PNGs in the corresponding folder and replace the animation frames inside that character's resource. The player controller loads the selected character's resource automatically; you no longer need to assign one shared Character Frames resource to the base Player scene. Do not change the catalog or controller for ordinary art replacement. See `docs/PLAYABLE_CHARACTERS.md` for exact paths.

Null, empty or incomplete required-animation resources fall back to the shared placeholder. Optional animations are not checked or required. Missing individual texture references still need repair in the editor/importer; a missing referenced file can generate a Godot resource-load error before a runtime fallback is possible. Leave optional art unassigned until files actually exist.

Uniform dimensions remain an authoring requirement. Changing frame size only adjusts the sprite's visual offset. Larger character art may require presentation-only label placement adjustments; do not move gameplay roots or resize colliders to make labels fit.

## NPCs, monsters and interactables

NPC presentation now uses:

```text
NPC / Interactable (existing behavior, IDs, revision and authority)
  InteractionArea/CollisionShape2D (unchanged)
  Visual (world_art_visual.gd)
    AnimatedSprite2D
```

The Visual owns placeholder drawing and optional SpriteFrames. Assign **Visual / Sprite Frames** and select its Animation. It prefers the configured name, then idle_down, then idle, then the first nonempty animation with actual textures. Static NPCs can supply only one idle animation. Humanoid NPCs should eventually supply idle_down/up/left/right; walk_down/up/left/right are optional until NPC movement needs them.

Guide/Guard, Leynard, Arrival inspections, Dummy overworld presentations, Echo Shard, pedestal and gate use this visual component. Existing Arrival appearance overrides remain placeholder metadata, so the current rooms keep their shapes. No dialogue or interaction behavior was rewritten.

The Visual reads existing story state only to preserve the mural's obscured appearance, completed Dummy presentation and resonance/gate appearance. Assign **Obscured Frames** for the mural before the reveal and **Completed Frames** for resolved Dummy/activated pedestal/open sealed-gate art. If those optional state resources are absent, the corresponding original state placeholder is drawn. The pedestal's live progress text stays visible even with real art.

Existing developer signs/doors/switches/pickups retain their working code-drawn fallbacks and independent colliders. Their eventual production-art migration should follow the same sibling-Visual pattern; no developer interaction logic was changed just to populate art folders.

## Battle enemy art

Keep `art/battle/enemies/` separate from `art/characters/monsters/` and `art/characters/npcs/`. Enemy gameplay definitions and ACT IDs must not depend on image paths.

An enemy may eventually provide main/idle, reaction, hurt, spare/friendly and optional battle-effect assets. Suggested presentation animation names are idle, reaction, hurt, friendly; only an assigned usable animation is needed for a static display. This step does not add reaction/event logic to battle rules.

The existing EnemyPresentation Control retains its placeholder and Visual child. Assign **Battle Sprite Frames**, optional **Battle Friendly Frames**, and **Battle Animation** on the enemy's BattleEnemyDefinition resource (currently `data/enemies/dummy.tres`). The view connects those resources to the centered Visual; align_feet remains disabled. Null/empty art retains the original rectangle drawing. The current presentation region is 48 logical pixels tall: large enemy art requires a deliberate battle-UI layout adjustment, not automatic fractional shrinking or collision changes. See `docs/MONSTER_SPRITES.md` for the connected Dummy and Leynard resources.

## Souls

The existing gameplay Soul radius remains **5 logical pixels** in BattleModel. Do not replace the hit radius with the texture's width/height or add an art-derived collider. The existing visual proxy, deterministic hazards and host hit checks are unchanged.

Soul/Visual accepts optional SpriteFrames, centered with align_feet disabled. Prefer 16×16 art. The original 12×12 placeholder drawing remains when optional art is absent. Existing slot number identifiers remain drawn over both placeholder and replacement art. Color/disabled tint remains presentation only.

Make Souls distinguishable by symbol/internal shape/outline and player number as well as color. Keep the important number contrast high on phone screens. The current small identifiers are retained rather than redesigned in this step; verify readability with real Soul art before production approval.

## World layering and collision

Retain the current Godot 4 Y-sort chain: World → Rooms/Players → Room/Objects and the existing Player setup. Place actors and tall props at the ground-contact point; draw sprites upward using texture offsets. A player above a prop's base sorts behind it; a player below sorts in front. Do not change z_index arbitrarily to solve an incorrect pivot. Existing floor/wall and label/UI draw-order overrides are intentional.

Art children must remain atomic visual components; do not enable independent Y sorting inside them or move their root upward to center a tall image. Avoid grouping props under a non-Y-sorted intermediate node when they should sort independently.

The player's current gameplay body is 10×8 and interaction circle radius is 12 at a directional offset of 16. Those working values are preserved. A future 32×48 character might use a 16×12 footprint in another design, but frame dimensions do not justify changing this project's working collider. NPC interaction circles remain their existing radii. Some NPC/prop placeholders have only interaction areas and no solid body; adding art must not silently add blocking physics.

## Folder organization

```text
art/
  characters/
    playable/{will,heart,mind,spark}/
    npcs/
    monsters/leynard/
  battle/{enemies,souls}/
  world/
    tiles/{ruins,grassland,forest,swamp,snow,desert,lava}/
    props/{ruins,nature,interior,magical}/
    buildings/
    effects/
  ui/{dialogue,battle,choices,mobile,icons}/
  effects/{world,battle,soul,weather}/
```

Empty production folders contain .gitkeep, not fake finished assets. `art/world/effects/` is for environment-local art; `art/effects/` holds reusable effects grouped by usage. Weather is a namespace only; no weather system is added.

Store textures and SpriteFrames together by character/enemy/object when the asset set grows. Use lower_snake_case filenames, descriptive namespaces and external .tres resources shared by scenes. For sprite sheets, use AtlasTexture regions matching the documented frame sizes; prevent frame-edge bleeding and clipping. Avoid embedding the same large animation setup in several scenes.

## UI and acceptance

Keep text in Godot Label/RichTextLabel nodes, not texture captions. Preserve existing safe-area layout, mobile controls, readable dialogue/choice text and 44–52 logical-pixel action targets. UI artwork must not reduce the actual button hit areas or conceal progress/state information. Decorative effects must not obscure battle hazards or the Soul center.

Before accepting real assets, manually inspect transparency, frame dimensions, pivots, animation names, bounds, nearest sampling, mipmaps, phone contrast and state-specific fallbacks. Review draw order around tall objects and ensure collisions/interaction reach remain unchanged. Replacing artwork is not permission to change movement, net authority, hazard logic, ACT rules, story flags, voting or save formats.

No automated tests or game sessions were run for this step. Godot editor import/parser inspection is used to check structural loading; real-art readability and multiplayer presentation still need manual review after assets are supplied.
