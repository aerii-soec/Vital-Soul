extends Node2D
## Local-only, fixed-size cue layer. Source cells, pivots and times from PVFX Foundry 1.4.
const LIMIT := 5

class Cue:
	var clip: PixelSheet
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
	play_sheet(PixelSheet.new(key), origin, zoom, tint, looping, offset)

func play_sheet(sheet: PixelSheet, origin: Vector2, zoom := 1.0, tint := Color.WHITE, looping := false, offset := 0.0) -> void:
	if not looping and not is_visible_in_tree(): return
	if _cues.size() >= LIMIT: _cues.pop_front()
	var cue := Cue.new()
	cue.clip = sheet
	cue.origin = origin.round()
	cue.tint = tint
	cue.zoom = zoom
	cue.looping = looping
	cue.age = offset
	cue.frame = floori(offset / sheet.seconds) % sheet.count
	_cues.append(cue)
	set_process(is_visible_in_tree())
	queue_redraw()

func _process(delta: float) -> void:
	for i in range(_cues.size() - 1, -1, -1):
		var cue := _cues[i]
		cue.age += delta
		var frame := floori(cue.age / cue.clip.seconds)
		var count := cue.clip.count
		if frame >= count and not cue.looping:
			_cues.remove_at(i)
			queue_redraw()
		elif cue.frame != frame % count:
			cue.frame = frame % count
			queue_redraw()
	if _cues.is_empty(): set_process(false)

func _draw() -> void:
	for cue in _cues:
		cue.clip.draw(self, cue.frame, cue.origin, cue.zoom, cue.tint)
