extends Control
## Read-only art copies. The source Room never enters the tree: no spawners,
## collisions, audio registration, NPC callbacks, puzzles or room transitions.
const COLORS := [Color("f2b34f"),Color("65d6eb"),Color("b98be9"),Color("86db80")]
const VITAL := Color("e6dce1")
const ART_SCRIPTS := ["res://scripts/art/creator_environment.gd", "res://scripts/art/pulse_heart_environment.gd", "res://scripts/art/fracture_environment.gd", "res://scripts/chapter2/connection_presentation.gd"]
var _viewport: SubViewport
var _image: TextureRect
var _canvas: Node2D
var _signatures := ""
var _progress := 0.0:
	set(value):
		_progress=value
		queue_redraw()
var _walking: Tween
var _animation: Tween
func _ready() -> void:
	mouse_filter=Control.MOUSE_FILTER_IGNORE
	_viewport=SubViewport.new()
	_viewport.size=Vector2i(640,360)
	_viewport.disable_3d=true
	_viewport.world_2d=World2D.new() # Never share copied tiles/canvases with gameplay.
	_viewport.gui_disable_input=true
	_viewport.transparent_bg=false
	_viewport.render_target_update_mode=SubViewport.UPDATE_DISABLED
	add_child(_viewport)
	_image=TextureRect.new()
	_image.show_behind_parent=true # Soul signatures draw over the cached room image.
	_image.texture=_viewport.get_texture()
	_image.texture_filter=CanvasItem.TEXTURE_FILTER_NEAREST
	_image.expand_mode=TextureRect.EXPAND_IGNORE_SIZE
	_image.stretch_mode=TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	_image.mouse_filter=Control.MOUSE_FILTER_IGNORE
	add_child(_image)
	_image.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
func clear() -> void:
	if is_instance_valid(_walking): _walking.kill()
	if is_instance_valid(_animation): _animation.kill()
	if is_instance_valid(_canvas):
		_viewport.remove_child(_canvas)
		_canvas.queue_free()
	_viewport.render_target_update_mode=SubViewport.UPDATE_DISABLED
	_signatures=""
	queue_redraw()
func present(beat: Dictionary) -> void:
	clear()
	_canvas=Node2D.new()
	_viewport.add_child(_canvas)
	var packed := load(String(beat.get("location", ""))) as PackedScene
	if packed != null:
		var room := packed.instantiate()
		# Copy native draw nodes and only the explicitly audited environment scripts.
		# All scripted interactable roots are omitted, regardless of their names.
		for child in room.get_children(): _copy_art(child, _canvas)
		room.free()
	_canvas.modulate=Color.WHITE.darkened(float(beat.get("dim",0.0)))
	if beat.has("actor"): _actor(String(beat.actor))
	if beat.get("protagonist","")=="vital": _actor("vital",bool(beat.get("walk",false)))
	_viewport.render_target_update_mode=SubViewport.UPDATE_WHEN_VISIBLE if beat.get("walk",false) else SubViewport.UPDATE_ONCE
	_signatures=String(beat.get("signatures", ""))
	_progress=0
	if not _signatures.is_empty():
		_animation=create_tween()
		_animation.tween_property(self,"_progress",1.0,3.0)
func _copy_art(source: Node, target: Node) -> void:
	if source is Interactable or source is CollisionObject2D or source is CollisionShape2D or source is Camera2D or source is Light2D or source is Control or source is Marker2D: return
	if not source is Node2D: return
	# Scripted actors that do not inherit Interactable are also excluded. The
	# montage adds actors separately, after the host evaluates survival conditions.
	var script: Script=source.get_script()
	if script != null and script.resource_path not in ART_SCRIPTS: return
	var copy: Node=ClassDB.instantiate(source.get_class())
	if script != null: copy.set_script(script)
	for property in source.get_property_list():
		var key: String=property.name
		if (int(property.usage) & PROPERTY_USAGE_STORAGE) == 0 or key in ["script","owner","unique_name_in_owner","process_mode"]: continue
		copy.set(key,source.get(key))
	if copy is TileMapLayer:
		copy.collision_enabled=false
		copy.navigation_enabled=false
	copy.name=source.name
	copy.process_mode=Node.PROCESS_MODE_DISABLED
	for child in source.get_children(): _copy_art(child,copy)
	target.add_child(copy)
func _actor(id: String, walking: bool = false) -> void:
	# Dedicated editable boss frames are reused, including the existing fallback.
	var path := "res://art/characters/monsters/%s/%s_sprite_frames.tres" % [id,id]
	if not ResourceLoader.exists(path): return
	var visual: Node2D=preload("res://scenes/art/world_art_visual.tscn").instantiate()
	var custom := "res://scripts/art/%s_visual.gd" % id
	if ResourceLoader.exists(custom): visual.set_script(load(custom))
	visual.placeholder=4 if ResourceLoader.exists(custom) else 0
	visual.sprite_frames=load(path)
	visual.animation=&"idle"
	visual.position=Vector2(320,235)
	_canvas.add_child(visual)
	if walking:
		visual.position.x=270
		var sprite:=visual.get_node("AnimatedSprite2D") as AnimatedSprite2D
		if sprite.sprite_frames!=null and sprite.sprite_frames.has_animation(&"walk_right"): sprite.play(&"walk_right")
		_walking=create_tween()
		_walking.tween_property(visual,"position:x",350.0,2.5)
		_walking.tween_callback(func() -> void: _viewport.render_target_update_mode=SubViewport.UPDATE_ONCE)
func _draw() -> void:
	if _signatures.is_empty(): return
	var origin := size * Vector2(0.5,0.43)
	var scale_factor := minf(size.x/640.0,size.y/360.0)
	var positions: Array[Vector2]=[]
	for slot in range(4):
		var position:=origin+Vector2((slot-1.5)*44,22)*scale_factor
		if _signatures=="one_soul": position=position.lerp(origin,_progress)
		positions.append(position)
	if _signatures=="vital_soul":
		var fifth:=origin+Vector2(0,-35)*scale_factor
		for point in positions: draw_line(point,fifth,Color(VITAL,0.65*_progress),maxf(1,scale_factor))
		draw_circle(fifth,5*scale_factor,VITAL)
	for slot in range(4):
		var tint: Color=COLORS[slot]
		if _signatures=="dead_pulse": tint=tint.darkened(0.55)
		if _signatures=="one_soul": tint.a=1.0-_progress
		draw_circle(positions[slot],5*scale_factor,tint)
	if _signatures=="one_soul":
		draw_circle(origin,7*scale_factor,Color(VITAL,_progress))
		for slot in range(4): draw_arc(origin,10*scale_factor,slot*TAU/4,(slot+0.7)*TAU/4,8,Color(COLORS[slot],_progress),maxf(1,scale_factor))
