extends RefCounted
## Dummy still queues audio blocks on a worker thread. A fixed-FPS test may
## finish before even one real block has elapsed. Drain after the assertions.
static func drain(tree: SceneTree) -> void:
	var sound := tree.root.get_node_or_null("AudioManager")
	if not sound: return
	sound.effects.suspend(true)
	sound._music.stop()
	sound._ambience.stop()
	var until := Time.get_ticks_msec() + 160
	while Time.get_ticks_msec() < until:
		await tree.process_frame
