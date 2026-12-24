extends Interactable
const Art := preload("res://scripts/art/room_art.gd")
@export var discovered_key: String
@onready var _feedback := preload("res://scripts/art/puzzle_response.gd").new()
var _memory := false
var _age := 0.0
var _tick := 0


func _ready() -> void:
	texture_filter = TEXTURE_FILTER_NEAREST
	StoryManager.state_changed.connect(_refresh)
	_refresh()


func _refresh(_revision := 0) -> void:
	_memory = bool(StoryManager.get_global("masks_memory_active", false))
	_feedback.observe(self, _memory, &"arcane-cast" if _memory else &"holy-cast", Vector2(0, -21))
	queue_redraw()


func _process(delta: float) -> void:
	_age += delta
	if _age >= 0.1:
		_tick = (_tick + 1) % 240
		_age = fmod(_age, 0.1)
		queue_redraw()


func _draw() -> void:
	var tone := Color("b4bcff") if _memory else Color("ffe3aa")
	Art.shadow(self, 0, -1, 50)
	Art.light(self, Vector2(0, -17), 67, 61, Color(tone, 0.33 + sin(_tick * PI / 12) * 0.09))
	Art.place(self, Art.ANCHOR, 0, 0, 31, 37, tone)
	var bob := roundi(sin(_tick * PI / 12.0) * 2)
	if _memory:
		Art.place(self, Art.MOON, 0, -31 + bob, 16, 21)
		Art.light(self, Vector2(0, -18), 22, 29, Color(0.65, 0.55, 1.0, 0.78))
	else:
		Art.place(self, Art.FEATHER, 4, -31 + bob, 14, 17)
	# Shift the caption inward, clear of the left stick on narrow screens.
	var label := Vector2(82, -27) if position.y > 230 else Vector2(0, 14)
	Art.plaque(self, "Memory" if _memory else "Present", label, tone, _memory)



func get_prompt(_actor: PlayerController) -> String:
	return "Return to the present" if _memory else "Enter the memory"


func execute_authoritative(_context: InteractionContext) -> InteractionResult:
	var changes := {"masks_memory_active":not bool(StoryManager.get_global("masks_memory_active",false))}
	if not discovered_key.is_empty(): changes[discovered_key] = true
	if not StoryManager.update_variables(changes): return InteractionResult.rejected("The anchor did not answer.")
	SaveManager.request_autosave()
	return InteractionResult.accepted("MEMORY" if changes.masks_memory_active else "PRESENT")
