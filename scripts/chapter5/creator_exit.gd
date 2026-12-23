extends "res://scripts/chapter1/route_exit.gd"
func execute_authoritative(context: InteractionContext) -> InteractionResult:
	if StoryManager.get_global("campaign_route","pending") == "pending": return InteractionResult.rejected("Complete the twelve major encounters before entering the oldest halls.")
	return super.execute_authoritative(context)
