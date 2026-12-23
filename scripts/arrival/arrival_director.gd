extends Node
## Arrival-specific sequencing. Existing managers retain all rules and authority.
signal campaign_ready
const DATA := "res://data/dialogue/arrival/"
var startup_pending: bool = true
var _connected: bool = false
var _scheduled: bool = false
var _intro_attempted: bool = false
var _prophecy_attempted: bool = false
var _driver: int = 1
var _arrival_battle_id: int = -1
@onready var world: Node = get_parent()
@onready var overlay: CanvasLayer = $Overlay

func _ready() -> void:
	add_to_group("arrival_flow")
	NetworkManager.game_worlds_ready.connect(_schedule)
	NetworkManager.peer_world_ready.connect(_peer_ready)
	NetworkManager.roster_changed.connect(func(_count: int) -> void: _schedule())
	StoryManager.state_changed.connect(func(_revision: int) -> void: _schedule())
	DialogueManager.presentation_changed.connect(func(_view: Dictionary) -> void: _schedule())
	DialogueManager.event_requested.connect(_event)
	ChoiceManager.presentation_changed.connect(func(_view: Dictionary) -> void: _schedule())
	ChoiceManager.choice_resolved.connect(_choice_resolved)
	SaveManager.campaign_loaded.connect(_loaded)
	SaveManager.save_failed.connect(_save_error)
	_bind.call_deferred()

func _bind() -> void:
	if not is_inside_tree() or is_queued_for_deletion(): return
	world.rooms.child_entered_tree.connect(func(_room: Node) -> void: _schedule())
	world.players.child_entered_tree.connect(func(_player: Node) -> void: _schedule())
	world.transitions.transition_finished.connect(_entered)
	world.battle.controller.battle_finished.connect(_battle_finished)
	world.battle.controller.state_changed.connect(func(_view: Dictionary) -> void: _schedule())
	_connected = true
	_schedule()

func blocks_input() -> bool:
	return startup_pending or SaveManager.is_loading_campaign() or _debug_slice_end()

func _schedule() -> void:
	if _scheduled or not is_inside_tree(): return
	_scheduled = true
	_reconcile.call_deferred()

func _reconcile() -> void:
	_scheduled = false
	if not is_inside_tree() or is_queued_for_deletion() or not is_instance_valid(world): return
	if not _connected or not is_instance_valid(world.current_room): return
	if not world.offline_mode and not NetworkManager.simulation_started: return
	var dialogue_active: bool = DialogueManager.shared_view.get("active", false)
	if startup_pending:
		overlay.present_start(multiplayer.is_server(), SaveManager.has_campaign_save())
		get_tree().call_group("gameplay_navigation", "refresh_gameplay_controls")
		return
	if SaveManager.is_loading_campaign(): return
	var complete := bool(StoryManager.get_global("arrival_demo_complete"))
	overlay.present_end(_debug_slice_end() and not dialogue_active)
	get_tree().call_group("gameplay_navigation", "refresh_gameplay_controls")
	if not multiplayer.is_server() or NetworkManager.is_disconnecting: return
	recalculate_resonance()
	if complete or dialogue_active or ChoiceManager.is_choice_active() or world.transitions.busy or world.battle.controller.is_active(): return
	match String(world.current_room.room_id):
		"ArrivalWake":
			if not StoryManager.get_global("arrival_intro_seen") and not _intro_attempted:
				_intro_attempted = true
				start_dialogue(DATA + "opening.json", 1)
		"ArrivalSanctum":
			if StoryManager.get_global("arrival_dummy_done") and not StoryManager.get_global("arrival_prophecy_seen") and not _prophecy_attempted:
				_prophecy_attempted = true
				start_dialogue(DATA + "prophecy.json", 1)

func choose_campaign(load_saved: bool, confirmed_new: bool = false) -> void:
	if not multiplayer.is_server() or not startup_pending or SaveManager.is_loading_campaign(): return
	if not load_saved and not confirmed_new:
		overlay.request_new_confirmation()
		return
	if load_saved:
		overlay.set_status("Loading campaign...")
		if not await SaveManager.load_campaign(): return
	else:
		SaveManager.reset_campaign_metadata()
		StoryManager.reset_campaign()
	if not is_inside_tree(): return
	if NetworkManager.is_session_active():
		for peer_id in world.loaded_peer_ids():
			if peer_id != 1: _release_start.rpc_id(peer_id)
	_release_start()
	SaveManager.request_autosave()

