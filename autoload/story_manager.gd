extends Node
## Campaign state belongs here. Peer IDs are transport addresses, not story keys.
signal variable_changed(scope: String, key: String, old_value: Variant, new_value: Variant, player_id: String)
signal state_changed(revision: int)
signal campaign_reset

const GLOBAL_DEFAULTS: Dictionary = {
	"ve07_will_mind": "",
	"ve07_will_mind_read": false,
	"ve07_will_mind_return": false,
	"ve07_heart_spark": "",
	"ve07_heart_spark_read": false,
	"ve07_heart_spark_return": false,
	"ve07_mind_spark": "",
	"ve07_mind_spark_read": false,
	"ve07_mind_spark_return": false,
	"ve07_will_spark": "",
	"ve07_will_spark_read": false,
	"ve07_will_spark_return": false,
	"ve07_heart_mind": "",
	"ve07_heart_mind_read": false,
	"ve07_heart_mind_return": false,
	"ve07_will_heart": "",
	"ve07_will_heart_read": false,
	"ve07_will_heart_return": false,
	"ve07_tomorrow": false,
	"ve04_seen_nessa": false,
	"ve04_seen_tavi": false,
	"ve04_seen_orrin": false,
	"ve04_seen_iona": false,
	"ve04_seen_pella": false,
	"ve04_seen_mara": false,
	"ve04_seen_leynard": false,
	"ve04_seen_wilson": false,
	"ve04_seen_rjay": false,
	"ve04_seen_emman": false,
	"ve04_seen_janella": false,
	"ve04_seen_jhanell": false,
	"ve04_seen_james": false,
	"ve04_seen_stanly": false,
	"ve04_seen_renz": false,
	"ve04_seen_lance": false,
	"ve04_seen_yael": false,
	"ve04_seen_yhuan": false,
	"ve03_nessa": "",
	"ve03_tavi": "",
	"ve03_orrin": "",
	"ve03_iona": "",
	"ve03_pella": "",
	"ve03_mara": "",
	"ve03_leynard": "",
	"ve03_wilson": "",
	"ve03_rjay": "",
	"ve03_emman": "",
	"ve03_janella": "",
	"ve03_jhanell": "",
	"ve03_james": "",
	"ve03_stanly": "",
	"ve03_renz": "",
	"ve03_lance": "",
	"ve03_yael": "",
	"ve03_yhuan": "",
	"south_bench_visits": 0,
	"emman_squeak_heard": false,
	"vital_met": false,
	"vital_route_variant": "",
	"vital_battle_complete": false,
	"vital_boss_outcome": "",
	"vital_neutral_choice": "",
	"campaign_ending": "",
	"great_pulse_final_state": "",
	"true_ending_complete": false,
	"chapter_5_complete": false,
	"game_complete": false,
	"vital_ending_presented": false,
	"campaign_completed": false,
	"campaign_completed_at": 0,
	"ending_checkpoint": "",
	"ending_beat": 0,
	"vital_consent_will": "",
	"vital_consent_will_source": "",
	"vital_consent_heart": "",
	"vital_consent_heart_source": "",
	"vital_consent_mind": "",
	"vital_consent_mind_source": "",
	"vital_consent_spark": "",
	"vital_consent_spark_source": "",

	"chapter_5_started": false,
	"chapter_5_title_seen": false,
	"jherome_route_started": false,
	"jherome_route_variant": "",
	"jherome_met": false,
	"jherome_surprise_combo_seen": false,
	"jherome_act_destroyed_seen": false,
	"jherome_creator_truth_seen": false,
	"jherome_boss_complete": false,
	"jherome_boss_outcome": "",
	"jherome_records_seen": false,
	"nim_route_unlocked": false,
	"nim_choice_will": "",
	"nim_choice_will_source": "",
	"nim_choice_heart": "",
	"nim_choice_heart_source": "",
	"nim_choice_mind": "",
	"nim_choice_mind_source": "",
	"nim_choice_spark": "",
	"nim_choice_spark_source": "",
	"nim_met": false,
	"nim_route_variant": "",
	"nim_truth_revealed": false,
	"vital_origin_revealed": false,
	"protagonists_are_vital_revealed": false,
	"vital_split_truth_revealed": false,
	"vital_recombination_risk_revealed": false,
	"nim_neutral_battle_unlocked": false,
	"nim_neutral_battle_started": false,
	"nim_individual_choice_complete": false,
	"nim_encounter_complete": false,
	"nim_boss_complete": false,
	"nim_boss_outcome": "",
	"vital_route_unlocked": false,

	"campaign_route": "pending",
	"killed_boss_count": 0,
	"yhuan_route_started": false,
	"yhuan_met": false,
	"yhuan_confrontation_seen": false,
	"yhuan_boss_complete": false,
	"yhuan_boss_outcome": "",
	"yhuan_post_battle_seen": false,
	"yhuan_pulse_open": false,
	"yhuan_dropout_bypassed": false,
	"yhuan_recovery_attempt": 0,
	"yhuan_fracture_state": 0,
	"fractures_pulse_waiting_for_vital": false,
	"chapter_4_complete": false,
	"chapter_4_completion_seen": false,
	"chapter_5_unlocked": false,
	"yhuan_clock_progress": 0,
	"yhuan_clock_answer": "",
	"yhuan_clock_complete": false,
	"yhuan_house_progress": 0,
	"yhuan_house_answer": "",
	"yhuan_house_complete": false,
	"yhuan_music_progress": 0,
	"yhuan_music_answer": "",
	"yhuan_music_complete": false,
	"yhuan_clock_evidence": false,
	"yhuan_meal_evidence": false,
	"yhuan_luggage_evidence": false,
	"yhuan_message_evidence": false,
	"yhuan_cylinder_evidence": false,

	"yael_route_started": false,
	"yael_puzzle_1_complete": false,
	"yael_puzzle_2_complete": false,
	"yael_puzzle_3_complete": false,
	"yael_met": false,
	"yael_confrontation_seen": false,
	"yael_boss_complete": false,
	"yael_post_battle_seen": false,
	"yael_node_open": false,
	"yael_dormant_analysis": false,
	"fractures_vital_required_signature_discovered": false,
	"yael_portal_help_available": false,
	"yhuan_route_unlocked": false,
	"yael_boss_outcome": "",
	"yael_dormant_clock": 0,
	"yael_fracture_state": 0,
	"yael_platform_mask": 0,
	"yael_gravity_direction": 0,
	"yael_gravity_pending": 0,
	"yael_gravity_due": 0,
	"yael_gravity_docked": 0,
	"yael_rest_active": -1,
	"yael_rest_used_mask": 0,
	"yael_restored_mask": 0,
	"yael_rest_power": 0,
	"yael_platform_due_0": 0,
	"yael_platform_due_1": 0,
	"yael_platform_due_2": 0,
	"yael_platform_due_3": 0,
	"yael_fatigue_0": 0,
	"yael_fatigue_1": 0,
	"yael_fatigue_2": 0,

	"chapter_4_started": false,
	"chapter_4_title_seen": false,
	"lance_bridge_complete": false,
	"lance_bridge_cycle_held": false,
	"lance_routing_complete": false,
	"lance_hold_started": false,
	"lance_hold_complete": false,
	"lance_met": false,
	"lance_confrontation_seen": false,
	"lance_boss_complete": false,
	"lance_post_battle_seen": false,
	"lance_analysis_open": false,
	"lance_regional_analysis": false,
	"lance_vital_query_seen": false,
	"yael_route_unlocked": false,
	"lance_fracture_clock": 0,
	"lance_fracture_state": 0,
	"lance_bridge_anchors": 0,
	"lance_hold_progress": 0,
	"lance_foundation": 70,
	"lance_flow": 70,
	"lance_relay": 70,
	"lance_power_route": "",
	"lance_boss_outcome": "",
	"renz_route_started": false,
	"renz_puzzle_1_complete": false,
	"renz_puzzle_2_complete": false,
	"renz_puzzle_3_complete": false,
	"renz_met": false,
	"renz_confrontation_seen": false,
	"renz_boss_complete": false,
	"renz_post_battle_seen": false,
	"renz_plaque_evidence": false,
	"renz_trophy_evidence": false,
	"renz_result_evidence": false,
	"renz_crowd_evidence": false,
	"renz_trial_archive_open": false,
	"masks_vital_subject_discovered": false,
	"masks_vital_individual_confirmed": false,
	"masks_vital_erasure_confirmed": false,
	"chapter_3_complete": false,
	"chapter_3_completion_seen": false,
	"chapter_4_unlocked": false,
	"renz_anchor_road": false,
	"renz_anchor_leverage": false,
	"renz_anchor_impact": false,
	"renz_anchor_memorial": false,
	"renz_anchor_court": false,
	"renz_anchor_archive": false,
	"renz_weight_a": 0,
	"renz_weight_b": 0,
	"renz_ramp": 0,
	"renz_brace_pin": 0,
	"renz_deflector": 0,
	"renz_ram_direction": 0,
	"renz_champion_progress": 0,
	"renz_boss_outcome": "",
	"renz_champion_answer": "",
	"stanly_route_started": false,
	"stanly_puzzle_1_complete": false,
	"stanly_puzzle_2_complete": false,
	"stanly_puzzle_3_complete": false,
	"stanly_met": false,
	"stanly_confrontation_seen": false,
	"stanly_boss_complete": false,
	"stanly_post_battle_seen": false,
	"stanly_poster_evidence": false,
	"stanly_gaze_evidence": false,
	"stanly_costume_evidence": false,
	"stanly_program_evidence": false,
	"stanly_seat_evidence": false,
	"stanly_box_evidence": false,
	"masks_jherome_name_discovered": false,
	"masks_nim_name_discovered": false,
	"masks_private_box_memory_seen": false,
	"renz_route_unlocked": false,
	"stanly_anchor_district": false,
	"stanly_anchor_foyer": false,
	"stanly_anchor_dressing": false,
	"stanly_anchor_rehearsal": false,
	"stanly_anchor_mirrors": false,
	"stanly_anchor_theatre": false,
	"stanly_anchor_box": false,
	"stanly_gaze_progress": 0,
	"stanly_show_progress": 0,
	"stanly_lamp_angle": 0,
	"stanly_mirror_angle": 0,
	"stanly_reflector_angle": 0,
	"stanly_curtain_position": 0,
	"stanly_boss_outcome": "",
	"stanly_gaze_answer": "",
	"stanly_show_answer": "",
	"masks_false_fragment_inserted": false,
	"chapter_3_started": false,
	"chapter_3_title_seen": false,
	"masks_memory_active": false,
	"masks_anchor_quarter": false,
	"masks_anchor_plaza": false,
	"masks_anchor_archive": false,
	"masks_anchor_gallery": false,
	"masks_present_plaque": false,
	"masks_memory_plaque": false,
	"masks_physical_hinges": false,
	"masks_clock_evidence": false,
	"masks_memory_fragments": false,
	"masks_false_memory_exposed": false,
	"masks_shadow_evidence": false,
	"masks_footprint_evidence": false,
	"masks_statue_complete": false,
	"masks_night_complete": false,
	"masks_real_james_complete": false,
	"masks_statue_progress": 0,
	"masks_night_progress": 0,
	"masks_copies_progress": 0,
	"masks_statue_answer": "",
	"masks_night_answer": "",
	"masks_copies_answer": "",
	"james_false_introduction_seen": false,
	"james_met": false,
	"james_confrontation_seen": false,
	"james_boss_complete": false,
	"james_boss_outcome": "",
	"james_post_battle_seen": false,
	"masks_record_recovered": false,
	"masks_history_altered": false,
	"masks_two_figures_seen": false,
	"stanly_route_unlocked": false,

	"jhanell_route_started": false,
	"jhanell_approach_seen": false,
	"jhanell_puzzle_1_complete": false,
	"jhanell_puzzle_2_complete": false,
	"jhanell_puzzle_3_complete": false,
	"jhanell_met": false,
	"jhanell_confrontation_seen": false,
	"jhanell_boss_complete": false,
	"jhanell_post_battle_seen": false,
	"connections_origin_truth_seen": false,
	"chapter_2_complete": false,
	"jhanell_boss_outcome": "",
	"jhanell_prior_losses": 0,
	"jhanell_identity_answer": "",
	"jhanell_roots_a": 0,
	"jhanell_roots_b": 0,
	"jhanell_roots_c": 0,
	"jhanell_memory_a": 0,
	"jhanell_memory_b": 0,
	"jhanell_memory_c": 0,
	"jhanell_one_many_a": 0,
	"jhanell_one_many_b": 0,
	"jhanell_one_many_c": 0,
	"jhanell_sample_a": "",
	"jhanell_sample_b": "",
	"jhanell_sample_c": "",
	"jhanell_sample_count": 0,

	"janella_shared_origin_answer": "",
	"janella_route_started": false,
	"janella_puzzle_1_complete": false,
	"janella_puzzle_2_complete": false,
	"janella_puzzle_3_complete": false,
	"janella_met": false,
	"janella_confrontation_seen": false,
	"janella_boss_complete": false,
	"janella_post_battle_seen": false,
	"connections_singular_origin_clue_seen": false,
	"jhanell_route_unlocked": false,
	"janella_boss_outcome": "",
	"janella_linked_a": 0,
	"janella_linked_b": 0,
	"janella_linked_c": 0,
	"janella_echo_a": 0,
	"janella_echo_b": 0,
	"janella_echo_c": 0,
	"janella_shared_a": 0,
	"janella_shared_b": 0,
	"janella_shared_c": 0,
	"janella_echo_pending": -1,
	"janella_sample_a": "",
	"janella_sample_b": "",
	"janella_sample_c": "",
	"janella_sample_count": 0,

	"chapter_2_started": false,
	"chapter_2_title_seen": false,
	"connections_lead_seen": false,
	"emman_route_started": false,
	"emman_beat_aligned": false,
	"emman_layers_stable": false,
	"emman_mixer_stable": false,
	"emman_met": false,
	"emman_confrontation_seen": false,
	"emman_boss_complete": false,
	"emman_post_battle_seen": false,
	"connections_shared_root_discovered": false,
	"janella_route_unlocked": false,
	"emman_boss_outcome": "",
	"emman_beat_a": 0,
	"emman_beat_b": 0,
	"emman_beat_c": 0,
	"emman_layer_a": 0,
	"emman_layer_b": 0,
	"emman_layer_c": 0,
	"emman_mixer_a": 0,
	"emman_mixer_b": 0,
	"emman_mixer_c": 0,

	"rjay_route_seen": false,
	"rjay_frequency_matched": false,
	"rjay_rail_routed": false,
	"rjay_relay_synchronized": false,
	"rjay_confrontation_seen": false,
	"rjay_boss_complete": false,
	"rjay_boss_outcome": "",
	"rjay_post_battle_seen": false,
	"first_beat_vital_clue_seen": false,
	"first_beat_pulse_restored": false,
	"chapter_1_complete": false,
	"rjay_frequency": 0,
	"rjay_amplitude": 0,
	"rjay_phase": 0,
	"rjay_relay_a": 0,
	"rjay_relay_b": 0,
	"rjay_relay_c": 0,
	"rjay_signal_round": 0,
	"rjay_signal_progress": 0,
	"rjay_signal_light": -1,
	"wilson_route_started": false,
	"wilson_route_power_restored": false,
	"wilson_route_signal_calibrated": false,
	"wilson_workshop_calibration_complete": false,
	"wilson_scan_complete": false,
	"wilson_confrontation_seen": false,
	"wilson_boss_complete": false,
	"wilson_boss_outcome": "",
	"wilson_post_battle_seen": false,
	"rjay_route_unlocked": false,
	"wilson_relay_a": 0,
	"wilson_relay_b": 0,
	"wilson_relay_c": 0,
	"wilson_signal_round": 0,
	"wilson_signal_progress": 0,
	"wilson_signal_light": -1,
	"wilson_frequency": 0,
	"wilson_amplitude": 0,
	"wilson_phase": 0,
	"met_mira": false,
	"basement_open": false,
	"chapter": 1,

	"choice_test_majority": "",
	"choice_test_unanimous": "",
	"choice_test_complete": false,
	"arrival_intro_seen": false,
	"arrival_leynard_met": false,
	"arrival_resonance_complete": false,
	"arrival_party_decision": "",
	"arrival_dummy_done": false,
	"arrival_dummy_outcome": "",
	"arrival_prophecy_seen": false,
	"arrival_demo_complete": false,
	"chapter_1_started": false,
	"chapter_1_title_seen": false,
	"first_beat_ruins_exited": false,
	"first_beat_leynard_route_started": false,
	"first_beat_pulse_lamp_seen": false,
	"first_beat_hearthbeat_arrived": false,
	"hearthbeat_square_seen": false,
	"hearthbeat_market_seen": false,
	"leynard_food_shared": false,
	"hearthbeat_regulator_event_seen": false,
	"leynard_confrontation_seen": false,
	"leynard_confrontation_response": "",
	"leynard_boss_complete": false,
	"leynard_boss_outcome": "",
	"leynard_post_battle_seen": false,
	"wilson_route_unlocked": false
}
const PLAYER_DEFAULTS: Dictionary = {
	"nim_identity_choice": "",
	"vital_identity_choice": "",
	"jhanell_individual_echo": false,
	"talked_to_guard": false,
	"insulted_guard": false,
	"stole_key": false,
	"inspected_trash_count": 0,

	"choice_test_private": "",
	"arrival_attuned": false,
	"arrival_echo_choice": "",
	"first_beat_first_impression": ""
}
var _globals: Dictionary = GLOBAL_DEFAULTS.duplicate()
var _players: Dictionary = {}
var _revision: int = 0
var _received_revision: int = -1

