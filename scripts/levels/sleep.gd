extends Node2D

# Scena spani (z postele v Home): ulozi hru a po Timeru se vrati do levelu.

@onready var timer = get_node("Timer")
@export var end: String

# Called when the node enters the scene tree for the first time.
func _ready() -> void:
	timer.timeout.connect(_leave)
	# kazde spani = novy save
	Save.save_game()
	timer.start()


func _leave() -> void:
	# vrat se do levelu, ze ktereho jsi sel domu (jinak vychozi end)
	get_tree().change_scene_to_file(Position.returnOr(end))
