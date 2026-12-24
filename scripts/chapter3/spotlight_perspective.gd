extends Interactable
## Snap-angle spatial controls; all values are saved/replicated StoryManager scalars.
@export var state_key: String
@export var positions: PackedStringArray = []

# Some exported scenes may load without their per-instance PackedStringArray
# override. Keep the canonical choices in code as a safe fallback so mobile
# players cannot become stuck before the Mirror Gallery.
func _resolved_key() -> String:
	if not state_key.is_empty():
		return state_key
	match String(interaction_id):
		"rehearsal_hall_lamp": return "stanly_lamp_angle"
		"rehearsal_hall_mirror": return "stanly_mirror_angle"
		"rehearsal_hall_reflector": return "stanly_reflector_angle"
		"rehearsal_hall_curtain": return "stanly_curtain_position"
	return ""

func _default_positions(key: String) -> PackedStringArray:
	match key:
		"stanly_lamp_angle":
			return PackedStringArray(["Aim up-right", "Aim right", "Aim down-right"])
		"stanly_mirror_angle":
			return PackedStringArray(["Descending diagonal", "Ascending diagonal", "Vertical"])
		"stanly_reflector_angle":
			return PackedStringArray(["Descending diagonal", "Ascending diagonal", "Horizontal"])
		"stanly_curtain_position":
			return PackedStringArray(["Closed", "Half drawn", "Fully open"])
	return PackedStringArray()

func get_prompt(_actor: PlayerController) -> String:
	var key := _resolved_key()
	var names := positions if positions.size() == 3 else _default_positions(key)
	if names.size() != 3:
		return interaction_prompt
	return display_name + " / " + names[clampi(int(StoryManager.get_global(key, 0)), 0, 2)]


func execute_authoritative(_context: InteractionContext) -> InteractionResult:
	if StoryManager.get_global("stanly_puzzle_2_complete", false):
		return InteractionResult.accepted("The combined shadow remains aligned.")
	var key: String = _resolved_key()
	var choices: PackedStringArray = positions if positions.size() == 3 else _default_positions(key)
	if key.is_empty() or choices.size() != 3:
		push_error("Unconfigured Stanly perspective control: %s, key=%s, positions=%d" % [String(interaction_id), key, positions.size()])
		return InteractionResult.rejected("Perspective control is not configured.")
	var value: int = posmod(int(StoryManager.get_global(key, 0)) + 1, choices.size())
	var values: Dictionary = {key: value}
	var aligned := true
	var expected_angles: Dictionary = {
		"stanly_lamp_angle": 1,
		"stanly_mirror_angle": 0,
		"stanly_reflector_angle": 1,
		"stanly_curtain_position": 2,
	}
	for expected_key in expected_angles:
		var expected: int = int(expected_angles[expected_key])
		var current: int = value if expected_key == key else int(StoryManager.get_global(expected_key, 0))
		if current != expected:
			aligned = false
	if aligned:
		values["stanly_puzzle_2_complete"] = true
	if not StoryManager.update_variables(values):
		return InteractionResult.rejected()
	SaveManager.request_autosave()
	if aligned:
		DialogueManager.start_shared("res://data/dialogue/chapter3/stanly/perspective_solved.json", 1)
	return InteractionResult.accepted(display_name + ": " + choices[value])
