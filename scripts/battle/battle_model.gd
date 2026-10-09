class_name BattleModel
extends RefCounted
## Pure battle rules. No scenes, drawing, input devices, RPCs or campaign writes.
enum Phase { IDLE, START, COMMAND_SELECTION, RESOLVE_PLAYER_ACTIONS, ENEMY_ATTACK, DODGE, EVALUATE_RESULTS, END }
enum Command { FIGHT, ACT, ITEM, DEFEND }
const COMMAND_NAMES: Array[String] = ["FIGHT", "ACT", "ITEM", "DEFEND"]
const PHASE_NAMES: Array[String] = ["IDLE", "START", "COMMAND_SELECTION", "RESOLVE_PLAYER_ACTIONS", "ENEMY_ATTACK", "DODGE", "EVALUATE_RESULTS", "END"]
const ARENA_SIZE: Vector2 = Vector2(288, 112)
const SOUL_RADIUS: float = 5.0
var phase: Phase = Phase.IDLE
var turn: int = 1
var enemy_health: int
var enemy_state: Dictionary = {}

var enemy_spareable: bool = false
var enemy_friendly: bool = false
var members: Array[BattleParticipant] = []
var log: Array[String] = []
var outcome: String = ""

func initialize(records: Array[Dictionary], enemy: BattleEnemyDefinition) -> bool:
	if records.is_empty() or records.size() > 4: return false
	var seen: Array[int] = []
	for record in records:
		if int(record.peer_id) in seen: return false
		seen.append(int(record.peer_id))
	members.clear()
	for record in records:
		var member := BattleParticipant.new()
		member.peer_id = int(record.peer_id)
		member.player_id = record.player_id
		member.display_name = record.name
		member.slot = int(record.slot)
		member.position = Vector2(70 + member.slot * 48, 56)
		members.append(member)
	members.sort_custom(func(a: BattleParticipant, b: BattleParticipant) -> bool: return a.slot < b.slot)
	enemy_health = enemy.health
	enemy_state = enemy.initial_state.duplicate(true)

	enemy_spareable = false
	enemy_friendly = false
	phase = Phase.START
	turn = 1
	log = ["Dummy blocks the way. Choose your approach."]
	outcome = ""
	return true

func member_for_peer(peer_id: int) -> BattleParticipant:
	for member in members:
		if member.peer_id == peer_id: return member
	return null

func choose(peer_id: int, command_id: int) -> bool:
	var member := member_for_peer(peer_id)

	if phase != Phase.COMMAND_SELECTION:
		return false

	if member == null:
		return false

	if member.health <= 0:
		return false

	if member.command != -1:
		return false

	if command_id < 0 or command_id >= COMMAND_NAMES.size():
		return false

	# ACT is NOT a completed command anymore.
	# The player must choose a specific ACT first.
	if command_id == Command.ACT:
		return false

	if command_id == Command.ITEM and member.items <= 0:
		return false

	member.command = command_id
	return true
func choose_act(
	peer_id: int,
	act_id: StringName,
	enemy: BattleEnemyDefinition
) -> bool:
	var member := member_for_peer(peer_id)

	if phase != Phase.COMMAND_SELECTION:
		return false

	if member == null:
		return false

	if member.health <= 0:
		return false

	if member.command != -1:
		return false

	var act := enemy.find_act(act_id)

	if act == null:
		return false

	if not is_act_available(act):
		return false

	member.command = Command.ACT
	member.act_id = act_id

	return true

func commands_ready() -> bool:
	for member in members:
		if member.health > 0 and member.command == -1: return false
	return true

func alive() -> bool:
	for member in members:
		if member.health > 0: return true
	return false

func resolve_actions(
	enemy: BattleEnemyDefinition
) -> void:
	log.clear()

	var selected_acts: Array[StringName] = []

	for member in members:
		if member.health <= 0:
			continue

		match member.command:
			Command.FIGHT:
				enemy_health = maxi(
					0,
					enemy_health - 1
				)

				log.append(
					"%s hits %s for 1." %
					[
						member.display_name,
						enemy.display_name
					]
				)

			Command.ACT:
				selected_acts.append(
					member.act_id
				)

				_resolve_act(
					member,
					enemy
				)

			Command.ITEM:
				member.items -= 1

				var before := member.health

				member.health = mini(
					BattleParticipant.MAX_HEALTH,
					member.health + 1
				)

				log.append(
					"%s uses a practice bandage (+%d HP)." %
					[
						member.display_name,
						member.health - before
					]
				)

			Command.DEFEND:
				member.defending = true

				log.append(
					"%s defends for this dodge phase." %
					member.display_name
				)

	if not selected_acts.is_empty():
		_resolve_act_combinations(
			selected_acts,
			enemy
		)
