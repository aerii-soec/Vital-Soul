extends Node

func is_choice_active() -> bool:
	# Host sees pending individual choices even when their UI targets a client.
	return not _active.is_empty() if is_host() else bool(_remote_view.get("active", false))

signal presentation_changed(view: Dictionary)

signal choice_resolved(
	choice_id: String,
	mode: String,
	result: String,
	player_id: String
)

enum Mode {
	INDIVIDUAL,
	MAJORITY,
	UNANIMOUS
}

var _active: Dictionary = {}

var _remote_view: Dictionary = {
	"active": false
}

var _serial: int = 0
var _received_serial: int = -1
var _local_was_active: bool = false
var _input_block_until: int = -1
var _wait_for_release: bool = false

# Used only by our Step 13 test sequence.
var _test_running: bool = false
var _test_target_peer: int = 1


func _ready() -> void:
	NetworkManager.peer_world_ready.connect(_send_current_choice)
	NetworkManager.session_started.connect(reset)

	NetworkManager.session_ended.connect(
		func(_reason: String) -> void:
			reset()
	)

	multiplayer.peer_disconnected.connect(
		_on_peer_left
	)

	DialogueManager.event_requested.connect(
		_on_dialogue_event
	)


# --------------------------------------------------
# BASIC STATE
# --------------------------------------------------

func is_host() -> bool:
	return (
		not NetworkManager.is_session_active()
		or multiplayer.is_server()
	)


func current_view() -> Dictionary:
	if is_host():
		return _view_for_peer(
			multiplayer.get_unique_id()
		)

	return _remote_view.duplicate(true)


func blocks_player_input() -> bool:
	if current_view().get("active", false) or Engine.get_physics_frames() <= _input_block_until: return true
	if _wait_for_release:
		for action in ["interact", "action", "ui_accept", "cancel", "pause", "move_up", "move_down", "move_left", "move_right"]:
			if Input.is_action_pressed(action): return true
		_wait_for_release = false
	return false


func is_peer_blocked(peer_id: int) -> bool:
	if _active.is_empty():
		return false

	var eligible: Array = _active.get(
		"eligible_peers",
		[]
	)

	return peer_id in eligible


func _party_peers() -> Array[int]:
	if not NetworkManager.is_session_active():
		return [1]

	var result: Array[int] = []

	for peer_id in NetworkManager.get_loaded_peers():
		result.append(int(peer_id))

	return result


# --------------------------------------------------
# START CHOICES
# --------------------------------------------------

func start_individual(
	choice_id: String,
	target_peer: int,
	prompt: String,
	options: Array,
	player_story_key: String
) -> bool:
	if not is_host():
		return false

	if not _active.is_empty():
		return false

	var peers := _party_peers()

	if target_peer not in peers:
		return false

	return _begin_choice(
		choice_id,
		Mode.INDIVIDUAL,
		prompt,
		options,
		[target_peer],
		target_peer,
		player_story_key
	)


func start_majority(
	choice_id: String,
	prompt: String,
	options: Array,
	global_story_key: String
) -> bool:
	if not is_host():
		return false

	if not _active.is_empty():
		return false

	var peers := _party_peers()

	if peers.is_empty():
		return false

	return _begin_choice(
		choice_id,
		Mode.MAJORITY,
		prompt,
		options,
		peers,
		-1,
		global_story_key
	)


func start_unanimous(
	choice_id: String,
	prompt: String,
	options: Array,
	global_story_key: String
) -> bool:
	if not is_host():
		return false

	if not _active.is_empty():
		return false

	var peers := _party_peers()

	if peers.is_empty():
		return false

	return _begin_choice(
		choice_id,
		Mode.UNANIMOUS,
		prompt,
		options,
		peers,
		-1,
		global_story_key
	)