func _ready() -> void:
	NetworkManager.session_started.connect(reset_campaign)
	NetworkManager.session_ended.connect(func(_reason: String) -> void: reset_campaign())
	NetworkManager.roster_changed.connect(func(_count: int) -> void: _ensure_roster())
	NetworkManager.peer_world_ready.connect(_send_to_peer)
	_ensure_roster()

func is_authoritative() -> bool:
	return not NetworkManager.is_session_active() or multiplayer.is_server()

func player_id_for_peer(peer_id: int) -> String:
	return NetworkManager.get_story_player_id(peer_id)

func get_global(key: String, fallback: Variant = null) -> Variant:
	return _globals.get(key, fallback)

func get_player(player_id: String, key: String, fallback: Variant = null) -> Variant:
	return _players.get(player_id, {}).get(key, PLAYER_DEFAULTS.get(key, fallback))

func get_globals() -> Dictionary:
	return _globals.duplicate(true)

func get_player_variables(player_id: String) -> Dictionary:
	var values := PLAYER_DEFAULTS.duplicate()
	values.merge(_players.get(player_id, {}), true)
	return values

func snapshot() -> Dictionary:
	return {"global": _globals.duplicate(true), "players": _players.duplicate(true), "revision": _revision}

func set_global(key: String, value: Variant) -> bool:
	return update_variables({key: value})

