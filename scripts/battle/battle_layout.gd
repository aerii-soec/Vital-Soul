extends Control
## Allocate from the safe viewport only. Touch, log text and visible actions
## cannot affect these slots. Children still use the original logical canvas.
signal layout_changed
@onready var arena: Control = $BattleArena
@onready var portrait: Control = $EnemyPresentation
@onready var ui: Control = $BattleUI
@onready var status: Control = $Status

func _enter_tree() -> void:
	theme = MidnightUI.skin()

func _ready() -> void:
	resized.connect(arrange)
	get_parent().safe_area_changed.connect(arrange.call_deferred)
	arrange()

func arrange() -> void:
	if not is_node_ready() or not is_inside_tree() or size.x <= 0 or size.y <= 0: return
	# An asymmetric display notch must not move the physical centerline.
	var center := get_viewport_rect().size.x * 0.5 - global_position.x
	var span := 2 * minf(center, size.x - center)
	var x := center - span * 0.5
	# Minimum includes status, log and two independent 44 px touch rows.
	var footer := clampf(roundf(size.y * 0.37), 128, 176)
	var gap := clampf(roundf(size.y * 0.022), 6, 12)
	var top := size.y - footer - gap
	var arena_height := minf(roundf(size.y * 0.42), top - 54.0)
	# Tall viewports can put controls below the arena. This decision uses
	# aspect and available space only, even on a device without touch support.
	var tall := top - span * 0.9 / BattleModel.ARENA_SIZE.aspect() > 360
	var fraction := 0.90 if tall else 0.61
	arena_height = minf(arena_height, floorf(span * fraction / BattleModel.ARENA_SIZE.aspect()) + 8)
	var portrait_height := minf(top - arena_height, 104)
	var arena_y := roundf((top + portrait_height - arena_height) * 0.5)
	if tall: arena_y = roundf((top - arena_height) * 0.55)
	portrait.position = Vector2(x, arena_y - portrait_height)
	portrait.size = Vector2(span, portrait_height)
	arena.position = Vector2(x, arena_y)
	arena.size = Vector2(span, arena_height)
	ui.position = Vector2(x, size.y - footer)
	ui.size = Vector2(span, footer)
	status.position = Vector2(x, 0)
	status.size = Vector2(span, portrait_height)
	layout_changed.emit()

func stick_rect(requested: float, right: bool) -> Rect2:
	# Fit the user's chosen size in the free gutter beside the largest possible
	# envelope, including space for shake and the external corner ornaments.
	var free: float = (arena.size.x - arena.max_extent().x) * 0.5
	var below := ui.position.y - (arena.position.y + arena.size.y)
	var diameter := floorf(minf(requested, maxf(free - 14, below - 12)))
	diameter = minf(diameter, arena.size.y - 6) if below < diameter + 12 else diameter
	diameter = maxf(1, diameter)
	var y := ui.position.y - diameter - 6
	return Rect2(size.x - diameter - 3 if right else 3.0, y, diameter, diameter)
