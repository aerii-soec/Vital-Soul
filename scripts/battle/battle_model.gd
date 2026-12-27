class_name BattleModel
extends RefCounted
## Pure battle rules. No scenes, drawing, input devices, RPCs or campaign writes.
enum Phase { IDLE, START, COMMAND_SELECTION, RESOLVE_PLAYER_ACTIONS, ENEMY_ATTACK, DODGE, EVALUATE_RESULTS, END, DEATH }
enum Command { FIGHT, ACT, GAMBLE, DEFEND, MERCY }
const GAMBLE=preload("res://scripts/battle/gamble_resolver.gd")
const COMMAND_NAMES: Array[String] = ["FIGHT", "ACT", "GAMBLE", "DEFEND"]
const PHASE_NAMES: Array[String] = ["IDLE", "START", "COMMAND_SELECTION", "RESOLVE_PLAYER_ACTIONS", "ENEMY_ATTACK", "DODGE", "EVALUATE_RESULTS", "END", "DEATH"]
const ARENA_SIZE: Vector2 = Vector2(288, 112)
const SOUL_RADIUS: float = 6.0
var phase: Phase = Phase.IDLE
var turn: int = 1
var enemy_hit_serial: int = 0
var enemy_health: int
var enemy_max_health: int
var lethal_fight: bool = false
var final_attack_pending: bool = false
var final_attack_triggered: bool = false
var final_attack_active: bool = false
var final_attack_completed := false
var require_final_before_spare := false
var arena_geometry: Dictionary = {}
var soul_time_scale: float = 1.0
var flow_control_ratio: float = 1.0
var resonance_config: Dictionary = {"mode":0}
var enemy_state: Dictionary = {}
var named_players: Dictionary = {}

var enemy_spareable: bool = false
var enemy_friendly: bool = false
var members: Array[BattleParticipant] = []
var log: Array[String] = []
var ve09_accepted: Array[String] = []
var outcome: String = ""
var current_hp_cap: int = 0 # Battle-only rule, never a profile or campaign stat.
var hit_grace: float = 0.4

func initialize(records: Array[Dictionary], enemy: BattleEnemyDefinition, campaign_stats: Dictionary = {}) -> bool:
	if records.is_empty() or records.size() > 4: return false
	var seen: Array[int] = []
	for record in records:
		if int(record.peer_id) in seen: return false
		seen.append(int(record.peer_id))
	arena_geometry = {}
	current_hp_cap = 0
	members.clear()
	named_players.clear()
	for record in records:
		var member := BattleParticipant.new()
		member.max_health = maxi(1,int(campaign_stats.get("max_health",25)))
		member.fight_damage = maxi(1,int(campaign_stats.get("fight_damage",2)))
		member.stat_chapter = clampi(int(campaign_stats.get("chapter",1)),1,5)
		member.health = member.max_health
		member.peer_id = int(record.peer_id)
		member.player_id = record.player_id
		member.display_name = record.name
		member.slot = int(record.slot)
		member.character_id = PlayableCharacters.clean_id(String(record.get("character_id",PlayableCharacters.for_slot(member.slot))))
		member.position = Vector2(70 + member.slot * 48, 56)
		members.append(member)
	members.sort_custom(func(a: BattleParticipant, b: BattleParticipant) -> bool: return a.slot < b.slot)
	enemy_hit_serial = 0
	enemy_health = enemy.health + enemy.health_per_extra_player * (records.size() - 1)
	enemy_max_health = enemy_health
	lethal_fight = enemy.lethal_fight and enemy.enemy_id != &"nim"
	final_attack_pending = false
	final_attack_triggered = false
	final_attack_active = false
	final_attack_completed = false
	require_final_before_spare = enemy.require_final_before_spare
	resonance_config = {"mode":0}
	hit_grace = enemy.hit_grace
	enemy_state = enemy.initial_state.duplicate(true)

	enemy_spareable = false
	enemy_friendly = false
	phase = Phase.START
	turn = 1
	log = [enemy.encounter_text if not enemy.encounter_text.is_empty() else "%s blocks the way. Choose your approach." % enemy.display_name]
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

	if enemy_state.get("command_lock",false): return false
	if command_id < 0 or command_id >= COMMAND_NAMES.size():
		return false

	# ACT is NOT a completed command anymore.
	# The player must choose a specific ACT first.
	if command_id == Command.ACT:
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

	if enemy_state.get("act_command_disabled",false): return false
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
		if member.health > 0 and member.command == Command.GAMBLE and not member.gamble.get("presentation_done",false): return false
	return true

func alive() -> bool:
	for member in members:
		if member.health > 0: return true
	return false

