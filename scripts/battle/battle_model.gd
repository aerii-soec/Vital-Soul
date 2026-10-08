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
	phase = Phase.START
	turn = 1
	log = ["Dummy practice encounter. No attack patterns yet."]
	outcome = ""
	return true

func member_for_peer(peer_id: int) -> BattleParticipant:
	for member in members:
		if member.peer_id == peer_id: return member
	return null

func choose(peer_id: int, command_id: int) -> bool:
	var member := member_for_peer(peer_id)
	if phase != Phase.COMMAND_SELECTION or member == null or member.health <= 0 or member.command != -1: return false
	if command_id < 0 or command_id >= COMMAND_NAMES.size(): return false
	if command_id == Command.ITEM and member.items <= 0: return false
	member.command = command_id
	return true

func commands_ready() -> bool:
	for member in members:
		if member.health > 0 and member.command == -1: return false
	return true

func alive() -> bool:
	for member in members:
		if member.health > 0: return true
	return false

func resolve_actions() -> void:
	log.clear()
	for member in members:
		if member.health <= 0: continue
		match member.command:
			Command.FIGHT:
				enemy_health = maxi(0, enemy_health - 1)
				log.append("%s hits Dummy for 1." % member.display_name)
			Command.ACT:
				log.append("%s studies Dummy: a quiet practice target." % member.display_name)
			Command.ITEM:
				member.items -= 1
				var before := member.health
				member.health = mini(BattleParticipant.MAX_HEALTH, member.health + 1)
				log.append("%s uses a practice bandage (+%d HP)." % [member.display_name, member.health - before])
			Command.DEFEND:
				member.defending = true
				log.append("%s defends for this dodge phase." % member.display_name)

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
	if members.is_empty(): outcome = "cancelled"
	elif not alive(): outcome = "defeat"
	elif enemy_health <= 0: outcome = "victory"
	else: return false
	return true

func next_turn() -> void:
	turn += 1
	for member in members:
		member.command = -1
		member.defending = false
		member.hit_cooldown = 0.0

func remove_peer(peer_id: int) -> void:
	var member := member_for_peer(peer_id)
	if member != null: members.erase(member)
