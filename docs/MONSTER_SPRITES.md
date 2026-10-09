# Monster sprites

## Existing monsters

Place transparent PNGs/spritesheets in these folders and add their frames to the already connected SpriteFrames resources:

| Use | Folder | Connected resource | Animation |
| --- | --- | --- | --- |
| Dummy in the world | `art/characters/monsters/dummy/` | `dummy_sprite_frames.tres` | `idle_down` |
| Resolved Dummy in The Arrival | Same folder | `dummy_completed_sprite_frames.tres` | `idle_down` |
| Leynard in the world | `art/characters/monsters/leynard/` | `leynard_sprite_frames.tres` | `idle_down` |
| Dummy in battle | `art/battle/enemies/dummy/` | `dummy_sprite_frames.tres` | `idle` |
| Friendly Dummy in battle, optional | Same folder | `dummy_friendly_sprite_frames.tres` | `idle` |

These resources deliberately contain no image frames yet. Empty resources retain existing drawn placeholders. Empty friendly battle art uses the normal battle resource instead. Empty completed overworld art retains the existing resolved-state placeholder, so unresolved art does not misrepresent the story state.

Edit the `.tres` in Godot, drag in image frames or slice the spritesheet, and keep the named animation. One idle frame is sufficient; multiple idle frames can loop. Unlike playable characters, these stationary monsters do not require eight directional animations. PNG names can be arbitrary: mapping is defined inside the SpriteFrames resource, not guessed from raw filenames.

Overworld resources are assigned to the existing scene Visual nodes: `arrival_dummy.tscn`, `dummy_encounter.tscn`, `leynard.tscn`. Feet alignment is automatic. The completed Arrival resource uses the existing authoritative story flag; no new story logic was added.

Battle resources belong to the existing enemy definition, `data/enemies/dummy.tres`, under Presentation: Battle Sprite Frames, Battle Friendly Frames, Battle Animation. EnemyPresentation reads that definition, and the optional friendly art follows existing authoritative `enemy_friendly` presentation. No HP, ACT requirements/outcomes, attack patterns, authority or save formats changed.

For future monsters, create a corresponding folder/resource, assign the overworld Visual, and assign battle art on that monster's existing BattleEnemyDefinition. This art wiring does not create enemies or add dynamic encounter-definition networking. Current peers use the same scene/definition assets; ship the same artwork/resources to every peer.

Use transparent PNGs, nearest filtering, consistent native frame dimensions and stable pivots. Small overworld monsters can use approximately 32×32–32×48; larger Leynard art can use 64×96 or more as needed. The current battle enemy presentation region remains 48 logical pixels tall. Larger battle art needs a deliberate UI adjustment before use; do not scale colliders or let artwork cover the dodge arena. There is no automatic image resizing.

Created: the five resources above and this document.

Modified: `scenes/npc/arrival_dummy.tscn`, `scenes/npc/dummy_encounter.tscn`, `scenes/npc/leynard.tscn`, `scripts/battle/enemy_definition.gd`, `data/enemies/dummy.tres`, `scripts/battle/enemy_presentation.gd`, `scripts/battle/battle_view.gd`, `docs/ART_SPEC.md`, `docs/ART_ASSET_MANIFEST.md`, and `docs/STEP_16_ART_PIPELINE.md`.

Godot editor import and project-context script/scene/resource loading passed. No automated tests or gameplay sessions were run. Actual artwork appearance, transitions to resolved/friendly states and mobile fit still need manual verification after you provide images.
