# Audio setup

Use the [VS05 report](VS05_AUDIO.md) for integration and checks. The [sound inventory](VS05_SOUND_INVENTORY.md) lists every event, file, bus and attack mapping.

## Audition

Open `res://tools/audio/SFXPreview.tscn` in Godot 4.7 and press **F6**. Pick a category, event and take. **Play / loop** applies the local gain and pitch controls. **Stop** ends the selected sound or audition loop. **Stop all** also cancels spin and HP previews. The HP buttons follow the player's **Low HP pulse** preference.

## Add or replace a sound

1. Put short mono PCM16 WAVs in the appropriate folder under `res://audio/sfx/`. Use 48 kHz for new recordings. Leave import looping off. Include the Godot-generated `.wav.import` files.
2. In [sfx_catalog.gd](../scripts/audio/sfx_catalog.gd), use the same StringName in `EVENTS` and `SAMPLES`. The six settings are the bus, gain in dB, minimum interval in milliseconds, priority from 1 to 5, fractional pitch variation and simultaneous instance limit. List every take with an explicit preload. This makes dependencies available to the exporter.
3. For an existing override field, drag the stream into `res://audio/audio_library.tres` in the Inspector. A custom assignment takes precedence over the catalog. Clearing that field restores the catalog sound. The eight DJ fields reference their original WAVs.
4. Connect a presentation event once. Use `AudioManager.play_event(&"ui_confirm")` for non-positional audio or `AudioManager.effects.play(&"world_switch", 0.0, 1.0, global_position)` for a nearby object. A button with its own confirmation should join `semantic_audio` before activation. Buttons without a dedicated sound get generic click and focus feedback.
5. For a new attack, map the pattern in [battle_sfx.gd](../scripts/audio/battle_sfx.gd). Use the local rendered group or an existing presentation signal. Keep timing, targeting and damage in the existing combat system. For another floor material, register its three or more takes and terrain key in [world_sfx.gd](../scripts/audio/world_sfx.gd). An optional TileSet string field named `footstep` overrides floor defaults.
6. For a new sustained effect, prepare a clean loop seam, select PCM import and register its identifier in `LOOP_IDS`. Define who starts and stops it, including cancellation, scene changes and focus loss. Existing loops use private copies. Update the inventory and run the checks in the report.

## Music and ambience

Room roots expose **Audio → Background Music** and **Ambience**. For example, see [Arrival Wake](../scenes/world/arrival_wake.tscn). Enemy resources under `res://data/enemies/` expose **Presentation → Battle Music**. The library provides menu music and the optional default battle track. Godot import settings on each original stream govern its looping.

The shared manager keeps a playing track when a refreshed snapshot names the same stream or resource path. Adjacent rooms using the same track keep it through the transition. Room ambience pauses during battle. Battle music continues through END until the battle closes. A new track starts through the existing music selection code.

## Mix and multiplayer

Music and room ambience go to **Music**. **Combat**, **Dialogue**, **UI**, **Footsteps**, **Environment** and **Gamble** feed **SFX**. Both parents feed **Master**. Zero on a volume slider mutes its bus. A limiter on SFX protects overlapping effects. A neutral-gain hard limiter on Master catches peaks above −0.3 dBFS when effects and music coincide. The game saves the additional UI and dialogue levels and low-HP preference with the profile.

Each peer plays local sounds from the presentation data already available to that player. No audio files, additional clocks, random choices or playback messages cross the network. The host continues to own combat and world transactions.
