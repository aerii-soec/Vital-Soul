# Vital Soul sound inventory

[VS05 integration and verification](VS05_AUDIO.md) · [Runtime definitions](../scripts/audio/sfx_catalog.gd)

Each file path starts at the Godot project root. Each WAV has a matching `.wav.import` sidecar. A take is an independently addressable file. Pitch scatter does not count as another take. Only the two rows marked Yes loop, using private runtime copies.

**Sound** identifies new nonmusical OpenAI Sound recordings edited offline for Vital Soul. Edits include cuts, fades, mono conversion, gain staging, and layered or reversed material. No external music or added sample library was used. The source recordings and signed editing data stay outside the game.

**Project** identifies the eight existing original Emman WAVs. See the [original attribution](../audio/sfx/battle/emman/README.md) and [project terms](../LICENSE_VITAL_SOUL.txt). This inventory grants no separate redistribution license.

## Interface

17 events · 18 files

| Event | Purpose and trigger | Bus | Takes | Loop | Source | Files |
| --- | --- | --- | ---: | --- | --- | --- |
| `ui_open` | Menu opens | UI | 1 | No | Sound | [ui_open.wav](../audio/sfx/ui/ui_open.wav) `res://audio/sfx/ui/ui_open.wav` |
| `ui_close` | Menu closes | UI | 1 | No | Sound | [ui_close.wav](../audio/sfx/ui/ui_close.wav) `res://audio/sfx/ui/ui_close.wav` |
| `ui_focus` | Focus changes or the mouse moves over a new control | UI | 2 | No | Sound | [ui_focus_01.wav](../audio/sfx/ui/ui_focus_01.wav) `res://audio/sfx/ui/ui_focus_01.wav`<br>[ui_focus_02.wav](../audio/sfx/ui/ui_focus_02.wav) `res://audio/sfx/ui/ui_focus_02.wav` |
| `ui_confirm` | Activate a standard button | UI | 1 | No | Sound | [ui_confirm.wav](../audio/sfx/ui/ui_confirm.wav) `res://audio/sfx/ui/ui_confirm.wav` |
| `ui_cancel` | Cancel or go back | UI | 1 | No | Sound | [ui_cancel.wav](../audio/sfx/ui/ui_cancel.wav) `res://audio/sfx/ui/ui_cancel.wav` |
| `ui_disabled` | Press an unavailable control | UI | 1 | No | Sound | [ui_disabled.wav](../audio/sfx/ui/ui_disabled.wav) `res://audio/sfx/ui/ui_disabled.wav` |
| `ui_error` | Save or load failure | UI | 1 | No | Sound | [ui_error.wav](../audio/sfx/ui/ui_error.wav) `res://audio/sfx/ui/ui_error.wav` |
| `ui_tab` | Switch a panel or tab | UI | 1 | No | Sound | [ui_tab.wav](../audio/sfx/ui/ui_tab.wav) `res://audio/sfx/ui/ui_tab.wav` |
| `ui_on` | Enable an option | UI | 1 | No | Sound | [ui_on.wav](../audio/sfx/ui/ui_on.wav) `res://audio/sfx/ui/ui_on.wav` |
| `ui_off` | Disable an option | UI | 1 | No | Sound | [ui_off.wav](../audio/sfx/ui/ui_off.wav) `res://audio/sfx/ui/ui_off.wav` |
| `ui_slider` | Adjust a setting | UI | 1 | No | Sound | [ui_slider.wav](../audio/sfx/ui/ui_slider.wav) `res://audio/sfx/ui/ui_slider.wav` |
| `ui_notification` | Route or milestone unlocked | UI | 1 | No | Sound | [ui_notification.wav](../audio/sfx/ui/ui_notification.wav) `res://audio/sfx/ui/ui_notification.wav` |
| `ui_item_select` | Choose an authored ACT option | UI | 1 | No | Sound | [ui_item_select.wav](../audio/sfx/ui/ui_item_select.wav) `res://audio/sfx/ui/ui_item_select.wav` |
| `ui_item_use` | Activate a memory anchor | UI | 1 | No | Sound | [ui_item_use.wav](../audio/sfx/ui/ui_item_use.wav) `res://audio/sfx/ui/ui_item_use.wav` |
| `battle_command` | Commit FIGHT | UI | 1 | No | Sound | [battle_command.wav](../audio/sfx/ui/battle_command.wav) `res://audio/sfx/ui/battle_command.wav` |
| `battle_act` | Open ACT | UI | 1 | No | Sound | [battle_act.wav](../audio/sfx/ui/battle_act.wav) `res://audio/sfx/ui/battle_act.wav` |
| `battle_mercy` | Select MERCY | UI | 1 | No | Sound | [battle_mercy.wav](../audio/sfx/ui/battle_mercy.wav) `res://audio/sfx/ui/battle_mercy.wav` |

## Dialogue

11 events · 21 files

| Event | Purpose and trigger | Bus | Takes | Loop | Source | Files |
| --- | --- | --- | ---: | --- | --- | --- |
| `dialogue_open` | Start a conversation | Dialogue | 1 | No | Sound | [dialogue_open.wav](../audio/sfx/dialogue/dialogue_open.wav) `res://audio/sfx/dialogue/dialogue_open.wav` |
| `dialogue_advance` | Advance to a new page | Dialogue | 1 | No | Sound | [dialogue_advance.wav](../audio/sfx/dialogue/dialogue_advance.wav) `res://audio/sfx/dialogue/dialogue_advance.wav` |
| `dialogue_complete` | Page finishes typing or is skipped | Dialogue | 1 | No | Sound | [dialogue_complete.wav](../audio/sfx/dialogue/dialogue_complete.wav) `res://audio/sfx/dialogue/dialogue_complete.wav` |
| `dialogue_close` | Dismiss dialogue | Dialogue | 1 | No | Sound | [dialogue_close.wav](../audio/sfx/dialogue/dialogue_close.wav) `res://audio/sfx/dialogue/dialogue_close.wav` |
| `dialogue_portrait` | Speaker changes during a conversation | Dialogue | 1 | No | Sound | [dialogue_portrait.wav](../audio/sfx/dialogue/dialogue_portrait.wav) `res://audio/sfx/dialogue/dialogue_portrait.wav` |
| `choice_select` | Select a dialogue response | Dialogue | 1 | No | Sound | [choice_select.wav](../audio/sfx/dialogue/choice_select.wav) `res://audio/sfx/dialogue/choice_select.wav` |
| `blip_warm` | Voiced text reveal for warm speakers | Dialogue | 3 | No | Sound | [blip_warm_01.wav](../audio/sfx/dialogue/blip_warm_01.wav) `res://audio/sfx/dialogue/blip_warm_01.wav`<br>[blip_warm_02.wav](../audio/sfx/dialogue/blip_warm_02.wav) `res://audio/sfx/dialogue/blip_warm_02.wav`<br>[blip_warm_03.wav](../audio/sfx/dialogue/blip_warm_03.wav) `res://audio/sfx/dialogue/blip_warm_03.wav` |
| `blip_bright` | Voiced text reveal for bright speakers | Dialogue | 3 | No | Sound | [blip_bright_01.wav](../audio/sfx/dialogue/blip_bright_01.wav) `res://audio/sfx/dialogue/blip_bright_01.wav`<br>[blip_bright_02.wav](../audio/sfx/dialogue/blip_bright_02.wav) `res://audio/sfx/dialogue/blip_bright_02.wav`<br>[blip_bright_03.wav](../audio/sfx/dialogue/blip_bright_03.wav) `res://audio/sfx/dialogue/blip_bright_03.wav` |
| `blip_robot` | Voiced text reveal for robot speakers | Dialogue | 3 | No | Sound | [blip_robot_01.wav](../audio/sfx/dialogue/blip_robot_01.wav) `res://audio/sfx/dialogue/blip_robot_01.wav`<br>[blip_robot_02.wav](../audio/sfx/dialogue/blip_robot_02.wav) `res://audio/sfx/dialogue/blip_robot_02.wav`<br>[blip_robot_03.wav](../audio/sfx/dialogue/blip_robot_03.wav) `res://audio/sfx/dialogue/blip_robot_03.wav` |
| `blip_dark` | Voiced text reveal for dark speakers | Dialogue | 3 | No | Sound | [blip_dark_01.wav](../audio/sfx/dialogue/blip_dark_01.wav) `res://audio/sfx/dialogue/blip_dark_01.wav`<br>[blip_dark_02.wav](../audio/sfx/dialogue/blip_dark_02.wav) `res://audio/sfx/dialogue/blip_dark_02.wav`<br>[blip_dark_03.wav](../audio/sfx/dialogue/blip_dark_03.wav) `res://audio/sfx/dialogue/blip_dark_03.wav` |
| `blip_soft` | Voiced text reveal for soft speakers | Dialogue | 3 | No | Sound | [blip_soft_01.wav](../audio/sfx/dialogue/blip_soft_01.wav) `res://audio/sfx/dialogue/blip_soft_01.wav`<br>[blip_soft_02.wav](../audio/sfx/dialogue/blip_soft_02.wav) `res://audio/sfx/dialogue/blip_soft_02.wav`<br>[blip_soft_03.wav](../audio/sfx/dialogue/blip_soft_03.wav) `res://audio/sfx/dialogue/blip_soft_03.wav` |