func set_player(player_id: String, key: String, value: Variant) -> bool:
	return update_variables({}, {key: value}, player_id)

func _valid_value(value: Variant) -> bool:
	return value is bool or value is int or value is String or (value is float and is_finite(value) and value == floor(value))

func _normalize(value: Variant) -> Variant:
	return int(value) if value is float else value

func _valid_updates(writes: Dictionary, current: Dictionary) -> bool:
	for key in writes:
		if not key is String or not key.is_valid_identifier() or not _valid_value(writes[key]): return false
		if current.has(key) and typeof(current[key]) != typeof(_normalize(writes[key])): return false
	return true

func update_variables(global_writes: Dictionary, player_writes: Dictionary = {}, player_id: String = "") -> bool:
	if not is_authoritative() or NetworkManager.is_disconnecting: return false
	# Derived values cannot be authored by dialogue, joining profiles or stale saves.
	if global_writes.has("campaign_route") or global_writes.has("killed_boss_count"): return false
	# A completed encounter is a campaign fact, not a mutable combat meter.
	# Reset/new campaign and validated restore use _replace instead.
	for boss in CampaignRoutes.BOSSES + ["jherome", "nim", "vital"]:
		var completed: String="vital_battle_complete" if boss=="vital" else boss+"_boss_complete"
		var outcome: String=boss+"_boss_outcome"
		if _globals.get(completed,false):
			if global_writes.has(completed) and global_writes[completed]!=true: return false
			if global_writes.has(outcome) and global_writes[outcome]!=_globals.get(outcome,""): return false
	# Final identity decisions are immutable once the host has committed the ending.
	if _globals.get("game_complete", false) and not String(_globals.get("campaign_ending", "")).is_empty():
		for key in global_writes:
			if key in ["campaign_ending", "vital_boss_outcome", "vital_neutral_choice", "game_complete"] or String(key).begins_with("vital_consent_") or String(key).ends_with("_boss_outcome") or String(key).ends_with("_boss_complete"):
				if global_writes[key] != _globals.get(key): return false
	if not player_writes.is_empty() and not _players.has(player_id): return false
	if not _valid_updates(global_writes, _globals) or not _valid_updates(player_writes, _players.get(player_id, {})): return false
	var next_globals := _globals.duplicate(true)
	var next_players := _players.duplicate(true)
	for key in global_writes: next_globals[key] = _normalize(global_writes[key])
	for key in player_writes: next_players[player_id][key] = _normalize(player_writes[key])
	if next_globals == _globals and next_players == _players: return true
	_replace(next_globals, next_players, _revision + 1)
	_broadcast()
	return true

