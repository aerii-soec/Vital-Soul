extends CanvasLayer
## Noninteractive presentation, invoked only by the chapter host event.
const CHAPTER_NAMES := {
	1: "FIRST BEAT",
	2: "CONNECTIONS",
	3: "MASKS",
	4: "FRACTURES",
	5: "VITAL",
}
var _fade: Tween

func show_chapter(caption: String = "CHAPTER 1") -> void:
	$Root/SafeArea/Caption/Chapter.text = caption
	# Both CHAPTER N and CHAPTER N COMPLETE use the same canonical subtitle.
	var chapter_number := caption.get_slice(" ", 1).to_int()
	$Root/SafeArea/Caption/Title.text = CHAPTER_NAMES.get(chapter_number, "")
	if _fade != null: _fade.kill()
	$Root.modulate.a = 0.0
	$Root.show()
	_fade = create_tween()
	_fade.tween_property($Root, "modulate:a", 1.0, 0.35)
	_fade.tween_interval(2.0)
	_fade.tween_property($Root, "modulate:a", 0.0, 0.6)
	_fade.tween_callback($Root.hide)
