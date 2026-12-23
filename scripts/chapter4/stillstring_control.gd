extends "res://scripts/world/investigation_interactable.gd"
## Existing majority-choice investigation, with a physical recovery/bypass prerequisite.
@export_enum("Clockwork","House","MusicBox","Recovery") var mechanism: int = 0
func execute_authoritative(context: InteractionContext) -> InteractionResult:
	if multiplayer == null or not multiplayer.is_server(): return InteractionResult.rejected()
	if mechanism == 3:
		if StoryManager.get_global("yhuan_dropout_bypassed",false): return InteractionResult.accepted("The manual path stays connected.")
		var retry := int(StoryManager.get_global("yhuan_recovery_attempt",0))
		if retry < 3:
			retry += 1
			StoryManager.update_variables({"yhuan_recovery_attempt":retry,"yhuan_fracture_state":mini(3,retry)})
			SaveManager.request_autosave()
			return InteractionResult.accepted("RECOVERY %d/3: NO TRANSFER. %s" % [retry,"DROPOUT / STOP. Inspect the disconnected linkage; use the manual bypass." if retry == 3 else "The active gears turn, but the output shaft stays still."])
		StoryManager.update_variables({"yhuan_dropout_bypassed":true})
		SaveManager.request_autosave()
		return InteractionResult.accepted("Automatic retries bypassed. The inspection table can now reconnect the failed linkage.")
	if mechanism == 0 and not StoryManager.get_global("yhuan_dropout_bypassed",false): return InteractionResult.rejected("Observe the recovery cycle at the blue console, then bypass its exhausted retries.")
	return super.execute_authoritative(context)
