# Pre-Chapter Stability Check ? Step 20

Date: 2026-10-11. Engine: Godot 4.7.2 stable.

Result: static checkpoint complete after conservative fixes. No known parser failures or missing literal resource references remain in the inspected repository. This is not runtime, multiplayer, device or release certification. No Chapter 1 content was added.

## What was inspected

| Area | Static findings |
| --- | --- |
| Project/autoloads | Startup is scenes/main.tscn. Six managers are registered in order NetworkManager, StoryManager, DialogueManager, ChoiceManager, SaveManager, AudioManager. Choice/Save UID registrations match their script UID files. No duplicate managers or missing autoload scripts found. Ready-time connections reference earlier managers; later managers are accessed through runtime operations. Order preserved. |
| Startup/menu/lobby | Main composes menu, lobby and Arrival world through existing NetworkManager signals. Settings, room-code controls, direct IP fallback, ready/start/back signals and cleanup destinations retain valid scene paths. |
| Retro UI | Shared theme, native StyleBoxes, button/slider/layout helpers, HUD, dialogue, choice overlay, local menu, feedback and toast resources load. The existing spelling scenes/ui/chocie_overlay.tscn is intentional in current references and was not renamed. |
| Battle footer | ActMenu is now BattleUI/Controls/ActMenu; controller references that path. It shares a row with MENU. Current four ACT buttons plus Back use expanding fixed-height controls with clipped labels, not another footer row. Phase and roster each cap visible lines; logs cap two. Visual fit still requires manual review. |
| Characters/art | Will/Heart/Mind/Spark each have separate SpriteFrames containing all eight expected idle/walk animation names. Slot catalog, LobbyPlayer wire data and authoritative spawn payload carry character_id. Unknown IDs fall back to Will; invalid or empty player frames fall back to the existing placeholder. World and enemy visual hooks allow absent art. Existing custom textures/resources were preserved. |
| Audio | Audio library, room/battle optional streams and UI/dialogue/battle hooks inspected. Master/Music/SFX buses exist in default_bus_layout.tres. AudioManager returns for null event streams and only plays assigned tracks. Unassigned slots remain valid. No sound assets changed. |
| Saves/profiles | Version 1 campaign/profile format, temporary writes, recovery backups, host restrictions, autosave debounce, local settings defaults/clamps and profile associations inspected. Campaign data excludes local presentation settings. Room destination is checked before story restoration. Host history remaps to the new host ID; profile associations retain client history. Corrections below address concrete unsafe inputs/recovery cases. |
| Story/dialogue | Central global/per-player dictionaries and stable campaign IDs remain in use. Shared writes are host-gated. Snapshot restoration ignores obsolete keys and supplies defaults. Dialogue JSON parses; start/node/branch/choice links reference existing IDs. Shared driver/revision checks, private state separation and named completion signals remain intact. |
| Choices | Individual, majority and unanimous modes remain unchanged. Host validates sender eligibility, round and option; disconnect removes voters or cancels a departed private target. ChoiceOverlay and signal targets remain valid. |
| World/interactions/transitions | Existing room registrations, entry names, persistent Players container, spawners, room-state capture/restore and fade barriers inspected. Transactions validate reach, revisions and room epochs on host. Transition install tickets, barriers and disconnect timeout paths retained. |
| Multiplayer/spawning | Host body authority is peer 1; only NetworkInput belongs to the player's peer. Sender IDs and finite/clamped vectors gate input; host simulates movement. Slot/peer checks prevent duplicate and excess spawns. Disconnect removes roster/input/slot records and queues player despawn. One transition-time null roster assumption was fixed. |
| Internet foundation | config/internet_multiplayer.cfg exists; empty relay_url returns a friendly unconfigured status and leaves local/IP play available. Client transport remains star-shaped, host-authoritative. Relay is session membership and opaque packet routing, not gameplay simulation. Protocol/game version match the example server. Android export preset retains permissions/internet=true. No connection or deployment was attempted. |
| Battles/ACT/hazards | Controller owns timing, damage, commands and outcomes; clients submit versioned intent only. Deterministic pattern seed derives from battle/turn, Timeline uses a seeded RNG, and native Soul frames carry positions/time. No per-projectile networking found. Soul identifiers remain peer-derived with separate campaign player IDs. Current Dummy ACT IDs compliment/joke/inspect/ignore (displayed as Spare) and compliment_joke combination are consistent; empty/missing state requirements reject availability safely. No combat balance or patterns changed. |
| Arrival | ArrivalWake, ArrivalHall and ArrivalSanctum are registered and their north/south/default entry structures and return links exist. NPC/dialogue, echo/party choice data, Dummy definition, prophecy completion flags and end overlay references remain valid. End-of-slice stays an overlay/input lock, not a jump to nonexistent Chapter 1 content. |
| Input/mobile/lifecycle | Local adapter checks typing, dialogue, choices, local menu, battle, transitions and Arrival gates. Host also checks shared gameplay locks. Touch reset on hide/focus loss and release gates remain present. Safe-area resize/timer connections and existing local pause ownership inspected; online menu does not pause SceneTree. Main disables the duplicate touch Pause button. |
| Debug/tests/placeholders | Normal startup opens menu, not a test suite. Test SceneTree scripts are not registered as autoloads/main scenes. CLI test-room/battle hooks require explicit arguments. Performance overlay/settings controls are debug-gated; touch preview requires an explicit setting/flag. Direct IP remains intentionally accessible as fallback. Test content and necessary placeholder art were retained. |

