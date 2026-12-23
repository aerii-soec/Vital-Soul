extends Node
## Chapter 2 content only. Existing managers own battles, saves and network state.
const BOSS: BattleEnemyDefinition = preload("res://data/enemies/emman.tres")
const SEQUENCES := preload("res://scripts/chapter2/emman_sequences.gd")
const DATA := "res://data/dialogue/chapter2/"
var _running := false
var _boss_id := -1
var _watch: Timer
@onready var world: Node = get_parent()
@onready var cinematic: CutsceneDirector = world.get_node("CutsceneDirector")
func _ready() -> void:
	_watch = Timer.new()
	_watch.wait_time = 0.3
	add_child(_watch)
	_watch.timeout.connect(_reconcile)
	_bind.call_deferred()
func _bind() -> void:
	if not is_inside_tree(): return
	world.battle.controller.battle_finished.connect(_battle_finished)
	SaveManager.campaign_loaded.connect(func() -> void: _boss_id = -1; _reconcile.call_deferred())
	_watch.start()
func _available() -> bool:
	return is_inside_tree() and not is_queued_for_deletion() and is_instance_valid(world) and is_instance_valid(world.current_room) and multiplayer != null and not NetworkManager.is_disconnecting
func _idle() -> bool:
	return _available() and multiplayer.is_server() and not _running and not cinematic.blocks_checkpoint() and not world.transitions.busy and not SaveManager.is_loading_campaign() and not world.battle.controller.is_active() and not DialogueManager.current_view().get("active",false) and not ChoiceManager.is_choice_active()
func _reconcile() -> void:
	if not _available() or not multiplayer.is_server() or _running: return
	if world.get_node("ArrivalDirector").startup_pending or SaveManager.is_loading_campaign() or world.transitions.busy: return
	if not world.offline_mode and not NetworkManager.simulation_started: return
	if world.battle.controller.is_active() or DialogueManager.current_view().get("active",false) or ChoiceManager.is_choice_active() or cinematic.active: return
	var room := String(world.current_room.room_id)
	if room == "LegacySoulRelay" and StoryManager.get_global("chapter_1_complete",false) and not StoryManager.get_global("connections_lead_seen",false):
		_running = true
		_lead.call_deferred()
	elif room == "ResonanceAvenue" and not StoryManager.get_global("chapter_2_started",false):
		_running = true
		_opening.call_deferred()
	elif room == "BeatHall" and not StoryManager.get_global("emman_met",false): request_encounter()
	elif room == "PulseStage":
		if StoryManager.get_global("emman_boss_complete",false):
			if not StoryManager.get_global("emman_post_battle_seen",false):
				_running = true
				_post_battle.call_deferred()
		elif _idle():
			var actor := world.current_room.get_node_or_null("Objects/Emman") as Node2D
			if actor == null: return
			for player in world.players.get_children():
				if player.peer_id in world.loaded_peer_ids() and player.global_position.distance_squared_to(actor.global_position) < 68.0 * 68.0:
					request_encounter()
					return
func _lead() -> void:
	if await cinematic.run([{"kind":"quiet"},{"kind":"dialogue","file":DATA + "harmonic_lead.json"},{"kind":"flags","values":{"connections_lead_seen":true}},{"kind":"quiet","enabled":false}]):
		cinematic.finish()
		SaveManager.request_autosave()
	_running = false
func _opening() -> void:
	if not _available(): return
	StoryManager.update_variables({"chapter":2,"chapter_2_started":true,"emman_route_started":true})
	if not StoryManager.get_global("chapter_2_title_seen",false):
		StoryManager.set_global("chapter_2_title_seen",true)
		for peer in world.loaded_peer_ids():
			if peer != 1: _show_title.rpc_id(peer,world.room_epoch)
		_show_title(world.room_epoch)
	if await cinematic.run([{"kind":"wait","seconds":3.0},{"kind":"dialogue","file":DATA + "chapter_opening.json"}]):
		cinematic.finish()
		SaveManager.request_autosave()
	_running = false
@rpc("authority","call_remote","reliable")
func _show_title(epoch: int) -> void:
	if _available() and world.room_epoch == epoch: $Title.show_chapter("CHAPTER 2")
func request_encounter() -> bool:
	if not _idle() or StoryManager.get_global("emman_boss_complete",false): return false
	var room := String(world.current_room.room_id)
	if room not in ["BeatHall","PulseStage"] or not StoryManager.get_global("emman_mixer_stable",false): return false
	if room == "BeatHall" and StoryManager.get_global("emman_met",false): return false
	if room == "PulseStage" and not StoryManager.get_global("emman_met",false): return false
	if SaveManager.can_save_campaign(): SaveManager.save_campaign()
	if not cinematic.reserve_checkpoint(): return false
	_running = true
	if room == "BeatHall": _introduction.call_deferred()
	else: _confront.call_deferred()
	return true
func _introduction() -> void:
	if await cinematic.run(SEQUENCES.introduction()):
		cinematic.finish()
		SaveManager.request_autosave()
	_running = false
func _confront() -> void:
	if not await cinematic.run(SEQUENCES.confrontation(bool(StoryManager.get_global("emman_confrontation_seen",false)))):
		_running = false
		return
	if not _available(): return
	world.battle.controller.enemy = BOSS
	if world.battle.controller.begin():
		_boss_id = world.battle.controller.battle_id
		cinematic.finish(true)
	else: cinematic.abort()
	_running = false
func _battle_finished(id: int,outcome: String) -> void:
	if not _available() or not multiplayer.is_server() or id != _boss_id: return
	_boss_id = -1
	if outcome not in ["peaceful","killed","victory"]: cinematic.finish()
func _post_battle() -> void:
	if await cinematic.run(SEQUENCES.after_battle(String(StoryManager.get_global("emman_boss_outcome","")))):
		cinematic.finish()
		SaveManager.request_autosave()
	_running = false
func _exit_tree() -> void:
	if is_instance_valid(_watch): _watch.stop()
