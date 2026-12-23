class_name PixelSheet
extends RefCounted
## PVFX Foundry 1.4.0 grid manifests: pivot (px), used cells, milliseconds per cell.
## Keep only metadata resident. ResourceLoader shares textures held by active cues.
const CLIPS := {
	&"angel-feathers": [Vector2(28, 17), 21, 70],
	&"angelic-wings": [Vector2(48, 38), 20, 70],
	&"arcane-bolt-flight": [Vector2(50, 16), 8, 60],
	&"arcane-bolt-impact": [Vector2(40, 32), 15, 60],
	&"arcane-cast": [Vector2(32, 34), 13, 70],
	&"attack-glint": [Vector2(24, 24), 12, 60],
	&"blade-beam-slash": [Vector2(48, 32), 11, 65],
	&"bullet-impact": [Vector2(42, 26), 13, 60],
	&"click-ripple": [Vector2(18, 18), 8, 60],
	&"cooking-simmer": [Vector2(24, 45), 20, 80],
	&"counter-hit-burst": [Vector2(48, 48), 10, 65],
	&"crit-hit": [Vector2(48, 40), 11, 70],
	&"death-poof": [Vector2(24, 28), 13, 70],
	&"dust-motes": [Vector2(48, 48), 32, 80],
	&"enrage-flare": [Vector2(32, 54), 12, 75],
	&"fairy-motes": [Vector2(32, 32), 16, 70],
	&"fire-cast": [Vector2(32, 38), 15, 60],
	&"fireball-flight": [Vector2(58, 16), 6, 70],
	&"forge-sparks": [Vector2(34, 42), 14, 60],
	&"gravity-well": [Vector2(56, 50), 24, 70],
	&"ground-flames": [Vector2(32, 33), 16, 75],
	&"heal-plus": [Vector2(23, 38), 13, 70],
	&"hit-spark": [Vector2(32, 32), 8, 80],
	&"holy-cast": [Vector2(32, 28), 16, 60],
	&"holy-lance-flight": [Vector2(64, 14), 8, 70],
	&"holy-lance-impact": [Vector2(46, 34), 17, 70],
	&"ice-cast": [Vector2(32, 28), 16, 60],
	&"ice-shard-flight": [Vector2(50, 16), 6, 70],
	&"ice-shard-impact": [Vector2(48, 31), 14, 70],
	&"laser-beam": [Vector2(12, 12), 8, 60],
	&"lightning-bolt-flight": [Vector2(58, 16), 10, 60],
	&"lightning-bolt-impact": [Vector2(42, 32), 12, 60],
	&"lightning-cast": [Vector2(32, 32), 15, 60],
	&"lock-on-reticle": [Vector2(24, 24), 12, 60],
	&"magic-circle": [Vector2(48, 47), 20, 80],
	&"magic-hit": [Vector2(24, 24), 14, 60],
	&"magic-motes": [Vector2(32, 32), 24, 80],
	&"metal-clang": [Vector2(24, 26), 13, 60],
	&"music-notes": [Vector2(24, 42), 24, 80],
	&"nature-cast": [Vector2(32, 36), 13, 70],
	&"perfect-parry-flash": [Vector2(40, 40), 12, 60],
	&"plasma-bolt-flight": [Vector2(65, 14), 8, 60],
	&"power-up-aura": [Vector2(28, 50), 14, 70],
	&"prayer-motes": [Vector2(32, 56), 24, 80],
	&"punch-hit": [Vector2(17, 21), 11, 60],
	&"quickdraw-slash": [Vector2(52, 32), 11, 70],
	&"rising-embers": [Vector2(32, 96), 30, 80],
	&"rock-shatter": [Vector2(30, 44), 18, 60],
	&"scanner-sweep": [Vector2(52, 30), 24, 70],
	&"shadow-bolt-flight": [Vector2(50, 16), 6, 70],
	&"shadow-bolt-impact": [Vector2(42, 31), 14, 70],
	&"shadow-cast": [Vector2(32, 36), 13, 70],
	&"shadow-tendrils": [Vector2(32, 46), 21, 70],
	&"shield-gain": [Vector2(32, 32), 13, 70],
	&"shuriken-flight": [Vector2(22, 12), 8, 60],
	&"shuriken-impact": [Vector2(34, 18), 12, 60],
	&"spear-thrust": [Vector2(12, 16), 10, 60],
	&"star-burst-pickup": [Vector2(20, 26), 13, 60],
	&"super-flash-ring": [Vector2(48, 48), 14, 60],
	&"thorn-shot-flight": [Vector2(46, 14), 8, 70],
	&"thorn-shot-impact": [Vector2(46, 16), 17, 70],
	&"void-implosion": [Vector2(48, 48), 21, 70],
	&"water-bolt-flight": [Vector2(40, 14), 6, 70],
	&"water-bolt-impact": [Vector2(50, 26), 18, 70],
	&"water-cast": [Vector2(32, 28), 13, 70],
	&"water-sparkle": [Vector2(48, 24), 24, 80],
	&"x-slash": [Vector2(40, 40), 11, 65],
}

var texture: Texture2D
var pivot: Vector2
var cell: Vector2
var columns: int
var count: int
var seconds: float

func _init(key: StringName) -> void:
	var spec: Array = CLIPS[key]
	texture = load("res://art/pvfx/%s.png" % key)
	pivot = spec[0]
	count = spec[1]
	seconds = int(spec[2]) * 0.001
	columns = mini(count, 8)
	cell = texture.get_size() / Vector2(columns, ceili(float(count) / columns))

func draw(canvas: CanvasItem, frame: int, origin: Vector2, zoom := 1.0, tint := Color.WHITE) -> void:
	var uv := Vector2(frame % columns, floorf(float(frame) / columns)) * cell
	var dest := Rect2((origin - pivot * zoom).round(), (cell * zoom).round())
	canvas.draw_texture_rect_region(texture, dest, Rect2(uv, cell), tint)

## For time-locked animations. A late frame skips ahead without extending the turn.
func draw_progress(canvas: CanvasItem, progress: float, origin: Vector2, zoom := 1.0, tint := Color.WHITE) -> void:
	if progress >= 0.0 and progress < 1.0:
		draw(canvas, mini(floori(progress * count), count - 1), origin, zoom, tint)
