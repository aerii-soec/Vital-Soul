class_name InteractionContext
extends RefCounted
## Host-provided context. Clients never supply actor identity or positions.

var actor: PlayerController
var players: Array[PlayerController] = []
