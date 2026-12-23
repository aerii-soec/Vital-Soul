# Battle Soul Resonance

BattleSoulResonance is a small battle-only extension of existing input interpretation. BattleParticipant holds temporary mode/phase/ring/cooldown/grace values; BattleModel delegates movement. BattleController applies authored resonance_steps at synchronized attack elapsed times and validates Action toggles. BattleAttackPatterns owns hazards, not movement. No overworld controller or story/save mode state is added.

| Mode | Controls | Non-color presentation |
| --- | --- | --- |
| FREE | Existing normalized 8-direction intent | Existing Soul color/number retained |
| RAIL | Horizontal left/right, or vertical up/down; other component ignored | Visible current track, preview of next track, bracket outline, RAIL label |
| PHASE | Free movement; Action toggles SOLID/PHASED, host cooldown 0.2s | Diamond/double outline, solid versus hollow/striped hazards, large Action button showing current state |
| ORBIT | Left/right rotates at 2.4 rad/s; up/down selects neighboring 20/34/46px ring with 0.25s repeat spacing | Three visible rings, anchor, circular outline/dot, ORBIT label |

Soul player tint and numbered identity remain unchanged. Phase rules: SOLID is vulnerable to filled SOLID hazards and immune to hollow PHASE hazards; PHASED is the reverse. Untagged hazards remain dangerous in either phase. The large 144x44 Action control occupies the existing battle footer only when the local living Soul is in Phase. Keyboard/gamepad use the existing action mapping; Controller captures it before native focused buttons and suppresses held input at mode entry. Pause/menu gates are respected. Mobile joystick interpretation remains shared with desktop; no precision tapping of Souls or tracks is required.

Mode schedules use numeric enum values 0=Free, 1=Rail, 2=Phase, 3=Orbit and optional axis/short cue line. Arena previews an incoming mode 0.8s before it applies, with a brief border pulse. Current tracks remain visible until the actual change; next tracks/rings appear faintly. Controller sends one state snapshot per mode change, projects live Souls onto valid rail/orbit positions with distinct slot spacing/angles, and gives 0.5s transition hit safety. New hazards begin after shift/warning windows. Orbit radius moves smoothly between selected rings, without physics bodies. A radial/angle state belongs to each member, not a shared node anchor.

Host owns movement, phase toggle acceptance, cooldowns and hits. Clients send their normal intent and a reliable Action request tagged with battle ID/turn; sender identity selects exactly that member. Clients cannot toggle another member or alter the shared mode. Replicated member snapshots carry only mode/phase alongside existing participant data; existing SoulState transport continues sending positions/elapsed time. Hazards use the existing seeded Timeline. No projectile-position or per-frame mode RPCs. Incoming reliable state resets/render updates do not reset attack elapsed time.

Modes reset to Free on every phase boundary, downed Soul, disconnected member and controller teardown. Reset clears phase, orbit/ring timers and transition state. Remaining members retain valid independent orbit positions when another disconnects. Late spectators receive current attack parameters, mode/phase member state and existing elapsed transport; they cannot act unless they belong to the battle roster. SaveManager still blocks active battle saves; none of these temporary values needs campaign persistence.

## Rjay data and final test

Rjay reuses EnemyDefinition randomize_attacks, immediate-repeat exclusion and deterministic battle/turn seed. opening_attack_ids/opening_turns keep the first two turns inside Rings/Rail/Phase; by turn two a non-Free mechanic has appeared, then the full five-pattern pool opens. Defaults preserve existing bosses' selectors.

Five normal patterns: gapped Resonance Rings; warned Relay Rail packet intervals; filled/hollow Phase Break barriers; Orbital Interference ring warnings and moving arcs; Echo Cross with a two-second return and mid-attack Phase shift. At 65% HP, matching variants add delayed rings/packets, one rail orientation change, same-phase secondary barriers, extra orbit arcs and an extra echo. Warnings remain generous. Rjay uses 24 HP +6 per additional player, damage=1 and 1.05s hit grace. defend_hits=1 absorbs one hit rather than making the entire final test harmless; the default -1 preserves normal-turn unlimited DEFEND on other enemies; major-boss final sequences separately cap protection to one hit. Difficulty/fairness is not runtime measured.

Resonance Override now uses the global **54s** seeded final sequence: 12s singles, 12s legal pairs, 15s surge pairs and a 15s all-mechanics ending (Free Rings, Rail packets, Phase Break/Echo, Orbit). Earlier segment hazards expire at each clip boundary. The ending sequences incompatible modes rather than blindly stacking them. See [GLOBAL BOSS FINAL ATTACK STANDARD](BOSS_FINAL_ATTACKS.md) for parameters, compatible combinations, triggers and cleanup. The final countdown is hidden; internal elapsed synchronization remains.

A generic final_test_state condition supplements the HP threshold (Rjay 30%). ACT progression sets final_test after relay/called_out/calmed; it does not make him spareable. require_final_before_spare blocks resolution flags until the final has actually completed with a living party. after_final_state sets final_survived and spareable only when that ACT condition is met. The party must still explicitly choose Spare. HP-triggered finals can fulfill the survival requirement for later ACT progress without repeating the final. Lethal bursts defer zero-HP evaluation through the final without healing; party defeat takes precedence. One-time pending/triggered/completed fields reset on initialize. Wilson and Leynard now share this gate: calm/trusted queues their final, final_survived is required for explicit Spare, and their finals are 49s/45s.

Only parser/resource/schema/serialized checks were performed. Manual verification required for first-use mode teaching, rail spacing/axis changes, local-only phase toggles under latency, joystick rings, transition safety, down/disconnect cleanup, both final triggers, explicit Spare, lethal burst handling and final fairness on phone aspect ratios. No gameplay simulations, automated tests or benchmarks were run.

## Additive Flow (Step 22B)

Janella uses BattleFlowField alongside existing FREE movement, not an additional Soul mode or input button. Shared deterministic attack params describe current changes and calm pockets; the host applies capped additive velocity and the renderer previews it. Existing Rail/Phase/Orbit interpretation is preserved. See BATTLE_FLOW_FIELDS.md.
