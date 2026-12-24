@tool
extends Node2D
## Native pixel rubble clipped to the existing collider footprint; no new physics.
const STONE := preload("res://art/environment/props/midnight/chapter4/stone_blocks.png")
const Art := preload("res://scripts/art/room_art.gd")
const CONDUIT := preload("res://art/environment/props/midnight/chapter4/conduit.png")
@export var footprint := Vector2(64,64)
@export_enum("Masonry","Chasm","Conduit") var appearance: int = 0


func _ready() -> void:
	if appearance == 1:
		# The suspended anchor labels sit between the pit and the actors.
		z_index = -6


func _draw() -> void:
	var size := Vector2i(footprint)
	var origin := -footprint * 0.5
	if appearance == 1:
		Art.pit(self, Rect2(origin, footprint))
		return
	var texture: Texture2D = CONDUIT if appearance == 2 else STONE
	for y in range(0,size.y,texture.get_height()):
		for x in range(0,size.x,texture.get_width()):
			var extent := Vector2(mini(texture.get_width(),size.x - x),mini(texture.get_height(),size.y - y))
			draw_texture_rect_region(texture,Rect2(origin + Vector2(x,y),extent),Rect2(Vector2.ZERO,extent))
