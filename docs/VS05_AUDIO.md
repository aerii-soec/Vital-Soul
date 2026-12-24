# VS05 · Sound effects and dynamic audio

Vital Soul · Godot 4.7.2 · Windows development host

**228 new WAVs, eight existing WAVs, 189 event IDs.** The project contains 236 sound effects totalling 6,708,376 bytes of source PCM. The [inventory](VS05_SOUND_INVENTORY.md) lists the files, triggers, variations, buses, loop flags, provenance and all 108 pattern mappings. The [setup guide](AUDIO_SETUP.md) covers adding or replacing a sound.

Open [SFXPreview.tscn](../tools/audio/SFXPreview.tscn) and press **F6** in Godot. Select a boss, terrain or bus, choose a take and adjust gain or pitch. The spin and health previews use the production audio code. The scene is separate from the game menus and creates controls only in debug builds.

## Coverage

The counts below refer to physical files. A variation is a separately addressable take. Several cuts share original recorded material. Pitch and gain scatter are additional. The new nonmusical recordings came from OpenAI Sound, then were cut, layered, faded and levelled offline as mono 48 kHz PCM16. The original Emman audio remains at 22.05 kHz.

| Category | Sound files | Variations | Integrated | Tested |
| --- | ---: | --- | --- | --- |
| Interface and commands | 18 | 16 singles, 1 double | Button events, settings, battle commands | Yes, UI and command fixtures |
| Dialogue | 21 | 6 singles, 5 triples | Pages, choices, portraits and text reveal | Yes, page and voice checks |
| GAMBLE | 19 | 17 singles, 1 double | Accepted record, animation and reward | Yes, seven result classes |
| Footsteps | 24 | 8 triples | Player travel and authoritative snapshots | Yes, eight materials |
| Environment | 19 | 19 singles | Interactions, puzzle changes, travel, save and load | Yes, room and save checks |
| Player | 17 | 13 singles, 2 doubles | FIGHT, Soul, damage, healing and health loop | Yes, mix and battle checks |
| Impacts and battle transitions | 20 | 14 singles, 3 doubles | Confirmed hits, warnings and resolutions | Yes, battle fixtures |
| Hazard materials | 37 | 9 singles, 14 doubles | Visible grouped attacks | Yes, 23 material events |
| Encounter signatures | 53 | 53 singles | 18 introductions, 18 hit accents, 17 warnings | Yes, route coverage |
| Existing Emman effects | 8 | 8 singles | Beat clock, warning and finale | Yes, imported and scheduled |
| **Total** | **236** | **189 events** | **Local presentation** | **Automated coverage** |

Testing here means automated loading, playback, state or timing checks. None of the rows implies a listening review of every take. Every sample was started in the preview. The mix capture used a subset of effects.

## Encounters

The introduction and transition use the character's signature. The warning and wound accent use separate edits. A finishing blow plays the shared finish with the encounter's wound accent. Peaceful endings use a softer signature. For Emman, the existing DJ scheduler supplies the warning, beats, release and ending. The three Creator routes share the character palette and have different tuning. The practice target has no authored ultimate or dedicated battle music.

| Boss or route | Attack SFX | Warning SFX | Phase SFX | Final attack | Defeat SFX | Existing BGM preserved |
| --- | --- | --- | --- | --- | --- | --- |
| Dummy | Straw thump, bolts, waves | Dry knock | Practice cue | None | Soft impact | Yes, fallback |
| Leynard | Plate rattle, cutlery and rolling trays | Boar snort | Low breath | Barrage of servings | Ceramic clatter | Yes |
| Wilson | Servos, gears and scanner sweeps | Coil rise | Electrical motor | Overlapping diagnostics | Spark snap | Yes |
| Rjay | Rings, rails and crossing arcs | Phasing buzz | Resonant metal | Layered relay pulses | Electric crack | Yes |
| Emman | Bass, vinyl, waveform, spotlight and grid | DJ pickup | Mechanical spin | DJ buildup and turntable brake | Metallic chatter | Yes |
| Janella | Currents, spray and pressure waves | Swelling water | Bubble wash | Overlapping currents | Splash | Yes |
| Jhanell | Thread, vines and memory blooms | Taut fibres | Branch whip | Gather and release | Vine snap | Yes |
| James | Pack rush, false memory and mirages | Reversed yip | Fox echo | Shifting copies | Glass reflection | Yes |
| Stanly | Fan snaps and stage lighting | Feather rustle | Fan flourish | Stage sweeps | Wing hit | Yes |
| Renz | Charge, horns and ground cracks | Shield resonance | Bronze strike | Forced rushes | Heavy thud | Yes |
| Lance | Thrusts, molten rock and stone impales | Magma swell | Erupting fissure | Shattering arena | Rock crack | Yes |
| Yael | Dream dust, portals and meteor impacts | Sleep breath | Airy shimmer | Gravity and rupture | Falling star | Yes |
| Yhuan | Porcelain joints, thread and clockwork | Taut string | Doll ratchet | Broken mechanisms | Thread cut | Yes |
| Jherome, neutral | Parchment, quill and ink | Paper swell | Ink flick | Combined manuscript | Wet slash | Yes |
| Jherome, pacifist | Pages and restrained ink | Higher paper texture | Lighter quill | Mercy route | Peace accent | Yes |
| Jherome, genocide | Dark ink and erasure | Lower paper texture | Weightier quill | Creator trials | Ink strike | Yes |
| Nim | Moon wings, echoes and threads | Glass and wings | Moonlit flutter | Quiet opening, delayed release | Ice chip | Yes |
| Vital, pacifist | Memories, connections and light | Reassembling glass | Clear pulse | Five Heartbeats, quiet close | Peace accent | Yes |
| Vital, neutral | Pulls, claims and gravity | Magnetic rise | Hollow surge | The Life I Lost | Void crack | Yes |
| Vital, genocide | Erasure, fractures and dead regions | Torn energy | Broken pulse | I Will Not Become You | Bolt impact | Yes |

