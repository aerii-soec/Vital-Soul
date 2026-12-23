@tool
extends Interactable
const ICONS: Array[Texture2D] = [preload("res://art/environment/props/midnight/chapter4/bridge_anchor.png"),preload("res://art/environment/props/midnight/chapter4/routing_console.png"),preload("res://art/environment/props/midnight/chapter4/foundation.png"),preload("res://art/environment/props/midnight/chapter4/flow_pump.png"),preload("res://art/environment/props/midnight/chapter4/relay.png")]
@export_enum("Auto:-1","BridgeAnchor:0","RouteConsole:1","Foundation:2","Flow:3","Relay:4") var control: int = -1
@export_range(-1,3) var anchor_index: int = -1
# Stable-ID fallbacks mirror the existing Chapter 3 Android safeguards.
# Explicit scene values take precedence; Auto is distinguishable from slot zero.
const DEFAULT_BINDINGS := {
	"fracture_bridge_anchor1":Vector2i(0,0),
	"fracture_bridge_anchor2":Vector2i(0,1),
	"fracture_bridge_anchor3":Vector2i(0,2),
	"fracture_bridge_anchor4":Vector2i(0,3),
	"emergency_hub_emergencyconsole":Vector2i(1,0),
	"stabilizer_yard_foundation":Vector2i(2,0),
	"stabilizer_yard_flow":Vector2i(3,0),
	"stabilizer_yard_relay":Vector2i(4,0),
}
func resolved_binding() -> Vector2i:
	var fallback: Vector2i = DEFAULT_BINDINGS.get(String(interaction_id),Vector2i(-1,-1))
	var kind := control if control >= 0 else fallback.x
	var slot := anchor_index if anchor_index >= 0 else fallback.y
	if kind > 0 and slot < 0: slot = 0
	return Vector2i(kind,slot)
func get_prompt(_actor: PlayerController) -> String:
	var binding := resolved_binding()
	if binding.x == 0: return "Toggle Anchor %d" % (binding.y + 1)
	if binding.x == 1: return "Choose power route"
	return "Reinforce " + display_name
func _ready() -> void:
	if not Engine.is_editor_hint(): StoryManager.state_changed.connect(_visual_changed)
func _visual_changed(_revision: int) -> void: queue_redraw()
func execute_authoritative(_context: InteractionContext) -> InteractionResult:
	var binding := resolved_binding()
	var kind := binding.x
	var slot := binding.y
	if kind < 0 or kind > 4 or slot < 0 or slot > 3: return InteractionResult.rejected("This mechanism needs a valid control binding.")
	if kind == 0:
		var mask := int(StoryManager.get_global("lance_bridge_anchors",0))
		var bit := 1 << slot
		if mask & bit: mask &= ~bit
		else:
			var count := 0
			for index in range(4):
				if mask & (1 << index): count += 1
			if count >= 2:
				for index in range(4):
					if mask & (1 << index): mask &= ~(1 << index); break
			mask |= bit
		StoryManager.set_global("lance_bridge_anchors",mask)
		SaveManager.request_autosave()
		return InteractionResult.accepted("Anchor %d %s. At most two segments can stay anchored." % [slot + 1,"held" if mask & bit else "released"])
	if kind == 1:
		if ChoiceManager.start_majority("lance_emergency_route","One line can be stabilized. All three routes reconnect; change it here whenever needed.",[{"id":"main","text":"Main Road - fallen masonry"},{"id":"service","text":"Service Passage - conduits"},{"id":"walkway","text":"Old Walkway - narrow braces"}],"lance_power_route"):
			return InteractionResult.accepted()
		return InteractionResult.rejected("Finish the current vote first.")
	if StoryManager.get_global("lance_hold_complete",false): return InteractionResult.accepted("The local work is complete. The new shock came from the network.")
	var key: String = ["lance_foundation","lance_flow","lance_relay"][kind - 2]
	StoryManager.update_variables({key:mini(100,int(StoryManager.get_global(key,70)) + 40),"lance_hold_started":true})
	SaveManager.request_autosave()
	return InteractionResult.accepted("%s reinforced. Keep Foundation, Flow and Relay above zero for 150 active seconds." % display_name)
func _draw() -> void:
	var binding := resolved_binding()
	var kind := binding.x
	var slot := clampi(binding.y,0,3)
	var image := ICONS[clampi(kind,0,4)]
	draw_texture(image,Vector2(-image.get_width() / 2,-image.get_height() + 2))
	if kind == 0:
		var active := not Engine.is_editor_hint() and bool(int(StoryManager.get_global("lance_bridge_anchors",0)) & (1 << slot))
		if active: draw_arc(Vector2(0,-12),17,0.2,PI - 0.2,16,Color("a0e0d2"),2)
		draw_string(ThemeDB.fallback_font,Vector2(-3,10),str(slot + 1),HORIZONTAL_ALIGNMENT_LEFT,-1,10,Color("cfb98c"))
	elif kind >= 2:
		var key: String = ["lance_foundation","lance_flow","lance_relay"][clampi(kind - 2,0,2)]
		var value := 70 if Engine.is_editor_hint() else int(StoryManager.get_global(key,70))
		draw_rect(Rect2(-16,5,32,3),Color("282b32"))
		draw_rect(Rect2(-16,5,32 * value / 100.0,3),Color("9dcfbd") if value > 20 else Color("d6976a"))