func resolve_actions(
	enemy: BattleEnemyDefinition
) -> void:
	log.clear()
	ve09_accepted.clear()

	var selected_acts: Array[StringName] = []

	for member in members:
		if member.health <= 0:
			continue

		match member.command:
			Command.FIGHT:
				if BattleVital.is_enemy(enemy) and BattleVital.route(self)=="pacifist":
					log.append("Vital is helping you. Call your names instead.")
					continue
				if BattleJherome.MERCY.enabled(self):
					log.append("Jherome turns the blow aside with his quill. He waits for words.")
					continue
				var damage := maxi(0,member.fight_damage+member.gamble_status.fight_bonus-member.gamble_status.fight_penalty)
				member.gamble_status.fight_penalty=0
				if int(enemy_state.get("guard_actions",0)) > 0:
					var bank := float(enemy_state.get("guard_damage_bank",0)) + damage * 0.5
					damage = floori(bank)
					enemy_state["guard_damage_bank"] = bank - damage
					enemy_state["guard_actions"] = int(enemy_state.guard_actions) - 1
				if enemy.enemy_id == &"yael":
					var actual_damage := mini(enemy_health,damage)
					enemy_state["damage_stir"] = float(enemy_state.get("damage_stir",0)) + minf(16,30.0 * actual_damage / enemy_max_health)
				if enemy.enemy_id == &"yhuan": enemy_state.tension = float(enemy_state.get("tension",40)) + minf(15,30.0 * mini(enemy_health,damage) / enemy_max_health)
				var before_enemy_health := enemy_health
				enemy_health = maxi(0,enemy_health - damage)
				if enemy_health < before_enemy_health:
					enemy_hit_serial += 1
					member.gamble_status.fight_bonus=0
				log.append("%s hits %s for %d%s." % [member.display_name,enemy.display_name,damage," (CRACKED GUARD)" if enemy.enemy_id == &"lance" and damage == 0 else ""])

			Command.ACT:
				selected_acts.append(
					member.act_id
				)

				_resolve_act(
					member,
					enemy
				)

			Command.GAMBLE:
				GAMBLE.apply(self,member)

			Command.DEFEND:
				member.defending = true
				member.defend_charges = enemy.defend_hits

				log.append(
					("%s guards the first hit this turn." if enemy.defend_hits == 1 else "%s defends for this dodge phase.") %
					member.display_name
				)

	if not selected_acts.is_empty():
		_resolve_act_combinations(
			selected_acts,
			enemy
		)
	if BattleVital.is_enemy(enemy): BattleVital.after_actions(self)
	if enemy.enemy_id == &"nim": BattleNim.after_actions(self)
	if BattleJherome.MERCY.enabled(self): BattleJherome.MERCY.after_actions(self)
	if enemy.enemy_id == &"yhuan": BattleYhuan.after_actions(self)
	if enemy.enemy_id == &"yael": BattleYael.after_actions(self)
	if not BattleJherome.MERCY.enabled(self) and enemy.final_attack != null and not final_attack_triggered and not enemy_friendly and (float(enemy_health) <= enemy_max_health * enemy.final_attack_threshold or (not enemy.final_test_state.is_empty() and _state_matches(enemy.final_test_state))):
		final_attack_pending = true
		# Defer lethal damage only for this one phase; never heal the enemy.
		log.append(enemy.final_attack_text)
	if not BattleVital.is_enemy(enemy) and enemy.enemy_id != &"nim" and not BattleJherome.MERCY.enabled(self) and final_attack_completed and not enemy.final_test_state.is_empty() and _state_matches(enemy.final_test_state):
		_apply_state_changes(enemy.after_final_state, {})
		enemy_spareable = true
func complete_final(enemy: BattleEnemyDefinition) -> void:
	if not final_attack_active or not alive(): return
	if BattleVital.is_enemy(enemy):
		BattleVital.complete_final(self)
		return
	if enemy.enemy_id == &"nim":
		BattleNim.complete_final(self)
		return
	if BattleJherome.MERCY.enabled(self):
		BattleJherome.MERCY.complete_final(self)
		return
	final_attack_completed = true
	if enemy.enemy_id == &"yhuan":
		enemy_state["puppet_state"] = "FREE" if enemy_state.get("stayed",false) else "UNSURE"
		log.append("One small movement. His own hand. The party stays. Choose MERCY when you are ready." if enemy_state.get("stayed",false) else "The last string snaps. He falls silent.")
	if enemy.enemy_id == &"yael":
		enemy_state["awakening"] = 0.0
		log.append("Yael folds back down. Never doing that again. Too much effort.")
	if not enemy.final_test_state.is_empty() and _state_matches(enemy.final_test_state):
		_apply_state_changes(enemy.after_final_state, {})
		enemy_spareable = true
