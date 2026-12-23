# Chapter 3-4 mobile puzzle audit

The current puzzles use the same `interact` action as the on-screen Interact TouchScreenButton, keyboard and gamepad. Joystick movement passes through the existing local input adapter. No Chapter 3-4 puzzle script directly polls keyboard keys, mouse clicks or a desktop-only action. Host room transactions, range/line-of-sight checks, StoryManager and ChoiceManager remain authoritative.

## Audit coverage

Static inspection covered 40 registered Chapter 3-4 room scenes and 81 puzzle interactables:

| Family | Objects | Mobile operation |
| --- | ---: | --- |
| Memory anchors | 17 | Move near the anchor and tap Interact to switch shared layers. |
| Evidence records | 28 | Tap Interact; shared dialogue presents readable text/choices. |
| Investigation tables | 6 | Tap Interact, then tap a large option in the scrollable vote overlay. |
| Stanly perspective controls | 4 | Tap Interact repeatedly to cycle snapped lamp/mirror/reflector/curtain states. |
| Renz mechanisms | 7 | Tap Interact to cycle weights/ramp/pin/deflector or release the mass/ram. |
| Lance controls | 8 | Tap Interact to toggle anchors, choose a power route or service stabilizers. |
| Yael controls | 11 | Tap Interact to queue a platform/gravity state or wake a rest component. |

All inspected objects have the shared interaction hitbox/shape, layer 2 routing and synchronized interaction revisions. The earlier manual fallback logic in spotlight_perspective.gd and trial_component.gd is preserved. Current Android export settings include all Godot resources plus JSON/config files; no export/build was performed. Choice options already use 52-unit minimum heights, wrapping text, a ScrollContainer and MobileSafeArea. World touch buttons retain their minimum target size and multi-touch joystick implementation.

## Changes

- `scripts/chapter4/fracture_control.gd`: add canonical stable-ID fallback bindings for four bridge anchors, the routing console and three stabilizers. `Auto` (-1) distinguishes missing exported values from intentional zero values. Explicit authored control/index values take precedence. Execution and drawing use the same resolved binding; invalid unknown bindings are rejected safely. Contextual prompts identify the specific anchor/route/service operation.
- `scripts/chapter4/pulse_delay_control.gd`: apply the same approach to four causeway consoles, four gravity directions and three rest components. Exported defaults no longer silently map missing values to Platform 0. Context prompts identify the platform number, gravity direction or component letter.
- This document records the audit and manual device checklist.

No puzzle solutions, progression flags, timer durations, choice rules, player collision/hurtbox sizes, network authority, existing Chapter 3 fixes or artwork are changed. No new input actions, arbitrary physics or desktop-only puzzle interface is introduced.

## Static result and limits

Scene/configuration inspection: 40 rooms, 81 puzzle objects, 19 Chapter 4 fallback bindings, zero failures. Project parser/resource scan: 184 scripts, 229 resources, 40 Chapter 4 dialogue graphs, 11 boss finals and zero validation failures. Existing Windows certificate-store and stale-art-UID fallback warnings are environment/import warnings, not new puzzle parser failures.

These checks establish source/data compatibility, not on-device behavior. No gameplay scenes, input/physics simulations, multiplayer suites, Android builds/exports or benchmarks were run under the current static-validation-only restriction.

## Manual phone verification still needed

1. Use the current Android export on a phone, enable touch controls, and try both default and largest control size in landscape with safe-area/notch padding.
2. Move and tap Interact with separate fingers. Confirm short taps advance each control once, releasing stops movement, and nearby target selection/proximity prompts remain usable.
3. Switch Present/Memory, inspect clues, scroll investigation options and complete a vote without a keyboard. Check Stanly's four controls and both Renz trials, preserving the earlier Android fixes.
4. Toggle all four Lance anchors independently, choose every emergency route, and service Foundation/Flow/Relay. Complete the bridge and stabilization timer.
5. Queue all four Yael platforms, select all four gravity states and rotate/rest A/B/C. Confirm delayed countdowns and independent saved slots rather than every control acting as slot zero.
6. Save/load partial puzzle progress and pending delays. Background/resume during each puzzle and during a vote; check for stuck input or accidental repeated activation.
7. With two phones/instances, verify the non-host can operate every mechanism, repeat an interaction after its revision updates, and see the same story/puzzle state after reconnect/late join. This audit did not execute that flow.