## GAMBLE

18 events · 19 files

| Event | Purpose and trigger | Bus | Takes | Loop | Source | Files |
| --- | --- | --- | ---: | --- | --- | --- |
| `gamble_reel` | While at least one reel moves, speed follows animation | Gamble | 1 | Yes | Sound | [gamble_reel.wav](../audio/sfx/gamble/gamble_reel.wav) `res://audio/sfx/gamble/gamble_reel.wav` |
| `gamble_open` | GAMBLE panel shown | Gamble | 1 | No | Sound | [gamble_open.wav](../audio/sfx/gamble/gamble_open.wav) `res://audio/sfx/gamble/gamble_open.wav` |
| `gamble_spin` | Spin accepted | Gamble | 1 | No | Sound | [gamble_spin.wav](../audio/sfx/gamble/gamble_spin.wav) `res://audio/sfx/gamble/gamble_spin.wav` |
| `gamble_tick` | Passing symbols during spin | Gamble | 2 | No | Sound | [gamble_tick_01.wav](../audio/sfx/gamble/gamble_tick_01.wav) `res://audio/sfx/gamble/gamble_tick_01.wav`<br>[gamble_tick_02.wav](../audio/sfx/gamble/gamble_tick_02.wav) `res://audio/sfx/gamble/gamble_tick_02.wav` |
| `gamble_reel_stop` | First reel stops | Gamble | 1 | No | Sound | [gamble_reel_stop.wav](../audio/sfx/gamble/gamble_reel_stop.wav) `res://audio/sfx/gamble/gamble_reel_stop.wav` |
| `gamble_stop_two` | Second reel stops | Gamble | 1 | No | Sound | [gamble_stop_two.wav](../audio/sfx/gamble/gamble_stop_two.wav) `res://audio/sfx/gamble/gamble_stop_two.wav` |
| `gamble_stop_three` | Third reel stops | Gamble | 1 | No | Sound | [gamble_stop_three.wav](../audio/sfx/gamble/gamble_stop_three.wav) `res://audio/sfx/gamble/gamble_stop_three.wav` |
| `gamble_lock` | Non-skull reel symbol locks | Gamble | 1 | No | Sound | [gamble_lock.wav](../audio/sfx/gamble/gamble_lock.wav) `res://audio/sfx/gamble/gamble_lock.wav` |
| `gamble_bad_lock` | Skull seats | Gamble | 1 | No | Sound | [gamble_bad_lock.wav](../audio/sfx/gamble/gamble_bad_lock.wav) `res://audio/sfx/gamble/gamble_bad_lock.wav` |
| `gamble_pair` | Matching pair revealed | Gamble | 1 | No | Sound | [gamble_pair.wav](../audio/sfx/gamble/gamble_pair.wav) `res://audio/sfx/gamble/gamble_pair.wav` |
| `gamble_triple` | Three of a kind excluding BUST and JACKPOT | Gamble | 1 | No | Sound | [gamble_triple.wav](../audio/sfx/gamble/gamble_triple.wav) `res://audio/sfx/gamble/gamble_triple.wav` |
| `gamble_positive` | Benefits without a match or skull | Gamble | 1 | No | Sound | [gamble_positive.wav](../audio/sfx/gamble/gamble_positive.wav) `res://audio/sfx/gamble/gamble_positive.wav` |
| `gamble_negative` | Skull pair or no beneficial effect | Gamble | 1 | No | Sound | [gamble_negative.wav](../audio/sfx/gamble/gamble_negative.wav) `res://audio/sfx/gamble/gamble_negative.wav` |
| `gamble_mixed` | Three different symbols, including a skull and a benefit | Gamble | 1 | No | Sound | [gamble_mixed.wav](../audio/sfx/gamble/gamble_mixed.wav) `res://audio/sfx/gamble/gamble_mixed.wav` |
| `gamble_jackpot` | Jackpot reveal | Gamble | 1 | No | Sound | [gamble_jackpot.wav](../audio/sfx/gamble/gamble_jackpot.wav) `res://audio/sfx/gamble/gamble_jackpot.wav` |
| `gamble_bust` | Bust reveal | Gamble | 1 | No | Sound | [gamble_bust.wav](../audio/sfx/gamble/gamble_bust.wav) `res://audio/sfx/gamble/gamble_bust.wav` |
| `gamble_reward` | A revealed non-bust outcome with a benefit resolves | Gamble | 1 | No | Sound | [gamble_reward.wav](../audio/sfx/gamble/gamble_reward.wav) `res://audio/sfx/gamble/gamble_reward.wav` |
| `gamble_close` | GAMBLE panel hidden | Gamble | 1 | No | Sound | [gamble_close.wav](../audio/sfx/gamble/gamble_close.wav) `res://audio/sfx/gamble/gamble_close.wav` |

## Footsteps

8 events · 24 files

