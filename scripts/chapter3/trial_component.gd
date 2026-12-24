extends Interactable
## Renz's trial mechanisms. Preserve authored options, with safe fallbacks for
## Android scene exports that fail to restore per-instance script properties.
@export_enum("Counterweight", "Ramp", "BracePin", "ReleaseLever", "Deflector", "Ram") var mechanism: int = 0
@export var state_key: String
@export var snap_positions: Array[Vector2] = []
@export var labels: PackedStringArray = []

const Art := preload("res://scripts/art/room_art.gd")
@onready var _response := preload("res://scripts/art/puzzle_response.gd").new()
var _origin := Vector2.ZERO
var _slide := Vector2.ZERO
var _motion: Tween

# The interaction_id is defined on Interactable and is required for a prompt
# and room registration. Use it as a stable fallback when *derived* exports
# (mechanism/state_key/labels) are lost from an Android build.
func _kind() -> int:
	match String(interaction_id):
		"leverage_chamber_weighta", "leverage_chamber_weightb": return 0
		"leverage_chamber_ramp": return 1
		"leverage_chamber_supportingpin": return 2
		"leverage_chamber_releasemass": return 3
		"impact_corridor_deflector": return 4
		"impact_corridor_releaseram": return 5
	return mechanism

func _key() -> String:
	if not state_key.is_empty(): return state_key
	match String(interaction_id):
		"leverage_chamber_weighta": return "renz_weight_a"
		"leverage_chamber_weightb": return "renz_weight_b"
		"leverage_chamber_ramp": return "renz_ramp"
		"leverage_chamber_supportingpin": return "renz_brace_pin"
		"impact_corridor_deflector": return "renz_deflector"
	return ""

func _choices() -> PackedStringArray:
	var defaults := PackedStringArray()
	match String(interaction_id):
		"leverage_chamber_weighta", "leverage_chamber_weightb":
			defaults = PackedStringArray(["Parked", "Short arm", "Long arm"])
		"leverage_chamber_ramp":
			defaults = PackedStringArray(["Raised", "Lowered"])
		"leverage_chamber_supportingpin":
			defaults = PackedStringArray(["Locked", "Withdrawn"])
		"leverage_chamber_releasemass":
			defaults = PackedStringArray(["Release"])
		"impact_corridor_deflector":
			defaults = PackedStringArray(["Straight catch", "Upper reinforced target", "Lower catch"])
	# Preserve scene-authored labels if they have the expected count.
	if defaults.is_empty() or labels.size() == defaults.size(): return labels
	return defaults

func _snaps() -> Array[Vector2]:
	if not snap_positions.is_empty(): return snap_positions
	match String(interaction_id):
		"leverage_chamber_weighta":
			return [Vector2.ZERO, Vector2(48, 0), Vector2(96, 0)]
		"leverage_chamber_weightb":
			return [Vector2.ZERO, Vector2(-40, 0), Vector2(-80, 0)]
	return []

func _ready() -> void:
	texture_filter = TEXTURE_FILTER_NEAREST
	_origin = position
	StoryManager.state_changed.connect(_refresh)
	_refresh()

func _refresh(_revision: int = 0) -> void:
	var key := _key()
	var value := int(StoryManager.get_global(key, 0)) if not key.is_empty() else 0
	var changed := _response.observe(self, value, &"attack-glint", Vector2(0, -19), 0.78)
	var previous := position + _slide
	var choices: Array[Vector2] = _snaps()
	if not choices.is_empty():
		var index := clampi(int(StoryManager.get_global(_key(), 0)), 0, choices.size() - 1)
		position = _origin + choices[index]
		if changed:
			# The authoritative snap is immediate. Ease only the iron weight.
			if _motion:
				_motion.kill()
			_slide = previous - position
			_motion = create_tween()
			_motion.tween_method(_slide_to, _slide, Vector2.ZERO, 0.22).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
	queue_redraw()

func _slide_to(offset: Vector2) -> void:
	_slide = offset.round()
	queue_redraw()


