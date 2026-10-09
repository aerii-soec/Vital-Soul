# Android device testing and mobile UX — Step 19

## Verification status

**Physical Android device tests: NOT PERFORMED.** No automated tests, Android builds, gameplay sessions or benchmarks were run for this step. Static inspection, Godot editor import and project-context script/scene/audio-resource loading were performed. Resource loading did not instantiate the gameplay scene, open a session or simulate a battle. Standalone `--check-only --script` cannot resolve this project's autoload globals; project-context resource validation is used instead.

Every manual matrix entry below is **NOT RUN**. Record device/Android version, physical resolution, navigation mode, transport, party size, host/client role and observations when executing it. Do not infer passes from parser validation.

## Current implementation

### Safe areas, scaling and orientation

The existing reusable `MobileSafeArea` MarginContainer now exposes `viewport_safe_rect()` for both container UI and touch/HUD positioning. It intersects Godot's physical display safe rectangle with the logical viewport using the inverse screen transform. Existing menu/lobby/dialogue/choice/battle/Arrival safe containers reuse it. Visible mobile containers check at 4 Hz for inset/keyboard changes; viewport resize updates immediately. Desktop retains ordinary padding and no safe-area polling timer.

MainMenu uses the same safe helper with keyboard avoidance, a focus-following vertical scroll container and wrapping status text. Software keyboard height reduces its available region. Join remains reachable by scrolling when the visible region cannot fit the entire form. Opening a mobile page focuses an action rather than summoning the keyboard immediately. Room-code entry normalizes whitespace/lowercase to five characters; submission and host/join release keyboard focus. Lobby codes remain large and copyable.

The 640×360 baseline, Compatibility renderer, nearest filtering, viewport stretch, `expand` aspect policy and integer world scaling remain. Wider phones expose additional viewport width rather than distorting world sprites. Container UI uses available logical space; no individual world sprites are rescaled. On resolutions between integer scale steps, extra logical space can make UI physically smaller; comfort and legibility still need the device matrix below.

