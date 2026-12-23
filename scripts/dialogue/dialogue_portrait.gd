class_name DialoguePortrait
extends Control
## One local presentation per box. The host already chose the dialogue and
## branch. No portrait state needs to travel in a snapshot or a save.
const DIRECTORY := "res://art/characters/portraits/"
const CHARACTERS := "res://data/portraits/characters.json"
const EXPRESSIONS := "res://data/portraits/expressions.json"
const CORE := ["neutral", "happy", "worried", "angry", "sad"]
const CACHE_SIZE := 4
const FRAME := 64
const INSET := 4

static var characters: Dictionary
static var cues: Dictionary
var actor := ""
var expression := ""
var _sheets := {}
var _sheet: Texture2D
var _region := Rect2()
var _fade: Tween
var _opacity := 1.0

static func _read(path: String) -> Dictionary:
	if not FileAccess.file_exists(path): return {}
	var entries: Variant = JSON.parse_string(FileAccess.get_file_as_string(path))
	return entries if entries is Dictionary else {}

static func load_catalogue() -> void:
	if characters.is_empty(): characters = _read(CHARACTERS)
	if cues.is_empty(): cues = _read(EXPRESSIONS)

static func expressions(id: String) -> Array:
	var result := CORE.duplicate()
	var extra: String = characters.get(id, {}).get("extra", "")
	if not extra.is_empty(): result.append(extra)
	return result

func _texture(id: String) -> Texture2D:
	var sheet: Texture2D = _sheets.get(id)
	if sheet != null:
		_sheets.erase(id)
	else:
		var path := DIRECTORY + id + ".png"
		if not ResourceLoader.exists(path, "Texture2D"): return null
		sheet = load(path) as Texture2D
		if sheet == null or sheet.get_height() <= 0 or sheet.get_width() < sheet.get_height(): return null
		if _sheets.size() >= CACHE_SIZE: _sheets.erase(_sheets.keys().front())
	_sheets[id] = sheet
	return sheet

func present(view: Dictionary) -> void:
	if not view.get("active", false) or String(view.get("speaker", "")).strip_edges().is_empty():
		clear()
		return
	load_catalogue()
	var graph: Dictionary = cues.get(view.get("dialogue_id", ""), {})
	var cue: String = graph.get(view.get("node_id", ""), "")
	var id := cue.get_slice(".", 0)
	if not characters.has(id):
		clear()
		return
	var sheet := _texture(id)
	if sheet == null:
		clear()
		return
	var names := expressions(id)
	var side := sheet.get_height()
	var index := names.find(cue.get_slice(".", 1))
	# The first square is always this character's neutral portrait.
	if index < 0 or (index + 1) * side > sheet.get_width(): index = 0
	if id == actor and expression == names[index]: return
	if actor != id:
		if _fade != null: _fade.kill()
		_opacity = 0.0
		_fade = create_tween()
		_fade.tween_method(_set_opacity, 0.0, 1.0, 0.12 if actor.is_empty() else 0.09)
	actor = id
	expression = names[index]
	_sheet = sheet
	_region = Rect2(index * side, 0, side, side)
	show()
	queue_redraw()

func clear() -> void:
	if _fade != null:
		_fade.kill()
		_fade = null
	_sheet = null
	actor = ""
	expression = ""
	hide()

func _set_opacity(value: float) -> void:
	_opacity = value
	queue_redraw()

func _draw() -> void:
	if _sheet == null: return
	# Keep the frame opaque during a switch so the panel rule never bleeds through.
	MidnightUI.draw_frame(self, Rect2(Vector2.ZERO, size), "dialogue")
	var inset := Vector2.ONE * INSET
	draw_texture_rect_region(_sheet, Rect2(inset, size - 2 * inset), _region, Color(1, 1, 1, _opacity))