# A veto-capable use of the existing unanimous choice transport/UI. The ordinary
# unanimous mode keeps its existing retry behavior for all other conversations.
var _consent_result: Dictionary = {}
func consent_result() -> Dictionary: return _consent_result.duplicate(true)
func start_identity_consent(choice_id: String, owners: Dictionary) -> bool:
	if not is_host() or not _active.is_empty(): return false
	var peers: Array = []
	for slot in owners:
		var peer := int(owners[slot].peer)
		if peer not in _party_peers(): return false # Original ownership cannot be reassigned.
		peers.append(peer)
	if peers.is_empty(): return false
	_consent_result.clear()
	if not _begin_choice(choice_id, Mode.UNANIMOUS, "BECOME VITAL? Everyone must agree. One refusal means REMAIN FOUR.", [{"id":"become","text":"YES - become Vital; give up my separate life"},{"id":"remain","text":"NO - remain four; keep my own identity"}], peers, -1, "vital_neutral_choice"): return false
	_active["identity_owners"] = owners.duplicate(true)
	_publish()
	return true
func _identity_statuses() -> Array[Dictionary]:
	var statuses: Array[Dictionary] = []
	var owners: Dictionary = _active.identity_owners
	var votes: Dictionary = _active.votes
	for slot in range(4):
		var owner: Dictionary = owners.get(slot, {})
		var label: String = PlayableCharacters.IDS[slot].capitalize()
		var answer := "Echo - follows the agreed choice"
		if not owner.is_empty():
			var record := NetworkManager.get_player(int(owner.peer))
			if record != null and record.display_name != label: label += " / " + record.display_name
			var vote := String(votes.get(str(owner.peer), ""))
			answer = "YES" if vote == "become" else "NO" if vote == "remain" else "Waiting..."
		statuses.append({"name":label,"answer":answer,"voted":not owner.is_empty() and votes.has(str(owner.peer))})
	return statuses
func _capture_consent(result: String) -> void:
	_consent_result = {"result":result,"owners":_active.identity_owners.duplicate(true),"votes":_active.votes.duplicate(true)}

func _begin_choice(
	choice_id: String,
	mode: Mode,
	prompt: String,
	options: Array,
	eligible_peers: Array,
	target_peer: int,
	write_key: String
) -> bool:
	if choice_id.is_empty():
		return false

	if prompt.is_empty():
		return false

	if write_key.is_empty():
		return false

	var cleaned_options: Array[Dictionary] = []
	var used_ids: Array[String] = []

	for raw in options:
		if not raw is Dictionary:
			return false

		var option_id := String(
			raw.get("id", "")
		)

		var option_text := String(
			raw.get("text", "")
		)

		if (
			option_id.is_empty()
			or option_text.is_empty()
			or option_id in used_ids
		):
			return false

		used_ids.append(option_id)

		cleaned_options.append({
			"id": option_id,
			"text": option_text
		})

	if cleaned_options.size() < 2:
		return false

	_active = {
		"choice_id": choice_id,
		"mode": int(mode),
		"prompt": prompt,
		"options": cleaned_options,
		"eligible_peers": eligible_peers.duplicate(),
		"target_peer": target_peer,
		"write_key": write_key,
		"votes": {},
		"round": 1,
		"status": ""
	}

	_publish()

	return true


# --------------------------------------------------
# PLAYER SUBMISSION
# --------------------------------------------------

func submit(option_id: String) -> void:
	var view := current_view()

	if not view.get("active", false):
		return

	if not view.get("can_vote", false):
		return

	var choice_id := String(
		view.get("choice_id", "")
	)

	var round := int(
		view.get("round", 0)
	)

	if is_host():
		_accept_vote(
			1,
			choice_id,
			round,
			option_id
		)
	else:
		_submit_vote.rpc_id(
			1,
			choice_id,
			round,
			option_id
		)


@rpc("any_peer", "call_remote", "reliable")
func _submit_vote(
	choice_id: String,
	round: int,
	option_id: String
) -> void:
	if not multiplayer.is_server():
		return

	_accept_vote(
		multiplayer.get_remote_sender_id(),
		choice_id,
		round,
		option_id
	)


