# Retro minimal menu polish

## Scope and palette

MainMenu's title, Internet multiplayer, Local/IP and Settings pages now use a shared restrained retro theme. The reusable Settings panel uses it inside the existing local pause menu too. Lobby, gameplay HUD, dialogue, ChoiceOverlay, battles, touch controls, networking and SaveManager were not redesigned or edited.

| Purpose | Color |
| --- | --- |
| Background | `#090B12` |
| Panel | `#11141D` |
| Button/control surface | `#141821` |
| Hover surface | `#181C26` |
| Muted border | `#383D48` |
| Primary text | `#E8E6DF` |
| Secondary text | `#9A9AA2` |
| Disabled text | `#5F6068` |
| Single main accent | `#B59A62` antique bronze |
| Error status only | `#B87573` muted red |

The existing built-in fallback font is retained: the repository has no dedicated pixel-font asset to reuse. No font download/license dependency or fabricated version label was added. Title/screen/section/body/value sizes are 32/22/13/16/13 logical units. There are no animated backgrounds, gradients, glows, CRT effects, rounded cards or menu-transition delays.

## Theme and components

`ui/themes/vital_retro_theme.tres` owns the reusable StyleBoxes, text colors, type variations, input styles, slider icons, toggle icons, separators and scrollbar styling. Normal controls use dark fills and thin borders; hover/focus uses bronze; pressed state uses a small inset; disabled text is muted. LineEdit focus has a visible border/caret. PrimaryButton and QuietButton distinguish main actions from Back/advanced actions.

The nine tiny SVGs are code-authored UI ornaments, not generated artwork. Slider handles are square diamonds; toggle icons are crisp bordered empty/filled boxes. Slider controls keep a 44-unit interactive height even though their visual tracks/handles are compact. Scrollbars use a restrained 14-unit track/thumb and automatic visibility. Their implementation follows Godot's [Slider theme properties](https://docs.godotengine.org/en/stable/classes/class_slider.html#theme-property-descriptions) and [CheckButton icon properties](https://docs.godotengine.org/en/stable/classes/class_checkbutton.html#theme-property-descriptions).

RetroButton adds a small diamond on hover/focus, providing shape feedback alongside the border/color. RetroSlider draws a focus boundary around its full input area. They do not read/consume input, submit gameplay actions or play extra audio. Existing optional AudioManager button sounds remain connected.

## Main Menu

The full-screen near-black background frames a centered title/menu column. VITAL SOUL is followed by a small outlined Soul diamond/divider and THE ARRIVAL subtitle. Multiplayer/Settings remain primary, Quit secondary and hidden on unsupported platforms as before.

The existing `SafeArea/Center/Pages` hierarchy and every interactive node path remain. Center's presentation-only helper caps title width at 360 logical units (about 56% of the 640-wide baseline), multiplayer at 448 and Settings at 480. Width is clamped to the actual safe area. Pages center short content vertically and scroll taller content. No control was moved to a different script path.

## Settings

Audio, Gameplay and Controls section headers/dividers now group the existing preferences. Slider names and percentage values occupy opposite sides of each heading; control size displays 100% instead of 1.00× but stores the same value. The existing ranges, text speed options, vibration support, reset, SaveManager calls, debounce and profile keys are unchanged.

Development toggles have their own section. Header/divider/help visibility follows the existing debug-build restriction. Existing touch/performance controls and signals remain. MainMenu embeds the preferences without an inner vertical scroll, so its full page uses one outer scroll area. The same panel retains its normal internal scrolling when used in the existing pause menu. Back remains reachable by scrolling, keyboard/gamepad focus or the existing context Back behavior.

## Multiplayer

Internet and Local/IP pages have explicit player-name/room-code or address/port labels and thin separators. Room codes use centered 20-unit text with a short placeholder; maxlength, normalization, keyboard release, submit and networking rules stay unchanged. Host/Join use the primary border treatment. Local/IP is separated under ADVANCED; Back is visually quiet. Status text wraps and uses muted informational, bronze warning or muted-red error presentation without changing the actual messages or connection logic.

## Responsive/mobile/focus notes

The 640×360 viewport, renderer, integer stretch, pixel filtering, orientation, existing safe-area/keyboard calculation and phone touch targets are unchanged. Width fitting responds to viewport, container and safe-area updates, without per-frame polling. Outer scrolling and follow-focus remain available when landscape height is reduced by a software keyboard.

Adding section/ornament nodes invalidates the old assumption that child index 1 is always focusable. The desktop focus helper now targets the existing named Play/Name controls; Settings still uses focus_first, and mobile still avoids opening the keyboard until a text field is tapped. Existing mouse, keyboard/gamepad signals and menu routing are preserved.

No manual editor setup is required: theme resources/scripts are already assigned. Open `scenes/menus/main_menu.tscn` to review the scene and `ui/themes/vital_retro_theme.tres` to adjust shared colors/styles. Settings rows are constructed by the existing runtime panel script. Device appearance and input behavior remain manual verification items; no preview/gameplay session was launched for this pass.

## Files created

- `ui/themes/vital_retro_theme.tres`
- `ui/themes/icons/dropdown.svg`
- `ui/themes/icons/scroll_empty.svg`
- `ui/themes/icons/slider_grabber.svg`
- `ui/themes/icons/slider_grabber_highlight.svg`
- `ui/themes/icons/slider_grabber_disabled.svg`
- `ui/themes/icons/toggle_on.svg`
- `ui/themes/icons/toggle_off.svg`
- `ui/themes/icons/toggle_disabled.svg`
- `ui/themes/icons/soul_emblem.svg`
- Godot-generated `.svg.import` files for those nine icons
- `scripts/ui/retro_button.gd` and its Godot-generated UID
- `scripts/ui/retro_slider.gd` and its Godot-generated UID
- `scripts/ui/retro_menu_layout.gd` and its Godot-generated UID
- `docs/RETRO_MENU_POLISH.md`

## Files modified

- `scenes/menus/main_menu.tscn`
- `scripts/menus/main_menu.gd`
- `scenes/ui/settings_panel.tscn`
- `scripts/ui/settings_panel.gd`

Godot also updates generated `.godot` metadata. Existing unrelated/manual workspace changes were retained.

## Static validation

Godot 4.7.2 editor import loaded the new icons/theme/scenes. An editor-context resource audit loaded both modified scenes, inspected theme bases/icons and reloaded all five affected/new scripts with status OK (0). Source inspection found all 24 direct MainMenu script node references present and every external scene resource file present. No automated tests, gameplay sessions, Android builds or exports were run.

The restricted environment reported failure to read Windows' certificate store and to save global Godot editor preferences outside the workspace. The temporary editor-context inspection also emitted editor shutdown RID/ObjectDB warnings. Those messages are not successful gameplay/memory validation or menu parser failures; no gameplay scene was instantiated by that inspection. Visual fit, touchscreen comfort and focus behavior still need manual review in Godot/on a phone.
