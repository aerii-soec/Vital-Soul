@tool
extends Node2D
## Native pixel rubble clipped to the existing collider footprint; no new physics.
const STONE := preload("res://art/environment/props/chapter4/stone_blocks.png")
const SLATE := preload("res://art/environment/tilesets/chapter4/slate.png")
const CONDUIT := preload("res://art/environment/props/chapter4/conduit.png")
@export var footprint := Vector2(64,64)
@export_enum("Masonry","Chasm","Conduit") var appearance: int = 0
func _draw() -> void:
	var size := Vector2i(footprint)
	var origin := -footprint * 0.5
	if appearance == 1:
		draw_rect(Rect2(origin,footprint),Color("15151e"))
		draw_rect(Rect2(origin + Vector2(8,8),footprint - Vector2(16,16)),Color("11121a"))
		for x in range(0,size.x,16):
			var width := mini(16,size.x - x)
			for y in [0,size.y - 12]: draw_texture_rect_region(SLATE,Rect2(origin + Vector2(x,y),Vector2(width,12)),Rect2(Vector2((x / 16 % 4) * 16,0),Vector2(width,12)),Color("807c86"))
		return
	var texture: Texture2D = CONDUIT if appearance == 2 else STONE
	for y in range(0,size.y,texture.get_height()):
		for x in range(0,size.x,texture.get_width()):
			var extent := Vector2(mini(texture.get_width(),size.x - x),mini(texture.get_height(),size.y - y))
			draw_texture_rect_region(texture,Rect2(origin + Vector2(x,y),extent),Rect2(Vector2.ZERO,extent))