func move_soul(peer_id: int, intent: Vector2, delta: float, speed: float, flow: Vector2 = Vector2.ZERO, attraction: Vector2 = Vector2.ZERO) -> void:
	var member := member_for_peer(peer_id)
	if phase != Phase.DODGE or member == null or member.health <= 0 or not intent.is_finite(): return
	speed *= member.gamble_status.move_multiplier()
	flow *= member.gamble_status.force_multiplier()
	attraction *= member.gamble_status.force_multiplier()
	if not arena_geometry.is_empty():
		var modifier := (0.5 if member.focused else 1.0) * (0.7 if member.fracture_slow > 0 else 1.0)
		var effective_speed := speed * modifier * soul_time_scale
		var field := flow.limit_length(minf(24,effective_speed * flow_control_ratio))
		if attraction != Vector2.ZERO: field = (field + attraction).limit_length(effective_speed * 0.78)
		member.position = BattleArenaMorph.clamp_point(member.position + (intent.limit_length(1) * effective_speed + field) * delta,arena_geometry,SOUL_RADIUS)
		return
	BattleSoulResonance.move(member, intent, delta, speed * (0.5 if member.focused else 1.0) * (0.55 if member.bracing else 1.0), resonance_config)
	if member.resonance_mode == BattleSoulResonance.Mode.FREE:
		var free_field:=flow.limit_length(minf(BattleFlowField.MAX_STRENGTH,speed*0.45))
		if attraction!=Vector2.ZERO:
			var effective_speed:=speed*(0.5 if member.focused else 1.0)*(0.55 if member.bracing else 1.0)
			free_field=(free_field+attraction).limit_length(effective_speed*0.78)
		member.position += free_field*delta
		member.position = member.position.clamp(Vector2.ONE * SOUL_RADIUS, ARENA_SIZE - Vector2.ONE * SOUL_RADIUS)

func hit(peer_id: int, amount: int = 1) -> bool:
	var member := member_for_peer(peer_id)
	if phase != Phase.DODGE or member == null or member.health <= 0 or member.hit_cooldown > 0 or member.morph_grace > 0: return false
	member.hit_cooldown = hit_grace
	if member.defending and member.defend_charges != 0:
		if member.defend_charges > 0: member.defend_charges -= 1
	else: member.health = maxi(0, member.health - member.gamble_status.incoming_damage(amount))
	if member.health <= 0: BattleSoulResonance.reset(member)
	return true

func evaluate() -> bool:
	if enemy_state.get("vital_battle",false): return BattleVital.evaluate(self)
	if members.is_empty():
		outcome = "cancelled"

	elif not alive():
		outcome = "defeat"

	elif enemy_health <= 0:
		outcome = "killed" if lethal_fight else "victory"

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
		member.gamble.clear()
		member.gamble_status.finish_dodge()

func remove_peer(peer_id: int) -> void:
	var member := member_for_peer(peer_id)
	if member != null:
		BattleSoulResonance.reset(member)
		member.gamble.clear()
		member.gamble_status.clear()
		members.erase(member)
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


func _party_named() -> bool:
	for member in members:
		if member.health > 0 and not named_players.has(member.player_id): return false
	return alive()

func is_act_available(act: BattleActDefinition) -> bool:
	if act == null:
		return false

	if act.requires_named_party and not _party_named(): return false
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

		if enemy.enemy_id == &"nim" and act.act_id==&"spare": continue
		if BattleJherome.MERCY.enabled(self) and not is_act_available(act) and act.act_id != &"spare": continue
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
	if require_final_before_spare and not final_attack_completed: return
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

	if BattleVital.is_enemy(enemy) and not BattleVital.claim_act(self,act): return
	if enemy.enemy_id == &"nim" and not BattleNim.claim_act(self,act): return
	if BattleJherome.MERCY.enabled(self) and not BattleJherome.MERCY.claim_act(self,act): return
	if enemy.enemy_id == &"yhuan" and not is_act_available(act):
		log.append("The reachable string is already loose. Wait for the next opening.")
		return
	ve09_accepted.append(String(act.act_id))
	_apply_state_changes(
		act.set_state,
		act.add_state
	)

	_apply_resolution_flags(
		act.makes_spareable,
		act.makes_friendly
	)

	if enemy.enemy_id == &"nim": BattleNim.after_act(self,act.act_id)
	if act.affirms_identity: named_players[member.player_id] = member.character_id
	var response := act.response
	for variant in act.response_variants:
		if _state_matches(variant.get("required_state", {})):
			_apply_state_changes(variant.get("set_state",{}),variant.get("add_state",{}))
			response = String(variant.get("text", response))
			break
	var text := response.replace(
		"{player}",
		member.display_name
	)

	text = text.replace("{character}",member.character_id.capitalize())
	if not text.is_empty():
		if enemy.enemy_id == &"nim" or BattleJherome.MERCY.enabled(self): log.push_front(text)
		else: log.append(text)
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

func rewrite_health_cap(limit: int) -> void:
	current_hp_cap = maxi(0,limit)
	if current_hp_cap <= 0: return
	for member in members:
		if member.health > current_hp_cap: member.health = current_hp_cap
func heal(member: BattleParticipant, amount: int) -> void:
	if member.health <= 0 or amount <= 0: return
	var maximum := mini(member.max_health,current_hp_cap) if current_hp_cap > 0 else member.max_health
	member.health = mini(maximum,member.health + amount)
