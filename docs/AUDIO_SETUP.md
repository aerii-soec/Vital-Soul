# Audio asset setup

No sound/music assets existed before this setup, and none were generated. All assignments are optional and empty by default, so the game remains silent until you add files. This prepares the current game without changing story, combat, votes, saves or multiplayer authority.

## Where files go

| Category | Folder |
| --- | --- |
| Current world sound effects | `res://audio/sfx/world/` |
| Dialogue sounds | `res://audio/sfx/dialogue/` |
| UI/menu button sounds | `res://audio/sfx/ui/` |
| Battle sound effects | `res://audio/sfx/battle/` |
| Room background music | `res://audio/music/world/` |
| Room ambience | `res://audio/ambience/world/` |
| Menu/lobby music | `res://audio/music/menu/` |
| Optional battle music | `res://audio/music/battle/` |

File names are up to you. Copying a file into a folder does not guess its meaning: assign the imported AudioStream to the relevant resource/scene property below.

## Assigning sound effects and menu music

Open **`res://audio/audio_library.tres`** in Godot's FileSystem/Inspector. Drag imported audio files onto its exported AudioStream fields:

| Field | Existing hook |
| --- | --- |
| Interaction | Local Interact press with a nearby target; feedback for the request, not proof of a successful host transaction |
| Room Transition | Existing fade/transition-start event on each participating peer |
| UI Confirm | Visible/enabled ordinary button press, including menus, lobby and settings |
| UI Focus | Button keyboard/gamepad focus, rate-limited; may also occur when a page assigns initial focus |
| Dialogue Open | Local presentation becomes active |
| Dialogue Advance | Local displayed session/node changes; repeated presentation/vote updates do not replay it |
| Dialogue Close | Local presentation ends, including cancellation/reset |
| Choice Select | Local dialogue/ChoiceOverlay option submission; existing host still validates results |
| Battle Start | New battle START presentation |
| Battle Command | Local FIGHT/ITEM/DEFEND submission |
| Battle ACT | Local ACT option submission; opening ACT itself uses UI Confirm |
| Battle Enemy Attack | Authoritative battle presentation enters ENEMY_ATTACK |
| Battle Damage | Local participant HP decreases in authoritative presentation |
| Battle End | Authoritative presentation enters END |
| Menu Music | MainMenu and Lobby |
| Default Battle Music | Optional fallback when an enemy has no specific battle music |

Battle/choice/dialogue buttons with their own cues skip generic UI Confirm to avoid duplicate confirm sounds. There is no character-by-character dialogue beep, footstep timer, new positional-audio engine or fabricated door/pickup completion event. Additional distinct world-effect cues can be added later when the actual assets and desired triggers are known.

## Assigning room music and ambience

Open the existing room scene, select its root Room node, and use **Audio → Background Music / Ambience**. Current Arrival rooms are:

- `res://scenes/world/arrival_wake.tscn`
- `res://scenes/world/arrival_hall.tscn`
- `res://scenes/world/arrival_sanctum.tscn`

Developer/test rooms use the same RoomController exports. Room entry selects its tracks; room exit releases them. Music/ambience are separate players, so they can overlap. Replacement rooms may restart music after the old room exits; no crossfade/resume-position system is added. No all-chapter/music preload is introduced.

For enemy-specific battle music, open **`res://data/enemies/dummy.tres`** and assign **Presentation → Battle Music**. This overrides Default Battle Music. If both are unassigned, room music continues during battle; room ambience is suppressed during battle. Battle music stays through END until the existing Continue closes the battle, then room audio returns. Repeated battle snapshots never restart the same selected track. Late join selects current music without replaying historical damage/attack cues.

## Formats and loops

Short effects can use small WAV samples; music/long ambience can use compressed Ogg Vorbis streams. In Godot, enable looping on the imported music/ambience resource when desired and reimport. Effects normally should not loop. No format/loop flags are changed automatically, and no arbitrary file names are hardcoded. Listen for loop seams and balance actual assets after import; no listening tests were possible with empty assignments.

## Volume, lifecycle and networking

AudioManager is a small autoload registered after SaveManager. It owns two persistent track players and four reusable one-shot voices; when all voices overlap, a new cue replaces the oldest assigned voice. There are no per-frame processing callbacks or one-node-per-sound allocations. UI handlers attach through node-added events with connection guards, including dynamically generated controls.

Menu/world/battle music and ambience route to the existing **Music** bus. All one-shot effects route to **SFX**. Existing Master/Music/SFX settings and zero mute apply; individual AudioStreamPlayer volume is not used as a replacement for bus settings.

Local menu audio can continue while offline gameplay is paused. Focus loss/background stops transient effects and uses the existing MobileRuntime audio pause/mute restoration. New track selection while inactive is paused, and one-shot cues are ignored while the app is inactive. Resume restores saved volumes; it does not start another music player/session. Real Android audio focus still needs device checks.

Audio is local presentation. No sound files, audio geometry, sound clocks or new RPCs are transmitted. Shared cues follow the existing authoritative presentations but are not sample-accurate synchronized playback. Each peer needs the same imported assets/resources. Gameplay decisions, hit detection and ACT/voting/save state remain unchanged.

## Files

Created:

- `scripts/audio/audio_library.gd` and its generated UID
- `autoload/audio_manager.gd` and its generated UID
- `audio/audio_library.tres`
- Eight audio category folders with `.gitkeep`
- `docs/AUDIO_SETUP.md`

Modified:

- `project.godot` (AudioManager autoload)
- `scripts/main.gd`
- `scripts/ui/mobile_runtime.gd`
- `scripts/world/room.gd`
- `scripts/world/room_transitions.gd`
- `scripts/interaction/player_interactor.gd`
- `scripts/battle/enemy_definition.gd`
- `scripts/battle/battle_view.gd`
- `scripts/battle/battle_ui.gd`
- `scripts/dialogue/dialogue_box.gd`
- `scripts/ui/choice_overlay.gd`

Parser/resource validation only; no automated tests, gameplay or audio listening sessions were run. After adding assets, manually check all buses/zero mute, loop behavior, four-player damage cues, dialogue advancement, repeated snapshots, room transitions, menu/battle track changes, app background/resume and Android interruptions. No audio assets or future music were invented.