| Event | Purpose and trigger | Bus | Takes | Loop | Source | Files |
| --- | --- | --- | ---: | --- | --- | --- |
| `step_grass` | Walking over grass underfoot | Footsteps | 3 | No | Sound | [step_grass_01.wav](../audio/sfx/footsteps/grass/step_grass_01.wav) `res://audio/sfx/footsteps/grass/step_grass_01.wav`<br>[step_grass_02.wav](../audio/sfx/footsteps/grass/step_grass_02.wav) `res://audio/sfx/footsteps/grass/step_grass_02.wav`<br>[step_grass_03.wav](../audio/sfx/footsteps/grass/step_grass_03.wav) `res://audio/sfx/footsteps/grass/step_grass_03.wav` |
| `step_dirt` | Walking over dirt underfoot | Footsteps | 3 | No | Sound | [step_dirt_01.wav](../audio/sfx/footsteps/dirt/step_dirt_01.wav) `res://audio/sfx/footsteps/dirt/step_dirt_01.wav`<br>[step_dirt_02.wav](../audio/sfx/footsteps/dirt/step_dirt_02.wav) `res://audio/sfx/footsteps/dirt/step_dirt_02.wav`<br>[step_dirt_03.wav](../audio/sfx/footsteps/dirt/step_dirt_03.wav) `res://audio/sfx/footsteps/dirt/step_dirt_03.wav` |
| `step_stone` | Walking over stone underfoot | Footsteps | 3 | No | Sound | [step_stone_01.wav](../audio/sfx/footsteps/stone/step_stone_01.wav) `res://audio/sfx/footsteps/stone/step_stone_01.wav`<br>[step_stone_02.wav](../audio/sfx/footsteps/stone/step_stone_02.wav) `res://audio/sfx/footsteps/stone/step_stone_02.wav`<br>[step_stone_03.wav](../audio/sfx/footsteps/stone/step_stone_03.wav) `res://audio/sfx/footsteps/stone/step_stone_03.wav` |
| `step_cobble` | Walking over cobble underfoot | Footsteps | 3 | No | Sound | [step_cobble_01.wav](../audio/sfx/footsteps/cobble/step_cobble_01.wav) `res://audio/sfx/footsteps/cobble/step_cobble_01.wav`<br>[step_cobble_02.wav](../audio/sfx/footsteps/cobble/step_cobble_02.wav) `res://audio/sfx/footsteps/cobble/step_cobble_02.wav`<br>[step_cobble_03.wav](../audio/sfx/footsteps/cobble/step_cobble_03.wav) `res://audio/sfx/footsteps/cobble/step_cobble_03.wav` |
| `step_wood` | Walking over wood underfoot | Footsteps | 3 | No | Sound | [step_wood_01.wav](../audio/sfx/footsteps/wood/step_wood_01.wav) `res://audio/sfx/footsteps/wood/step_wood_01.wav`<br>[step_wood_02.wav](../audio/sfx/footsteps/wood/step_wood_02.wav) `res://audio/sfx/footsteps/wood/step_wood_02.wav`<br>[step_wood_03.wav](../audio/sfx/footsteps/wood/step_wood_03.wav) `res://audio/sfx/footsteps/wood/step_wood_03.wav` |
| `step_metal` | Walking over metal underfoot | Footsteps | 3 | No | Sound | [step_metal_01.wav](../audio/sfx/footsteps/metal/step_metal_01.wav) `res://audio/sfx/footsteps/metal/step_metal_01.wav`<br>[step_metal_02.wav](../audio/sfx/footsteps/metal/step_metal_02.wav) `res://audio/sfx/footsteps/metal/step_metal_02.wav`<br>[step_metal_03.wav](../audio/sfx/footsteps/metal/step_metal_03.wav) `res://audio/sfx/footsteps/metal/step_metal_03.wav` |
| `step_wet` | Walking over wet underfoot | Footsteps | 3 | No | Sound | [step_wet_01.wav](../audio/sfx/footsteps/wet/step_wet_01.wav) `res://audio/sfx/footsteps/wet/step_wet_01.wav`<br>[step_wet_02.wav](../audio/sfx/footsteps/wet/step_wet_02.wav) `res://audio/sfx/footsteps/wet/step_wet_02.wav`<br>[step_wet_03.wav](../audio/sfx/footsteps/wet/step_wet_03.wav) `res://audio/sfx/footsteps/wet/step_wet_03.wav` |
| `step_carpet` | Walking over carpet underfoot | Footsteps | 3 | No | Sound | [step_carpet_01.wav](../audio/sfx/footsteps/carpet/step_carpet_01.wav) `res://audio/sfx/footsteps/carpet/step_carpet_01.wav`<br>[step_carpet_02.wav](../audio/sfx/footsteps/carpet/step_carpet_02.wav) `res://audio/sfx/footsteps/carpet/step_carpet_02.wav`<br>[step_carpet_03.wav](../audio/sfx/footsteps/carpet/step_carpet_03.wav) `res://audio/sfx/footsteps/carpet/step_carpet_03.wav` |

## Environment

19 events · 19 files

| Event | Purpose and trigger | Bus | Takes | Loop | Source | Files |
| --- | --- | --- | ---: | --- | --- | --- |
| `world_door` | Door opens | Environment | 1 | No | Sound | [world_door.wav](../audio/sfx/environment/world_door.wav) `res://audio/sfx/environment/world_door.wav` |
| `world_steel` | Steel latch or lockdown releases | Environment | 1 | No | Sound | [world_steel.wav](../audio/sfx/environment/world_steel.wav) `res://audio/sfx/environment/world_steel.wav` |
| `world_gate` | Gate moves | Environment | 1 | No | Sound | [world_gate.wav](../audio/sfx/environment/world_gate.wav) `res://audio/sfx/environment/world_gate.wav` |
| `world_lever` | Release lever on a mechanical trial | Environment | 1 | No | Sound | [world_lever.wav](../audio/sfx/environment/world_lever.wav) `res://audio/sfx/environment/world_lever.wav` |
| `world_switch` | Switch, pedestal or puzzle plate changes | Environment | 1 | No | Sound | [world_switch.wav](../audio/sfx/environment/world_switch.wav) `res://audio/sfx/environment/world_switch.wav` |
| `world_machine` | Activate machinery | Environment | 1 | No | Sound | [world_machine.wav](../audio/sfx/environment/world_machine.wav) `res://audio/sfx/environment/world_machine.wav` |
| `world_chest` | Collectible, echo shard or pickup marker | Environment | 1 | No | Sound | [world_chest.wav](../audio/sfx/environment/world_chest.wav) `res://audio/sfx/environment/world_chest.wav` |
| `world_paper` | Read a sign, evidence or record | Environment | 1 | No | Sound | [world_paper.wav](../audio/sfx/environment/world_paper.wav) `res://audio/sfx/environment/world_paper.wav` |
| `world_secret` | A previously unread discovery becomes known | Environment | 1 | No | Sound | [world_secret.wav](../audio/sfx/environment/world_secret.wav) `res://audio/sfx/environment/world_secret.wav` |
| `world_save` | Campaign save succeeds, including in the pause panel | Environment | 1 | No | Sound | [world_save.wav](../audio/sfx/environment/world_save.wav) `res://audio/sfx/environment/world_save.wav` |
| `world_load` | Campaign load succeeds | Environment | 1 | No | Sound | [world_load.wav](../audio/sfx/environment/world_load.wav) `res://audio/sfx/environment/world_load.wav` |
| `world_teleport` | Transition at a late-game rift or threshold | Environment | 1 | No | Sound | [world_teleport.wav](../audio/sfx/environment/world_teleport.wav) `res://audio/sfx/environment/world_teleport.wav` |
| `world_puzzle` | Solve a puzzle | Environment | 1 | No | Sound | [world_puzzle.wav](../audio/sfx/environment/world_puzzle.wav) `res://audio/sfx/environment/world_puzzle.wav` |
| `pulse_hum` | Pulse signal, memory anchor or relay changes | Environment | 1 | No | Sound | [pulse_hum.wav](../audio/sfx/environment/pulse_hum.wav) `res://audio/sfx/environment/pulse_hum.wav` |
| `world_fault` | A fracture control emits a failure spark | Environment | 1 | No | Sound | [world_fault.wav](../audio/sfx/environment/world_fault.wav) `res://audio/sfx/environment/world_fault.wav` |
| `world_bridge` | Bridge changes state | Environment | 1 | No | Sound | [world_bridge.wav](../audio/sfx/environment/world_bridge.wav) `res://audio/sfx/environment/world_bridge.wav` |
| `world_water` | Water mechanism changes | Environment | 1 | No | Sound | [world_water.wav](../audio/sfx/environment/world_water.wav) `res://audio/sfx/environment/world_water.wav` |
| `interaction` | Interact with an uncategorised object | Environment | 1 | No | Sound | [interaction.wav](../audio/sfx/environment/interaction.wav) `res://audio/sfx/environment/interaction.wav` |
| `room_transition` | Cross a room boundary | Environment | 1 | No | Sound | [room_transition.wav](../audio/sfx/environment/room_transition.wav) `res://audio/sfx/environment/room_transition.wav` |

## Player

15 events · 17 files