func dialogue_context(player_id: String) -> Dictionary:
	var result := get_globals()
	for key in _globals: result["global." + key] = _globals[key]
	for key in get_player_variables(player_id): result["player." + key] = get_player(player_id, key)
	return result

func check_condition(condition: Dictionary, player_id: String = "", player_count: int = -1) -> bool:
	if not DialogueDefinition.valid_condition(condition): return false
	if player_count < 0: player_count = maxi(1, NetworkManager.get_loaded_peers().size())
	return DialogueDefinition.matches(condition, dialogue_context(player_id), player_count)

func apply_dialogue_writes(writes: Dictionary, player_id: String) -> bool:
	var global_writes: Dictionary = {}
	var player_writes: Dictionary = {}
	for key in writes:
		if String(key).begins_with("player."): player_writes[String(key).trim_prefix("player.")] = writes[key]
		else: global_writes[String(key).trim_prefix("global.")] = writes[key]
	return update_variables(global_writes, player_writes, player_id)

func _ensure_roster() -> void:
	if not is_authoritative(): return
	var identities: Array[String] = []
	if not NetworkManager.is_session_active(): identities.append("offline_local")
	else:
		for player in NetworkManager.players:
			if player.is_registered and not player.player_id.is_empty(): identities.append(player.player_id)
	var next := _players.duplicate(true)
	for identity in identities:
		if not next.has(identity): next[identity] = PLAYER_DEFAULTS.duplicate()
	if next != _players:
		_replace(_globals.duplicate(), next, _revision + 1)
		_broadcast()

