# In-game retro UI and lobby polish

## Presentation changes

The existing menu theme now styles the exploration HUD, compact dialogue, local pause/settings, system feedback and lobby. This pass changes UI composition/presentation. SaveManager, DialogueManager, StoryManager, ChoiceManager, networking authority, world transitions, player movement and battle rules were not edited.

### Exploration HUD and location

NetworkPanel now contains one 76×44 MENU button and a small location caption. Persistent Save/Load/Return controls and floating save status were removed from exploration; their existing local-menu actions remain on all platforms. The retained return_to_menu signal keeps Main's composition reference valid, while the HUD button opens the existing local menu.

The caption reads the existing RoomTitle text (or developer room ID), appears for three seconds after room entry/save load, then hides. The three Arrival RoomTitle nodes retain their text as presentation metadata but stop drawing in world space, eliminating the old title/toolbar overlap. Native font measurement bounds the caption to safe space next to MENU. Room checks use the previous visible-only 4 Hz Timer; there is no new per-frame loop or story-state polling.

The old 16-unit WallVisual corresponds to the actual room collision walls. Its dimensions, colors, positions and collision geometry were deliberately retained.

### Dialogue

The existing dialogue scene now docks its panel at the bottom inside the existing safe margins. Normal text targets roughly 35% of available safe height (about 33% of a 640×360 viewport). Inline choices use a taller, scrollable panel. Body text remains 18 units; optional speaker text is a compact bronze 14-unit header, hidden for blank-speaker narration. No portrait space is reserved.

The full-width Continue button is replaced by a small arrow button in a footer shared with a quiet platform-specific hint. The arrow appears when local reveal finishes; the panel/text tap area provides a much larger advance target than the marker. Tap while revealing completes the line, and the next intentional advance follows the unchanged manager request/driver rules. Passive peers still cannot advance shared dialogue.

Panel/text taps are recognized on release, with a movement threshold to separate scrolling from taps. Coordinates are normalized across child/panel input signals; synthetic mouse events from native touches are ignored. Choice buttons retain their own actions and large targets. Keyboard/gamepad/Cancel handling and local text-speed preferences remain. These gesture changes require manual touch verification; parser validation cannot prove Android event routing.

The global dim is now only 8%; the dialogue panel itself is 97% opaque with a crisp border. Warm off-white text remains readable while the room stays visible. A short E / ACTION hint appears on desktop, TAP TO CONTINUE on mobile, and the existing shared driver information remains as small secondary text.

### Pause/local menu and Save/Load

MobileRuntime still owns all existing lifecycle, context Back, local input gates and pause semantics. Its presentation now uses the shared 360-unit centered retro panel, fitting safe height with scrolling when needed. Settings expands to a 480-unit panel and reuses the existing retro preferences UI. Back returns to this local menu; it does not navigate to MainMenu.

Resume/Settings remain the primary actions. Save/Load sit together in a secondary row; Return to Menu is separated by a thin divider and quiet styling. All retain the existing 48-unit touch targets, host/safety validation and save/load callbacks. Failed loads retain the specific existing SaveManager failure message rather than replacing the title.

LOCAL MENU/PAUSED is the title. Online play continues is a separate muted subtitle. The backdrop dims by 60%, while the foreground panel is opaque. No new confirmation workflow, cinematic system or pause manager was added.

Online menus still block only local player/Soul input and never pause the active multiplayer SceneTree. Offline menus still pause only as before, including the existing temporary unpause for load restoration. No invulnerability, gameplay timeout or host-authority behavior was changed.

### Notifications and layering

A reusable SystemToast CanvasLayer presents existing save success/load success/failure signals and forwarded connection/interaction notices. It is non-interactive, uses the compact shared panel style, sits near the safe upper-right below the MENU row, and disappears after two seconds. Long messages wrap. The same persistent scene/timer is reused; incoming messages replace the displayed message instead of creating a queue of Nodes. Its root hides while idle so mobile safe-area polling stops.