func move_soul(peer_id: int, intent: Vector2, delta: float, speed: float) -> void:
	var member := member_for_peer(peer_id)
	if phase != Phase.DODGE or member == null or member.health <= 0 or not intent.is_finite(): return
	member.position = (member.position + intent.limit_length(1.0) * speed * delta).clamp(Vector2.ONE * SOUL_RADIUS, ARENA_SIZE - Vector2.ONE * SOUL_RADIUS)

func hit(peer_id: int) -> bool:
	var member := member_for_peer(peer_id)
	if phase != Phase.DODGE or member == null or member.health <= 0 or member.hit_cooldown > 0: return false
	member.hit_cooldown = 0.4
	if not member.defending: member.health = maxi(0, member.health - 1)
	return true

func evaluate() -> bool:
	if members.is_empty():
		outcome = "cancelled"

	elif not alive():
		outcome = "defeat"

	elif enemy_health <= 0:
		outcome = "victory"

	elif enemy_friendly:
		outcome = "peaceful"

	else:
		return false

	return true

func next_turn() -> void:
	turn += 1
	for member in members:
		member.command = -1
		member.defending = false
		member.hit_cooldown = 0.0
		member.act_id = &""

func remove_peer(peer_id: int) -> void:
	var member := member_for_peer(peer_id)
	if member != null: members.erase(member)
func _active_party_size() -> int:
	var count := 0

	for member in members:
		if member.health > 0:
			count += 1

	return count


func _state_matches(requirements: Dictionary) -> bool:
	for key in requirements:
		if not enemy_state.has(key):
			return false

		if enemy_state[key] != requirements[key]:
			return false

	return true


func _state_forbidden(forbidden: Dictionary) -> bool:
	for key in forbidden:
		if enemy_state.has(key) and enemy_state[key] == forbidden[key]:
			return true

	return false


func is_act_available(act: BattleActDefinition) -> bool:
	if act == null:
		return false

	if _active_party_size() < act.min_party_size:
		return false

	if not _state_matches(act.required_state):
		return false

	if _state_forbidden(act.forbidden_state):
		return false

	return true
func available_act_options(
	enemy: BattleEnemyDefinition
) -> Array[Dictionary]:
	var result: Array[Dictionary] = []

	for act in enemy.act_options:
		if act == null:
			continue

		result.append({
			"id": String(act.act_id),
			"name": act.display_name,
			"enabled": is_act_available(act)
		})

	return result
func _apply_state_changes(
	set_state: Dictionary,
	add_state: Dictionary
) -> void:
	for key in set_state:
		enemy_state[key] = set_state[key]

	for key in add_state:
		var current = enemy_state.get(key, 0)

		if (
			typeof(current) == TYPE_INT
			or typeof(current) == TYPE_FLOAT
		):
			enemy_state[key] = current + add_state[key]
func _apply_resolution_flags(
	makes_spareable: bool,
	makes_friendly: bool
) -> void:
	if makes_spareable:
		enemy_spareable = true

	if makes_friendly:
		enemy_friendly = true
		enemy_spareable = true
func _resolve_act(
	member: BattleParticipant,
	enemy: BattleEnemyDefinition
) -> void:
	var act := enemy.find_act(member.act_id)

	if act == null:
		log.append(
			"%s's ACT failed." %
			member.display_name
		)
		return

	_apply_state_changes(
		act.set_state,
		act.add_state
	)

	_apply_resolution_flags(
		act.makes_spareable,
		act.makes_friendly
	)

	var text := act.response.replace(
		"{player}",
		member.display_name
	)

	if not text.is_empty():
		log.append(text)
func _contains_required_acts(
	selected_acts: Array[StringName],
	required_acts: Array[StringName]
) -> bool:
	var available_counts: Dictionary = {}

	for act_id in selected_acts:
		available_counts[act_id] = (
			int(available_counts.get(act_id, 0)) + 1
		)

	for required_id in required_acts:
		var count := int(
			available_counts.get(required_id, 0)
		)

		if count <= 0:
			return false

		available_counts[required_id] = count - 1

	return true
	
func _resolve_act_combinations(
	selected_acts: Array[StringName],
	enemy: BattleEnemyDefinition
) -> void:
	for combo in enemy.act_combinations:
		if combo == null:
			continue

		if not _state_matches(combo.required_state):
			continue

		if not _contains_required_acts(
			selected_acts,
			combo.required_acts
		):
			continue

		_apply_state_changes(
			combo.set_state,
			combo.add_state
		)

		_apply_resolution_flags(
			combo.makes_spareable,
			combo.makes_friendly
		)

		if not combo.response.is_empty():
			log.append(combo.response)
