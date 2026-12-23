extends Node
## Positions and compact link-pressure records; no visual line points. Its visibility never hides controller RPCs.
signal frame_changed(value: Dictionary)
var frame: Dictionary = {}:
	set(value):
		frame = value
		frame_changed.emit(frame)