| Event | Purpose and trigger | Bus | Takes | Loop | Source | Files |
| --- | --- | --- | ---: | --- | --- | --- |
| `swing_will` | FIGHT swing for Will | Combat | 1 | No | Sound | [swing_will.wav](../audio/sfx/player/attacks/swing_will.wav) `res://audio/sfx/player/attacks/swing_will.wav` |
| `swing_heart` | FIGHT swing for Heart | Combat | 1 | No | Sound | [swing_heart.wav](../audio/sfx/player/attacks/swing_heart.wav) `res://audio/sfx/player/attacks/swing_heart.wav` |
| `swing_mind` | FIGHT swing for Mind | Combat | 1 | No | Sound | [swing_mind.wav](../audio/sfx/player/attacks/swing_mind.wav) `res://audio/sfx/player/attacks/swing_mind.wav` |
| `swing_spark` | FIGHT swing for Spark | Combat | 1 | No | Sound | [swing_spark.wav](../audio/sfx/player/attacks/swing_spark.wav) `res://audio/sfx/player/attacks/swing_spark.wav` |
| `soul_arrive` | Local Soul enters dodge or Nim opens the void | Combat | 1 | No | Sound | [soul_arrive.wav](../audio/sfx/player/soul/soul_arrive.wav) `res://audio/sfx/player/soul/soul_arrive.wav` |
| `soul_dodge` | Begin moving or reverse course in dodge | Combat | 2 | No | Sound | [soul_dodge_01.wav](../audio/sfx/player/soul/soul_dodge_01.wav) `res://audio/sfx/player/soul/soul_dodge_01.wav`<br>[soul_dodge_02.wav](../audio/sfx/player/soul/soul_dodge_02.wav) `res://audio/sfx/player/soul/soul_dodge_02.wav` |
| `soul_vanish` | Local Soul leaves dodge or Vital reaches No Connection | Combat | 1 | No | Sound | [soul_vanish.wav](../audio/sfx/player/soul/soul_vanish.wav) `res://audio/sfx/player/soul/soul_vanish.wav` |
| `soul_break` | Local Soul falls to zero HP | Combat | 1 | No | Sound | [soul_break.wav](../audio/sfx/player/soul/soul_break.wav) `res://audio/sfx/player/soul/soul_break.wav` |
| `battle_damage` | Local player loses HP | Combat | 2 | No | Sound | [battle_damage_01.wav](../audio/sfx/player/health/battle_damage_01.wav) `res://audio/sfx/player/health/battle_damage_01.wav`<br>[battle_damage_02.wav](../audio/sfx/player/health/battle_damage_02.wav) `res://audio/sfx/player/health/battle_damage_02.wav` |
| `battle_heal` | Actual local HP gain | Combat | 1 | No | Sound | [battle_heal.wav](../audio/sfx/player/health/battle_heal.wav) `res://audio/sfx/player/health/battle_heal.wav` |
| `battle_guard` | Shield takes a hit or parry succeeds | Combat | 1 | No | Sound | [battle_guard.wav](../audio/sfx/player/health/battle_guard.wav) `res://audio/sfx/player/health/battle_guard.wav` |
| `battle_defend` | The local player receives timeout guard | Combat | 1 | No | Sound | [battle_defend.wav](../audio/sfx/player/health/battle_defend.wav) `res://audio/sfx/player/health/battle_defend.wav` |
| `danger` | Enter low health | Combat | 1 | No | Sound | [danger.wav](../audio/sfx/player/health/danger.wav) `res://audio/sfx/player/health/danger.wav` |
| `heartbeat` | Critical HP, pitch rises as HP falls | Combat | 1 | Yes | Sound | [heartbeat.wav](../audio/sfx/player/health/heartbeat.wav) `res://audio/sfx/player/health/heartbeat.wav` |
| `recover` | Exit low health | Combat | 1 | No | Sound | [recover.wav](../audio/sfx/player/health/recover.wav) `res://audio/sfx/player/health/recover.wav` |

## Combat

17 events · 20 files

| Event | Purpose and trigger | Bus | Takes | Loop | Source | Files |
| --- | --- | --- | ---: | --- | --- | --- |
| `impact_soft` | Nonlethal damage below the party baseline | Combat | 2 | No | Sound | [impact_soft_01.wav](../audio/sfx/combat/impacts/impact_soft_01.wav) `res://audio/sfx/combat/impacts/impact_soft_01.wav`<br>[impact_soft_02.wav](../audio/sfx/combat/impacts/impact_soft_02.wav) `res://audio/sfx/combat/impacts/impact_soft_02.wav` |
| `impact_hit` | Confirmed party damage equals the summed attack stat | Combat | 2 | No | Sound | [impact_hit_01.wav](../audio/sfx/combat/impacts/impact_hit_01.wav) `res://audio/sfx/combat/impacts/impact_hit_01.wav`<br>[impact_hit_02.wav](../audio/sfx/combat/impacts/impact_hit_02.wav) `res://audio/sfx/combat/impacts/impact_hit_02.wav` |
| `impact_heavy` | Nonlethal damage exceeds the party baseline | Combat | 2 | No | Sound | [impact_heavy_01.wav](../audio/sfx/combat/impacts/impact_heavy_01.wav) `res://audio/sfx/combat/impacts/impact_heavy_01.wav`<br>[impact_heavy_02.wav](../audio/sfx/combat/impacts/impact_heavy_02.wav) `res://audio/sfx/combat/impacts/impact_heavy_02.wav` |
| `impact_final` | A confirmed hit brings enemy HP to zero | Combat | 1 | No | Sound | [impact_final.wav](../audio/sfx/combat/impacts/impact_final.wav) `res://audio/sfx/combat/impacts/impact_final.wav` |
| `impact_miss` | FIGHT resolves with no confirmed hit | Combat | 1 | No | Sound | [impact_miss.wav](../audio/sfx/combat/impacts/impact_miss.wav) `res://audio/sfx/combat/impacts/impact_miss.wav` |
| `impact_block` | Lance absorbs the entire blow | Combat | 1 | No | Sound | [impact_block.wav](../audio/sfx/combat/impacts/impact_block.wav) `res://audio/sfx/combat/impacts/impact_block.wav` |
| `battle_start` | Battle introduction | Combat | 1 | No | Sound | [battle_start.wav](../audio/sfx/combat/special/battle_start.wav) `res://audio/sfx/combat/special/battle_start.wav` |
| `battle_enemy_attack` | Normal enemy preparation, layered with the encounter warning | Combat | 1 | No | Sound | [battle_enemy_attack.wav](../audio/sfx/combat/special/battle_enemy_attack.wav) `res://audio/sfx/combat/special/battle_enemy_attack.wav` |
| `pulse_warning` | Power overload, altered rules or Soul warning | Combat | 1 | No | Sound | [pulse_warning.wav](../audio/sfx/combat/special/pulse_warning.wav) `res://audio/sfx/combat/special/pulse_warning.wav` |
| `battle_phase` | Major phase or special stage changes | Combat | 1 | No | Sound | [battle_phase.wav](../audio/sfx/combat/special/battle_phase.wav) `res://audio/sfx/combat/special/battle_phase.wav` |
| `battle_finish` | Victory, defeat of an opponent, or lethal resolution | Combat | 1 | No | Sound | [battle_finish.wav](../audio/sfx/combat/special/battle_finish.wav) `res://audio/sfx/combat/special/battle_finish.wav` |
| `battle_peace` | Peaceful resolution or the quiet closing stage of Five Heartbeats | Combat | 1 | No | Sound | [battle_peace.wav](../audio/sfx/combat/special/battle_peace.wav) `res://audio/sfx/combat/special/battle_peace.wav` |
| `battle_end` | Party loses a battle or another non-victory ending | Combat | 1 | No | Sound | [battle_end.wav](../audio/sfx/combat/special/battle_end.wav) `res://audio/sfx/combat/special/battle_end.wav` |
| `final_warning` | Final attack declared | Combat | 1 | No | Sound | [final_warning.wav](../audio/sfx/combat/special/final_warning.wav) `res://audio/sfx/combat/special/final_warning.wav` |
| `final_charge` | Windup during final preparation | Combat | 1 | No | Sound | [final_charge.wav](../audio/sfx/combat/special/final_charge.wav) `res://audio/sfx/combat/special/final_charge.wav` |
| `final_release` | Ultimate begins, delayed through Nim’s harmless opening. Emman uses his own finale | Combat | 1 | No | Sound | [final_release.wav](../audio/sfx/combat/special/final_release.wav) `res://audio/sfx/combat/special/final_release.wav` |
| `final_fade` | Surviving a final dodge. Emman uses his own finish | Combat | 1 | No | Sound | [final_fade.wav](../audio/sfx/combat/special/final_fade.wav) `res://audio/sfx/combat/special/final_fade.wav` |

