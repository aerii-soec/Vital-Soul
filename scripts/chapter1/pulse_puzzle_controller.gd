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
func _ready() -> void:
	_timer = Timer.new()
	_timer.one_shot = true
	add_child(_timer)
	_timer.timeout.connect(_signal_tick)
	StoryManager.state_changed.connect(_refresh)
	if definition.kind == PulsePuzzleDefinition.Kind.ONE_MANY: NetworkManager.roster_changed.connect(_roster_changed)
	_last_done = bool(StoryManager.get_global(definition.completion_key, false))
	if definition.kind == PulsePuzzleDefinition.Kind.CALIBRATION:
		for index in range(3):
			var background := Line2D.new()
			background.position = Vector2(124 + index * 140, 166)
			background.points = PackedVector2Array([Vector2.ZERO, Vector2(84,0)])
			background.width = 6
			background.default_color = Color("333b46")
			background.z_index = 6
			add_child(background)
			var gauge := Line2D.new()
			gauge.name = "Gauge%d" % index
			gauge.position = background.position
			gauge.width = 4
			gauge.z_index = 7
			add_child(gauge)
			var mark := Line2D.new()
			mark.position = background.position + Vector2(definition.target[index] * 7,0)
			mark.points = PackedVector2Array([Vector2(0,-7),Vector2(0,7)])
			mark.width = 2
			mark.default_color = Color("ebe2bd")
			mark.z_index = 8
			add_child(mark)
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
			return InteractionResult.accepted("Reference sequence replaying. Watch indicators Aâ€“D.")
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
	if done and not _last_done: AudioManager.play_event(&"pulse_hum")
	_last_done = done
	if definition.kind == PulsePuzzleDefinition.Kind.SIGNAL:
		var light := int(StoryManager.get_global(definition.signal_light_key, -1))
		if light >= 0 and light != _last_light: AudioManager.play_event(&"pulse_hum")
		_last_light = light
	if definition.kind == PulsePuzzleDefinition.Kind.CALIBRATION:
		var gauges := [2 * values[0] + values[2], 2 * values[1], 2 * values[2] + values[0]]
		for index in range(3):
			var gauge := get_node("Gauge%d" % index) as Line2D
			gauge.points = PackedVector2Array([Vector2.ZERO, Vector2(clampi(gauges[index],0,12) * 7,0)])
			gauge.default_color = Color("80d0bf") if gauges[index] == definition.target[index] else Color("bfaa77")
	$Instructions.text = definition.instructions
	$Status.text = "ROUTE ACCEPTED / RESONANCE OFFSET DETECTED" if done and definition.kind == 0 else "SIGNAL CALIBRATED" if done and definition.kind == 1 else "CALIBRATION COMPLETE\nSOURCE COUNT: VARIABLE / SIGNATURES: MULTIPLE\nEXPECTED RELATIONSHIP: ERROR" if done else "PULSE ROUTE: INCOMPLETE" if definition.kind == 0 else "REFERENCE SCAN â€” ROUND %d/3 Â· INPUT %d" % [clampi(values[0] + 1, 1, 3), values[1]] if definition.kind == 1 else "ALIGN ALL THREE TARGET GAUGES"
	if done and not definition.completed_text.is_empty(): $Status.text = definition.completed_text
	elif not done and not definition.incomplete_text.is_empty(): $Status.text = definition.incomplete_text
	if definition.kind == PulsePuzzleDefinition.Kind.ECHO_BRIDGE and not done:
		$Status.text = "ECHO SETTLING / TRIM MAY BE ADJUSTED" if int(StoryManager.get_global(definition.auxiliary_keys[0],-1)) >= 0 else definition.incomplete_text
	if definition.kind == PulsePuzzleDefinition.Kind.SHARED_RESONANCE and not done:
		$Status.text = definition.incomplete_text + "\nSTORED PARTY SAMPLE: %d SOURCE(S)" % int(StoryManager.get_global(definition.auxiliary_keys[3],0))
	if definition.kind == PulsePuzzleDefinition.Kind.ONE_MANY and not done:
		var recorded := 0
		for peer_id in _party_peers():
			if StoryManager.get_player(StoryManager.player_id_for_peer(peer_id),"jhanell_individual_echo",false): recorded += 1
		$Status.text = definition.incomplete_text + "\nINDIVIDUAL ECHOES: %d / %d" % [recorded,_party_peers().size()]
	for control in get_children():
		if not control is Interactable or control.operation != 0: continue
		var index: int = control.channel
		var text: String
		if definition.kind == 0:
			text = "%s\n%s" % [["RELAY A", "RELAY B", "RELAY C"][index], ["OFF", "SOUTH", "EAST"][posmod(values[index], 3)]]
		elif definition.kind == 1:
			text = "%s\n%s" % [["A", "B", "C", "D"][index], "SCAN" if StoryManager.get_global(definition.signal_light_key, -1) == index else "READY"]
		else:
			var gauges := [2 * values[0] + values[2], 2 * values[1], 2 * values[2] + values[0]]
			text = "%s\n%d / TARGET %d" % [["FREQUENCY", "AMPLITUDE", "PHASE"][index], gauges[index], definition.target[index]]
		if definition.control_labels.size() > index and definition.value_labels.size() > values[index]:
			text = "%s\n%s" % [definition.control_labels[index],definition.value_labels[values[index]]]
		control.get_node("Label").text = text
		control.get_node("Indicator").modulate = Color("80d0bf") if done or (definition.kind == 1 and StoryManager.get_global(definition.signal_light_key, -1) == index) else Color("bfaa77")
	queue_redraw()
func _draw() -> void:
	if definition == null: return
	if definition.kind == PulsePuzzleDefinition.Kind.ROOT_CONNECTIONS:
		var values := _values()
		for index in range(3):
			if values[index] == 0: continue
			var origin := Vector2(170 + index * 140,184)
			var target := Vector2(170 + (values[index] + 1) % 3 * 140,142)
			draw_line(origin,target,Color("87bba1") if values[index] == definition.target[index] else Color("776955"),2)
		return
	if definition.kind != PulsePuzzleDefinition.Kind.ROUTING: return
	var values := _values()
	var powered := true
	draw_line(Vector2(100,195),Vector2(170,195),Color("80d0bf"),3)
	var paths := [PackedVector2Array([Vector2(170,195),Vector2(310,195)]),PackedVector2Array([Vector2(310,195),Vector2(310,235),Vector2(450,235)]),PackedVector2Array([Vector2(450,235),Vector2(520,235),Vector2(520,175),Vector2(568,175)])]
	for index in range(3):
		powered = powered and values[index] == definition.target[index]
		draw_polyline(paths[index],Color("80d0bf") if powered else Color("5e6570"),3)
		if values[index] != definition.target[index] and values[index] != 0:
			var origin := Vector2(170 + index * 140,235 if index == 2 else 195)
			draw_line(origin, origin + (Vector2(0,35) if values[index] == 1 else Vector2(45,0)),Color("bfaa77"),3)
