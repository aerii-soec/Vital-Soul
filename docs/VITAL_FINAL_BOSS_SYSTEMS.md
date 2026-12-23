# Step 25F - Vital: three route finales

Current Chapter 5 player stats remain 40 HP / 8 FIGHT. Existing optional debug override remains disabled by default; its deliberate 2500 HP / 222 FIGHT values and 120 Soul speed were retained. Vital Neutral/Genocide use provisional solo 100 HP plus flat 15 per extra participant; Pacifist has no HP victory. All enemy/final/ACT resources remain editable. Audio reuses the existing Arrival loop through AudioManager; no generated audio, new audio system or track restart logic.

1. **Files created.** 69 source/data/documentation entries including nine UID sidecars; exact paths are in STEP_25F_FILES.md.

2. **Files modified.** 14 existing files; exact paths and scope are in STEP_25F_FILES.md. Existing dirty work was retained.

3. **Art preserved.** Uses the supplied Vital_Pulseborn_70x70 (1).png unchanged: 350x70, five 70x70 idle frames. Dedicated editable art/characters/monsters/vital/vital_sprite_frames.tres supplies world, battle and friendly frames with idle selected explicitly; folder README explains replacement PNGs.

4. **Manifestation.** VitalThreshold is a quiet architectural approach to registered PulseHeart. No puzzles, enemies or filler encounters. Four channels feed a segmented living Pulse ring within old Creator architecture. A host-led shared cinematic recognizes four signatures, reveals a fifth human figure via the existing art and a short fade, and establishes his original human blueprint, child-body stabilization and separate memories. No immediate merge.

5. **Route branching.** VitalArc consumes existing StoryManager campaign_route, checks Nim/Jherome completion and saved variant, and selects vital_pacifist.tres, vital_neutral.tres or vital_genocide.tres. It never writes campaign_route or adds a route classifier. Joining local history has no role.

6. **Pacifist architecture.** Cooperative confrontation against automatic Great Pulse recovery. FIGHT is disabled in presentation and ignored by model rules. ACT milestones, individual affirmations, the mandatory ultimate and STAY YOURSELF are required; HP cannot end this route.

7. **Coexistence.** Host-owned 0-100. Main ACT gains 10/15/15/20/20. Own-memory markers and own-anchor Action grant small bounded gains; completed identity/recombination components add 5. Precompletion supplemental gains cap at 85. Critical recombination pressure deals ordinary guarded/i-frame damage and costs 5 progress, never removes identities. Final survival establishes at least 85; the last ACT sets 100.

8. **Pacifist ACTs.** CALL YOUR NAME -> REMEMBER YOUR LIFE -> REACH VITAL -> ACCEPT VITAL -> CONNECT -> STAY YOURSELF. One progression ACT per party turn, requirements rechecked when resolved; mixed FIGHT/progression cannot skip milestones. Name and final affirmations use individual ChoiceManager prompts. Final STAY YOURSELF requires completed ultimate and all present identity assertions.

9. **RETURN PROTOCOL.** Inward force, sweeping warned resonance lanes and two adjacent safe breaks; Vital explicitly helps open the route. Opposing joystick/keyboard movement remains stronger than attraction.

10. **ORIGINAL SHAPE.** Warned head, torso and leg template hazards; the torn arm section remains harmless. Body outlines are lightweight geometry, not a replacement sprite.

11. **MEMORY TIDE.** Traveling memory fragments and four colored own-resonance markers. Host awards at most one small reclaim per active identity per turn; no absent human is required. These memories belong to the four, not Vital.

12. **FOUR NAMES.** Reuses BattlePersonalArenas identity mode: Will closing lanes, Heart gapped rings, Mind geometry, Spark short bursts. Four canonical cells remain visible with missing slots as harmless Echoes; hazards target only living real participants.

13. **HEART OF VEYRA.** Four-break Pulse waves and linked safe fields: living Souls 15-46px apart can shelter from Pulse-wave damage without merging; solo/fewer-player runs may use absent identity anchors. Other hazards remain dangerous.

14. **RECOMBINATION.** Bounded center attraction, own-identity anchors and Action separation. Failure raises pressure. At 100 Vital interrupts it: a brief cancellation, manageable guarded damage, small progress loss, four names intact.

15. **FIVE HEARTBEATS.** Ordered One Rhythm -> Four Rhythms -> Vital Rhythm -> Almost One -> Connection -> Five Heartbeats. Vital rejects the restoration that would erase them. Connection-stage projectiles travel along five-person network spokes without pulling; final five lights pulse distinctly. Human final affirmations precede the last ACT.

16. **Pacifist final duration.** 76 seconds, authored in data/battle/finals/vital_pacifist.tres. Mandatory, once per battle.