## Hazards

23 events · 37 files

| Event | Purpose and trigger | Bus | Takes | Loop | Source | Files |
| --- | --- | --- | ---: | --- | --- | --- |
| `shot_crockery` | Crockery, flying food becomes live, grouped by active component | Combat | 2 | No | Sound | [shot_crockery_01.wav](../audio/sfx/combat/projectiles/shot_crockery_01.wav) `res://audio/sfx/combat/projectiles/shot_crockery_01.wav`<br>[shot_crockery_02.wav](../audio/sfx/combat/projectiles/shot_crockery_02.wav) `res://audio/sfx/combat/projectiles/shot_crockery_02.wav` |
| `shot_tray` | Sliding trays and furniture becomes live, grouped by active component | Combat | 1 | No | Sound | [shot_tray.wav](../audio/sfx/combat/projectiles/shot_tray.wav) `res://audio/sfx/combat/projectiles/shot_tray.wav` |
| `shot_scan` | Scanning beams and grids becomes live, grouped by active component | Combat | 1 | No | Sound | [shot_scan.wav](../audio/sfx/combat/projectiles/shot_scan.wav) `res://audio/sfx/combat/projectiles/shot_scan.wav` |
| `shot_gear` | Loose parts or gearwork becomes live, grouped by active component | Combat | 2 | No | Sound | [shot_gear_01.wav](../audio/sfx/combat/projectiles/shot_gear_01.wav) `res://audio/sfx/combat/projectiles/shot_gear_01.wav`<br>[shot_gear_02.wav](../audio/sfx/combat/projectiles/shot_gear_02.wav) `res://audio/sfx/combat/projectiles/shot_gear_02.wav` |
| `shot_arc` | Voltage or lightning becomes live, grouped by active component | Combat | 2 | No | Sound | [shot_arc_01.wav](../audio/sfx/combat/projectiles/shot_arc_01.wav) `res://audio/sfx/combat/projectiles/shot_arc_01.wav`<br>[shot_arc_02.wav](../audio/sfx/combat/projectiles/shot_arc_02.wav) `res://audio/sfx/combat/projectiles/shot_arc_02.wav` |
| `shot_wave` | Pressure wave becomes live, grouped by active component | Combat | 2 | No | Sound | [shot_wave_01.wav](../audio/sfx/combat/projectiles/shot_wave_01.wav) `res://audio/sfx/combat/projectiles/shot_wave_01.wav`<br>[shot_wave_02.wav](../audio/sfx/combat/projectiles/shot_wave_02.wav) `res://audio/sfx/combat/projectiles/shot_wave_02.wav` |
| `shot_wash` | Water spray or ripples becomes live, grouped by active component | Combat | 1 | No | Sound | [shot_wash.wav](../audio/sfx/combat/projectiles/shot_wash.wav) `res://audio/sfx/combat/projectiles/shot_wash.wav` |
| `shot_vine` | Vines and blossoms becomes live, grouped by active component | Combat | 1 | No | Sound | [shot_vine.wav](../audio/sfx/combat/projectiles/shot_vine.wav) `res://audio/sfx/combat/projectiles/shot_vine.wav` |
| `shot_thread` | String or tether becomes live, grouped by active component | Combat | 2 | No | Sound | [shot_thread_01.wav](../audio/sfx/combat/projectiles/shot_thread_01.wav) `res://audio/sfx/combat/projectiles/shot_thread_01.wav`<br>[shot_thread_02.wav](../audio/sfx/combat/projectiles/shot_thread_02.wav) `res://audio/sfx/combat/projectiles/shot_thread_02.wav` |
| `shot_mirror` | Mirrors and echoes becomes live, grouped by active component | Combat | 2 | No | Sound | [shot_mirror_01.wav](../audio/sfx/combat/projectiles/shot_mirror_01.wav) `res://audio/sfx/combat/projectiles/shot_mirror_01.wav`<br>[shot_mirror_02.wav](../audio/sfx/combat/projectiles/shot_mirror_02.wav) `res://audio/sfx/combat/projectiles/shot_mirror_02.wav` |
| `shot_shade` | Illusion or shade becomes live, grouped by active component | Combat | 2 | No | Sound | [shot_shade_01.wav](../audio/sfx/combat/projectiles/shot_shade_01.wav) `res://audio/sfx/combat/projectiles/shot_shade_01.wav`<br>[shot_shade_02.wav](../audio/sfx/combat/projectiles/shot_shade_02.wav) `res://audio/sfx/combat/projectiles/shot_shade_02.wav` |
| `shot_light` | Stage lighting becomes live, grouped by active component | Combat | 1 | No | Sound | [shot_light.wav](../audio/sfx/combat/projectiles/shot_light.wav) `res://audio/sfx/combat/projectiles/shot_light.wav` |
| `shot_rush` | Physical charge becomes live, grouped by active component | Combat | 2 | No | Sound | [shot_rush_01.wav](../audio/sfx/combat/projectiles/shot_rush_01.wav) `res://audio/sfx/combat/projectiles/shot_rush_01.wav`<br>[shot_rush_02.wav](../audio/sfx/combat/projectiles/shot_rush_02.wav) `res://audio/sfx/combat/projectiles/shot_rush_02.wav` |
| `shot_rupture` | Stone fracture becomes live, grouped by active component | Combat | 2 | No | Sound | [shot_rupture_01.wav](../audio/sfx/combat/projectiles/shot_rupture_01.wav) `res://audio/sfx/combat/projectiles/shot_rupture_01.wav`<br>[shot_rupture_02.wav](../audio/sfx/combat/projectiles/shot_rupture_02.wav) `res://audio/sfx/combat/projectiles/shot_rupture_02.wav` |
| `shot_fire` | Molten hazard becomes live, grouped by active component | Combat | 1 | No | Sound | [shot_fire.wav](../audio/sfx/combat/projectiles/shot_fire.wav) `res://audio/sfx/combat/projectiles/shot_fire.wav` |
| `shot_portal` | Portal or gravity becomes live, grouped by active component | Combat | 2 | No | Sound | [shot_portal_01.wav](../audio/sfx/combat/projectiles/shot_portal_01.wav) `res://audio/sfx/combat/projectiles/shot_portal_01.wav`<br>[shot_portal_02.wav](../audio/sfx/combat/projectiles/shot_portal_02.wav) `res://audio/sfx/combat/projectiles/shot_portal_02.wav` |
| `shot_stars` | Falling stars becomes live, grouped by active component | Combat | 2 | No | Sound | [shot_stars_01.wav](../audio/sfx/combat/projectiles/shot_stars_01.wav) `res://audio/sfx/combat/projectiles/shot_stars_01.wav`<br>[shot_stars_02.wav](../audio/sfx/combat/projectiles/shot_stars_02.wav) `res://audio/sfx/combat/projectiles/shot_stars_02.wav` |
| `shot_puppet` | Puppet joints and ceramic becomes live, grouped by active component | Combat | 1 | No | Sound | [shot_puppet.wav](../audio/sfx/combat/projectiles/shot_puppet.wav) `res://audio/sfx/combat/projectiles/shot_puppet.wav` |
| `shot_page` | Paper or quill becomes live, grouped by active component | Combat | 1 | No | Sound | [shot_page.wav](../audio/sfx/combat/projectiles/shot_page.wav) `res://audio/sfx/combat/projectiles/shot_page.wav` |
| `shot_ink` | Ink slash becomes live, grouped by active component | Combat | 2 | No | Sound | [shot_ink_01.wav](../audio/sfx/combat/projectiles/shot_ink_01.wav) `res://audio/sfx/combat/projectiles/shot_ink_01.wav`<br>[shot_ink_02.wav](../audio/sfx/combat/projectiles/shot_ink_02.wav) `res://audio/sfx/combat/projectiles/shot_ink_02.wav` |
| `shot_void` | Void or erasure becomes live, grouped by active component | Combat | 1 | No | Sound | [shot_void.wav](../audio/sfx/combat/projectiles/shot_void.wav) `res://audio/sfx/combat/projectiles/shot_void.wav` |
| `shot_bolt` | Fast volley becomes live, grouped by active component | Combat | 2 | No | Sound | [shot_bolt_01.wav](../audio/sfx/combat/projectiles/shot_bolt_01.wav) `res://audio/sfx/combat/projectiles/shot_bolt_01.wav`<br>[shot_bolt_02.wav](../audio/sfx/combat/projectiles/shot_bolt_02.wav) `res://audio/sfx/combat/projectiles/shot_bolt_02.wav` |
| `shot_wing` | Wing sweep becomes live, grouped by active component | Combat | 2 | No | Sound | [shot_wing_01.wav](../audio/sfx/combat/projectiles/shot_wing_01.wav) `res://audio/sfx/combat/projectiles/shot_wing_01.wav`<br>[shot_wing_02.wav](../audio/sfx/combat/projectiles/shot_wing_02.wav) `res://audio/sfx/combat/projectiles/shot_wing_02.wav` |