func execute_authoritative(_context: InteractionContext) -> InteractionResult:
	var kind := _kind()
	if kind == 3:
		if StoryManager.get_global("renz_puzzle_1_complete", false):
			return InteractionResult.accepted("The balanced bridge is already lowered.")
		if int(StoryManager.get_global("renz_weight_a", 0)) != 2 or int(StoryManager.get_global("renz_weight_b", 0)) != 1 or int(StoryManager.get_global("renz_ramp", 0)) != 1 or int(StoryManager.get_global("renz_brace_pin", 0)) != 1:
			return InteractionResult.rejected("The mass barely moves. Compare the fulcrum, lever arms, ramp and supporting pin.")
		if not StoryManager.set_global("renz_puzzle_1_complete", true):
			return InteractionResult.rejected("Unable to save the bridge state.")
		SaveManager.request_autosave()
		DialogueManager.start_shared("res://data/dialogue/chapter3/renz/leverage_solved.json", 1)
		return InteractionResult.accepted("The central mass pivots. The bridge settles across the gap.")
	if kind == 5:
		var world := get_tree().get_first_node_in_group("active_game_world")
		if world == null or not world.get_node("CutsceneDirector").reserve_checkpoint():
			return InteractionResult.rejected("The ram is not available.")
		var direction := int(StoryManager.get_global("renz_deflector", 0))
		_fire.call_deferred(world, direction)
		return InteractionResult.accepted()
	var key := _key()
	var choices := _choices()
	if key.is_empty() or choices.is_empty():
		push_error("Unconfigured Renz mechanism: %s (kind=%d, key=%s, labels=%d)" % [String(interaction_id), kind, key, labels.size()])
		return InteractionResult.rejected("This trial mechanism is not configured.")
	var value := posmod(int(StoryManager.get_global(key, 0)) + 1, choices.size())
	if not StoryManager.set_global(key, value):
		return InteractionResult.rejected("Unable to change the mechanism state.")
	SaveManager.request_autosave()
	return InteractionResult.accepted(display_name + ": " + choices[value])

func _fire(world: Node, direction: int) -> void:
	if not is_inside_tree() or not is_instance_valid(world): return
	var cinematic: CutsceneDirector = world.get_node("CutsceneDirector")
	var steps: Array[Dictionary] = [{"kind":"quiet"},{"kind":"flags","values":{"renz_ram_direction":direction}},
		{"kind":"effect","actor":"Objects/RamPresentation","level":direction + 1},{"kind":"wait","seconds":1.25}]
	if direction == 1:
		steps.append({"kind":"flags","values":{"renz_puzzle_2_complete":true}})
	steps.append({"kind":"dialogue","file":"res://data/dialogue/chapter3/renz/" + ("impact_solved.json" if direction == 1 else "impact_wrong.json")})
	if await cinematic.run(steps):
		cinematic.finish()
		SaveManager.request_autosave()

func get_prompt(_actor: PlayerController) -> String:
	var choices := _choices()
	if _key().is_empty() or choices.is_empty():
		return display_name
	return display_name.capitalize() + " / " + choices[clampi(int(StoryManager.get_global(_key(), 0)), 0, choices.size() - 1)]


func _draw() -> void:
	var key := _key()
	var value := int(StoryManager.get_global(key, 0)) if not key.is_empty() else 0
	var choices := _choices()
	var state := choices[clampi(value, 0, choices.size() - 1)] if not choices.is_empty() else ""
	var base := Vector2(0, -1)
	Art.shadow(self, 0, 0, 45, 12)
	match _kind():
		0:
			var a := key == "renz_weight_a"
			var start := _origin - position
			var snaps := _snaps()
			if snaps.size() == 3:
				Art.strand(self, Art.Strand.PIPE, start, start + snaps[2], 16, Color("c9c8d6"))
				for seat in snaps:
					Art.place(self, Art.DOCK, start.x + seat.x, 4, 17, 8)
			Art.place(self, Art.WEIGHT, _slide.x, 0, 29, 31)
			# Fix the legend above the rail so the actor and bridge never cover it.
			var title_x := start.x + snaps[2].x * 0.5 if snaps.size() == 3 else 0.0
			Art.plaque(self, ("A " if a else "B ") + state, Vector2(title_x, -46))
		1:
			if value == 0:
				Art.place(self, Art.RAMP, 0, 0, 41, 29)
			else:
				Art.place(self, Art.BRIDGE, 0, 0, 44, 19)
			Art.plaque(self, state, Vector2(-63, -27))
		2:
			Art.place(self, Art.DOCK, 0, 2, 26, 13)
			Art.place(self, Art.PIN, 0, -11 if value == 1 else 1, 20, 30)
			Art.plaque(self, state, Vector2(64, -27))
		4:
			var angle := 0.0 if value == 0 else (-PI / 4 if value == 1 else PI / 4)
			Art.turn(self, Art.DEFLECTOR, base, angle, 42, 30)
			Art.plaque(self, state, Vector2(107, -34))
		_:
			var complete := bool(StoryManager.get_global("renz_puzzle_1_complete" if _kind() == 3 else "renz_puzzle_2_complete", false))
			Art.place(self, Art.LEVER, 0, 0, -30 if complete else 30, 28)
			Art.plaque(self, "Release" if _kind() == 3 else "Fire",
					Vector2(0, -27) if _kind() == 3 else Vector2(57, -1), MidnightUI.GOLD)
