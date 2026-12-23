extends Node2D
## Local-only, fixed-size cue layer. Source cells, pivots and times from PVFX Foundry 1.4.
const LIMIT := 5
const CLIPS := {
	&"hit-spark": [preload("res://art/pvfx/hit-spark.png"), Vector2(64, 64), Vector2(32, 32), 8, 8, 0.080],
	&"counter-hit-burst": [preload("res://art/pvfx/counter-hit-burst.png"), Vector2(96, 96), Vector2(48, 48), 8, 10, 0.065],
	&"heal-plus": [preload("res://art/pvfx/heal-plus.png"), Vector2(46, 48), Vector2(23, 38), 8, 13, 0.070],
	&"attack-glint": [preload("res://art/pvfx/attack-glint.png"), Vector2(48, 48), Vector2(24, 24), 8, 12, 0.060],
	&"super-flash-ring": [preload("res://art/pvfx/super-flash-ring.png"), Vector2(96, 96), Vector2(48, 48), 8, 14, 0.060],
	&"death-poof": [preload("res://art/pvfx/death-poof.png"), Vector2(48, 48), Vector2(24, 28), 8, 13, 0.070],
	&"click-ripple": [preload("res://art/pvfx/click-ripple.png"), Vector2(37, 37), Vector2(18, 18), 8, 8, 0.060],
	&"star-burst-pickup": [preload("res://art/pvfx/star-burst-pickup.png"), Vector2(40, 40), Vector2(20, 26), 8, 13, 0.060],
	&"magic-motes": [preload("res://art/pvfx/magic-motes.png"), Vector2(64, 64), Vector2(32, 32), 8, 24, 0.080],
	&"dust-motes": [preload("res://art/pvfx/dust-motes.png"), Vector2(96, 96), Vector2(48, 48), 8, 32, 0.080],
	&"enrage-flare": [preload("res://art/pvfx/enrage-flare.png"), Vector2(64, 64), Vector2(32, 54), 8, 12, 0.075],
	&"shield-gain": [preload("res://art/pvfx/shield-gain.png"), Vector2(64, 64), Vector2(32, 32), 8, 13, 0.070],
}

class Cue:
	var clip: Array
	var origin: Vector2
	var tint: Color
	var zoom: float
	var age := 0.0
	var frame := 0
	var looping := false

var _cues: Array[Cue] = []

func _ready() -> void:
	texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	visibility_changed.connect(_visibility)
	_visibility()

func _visibility() -> void:
	if not is_visible_in_tree():
		for i in range(_cues.size() - 1, -1, -1):
			if not _cues[i].looping: _cues.remove_at(i)
		queue_redraw()
	set_process(is_visible_in_tree() and not _cues.is_empty())

func play(key: StringName, origin: Vector2, zoom := 1.0, tint := Color.WHITE, looping := false, offset := 0.0) -> void:
	if not looping and not is_visible_in_tree(): return
	if _cues.size() >= LIMIT: _cues.pop_front()
	var cue := Cue.new()
	cue.clip = CLIPS[key]
	cue.origin = origin.round()
	cue.tint = tint
	cue.zoom = zoom
	cue.looping = looping
	cue.age = offset
	_cues.append(cue)
	set_process(is_visible_in_tree())
	queue_redraw()

func _process(delta: float) -> void:
	for i in range(_cues.size() - 1, -1, -1):
		var cue := _cues[i]
		cue.age += delta
		var frame := floori(cue.age / float(cue.clip[5]))
		var count := int(cue.clip[4])
		if frame >= count and not cue.looping:
			_cues.remove_at(i)
			queue_redraw()
		elif cue.frame != frame % count:
			cue.frame = frame % count
			queue_redraw()
	if _cues.is_empty(): set_process(false)

func _draw() -> void:
	for cue in _cues:
		var cell: Vector2 = cue.clip[1]
		var pivot: Vector2 = cue.clip[2]
		var columns := int(cue.clip[3])
		var uv := Vector2(cue.frame % columns, floorf(float(cue.frame) / columns)) * cell
		var rect := Rect2((cue.origin - pivot * cue.zoom).round(), (cell * cue.zoom).round())
		draw_texture_rect_region(cue.clip[0], rect, Rect2(uv, cell), cue.tint)
