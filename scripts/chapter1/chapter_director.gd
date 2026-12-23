extends Node
## First Beat sequencing only. Existing managers own transactions and networking.
const ROOMS: Array[StringName] = [&"PulsewakeExterior", &"HearthbeatRoad", &"HearthbeatGate"]
const DATA := "res://data/dialogue/chapter1/"
@onready var world: Node = get_parent()
@onready var arrival: Node = world.get_node("ArrivalDirector")
@onready var title: CanvasLayer = $Title
var _scheduled := false
var _lamp_watch: Timer

func _ready() -> void:
	_lamp_watch = Timer.new()
	_lamp_watch.wait_time = 0.25
	_lamp_watch.timeout.connect(_reconcile)
	add_child(_lamp_watch)
	# Children become ready before World initializes its @onready references.
	_bind.call_deferred()

func _bind() -> void:
	if not is_inside_tree(): return
	world.transitions.transition_finished.connect(func(_room: StringName, _entry: StringName) -> void: _schedule())
	StoryManager.state_changed.connect(func(_revision: int) -> void: _schedule())
	DialogueManager.presentation_changed.connect(func(_view: Dictionary) -> void: _schedule())
	ChoiceManager.presentation_changed.connect(func(_view: Dictionary) -> void: _schedule())
	NetworkManager.peer_world_ready.connect(func(_peer: int) -> void: _schedule())
	SaveManager.campaign_loaded.connect(_schedule)
	arrival.campaign_ready.connect(_schedule)
	_schedule()

func _schedule() -> void:
	if _scheduled or not is_inside_tree(): return
	_scheduled = true
	_reconcile.call_deferred()

func _reconcile() -> void:
	_scheduled = false
	# A deferred callback can survive remove_child() until queue_free() runs.
	# Detached nodes have no MultiplayerAPI, so check lifetime before using it.
	if not is_inside_tree() or is_queued_for_deletion() or not is_instance_valid(world): return
	_lamp_watch.stop()
	if not multiplayer.is_server() or NetworkManager.is_disconnecting or not is_instance_valid(world.current_room): return
	if arrival.startup_pending or SaveManager.is_loading_campaign() or world.transitions.busy: return
	if DialogueManager.current_view().get("active", false) or ChoiceManager.is_choice_active() or world.battle.controller.is_active(): return
	var room_id: StringName = world.current_room.room_id
	if room_id not in ROOMS: return
	if not StoryManager.get_global("chapter_1_started"):
		StoryManager.update_variables({"chapter": 1, "chapter_1_started": true, "first_beat_ruins_exited": true})
	if not StoryManager.get_global("chapter_1_title_seen"):
		StoryManager.set_global("chapter_1_title_seen", true)
		for peer in world.loaded_peer_ids():
			if peer != 1: _show_title.rpc_id(peer, world.room_epoch)
		_show_title(world.room_epoch)
	if room_id == &"HearthbeatRoad" and not StoryManager.get_global("first_beat_pulse_lamp_seen"):
		_lamp_watch.start()
		var lamp: Interactable = world.current_room.get_interactable(&"first_beat_lamp")
		if lamp == null: return
		for peer in world.loaded_peer_ids():
			var player := world.players.get_node_or_null(str(peer)) as PlayerController
			if player != null and player.global_position.distance_squared_to(lamp.global_position) < 85.0 * 85.0:
				if DialogueManager.start_shared(DATA + "pulse_lamp.json", peer):
					# Commit once after accepted start; no four-player barrier or client mutation.
					StoryManager.set_global("first_beat_pulse_lamp_seen", true)
					_lamp_watch.stop()
					for recipient in world.loaded_peer_ids():
						if recipient != 1: _flash_lamp.rpc_id(recipient, world.room_epoch)
					_flash_lamp(world.room_epoch)
				return
	elif room_id == &"HearthbeatGate" and not StoryManager.get_global("first_beat_hearthbeat_arrived"):
		if DialogueManager.start_shared(DATA + "gate_arrival.json", 1):
			StoryManager.set_global("first_beat_hearthbeat_arrived", true)

@rpc("authority", "call_remote", "reliable")
func _show_title(epoch: int) -> void:
	if not is_inside_tree() or not is_instance_valid(world): return
	if is_instance_valid(world.current_room) and world.room_epoch == epoch:
		title.show_chapter()

@rpc("authority", "call_remote", "reliable")
func _flash_lamp(epoch: int) -> void:
	if not is_inside_tree() or not is_instance_valid(world): return
	if not is_instance_valid(world.current_room) or world.room_epoch != epoch or world.current_room.room_id != &"HearthbeatRoad": return
	var visual: Node = world.current_room.get_node_or_null("Objects/PulseLamp/Visual")
	if visual != null: visual.flash()

func _exit_tree() -> void:
	_scheduled = false
	if is_instance_valid(_lamp_watch): _lamp_watch.stop()