func _replace(globals: Dictionary, players: Dictionary, revision: int) -> void:
	# Repair old saves whose chapter opening ran without updating its numeric value.
	for chapter in range(2,6):
		if globals.get("chapter_%d_started" % chapter,false): globals["chapter"]=maxi(int(globals.get("chapter",1)),chapter)
	var classification := CampaignRoutes.classify(globals)
	globals["campaign_route"] = classification.route
	globals["killed_boss_count"] = classification.killed
	var previous_globals := _globals
	var previous_players := _players
	_globals = globals
	_players = players
	_revision = revision
	# Install the complete batch before emitting, so listeners see coherent state.
	_emit_changes("global", "", previous_globals, _globals)
	var identities := previous_players.keys()
	for identity in _players:
		if identity not in identities: identities.append(identity)
	for identity in identities: _emit_changes("player", identity, previous_players.get(identity, {}), _players.get(identity, {}))
	state_changed.emit(_revision)

func _emit_changes(scope: String, identity: String, before: Dictionary, after: Dictionary) -> void:
	var keys := before.keys()
	for key in after:
		if key not in keys: keys.append(key)
	for key in keys:
		if before.get(key) != after.get(key): variable_changed.emit(scope, key, before.get(key), after.get(key), identity)

func _broadcast() -> void:
	if NetworkManager.is_session_active() and multiplayer.is_server() and not NetworkManager.is_disconnecting:
		for peer_id in multiplayer.get_peers(): _send_to_peer(peer_id)

