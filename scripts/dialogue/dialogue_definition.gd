class_name DialogueDefinition
extends RefCounted
## JSON is the authoring boundary. Runtime beats/choices use typed models.

class Choice extends RefCounted:
	var id: String
	var text: String
	var next: String
	var condition: Dictionary = {}
	var writes: Dictionary = {}

class Beat extends RefCounted:
	var id: String
	var kind: String
	var speaker: String
	var text: String
	var next: String
	var otherwise: String
	var condition: Dictionary = {}
	var writes: Dictionary = {}
	var choices: Array[Choice] = []

var id: String
var start: String
var beats: Dictionary[String, Beat] = {}
var finish_events: Array[String] = []
var error: String = ""

static func from_file(path: String) -> DialogueDefinition:
	var result := DialogueDefinition.new()
	if not path.begins_with("res://data/dialogue/") or not path.ends_with(".json") or ".." in path:
		result.error = "Dialogue must be a JSON file under res://data/dialogue/."
		return result
	if not FileAccess.file_exists(path):
		result.error = "Dialogue file does not exist: " + path
		return result
	var parser := JSON.new()
	if parser.parse(FileAccess.get_file_as_string(path)) != OK or not parser.data is Dictionary:
		result.error = "Invalid dialogue JSON: " + path
		return result
	result._parse(parser.data)
	return result

func _parse(data: Dictionary) -> void:
	if not data.get("id") is String or not data.get("start") is String or not data.get("nodes") is Array:
		error = "Dialogue needs id, start and a nodes array."
		return
	id = data.id
	start = data.start
	if id.is_empty() or data.nodes.is_empty() or data.nodes.size() > 256:
		error = "Dialogue id/nodes are empty or too large."
		return
	for raw in data.nodes:
		if not raw is Dictionary or not raw.get("id") is String or raw.id.is_empty() or beats.has(raw.id):
			error = "Every node needs a unique id."
			return
		var beat := Beat.new()
		beat.id = raw.id
		if not raw.get("type", "line") is String:
			error = "Node type must be a string."
			return
		beat.kind = raw.get("type", "line")
		if beat.kind not in ["line", "branch", "end"]:
			error = "Unknown node type."
			return
		for key in ["speaker", "text", "next", "else"]:
			if not raw.get(key, "") is String:
				error = "Node text and links must be strings."
				return
		beat.speaker = raw.get("speaker", "")
		beat.text = raw.get("text", "")
		beat.next = raw.get("next", "")
		beat.otherwise = raw.get("else", "")
		if not valid_condition(raw.get("when", {})) or not valid_writes(raw.get("set", {})):
			error = "Invalid node condition or story variable writes."
			return
		beat.condition = raw.get("when", {})
		beat.writes = raw.get("set", {})
		if beat.kind == "branch" and not beat.writes.is_empty():
			error = "Put story writes on line/end nodes or choices, not branch nodes."
			return
		if not raw.get("choices", []) is Array or raw.get("choices", []).size() > 8:
			error = "Choices must be an array of at most eight entries."
			return
		for item in raw.get("choices", []):
			if not item is Dictionary or not item.get("id") is String or not item.get("text") is String or not item.get("next") is String:
				error = "Each choice needs id, text and next."
				return
			if item.id.is_empty() or not valid_condition(item.get("when", {})) or not valid_writes(item.get("set", {})):
				error = "Invalid choice."
				return
			for previous in beat.choices:
				if previous.id == item.id:
					error = "Duplicate choice id."
					return
			var choice := Choice.new()
			choice.id = item.id
			choice.text = item.text
			choice.next = item.next
			choice.condition = item.get("when", {})
			choice.writes = item.get("set", {})
			beat.choices.append(choice)
		beats[beat.id] = beat
	if not beats.has(start):
		error = "Start node does not exist."
		return
	for beat in beats.values():
		var links: Array[String] = [beat.next, beat.otherwise]
		for choice in beat.choices:
			links.append(choice.next)
		for link in links:
			if not link.is_empty() and not beats.has(link):
				error = "Missing dialogue node: " + link
				return
		if beat.kind == "branch" and (beat.next.is_empty() or beat.otherwise.is_empty()):
			error = "Branch needs next and else links."
			return
	if not data.get("on_finish", []) is Array:
		error = "on_finish must contain event names."
		return
	for event in data.get("on_finish", []):
		if not event is String or event.is_empty():
			error = "Invalid completion event."
			return
		finish_events.append(event)

static func valid_writes(value: Variant) -> bool:
	if not value is Dictionary:
		return false
	for key in value:
		if not key is String or key.is_empty() or not scalar(value[key]) or (value[key] is float and value[key] != floor(value[key])):
			return false
		var name: String = String(key).trim_prefix("global.").trim_prefix("player.")
		if not name.is_valid_identifier(): return false
	return true

static func scalar(value: Variant) -> bool:
	return value is bool or value is String or value is int or (value is float and is_finite(value))

static func valid_condition(value: Variant, depth: int = 0) -> bool:
	if not value is Dictionary or depth > 12:
		return false
	if value.is_empty():
		return true
	for group in ["all", "any"]:
		if value.has(group):
			if value.size() != 1 or not value[group] is Array:
				return false
			for child in value[group]:
				if not valid_condition(child, depth + 1):
					return false
			return true
	if value.has("not"):
		return value.size() == 1 and valid_condition(value["not"], depth + 1)
	return value.get("key") is String and (value.key == "player_count" or value.key.begins_with("story.") or value.key.begins_with("global.") or value.key.begins_with("player.")) and value.get("op") in ["==", "!=", ">", ">=", "<", "<="] and scalar(value.get("value"))

static func matches(condition: Dictionary, variables: Dictionary, player_count: int) -> bool:
	if condition.is_empty():
		return true
	if condition.has("all"):
		for child in condition.all:
			if not matches(child, variables, player_count): return false
		return true
	if condition.has("any"):
		for child in condition.any:
			if matches(child, variables, player_count): return true
		return false
	if condition.has("not"):
		return not matches(condition["not"], variables, player_count)
	var actual: Variant = player_count if condition.key == "player_count" else variables.get(String(condition.key).trim_prefix("story."))
	var expected: Variant = condition.value
	match condition.op:
		"==": return actual == expected
		"!=": return actual != expected
	if not (actual is int or actual is float) or not (expected is int or expected is float):
		return false
	match condition.op:
		">": return actual > expected
		">=": return actual >= expected
		"<": return actual < expected
		"<=": return actual <= expected
	return false

static func apply_writes(variables: Dictionary, writes: Dictionary) -> void:
	for key in writes:
		var value: Variant = int(writes[key]) if writes[key] is float else writes[key]
		variables[key] = value
		if String(key).begins_with("global."):
			variables[String(key).trim_prefix("global.")] = value
		elif not String(key).begins_with("player."):
			variables["global." + String(key)] = value