## Event timing

- **FIGHT** uses metallic preparation, then Will's blade, Heart's water sweep, Mind's crossing cut or Spark's electric thrust. Playback uses the existing 115 ms travel time and 32 ms party stagger. The host sends an aggregate hit serial. One impact reflects the party's damage compared with the sum of its attack stats. The mixer selects soft, regular, heavy or finishing hits. Zero damage uses a guard or passing-air sound. No independent critical-hit or accuracy roll exists.
- **Soul** audio covers appearance, starting or reversing movement, disappearance, guard, damage, healing, parry and defeat. The movement sound is limited to one request per 480 ms. There is no proximity or near-miss detector. Audio uses no second simulation or new collision checks.
- **Boss attacks** aggregate warning and live counts by visible pattern at the existing draw pass. Hidden, erased and helper samples are excluded. James's illusions use the same public presentation time as their artwork. Each new lock-on can sound once, with at least 1.1 seconds between grouped warnings. A sustained beam remains one release even across a slow frame. Launches are separated by at least 190 ms across a batch, plus per-event cooldowns. Existing Emman beat timing and screen shake remain separate.
- **Finales** use the pending flag and remaining host time. An early warning precedes a charge during the last 0.94 seconds. The actual dodge phase triggers release, with a delay through Nim's harmless opening. Surviving the sequence plays the tail. Interrupted preparation clears queued cues. Vital's Five End and No Connection have quiet transitions. Dead Pulse and Final Refusal share a single accent with their simultaneous base moves.
- **Low HP** uses the local living participant's HP divided by maximum HP. At 30% a danger cue plays. At 20% a heartbeat fades in at −27 dB and about 0.98× speed. At 10% it reaches −22 dB and 1.34×. It fades out above 22.5%, and the recovery cue plays above 33%. The separate exit thresholds prevent rapid switching. Death, battle exit and opt-out stop the loop. Backgrounding stops active voices. Regaining focus re-evaluates the current health state.
- **Terrain** uses grass, dirt, stone, cobblestone, wood, metal, wet ground and carpet. Each material has three takes. The mixer uses real travel at a 21-pixel stride. It checks the transformed foot cell, custom data where present, painted layer coverage, the current room surface, the deployed Stillwater bridge and Nim's carpet. Idle frames, blocked movement, room changes, large jumps and prediction-only movement do not accumulate steps. Teammates are quieter. The listener follows the local body.
- **Dialogue** selects character and expression profiles, with five timbres and punctuation pauses. Line skips stop blips. Instant text has no burst. UI focus, hover, cancel, confirmation, choice, unavailable controls, tabs, switches, sliders, notifications and save feedback use separate events. The game retired its old consumable inventory. The item-selection and use sounds serve ACT choices and memory anchors.
- **GAMBLE** covers opening, spin, accelerating and decelerating loop, passing ticks, three distinct stops and normal or skull locks. The reel clock stops at 38%, 56% and 74% of spin duration. Results appear at 83%. The seven result classes are positive, negative, mixed, pair, triple, jackpot and bust. Benefits get an application cue only after reveal and resolution. Cancellation or teardown stops the loop. No near-miss result is fabricated.

## Architecture and music preservation

[AudioManager](../autoload/audio_manager.gd) retains its music and ambience players. The new [mixer](../scripts/audio/sfx_mixer.gd) owns 12 shared one-shots, four positional voices with a 530-pixel range, and two dedicated loop players. A local random generator chooses takes without immediate repeats. Priorities, per-effect limits and group caps control replacement. Loops duplicate their source streams. The imported originals remain non-looping. There is no runtime synthesis.

