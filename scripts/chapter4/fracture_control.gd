@tool
extends Interactable
const Art := preload("res://scripts/art/room_art.gd")
var _feedback: Node2D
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
	texture_filter = TEXTURE_FILTER_NEAREST
	if resolved_binding().x == 0:
		z_index = -3
	if not Engine.is_editor_hint():
		_feedback = preload("res://scripts/art/puzzle_response.gd").new()
		StoryManager.state_changed.connect(_visual_changed)
		_visual_changed(0)


func _visual_changed(_revision: int) -> void:
	var binding := resolved_binding()
	if binding.x == 0:
		var held := bool(int(_read("lance_bridge_anchors", 0)) & (1 << clampi(binding.y, 0, 3)))
		_feedback.observe(self, held, &"shield-gain" if held else &"hit-spark", Vector2(10, -41), 0.65)
	elif binding.x == 1:
		_feedback.observe(self, _read("lance_power_route", ""), &"lightning-cast", Vector2(0, -30))
	else:
		var value := _charge(binding.x)
		_feedback.observe(self, value, &"attack-glint" if value > 20 else &"hit-spark",
				Vector2(0, -32), 0.77, MidnightUI.MINT if value > 20 else MidnightUI.CORAL)
	queue_redraw()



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
	var slot := clampi(binding.y, 0, 3)
	if kind == 0:
		var held := bool(int(_read("lance_bridge_anchors", 0)) & (1 << slot))
		var missing := not held and int(_read("lance_fracture_state", 0)) == 2
		var color := MidnightUI.MINT if held else MidnightUI.CORAL if missing else MidnightUI.PAPER
		if held:
			Art.light(self, Vector2(6, -12), 64, 55, Color(0.24, 1.0, 0.77, 0.6))
		if missing:
			Art.place(self, Art.WRECK, 0, -24, 21, 20, Color("ca928c"))
		else:
			Art.place(self, Art.ANCHOR_LOCK if held else Art.DOCK, 0, -2, 23, 27 if held else 16)
		Art.plaque(self, "%d" % (slot + 1), Vector2(10, -61), color, held)
		return
	var image := ICONS[clampi(kind, 0, 4)]
	Art.shadow(self, 0, 0, image.get_width() * 1.2)
	draw_texture(image, Vector2(-image.get_width() / 2, -image.get_height() + 2))
	if kind == 1:
		var route := String(_read("lance_power_route", ""))
		Art.light(self, Vector2(0, -38), 27, 40, Art.FROST if not route.is_empty() else Art.HONEY)
		if route.is_empty():
			Art.plaque(self, "Route power", Vector2(0, -62), MidnightUI.GOLD)
	elif kind >= 2:
		var value := _charge(kind)
		var label: String = ["Foundation", "Flow", "Relay"][kind - 2]
		var color := MidnightUI.MINT if value > 20 else MidnightUI.RED
		Art.plaque(self, "%s %d" % [label, value], Vector2(0, -82), color, value <= 20)
		var keypoint: Vector2 = [Vector2(0, -45), Vector2(0, -30), Vector2(-2, -51)][kind - 2]
		Art.light(self, keypoint, 43, 43, Color(color, 0.24 + 0.27 * value / 100.0))
		if kind == 3 and value > 0:
			Art.turn(self, Art.GEAR, Vector2(-19, -20), int(_read("lance_fracture_clock", 0)) * 0.42, 13, 13)
		if kind == 4 and value > 0:
			Art.strand(self, Art.Strand.ARC, keypoint - Vector2(9, 0), keypoint + Vector2(8, -2), 7, color)


func _read(key: String, fallback: Variant) -> Variant:
	return fallback if Engine.is_editor_hint() else StoryManager.get_global(key, fallback)


func _charge(kind: int) -> int:
	var key: String = ["lance_foundation", "lance_flow", "lance_relay"][clampi(kind - 2, 0, 2)]
	return int(_read(key, 70))
