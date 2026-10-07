class_name DialogueSession
extends RefCounted
## A session owns graph progress; presentation never evaluates story conditions.
var definition: DialogueDefinition
var beat: DialogueDefinition.Beat
var choices: Array[DialogueDefinition.Choice] = []
var session_id: int
var revision: int = 0
var driver_peer: int = 1
var finished: bool = false
var invalid: bool = false
var player_count: int = 1
var story_player_id: String = ""
var pending_writes: Dictionary = {}

func enter(node_id: String, variables: Dictionary, count: int) -> void:
	player_count = count
	choices.clear()
	# Conditional loops must never hang the host.
	for _step in range(64):
		if node_id.is_empty():
			finished = true
			return
		beat = definition.beats.get(node_id)
		if beat == null:
			invalid = true
			finished = true
			return
		if beat.kind == "branch":
			node_id = beat.next if DialogueDefinition.matches(beat.condition, variables, count) else beat.otherwise
			continue
		if not DialogueDefinition.matches(beat.condition, variables, count):
			node_id = beat.otherwise if not beat.otherwise.is_empty() else beat.next
			continue
		DialogueDefinition.apply_writes(variables, beat.writes)
		_record_writes(beat.writes)
		if beat.kind == "end":
			finished = true
			return
		for choice in beat.choices:
			if DialogueDefinition.matches(choice.condition, variables, count):
				choices.append(choice)
		revision += 1
		return
	invalid = true
	finished = true

func advance(choice_id: String, variables: Dictionary, count: int) -> bool:
	if finished:
		return false
	if choices.is_empty():
		if not choice_id.is_empty(): return false
		enter(beat.next, variables, count)
		return true
	for choice in choices:
		if choice.id == choice_id:
			# Revalidate a choice if party size/story state changed while reading.
			if not DialogueDefinition.matches(choice.condition, variables, count): return false
			DialogueDefinition.apply_writes(variables, choice.writes)
			_record_writes(choice.writes)
			enter(choice.next, variables, count)
			return true
	return false

func _record_writes(writes: Dictionary) -> void:
	# Canonicalize legacy global aliases so a later write always wins.
	for key in writes:
		var canonical: String = key if String(key).begins_with("player.") else "global." + String(key).trim_prefix("global.")
		pending_writes[canonical] = writes[key]

func refresh_choices(variables: Dictionary, count: int) -> void:
	if finished or beat.choices.is_empty(): return
	var eligible: Array[DialogueDefinition.Choice] = []
	for choice in beat.choices:
		if DialogueDefinition.matches(choice.condition, variables, count): eligible.append(choice)
	var changed := eligible.size() != choices.size()
	if not changed:
		for index in range(eligible.size()):
			if eligible[index].id != choices[index].id: changed = true
	choices = eligible
	player_count = count
	if changed: revision += 1

func snapshot() -> Dictionary:
	var visible_choices: Array[Dictionary] = []
	for choice in choices:
		visible_choices.append({"id": choice.id, "text": choice.text})
	return {"active": true, "dialogue_id": definition.id, "session_id": session_id,
		"revision": revision, "driver_peer": driver_peer, "node_id": beat.id,
		"speaker": beat.speaker, "text": beat.text, "choices": visible_choices,
		"player_count": player_count}
