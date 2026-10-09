# THE ARRIVAL — Future Art Asset Manifest

MISSING: no dedicated asset exists. PLACEHOLDER: current playable presentation exists, but production artwork is absent. READY: production art has been supplied and reviewed. Nothing is marked READY in Step 16.

| Category | Asset | Status | Destination / current presentation |
| --- | --- | --- | --- |
| Players | Will overworld sprite set | PLACEHOLDER | art/characters/playable/will/; shared 16×24 development frames |
| Players | Heart overworld sprite set | PLACEHOLDER | art/characters/playable/heart/; dedicated animation resource, multiplayer slot 2 |
| Players | Mind overworld sprite set | PLACEHOLDER | art/characters/playable/mind/; shared development avatar |
| Players | Spark overworld sprite set | PLACEHOLDER | art/characters/playable/spark/; shared development avatar |
| NPCs | Leynard overworld idle set | PLACEHOLDER | art/characters/monsters/leynard/; original monster shapes moved to Visual |
| NPCs | Guide / Guard overworld sets | PLACEHOLDER | art/characters/npcs/; developer NPC shapes retained |
| Enemies | Dummy overworld, resolved state | PLACEHOLDER | art/characters/monsters/; Visual supports normal/completed frames |
| Enemies | Dummy battle main/idle | PLACEHOLDER | art/battle/enemies/dummy/ when supplied; existing EnemyPresentation rectangle |
| Enemies | Dummy reaction/hurt/friendly | MISSING | art/battle/enemies/dummy/; future presentation animations, no new battle rules |
| Souls | Four distinguishable Soul sprites | PLACEHOLDER | art/battle/souls/; original colors and numbered proxy drawing |
| World | ArrivalWake ruins tiles | PLACEHOLDER | art/world/tiles/ruins/; existing floor/wall shapes |
| World | ArrivalHall ruins tiles | PLACEHOLDER | art/world/tiles/ruins/; existing floor/wall shapes |
| World | ArrivalSanctum ruins tiles | PLACEHOLDER | art/world/tiles/ruins/; existing floor/wall shapes |
| Props | Waking stone | PLACEHOLDER | art/world/props/ruins/ |
| Props | Cracked tablet | PLACEHOLDER | art/world/props/ruins/ |
| Props | Broken pillars / ancient arch | PLACEHOLDER | art/world/props/ruins/ |
| Props | Still basin | PLACEHOLDER | art/world/props/ruins/ |
| Props | Echo Shard | PLACEHOLDER | art/world/props/magical/ |
| Props | Resonance Pedestal, inactive/activated | PLACEHOLDER | art/world/props/magical/; live count text retained |
| Props | Sealed gate, closed/open | PLACEHOLDER | art/world/props/ruins/ |
| Props | Passage/exit frames | PLACEHOLDER | art/world/props/ruins/ |
| Props | Leynard's supplies | PLACEHOLDER | art/world/props/interior/ |
| Props | Ancient mural, obscured/revealed | PLACEHOLDER | art/world/props/ruins/; original three figures/Soul appear only after Dummy resolution |
| Props | Worn-floor/ruin details | PLACEHOLDER | art/world/tiles/ruins/ and art/world/props/ruins/ |
| UI | Dialogue panel | PLACEHOLDER | art/ui/dialogue/; current Godot panel/text |
| UI | Choice panel | PLACEHOLDER | art/ui/choices/; current safe-area scrollable controls |
| UI | Battle command button skins | PLACEHOLDER | art/ui/battle/; current readable text buttons |
| UI | Mobile joystick/buttons | PLACEHOLDER | art/ui/mobile/; existing SVG/code presentation and touch targets |
| UI | Menu / arrival ending presentation | PLACEHOLDER | art/ui/; existing Godot controls |
| UI | Icons | MISSING | art/ui/icons/ |
| Effects | Soul resonance | MISSING | art/effects/soul/ |
| Effects | Echo Shard effect | MISSING | art/effects/world/ |
| Effects | Gate activation effect | MISSING | art/effects/world/ |
| Effects | Battle reaction / Soul feedback | MISSING | art/effects/battle/ and art/effects/soul/ |

Grassland, forest, swamp, snow, desert, lava and weather folders are prepared namespaces, not additional Step 16 content requirements or implemented systems. Final art, character selection and new visual-effect behaviors are deferred.

## Replacement locations

- Players: edit each `art/characters/playable/<character>/<character>_sprite_frames.tres`; assigned automatically by character ID. See PLAYABLE_CHARACTERS.md.
- NPCs/Arrival props: their scene → Visual → Sprite Frames; set Obscured/Completed Frames where needed.
- Battle enemy: enemy definition → Battle Sprite Frames / Battle Friendly Frames / Battle Animation. Connected monster resources are listed in MONSTER_SPRITES.md.
- Soul: scenes/battle/soul.tscn → Visual → Sprite Frames. Existing player number stays over the art.

Use external SpriteFrames resources stored alongside their eventual textures. Null resources preserve placeholders. See ART_SPEC.md for dimensions, named animations, pivot rules and imports.