func _accept_vote(
	peer_id: int,
	choice_id: String,
	round: int,
	option_id: String
) -> void:
	if not is_host():
		return

	if _active.is_empty():
		return

	if (
		String(_active.get("choice_id", ""))
		!= choice_id
	):
		return

	if int(_active.get("round", 0)) != round:
		return

	var eligible: Array = _active.get(
		"eligible_peers",
		[]
	)

	if peer_id not in eligible:
		return

	if not _option_exists(option_id):
		return

	var votes: Dictionary = _active.get(
		"votes",
		{}
	)

	var peer_key := str(peer_id)

	# One vote per player per round.
	if votes.has(peer_key):
		return

	votes[peer_key] = option_id

	_active["votes"] = votes

	_evaluate_choice()


func _option_exists(option_id: String) -> bool:
	for option in _active.get("options", []):
		if String(option.get("id", "")) == option_id:
			return true

	return false


# --------------------------------------------------
# EVALUATION
# --------------------------------------------------

func _evaluate_choice() -> void:
	if _active.is_empty():
		return

	var mode := int(
		_active.get("mode", -1)
	)

	match mode:
		Mode.INDIVIDUAL:
			_evaluate_individual()

		Mode.MAJORITY:
			_evaluate_majority()

		Mode.UNANIMOUS:
			_evaluate_unanimous()


func _evaluate_individual() -> void:
	var votes: Dictionary = _active.get(
		"votes",
		{}
	)

	if votes.is_empty():
		_publish()
		return

	var result := String(
		votes.values()[0]
	)

	_resolve(result)


func _evaluate_majority() -> void:
	var votes: Dictionary = _active.get(
		"votes",
		{}
	)

	var eligible: Array = _active.get(
		"eligible_peers",
		[]
	)

	var player_count := eligible.size()

	if player_count <= 0:
		_cancel_choice()
		return

	var counts: Dictionary = {}

	for option_id in votes.values():
		var key := String(option_id)

		counts[key] = (
			int(counts.get(key, 0)) + 1
		)

	# A strict majority means more than half.
	for option_id in counts:
		if (
			int(counts[option_id])
			> player_count / 2.0
		):
			_resolve(String(option_id))
			return

	# Still waiting for players.
	if votes.size() < player_count:
		_publish()
		return

	# Everybody voted but nobody got a majority.
	var highest := 0
	var leaders: Array[String] = []

	for option_id in counts:
		var amount := int(
			counts[option_id]
		)

		if amount > highest:
			highest = amount
			leaders = [String(option_id)]

		elif amount == highest:
			leaders.append(
				String(option_id)
			)

	if leaders.size() > 1:
		_active["status"] = (
			"Tie — vote again."
		)
	else:
		_active["status"] = (
			"No majority — vote again."
		)

	_active["votes"] = {}
	_active["round"] = (
		int(_active.get("round", 1)) + 1
	)

	_publish()


func _evaluate_unanimous() -> void:
	if _active.has("identity_owners"):
		var answers: Dictionary = _active.votes
		if "remain" in answers.values():
			_capture_consent("remain")
			_resolve("remain")
		elif answers.size() == _active.eligible_peers.size():
			_capture_consent("become")
			_resolve("become")
		else: _publish()
		return
	var votes: Dictionary = _active.get(
		"votes",
		{}
	)

	var eligible: Array = _active.get(
		"eligible_peers",
		[]
	)

	if votes.size() < eligible.size():
		_publish()
		return

	if votes.is_empty():
		_publish()
		return

	var values := votes.values()
	var first := String(values[0])

	for value in values:
		if String(value) != first:
			_active["status"] = (
				"Not unanimous — vote again."
			)

			_active["votes"] = {}

			_active["round"] = (
				int(
					_active.get(
						"round",
						1
					)
				) + 1
			)

			_publish()
			return

	_resolve(first)


