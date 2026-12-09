extends Node2D

# Koren minihry chytani (je pod kamerou hrace). Behem chytani ma hrac
# animaci s prutem (player.fishing = true).


@onready var player = get_parent().get_parent()

func _ready() -> void:
	z_index = 4096
	player.fishing = true

# Konec minihry (chyceno i nechyceno): hrac zase muze chodit
func _end() -> void:
	player.canWalk = true
	player.fishing = false
	queue_free()