`display/window/handheld/orientation=4` selects both sensor landscape orientations, without allowing portrait. `application/config/quit_on_go_back=false` routes Android Back to the centralized handler. These use the documented [orientation API](https://docs.godotengine.org/en/stable/classes/class_displayserver.html#enum-displayserver-screenorientation) and [project Back setting](https://docs.godotengine.org/en/stable/classes/class_projectsettings.html#class-projectsettings-property-application-config-quit-on-go-back). Safe geometry and keyboard support use [DisplayServer APIs](https://docs.godotengine.org/en/stable/classes/class_displayserver.html#class-displayserver-method-get-display-safe-area).

### Controls and readability

World touch controls retain their corner layout and independent analog input. Profile size scales the joystick and centered buttons, then recomputes safe placements; opacity affects gameplay controls only. Buttons retain a minimum 44-logical-unit target even at the small setting. Pause's default target is now 48 units. Joystick deadzone remains editable; thumb radius and travel ratio are also exposed. Finger cancellation/release, hidden controls, local menus, focus loss, backgrounding, transitions, dialogue/choices and disconnect cleanup release touch state.

The existing battle joystick remains in its scene path but has a separate left-side strip outside the visible dodge rectangle. Its size is constrained by available arena height; world/battle presentation share profile size/opacity. Visual arena fitting does not change logical battle size, Soul radius, hazards, speed, damage or authority. Unavailable command buttons are hidden during DODGE. ACT options wrap in a flow container; phase/roster/log labels wrap with bounded visible lines. Soul placeholders retain party colors and numbers, with an outline and larger number glyph. Real-phone readability is unverified.

Dialogue retains 18-unit body text, 20-unit speaker text, scrolling content and a separate Continue target. Speaker text now wraps; panels resize after safe-inset changes. Local optional text reveal uses a Timer and supports Instant/Slow/Normal/Fast. Tap/Continue first finishes a reveal, then a subsequent advance uses the existing authoritative dialogue request. Fresh defaults remain Instant to preserve the previous immediate presentation. Existing saved preferences are retained. Text speed is never synchronized and does not modify story timing or shared progression rules.

Choice prompts/options/voter labels wrap; existing 52-unit choice targets and scrolling remain. No keyboard is required for choices, and vote rules are unchanged.

### Settings

The existing MainMenu Settings page now embeds a reusable preferences panel, also available from the local pause menu. Settings live in the existing `user://player_profile.json` `settings` dictionary, with the existing backup/safe-write path. They are not story/campaign state.

| Setting | Default for missing key | Allowed values | Effect |
| --- | --- | --- | --- |
| Master Volume | 1.0 | 0–1 | Master bus, zero mutes |
| Music Volume | 1.0 | 0–1 | Music bus |
| Sound Effects Volume | 1.0 | 0–1 | SFX bus |
| Text Speed | 0 (Instant) | 0–2; UI 0, 0.5, 1, 2 | Local reveal only; 20/40/80 characters per second, or Instant |
| Vibration | true | Boolean | Optional Android local-damage feedback |
| Mobile Control Opacity | 0.75 | 0.25–1 | Gameplay joystick/buttons only |
| Mobile Control Size | 1.0 | 0.75–1.5 | Safe-positioned controls with minimum button target |

Missing defaults merge into profiles without resetting identity/progress. Numeric types and finite ranges are validated/clamped; malformed values fall back. Existing debug preferences remain. Reset affects settings only, including developer toggles, never campaign or identity. No prior confirmation pattern existed, so reset is a direct settings-only action.

Audio bus percentages use linear-to-dB conversion and separate mute at zero. `default_bus_layout.tres` provides Master/Music/SFX, with children routed to Master. No audio content existed to reroute; future music/effects should select their respective buses. Settings apply immediately; sliders coalesce profile disk writes with a 350 ms one-shot Timer. Pending settings flush when leaving the panel or at lifecycle/quit/menu boundaries.

Android-only damage feedback is centralized in MobileRuntime, keyed from authoritative local HP presentation changes, limited to a short 40 ms pulse and rate-limited. Other players' damage and every button press do not vibrate the device. Disabling vibration or losing focus stops it. Android export VIBRATE permission is enabled as required by [Input.vibrate_handheld](https://docs.godotengine.org/en/stable/classes/class_input.html#class-input-method-vibrate-handheld); hardware/system settings may prevent feedback. Desktop ignores haptics safely.

### Local menu, Back and lifecycle

MobileRuntime is a Main child CanvasLayer, not another campaign/network manager. Its overlay offers Resume, Settings, Save/Load when safe/host-owned, and Return to Menu. On mobile, the former developer HUD becomes a small safe-positioned Menu button; desktop keeps its existing HUD. Battle Menu opens this local overlay instead of leaving immediately.

Back priority: dismiss text-field keyboard focus; close local Settings; close local menu; delegate existing menu page/lobby Back; request permitted dialogue close; close sign feedback; otherwise open local menu in gameplay. Choice/battle state is not cancelled by Back. MainMenu Back exits through the normal save/close path; lobby Back uses existing session close. Duplicate Android Back notifications within 200 ms are ignored. Desktop Escape/P/gamepad pause retain contextual behavior.

Offline world menus pause the SceneTree and resume only the pause owned by this overlay. Offline load temporarily unpauses before awaiting restoration. Multiplayer menus block local world/Soul input and touch, but **never globally pause an active session**, including a one-player host session. Other players, battle deadlines, voting and host simulation continue. Opening a menu during DODGE can leave the local Soul vulnerable; pause is not invulnerability.

Focus loss/background clears controls and sends a zero local network intent using the existing validated transport; subsequent zero retries and the existing host input timeout remain. Duplicate focus/background notifications coalesce lifecycle work. Offline gameplay opens a paused menu; online gameplay opens a local menu. Resume clears stale input, checks the existing peer status and keeps the local menu until explicit Resume. It never opens another socket, reconnects automatically or creates new heartbeat timers.

Master audio mutes while unfocused/backgrounded and restores saved levels. Existing stream players pause and restore their previous individual pause states. There are currently no audio assets; system audio focus/interruption behavior cannot be established statically.

### Saves and disconnections

Background, intentional menu return and normal quit flush pending profile writes. The host saves immediately only if `can_save_campaign()` allows it; unsafe state requests use the existing debounced/deferred autosave. Clients never write host campaign state. Versioning, backup/recovery and safe-write implementation remain. No forced mid-battle/transition snapshot is introduced.

If Android kills the process before a deferred safe save runs, the previous valid save remains the recovery point. Leaving/quitting during unsafe state cannot promise that unsaved progress survives; the world is disposed on leave. The system does not bypass OS suspension or invent partial saves.

Existing host-disconnect/session-ended cleanup returns clients to MainMenu, updates the roster and frees the world. Disconnect reason is retained in menu status and a short notice. Resume additionally closes a genuinely disconnected peer with a clear join-again message. A socket may only report failure after normal polling/timeout, so switching networks does not imply immediate detection. Surviving clients/host keep the existing participant-removal, voting and co-op behavior.

**Seamless reconnect and host migration do not exist and were not added.** A lost session requires joining again; Android suspending a host may end everyone's session. Direct IP and relay entry points/protocols remain.

## Files created

- `scripts/ui/settings_panel.gd` and generated `.gd.uid`
- `scenes/ui/settings_panel.tscn`
- `scripts/ui/mobile_runtime.gd` and generated `.gd.uid`
- `scenes/ui/mobile_runtime.tscn`
- `default_bus_layout.tres`
- `docs/MOBILE_UX_TESTING.md`

## Files modified in Step 19

- `project.godot`
- `export_presets.cfg`
- `autoload/save_manager.gd`
- `autoload/network_manager.gd`
- `scripts/main.gd`
- `scripts/menus/main_menu.gd`
- `scripts/menus/lobby.gd`
- `scripts/ui/mobile_safe_area.gd`
- `scripts/ui/touch_controls.gd`
- `scripts/ui/virtual_joystick.gd`
- `scripts/ui/network_panel.gd`
- `scripts/ui/choice_overlay.gd`
- `scripts/dialogue/dialogue_box.gd`
- `scripts/player/local_player_input.gd`
- `scripts/network/network_player_input.gd`
- `scripts/battle/battle_controller.gd`
- `scripts/battle/battle_view.gd`
- `scripts/battle/battle_arena.gd`
- `scripts/battle/battle_ui.gd`
- `scripts/battle/soul_presentation.gd`
- `scenes/main.tscn`
- `scenes/menus/main_menu.tscn`
- `scenes/ui/touch_controls.tscn`
- `scenes/dialogue/dialogue_box.tscn`
- `scenes/battle/battle_layout.tscn`

Godot editor validation updates generated `.godot` metadata. Earlier/manual repository changes are not part of this manifest. No story/dialogue data, ACT rules, battle patterns, puzzles, relay backend or release packaging was modified.

## Manual testing matrix

### Aspect ratios — all NOT RUN

| Ratio | Example landscape dimensions | Verify |
| --- | --- | --- |
| 16:9 | 1280×720, 1920×1080 | Baseline room/UI, no sprite distortion |
| 18:9 | 1440×720, 2160×1080 | Extra width, corner reach, safe containers |
| 19.5:9 | 2340×1080 | Camera cutout on either side, rounded corners |
| 20:9 | 2400×1080 | Gesture edges, keyboard, wide-screen reach |

Also check a low-resolution screen between integer scale steps, both landscape rotations, minimum/maximum control settings and gesture versus three-button navigation. Desktop resized-window checks can help review layout but cannot verify physical comfort or Android APIs.

### Game modes and party sizes — all NOT RUN

| Mode | 1 player | 2 players | 4 players |
| --- | --- | --- | --- |
| Offline developer room/transition scene | NOT RUN | Not supported | Not supported |
| Direct IP | NOT RUN | NOT RUN | NOT RUN |
| Room-code relay | NOT RUN | NOT RUN | NOT RUN |

The Arrival's one-player path uses an authoritative host session; cover it in the direct/relay one-player columns. For 2/4-player runs, test Android host and Android client roles, desktop peers, weak/mid-range/modern phones and real Internet latency. Do not mark unsupported offline co-op as passed.

### Screens — all NOT RUN

| Screen | Manual checks |
| --- | --- |
| Main Menu | Both rotations, scrolling, Back/exit, keyboard/gamepad/mouse |
| Settings | Sliders/zero mute, text options, haptics, min/max control preview, reset, reopen/relaunch persistence |
| Internet/Direct Join | Lowercase/whitespace paste, five-character normalization, invalid code, software keyboard, submit focus release, cancel pending request |
| Lobby | Large/copyable code, four names/status rows, Ready/Start/leave, roster update |
| ArrivalWake | Joystick/action reach, start/load overlay, safe edges, save restrictions |
| ArrivalHall | Interactions/resonance, party updates, notices, modal input release |
| ArrivalSanctum | Arrival ending, transitions, progression retained |
| Dialogue | Long speaker/narration, wrap/scroll, reveal/finish/advance, independent peer text speeds |
| ChoiceOverlay | Long options/names, vote status, private/majority/unanimous, disconnect, no accidental keyboard |
| Battle | Four distinguishable Souls, unobscured arena, ACT flow, all commands, long log, local menu while peers continue |

### Behaviors — all NOT RUN

| Behavior | Expected observation |
| --- | --- |
| Joystick | Single-finger capture, diagonals/deadzone, release/cancel and simultaneous right-thumb action |
| Interaction | One action per intentional press; no retrigger after modal/transition |
| Dialogue | No movement during conversation; Instant/Slow/Normal/Fast local only; tap-to-finish does not also advance |
| ACT menu | Readable/enabled options and Back; requirements/outcomes unchanged |
| Choice voting | Large options; authoritative outcomes and disconnected participant handling unchanged |
| Pause | Offline stops; online only local input stops; Resume clears stale touch |
| Android Back | Keyboard → Settings/menu context; no accidental battle disconnect/quit |
| Background | Held finger/buttons released; safe host save or deferred request; audio stops; client cannot save campaign |
| Resume | Menu intact, no phantom input, volume restored, one connection/heartbeat path |
| Disconnect | Host loss returns clients to menu; client loss leaves survivors active; clear join-again message |
| Save/load | Profile/campaign backups, unsafe-state rejection/defer, pause-menu load, repeated lifecycle events, force-kill recovery |
| Audio | Each bus/zero mute, notification/call focus, lock/unlock, independently paused stream remains paused |
| Orientation | Sensor landscape/reverse landscape only; insets update when cutout changes side |

## Real-device verification still required

- Notch/camera hole, rounded-corner and gesture-navigation placement; safe API values on actual Android versions.
- Thumb comfort and multi-touch capture at all control sizes; actual DPI/legibility, especially integer-scale boundaries.
- Keyboard height/resize/paste/Enter behavior with multiple Android keyboards; Join remains reachable.
- Physical/gesture Back, including repeated notifications and system keyboard dismissal.
- Vibration support, strength, VIBRATE permission, system disable/DND and settings toggle.
- Phone notifications/calls, app switch, screen lock, background suspension and abrupt OS termination.
- Relay/direct loss detection, mobile data/Wi-Fi switching, no duplicated connections, Android host suspension effects.
- Real audio focus, volume restoration and output-device changes once audio content exists.
- Safe-write/deferred-save recovery after force-kill; no promise of saving during unsafe states.
- Weak-device frame time, thermal behavior and four-player DODGE readability/responsiveness. No performance result is claimed.

Desktop keyboard/gamepad/mouse and both networking flows must also be checked manually after these changes. Step 20/release packaging is outside this work.