# --------------------------------------------------
# RESOLUTION + STORY MANAGER
# --------------------------------------------------

func _resolve(option_id: String) -> void:
	if _active.is_empty():
		return

	var choice_id := String(
		_active.get("choice_id", "")
	)

	var mode := int(
		_active.get("mode", -1)
	)

	var write_key := String(
		_active.get("write_key", "")
	)

	var player_id := ""
	var saved := false

	if mode == Mode.INDIVIDUAL:
		var target_peer := int(
			_active.get(
				"target_peer",
				-1
			)
		)

		player_id = (
			StoryManager.player_id_for_peer(
				target_peer
			)
		)

		if not player_id.is_empty():
			saved = StoryManager.set_player(
				player_id,
				write_key,
				option_id
			)

	else:
		saved = StoryManager.set_global(
			write_key,
			option_id
		)

	if not saved:
		_active["status"] = (
			"Could not save the choice."
		)

		_publish()
		return

	var mode_name := _mode_name(mode)

	_active = {}

	_publish()

	choice_resolved.emit(
		choice_id,
		mode_name,
		option_id,
		player_id
	)

	_continue_test_sequence.call_deferred(
		choice_id
	)


func _cancel_choice() -> void:
	_active = {}
	_publish()


func _mode_name(mode: int) -> String:
	match mode:
		Mode.INDIVIDUAL:
			return "individual"

		Mode.MAJORITY:
			return "majority"

		Mode.UNANIMOUS:
			return "unanimous"

	return "unknown"


# --------------------------------------------------
# DISCONNECT HANDLING
# --------------------------------------------------

func _on_peer_left(peer_id: int) -> void:
	if not is_host():
		return

	if _active.is_empty():
		return

	var eligible: Array = _active.get(
		"eligible_peers",
		[]
	)

	if peer_id not in eligible:
		return

	var mode := int(
		_active.get("mode", -1)
	)

	if _active.has("identity_owners"):
		_active.votes[str(peer_id)] = "remain"
		_capture_consent("remain")
		_resolve("remain")
		return
	# If the target of a private choice leaves,
	# that choice cannot continue.
	if mode == Mode.INDIVIDUAL:
		if (
			int(
				_active.get(
					"target_peer",
					-1
				)
			)
			== peer_id
		):
			_cancel_choice()
			return

	eligible.erase(peer_id)

	_active["eligible_peers"] = eligible

	var votes: Dictionary = _active.get(
		"votes",
		{}
	)

	votes.erase(str(peer_id))

	_active["votes"] = votes

	if eligible.is_empty():
		_cancel_choice()
		return

	# Recalculate using only players who
	# are still participating.
	_evaluate_choice()


# --------------------------------------------------
# NETWORK PRESENTATION
# --------------------------------------------------

func _publish() -> void:
	if not is_host():
		return

	_serial += 1

	_notify_local(
		_view_for_peer(1)
	)

	if (
		NetworkManager.is_session_active()
		and multiplayer.is_server()
		and not NetworkManager.is_disconnecting
	):
		for peer_id in multiplayer.get_peers():
			_receive_view.rpc_id(
				peer_id,
				_serial,
				_view_for_peer(peer_id)
			)


