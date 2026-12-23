extends Node
## Chapter-specific orchestration; managers own dialogue, battle, saves and networking.
const DATA := "res://data/dialogue/chapter1/"
const BOSS: BattleEnemyDefinition = preload("res://data/enemies/leynard.tres")
const SEQUENCE_SCRIPT := preload("res://scripts/chapter1/leynard_sequences.gd")
var _running := false
var _boss_id := -1
var _watch: Timer
@onready var world: Node = get_parent()
@onready var cinematic: CutsceneDirector = world.get_node("CutsceneDirector")

func _ready() -> void:
	_watch = Timer.new()
	_watch.wait_time = 0.25
	add_child(_watch)
	_watch.timeout.connect(_reconcile)
	_bind.call_deferred()

func _bind() -> void:
	if not is_inside_tree(): return
	world.battle.controller.battle_finished.connect(_battle_finished)
	world.battle.controller.state_changed.connect(func(_view: Dictionary) -> void: _reconcile.call_deferred())
	world.transitions.transition_finished.connect(func(_room: StringName, _entry: StringName) -> void: _reconcile.call_deferred())
	SaveManager.campaign_loaded.connect(func() -> void:
		_boss_id = -1
		_reconcile.call_deferred())
	_watch.start()

func _available() -> bool:
	return is_inside_tree() and not is_queued_for_deletion() and is_instance_valid(world) and is_instance_valid(world.current_room) and not NetworkManager.is_disconnecting

func _reconcile() -> void:
	if not _available() or not multiplayer.is_server() or _running: return
	if world.get_node("ArrivalDirector").startup_pending or SaveManager.is_loading_campaign() or world.transitions.busy: return
	if not world.offline_mode and not NetworkManager.simulation_started: return
	if world.battle.controller.is_active() or DialogueManager.current_view().get("active", false) or ChoiceManager.is_choice_active() or cinematic.active: return
	match String(world.current_room.room_id):
		"HearthbeatSquare":
			if not StoryManager.get_global("hearthbeat_square_seen"):
				if DialogueManager.start_shared(DATA + "square_arrival.json", 1):
					StoryManager.update_variables({"hearthbeat_square_seen": true, "first_beat_leynard_route_started": true})
		"HearthbeatMarket":
			if not StoryManager.get_global("hearthbeat_market_seen"):
				if DialogueManager.start_shared(DATA + "market_arrival.json", 1): StoryManager.set_global("hearthbeat_market_seen", true)
		"HearthbeatRegulator":
			if StoryManager.get_global("leynard_boss_complete"):
				if not StoryManager.get_global("leynard_post_battle_seen"):
					_running = true
					_post_battle.call_deferred()
				return
			var regulator := world.current_room.get_node("Objects/Regulator") as Node2D
			for player in world.players.get_children():
				if player.peer_id in world.loaded_peer_ids() and player.global_position.distance_squared_to(regulator.global_position) < 78.0 * 78.0:
					request_confrontation()
					return

func request_confrontation() -> bool:
	if not _available() or not multiplayer.is_server() or _running or cinematic.active: return false
	if world.current_room.room_id != &"HearthbeatRegulator" or StoryManager.get_global("leynard_boss_complete"): return false
	if world.transitions.busy or world.battle.controller.is_active() or DialogueManager.current_view().get("active", false) or ChoiceManager.is_choice_active(): return false
	# Save the safe pre-incident state, then reserve input/checkpoint ownership synchronously.
	if SaveManager.can_save_campaign(): SaveManager.save_campaign()
	if not cinematic.reserve_checkpoint(): return false
	_running = true
	_confront.call_deferred()
	return true

func _confront() -> void:
	var steps: Array[Dictionary] = SEQUENCE_SCRIPT.confrontation(bool(StoryManager.get_global("leynard_confrontation_seen")))
	if not await cinematic.run(steps):
		_running = false
		return
	if not _available(): return
	world.battle.controller.enemy = BOSS
	if world.battle.controller.begin():
		_boss_id = world.battle.controller.battle_id
		cinematic.finish(true) # Battle locks world input; checkpoint guard spans the post-battle handoff.
	else:
		cinematic.abort()
	_running = false

func _battle_finished(id: int, outcome: String) -> void:
	if not _available() or not multiplayer.is_server() or id != _boss_id: return
	_boss_id = -1
	if outcome in ["peaceful", "victory", "killed"]:
		# Controller has committed the configured shared outcome before this callback.
		# Existing host Continue dismisses END; its state_changed schedules the post-cinematic.
		pass
	else:
		cinematic.finish()
		# Party was staged beyond the proximity radius; approach/interact again to retry.

func _post_battle() -> void:
	if not _available(): return
	if await cinematic.run(SEQUENCE_SCRIPT.after_battle(String(StoryManager.get_global("leynard_boss_outcome")))):
		cinematic.finish()
		SaveManager.request_autosave()
	_running = false

func _exit_tree() -> void:
	if is_instance_valid(_watch): _watch.stop()
