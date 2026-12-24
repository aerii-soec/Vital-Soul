@tool
extends Node2D
## Optical path in the scene's original three snapped positions. Only story
## state changes the puzzle. The beam shares sockets with the controls.
const Art := preload("res://scripts/art/room_art.gd")
const KEYS := ["stanly_lamp_angle", "stanly_mirror_angle", "stanly_reflector_angle", "stanly_curtain_position"]
const LAMP := Vector2(160, 180)
const MIRROR := Vector2(300, 180)
const PRISM := Vector2(300, 90)
const CURTAIN := Vector2(400, 90)
const PROJECTION := Vector2(490, 90)
const GOLD := Color("ffde94")
var _positions := PackedInt32Array([0, 0, 0, 0])
var _tick := 0
var _time := 0.0
var _fx: Node2D


func _ready() -> void:
	texture_filter = TEXTURE_FILTER_NEAREST
	# Keep the apparatus below actors standing in front of it.
	z_index = -1
	set_process(not Engine.is_editor_hint())
	if not Engine.is_editor_hint():
		_fx = preload("res://scripts/art/puzzle_response.gd").new()
		StoryManager.state_changed.connect(_changed)
		_changed()


func _changed(_revision := 0) -> void:
	for i in 4:
		_positions[i] = clampi(int(StoryManager.get_global(KEYS[i], 0)), 0, 2)
	_fx.observe(self, projects(_positions), &"holy-cast" if projects(_positions) else &"", PROJECTION)
	queue_redraw()


func _process(delta: float) -> void:
	_time += delta
	if _time >= 0.08333:
		_time = fmod(_time, 1.0 / 12.0)
		_tick = (_tick + 1) % 120
		queue_redraw()


## The second control is a faced prism. Its two settings send the incoming
## vertical beam left and right. Reflecting it as a second front mirror used
## to send the accepted solution into the empty left wall.
static func path_for(state: PackedInt32Array) -> PackedVector2Array:
	var path := PackedVector2Array([LAMP])
	if state[0] != 1:
		path.append(LAMP + Vector2(66, 66 * (state[0] - 1)))
		return path
	path.append(MIRROR)
	if state[1] != 0:
		path.append(MIRROR + (Vector2(0, 64) if state[1] == 1 else Vector2(-91, 0)))
		return path
	path.append(PRISM)
	if state[2] != 1:
		path.append(PRISM + (Vector2(-80, 0) if state[2] == 0 else Vector2(0, 51)))
		return path
	path.append(PROJECTION if state[3] == 2 else CURTAIN)
	return path


static func projects(state: PackedInt32Array) -> bool:
	var path := path_for(state)
	return path[path.size() - 1] == PROJECTION


func _draw() -> void:
	var path := path_for(_positions)
	var lit := path[path.size() - 1] == PROJECTION
	for i in range(1, path.size()):
		var start := path[i - 1]
		var end := path[i]
		Art.strand(self, Art.Strand.LIGHT, start, end, 12, GOLD, (_tick / 3 + i) % 2 == 0)
		var t := ((_tick + i * 5) % 15) / 15.0
		Art.light(self, start.lerp(end, t), 28, 27, Color(GOLD, 0.67))
		Art.light(self, end, 49, 47, Color(GOLD, 0.55))
	Art.shadow(self, LAMP.x, LAMP.y + 6, 42)
	Art.place(self, Art.SPOTLIGHT, LAMP.x, LAMP.y + 5, 29, 41)
	Art.light(self, LAMP + Vector2(9, -20), 32, 32, Art.HONEY)
	Art.place(self, Art.MIRROR, MIRROR.x, MIRROR.y + 4, 31, 34, Color("8687a4"))
	var axis: float = [-PI / 4, PI / 4, PI / 2][_positions[1]]
	Art.turn(self, Art.STAGE_MIRROR, MIRROR, axis, 41, 15)
	Art.shadow(self, PRISM.x, PRISM.y + 9, 40)
	Art.place(self, Art.PRISM, PRISM.x, PRISM.y + 10, 38, 42)
	var prism_angle: float = [-PI / 4, PI / 4, 0.0][_positions[2]]
	Art.turn(self, Art.STAGE_MIRROR, PRISM, prism_angle, 39, 13)
	# The draw cord descends to the original interaction point, below the ray.
	Art.strand(self, Art.Strand.SILK, CURTAIN + Vector2(0, 12), Vector2(400, 142), 6)
	Art.place(self, Art.KEY, 400, 153, 26, 19)
	var spread := _positions[3]
	if spread == 0:
		Art.place(self, Art.CURTAIN, 400, 117, 52, 59)
	else:
		for side in [-1, 1]:
			Art.place(self, Art.DRAPE, 400 + side * (9 + spread * 6), 117, -side * 29, 59)
		if spread == 1:
			Art.place(self, Art.CURTAIN, 400, 103, 17, 44)
	if lit:
		Art.light(self, PROJECTION, 110, 101, Art.HONEY)
		Art.place(self, Art.TRAGEDY, 481, 112, 29, 38)
		Art.place(self, Art.COMEDY, 501, 99, 27, 34)
	else:
		Art.place(self, Art.COMEDY, 491, 108, 27, 34, Color("69657f80"))