## FIXED

1. tests/battle_test.gd had four definite parser errors: resolve_actions now requires an enemy definition. Calls now pass the existing enemy. The test was only parsed, never executed; its runtime assertions are not certified.
2. Save writer deleted the recovery backup even when the primary was missing, or replaced it with malformed JSON from the primary. It now preserves the backup in those cases and checks replacement cleanup errors.
3. Campaign host-history remapping invoked duplicate on an unchecked loaded value. It now requires a Dictionary. Loaded NPC entries must also be dictionaries, progression resets to defaults instead of retaining a previous campaign's values, and progression/version fields reject invalid numeric types.
4. Profile restoration copied unchecked identity/name/character/collection types over defaults. It now keeps matching types, repairs invalid profile IDs, cleans names and normalizes unknown character IDs. Existing setting defaults, clamps and debounce remain unchanged.
5. Story snapshot restoration normalized fractional floats before validating them, allowing a fractional saved value to become an accepted integer. Raw values now pass the existing scalar/integer validation first.
6. discover_secret lacked the host guard used by other shared save metadata writes. It now uses the existing authority restriction.
7. replace_room dereferenced a missing roster record when a disconnected Player awaited deferred deletion. It now skips departed peers.
8. World restore accepted wrong-shaped room state and Room.restore_state assumed every object entry was a dictionary. Destination/state shapes are now checked; malformed object fields cannot reach unchecked dictionary/numeric operations.

### Files created

- docs/PRE_CHAPTER_STABILITY_CHECK.md

### Files modified in this checkpoint

- autoload/save_manager.gd
- autoload/story_manager.gd
- scripts/network/network_world.gd
- scripts/world/room.gd
- tests/battle_test.gd

Earlier UI edits and pre-existing worktree changes were preserved. Godot inspection also refreshed generated .godot editor/import caches; these are not gameplay source fixes.

### Static validation evidence

- Godot editor-context resource load and script reload: 88 GDScript files, 61 scene/resource files, zero final failures. Scripts include existing tests, which were loaded/parsed without instantiation or execution.
- Backend relay_server.gd: separate --check-only parser invocation, exit 0; no listener started.
- Literal res:// existence scan: 262 references, no missing files. Dynamic playable-art paths additionally checked through all four existing resources.
- Scene composition/literal node-reference scan: 454 references reviewed. The only standalone unresolved reference was battle_layout's ../../../../Controller dependency on its parent battle scene; it resolves in battle.tscn composition. Variable-relative/dynamically created controls were inspected in their scripts rather than claimed covered by the literal scan.
- All current dialogue JSON decoded; dialogue graph IDs/links examined, including Arrival's dynamically selected files.
- git diff --check reports earlier UI files' extra EOF blank lines and line-ending warnings; targeted checkpoint source diffs have no whitespace errors. No repository-wide formatting performed.
- Environment limitations: Windows certificate-store read failure, sandbox denial saving global editor settings/backend logs, and editor shutdown RID/ObjectDB warnings occurred. These are recorded separately from successful parser/resource checks; runtime resource lifetime is not certified by editor inspection.

## MANUAL VERIFICATION NEEDED

No items below are marked PASS:

- Real Android notches/safe areas, touch comfort, software keyboard, Android Back, background/resume, audio focus and haptics.
- Device performance and sustained memory/resource lifetime.
- 2/3/4-player play, latency/loss, late joining, disconnect during transitions/dialogue/choices/battle, and repeated session/menu cleanup.
- Four-player DODGE, peaceful outcomes and ACT combinations; existing automated tests were not executed and old runtime expectations may need review when testing is authorized.
- Internet relay over a real public network; current public relay URL is intentionally empty.
- Save/load across host sessions and client profile associations; interrupted writes, backup recovery, older/malformed documents and room restoration under real teardown conditions. Recovery currently selects backups when primary JSON is missing/malformed, not automatically for every semantically unsupported primary document.
- Retro UI visual review across aspect ratios, particularly four long roster names, current ACT row/MENU, logs, gamepad focus and very large custom enemy art.
- Custom sprite animation appearance and actual music/SFX balance once assets are assigned.

Deliberately not performed: automated tests, gameplay sessions, multiplayer process suites, Android builds, exports, benchmarks or relay deployment. Existing user saves/profiles were not opened or rewritten by this audit.

## DEFERRED UNTIL LATER

- Chapter 1 / Step 21: new rooms, flags, dialogue, boss arcs and full Arrival-to-Chapter-1 transition. None added.
- Final release preparation: signing/keystore, package/version finalization, Google Play/AAB, privacy/store assets, production relay deployment, release stripping/optimization. None performed.

Working system architecture, scene flow, network transports, gameplay/battle/ACT rules, attack timing, choice policies, character slots, save format, audio hooks and retro visual design were intentionally left intact.
