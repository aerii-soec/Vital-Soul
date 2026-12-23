@tool
extends Node2D
const Art := preload("res://scripts/art/room_art.gd")
## Native pixel materials, static props and ribbons; no background particle simulation.
@export_range(0,7) var kind := 0
const BENCH := preload("res://art/environment/props/midnight/v3/bench.png")
const LAMP := preload("res://art/environment/props/midnight/v3/lamp.png")
func _ready() -> void:
	if not Engine.is_editor_hint(): StoryManager.state_changed.connect(func(_revision: int) -> void: queue_redraw())
func _draw() -> void:
	var state := 0 if Engine.is_editor_hint() else int(StoryManager.get_global("yhuan_fracture_state", 0))
	var bypassed := _flag("yhuan_dropout_bypassed")
	# Leave a clean sightline between the physical clues and their controls.
	for x in [96, 176, 448, 528]:
		Art.shadow(self, x + 30, 137, 83)
		draw_texture(BENCH, Vector2(x, 112), Color("798097"))
		draw_texture(LAMP, Vector2(x + 4, 70), Color("747688"))
		Art.light(self, Vector2(x + 14, 79), 69, 63, Color(Art.HONEY, 0.2))
	for x in [60, 159, 481, 580]:
		var length: int = 68 + x % 41
		draw_line(Vector2(x - 9, 0), Vector2(x, length - 36), Color("756d7c"))
		Art.place(self, Art.PUPPET if x < 320 else Art.JESTER, x, length, 22, 39, Color("adabc7"))
	if kind in [1, 2]:
		var solved := _flag("yhuan_clock_complete")
		var status: String = ["STABLE / RECOVERY READY", "UNSTABLE / RETRY 1", "CRITICAL / RETRY 2", "DROPOUT / STOP"][clampi(state, 0, 3)]
		if bypassed: status = "MANUAL BYPASS"
		if solved: status = "LINKAGE RESTORED"
		draw_string(ThemeDB.fallback_font, Vector2(168, 47), status, HORIZONTAL_ALIGNMENT_CENTER, 304, 12, Color("f6e9d8"))
		for x in [246, 320, 394]:
			Art.shadow(self, x, 139, 61)
			Art.place(self, Art.CLOCK, x, 136, 47, 75, Color("e3cedb") if solved else Color("a39fb5"))
		# The middle shaft has a physical gap until the link is restored.
		for from in [225, 337]:
			draw_line(Vector2(from, 140), Vector2(from + 78, 140), Color("996239"), 4)
			draw_line(Vector2(from, 139), Vector2(from + 78, 139), Color("e4ba73"))
		if solved:
			draw_line(Vector2(303, 140), Vector2(337, 140), Color("ffdf86"), 4)
			Art.light(self, Vector2(320, 139), 63, 24, Art.HONEY)
	elif kind == 3:
		var lit := not _flag("yhuan_house_complete")
		Art.shadow(self, 320, 151, 133)
		Art.place(self, Art.HOUSE, 320, 150, 105, 94, Color("dfc7bb") if lit else Color("384875"))
		Art.light(self, Vector2(320, 146), 112, 34, Art.HONEY if lit else Color(Art.FROST, 0.19))
	elif kind == 4:
		Art.shadow(self, 320, 130, 134, 23)
		Art.place(self, Art.MUSIC_BOX, 320, 129, 117, 78)
		# The silence is the intended third slot, including after restoration.
		var notes := ["I", "II", "-", "IV"]
		if _flag("yhuan_music_complete"):
			Art.light(self, Vector2(315, 108), 113, 63, Art.HONEY)
		for i in 4:
			draw_string(ThemeDB.fallback_font, Vector2(268 + i * 25, 145), notes[i], HORIZONTAL_ALIGNMENT_CENTER, 25, 12, Color("ffe3a4"))
	elif kind >= 5:
		Art.shadow(self, 320, 161, 348, 38)
		Art.stage(self, Art.HOLLOW, 320, 164, Color("c7c8de"))
		Art.light(self, Vector2(320, 146), 224, 44, Color(Art.FROST, 0.19))
	if kind == 7:
		Art.place(self, Art.LANTERN, 320, 119, 36, 68)
		Art.light(self, Vector2(320, 92), 94, 88, Art.FROST)
		draw_string(ThemeDB.fallback_font, Vector2(200, 140), "PULSE STATE: WAITING", HORIZONTAL_ALIGNMENT_CENTER, 240, 11, Color("b7cddd"))


func _flag(key: String) -> bool:
	return not Engine.is_editor_hint() and bool(StoryManager.get_global(key, false))