func _send_to_peer(peer_id: int) -> void:
	if multiplayer.is_server() and peer_id != 1 and not NetworkManager.is_disconnecting:
		# Keep individual Echo answers in the host save, but deliver only one's own.
		var visible_players := _players.duplicate(true)
		var recipient := player_id_for_peer(peer_id)
		for identity in visible_players:
			if identity != recipient:
				visible_players[identity].erase("arrival_echo_choice")
				visible_players[identity].erase("first_beat_first_impression")
		_receive_story.rpc_id(peer_id, _revision, _globals, visible_players)

@rpc("authority", "call_remote", "reliable")
func _receive_story(revision: int, globals: Dictionary, players: Dictionary) -> void:
	if is_authoritative() or revision <= _received_revision: return
	_received_revision = revision
	_replace(globals.duplicate(true), players.duplicate(true), revision)
func restore_snapshot(saved: Dictionary) -> bool:
	if not is_authoritative():
		return false

	if NetworkManager.is_disconnecting:
		return false

	var saved_globals = saved.get("global", {})
	var saved_players = saved.get("players", {})

	if not saved_globals is Dictionary:
		return false

	if not saved_players is Dictionary:
		return false

	if not saved.has("global") or not saved.has("players"): return false
	# Start from the CURRENT defaults.
	# This means new flags added in future versions
	# automatically receive their default value.
	var next_globals := GLOBAL_DEFAULTS.duplicate(true)

	for key in saved_globals:
		if not key is String:
			continue

		# Ignore obsolete/unknown variables.
		if not next_globals.has(key):
			continue

		if not _valid_value(saved_globals[key]):
			continue
		var value = _normalize(saved_globals[key])

		if typeof(value) != typeof(next_globals[key]):
			continue

		next_globals[key] = value


	var next_players: Dictionary = {}

	for player_id in saved_players:
		if not player_id is String:
			continue

		if String(player_id).is_empty():
			continue

		var saved_values = saved_players[player_id]

		if not saved_values is Dictionary:
			continue

		var values := PLAYER_DEFAULTS.duplicate(true)

		for key in saved_values:
			if not key is String:
				continue

			if not values.has(key):
				continue

			if not _valid_value(saved_values[key]):
				continue
			var value = _normalize(saved_values[key])

			if typeof(value) != typeof(values[key]):
				continue

			values[key] = value

		next_players[player_id] = values

	if next_globals.get("game_complete",false) and not preload("res://scripts/story/campaign_ending_resolver.gd").valid_saved(next_globals): return false
	_replace(
		next_globals,
		next_players,
		_revision + 1
	)

	# Add currently connected players if the save
	# doesn't already contain them.
	_ensure_roster()

	# Host distributes the restored story state
	# to connected clients.
	_broadcast()

	return true
func reset_campaign() -> void:
	_received_revision = -1
	var players: Dictionary = {}
	if not NetworkManager.is_session_active(): players["offline_local"] = PLAYER_DEFAULTS.duplicate()
	_replace(GLOBAL_DEFAULTS.duplicate(), players, _revision + 1)
	_ensure_roster()
	_broadcast()
	campaign_reset.emit()