## Signatures

53 events · 53 files

| Event | Purpose and trigger | Bus | Takes | Loop | Source | Files |
| --- | --- | --- | ---: | --- | --- | --- |
| `boss_dummy` | Dummy introduction or major transition | Combat | 1 | No | Sound | [boss_dummy.wav](../audio/sfx/bosses/dummy/boss_dummy.wav) `res://audio/sfx/bosses/dummy/boss_dummy.wav` |
| `wound_dummy` | Dummy receives a confirmed hit | Combat | 1 | No | Sound | [wound_dummy.wav](../audio/sfx/bosses/dummy/wound_dummy.wav) `res://audio/sfx/bosses/dummy/wound_dummy.wav` |
| `warn_dummy` | Dummy attack warning | Combat | 1 | No | Sound | [warn_dummy.wav](../audio/sfx/bosses/dummy/warn_dummy.wav) `res://audio/sfx/bosses/dummy/warn_dummy.wav` |
| `boss_leynard` | Leynard introduction or major transition | Combat | 1 | No | Sound | [boss_leynard.wav](../audio/sfx/bosses/leynard/boss_leynard.wav) `res://audio/sfx/bosses/leynard/boss_leynard.wav` |
| `wound_leynard` | Leynard receives a confirmed hit | Combat | 1 | No | Sound | [wound_leynard.wav](../audio/sfx/bosses/leynard/wound_leynard.wav) `res://audio/sfx/bosses/leynard/wound_leynard.wav` |
| `warn_leynard` | Leynard attack warning | Combat | 1 | No | Sound | [warn_leynard.wav](../audio/sfx/bosses/leynard/warn_leynard.wav) `res://audio/sfx/bosses/leynard/warn_leynard.wav` |
| `boss_wilson` | Wilson introduction or major transition | Combat | 1 | No | Sound | [boss_wilson.wav](../audio/sfx/bosses/wilson/boss_wilson.wav) `res://audio/sfx/bosses/wilson/boss_wilson.wav` |
| `wound_wilson` | Wilson receives a confirmed hit | Combat | 1 | No | Sound | [wound_wilson.wav](../audio/sfx/bosses/wilson/wound_wilson.wav) `res://audio/sfx/bosses/wilson/wound_wilson.wav` |
| `warn_wilson` | Wilson attack warning | Combat | 1 | No | Sound | [warn_wilson.wav](../audio/sfx/bosses/wilson/warn_wilson.wav) `res://audio/sfx/bosses/wilson/warn_wilson.wav` |
| `boss_rjay` | Rjay introduction or major transition | Combat | 1 | No | Sound | [boss_rjay.wav](../audio/sfx/bosses/rjay/boss_rjay.wav) `res://audio/sfx/bosses/rjay/boss_rjay.wav` |
| `wound_rjay` | Rjay receives a confirmed hit | Combat | 1 | No | Sound | [wound_rjay.wav](../audio/sfx/bosses/rjay/wound_rjay.wav) `res://audio/sfx/bosses/rjay/wound_rjay.wav` |
| `warn_rjay` | Rjay attack warning | Combat | 1 | No | Sound | [warn_rjay.wav](../audio/sfx/bosses/rjay/warn_rjay.wav) `res://audio/sfx/bosses/rjay/warn_rjay.wav` |
| `boss_janella` | Janella introduction or major transition | Combat | 1 | No | Sound | [boss_janella.wav](../audio/sfx/bosses/janella/boss_janella.wav) `res://audio/sfx/bosses/janella/boss_janella.wav` |
| `wound_janella` | Janella receives a confirmed hit | Combat | 1 | No | Sound | [wound_janella.wav](../audio/sfx/bosses/janella/wound_janella.wav) `res://audio/sfx/bosses/janella/wound_janella.wav` |
| `warn_janella` | Janella attack warning | Combat | 1 | No | Sound | [warn_janella.wav](../audio/sfx/bosses/janella/warn_janella.wav) `res://audio/sfx/bosses/janella/warn_janella.wav` |
| `boss_jhanell` | Jhanell introduction or major transition | Combat | 1 | No | Sound | [boss_jhanell.wav](../audio/sfx/bosses/jhanell/boss_jhanell.wav) `res://audio/sfx/bosses/jhanell/boss_jhanell.wav` |
| `wound_jhanell` | Jhanell receives a confirmed hit | Combat | 1 | No | Sound | [wound_jhanell.wav](../audio/sfx/bosses/jhanell/wound_jhanell.wav) `res://audio/sfx/bosses/jhanell/wound_jhanell.wav` |
| `warn_jhanell` | Jhanell attack warning | Combat | 1 | No | Sound | [warn_jhanell.wav](../audio/sfx/bosses/jhanell/warn_jhanell.wav) `res://audio/sfx/bosses/jhanell/warn_jhanell.wav` |
| `boss_james` | James introduction or major transition | Combat | 1 | No | Sound | [boss_james.wav](../audio/sfx/bosses/james/boss_james.wav) `res://audio/sfx/bosses/james/boss_james.wav` |
| `wound_james` | James receives a confirmed hit | Combat | 1 | No | Sound | [wound_james.wav](../audio/sfx/bosses/james/wound_james.wav) `res://audio/sfx/bosses/james/wound_james.wav` |
| `warn_james` | James attack warning | Combat | 1 | No | Sound | [warn_james.wav](../audio/sfx/bosses/james/warn_james.wav) `res://audio/sfx/bosses/james/warn_james.wav` |
| `boss_stanly` | Stanly introduction or major transition | Combat | 1 | No | Sound | [boss_stanly.wav](../audio/sfx/bosses/stanly/boss_stanly.wav) `res://audio/sfx/bosses/stanly/boss_stanly.wav` |
| `wound_stanly` | Stanly receives a confirmed hit | Combat | 1 | No | Sound | [wound_stanly.wav](../audio/sfx/bosses/stanly/wound_stanly.wav) `res://audio/sfx/bosses/stanly/wound_stanly.wav` |
| `warn_stanly` | Stanly attack warning | Combat | 1 | No | Sound | [warn_stanly.wav](../audio/sfx/bosses/stanly/warn_stanly.wav) `res://audio/sfx/bosses/stanly/warn_stanly.wav` |
| `boss_renz` | Renz introduction or major transition | Combat | 1 | No | Sound | [boss_renz.wav](../audio/sfx/bosses/renz/boss_renz.wav) `res://audio/sfx/bosses/renz/boss_renz.wav` |
| `wound_renz` | Renz receives a confirmed hit | Combat | 1 | No | Sound | [wound_renz.wav](../audio/sfx/bosses/renz/wound_renz.wav) `res://audio/sfx/bosses/renz/wound_renz.wav` |
| `warn_renz` | Renz attack warning | Combat | 1 | No | Sound | [warn_renz.wav](../audio/sfx/bosses/renz/warn_renz.wav) `res://audio/sfx/bosses/renz/warn_renz.wav` |
| `boss_lance` | Lance introduction or major transition | Combat | 1 | No | Sound | [boss_lance.wav](../audio/sfx/bosses/lance/boss_lance.wav) `res://audio/sfx/bosses/lance/boss_lance.wav` |
| `wound_lance` | Lance receives a confirmed hit | Combat | 1 | No | Sound | [wound_lance.wav](../audio/sfx/bosses/lance/wound_lance.wav) `res://audio/sfx/bosses/lance/wound_lance.wav` |
| `warn_lance` | Lance attack warning | Combat | 1 | No | Sound | [warn_lance.wav](../audio/sfx/bosses/lance/warn_lance.wav) `res://audio/sfx/bosses/lance/warn_lance.wav` |
| `boss_yael` | Yael introduction or major transition | Combat | 1 | No | Sound | [boss_yael.wav](../audio/sfx/bosses/yael/boss_yael.wav) `res://audio/sfx/bosses/yael/boss_yael.wav` |
| `wound_yael` | Yael receives a confirmed hit | Combat | 1 | No | Sound | [wound_yael.wav](../audio/sfx/bosses/yael/wound_yael.wav) `res://audio/sfx/bosses/yael/wound_yael.wav` |
| `warn_yael` | Yael attack warning | Combat | 1 | No | Sound | [warn_yael.wav](../audio/sfx/bosses/yael/warn_yael.wav) `res://audio/sfx/bosses/yael/warn_yael.wav` |
| `boss_yhuan` | Yhuan introduction or major transition | Combat | 1 | No | Sound | [boss_yhuan.wav](../audio/sfx/bosses/yhuan/boss_yhuan.wav) `res://audio/sfx/bosses/yhuan/boss_yhuan.wav` |
| `wound_yhuan` | Yhuan receives a confirmed hit | Combat | 1 | No | Sound | [wound_yhuan.wav](../audio/sfx/bosses/yhuan/wound_yhuan.wav) `res://audio/sfx/bosses/yhuan/wound_yhuan.wav` |
| `warn_yhuan` | Yhuan attack warning | Combat | 1 | No | Sound | [warn_yhuan.wav](../audio/sfx/bosses/yhuan/warn_yhuan.wav) `res://audio/sfx/bosses/yhuan/warn_yhuan.wav` |
| `boss_jherome` | Jherome introduction or major transition | Combat | 1 | No | Sound | [boss_jherome.wav](../audio/sfx/bosses/jherome/boss_jherome.wav) `res://audio/sfx/bosses/jherome/boss_jherome.wav` |
| `wound_jherome` | Jherome receives a confirmed hit | Combat | 1 | No | Sound | [wound_jherome.wav](../audio/sfx/bosses/jherome/wound_jherome.wav) `res://audio/sfx/bosses/jherome/wound_jherome.wav` |
| `warn_jherome` | Jherome attack warning | Combat | 1 | No | Sound | [warn_jherome.wav](../audio/sfx/bosses/jherome/warn_jherome.wav) `res://audio/sfx/bosses/jherome/warn_jherome.wav` |
| `boss_nim` | Nim introduction or major transition | Combat | 1 | No | Sound | [boss_nim.wav](../audio/sfx/bosses/nim/boss_nim.wav) `res://audio/sfx/bosses/nim/boss_nim.wav` |
| `wound_nim` | Nim receives a confirmed hit | Combat | 1 | No | Sound | [wound_nim.wav](../audio/sfx/bosses/nim/wound_nim.wav) `res://audio/sfx/bosses/nim/wound_nim.wav` |
| `warn_nim` | Nim attack warning | Combat | 1 | No | Sound | [warn_nim.wav](../audio/sfx/bosses/nim/warn_nim.wav) `res://audio/sfx/bosses/nim/warn_nim.wav` |
| `boss_vital_pacifist` | Vital Pacifist introduction or major transition | Combat | 1 | No | Sound | [boss_vital_pacifist.wav](../audio/sfx/bosses/vital_pacifist/boss_vital_pacifist.wav) `res://audio/sfx/bosses/vital_pacifist/boss_vital_pacifist.wav` |
| `wound_vital_pacifist` | Vital Pacifist receives a confirmed hit | Combat | 1 | No | Sound | [wound_vital_pacifist.wav](../audio/sfx/bosses/vital_pacifist/wound_vital_pacifist.wav) `res://audio/sfx/bosses/vital_pacifist/wound_vital_pacifist.wav` |
| `warn_vital_pacifist` | Vital Pacifist attack warning | Combat | 1 | No | Sound | [warn_vital_pacifist.wav](../audio/sfx/bosses/vital_pacifist/warn_vital_pacifist.wav) `res://audio/sfx/bosses/vital_pacifist/warn_vital_pacifist.wav` |
| `boss_vital_neutral` | Vital Neutral introduction or major transition | Combat | 1 | No | Sound | [boss_vital_neutral.wav](../audio/sfx/bosses/vital_neutral/boss_vital_neutral.wav) `res://audio/sfx/bosses/vital_neutral/boss_vital_neutral.wav` |
| `wound_vital_neutral` | Vital Neutral receives a confirmed hit | Combat | 1 | No | Sound | [wound_vital_neutral.wav](../audio/sfx/bosses/vital_neutral/wound_vital_neutral.wav) `res://audio/sfx/bosses/vital_neutral/wound_vital_neutral.wav` |
| `warn_vital_neutral` | Vital Neutral attack warning | Combat | 1 | No | Sound | [warn_vital_neutral.wav](../audio/sfx/bosses/vital_neutral/warn_vital_neutral.wav) `res://audio/sfx/bosses/vital_neutral/warn_vital_neutral.wav` |
| `boss_vital_genocide` | Vital Genocide introduction or major transition | Combat | 1 | No | Sound | [boss_vital_genocide.wav](../audio/sfx/bosses/vital_genocide/boss_vital_genocide.wav) `res://audio/sfx/bosses/vital_genocide/boss_vital_genocide.wav` |
| `wound_vital_genocide` | Vital Genocide receives a confirmed hit | Combat | 1 | No | Sound | [wound_vital_genocide.wav](../audio/sfx/bosses/vital_genocide/wound_vital_genocide.wav) `res://audio/sfx/bosses/vital_genocide/wound_vital_genocide.wav` |
| `warn_vital_genocide` | Vital Genocide attack warning | Combat | 1 | No | Sound | [warn_vital_genocide.wav](../audio/sfx/bosses/vital_genocide/warn_vital_genocide.wav) `res://audio/sfx/bosses/vital_genocide/warn_vital_genocide.wav` |
| `boss_emman` | Emman introduction or major transition | Combat | 1 | No | Sound | [boss_emman.wav](../audio/sfx/bosses/emman/boss_emman.wav) `res://audio/sfx/bosses/emman/boss_emman.wav` |
| `wound_emman` | Emman receives a confirmed hit | Combat | 1 | No | Sound | [wound_emman.wav](../audio/sfx/bosses/emman/wound_emman.wav) `res://audio/sfx/bosses/emman/wound_emman.wav` |

