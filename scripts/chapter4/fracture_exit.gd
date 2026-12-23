extends "res://scripts/chapter1/route_exit.gd"
@export var required_route: String = ""
func execute_authoritative(context: InteractionContext) -> InteractionResult:
	if not required_route.is_empty() and String(StoryManager.get_global("lance_power_route","main")) != required_route:
		return InteractionResult.rejected("Route unpowered. Choose its stabilization at the emergency console; every route reconnects.")
	var result := super.execute_authoritative(context)
	if result.success and destination_room == &"StabilizerYard":
		StoryManager.set_global("lance_routing_complete",true)
	return result
