# Step 28 campaign graph (static scene metadata)

90 registered room IDs; 87 reachable from ArrivalWake, ignoring story gates.
178 exit edges resolve to registered destinations and existing entry markers.
The three disconnected development rooms are TestRoom, Hall and Lookout; retained deliberately.
Graph connectivity alone does not prove puzzle solvability or runtime progression.

```mermaid
flowchart TD
  Menu[Startup / Main Menu] --> Session[Solo or multiplayer Lobby]
  Session --> Arrival[ArrivalWake / ArrivalHall / ArrivalSanctum]
  Arrival --> C1[First Beat: Leynard / Wilson / Rjay]
  C1 -->|chapter_1_complete| C2[Connections: Emman / Janella / Jhanell]
  C2 -->|chapter_2_complete| C3[Masks: James / Stanly / Renz]
  C3 -->|chapter_3_complete and chapter_4_unlocked| C4[Fractures: Lance / Yael / Yhuan]
  C4 -->|chapter_4_complete and chapter_5_unlocked| C5[Vital: AncientApproach / JheromeChamber]
  C5 -->|Jherome complete and records seen| Nim[NimChamber]
  Nim --> P[Pacifist: trust / no battle]
  Nim --> N[Neutral: mandatory nonlethal battle]
  Nim --> G[Genocide: synchronized story death]
  P --> V[Vital final encounter]
  N --> V
  G --> V
  V --> E[Host ending resolver / saved commitment]
  E --> Montage[Epilogue / Credits / Completion]
  Montage --> Title[Existing session cleanup / Title]
```

## Registered rooms

