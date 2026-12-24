class_name PulsePuzzleController
extends Node2D
## Host serializes puzzle operations through existing Interactable transactions.
@export var definition: PulsePuzzleDefinition
var _timer: Timer
var _playing := false
var _play_index := 0
var _dark := false
var _last_signal_time := -1000
var _last_done := false
var _last_light := -1
var _view := preload("res://scripts/world/pulse_presentation.gd").new()

func _ready() -> void:
	_timer = Timer.new()
	_timer.one_shot = true
	add_child(_timer)
	_timer.timeout.connect(_signal_tick)
	StoryManager.state_changed.connect(_refresh)
	if definition.kind == PulsePuzzleDefinition.Kind.ONE_MANY: NetworkManager.roster_changed.connect(_roster_changed)
	_last_done = bool(StoryManager.get_global(definition.completion_key, false))
	_view.prepare(self, definition)
	_refresh(0)
	_recover.call_deferred()
func _recover() -> void:
	if not is_inside_tree() or not StoryManager.is_authoritative(): return
	if definition.kind == PulsePuzzleDefinition.Kind.ECHO_BRIDGE and int(StoryManager.get_global(definition.auxiliary_keys[0],-1)) >= 0: _timer.start(2.0)
	if definition.kind == PulsePuzzleDefinition.Kind.SIGNAL:
		StoryManager.set_global(definition.signal_light_key, -1)
func _values() -> Array[int]:
	var result: Array[int] = []
	for key in definition.state_keys: result.append(int(StoryManager.get_global(key, 0)))
	return result
func _sequence(round_index: int) -> PackedInt32Array:
	return definition.sequences[clampi(round_index, 0, definition.sequences.size() - 1)]