**Music** and **SFX** feed **Master**. **Combat**, **Footsteps**, **Environment**, **Gamble**, **Dialogue** and **UI** feed SFX. The SFX limiter has a −2 dB ceiling. Master uses a hard limiter at −0.3 dBFS with zero pre-gain to catch peaks where effects and music overlap. Interface volume, dialogue volume and the low-HP toggle use backward-compatible profile defaults. The music path, its existing fades, ending behavior and battle ducking were left intact.

No BGM file, room scene, enemy definition, attack parameter, collision rule, story text or network message changed. The original menu track assignment remains in the audio library. The existing Emman WAVs now have explicit AudioStream references there. No music or audio-generation service is needed to play the exported effects.

## Verification

Godot 4.7.2 stable ran on Windows with the headless display and Dummy audio driver. Save and preference checks used an isolated user directory. The tests exercised actual Godot players and the SFX bus. No headphones, speakers or Android hardware were used.

| Check | Result |
| --- | --- |
| Import and source audit | 189 IDs and 236 readable WAVs. Peak 26,870 of 32,768, lowest RMS −31.5 dBFS, maximum absolute DC 27.4 PCM units, both loop boundaries zero step. No duplicated PCM, missing references or unexpected import loops. |
| VS05 audio integration | 1,448 assertions passed. The last run captured 12,288 stereo frames on SFX, with a peak about 0.41 while music advanced. Tested all preview takes, replay guards, variation selection, cooldowns, voice limits, focus, pause, damage, recovery and interruption. |
| Attack levels | At 65% SFX, the strongest 50 ms of ten isolated attacks measured −26.5 to −23.4 dBFS on Master, up from −42.2 to −34.4 dBFS. Muting SFX silenced the scan. |
| Gameplay audio | Godot ran FIGHT into the first dodge in Wilson, Leynard and Emman battles at 85% music and 65% SFX. Wilson gave a preparation cue and all four visible lock-on warnings, followed by four scans. Leynard fired nine plate cues. Emman's beat scheduler fired six bass drops. |
| Full-volume overlap | A local stress run combined four staggered player swings, contact, enemy warnings, releases and damage across 19 enemy definitions. Master peaked at −0.3 dBFS with zero clipped frames. Before output limiting, six frames exceeded full scale. This used Godot mix captures with the Dummy driver. |
| Encounter sampling | 3,161 samples, 234 packets, 108 patterns, 20 encounter routes and 19 finales. All 23 grouped material events reached the mixer. Peak 76 hazards and seven combat one-shots. The 108 include combined patterns and safe stages. |
| Dialogue and battle UI | 3,561 dialogue entries, 3,649 pages and 58,405 dialogue checks. 6,545 battle UI checks and 34 joystick cycles. The five command buttons, locked MERCY and a host-approved spin were exercised separately. |
| Exploration | Actual room instances yielded all eight footstep materials. Room tests passed 26 visits, 141 operations and 24 votes. Puzzle tests passed 15 puzzles, 142 operations and 30 lights. Save, load, preference reload and saving while paused passed in an isolated profile. |
| Regression and multiplayer | Player movement, wall contact, interaction, touch controls, dialogue graphs, room transitions, battle flow, battle effects and four local ENet endpoints passed. WAN latency and speaker synchronization remain unmeasured. |
| Startup | One background load timed out. Three consecutive later starts reached the main scene with the menu track playing in 10.8 to 11.9 seconds. An intermittent loading issue cannot be ruled out. |
| Shutdown | Fast tests now drain the audio worker before quitting. A full startup and immediate shutdown still reports generic RefCounted objects. A verbose comparison listed 56 on the modified game and 72 on the unchanged commit. Neither list contained audio stream or playback objects. |
| Android | Godot debug export and Android signature verification passed. The 118,820,159-byte APK passed ZIP integrity checks and includes 236 imported samples and 236 matching import records. No connected Android device was available. |

The Android debug artifact has SHA-256 `5b5fd2d2b49bc307a5810f599dc88924a37744b422c2923691026ef4746c4c64`. Device latency, frame rate, memory pressure, audio interruptions and subjective loudness against each theme still need hardware or listening checks. A waveform check cannot establish perceptual balance.

### Repeat the checks

Run from the repository root with Godot 4.7 on PATH. Keep test save data separate from a real campaign.

