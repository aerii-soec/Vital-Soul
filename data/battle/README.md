# Battle foundation (Step 10)

Use MainMenu/Host Game with one to four players, then interact with **Dummy at (100, 150)** in Test Room. Any nearby player's validated interaction can start the shared encounter. For a quick offline demo:

```text
godot --path . -- --battle-test --touch-controls
```

The second option enables the desktop mouse/touch joystick for dodge practice. Settings' Show touch controls option also applies. Use arrow keys/gamepad focus or tap command buttons. Interact/Action confirms a focused command; WASD/arrows, D-pad/left stick or the battle joystick move your soul during DODGE. The host chooses Continue at the result screen. Menu is available to leave the session cleanly.

## Scene and code boundaries

`scenes/battle/battle.tscn` is a persistent CanvasLayer under World. It contains Controller and a full viewport Screen with safe-area padding. The layout contains:

- EnemyPresentation: original placeholder box drawing.
- BattleArena: fits the logical arena to available viewport space.
- BattleArena/Players/Souls: one visual soul proxy per combat participant, rendered as colored squares.
- BattleUI: phase/enemy HP, compact party HP summary, command buttons and result controls.

`BattleModel` and `BattleParticipant` are typed RefCounted models containing rules and minimal battle values. They do not read input, draw, access scenes or send RPCs. `BattleController` owns timing, peer identity validation, transitions and network transport. The view/UI/arena/soul scripts consume snapshots; soul presentation interpolates between authoritative positions and never simulates damage or outcomes. Dummy metadata is a small `BattleEnemyDefinition` Resource at `data/enemies/dummy.tres`.

## Flow and prototype commands

START → COMMAND_SELECTION → RESOLVE_PLAYER_ACTIONS → ENEMY_ATTACK → DODGE → EVALUATE_RESULTS → next command turn or END.

Each living participant locks one command per turn. Resolution follows roster slot order after all living players have selected. Missing choices become DEFEND after the editable 20-second deadline, so a silent client cannot hold the turn indefinitely. Defeating Dummy during action resolution skips its attack/dodge and proceeds to evaluation.

- **FIGHT:** deals one point of damage to Dummy.
- **ACT:** studies Dummy and records an original practice response. `action_resolved` provides a host hook for future contextual ACT behavior.
- **ITEM:** consumes the participant's single practice bandage and restores up to one HP, capped at three. It can be tested at full HP (zero HP gain, item still consumed). Empty stock cannot be selected.
- **DEFEND:** protects against the one-point hit hook during that turn's dodge phase. It resets before the next command turn.

Dummy starts with six HP; participants start each encounter with three HP and one practice bandage. There are no levels, equipment stats, derived damage formulas, XP, currency, persistent battle damage or full inventory menus. Battle values are temporary, and no story rewards are written automatically.

ENEMY_ATTACK announces the placeholder phase, followed by a 2.5-second empty dodge practice window. **There are no bullets or attack patterns yet.** The host-only `apply_hit(peer_id)` hook validates the phase/alive status and applies one-point damage with a 0.4-second hit cooldown; DEFEND prevents that damage. Future authoritative hazards can use the hook. Victory and party defeat are evaluated by the host; downed members cannot move or choose actions. Current dodge movement uses normalized/analog input in a bounded 288×112 logical arena.

## Multiplayer authority

The host creates the battle roster from loaded world actors, capturing real ENet peer IDs, stable campaign player IDs, names and slots. Clients send only command IDs or dodge intent with the current battle ID/turn. The host derives identity from the RPC sender and validates membership, living state, phase, encounter/turn, legal command, item stock and whether a choice is already locked. Commands cannot modify another participant, repeat fight damage or arrive late into a different turn. Clients cannot start arbitrary encounters, apply damage, evaluate results or close the shared result screen.

Important phase/HP/action/outcome snapshots use reliable RPCs only on changes and when a peer loads. Soul positions alone use MultiplayerSynchronizer at 20 Hz during DODGE. A separate SoulState transport node is its visibility root, so disabling position traffic never hides Controller command/state RPCs. Client dodge intent uses a capped 20 Hz unreliable ordered stream and a 300 ms host timeout. Position frames carry battle/turn IDs so old data cannot render a new encounter.

Participants are fixed at encounter start (one to four). Disconnected participants are removed, including pending turn requirements. A peer joining/rejoining mid-encounter receives the current state and spectates until the next encounter; it cannot insert a command. World avatars and the multiplayer session stay alive, with host-enforced overworld movement/interaction locks. Room transitions and dialogue cannot overlap the active encounter. Existing StoryManager state, actor identities and world player nodes are preserved. Closing the battle restores world controls after held-input/cooldown guards. Menu/session teardown destroys the battle with its World.

`state_changed`, `positions_changed`, `action_resolved(peer_id, command)` and `battle_finished(battle_id, outcome)` are the controller's extension signals. Important completion/action events run on the host. Successful result strings are `victory` and `defeat`; an empty roster may end as `cancelled`. Leaving the session follows session teardown rather than awarding a result/reward. Gameplay hooks that modify the world must check authority.

## Mobile and verification

Command buttons are at least 44 logical pixels high, text is wrapped/truncated appropriately, and containers respect viewport/safe-area dimensions. The battle's movement joystick is separate from the hidden overworld joystick, so touch release cannot clear keyboard directions. A held opening Interact cannot select a command; held navigation directions cannot spill into dodge movement. The hidden battle UI releases focus and stops handling world input after closing.

```text
godot --headless --path . --script res://tests/battle_test.gd
powershell.exe -NoProfile -ExecutionPolicy Bypass -File .\tests\run_battle_tests.ps1
```

Focused tests cover one-to-four participants, all phases/commands, normalized/clamped movement, hit protection, item stock, UI dimensions with long names, host validation, timeout defence, victory/defeat, callbacks and player/campaign preservation. Four real ENet instances verify shared turns, independent keyboard/touch souls, authoritative damage, stale/duplicate requests, disconnect/spectator rejoin, repeated encounters and clean session teardown. The focused test also passes with the real Compatibility renderer. Existing story/dialogue/touch/movement/interaction, room-transition and multiplayer regression checks pass. Physical Android/iOS testing remains outstanding.