func operate(operation: int, channel: int, player_id: String = "") -> InteractionResult:
	if not StoryManager.is_authoritative(): return InteractionResult.rejected()
	if StoryManager.get_global(definition.completion_key, false):
		return InteractionResult.accepted("System already stable. The route remains open.")
	var values := _values()
	var changes := {}
	if operation == 2:
		_timer.stop()
		_playing = false
		for key in definition.state_keys: changes[key] = 0
		for key in definition.auxiliary_keys: changes[key] = "" if StoryManager.get_global(key) is String else -1 if definition.kind == PulsePuzzleDefinition.Kind.ECHO_BRIDGE else 0
		if not definition.signal_light_key.is_empty(): changes[definition.signal_light_key] = -1
		if definition.kind == PulsePuzzleDefinition.Kind.ONE_MANY:
			for peer_id in _party_peers(): StoryManager.set_player(StoryManager.player_id_for_peer(peer_id),"jhanell_individual_echo",false)
		StoryManager.update_variables(changes)
		return InteractionResult.accepted("Local panel reset. Completed systems elsewhere are unchanged.")
	if definition.kind == PulsePuzzleDefinition.Kind.SIGNAL:
		if operation == 1:
			if _playing: return InteractionResult.rejected("Reference already replaying.")
			_replay()
			return InteractionResult.accepted("Reference sequence replaying. Watch indicators A to D.")
		if _playing: return InteractionResult.rejected("Wait for the reference scan to finish.")
		var now := Time.get_ticks_msec()
		if now - _last_signal_time < 180: return InteractionResult.rejected("Signal still settling.")
		_last_signal_time = now
		var round_index := clampi(values[0], 0, definition.sequences.size() - 1)
		var sequence := _sequence(round_index)
		var progress := clampi(values[1], 0, sequence.size() - 1)
		if channel != sequence[progress]:
			StoryManager.set_global(definition.state_keys[1], 0)
			_replay()
			return InteractionResult.accepted("Mismatch. Replaying this round; earlier rounds are retained.")
		progress += 1
		if progress == sequence.size():
			changes[definition.state_keys[0]] = round_index + 1
			changes[definition.state_keys[1]] = 0
			changes[definition.completion_key] = round_index + 1 == definition.sequences.size()
		else: changes[definition.state_keys[1]] = progress
		StoryManager.update_variables(changes)
		if progress == sequence.size() and round_index + 1 < definition.sequences.size(): _replay()
		return InteractionResult.accepted("Signal accepted.")
	if channel < 0 or channel >= values.size(): return InteractionResult.rejected()
	var modulus := definition.cycle_size if definition.cycle_size > 0 else 3 if definition.kind in [PulsePuzzleDefinition.Kind.ROUTING,PulsePuzzleDefinition.Kind.LAYER_MIX] else 4 if definition.kind == PulsePuzzleDefinition.Kind.BEAT_ALIGNMENT else 5
	if definition.kind == PulsePuzzleDefinition.Kind.ECHO_BRIDGE:
		if channel == 1: return InteractionResult.accepted("The mirrored receiver answers the left node after two seconds. Adjust the trim separately.")
		if channel == 0 and int(StoryManager.get_global(definition.auxiliary_keys[0],-1)) >= 0: return InteractionResult.rejected("Echo settling. The trim remains available.")
	var advance := mini(2,maxi(1,NetworkManager.get_loaded_peers().size())) if definition.kind in [PulsePuzzleDefinition.Kind.SHARED_RESONANCE,PulsePuzzleDefinition.Kind.ONE_MANY] and channel == 1 else 1
	values[channel] = posmod(values[channel] + advance, modulus)
	if definition.kind == PulsePuzzleDefinition.Kind.LINKED_NODES: values[(channel + 1) % 3] = posmod(values[(channel + 1) % 3] + 1,modulus)
	if definition.kind == PulsePuzzleDefinition.Kind.ECHO_BRIDGE and channel == 0:
		changes[definition.auxiliary_keys[0]] = values[0]
		_timer.start(2.0)
	if definition.kind in [PulsePuzzleDefinition.Kind.SHARED_RESONANCE,PulsePuzzleDefinition.Kind.ONE_MANY]:
		changes[definition.auxiliary_keys[channel]] = player_id
		changes[definition.auxiliary_keys[3]] = maxi(1,NetworkManager.get_loaded_peers().size())
	for index in range(values.size()): changes[definition.state_keys[index]] = values[index]
	var gauges := Vector3i(values[0], values[1], values[2])
	if definition.kind == PulsePuzzleDefinition.Kind.CALIBRATION:
		gauges = Vector3i(2 * values[0] + values[2], 2 * values[1], 2 * values[2] + values[0])
	var stable := gauges == definition.target and (definition.kind != PulsePuzzleDefinition.Kind.ECHO_BRIDGE or int(changes.get(definition.auxiliary_keys[0],StoryManager.get_global(definition.auxiliary_keys[0],-1))) < 0)
	var player_writes := {"jhanell_individual_echo":true} if definition.kind == PulsePuzzleDefinition.Kind.ONE_MANY and channel in [0,2] else {}
	if definition.kind == PulsePuzzleDefinition.Kind.ONE_MANY: stable = stable and _party_echoes_ready(player_id if not player_writes.is_empty() else "")
	changes[definition.completion_key] = stable
	StoryManager.update_variables(changes,player_writes,player_id)
	if not definition.completed_text.is_empty() and stable: return InteractionResult.accepted(definition.completed_text)
	if definition.kind == PulsePuzzleDefinition.Kind.LAYER_MIX: return InteractionResult.accepted("DISTORTION / Read the layer recipe. No harm done.")
	return InteractionResult.accepted("Route accepted. Resonance offset detected." if gauges == definition.target and definition.kind == PulsePuzzleDefinition.Kind.ROUTING else "Calibration complete. Signatures: multiple. Expected relationship: error." if gauges == definition.target else "Setting accepted. Check the indicator and target marks.")
func _party_peers() -> Array[int]:
	var peers: Array[int] = []
	peers.assign(NetworkManager.get_loaded_peers())
	if peers.is_empty(): peers.append(1)
	return peers
func _party_echoes_ready(incoming: String = "") -> bool:
	for peer_id in _party_peers():
		var identity := StoryManager.player_id_for_peer(peer_id)
		if identity != incoming and not StoryManager.get_player(identity,"jhanell_individual_echo",false): return false
	return true
func _roster_changed(_count: int) -> void:
	if not is_inside_tree() or not StoryManager.is_authoritative(): return
	var values := _values()
	if not StoryManager.get_global(definition.completion_key,false) and Vector3i(values[0],values[1],values[2]) == definition.target and _party_echoes_ready(): StoryManager.set_global(definition.completion_key,true)
	_refresh(0)