func _view_for_peer(
	peer_id: int
) -> Dictionary:
	if _active.is_empty():
		return {
			"active": false
		}

	var eligible: Array = _active.get(
		"eligible_peers",
		[]
	)

	# Important:
	# a player not involved in a private choice
	# receives NO choice UI.
	if peer_id not in eligible and int(_active.get("mode", -1)) == Mode.INDIVIDUAL:
		return {
			"active": false
		}

	var votes: Dictionary = _active.get(
		"votes",
		{}
	)

	var statuses: Array[Dictionary] = []

	for participant_peer in eligible:
		var display_name := (
			"Player %d" % participant_peer
		)

		var record := NetworkManager.get_player(
			participant_peer
		)

		if record != null:
			display_name = record.display_name

		statuses.append({
			"peer_id": participant_peer,
			"name": display_name,
			"voted": votes.has(
				str(participant_peer)
			)
		})

	if _active.has("identity_owners"): statuses = _identity_statuses()
	return {
		"active": true,

		"choice_id":
			String(
				_active.get(
					"choice_id",
					""
				)
			),

		"mode":
			_mode_name(
				int(
					_active.get(
						"mode",
						-1
					)
				)
			),

		"prompt":
			String(
				_active.get(
					"prompt",
					""
				)
			),

		"options":
			_active.get(
				"options",
				[]
			).duplicate(true),

		"round":
			int(
				_active.get(
					"round",
					1
				)
			),

		"status":
			String(
				_active.get(
					"status",
					""
				)
			),

		"vote_status":
			statuses,

		"can_vote":
			peer_id in eligible and not votes.has(
				str(peer_id)
			)
	}


@rpc("authority", "call_remote", "reliable")
func _receive_view(
	serial: int,
	view: Dictionary
) -> void:
	if multiplayer.is_server():
		return

	if serial <= _received_serial:
		return

	_received_serial = serial
	_remote_view = view.duplicate(true)

	_notify_local(_remote_view)


func _notify_local(view: Dictionary) -> void:
	var active := bool(view.get("active", false))
	if active or _local_was_active:
		_input_block_until = Engine.get_physics_frames() + 2
		_wait_for_release = true
		get_tree().call_group("local_touch_controls", "release_controls")
	_local_was_active = active
	presentation_changed.emit(view)


func reset() -> void:
	_local_was_active = false
	_input_block_until = -1
	_wait_for_release = false
	_active = {}

	_remote_view = {
		"active": false
	}

	_received_serial = -1
	_test_running = false
	_consent_result.clear()

	presentation_changed.emit(
		current_view()
	)


# --------------------------------------------------
# STEP 13 TEST SEQUENCE
# --------------------------------------------------

func _on_dialogue_event(
	event_name: String,
	_dialogue_id: String,
	_scope: String
) -> void:
	if event_name != "start_choice_test":
		return

	if not is_host():
		return

	if bool(
		StoryManager.get_global(
			"choice_test_complete",
			false
		)
	):
		return

	start_test_sequence(1)


func start_test_sequence(
	target_peer: int = 1
) -> void:
	if not OS.is_debug_build(): return
	if not is_host():
		return

	if not _active.is_empty():
		return

	_test_running = true
	_test_target_peer = target_peer

	start_individual(
		"test_private",
		target_peer,
		"You find a strange key. What do you do?",
		[
			{
				"id": "take",
				"text": "Take the key"
			},
			{
				"id": "leave",
				"text": "Leave it alone"
			}
		],
		"choice_test_private"
	)


func _continue_test_sequence(
	choice_id: String
) -> void:
	if not _test_running:
		return

	match choice_id:
		"test_private":
			start_majority(
				"test_majority",
				"Which path should the party take?",
				[
					{
						"id": "forest",
						"text": "Forest"
					},
					{
						"id": "ruins",
						"text": "Ruins"
					}
				],
				"choice_test_majority"
			)

		"test_majority":
			start_unanimous(
				"test_unanimous",
				"Open the sealed door together?",
				[
					{
						"id": "open",
						"text": "Open the door"
					},
					{
						"id": "wait",
						"text": "Not yet"
					}
				],
				"choice_test_unanimous"
			)

		"test_unanimous":
			_test_running = false

			StoryManager.set_global(
				"choice_test_complete",
				true
			)

			DialogueManager.start_shared(
				"res://data/dialogue/choice_test_complete.json",
				1
			)

func _send_current_choice(peer_id: int) -> void:
	if not is_host() or peer_id == 1 or NetworkManager.is_disconnecting: return
	_receive_view.rpc_id(peer_id, _serial, _view_for_peer(peer_id))