## Emman (existing)

8 events · 8 files

| Event | Purpose and trigger | Bus | Takes | Loop | Source | Files |
| --- | --- | --- | ---: | --- | --- | --- |
| `emman_bass_drop` | DJ timeline bass drop | Combat | 1 | No | Project | [emman_bass_drop.wav](../audio/sfx/battle/emman/emman_bass_drop.wav) `res://audio/sfx/battle/emman/emman_bass_drop.wav` |
| `emman_eight_track_grid` | DJ timeline eight track grid | Combat | 1 | No | Project | [emman_eight_track_grid.wav](../audio/sfx/battle/emman/emman_eight_track_grid.wav) `res://audio/sfx/battle/emman/emman_eight_track_grid.wav` |
| `emman_finale_finish` | DJ timeline finale finish | Combat | 1 | No | Project | [emman_finale_finish.wav](../audio/sfx/battle/emman/emman_finale_finish.wav) `res://audio/sfx/battle/emman/emman_finale_finish.wav` |
| `emman_finale_start` | DJ timeline finale start | Combat | 1 | No | Project | [emman_finale_start.wav](../audio/sfx/battle/emman/emman_finale_start.wav) `res://audio/sfx/battle/emman/emman_finale_start.wav` |
| `emman_spotlight` | DJ timeline spotlight | Combat | 1 | No | Project | [emman_spotlight.wav](../audio/sfx/battle/emman/emman_spotlight.wav) `res://audio/sfx/battle/emman/emman_spotlight.wav` |
| `emman_tentacle_mix` | DJ timeline tentacle mix | Combat | 1 | No | Project | [emman_tentacle_mix.wav](../audio/sfx/battle/emman/emman_tentacle_mix.wav) `res://audio/sfx/battle/emman/emman_tentacle_mix.wav` |
| `emman_warning` | DJ timeline warning | Combat | 1 | No | Project | [emman_warning.wav](../audio/sfx/battle/emman/emman_warning.wav) `res://audio/sfx/battle/emman/emman_warning.wav` |
| `emman_waveform` | DJ timeline waveform | Combat | 1 | No | Project | [emman_waveform.wav](../audio/sfx/battle/emman/emman_waveform.wav) `res://audio/sfx/battle/emman/emman_waveform.wav` |

