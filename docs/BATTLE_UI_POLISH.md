# Battle UI retro polish

The existing battle layout now uses `ui/themes/vital_retro_theme.tres`, matching MainMenu, lobby, dialogue and pause. The existing scene paths and controller requests stay intact.

- FIGHT/ACT/ITEM/DEFEND, Continue and generated ACT buttons use the shared retro styles and diamond focus/hover script. MENU and ACT Back are quieter secondary actions. Existing input release gates, disabled conditions, audio cues and gamepad/mouse/touch behavior remain.
- The footer draws one compact dark frame behind its existing content, without introducing a new wrapper that would break node/controller paths. Enemy HP/phase/turn/countdown uses a bronze section treatment; party HP uses muted secondary text; the battle log stays off-white with existing wrapping/two-line bounds. Display names truncate at eight characters (with ellipsis) to fit four party entries more comfortably. Underlying names/identities are unchanged.
- Continue has a fixed minimum width instead of stretching across the screen. End controls center; normal/DODGE MENU stays on the right. Continue remains host-only and ends the battle using the same controller method.
- ACT options retain their existing flow layout and 44-unit minimum touch heights, with consistent six-unit spacing and a secondary Back button.
- Background/arena fill use the menu's near-black palette; the arena border is muted gray. Soul colors/numbers, alive-state rendering and high-contrast danger/warning colors are intentionally retained.

No enemy art, ACT requirements/outcomes, command deadlines, HP/damage, attack seeds/formulas, position/interpolation, collision radii, arena fitting, joystick layout, network RPCs/synchronizers, save state or multiplayer authority were changed. Opening MENU still uses the existing local pause behavior: online simulation continues while local input is blocked.

Modified:

- `scenes/battle/battle.tscn`
- `scenes/battle/battle_layout.tscn`
- `scripts/battle/battle_ui.gd`
- `scripts/battle/battle_arena.gd` (two drawing colors only)

Created: `docs/BATTLE_UI_POLISH.md`. Existing shared theme/resources are reused; no new artwork/font/audio is needed. No manual editor setup is required.

Validation is static/parser/resource inspection only. No automated tests, gameplay sessions, Android builds or exports were run. Later manual checks should cover 1/2/4-player command selection and DODGE, long party/enemy names and logs, wrapped ACT options, host/client Continue, keyboard/gamepad focus, small safe areas and touch reach. Existing sandbox certificate/editor-preference and inspection shutdown warnings remain separate from parser/resource status.
