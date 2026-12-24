extends Control
## The same opening shot stays behind the real loader and menu. This scene
## needs neither a packed world nor a second instance of the battle UI.
const UI := preload("res://scripts/ui/midnight_ui.gd")
const Art := preload("res://scripts/ui/title_art.gd")
const HALL := preload("res://art/environment/battle/arrival_sanctum.png")
const WORDMARK := "VITAL SOUL"
const MARGIN := 12
const PANEL_HEIGHT := 100
const PANEL_WIDTH := 760
var menu_panel: Control
var show_title := true:
	set(value):
		show_title = value
		set_process(value)
		queue_redraw()
var _time := 0.0
var _aura := GradientTexture2D.new()


func _ready() -> void:
	texture_filter = TEXTURE_FILTER_NEAREST
	_aura.width = 96
	_aura.height = 96
	_aura.fill = GradientTexture2D.FILL_RADIAL
	_aura.fill_from = Vector2(0.5, 0.5)
	_aura.fill_to = Vector2(0.5, 0)
	_aura.gradient = Gradient.new()
	_aura.gradient.colors = PackedColorArray([Color.WHITE, Color(1, 1, 1, 0)])
	_aura.gradient.offsets = PackedFloat32Array([0, 1])
	resized.connect(queue_redraw)


func _process(delta: float) -> void:
	var last := floori(_time * 12)
	_time += minf(delta, 0.25)
	if floori(_time * 12) != last: queue_redraw()


func bounds() -> Rect2:
	var safe := MobileSafeArea.viewport_safe_rect(get_viewport()).intersection(Rect2(Vector2.ZERO, size))
	return safe.grow(-MARGIN)


func panel_rect() -> Rect2:
	if is_instance_valid(menu_panel): return menu_panel.get_global_rect()
	var safe := bounds()
	var width := minf(PANEL_WIDTH, safe.size.x)
	return Rect2(roundf(safe.get_center().x - width * 0.5), safe.end.y - PANEL_HEIGHT, width, PANEL_HEIGHT)


static func heading(on: Control, area: Rect2, title: String, detail: String, loading := false) -> void:
	var y := roundf(area.get_center().y)
	var left := area.position.x
	if loading:
		on.draw_texture(UI.icon(5), Vector2(left, y - 9), UI.GOLD)
	else:
		UI.diamond(on, Vector2(left + 8, y), 6, UI.GOLD)
		UI.diamond(on, Vector2(left + 8, y), 2, UI.GOLD)
	var start := left + 25.0
	UI.caption(on, title, Vector2(start, y), UI.GOLD)
	var end := area.end.x - UI.text_width(detail, true)
	UI.caption(on, detail, Vector2(end, y), UI.PAPER, true)
	var x := start + UI.text_width(title) + 10
	if end - x > 17:
		on.draw_rect(Rect2(x, y, end - x - 11, 1), UI.RULE)
		UI.diamond(on, Vector2(end - 11, y), 3, UI.SILVER)


func _draw() -> void:
	draw_rect(Rect2(Vector2.ZERO, size), UI.INK)
	var panel := panel_rect()
	var safe := bounds()
	var h := maxf(100.0, panel.position.y - safe.position.y)
	var depth := roundf(maxf(size.x / HALL.get_size().aspect(), size.y * 0.76))
	var width := roundf(depth * HALL.get_size().aspect())
	var top := minf(0.0, roundf(size.y * 0.34 - depth * 0.44))
	draw_texture_rect(HALL, Rect2(roundf((size.x - width) * 0.5), top, width, depth), false)
	var fade := top + depth * 0.67
	var transparent := Color(UI.INK, 0.0)
	draw_polygon(PackedVector2Array([Vector2(0, fade), Vector2(size.x, fade),
			Vector2(size.x, top + depth), Vector2(0, top + depth)]),
			PackedColorArray([transparent, transparent, UI.INK, UI.INK]))
	if not show_title:
		draw_rect(Rect2(Vector2.ZERO, size), Color(UI.INK, 0.60))
		return
	var center := Vector2(roundf(safe.get_center().x), roundf(safe.position.y + h * 0.5))
	var compact := h < 192 or safe.size.x < 420
	_dust()
	_crest(center - Vector2(0, 39 if compact else 57), 1 if compact else 2)
	_lettering(center + Vector2(0, 12 if compact else 20), clampi(floori(safe.size.x / 99), 2, 3 if compact else 4))