## Pattern lookup

This maps the 108 authored keys to base events. An active material can cover many visible projectiles. In a combined attack the current component, the shared warning and the cooldown determine what plays. The quiet endings and opening use transition sounds.

| Pattern | Cue |
| --- | --- |
| `falling` | `shot_bolt` |
| `horizontal` | `shot_bolt` |
| `expanding` | `shot_wave` |
| `plate_drop` | `shot_crockery` |
| `rolling_servings` | `shot_tray` |
| `table_rush` | `shot_tray` |
| `scanline` | `shot_scan` |
| `calibration_grid` | `shot_scan` |
| `loose_components` | `shot_gear` |
| `diagnostic_sweep` | `shot_scan` |
| `resonance_rings` | `shot_wave` |
| `relay_rail` | `shot_bolt` |
| `phase_break` | `shot_arc` |
| `orbital_interference` | `shot_stars` |
| `echo_cross` | `shot_arc` |
| `bass_drop` | `emman_bass_drop` |
| `waveform` | `emman_waveform` |
| `spotlight` | `emman_spotlight` |
| `tentacle_mix` | `emman_tentacle_mix` |
| `eight_track_grid` | `emman_eight_track_grid` |
| `gentle_current` | `shot_wash` |
| `ripple_path` | `shot_wash` |
| `drift_orbs` | `shot_wash` |
| `undertow` | `shot_wash` |
| `still_point` | `shot_wave` |
| `mothers_thread` | `shot_vine` |
| `shared_burden` | `shot_thread` |
| `separate_paths` | `shot_thread` |
| `memory_bloom` | `shot_vine` |
| `gather_release` | `shot_thread` |
| `fox_pack` | `shot_shade` |
| `false_memory` | `shot_mirror` |
| `vanishing_act` | `shot_shade` |
| `memory_maze` | `shot_mirror` |
| `copycat` | `shot_bolt` |
| `feather_fan` | `shot_wing` |
| `spotlight_sweep` | `shot_light` |
| `charm_parade` | `shot_wing` |
| `center_stage` | `shot_light` |
| `eyes_on_me` | `shot_light` |
| `iron_rush` | `shot_rush` |
| `groundbreaker` | `shot_wave` |
| `relentless_combo` | `shot_rush` |
| `horn_lock` | `shot_rush` |
| `breaking_line` | `shot_rush` |
| `fracture_thrust` | `shot_bolt` |
| `shatter_drive` | `shot_rupture` |
| `cracked_guard` | `shot_gear` |
| `winged_lunge` | `shot_wing` |
| `rupture_spiral` | `shot_rupture` |
| `molten_fracture` | `shot_fire` |
| `stone_impale` | `shot_rupture` |
| `lazy_orbit` | `shot_stars` |
| `gravity_nap` | `shot_portal` |
| `cant_be_bothered` | `shot_portal` |
| `snooze_button` | `shot_portal` |
| `dream_drizzle` | `shot_stars` |
| `accidental_apocalypse` | `shot_rupture` |
| `puppets_lament` | `shot_thread` |
| `porcelain_tears` | `shot_puppet` |
| `desperate_grasp` | `shot_puppet` |
| `forgotten_audience` | `shot_shade` |
| `empty_stage` | `shot_light` |
| `broken_music_box` | `shot_gear` |
| `inkstroke_barrage` | `shot_ink` |
| `unfinished_manuscript` | `shot_page` |
| `corrupted_paragraph` | `shot_page` |
| `authors_decree` | `shot_page` |
| `redacted_reality` | `shot_void` |
| `echoes_of_the_written` | `shot_shade` |
| `creator_racetrack` | `shot_ink` |
| `creator_trials` | `shot_page` |
| `the_final_sentence` | `shot_ink` |
| `nim_soulbound_threads` | `shot_thread` |
| `nim_moonveil_waltz` | `shot_bolt` |
| `nim_four_separate_lives` | `shot_portal` |
| `nim_echoes_of_vital` | `shot_mirror` |
| `nim_the_convergence` | `shot_wave` |
| `nim_shattered_reflection` | `shot_mirror` |
| `nim_void_opening` | `soul_arrive` |
| `nim_intervention` | `shot_wing` |
| `vital_return_protocol` | `shot_wave` |
| `vital_original_shape` | `shot_scan` |
| `vital_memory_tide` | `shot_wash` |
| `vital_four_names` | `shot_wing` |
| `vital_heart_of_veyra` | `shot_thread` |
| `vital_recombination` | `shot_arc` |
| `vital_five_connection` | `shot_thread` |
| `vital_five_end` | `battle_peace` |
| `vital_one_before_four` | `shot_shade` |
| `vital_claim_of_will` | `shot_rush` |
| `vital_claim_of_heart` | `shot_wash` |
| `vital_claim_of_mind` | `shot_mirror` |
| `vital_claim_of_spark` | `shot_bolt` |
| `vital_remember_me` | `shot_stars` |
| `vital_original_claim` | `shot_arc` |
| `vital_lost_climax` | `shot_rupture` |
| `vital_keep_away` | `shot_rush` |
| `vital_cut_the_thread` | `shot_thread` |
| `vital_not_my_memory` | `shot_mirror` |
| `vital_empty_names` | `shot_void` |
| `vital_dead_world` | `shot_void` |
| `vital_refusal` | `shot_fire` |
| `vital_final_disconnection` | `shot_wave` |
| `vital_no_connection` | `soul_vanish` |
| `vital_dead_pulse` | `shot_arc` |
| `vital_final_refusal` | `shot_void` |
| `boss_final_sequence` | `final_warning → final_charge → final_release → final_fade (DJ release and tail on Emman)` |