| Room ID | Source scene |
| --- | --- |
| AncientApproach | `res://scenes/world/chapter5/ancient_approach.tscn` |
| ArrivalHall | `res://scenes/world/arrival_hall.tscn` |
| ArrivalSanctum | `res://scenes/world/arrival_sanctum.tscn` |
| ArrivalWake | `res://scenes/world/arrival_wake.tscn` |
| BeatHall | `res://scenes/world/chapter2/beat_hall.tscn` |
| ChampionMemorial | `res://scenes/world/chapter3/champion_memorial.tscn` |
| ConduitGallery | `res://scenes/world/chapter1/conduit_gallery.tscn` |
| ConnectionPath | `res://scenes/world/chapter2/connection_path.tscn` |
| CreatorsPassage | `res://scenes/world/chapter5/creators_passage.tscn` |
| DeferredCauseway | `res://scenes/world/chapter4/deferred_causeway.tscn` |
| DormantNode | `res://scenes/world/chapter4/dormant_node.tscn` |
| DressingHall | `res://scenes/world/chapter3/dressing_hall.tscn` |
| EchoGallery | `res://scenes/world/chapter3/echo_gallery.tscn` |
| EmergencyHub | `res://scenes/world/chapter4/emergency_hub.tscn` |
| EmptyHouse | `res://scenes/world/chapter4/empty_house.tscn` |
| FacelessPlaza | `res://scenes/world/chapter3/faceless_plaza.tscn` |
| FractureBridge | `res://scenes/world/chapter4/fracture_bridge.tscn` |
| FractureLine | `res://scenes/world/chapter4/fracture_line.tscn` |
| FracturesApproach | `res://scenes/world/chapter3/fractures_approach.tscn` |
| GrandFoyer | `res://scenes/world/chapter3/grand_foyer.tscn` |
| GrandTheatre | `res://scenes/world/chapter3/grand_theatre.tscn` |
| GravityGarden | `res://scenes/world/chapter4/gravity_garden.tscn` |
| Hall | `res://scenes/world/hall.tscn` |
| HarmonyPlaza | `res://scenes/world/chapter2/harmony_plaza.tscn` |
| HearthbeatGate | `res://scenes/world/chapter1/hearthbeat_gate.tscn` |
| HearthbeatMarket | `res://scenes/world/chapter1/hearthbeat_market.tscn` |
| HearthbeatRegulator | `res://scenes/world/chapter1/hearthbeat_regulator.tscn` |
| HearthbeatRoad | `res://scenes/world/chapter1/hearthbeat_road.tscn` |
| HearthbeatSquare | `res://scenes/world/chapter1/hearthbeat_square.tscn` |
| HollowStage | `res://scenes/world/chapter4/hollow_stage.tscn` |
| ImpactCorridor | `res://scenes/world/chapter3/impact_corridor.tscn` |
| IronhornRoad | `res://scenes/world/chapter3/ironhorn_road.tscn` |
| JheromeChamber | `res://scenes/world/chapter5/jherome_chamber.tscn` |
| LanceCourt | `res://scenes/world/chapter4/lance_court.tscn` |
| LastMusicBox | `res://scenes/world/chapter4/last_music_box.tscn` |
| LastlightDistrict | `res://scenes/world/chapter4/lastlight_district.tscn` |
| LegacySoulRelay | `res://scenes/world/chapter1/legacy_soul_relay.tscn` |
| LeverageChamber | `res://scenes/world/chapter3/leverage_chamber.tscn` |
| LinkedGardens | `res://scenes/world/chapter2/linked_gardens.tscn` |
| Lookout | `res://scenes/world/lookout.tscn` |
| MainRepairRoad | `res://scenes/world/chapter4/main_repair_road.tscn` |
| MaintenanceJunction | `res://scenes/world/chapter1/maintenance_junction.tscn` |
| MemoryGarden | `res://scenes/world/chapter2/memory_garden.tscn` |
| MirrorGallery | `res://scenes/world/chapter3/mirror_gallery.tscn` |
| NimChamber | `res://scenes/world/chapter5/nim_chamber.tscn` |
| NimObservation | `res://scenes/world/chapter5/nim_observation.tscn` |
| OldArchive | `res://scenes/world/chapter3/old_archive.tscn` |
| OldQuarter | `res://scenes/world/chapter3/old_quarter.tscn` |
| OldScaffold | `res://scenes/world/chapter4/old_scaffold.tscn` |
| OriginHall | `res://scenes/world/chapter5/origin_hall.tscn` |
| PrivateBox | `res://scenes/world/chapter3/private_box.tscn` |
| PulseAnalysis | `res://scenes/world/chapter4/pulse_analysis.tscn` |
| PulseHeart | `res://scenes/world/chapter5/pulse_heart.tscn` |
| PulseStage | `res://scenes/world/chapter2/pulse_stage.tscn` |
| PulsewakeExterior | `res://scenes/world/chapter1/pulsewake_exterior.tscn` |
| PulseworksLane | `res://scenes/world/chapter1/pulseworks_lane.tscn` |
| QuietGravity | `res://scenes/world/chapter4/quiet_gravity.tscn` |
| QuietRelay | `res://scenes/world/chapter2/quiet_relay.tscn` |
| RehearsalHall | `res://scenes/world/chapter3/rehearsal_hall.tscn` |
| RelayApproach | `res://scenes/world/chapter1/relay_approach.tscn` |
| RenzApproach | `res://scenes/world/chapter3/renz_approach.tscn` |
| RenzCourt | `res://scenes/world/chapter3/renz_court.tscn` |
| ResonanceAvenue | `res://scenes/world/chapter2/resonance_avenue.tscn` |
| RestStation | `res://scenes/world/chapter4/rest_station.tscn` |
| RootSanctuary | `res://scenes/world/chapter2/root_sanctuary.tscn` |
| Rootway | `res://scenes/world/chapter2/rootway.tscn` |
| RoyalSoundworks | `res://scenes/world/chapter2/royal_soundworks.tscn` |
| SanctuaryApproach | `res://scenes/world/chapter2/sanctuary_approach.tscn` |
| SealedRecord | `res://scenes/world/chapter3/sealed_record.tscn` |
| ServiceConduit | `res://scenes/world/chapter4/service_conduit.tscn` |
| SoulHall | `res://scenes/world/chapter2/soul_hall.tscn` |
| StabilizerYard | `res://scenes/world/chapter4/stabilizer_yard.tscn` |
| StanlyApproach | `res://scenes/world/chapter3/stanly_approach.tscn` |
| StillfallBasin | `res://scenes/world/chapter4/stillfall_basin.tscn` |
| StillstringWalk | `res://scenes/world/chapter4/stillstring_walk.tscn` |
| StillwaterCourt | `res://scenes/world/chapter2/stillwater_court.tscn` |
| StillwaterCrossing | `res://scenes/world/chapter2/stillwater_crossing.tscn` |
| StoppedClockwork | `res://scenes/world/chapter4/stopped_clockwork.tscn` |
| SyncCourt | `res://scenes/world/chapter1/sync_court.tscn` |
| TestRoom | `res://scenes/world/sync_test_room.tscn` |
| TheatreDistrict | `res://scenes/world/chapter3/theatre_district.tscn` |
| TrialArchive | `res://scenes/world/chapter3/trial_archive.tscn` |
| VeiledStage | `res://scenes/world/chapter3/veiled_stage.tscn` |
| VitalThreshold | `res://scenes/world/chapter5/vital_threshold.tscn` |
| WaitingPulse | `res://scenes/world/chapter4/waiting_pulse.tscn` |
| WilsonBasement | `res://scenes/world/chapter1/wilson_basement.tscn` |
| WilsonWorkshop | `res://scenes/world/chapter1/wilson_workshop.tscn` |
| YaelApproach | `res://scenes/world/chapter4/yael_approach.tscn` |
| YaelHollow | `res://scenes/world/chapter4/yael_hollow.tscn` |
| YhuanApproach | `res://scenes/world/chapter4/yhuan_approach.tscn` |

