extends Node2D

# Voda v levelu: po interakci (E) spusti minihru chytani (fishing2.tscn)
# pod kamerou hrace a hrac prestane chodit.


@onready var player = get_node("../Player")
@onready var cam = player.get_node("Camera2D")
var fishScene = preload("res://scenes/fishing2/fishing2.tscn")
var fish

func _do() -> void:
	fish = fishScene.instantiate()
	cam.add_child(fish)
	player.canWalk = false
