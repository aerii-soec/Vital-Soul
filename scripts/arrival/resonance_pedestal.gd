extends Interactable
const Art := preload("res://scripts/art/room_art.gd")
@onready var _feedback := preload("res://scripts/art/puzzle_response.gd").new()
var _complete := false
var _time := 0.0
var _tick := 0
var _gate: Node2D

@export var answered: int = 0:
	set(value):
		answered = value
		if is_node_ready():
			_refresh()
		queue_redraw()
		if has_node("Visual"): $Visual.queue_redraw()
@export var required: int = 1:
	set(value):
		required = value
		queue_redraw()
		if has_node("Visual"): $Visual.queue_redraw()

func _ready() -> void:
	_gate = get_parent().get_node_or_null("SealedGate")
	texture_filter = TEXTURE_FILTER_NEAREST
	StoryManager.state_changed.connect(_refresh)
	_refresh()


func _refresh(_revision := 0) -> void:
	_complete = bool(StoryManager.get_global("arrival_resonance_complete", false))
	var changed := _feedback.observe(self, Vector2i(answered, int(_complete)),
			&"holy-cast" if _complete else &"star-burst-pickup", Vector2(0, -39))
	if changed and _complete and _gate:
		_feedback.play(&"holy-cast", to_local(_gate.global_position), 0.86)
	queue_redraw()


func _process(delta: float) -> void:
	_time += delta
	if _time >= 0.1:
		_time = fmod(_time, 0.1)
		_tick = (_tick + 1) % 720
		queue_redraw()


func _draw() -> void:
	var tint := MidnightUI.GOLD if _complete else Color("92d7ff")
	var status := "Gate answered" if _complete else "%d/%d Souls answered" % [answered, required]
	var point := Vector2(0, -40)
	Art.light(self, point, 84, 82, Color(tint, 0.38 + 0.1 * sin(_tick * 0.46)))
	Art.place(self, Art.RUNES, 0, 22, 98, 43, Color(tint, 0.75))
	if _gate:
		var end := to_local(_gate.global_position)
		var mid := Vector2(end.x, -34)
		var ribbon := Art.Strand.LIGHT if _complete else Art.Strand.SILK
		Art.strand(self, ribbon, Vector2(-12, 0), mid, 10, tint)
		Art.strand(self, ribbon, mid, end, 10, tint)
		var t := (_tick % 24) / 12.0
		Art.light(self, Vector2.ZERO.lerp(mid, t) if t < 1 else mid.lerp(end, t - 1), 18, 18, tint)
	for i in clampi(required, 1, 4):
		var x := (i - (required - 1) * 0.5) * 14
		Art.place(self, Art.CRYSTAL, x, 20, 12, 13,
				Color.WHITE if i < answered or _complete else Color("5a637c"))
	Art.plaque(self, status, Vector2(0, -69), tint, _complete)


func execute_authoritative(context: InteractionContext) -> InteractionResult:
	if not StoryManager.get_global("arrival_leynard_met"):
		return InteractionResult.rejected("Leynard is waiting nearby. Ask him about the pedestal first.")
	var identity := StoryManager.player_id_for_peer(context.actor.peer_id)
	if identity.is_empty(): return InteractionResult.rejected()
	if StoryManager.get_global("arrival_resonance_complete"):
		return InteractionResult.accepted("Every present Soul resonates. The sealed gate answers.")
	if StoryManager.get_player(identity, "arrival_attuned", false):
		return InteractionResult.rejected("Your Soul has already answered.")
	if not StoryManager.set_player(identity, "arrival_attuned", true): return InteractionResult.rejected()
	var director := get_tree().get_first_node_in_group("arrival_flow")
	if director != null: director.recalculate_resonance()
	return InteractionResult.accepted("Every present Soul resonates. The sealed gate answers." if StoryManager.get_global("arrival_resonance_complete") else "%d/%d Souls have answered." % [answered, required])