```sh
godot --headless --editor --import
python tools/audio/audit_sfx.py
godot --headless --audio-driver Dummy --max-fps 120 -s res://tests/vs05_audio_test.gd
godot --headless --audio-driver Dummy --fixed-fps 60 -s res://tests/vs05_batches_test.gd
godot --headless --fixed-fps 60 -s res://tests/room_mechanisms_test.gd
godot --headless --fixed-fps 60 -s res://tests/pulse_visuals_test.gd
godot --headless --fixed-fps 60 -s res://tests/midnight_battle_test.gd -- --touch-controls
godot --headless -s res://tests/midnight_multiplayer_test.gd
```

## File index

The [inventory](VS05_SOUND_INVENTORY.md) gives the exact source paths for all WAV files. New asset files are the 228 Sound entries and their corresponding `.wav.import` files. The eight Project WAVs are unchanged. Each new GDScript also has a generated `.gd.uid` file.

### New source files, tools and documentation

- [`docs/VS05_AUDIO.md`](../docs/VS05_AUDIO.md)
- [`docs/VS05_SOUND_INVENTORY.md`](../docs/VS05_SOUND_INVENTORY.md)
- [`scripts/audio/battle_sfx.gd`](../scripts/audio/battle_sfx.gd)
- [`scripts/audio/dialogue_sfx.gd`](../scripts/audio/dialogue_sfx.gd)
- [`scripts/audio/gamble_sfx.gd`](../scripts/audio/gamble_sfx.gd)
- [`scripts/audio/sfx_catalog.gd`](../scripts/audio/sfx_catalog.gd)
- [`scripts/audio/sfx_mixer.gd`](../scripts/audio/sfx_mixer.gd)
- [`scripts/audio/world_sfx.gd`](../scripts/audio/world_sfx.gd)
- [`tests/audio_cleanup.gd`](../tests/audio_cleanup.gd)
- [`tests/vs05_audio_test.gd`](../tests/vs05_audio_test.gd)
- [`tests/vs05_batches_test.gd`](../tests/vs05_batches_test.gd)
- [`tools/audio/SFXPreview.gd`](../tools/audio/SFXPreview.gd)
- [`tools/audio/SFXPreview.tscn`](../tools/audio/SFXPreview.tscn)
- [`tools/audio/audit_sfx.py`](../tools/audio/audit_sfx.py)

### Updated files

- [`audio/audio_library.tres`](../audio/audio_library.tres)
- [`audio/sfx/battle/emman/README.md`](../audio/sfx/battle/emman/README.md)
- [`autoload/audio_manager.gd`](../autoload/audio_manager.gd)
- [`autoload/save_manager.gd`](../autoload/save_manager.gd)
- [`default_bus_layout.tres`](../default_bus_layout.tres)
- [`docs/AUDIO_SETUP.md`](../docs/AUDIO_SETUP.md)
- [`scripts/art/puzzle_response.gd`](../scripts/art/puzzle_response.gd)
- [`scripts/audio/audio_library.gd`](../scripts/audio/audio_library.gd)
- [`scripts/battle/attack_effects.gd`](../scripts/battle/attack_effects.gd)
- [`scripts/battle/battle_ui.gd`](../scripts/battle/battle_ui.gd)
- [`scripts/battle/battle_view.gd`](../scripts/battle/battle_view.gd)
- [`scripts/chapter1/pulse_puzzle_controller.gd`](../scripts/chapter1/pulse_puzzle_controller.gd)
- [`scripts/dialogue/dialogue_box.gd`](../scripts/dialogue/dialogue_box.gd)
- [`scripts/interaction/player_interactor.gd`](../scripts/interaction/player_interactor.gd)
- [`scripts/network/remote_player_smoothing.gd`](../scripts/network/remote_player_smoothing.gd)
- [`scripts/player/player.gd`](../scripts/player/player.gd)
- [`scripts/ui/gamble_overlay.gd`](../scripts/ui/gamble_overlay.gd)
- [`scripts/ui/mobile_runtime.gd`](../scripts/ui/mobile_runtime.gd)
- [`scripts/ui/settings_panel.gd`](../scripts/ui/settings_panel.gd)
- [`scripts/world/room.gd`](../scripts/world/room.gd)
- [`scripts/world/room_transitions.gd`](../scripts/world/room_transitions.gd)
- [`tests/battle_fx_test.gd`](../tests/battle_fx_test.gd)
- [`tests/interaction_test.gd`](../tests/interaction_test.gd)
- [`tests/midnight_battle_test.gd`](../tests/midnight_battle_test.gd)
- [`tests/midnight_dialogue_test.gd`](../tests/midnight_dialogue_test.gd)
- [`tests/midnight_multiplayer_test.gd`](../tests/midnight_multiplayer_test.gd)
- [`tests/pulse_visuals_test.gd`](../tests/pulse_visuals_test.gd)
- [`tests/room_mechanisms_test.gd`](../tests/room_mechanisms_test.gd)