func _lettering(at: Vector2, zoom: int) -> void:
	var width := UI.text_width(WORDMARK) - 2
	var baseline := at + Vector2(roundf(-width * zoom * 0.5), 5 * zoom)
	for offset in [Vector2(-2, 0), Vector2(2, 0), Vector2(0, -2), Vector2(0, 6),
			Vector2(-2, 4), Vector2(2, 4), Vector2(0, 4), Vector2(0, 2), Vector2.ZERO]:
		var color := UI.INK
		if offset == Vector2(0, 4): color = Color("9b5140")
		elif offset == Vector2(0, 2): color = UI.GOLD
		elif offset == Vector2.ZERO: color = UI.PAPER
		draw_set_transform(baseline + offset, 0, Vector2.ONE * zoom)
		draw_string(UI.FONT, Vector2.ZERO, WORDMARK, HORIZONTAL_ALIGNMENT_LEFT, -1, UI.TYPE, color)
	draw_set_transform(Vector2.ZERO)
	var y := at.y + zoom * 5 + 26
	var title := "THE ARRIVAL"
	var half := roundf(UI.text_width(title) * 0.5)
	UI.caption(self, title, Vector2(at.x - half + 1, y + 2), UI.INK)
	UI.caption(self, title, Vector2(at.x - half + 1, y), UI.GOLD)
	for side in [-1, 1]:
		var p := Vector2(at.x + side * (half + 16), y)
		UI.diamond(self, p, 4, UI.GOLD)
		var length := mini(84, maxi(8, roundi(width * zoom / 2 - half - 24)))
		draw_rect(Rect2(p + Vector2(6 if side > 0 else -6 - length, 0), Vector2(length, 1)), UI.GOLD)
		UI.diamond(self, p + Vector2(side * (length + 8), 0), 2, UI.GOLD)


func _crest(at: Vector2, zoom: int) -> void:
	var beat := pow(maxf(0.0, cos(_time * 3.2)), 8.0)
	at.y += roundf(2 * sin(_time * 1.6))
	draw_texture_rect(_aura, Rect2(at - Vector2(88, 61), Vector2(176, 122)), false, Color(1.0, 0.49, 0.12, 0.17 + beat * 0.22))
	var wing := Art.sprite("wing")
	var extent := wing.get_size() * zoom
	for side in [-1, 1]:
		var corner := at + Vector2(-extent.x - 6 * zoom if side < 0 else 6 * zoom, -extent.y * 0.75)
		draw_texture_rect(wing, Rect2(corner.round(), Vector2(-extent.x * side, extent.y)), false)
	var gem := Art.sprite("gem")
	var gem_size := gem.get_size() * zoom + Vector2.ONE * roundf(beat) * 2
	draw_texture_rect(gem, Rect2((at - gem_size * 0.5).round(), gem_size), false)
	for side in [-1, 1]:
		var p := at + Vector2(0, side * (gem_size.y * 0.5 + 6))
		UI.diamond(self, p.round(), 3, UI.GOLD)


func _dust() -> void:
	for i in 45:
		var phase := fposmod(i * 0.743 + _time * (0.037 + 0.005 * (i % 7)), 1.0)
		var p := Vector2(size.x * fposmod(i * 0.3819, 1.0) + 7.0 * sin(phase * TAU + i),
				size.y * (0.71 - 0.7 * phase)).round()
		var alpha := sin(phase * PI) * (0.55 + cos(i + _time * 2.0) * 0.32)
		var tint := Color(UI.GOLD if i % 4 else UI.PAPER, alpha)
		draw_rect(Rect2(p, Vector2.ONE), tint)
		if i % 5 == 0:
			draw_texture_rect(_aura, Rect2(p - Vector2(5, 5), Vector2(11, 11)), false, Color(tint, alpha * 0.35))
			if alpha > 0.62:
				draw_rect(Rect2(p - Vector2(1, 0), Vector2(3, 1)), tint)
				draw_rect(Rect2(p - Vector2(0, 2), Vector2(1, 5)), tint)