@rpc("authority", "call_local", "reliable")
func _release_start() -> void:
	startup_pending = false
	overlay.dismiss()
	campaign_ready.emit()
	_schedule()

func _peer_ready(peer_id: int) -> void:
	if not is_inside_tree() or is_queued_for_deletion(): return
	if multiplayer.is_server() and peer_id != 1 and not startup_pending:
		_release_start.rpc_id(peer_id)
	_schedule()

func _entered(_room_id: StringName, _entry: StringName) -> void:
	_intro_attempted = false
	_prophecy_attempted = false
	_schedule()

func _loaded() -> void:
	_intro_attempted = false
	_prophecy_attempted = false
	_arrival_battle_id = -1
	_schedule()

func _save_error(message: String) -> void:
	if startup_pending:
		overlay.set_status(message)
		_schedule()

func start_dialogue(path: String, driver: int) -> bool:
	if not multiplayer.is_server() or blocks_input() or world.transitions.busy or ChoiceManager.is_choice_active(): return false
	if not DialogueManager.start_shared(path, driver): return false
	_driver = driver
	return true

func _event(event_name: String, _dialogue_id: String, scope: String) -> void:
	if not is_inside_tree() or is_queued_for_deletion(): return
	if not multiplayer.is_server() or scope != "shared" or startup_pending: return
	if event_name == "arrival_vote":
		if not StoryManager.get_global("arrival_resonance_complete") or not String(StoryManager.get_global("arrival_party_decision")).is_empty(): return
		var content: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(DATA + "choices.json"))
		var vote: Dictionary = content.party
		ChoiceManager.start_majority("arrival_party", vote.prompt, vote.options, "arrival_party_decision")
	elif event_name == "arrival_battle":
		if world.current_room.room_id != &"ArrivalSanctum" or StoryManager.get_global("arrival_dummy_done"): return
		world.battle.controller.enemy = preload("res://data/enemies/dummy.tres")
		if world.battle.controller.begin(): _arrival_battle_id = world.battle.controller.battle_id
	elif event_name == "arrival_end":
		_schedule()
		SaveManager.request_autosave()

func _choice_resolved(choice_id: String, _mode: String, _result: String, _player_id: String) -> void:
	if not is_inside_tree() or is_queued_for_deletion(): return
	if choice_id != "arrival_party" or not multiplayer.is_server(): return
	if _driver not in world.loaded_peer_ids(): _driver = 1
	start_dialogue(DATA + "party_response.json", _driver)

func _battle_finished(id: int, outcome: String) -> void:
	if not is_inside_tree() or is_queued_for_deletion(): return
	if not multiplayer.is_server() or id != _arrival_battle_id: return
	_arrival_battle_id = -1
	if outcome not in ["peaceful", "victory", "killed"]: return # Defeat permits a fresh attempt.
	StoryManager.update_variables({"arrival_dummy_done": true, "arrival_dummy_outcome": outcome})
	_prophecy_attempted = false
	_schedule() # END still active; state_changed(IDLE) resumes after Continue.

func recalculate_resonance() -> void:
	var answered := 0
	var peers: Array[int] = world.loaded_peer_ids()
	for peer_id in peers:
		var identity := StoryManager.player_id_for_peer(peer_id)
		if StoryManager.get_player(identity, "arrival_attuned", false): answered += 1
	if world.current_room.room_id == &"ArrivalHall":
		var pedestal: Interactable = world.current_room.get_interactable(&"arrival_pedestal")
		if pedestal != null:
			pedestal.set("answered", answered)
			pedestal.set("required", peers.size())
	if not peers.is_empty() and answered == peers.size() and not StoryManager.get_global("arrival_resonance_complete"):
		StoryManager.set_global("arrival_resonance_complete", true)


func _debug_slice_end() -> bool:
	return OS.is_debug_build() and "--arrival-slice-end" in OS.get_cmdline_user_args() and bool(StoryManager.get_global("arrival_demo_complete"))