17. **VITAL SOUL ending.** True Ending: five distinct identities connected in a distributed Vital signature. Nobody is possessed or erased. Sets campaign_ending=vital_soul, true_ending_complete=true and great_pulse_final_state=distributed.

18. **Neutral architecture.** Real conflict: Vital wants his own life back while acknowledging four new people. Combat depletion OR the full understanding/resistance ACT chain queues the required final. Exhaustion always leads to an explicit decision, never automatic recombination or automatic HP victory.

19. **Identity Overlap.** Host-owned 0-100. Claim/memory/lock failures add overlap; ASSERT NAME, SHARE MEMORY, RESIST and own-anchor Action reduce it. At 100 a brief VITAL/name-boundary flicker and manageable damage reset overlap to 45 and cancel the current spell; controls and saved identity remain intact.

20. **Aspect Claim.** Will straight pressure, Heart rhythm, Mind host-locked prediction, Spark fast bursts. Original Claim varies per-slot force rhythm; chest color cues normal claim attacks. No lasting control theft.

21. **ONE BEFORE FOUR.** Forced opening: radial inward shards with alternating inward/outward force. Four edge signatures and a central signature frame one life versus four.

22. **CLAIM OF WILL.** Warned advancing line lanes plus sparse radial support, threatening a stationary center while retaining adjacent escape lanes.

23. **CLAIM OF HEART.** Expanding gapped rings; sustained too-close living players raise overlap, creating connection/boundary tension.

24. **CLAIM OF MIND.** Sparse host prediction locks sample actual movement; each warning remains fixed for 1.3 seconds before activating. Geometry is replayed identically on clients.

25. **CLAIM OF SPARK.** Rapid radial star bursts with a warned rotating opening, bounded speeds and low common-projectile damage.

26. **REMEMBER ME.** Creator-era architectural fragments, traveling memories and an obvious memory core. Core hits cause additional overlap; these represent Vital's original experiences.

27. **ORIGINAL CLAIM.** Four colored claim anchors with one actionable lock per active identity. Action requires own lock, current battle/turn, loaded peer, living Soul, proximity and cooldown. Broken locks weaken force and reduce overlap; absent identities remain visual Echoes.

28. **THE LIFE I LOST.** Four 9-second Claims -> My Memories -> Your Memories -> Original Claim -> Almost Vital -> final reclaim and hesitation. Silhouette pieces are translucent presentation; input remains available. All hazards stop for the final hesitation before the consent dialogue.

29. **Neutral final duration.** 92 seconds, authored in data/battle/finals/vital_neutral.tres. Mandatory before exhaustion/decision regardless of debug damage.

30. **Individual consent.** Existing ChoiceManager.start_individual targets original battle ownership/stable player IDs; no majority, leader or host proxy vote. Each human chooses BECOME VITAL or REMAIN FOUR. Disconnects are checked again at commit and always veto. Absent story companions use explicit authored responses in data/characters/vital_absent_consent.json: they may freely agree only after ACKNOWLEDGE HIM and every actual human's explicit agreement, with their own spoken lines. Otherwise they refuse. A previously connected missing owner never becomes an absent yes. Late joiners cannot inherit votes.

31. **ONE SOUL ending.** All four identities must record become. Voluntary recombination restores Vital fully and stabilizes the Pulse; the four cease being independent consciousnesses. Bittersweet named resolution; no post-merge free gameplay.

32. **FOUR SOULS ending.** Any refusal, unanswered/disconnected owner or authored refusal prevents merge. Vital fades, four remain distinct, Pulse stays unstable. It is not the True Ending. The world actor fades without a killed flag.

33. **Genocide architecture.** Inverts attraction: Vital rejects the violent memories and fights to preserve himself by severing the connection. Combat-only resolution, no Mercy/route reversal. Phase pool expands at 70%/40%; <=25% queues the mandatory final.

34. **Severance.** Host-owned 0-100; line hits, other strikes and the recurring disconnection sequence add progress. Each 25% removes one environmental channel color; the individual Souls retain identity and controls. The final cut sets 100 without auto-ending combat.

35. **KEEP AWAY.** Repulsion and moving-gap outward waves. Final version adds a drifting ring challenge with warned inner exclusion and an outer band; sufficient radial travel space remains for the Soul diameter.

36. **CUT THE THREAD.** Lit lanes turn into repeated severance lines with perpendicular/adjacent escapes; additional shards overlap. Hits increase Severance.

37. **NOT MY MEMORY.** Dark memory fragments approach the central resonance then return outward. Architectural memory frames stay abstract; no gore or cloned bosses.

38. **EMPTY NAMES.** Four names cross out temporarily. The corresponding lane/ring/prediction/burst family changes hazard behavior; player input and saved names remain unchanged.

39. **DEAD WORLD.** Warned alternating region loss uses shared seed and arena sampler. A 180px-wide playable region shifts to the matching safe side; only displaced Souls receive morph grace. Final overlapped loss streams share the primary region seed.

