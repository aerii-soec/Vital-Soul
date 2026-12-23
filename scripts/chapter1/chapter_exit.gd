extends RoomExit
## Reuse the transition transaction; the prologue flag only gates this one exit.
@export var required_flag: String = ""

func execute_authoritative(context: InteractionContext) -> InteractionResult:
	if not required_flag.is_empty() and not StoryManager.get_global(required_flag, false):
		return InteractionResult.rejected("Leynard points back toward the mural. There is something to read first.")
	return super.execute_authoritative(context)