func _replay() -> void:
	StoryManager.set_global(definition.state_keys[1], 0)
	_play_index = 0
	_dark = false
	_playing = true
	_signal_tick()
func _signal_tick() -> void:
	if definition.kind == PulsePuzzleDefinition.Kind.ECHO_BRIDGE:
		if not is_inside_tree() or not StoryManager.is_authoritative(): return
		var pending := int(StoryManager.get_global(definition.auxiliary_keys[0],-1))
		if pending < 0: return
		var values := _values()
		values[1] = pending
		StoryManager.update_variables({definition.state_keys[1]:pending,definition.auxiliary_keys[0]:-1,definition.completion_key:Vector3i(values[0],values[1],values[2]) == definition.target})
		return
	if not is_inside_tree() or not StoryManager.is_authoritative() or not _playing: return
	var sequence := _sequence(_values()[0])
	if _dark:
		StoryManager.set_global(definition.signal_light_key, -1)
		_play_index += 1
		_dark = false
		_timer.start(0.35)
	elif _play_index < sequence.size():
		StoryManager.set_global(definition.signal_light_key, int(sequence[_play_index]))
		_dark = true
		_timer.start(0.75)
	else:
		_playing = false
		StoryManager.set_global(definition.signal_light_key, -1)
func _refresh(_revision: int) -> void:
	if not is_node_ready(): return
	var done := bool(StoryManager.get_global(definition.completion_key, false))
	var values := _values()
	if done and not _last_done: AudioManager.play_event(&"world_puzzle")
	_last_done = done
	if definition.kind == PulsePuzzleDefinition.Kind.SIGNAL:
		var light := int(StoryManager.get_global(definition.signal_light_key, -1))
		if light >= 0 and light != _last_light: AudioManager.play_event(&"pulse_hum")
		_last_light = light
	_view.display(values, done, _last_light, _status(values, done))


func _status(values: Array[int], done: bool) -> String:
	if done:
		if not definition.completed_text.is_empty():
			return definition.completed_text
		match definition.kind:
			PulsePuzzleDefinition.Kind.ROUTING:
				return "ROUTE ACCEPTED / RESONANCE OFFSET DETECTED"
			PulsePuzzleDefinition.Kind.SIGNAL:
				return "SIGNAL CALIBRATED"
			_:
				return "CALIBRATION COMPLETE\nSOURCE COUNT: VARIABLE / SIGNATURES: MULTIPLE\nEXPECTED RELATIONSHIP: ERROR"
	match definition.kind:
		PulsePuzzleDefinition.Kind.ROUTING:
			return "PULSE ROUTE: INCOMPLETE"
		PulsePuzzleDefinition.Kind.SIGNAL:
			var rounds := definition.sequences.size()
			return "REFERENCE SCAN / ROUND %d OF %d / INPUT %d" % [clampi(values[0] + 1, 1, rounds), rounds, values[1]]
		PulsePuzzleDefinition.Kind.CALIBRATION:
			if definition.incomplete_text.is_empty():
				return "ALIGN ALL THREE TARGET GAUGES"
	if definition.kind == PulsePuzzleDefinition.Kind.ECHO_BRIDGE:
		return "ECHO SETTLING / TRIM MAY BE ADJUSTED" if int(StoryManager.get_global(definition.auxiliary_keys[0],-1)) >= 0 else definition.incomplete_text
	if definition.kind == PulsePuzzleDefinition.Kind.SHARED_RESONANCE:
		return definition.incomplete_text + "\nSTORED PARTY SAMPLE: %d SOURCE(S)" % int(StoryManager.get_global(definition.auxiliary_keys[3],0))
	if definition.kind == PulsePuzzleDefinition.Kind.ONE_MANY:
		var recorded := 0
		for peer_id in _party_peers():
			if StoryManager.get_player(StoryManager.player_id_for_peer(peer_id),"jhanell_individual_echo",false): recorded += 1
		return definition.incomplete_text + "\nINDIVIDUAL ECHOES: %d / %d" % [recorded,_party_peers().size()]
	return definition.incomplete_text