## Directed exits

This table lists each exit's primary required flag. Additional flags, route checks and puzzle/interaction checks remain in the corresponding scene/script and were separately inspected.

| From | To | Spawn marker | Primary required flag |
| --- | --- | --- | --- |
| ArrivalWake | ArrivalHall | south_entry | - |
| ArrivalHall | ArrivalSanctum | south_entry | - |
| ArrivalHall | ArrivalWake | north_entry | - |
| ArrivalSanctum | ArrivalHall | north_entry | - |
| ArrivalSanctum | PulsewakeExterior | ruins_entry | arrival_demo_complete |
| TestRoom | Hall | south_entry | - |
| Hall | Lookout | south_entry | - |
| Hall | TestRoom | north_entry | - |
| Lookout | Hall | north_entry | - |
| PulsewakeExterior | ArrivalSanctum | exterior_entry | - |
| PulsewakeExterior | HearthbeatRoad | ruins_side | - |
| HearthbeatRoad | PulsewakeExterior | road_entry | - |
| HearthbeatRoad | HearthbeatGate | road_entry | - |
| HearthbeatGate | HearthbeatSquare | gate_entry | - |
| HearthbeatGate | HearthbeatRoad | town_side | - |
| HearthbeatSquare | HearthbeatGate | future_entry | - |
| HearthbeatSquare | HearthbeatMarket | square_entry | - |
| HearthbeatMarket | HearthbeatSquare | market_entry | - |
| HearthbeatMarket | HearthbeatRegulator | market_entry | - |
| HearthbeatRegulator | PulseworksLane | west_entry | wilson_route_unlocked |
| HearthbeatRegulator | HearthbeatMarket | regulator_entry | - |
| PulseworksLane | HearthbeatRegulator | east_entry | - |
| PulseworksLane | MaintenanceJunction | west_entry | wilson_route_power_restored |
| MaintenanceJunction | PulseworksLane | east_entry | - |
| MaintenanceJunction | WilsonWorkshop | west_entry | wilson_route_signal_calibrated |
| WilsonWorkshop | MaintenanceJunction | east_entry | - |
| WilsonWorkshop | WilsonBasement | west_entry | wilson_workshop_calibration_complete |
| WilsonBasement | WilsonWorkshop | east_entry | - |
| WilsonBasement | RelayApproach | west_entry | rjay_route_unlocked |
| RelayApproach | WilsonBasement | east_entry | - |
| RelayApproach | ConduitGallery | west_entry | rjay_frequency_matched |
| ConduitGallery | RelayApproach | east_entry | - |
| ConduitGallery | SyncCourt | west_entry | rjay_rail_routed |
| SyncCourt | ConduitGallery | east_entry | - |
| SyncCourt | LegacySoulRelay | west_entry | rjay_relay_synchronized |
| LegacySoulRelay | SyncCourt | east_entry | - |
| LegacySoulRelay | ResonanceAvenue | west_entry | chapter_1_complete |
| ResonanceAvenue | LegacySoulRelay | east_entry | - |
| ResonanceAvenue | HarmonyPlaza | west_entry | emman_beat_aligned |
| HarmonyPlaza | ResonanceAvenue | east_entry | - |
| HarmonyPlaza | RoyalSoundworks | west_entry | emman_layers_stable |
| RoyalSoundworks | HarmonyPlaza | east_entry | - |
| RoyalSoundworks | BeatHall | west_entry | emman_mixer_stable |
| BeatHall | RoyalSoundworks | east_entry | - |
| BeatHall | PulseStage | west_entry | emman_met |
| PulseStage | BeatHall | east_entry | - |
| PulseStage | ConnectionPath | west_entry | janella_route_unlocked |
| ConnectionPath | PulseStage | east_entry | - |
| ConnectionPath | StillwaterCrossing | west_entry | janella_puzzle_1_complete |
| StillwaterCrossing | ConnectionPath | east_entry | - |
| StillwaterCrossing | LinkedGardens | west_entry | janella_puzzle_2_complete |
| LinkedGardens | StillwaterCrossing | east_entry | - |
| LinkedGardens | QuietRelay | west_entry | janella_puzzle_3_complete |
| QuietRelay | LinkedGardens | east_entry | - |
| QuietRelay | StillwaterCourt | west_entry | janella_met |
| StillwaterCourt | QuietRelay | east_entry | - |
| StillwaterCourt | SanctuaryApproach | west_entry | jhanell_route_unlocked |
| SanctuaryApproach | StillwaterCourt | east_entry | - |
| SanctuaryApproach | Rootway | west_entry | jhanell_approach_seen |
| Rootway | SanctuaryApproach | east_entry | - |
| Rootway | MemoryGarden | west_entry | jhanell_puzzle_1_complete |
| MemoryGarden | Rootway | east_entry | - |
| MemoryGarden | SoulHall | west_entry | jhanell_puzzle_2_complete |
| SoulHall | MemoryGarden | east_entry | - |
| SoulHall | RootSanctuary | west_entry | jhanell_puzzle_3_complete |
| RootSanctuary | SoulHall | east_entry | - |
| RootSanctuary | OldQuarter | west_entry | chapter_2_complete |
| OldQuarter | RootSanctuary | east_entry | chapter_2_complete |
| OldQuarter | FacelessPlaza | west_entry | masks_anchor_quarter |
| FacelessPlaza | OldQuarter | east_entry | - |
| FacelessPlaza | OldArchive | west_entry | masks_statue_complete |
| OldArchive | FacelessPlaza | east_entry | - |
| OldArchive | EchoGallery | west_entry | masks_night_complete |
| EchoGallery | OldArchive | east_entry | - |
| EchoGallery | VeiledStage | west_entry | masks_real_james_complete |
| VeiledStage | EchoGallery | east_entry | - |
| VeiledStage | SealedRecord | west_entry | james_post_battle_seen |
| SealedRecord | VeiledStage | east_entry | - |
| SealedRecord | StanlyApproach | west_entry | stanly_route_unlocked |
| StanlyApproach | SealedRecord | east_entry | - |
| StanlyApproach | TheatreDistrict | west_entry | stanly_route_unlocked |
| TheatreDistrict | StanlyApproach | east_entry | - |
| TheatreDistrict | GrandFoyer | west_entry | - |
| GrandFoyer | TheatreDistrict | east_entry | - |
| GrandFoyer | DressingHall | west_entry | stanly_puzzle_1_complete |
| DressingHall | GrandFoyer | east_entry | - |
| DressingHall | RehearsalHall | west_entry | - |
| RehearsalHall | DressingHall | east_entry | - |
| RehearsalHall | MirrorGallery | west_entry | stanly_puzzle_2_complete |
| MirrorGallery | RehearsalHall | east_entry | - |
| MirrorGallery | GrandTheatre | west_entry | stanly_puzzle_3_complete |
| GrandTheatre | MirrorGallery | east_entry | - |
| GrandTheatre | PrivateBox | west_entry | stanly_post_battle_seen |
| PrivateBox | GrandTheatre | east_entry | - |
| PrivateBox | RenzApproach | west_entry | masks_private_box_memory_seen |
| RenzApproach | PrivateBox | east_entry | - |
| RenzApproach | IronhornRoad | west_entry | renz_route_unlocked |
| IronhornRoad | RenzApproach | east_entry | - |
| IronhornRoad | LeverageChamber | west_entry | - |
| LeverageChamber | IronhornRoad | east_entry | - |
| LeverageChamber | ImpactCorridor | west_entry | renz_puzzle_1_complete |
| ImpactCorridor | LeverageChamber | east_entry | - |
| ImpactCorridor | ChampionMemorial | west_entry | renz_puzzle_2_complete |
| ChampionMemorial | ImpactCorridor | east_entry | - |
| ChampionMemorial | RenzCourt | west_entry | renz_puzzle_3_complete |
| RenzCourt | ChampionMemorial | east_entry | - |
| RenzCourt | TrialArchive | west_entry | renz_trial_archive_open |
| TrialArchive | RenzCourt | east_entry | - |
| TrialArchive | FracturesApproach | west_entry | chapter_4_unlocked |
| FracturesApproach | TrialArchive | east_entry | - |
| FracturesApproach | FractureLine | west_entry | chapter_3_complete |
| FractureLine | FracturesApproach | east_entry | - |
| FractureLine | FractureBridge | west_entry | - |
| FractureBridge | FractureLine | east_entry | - |
| FractureBridge | EmergencyHub | west_entry | lance_bridge_complete |
| EmergencyHub | FractureBridge | east_entry | - |
| EmergencyHub | MainRepairRoad | west_entry | - |
| EmergencyHub | ServiceConduit | west_entry | - |
| EmergencyHub | OldScaffold | west_entry | - |
| MainRepairRoad | EmergencyHub | east_entry | - |
| MainRepairRoad | StabilizerYard | west_entry | - |
| ServiceConduit | EmergencyHub | east_entry | - |
| ServiceConduit | StabilizerYard | west_entry | - |
| OldScaffold | EmergencyHub | east_entry | - |
| OldScaffold | StabilizerYard | west_entry | - |
| StabilizerYard | EmergencyHub | east_entry | - |
| StabilizerYard | LanceCourt | west_entry | lance_hold_complete |
| LanceCourt | StabilizerYard | east_entry | - |
| LanceCourt | PulseAnalysis | west_entry | lance_analysis_open |
| PulseAnalysis | LanceCourt | east_entry | - |
| PulseAnalysis | YaelApproach | west_entry | yael_route_unlocked |
| YaelApproach | PulseAnalysis | east_entry | - |
| YaelApproach | StillfallBasin | west_entry | yael_route_unlocked |
| StillfallBasin | YaelApproach | east_entry | - |
| StillfallBasin | DeferredCauseway | west_entry | - |
| DeferredCauseway | StillfallBasin | east_entry | - |
| DeferredCauseway | GravityGarden | west_entry | yael_puzzle_1_complete |
| GravityGarden | DeferredCauseway | east_entry | - |
| GravityGarden | RestStation | west_entry | yael_puzzle_2_complete |
| RestStation | GravityGarden | east_entry | - |
| RestStation | QuietGravity | west_entry | yael_puzzle_3_complete |
| QuietGravity | RestStation | east_entry | - |
| QuietGravity | YaelHollow | west_entry | - |
| YaelHollow | QuietGravity | east_entry | - |
| YaelHollow | DormantNode | west_entry | yael_node_open |
| DormantNode | YaelHollow | east_entry | - |
| DormantNode | YhuanApproach | west_entry | yhuan_route_unlocked |
| YhuanApproach | DormantNode | east_entry | - |
| YhuanApproach | LastlightDistrict | west_entry | yhuan_route_unlocked |
| LastlightDistrict | YhuanApproach | east_entry | - |
| LastlightDistrict | StoppedClockwork | west_entry | yhuan_route_unlocked |
| StoppedClockwork | LastlightDistrict | east_entry | - |
| StoppedClockwork | EmptyHouse | west_entry | yhuan_clock_complete |
| EmptyHouse | StoppedClockwork | east_entry | - |
| EmptyHouse | LastMusicBox | west_entry | yhuan_house_complete |
| LastMusicBox | EmptyHouse | east_entry | - |
| LastMusicBox | StillstringWalk | west_entry | yhuan_music_complete |
| StillstringWalk | LastMusicBox | east_entry | - |
| StillstringWalk | HollowStage | west_entry | yhuan_music_complete |
| HollowStage | StillstringWalk | east_entry | - |
| HollowStage | WaitingPulse | west_entry | yhuan_pulse_open |
| WaitingPulse | HollowStage | east_entry | - |
| WaitingPulse | AncientApproach | west_entry | chapter_4_complete |
| AncientApproach | WaitingPulse | east_entry | - |
| AncientApproach | CreatorsPassage | west_entry | - |
| CreatorsPassage | AncientApproach | east_entry | - |
| CreatorsPassage | OriginHall | west_entry | - |
| OriginHall | CreatorsPassage | east_entry | - |
| OriginHall | JheromeChamber | west_entry | - |
| JheromeChamber | OriginHall | east_entry | - |
| JheromeChamber | NimObservation | west_entry | nim_route_unlocked |
| NimObservation | NimChamber | east_entry | - |
| NimObservation | NimChamber | west_entry | nim_route_unlocked |
| NimChamber | NimObservation | east_entry | - |
| NimChamber | VitalThreshold | west_entry | vital_route_unlocked |
| VitalThreshold | NimChamber | east_entry | - |
| VitalThreshold | PulseHeart | west_entry | vital_route_unlocked |
| PulseHeart | VitalThreshold | east_entry | - |