InteractionFeedback keeps its sign/modal behavior, but its old free-floating Notice label and lifetime polling are removed; show_notice forwards to the toast. Pause saves report through the same signal-driven toast instead of changing the pause title. Notices do not block movement or dialogue.

Existing layers remain world → touch (10) → HUD (20) → menus/signs (30/40) → battle (50) → dialogue (60) → choices (65) → room fade (70) → Arrival (80) → local menu/settings (90) → development overlay (100). SystemToast uses 110 above modals. No global gameplay theme was installed. Choice/Arrival/sign scenes only receive the shared theme for compatible styling; their managers/flow are unchanged.

Main disables the reusable touch overlay's duplicate top-right Pause button because the HUD now provides one MENU target on every platform. The joystick/Interact/Action layout and input logic are unchanged. The touch scene still defaults to showing its own pause button when used elsewhere; hidden buttons are excluded from debug mouse hit testing and release remains safe.

### Lobby

The lobby uses the exact same vital_retro_theme resource and retro focus-marker script as the Main Menu. A 560-unit maximum centered, safe-area-fitted panel holds the existing code/copy/count/roster/status/Ready/Start/Back controls. It scrolls when space is restricted, with the same muted scrollbar treatment.

Ready status uses bronze/muted-gray plus explicit words, replacing the previous green/pink tint. Lobby script edits only update node paths for the new panel wrapper. Host/join, room-code copying, roster updates, readiness/start validation, peer limit and leave behavior remain unchanged.

## Files created

- `scripts/ui/system_toast.gd`
- `scripts/ui/system_toast.gd.uid` (Godot-generated identity)
- `scenes/ui/system_toast.tscn`
- `docs/INGAME_UI_POLISH.md`

## Files modified

- `ui/themes/vital_retro_theme.tres` — added CompactPanel, DialoguePanel and AdvanceButton variations; original menu palette retained
- `scenes/main.tscn`
- `scenes/ui/network_panel.tscn`
- `scripts/ui/network_panel.gd`
- `scripts/ui/mobile_runtime.gd`
- `scripts/ui/touch_controls.gd`
- `scenes/dialogue/dialogue_box.tscn`
- `scripts/dialogue/dialogue_box.gd`
- `scenes/world/arrival_wake.tscn`
- `scenes/world/arrival_hall.tscn`
- `scenes/world/arrival_sanctum.tscn`
- `scenes/ui/interaction_feedback.tscn`
- `scripts/ui/interaction_feedback.gd`
- `scenes/ui/chocie_overlay.tscn` (existing filename retained)
- `scenes/ui/arrival_overlay.tscn`
- `scenes/menus/lobby.tscn`
- `scripts/menus/lobby.gd`
- `scripts/ui/lobby_player_row.gd`

Godot also updates generated .godot metadata. Earlier/manual workspace changes were retained.

## Validation and manual review

Godot 4.7.2 editor import and editor-context resource loading inspected the theme and eleven affected/composed scenes. All eight affected/new scripts reloaded with OK status. Direct UI script node references and scene resource files were checked statically, with no missing paths. No automated tests, gameplay sessions, Android builds or exports were run.

The restricted environment still reports Windows certificate-store access and global editor-settings write errors, plus editor shutdown RID/ObjectDB warnings from the temporary inspection process. These are separate from menu/script/resource validation and are not evidence of gameplay memory testing. An initial reload of the live editor tool script required keep_state=true; the final reload check passed.

No manual editor wiring is required. For later authorized manual verification, review 640×360 and wider landscape layouts, room/load captions, all save outcomes, host/client pause behavior, Settings Back context, four-player lobby code/roster states, long dialogue/inline choices, tap-to-finish versus tap-to-advance, scroll gestures, native touch/synthetic mouse handling, and keyboard/gamepad focus. Verify single MENU touch targeting and safe-area/notch placement on a real phone. No device behavior is claimed as tested.