40. **REFUSAL.** Concentric counter-waves, shards and repulsion; movement toward Vital is resisted instead of amplified.

41. **FINAL DISCONNECTION.** Four identity families cycle, colored channels fade and Severance rises. Connection loss remains battle-only until the final cut.

42. **I WILL NOT BECOME YOU.** What You Did -> Keep Your Distance -> Cut One/Two/Three/Four -> No Connection -> Dead Pulse -> Final Refusal. The climax shrinks to the existing safe SMALL arena, overlaps waves and severance pressure, stops all hazards/force, then Vital cuts the last remaining line himself.

43. **Genocide final duration.** 98 seconds, authored in data/battle/finals/vital_genocide.tres. Mandatory and one-time, including overkill debug attacks.

44. **Vital death handling.** Only Genocide resolves killed. Uses existing death presentation and EnemyWorldPresence removal/collider suppression keyed to persistent vital_boss_outcome. Pacifist resolves peaceful; Neutral resolves defeated with separate consent ending.

45. **DEAD PULSE ending.** Quiet symbolic regional lights go out. No instant planetary explosion or moralizing label. Vital signature is lost; Great Pulse final state is dying.

46. **One player.** One real Soul and three harmless canonical Echo identities. Own anchors, memory markers, split chamber, link protection and individual choices work without invented peers. Neutral ONE SOUL is reachable through explicit human agreement plus authored Echo consent after acknowledgment.

47. **Two players.** Two real participants each retain own Soul input and decisions; two canonical cells/Echo responses fill story representation without additional mechanical obligations.

48. **Three players.** Three real participants, one harmless Echo identity; the absent slot never compacts or steals another slot's locks or input.

49. **Four players.** Four real Souls target their own locks and answer their own questions. Unanimity requires all four explicit human votes; the host cannot choose client answers.

50. **Multiplayer synchronization.** Existing host model, reliable versioned battle snapshots and Soul MultiplayerSynchronizer transport. Seeded pattern/final schedules and sparse locked prediction events reproduce visuals; clients never author damage, ending, route, position validation or meter. Initial battle ownership survives disconnects for consent validation. No per-projectile RPCs or new networking backend.

51. **Mobile.** Existing joystick/Action/command menu only. Touch Action invokes the same authenticated controller method as keyboard/gamepad. Paged ACTs wrap inside existing buttons; no extra permanent controls. All force caps leave directional control, warnings are >=0.8s, common Souls retain 6px radius. Mechanics are visually legible muted; actual device readability still requires manual verification.

52. **Save/load.** Existing versioned SaveManager/StoryManager snapshots preserve typed final flags, route variant, consent result/source per identity and per-player choice key. Battle temporary meters/phases/projectiles/chambers are not saved. Completion is committed atomically and saved after the controller closes; an incomplete ending presentation resumes from a completed PulseHeart save. No SaveManager rewrite or joining-player history merge.

53. **Ending flags.** One authoritative campaign_ending string: vital_soul / one_soul / four_souls / dead_pulse, plus true_ending_complete, vital_neutral_choice, vital_consent_{identity}, vital_consent_{identity}_source, great_pulse_final_state, vital_battle_complete, vital_boss_outcome and vital_ending_presented.

54. **Chapter 5 completion.** Sets chapter_5_complete only after the route's legitimate final resolution. It does not change the 12-boss campaign route.

55. **Game completion.** Sets game_complete, runs shared ending scenes then credits, and shows a persistent full-screen endcard with By Aerii and an explicit Return to Menu button using existing clean navigation/session shutdown. Gameplay stays blocked after the ending; never immediately auto-returns to the menu.

56. **Documentation.** This 58-point report, exact inventory STEP_25F_FILES.md, Chapter 5 implementation addendum, and Vital art-folder README.

57. **Static validation.** Godot 4.7.2: 227 scripts reloaded, 300 scene/resource loads, 54 Chapter 5 dialogue graphs parsed; zero parser/resource/graph/route-final-metadata errors. Registered room links and typed ending defaults inspected without scene instantiation. Final metadata confirms 6/7/7 recurring attacks, 6/5/4 ACTs and 76/92/98 seconds. An existing Windows root-certificate-store warning remains unrelated. No gameplay, multiplayer suites, automated simulations, builds, exports or benchmarks run.

58. **Manual verification required.** Play all three routes on desktop and Android; exercise 1/2/3/4 humans, solo authored consent both outcomes, a human refusal, disconnect before/during/after choices, late joins in each final, morph edge/grace behavior, meter breaks, overkill final gating, post-final ACT, all four endings, save/reload before/after credits, BGM continuity and performance/readability. Static validation cannot establish gameplay fairness, network timing or frame rate.
